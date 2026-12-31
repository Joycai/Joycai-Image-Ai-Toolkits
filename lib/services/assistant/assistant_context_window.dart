import 'dart:convert';

import '../llm/context_budget.dart';
import '../llm/image_compression.dart';
import '../llm/llm_types.dart';
import 'assistant_context_usage.dart';
import 'assistant_messages.dart';
import 'prompt_optimizer_session.dart';

/// Memory management: the most recent user turns whose tool results are
/// never elided or compacted away.
const int _keepRecentTurns = 6;

/// The same window, for **image attachments only**, which are far heavier
/// than anything else it protects.
///
/// A knowledge read costs its characters once. An attachment costs a
/// re-upload and a fresh image-token bill on *every request of every turn*
/// it survives into — a dozen or more times per turn in an agent loop.
/// Six turns of that is what made one session upload 55 MB
/// (docs/plans/2026-08-assistant-timeout.md).
///
/// Eliding early is cheap precisely because it is reversible: liveness is
/// derived, not tracked, so the model may simply call `view_image` again
/// and pay for the picture in the one turn that actually needs it. Two
/// turns keeps it through the turn that viewed it and the follow-up that
/// usually refines it.
const int _keepAttachmentTurns = 2;

/// Most image attachments any one request carries (standard 07 §3.6).
///
/// The attachment window is counted in turns, and one turn can view every
/// reference image — each then re-uploaded on every later request of that
/// turn. The cap bounds the payload per request whatever a turn does; the
/// window still bounds how long any one image lingers.
const int _maxLiveImages = 3;

/// Layer-2 compaction's secondary trigger: raw message count, independent of
/// size. A long conversation of short turns costs little context but still
/// slows every request down.
const int _compactMaxMessages = 120;

/// Retention target as a share of the trigger budget: standard 10 §3.1's
/// RETAIN_TARGET / COMPACT_TRIGGER (0.45 / 0.7). The gap between the two is
/// what keeps the turn after a compaction from compacting again.
const double _retainTargetShare = 0.45 / 0.7;

/// Turns kept verbatim however far over budget the history is (10 §3.1).
const int _minKeepTurns = 2;

/// Worst-case size charged for the summary a fold will produce — 10 §3.1's
/// 1000-token summary budget, in the character domain.
final int _summaryAllowanceChars = (1000 * ContextBudget.charsPerToken).round();

/// What a knowledge read may spend right now.
///
/// Recomputed per tool call rather than once per turn, because a single
/// assistant message can carry several read_knowledge_file calls and both
/// Gemini and GPT routinely emit them that way. Reading occupancy from
/// [PromptOptimizerSession.history] makes that fall out for free: each
/// result is appended before the next call runs, so the second read already
/// sees what the first one cost. Computing it once per turn would let every
/// call in the batch claim the same remaining window.
///
/// Nothing reclaims this mid-turn — compaction only runs at a turn boundary
/// and cannot fold the current turn anyway — so the cap is the only thing
/// standing between a long tool loop and an overflowing request.
int readCapNow(
  PromptOptimizerSession session,
  String systemPrompt,
  int? contextWindow, {
  bool keepCurrentTurnImages = false,
}) => ContextBudget.readCapChars(
  contextWindow,
  AssistantContext.occupiedChars(
    systemPrompt,
    trimForSend(session.history, keepCurrentTurnImages: keepCurrentTurnImages),
  ),
  observedCharsPerToken: session.observedCharsPerToken,
);

/// Index of the user message that opens the protected "recent" window
/// (the last [_keepRecentTurns] real user turns). 0 = protect everything.
int recentBoundary(List<LLMMessage> history) => _boundaryOf(history, _keepRecentTurns);

/// The same, for image attachments — a shorter window, so always at or
/// after [recentBoundary].
///
/// **[elide] and [liveViewedPaths] must both use this one.** They are two
/// halves of a single rule: one decides whether the attachment is still in
/// the request, the other tells the model whether it needs to ask for it
/// again. Split them onto different boundaries and the model is refused a
/// re-view of a picture that is no longer being sent — the exact deadlock
/// assistant-context.md's "Rejected" section describes, with no way out but
/// restarting the app.
int _attachmentBoundary(List<LLMMessage> history) => _boundaryOf(history, _keepAttachmentTurns);

int _boundaryOf(List<LLMMessage> history, int keepTurns) {
  int userSeen = 0;
  for (int i = history.length - 1; i >= 0; i--) {
    if (isRealUserTurn(history[i])) {
      userSeen++;
      if (userSeen >= keepTurns) return i;
    }
  }
  return 0;
}

/// Below this many chars a read is not worth doing: the model would get a
/// fragment too small to reason from, and would likely just ask for the next
/// one, burning a full-window request each time.
const int minReadChars = 2000;

/// Rough per-attachment char cost, standing in for an image's token price.
///
/// An image carries no characters but is far from free, so this stand-in
/// *is* the measurement — counting it as zero (as the pre-3.5 threshold
/// did) makes a session with reference images look emptier than it is and
/// over-grants the knowledge read budget by exactly that much.
///
/// 2200 tokens × [ContextBudget.charsPerToken]. The old 2000 chars was
/// worth about 1300 tokens at that ratio, roughly half the real article:
/// three cosplay references in one measured session billed ~6850 image
/// tokens, ~2280 each.
///
/// A single number is defensible only because
/// [ImageCompressor.viewOnlyMaxLongEdge] now bounds the input — every
/// view-only attachment arrives at or under 1568px, which caps it near 3300
/// tokens and clusters the common case around 2200. Before that cap an
/// attachment could be any size at all and no constant meant anything.
const int _attachmentChars = 3300;

/// Pages of [relPath] whose content the model can still read in what will be
/// sent next.
///
/// Derived from the live history rather than tracked in a set. A set has to
/// be told when its content disappears, and nothing told it: [elide]
/// replaces a read's result with a stub and [maybeCompact] folds it into a
/// summary that drops tool results outright, yet the key survived both — so
/// the model asking to re-read was answered "already in the conversation"
/// pointing at content that no longer existed, with no way to recover. The
/// question is only ever "is it still in context", which the history answers
/// directly.
///
/// Scans tool *results*, not the assistant's tool *calls*: the assistant
/// message is appended to history before its calls execute, so matching on
/// calls would find the very read being executed and report it as cached.
/// Results also make failed reads (no `content` key) correctly not count.
Set<int> liveReadPages(PromptOptimizerSession session, String relPath) {
  final history = session.history;
  // Reads before the recent boundary are elided by trimForSend; reads
  // before the file was last written no longer describe what is on disk.
  final boundary = recentBoundary(history);
  final staleAt = staleFrom(session, relPath);
  final from = boundary > staleAt ? boundary : staleAt;
  final pages = <int>{};
  for (int i = from; i < history.length; i++) {
    final m = history[i];
    if (m.role != LLMRole.tool || m.toolName != 'read_knowledge_file') continue;
    final Object? decoded;
    try {
      decoded = jsonDecode(m.content);
    } catch (_) {
      continue;
    }
    if (decoded is! Map) continue;
    if (decoded['path'] != relPath) continue;
    // Errors and the "already in context" note carry no content, so they are
    // not evidence the model has ever seen the file.
    if (decoded['content'] == null) continue;
    final page = decoded['page'];
    if (page is int) pages.add(page);
  }
  return pages;
}

/// First history index whose reads of [relPath] still describe the file on
/// disk — see [PromptOptimizerSession.knowledgeStaleAt].
int staleFrom(PromptOptimizerSession session, String relPath) {
  if (!session.knowledgeStaleAt.containsKey(relPath)) return 0;
  final marker = session.knowledgeStaleAt[relPath];
  if (marker == null) return 0;
  final at = session.history.lastIndexWhere((m) => identical(m, marker));
  // Gone means compaction folded it: whatever survived came after the write.
  return at < 0 ? 0 : at + 1;
}

/// Reference-image paths whose attachment is still part of what will be sent
/// next — i.e. the synthetic `view_image` message sits inside the recent
/// window, where [trimForSend] does not strip attachments.
///
/// Derived from the live history, exactly like [liveReadPages], and for the
/// same reason: the previous implementation refused a re-view whenever the
/// path was in [PromptOptimizerSession.viewedImagePaths], but that set was
/// never invalidated when [elide] dropped the attachment from the outgoing
/// copy or [maybeCompact] folded the message away — so the model was pointed
/// at an attachment that no longer existed in the request, with no way to
/// recover (the exact deadlock assistant-context.md's "Rejected" section
/// describes for knowledge reads). [PromptOptimizerSession.viewedImagePaths]
/// remains as the UI's "has been looked at" badge only; it no longer gates
/// anything the model asks for.
Set<String> liveViewedPaths(PromptOptimizerSession session, {bool keepCurrentTurnImages = false}) {
  final history = session.history;
  final paths = <String>{};
  for (final i in _liveAttachmentIndices(history, keepCurrentTurnImages: keepCurrentTurnImages)) {
    for (final att in history[i].attachments) {
      final path = att.path;
      if (path != null) paths.add(path);
    }
  }
  return paths;
}

/// Layer-1 (lossless in DB, per-request) trimming: before the recent
/// window, bulky knowledge-file tool results are elided and viewed-image
/// attachments dropped. User/assistant text and submit_prompt results are
/// always kept. Tool call/result pairing is preserved (only contents are
/// shortened), which Gemini requires.
List<LLMMessage> trimForSend(List<LLMMessage> history, {bool keepCurrentTurnImages = false}) {
  final boundary = recentBoundary(history);
  final liveImages = _liveAttachmentIndices(history, keepCurrentTurnImages: keepCurrentTurnImages);
  var anyImageDropped = false;
  for (int i = 0; i < history.length && !anyImageDropped; i++) {
    anyImageDropped = _isViewWithAttachments(history[i]) && !liveImages.contains(i);
  }
  if (boundary == 0 && !anyImageDropped) return history;
  return [
    for (int i = 0; i < history.length; i++)
      elide(history[i], bulk: i < boundary, attachments: !liveImages.contains(i)),
  ];
}

bool _isViewWithAttachments(LLMMessage m) =>
    m.role == LLMRole.user &&
    m.assistantOrigin == UserMessageOrigin.viewResult &&
    m.attachments.isNotEmpty;

/// Indices of the view-result messages whose attachments are still sent:
/// inside [_attachmentBoundary] and among the newest [_maxLiveImages]
/// images.
///
/// With [keepCurrentTurnImages] — the per-model force-view-all flag, which
/// promises the model has seen every reference before `submit_prompt` —
/// the current turn's attachments are all kept. They still count toward
/// the cap, so older rounds leave first.
///
/// The one rule both [trimForSend] and [liveViewedPaths] read: whether an
/// attachment is still sent and whether the model may ask for it again are
/// two halves of it (invariant 4).
Set<int> _liveAttachmentIndices(List<LLMMessage> history, {bool keepCurrentTurnImages = false}) {
  final windowStart = _attachmentBoundary(history);
  final currentTurnStart = keepCurrentTurnImages ? _boundaryOf(history, 1) : history.length;
  final live = <int>{};
  var newer = 0;
  for (int i = history.length - 1; i >= windowStart; i--) {
    final m = history[i];
    if (!_isViewWithAttachments(m)) continue;
    if (i >= currentTurnStart || newer < _maxLiveImages) live.add(i);
    newer += m.attachments.length;
  }
  return live;
}

/// The outgoing copy of [m], with whichever windows it has fallen out of
/// applied. [bulk] governs knowledge/note reads and staged file bodies;
/// [attachments] governs viewed images, which leave the request sooner —
/// see [_keepAttachmentTurns].
LLMMessage elide(LLMMessage m, {required bool bulk, required bool attachments}) {
  // read_note results elide exactly like knowledge reads: both are bulk
  // text the model pulled in on demand and can pull in again — notes even
  // more safely, since nothing ever rewrites a stored note.
  if (bulk &&
      m.role == LLMRole.tool &&
      (m.toolName == 'read_knowledge_file' || m.toolName == 'read_note') &&
      m.content.length > 300) {
    return LLMMessage(
      role: LLMRole.tool,
      content: jsonEncode({
        'status': 'ok',
        'note': 'Content elided to save context — it was read and processed earlier in this conversation.',
      }),
      toolCallId: m.toolCallId,
      toolName: m.toolName,
    );
  }
  if (attachments &&
      m.role == LLMRole.user &&
      m.assistantOrigin == UserMessageOrigin.viewResult &&
      m.attachments.isNotEmpty) {
    return LLMMessage(
      role: LLMRole.user,
      userOrigin: UserMessageOrigin.viewResult,
      content: '${m.content} (attachment elided to save context — it was inspected earlier.)',
    );
  }
  // A write's tool *result* is tiny, but the assistant message that requested
  // it keeps the whole proposed file body in its tool-call arguments — which
  // would otherwise be re-sent on every later request for the rest of the
  // session. The staged content was already shown to the user, so the model
  // does not need it back.
  if (bulk &&
      m.role == LLMRole.assistant &&
      m.toolCalls.any(
        (c) =>
            c.name == 'write_knowledge_file' &&
            (c.arguments['content']?.toString().length ?? 0) > 300,
      )) {
    return LLMMessage(
      role: LLMRole.assistant,
      content: m.content,
      // Reasoning must survive verbatim: eliding or editing it would break
      // the ① family echo-back contract the same way dropping a
      // thoughtSignature breaks Gemini's — and ④'s raw thinking blocks the
      // same way (an incomplete replay silently disables thinking).
      reasoningContent: m.reasoningContent,
      reasoningFieldName: m.reasoningFieldName,
      reasoningSignature: m.reasoningSignature,
      rawThinkingBlocks: m.rawThinkingBlocks,
      rawThinkingModelId: m.rawThinkingModelId,
      // Not carried: the verbatim copy holds the full file body inside its
      // tool_use input, which is exactly what this elision exists to keep
      // out of every later request. Without it the turn is rebuilt from
      // the elided fields below — a server-tool turn that also wrote a
      // large file loses its search blocks on replay, which is the cheaper
      // of the two losses. ③'s verbatim parts hold the same file body in
      // their functionCall args, so they go for the same reason; the
      // rebuilt turn keeps each call's own thoughtSignature. ②'s verbatim
      // items carry the same body in their function_call arguments, and
      // Interactions' verbatim steps carry it in their function_call steps.
      rawContentBlocks: null,
      rawModelParts: null,
      rawResponseItems: null,
      rawInteractionSteps: null,
      // The stored interaction holds the full file body too — a continued
      // session would keep serving what this elision exists to drop.
      interactionId: null,
      toolCalls: [
        for (final c in m.toolCalls)
          if (c.name == 'write_knowledge_file' &&
              (c.arguments['content']?.toString().length ?? 0) > 300)
            LLMToolCall(
              // id and thoughtSignature must survive verbatim: the id keeps
              // call/result pairing intact, and Gemini rejects the request
              // outright if a thoughtSignature is not echoed back as-is.
              id: c.id,
              name: c.name,
              thoughtSignature: c.thoughtSignature,
              arguments: {
                ...c.arguments,
                'content':
                    '(elided to save context — this edit was already '
                    'staged and shown to the user.)',
              },
            )
          else
            c,
      ],
    );
  }
  return m;
}

abstract final class AssistantContext {
  /// Whether the conversation should be summarized before the next request.
  ///
  /// Pure so it can be pinned without a database or a live model.
  static bool shouldCompact({
    required int occupied,
    required int budgetChars,
    required int messageCount,
  }) => occupied >= budgetChars || messageCount > _compactMaxMessages;

  /// Where to fold: the history before the returned index becomes the
  /// summary. Null means do not compact this turn.
  ///
  /// When only the message count tripped the trigger ([sizeTriggered] false),
  /// the fold is to the recent window, exactly as before — occupancy is not
  /// the problem, so there is no target to reach. When size tripped it, the
  /// fold keeps the most recent turns whose projected occupancy — the tail as
  /// [trimForSend] will send it, plus [_summaryAllowanceChars] — fits under
  /// [_retainTargetShare] of [budgetChars]: never more than [_keepRecentTurns],
  /// never fewer than [_minKeepTurns], and down to that floor anyway when
  /// nothing fits (freeing most of the room beats freeing none).
  ///
  /// Skipped when the head would be just an existing summary plus at most one
  /// turn. Re-summarizing a summary to reclaim a single turn is the
  /// compact-every-turn loop, and each pass invalidates the prompt-cache prefix.
  static int? compactionBoundary(
    List<LLMMessage> history, {
    required String systemPrompt,
    required int budgetChars,
    required bool sizeTriggered,

    /// The latest delivery's index and size (`_latestSubmittedPrompt`). A
    /// fold that takes it appends its text to the summary, so the projected
    /// tail includes it whenever the candidate boundary lies past it —
    /// otherwise a 6–8K-token prompt lands on top of the retention target
    /// and the trigger/target gap is never restored.
    int? carriedPromptIndex,
    int? carriedPromptChars,
  }) {
    final starts = [
      for (int i = 0; i < history.length; i++)
        if (isRealUserTurn(history[i])) i,
    ];

    final int keep;
    if (!sizeTriggered) {
      if (starts.length <= _keepRecentTurns) return null;
      keep = _keepRecentTurns;
    } else {
      if (starts.length <= _minKeepTurns) return null;
      final maxKeep = starts.length - 1 < _keepRecentTurns ? starts.length - 1 : _keepRecentTurns;
      final target = (budgetChars * _retainTargetShare).floor();
      var fits = _minKeepTurns;
      for (int k = maxKeep; k >= _minKeepTurns; k--) {
        final candidate = starts[starts.length - k];
        final tail = history.sublist(candidate);
        final carried = carriedPromptIndex != null && carriedPromptIndex < candidate
            ? (carriedPromptChars ?? 0)
            : 0;
        final projected =
            occupiedChars(systemPrompt, trimForSend(tail)) + _summaryAllowanceChars + carried;
        if (projected <= target) {
          fits = k;
          break;
        }
      }
      keep = fits;
    }

    final boundary = starts[starts.length - keep];
    if (boundary <= 1) return null;
    final foldedTurns = starts.length - keep;
    final headIsSummary =
        history.first.role == LLMRole.user &&
        history.first.assistantOrigin == UserMessageOrigin.summary;
    if (headIsSummary && foldedTurns <= 1) return null;
    return boundary;
  }

  /// Chars in what a request actually carries: the system prompt (which is
  /// rebuilt and re-sent every turn, knowledge-base file map and all), message
  /// text, tool-call arguments, and a stand-in for attachments.
  ///
  /// Tool-call arguments are counted because they are not small: a staged
  /// write_knowledge_file or submit_prompt puts a whole file body in the
  /// assistant message, which a content-only tally misses entirely.
  ///
  /// This is also the number [ContextBudget.calibrate] divides into the
  /// provider's reported token count, so it has to measure the same request the
  /// provider billed — hence system prompt included, not history alone.
  static int occupiedChars(String systemPrompt, List<LLMMessage> messages) {
    int total = systemPrompt.length;
    for (final m in messages) {
      total += m.content.length;
      // Replayed on tool-call turns (see _prepareChatPayload), so it is part
      // of what the provider bills.
      total += m.reasoningContent?.length ?? 0;
      total += m.attachments.length * _attachmentChars;
      for (final call in m.toolCalls) {
        total += call.name.length;
        for (final entry in call.arguments.entries) {
          total += entry.key.length + entry.value.toString().length;
        }
      }
    }
    return total;
  }

  /// Chars the tool schemas add to every request.
  ///
  /// Not part of [occupiedChars] and deliberately kept out of it: that number
  /// is the budget basis *and* [ContextBudget.calibrate]'s divisor, and both
  /// were tuned against a tally that excludes tools. Widening it would move the
  /// compaction trigger for every existing session. So tools are measured
  /// separately, for display only — the readout is allowed to be more complete
  /// than the budget, and saying so is better than a bar with a missing slice.
  ///
  /// The count is of the JSON that goes on the wire: every protocol serializes
  /// name, description and parameter schema, whatever wrapper it puts them in.
  static int toolSchemaChars(List<LLMTool> tools) {
    int total = 0;
    for (final t in tools) {
      total += t.name.length + t.description.length;
      total += jsonEncode(t.parameters).length;
    }
    return total;
  }

  /// What this session currently spends of the model's context window, split
  /// the way the request is.
  ///
  /// Derived on every call rather than cached, for the same reason the read cap
  /// is recomputed per tool call: a cached figure has to be invalidated by
  /// eliding, compaction and every appended tool result, and the one thing this
  /// subsystem has repeatedly proven is that nothing remembers to do that (see
  /// assistant-context.md, *Rejected*). The walk is over message lengths, not
  /// their contents, so it is cheap enough to run per rebuild.
  ///
  /// [contextWindowTokens] is the model's configured window straight out of
  /// `llm_models.context_window` — the same nullable tri-state the turn is
  /// budgeted with, decoded here by [ContextBudget.modeOf] and nowhere else.
  ///
  /// History is measured **after** [trimForSend], because that is what will be
  /// sent; the untrimmed history would over-report by every elided knowledge
  /// read the session has ever done.
  static ContextUsageSnapshot measureContext(
    PromptOptimizerSession session, {
    required int? contextWindowTokens,
  }) {
    // Nothing has gone out and nothing has been said: report "not measured"
    // rather than a confident zero for a system prompt that simply has not been
    // built yet.
    if (session.systemPromptChars == 0 && session.history.isEmpty) {
      return ContextUsageSnapshot.placeholder;
    }

    final perToken = session.observedCharsPerToken ?? ContextBudget.charsPerToken;
    final (int windowChars, ContextWindowBasis basis) = switch (ContextBudget.modeOf(
      contextWindowTokens,
    )) {
      ContextWindowMode.specified => (
        (contextWindowTokens! * perToken).round(),
        ContextWindowBasis.configured,
      ),
      ContextWindowMode.unset => (
        (ContextBudget.defaultWindowTokens * perToken).round(),
        ContextWindowBasis.assumed,
      ),
      ContextWindowMode.unlimited => (0, ContextWindowBasis.unlimited),
    };

    return ContextUsageSnapshot(
      windowChars: windowChars,
      charsPerToken: perToken,
      basis: basis,
      slices: {
        // Omitted rather than zeroed while unmeasured: a session restored from
        // the database has its whole history back and no idea what system
        // prompt the next turn will build, and "0" there would read as a free
        // one. The next request fills both in.
        if (session.systemPromptChars > 0)
          ContextUsageSlice.systemPrompt: session.systemPromptChars,
        if (session.toolSchemaChars > 0) ContextUsageSlice.tools: session.toolSchemaChars,
        // occupiedChars('') is the history's own share — the system prompt is
        // already its own slice above, and double-counting it would push the
        // bar past the window it is drawn in.
        ContextUsageSlice.history: occupiedChars('', trimForSend(session.history)),
      },
    );
  }
}
