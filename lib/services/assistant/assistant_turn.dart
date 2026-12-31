import '../llm/context_budget.dart';
import '../llm/llm_types.dart';
import 'assistant_messages.dart';
import 'context/assistant_context_compactor.dart';
import 'persistence/assistant_session_persistence.dart';
import 'prompt_optimizer_session.dart';

/// Share of the window above which the system prompt is called out.
///
/// Past half, a two-message conversation cannot fit — and unlike history, the
/// system prompt is re-sent in full every request and compaction cannot touch
/// it, so nothing downstream can rescue it.
const double _systemPromptWarnShare = 0.5;

/// Warns, once per turn, when the knowledge base's file map alone fills a
/// large share of the window.
void warnIfSystemPromptCrowds(
  PromptOptimizerSession session,
  String systemPromptText, {
  required bool knowledgeMode,
  required int? contextWindow,
  required void Function(String message)? onLog,
}) {
  // Say something while there is still something to say. Compaction only
  // folds history, so it can never shrink this — past a certain size the turn
  // is doomed and the only signal would be the provider's own error. A
  // warning, not a failure: with the window itself picked off a preset
  // slider, refusing to run would break setups that work today.
  if (knowledgeMode && contextWindow != null && contextWindow > 0) {
    final windowChars =
        contextWindow * (session.observedCharsPerToken ?? ContextBudget.charsPerToken);
    if (systemPromptText.length > windowChars * _systemPromptWarnShare) {
      onLog?.call(
        'The knowledge base file map fills '
        '${(systemPromptText.length / windowChars * 100).round()}% of this '
        "model's context window, and is re-sent every request.",
      );
      session.addEntry(
        OptimizerChatEntry(
          kind: OptimizerEntryKind.notice,
          text: AssistantMessages.kbEntryTooLargeNoticeToken,
        ),
      );
    }
  }
}

/// Everything before the first request of a turn: make the history
/// sendable, record the user's decisions on staged edits, persist, and
/// compact if needed. False when the user stopped the turn meanwhile.
Future<bool> prepareTurn(
  PromptOptimizerSession session,
  List<Map<String, String>> referenceImages,
  AssistantSessionPersistence persistence, {
  required dynamic modelIdentifier,
  required String systemPromptText,
  required String? contextId,
  required int? contextWindow,
  required double contextRatio,
  required void Function(String message)? onLog,
  required bool Function()? isCancelled,
  bool persistSession = true,
}) async {
  final db = persistence.db;
  // Make the history sendable before anything else reads it. The dangling
  // ask_user guard runs first so its own semantics (pair in place, or strip
  // a pre-rail call) decide that case; the generic repair then covers
  // everything else a restore or an interrupted write can leave behind.
  cancelDanglingAskUser(session);
  if (session.repairToolCallPairing()) {
    onLog?.call('Repaired tool-call pairing in the conversation history.');
  }
  // What the user did with the model's staged edits since it last spoke
  // (invariant 11). After the pairing work, so it never lands between a
  // call and its result; before persistence, so it is saved with the turn.
  final outcomes = drainKbEditOutcomes(session);
  if (outcomes != null) {
    session.history.add(
      LLMMessage(
        role: LLMRole.user,
        userOrigin: UserMessageOrigin.kbEditOutcomes,
        content: outcomes,
      ),
    );
  }
  if (!persistSession) return true;
  // Persist the pending user turn, then compact if the history has grown
  // past the context budget. Persistence failures never block the turn.
  try {
    await persistence.sync(session, referenceImages);
    await maybeCompact(
      session,
      modelIdentifier,
      persistence.repo,
      contextId,
      onLog,
      systemPrompt: systemPromptText,
      contextWindow: contextWindow,
      contextRatio: contextRatio,
      isCancelled: isCancelled,
      database: db,
    );
  } on LLMCancelled {
    // Ahead of the catch-all so a stop pressed during compaction is not
    // logged as "Session persistence failed". The turn loop below would
    // return on its first check anyway; this only keeps the console
    // honest about what happened.
    return false;
  } catch (e) {
    onLog?.call('Session persistence failed (continuing without it): $e');
  }
  return true;
}
