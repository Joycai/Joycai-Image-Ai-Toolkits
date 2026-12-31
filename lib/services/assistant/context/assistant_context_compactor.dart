import 'dart:convert';

import '../../db/database_service.dart';
import '../../db/repositories/assistant_session_repository.dart';
import '../../llm/context_budget.dart';
import '../../llm/llm_types.dart';
import '../assistant_context_window.dart';
import '../assistant_messages.dart';
import '../execution/assistant_request.dart';
import '../prompt_optimizer_session.dart';

/// Layer-2 fallback compaction: when even the trimmed history exceeds the
/// context budget, the conversation before the recent window is replaced by
/// a single LLM-generated summary message. If the summary cannot be made,
/// nothing is replaced and the next turn tries again.
/// The database keeps the original rows flagged `compacted` and re-appends
/// the new active history, so the full record stays inspectable.
Future<void> maybeCompact(
  PromptOptimizerSession session,
  dynamic modelIdentifier,
  AssistantSessionRepository repo,
  String? contextId,
  void Function(String message)? onLog, {
  required String systemPrompt,
  required int? contextWindow,
  required double contextRatio,
  bool Function()? isCancelled,
  DatabaseService? database,
}) async {
  final trimmed = trimForSend(session.history);
  final occupied = AssistantContext.occupiedChars(systemPrompt, trimmed);
  final budget = ContextBudget.budgetChars(
    contextWindow,
    contextRatio,
    observedCharsPerToken: session.observedCharsPerToken,
  );
  if (!AssistantContext.shouldCompact(
    occupied: occupied,
    budgetChars: budget,
    messageCount: session.history.length,
  )) {
    return;
  }
  // Where the latest delivery sits and how big it is, so the fold is sized
  // for the prompt it will carry — a 6–8K-token document the summary's
  // fixed allowance never covered.
  final carried = _latestSubmittedPrompt(session.history);
  final boundary = AssistantContext.compactionBoundary(
    session.history,
    systemPrompt: systemPrompt,
    budgetChars: budget,
    sizeTriggered: occupied >= budget,
    carriedPromptIndex: carried?.index,
    carriedPromptChars: carried?.prompt.length,
  );
  if (boundary == null) {
    // Nothing worth folding. Worth saying out loud when it is the size
    // that triggered this: compaction only folds history, so it can never
    // shrink an oversized system prompt or the turns it always keeps, and
    // the request may fail with nothing but the provider's own error to
    // explain why.
    if (occupied >= budget) {
      onLog?.call(
        'Context is over budget ($occupied/$budget chars) but there '
        'is nothing worth summarizing this turn — the system prompt or the '
        'most recent turns alone exceed the budget.',
      );
    }
    return;
  }

  final head = session.history.sublist(0, boundary);
  // The latest delivery, when the fold takes it: appended to the summary by
  // the app rather than re-typed by the model (see `latestPromptMarker`).
  // Left alone while it still sits in the kept tail — the next compaction
  // that folds it will carry it forward then.
  final foldedLatestPrompt = carried != null && carried.index < boundary ? carried.prompt : null;
  // Held as an object, not an index: the summary request below is awaited,
  // and nothing guarantees the history keeps its shape until it returns.
  final boundaryMsg = session.history[boundary];
  onLog?.call(
    'Context budget reached ($occupied/$budget chars, '
    '${(contextRatio * 100).round()}% of the window) — summarizing '
    '${head.length} early messages.',
  );
  String summaryText;
  try {
    final response = await AssistantRequest.send(
      modelIdentifier: modelIdentifier,
      database: database,
      messages: [
        LLMMessage(
          role: LLMRole.system,
          content:
              'You compress a prompt-engineering conversation into a '
              'dense working summary. Keep, verbatim where possible: the '
              'user\'s core request and all confirmed design/character '
              'details; every knowledge-base file already consulted (paths '
              'only); the outcome of every generation-feedback round (which '
              'prompt version, what the user reported, what was changed in '
              'response); unresolved questions. Do NOT reproduce any '
              'submitted prompt: their text is omitted from the transcript, '
              'and the app appends the latest version after your summary — '
              'refer to it as "the latest prompt". Discard tool chatter. '
              'Answer with the summary only.',
        ),
        LLMMessage(role: LLMRole.user, content: _serializeForSummary(head)),
      ],
      contextId: contextId,
      // No web search: the summary must come from the transcript alone, and
      // a model with search on would otherwise search (and bill) here too.
      options: const {'retryCount': 2, 'usageTag': 'compaction', llmNoServerToolsKey: true},
      useStream: false,
      isCancelled: isCancelled,
    );
    summaryText = response.text.trim();
    if (summaryText.isEmpty) throw Exception('empty summary');
  } on LLMCancelled {
    // Compaction is a side quest inside a turn the user just stopped.
    // Rethrown rather than folded into the fallback below: falling back
    // would rewrite the session's history to a truncation summary as a
    // parting gift from a cancelled turn.
    rethrow;
  } catch (e) {
    // Failure atomicity (standard 10 §3.4): a failed or empty summary
    // changes nothing — not the history, not the stored rows. The old
    // fallback replaced the head with a one-line truncation note, turning a
    // single network blip into permanently lost context. This turn runs on
    // the uncompacted history (layer 1 still elides), and because the
    // trigger is re-evaluated at the top of every turn, the next one retries.
    onLog?.call(
      'Summary generation failed ($e) — the history was left as '
      'it was; compaction will be retried next turn.',
    );
    return;
  }

  final at = session.history.indexWhere((m) => identical(m, boundaryMsg));
  if (at < 0) {
    onLog?.call(
      'History changed while the summary was generated — '
      'skipping this compaction.',
    );
    return;
  }
  final summaryMsg = LLMMessage(
    userOrigin: UserMessageOrigin.summary,
    role: LLMRole.user,
    content:
        '${AssistantMessages.summaryMarker}\n$summaryText'
        '${foldedLatestPrompt == null ? '' : '\n\n${AssistantMessages.latestPromptMarker} v${session.promptVersions}\n$foldedLatestPrompt'}',
  );
  final tail = session.history.sublist(at);
  session.history
    ..clear()
    ..addAll([summaryMsg, ...tail]);
  session.persistedCount = session.history.length;
  await repo.compactAll(session.id, session.history);
  session.addEntry(
    OptimizerChatEntry(
      kind: OptimizerEntryKind.notice,
      text: AssistantMessages.compactedNoticeToken,
    ),
  );
}

/// The latest delivered prompt in [history] and where it sits: the last
/// `submit_prompt` call with a non-empty prompt, or, when no call is left,
/// the prompt an earlier summary carries. Null when the session has never
/// delivered.
///
/// From the history, not from `session.refinedPrompt`: the summary replaces
/// exactly these messages, so what it carries forward must be what they
/// held. Older versions are not carried — the feedback rounds' outcomes,
/// which the summarizer keeps, are what distinguished them. A call with an
/// empty prompt is a cut one (invariant 12 keeps it in the history, paired
/// with its refusal) and is skipped, the way restore skips it: it delivered
/// nothing and must not hide the version before it.
///
/// Once a fold has carried the prompt, the call itself is gone and the only
/// copy is the one appended to that summary — so that summary's appended
/// prompt counts as the latest, at the summary's own index, unless a newer
/// call exists. The caller decides whether the index falls inside the fold.
({int index, String prompt})? _latestSubmittedPrompt(List<LLMMessage> history) {
  final deferredCalls = deferredToolCallIds(history);
  for (var i = history.length - 1; i >= 0; i--) {
    final m = history[i];
    if (m.role == LLMRole.assistant) {
      for (final call in m.toolCalls.reversed) {
        if (call.name != 'submit_prompt' || deferredCalls.contains(call.id)) continue;
        final prompt = call.arguments['prompt']?.toString() ?? '';
        if (prompt.trim().isEmpty) continue;
        return (index: i, prompt: prompt);
      }
    } else if (m.role == LLMRole.user && m.assistantOrigin == UserMessageOrigin.summary) {
      final carried = appendedPromptOf(m.content);
      if (carried != null) return (index: i, prompt: carried.prompt);
    }
  }
  return null;
}

/// Plain-text rendering of history for the summarization call. Tool results
/// are clipped hard — the summary needs decisions, not raw file contents.
String _serializeForSummary(List<LLMMessage> messages) {
  final buffer = StringBuffer();
  final deferredCalls = deferredToolCallIds(messages);
  for (final m in messages) {
    switch (m.role) {
      case LLMRole.user:
        if (m.assistantOrigin == UserMessageOrigin.viewResult) continue;
        // An earlier summary's appended prompt is not input for the next
        // one: the fold that made it appended it, and this fold appends the
        // latest again if it is going in.
        final content = m.assistantOrigin == UserMessageOrigin.summary
            ? m.content.split('\n\n${AssistantMessages.latestPromptMarker}').first
            : m.content;
        buffer.writeln('USER: $content');
      case LLMRole.assistant:
        if (m.content.trim().isNotEmpty) buffer.writeln('ASSISTANT: ${m.content.trim()}');
        for (final call in m.toolCalls) {
          if (deferredCalls.contains(call.id)) continue;
          if (call.name == 'submit_prompt') {
            // Body omitted: the app appends the latest version to the
            // summary itself, and no version's text is for the model to
            // re-type (the note is what changed, and it stays).
            final body = call.arguments['prompt']?.toString() ?? '';
            buffer.writeln(
              'SUBMITTED PROMPT: (${body.length} chars, text omitted)'
              '${call.arguments['note'] != null ? ' — ${call.arguments['note']}' : ''}',
            );
          } else if (call.name == 'ask_user') {
            final questions = AskUserQuestion.tryParse(call.arguments['questions']);
            buffer.writeln(
              'USER WAS ASKED: '
              '${questions == null ? '(malformed questions)' : questions.map((q) => q.question).join(' | ')}',
            );
          } else if (call.name == 'write_knowledge_file') {
            // The generic branch below would jsonEncode the whole proposed
            // file into the summarization prompt.
            final body = call.arguments['content']?.toString() ?? '';
            buffer.writeln(
              'KB EDIT PROPOSED: ${call.arguments['path'] ?? ''} '
              '(${body.length} chars, content omitted)'
              '${call.arguments['note'] != null ? ' — ${call.arguments['note']}' : ''}',
            );
          } else {
            buffer.writeln('TOOL CALL: ${call.name} ${jsonEncode(call.arguments)}');
          }
        }
      case LLMRole.tool:
        final clipped = m.content.length > 300 ? '${m.content.substring(0, 300)}…' : m.content;
        buffer.writeln('TOOL RESULT (${m.toolName}): $clipped');
      case LLMRole.system:
        break;
    }
  }
  return buffer.toString();
}
