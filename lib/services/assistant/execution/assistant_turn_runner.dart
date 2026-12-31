import 'dart:convert';

import '../../../models/prompt.dart';
import '../../db/database_service.dart';
import '../../llm/context_budget.dart';
import '../../llm/llm_response_replay.dart';
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';
import '../../llm/output_spec.dart';
import '../assistant_context_window.dart';
import '../assistant_messages.dart';
import '../assistant_round.dart';
import '../assistant_system_prompts.dart';
import '../assistant_tool_calls.dart';
import '../assistant_turn.dart';
import '../persistence/assistant_session_persistence.dart';
import '../prompt_optimizer_session.dart';
import '../sub_agent_runner.dart';
import 'assistant_turn_policy.dart';

/// One instance per invocation. No round state survives a new user turn.
class AssistantTurnRunner {
  AssistantTurnRunner({
    required this.session,
    required this.modelIdentifier,
    required this.systemPrompt,
    required this.outputKind,
    required this.referenceImages,
    required this.forceViewAllImages,
    required this.acceptsImageInput,
    required this.supportsHostedImages,
    required this.knowledgeRoot,
    required this.knowledgeEntryContent,
    required this.contextId,
    required this.contextWindow,
    required this.contextRatio,
    required this.kbSubAgentEnabled,
    required this.kbSubAgentModelIdentifier,
    required this.kbSubAgentContextWindow,
    required this.kbSubAgentAcceptsImages,
    required this.onLog,
    required this.onReportedCost,
    required this.isCancelled,
    required this.persistSession,
    required this.allowAskUser,
    required DatabaseService? database,
  }) : db = database ?? DatabaseService();
  final DatabaseService db;
  late final persistence = AssistantSessionPersistence(db);
  final PromptOptimizerSession session;
  final dynamic modelIdentifier;
  final String? systemPrompt;
  final PresetOutputKind outputKind;
  final List<Map<String, String>> referenceImages;
  final bool forceViewAllImages;
  final bool acceptsImageInput;
  final bool supportsHostedImages;
  final String? knowledgeRoot;
  final String? knowledgeEntryContent;
  final String? contextId;
  final int? contextWindow;
  final double contextRatio;
  final bool kbSubAgentEnabled;
  final dynamic kbSubAgentModelIdentifier;
  final int? kbSubAgentContextWindow;
  final bool kbSubAgentAcceptsImages;
  final void Function(String message)? onLog;
  final void Function(double cost)? onReportedCost;
  final bool Function()? isCancelled;
  final bool persistSession;
  final bool allowAskUser;

  late final AssistantTurnPolicy policy;
  late final String systemPromptText;
  int get maxTurns => policy.maxTurns;
  int? get _modelDbId => modelIdentifier is int ? modelIdentifier : null;

  /// Set once a read finds no room left, for the rest of this turn.
  bool _contextExhausted = false;

  /// Consecutive replies cut at the output limit while carrying tool calls.
  /// Reset by any reply that was not cut; see [maxTruncatedRounds].
  var _truncatedRounds = 0;
  var _hostedImageCompletedThisTurn = false;
  var _imageGenerationRequested = false;

  Future<void> run() async {
    session.setRunning(true);
    try {
      _configure();
      await _execute();
    } finally {
      session.setRunning(false);
    }
  }

  void _configure() {
    final knowledgeMode = session.usesKnowledgeBase;
    // In knowledgeBase mode a pending distill request escalates
    // canWriteKnowledge for exactly as long as the request is the latest real
    // user turn — so editMode (toolset, turn budget, the write gate) follows
    // automatically; only the system prompt needs the explicit flag.
    final editMode = session.canWriteKnowledge;
    final distillTurn = knowledgeMode && session.hasPendingKbDistill;
    if (knowledgeMode && (knowledgeRoot == null || knowledgeEntryContent == null)) {
      throw StateError('Knowledge mode requires knowledgeRoot and knowledgeEntryContent.');
    }
    // A text-only model must not be offered the image tools: an `image_url`
    // part sent anyway is either a 400 or — worse — silently dropped, and the
    // model answers as if it had seen the image. The reference list stays in
    // the session (and its persistence) for the UI; the model just never
    // hears about it.
    if (!acceptsImageInput && referenceImages.isNotEmpty) {
      onLog?.call(
        'This model does not accept image input — '
        '${referenceImages.length} reference image(s) will not be offered to it.',
      );
      _noteImagesNotOffered(session, referenceImages.length, _modelDbId);
    }

    policy = AssistantTurnPolicy(
      knowledgeMode: knowledgeMode,
      editMode: editMode,
      distillTurn: distillTurn,
      acceptsImageInput: acceptsImageInput,
      supportsHostedImages: supportsHostedImages,
      allowAskUser: allowAskUser,
      forceViewAllImages: forceViewAllImages,
      referenceImages: referenceImages,
      kbSubAgentEnabled: kbSubAgentEnabled,
      kbSubAgentAcceptsImages: kbSubAgentAcceptsImages,
    );
    // Built once: it is identical on every request of this turn, and both the
    // budget check and the request itself must see the same string — it is the
    // largest fixed cost in the window (the knowledge-base file map lives in
    // it) and is re-sent in full every single request.
    systemPromptText = systemPromptFor(
      distillTurn: distillTurn,
      editMode: editMode,
      knowledgeMode: knowledgeMode,
      knowledgeEntryContent: knowledgeEntryContent,
      systemPrompt: systemPrompt,
      outputKind: outputKind,
      refCount: policy.effectiveRefs.length,
      forceView: policy.effectiveForceView,
      allowAskUser: allowAskUser,
    );
    warnIfSystemPromptCrowds(
      session,
      systemPromptText,
      knowledgeMode: knowledgeMode,
      contextWindow: contextWindow,
      onLog: onLog,
    );
  }

  Future<void> _execute() async {
    try {
      if (!await prepareTurn(
        session,
        referenceImages,
        persistence,
        modelIdentifier: modelIdentifier,
        systemPromptText: systemPromptText,
        contextId: contextId,
        contextWindow: contextWindow,
        contextRatio: contextRatio,
        onLog: onLog,
        isCancelled: isCancelled,
        persistSession: persistSession,
      )) {
        return;
      }
      for (int turn = 0; turn < maxTurns; turn++) {
        if (isCancelled?.call() ?? false) return;

        if (await _round(turn) == _RoundAction.stop) return;
      }
      // Only reachable when even the tools-free final round came back with tool
      // calls: those were paired as not offered, so the history is valid, but
      // the user got no answer and has to be told why rather than left
      // watching the turn simply stop.
      onLog?.call('Reached the maximum of $maxTurns agent turns — stopping.');
      session.addEntry(
        OptimizerChatEntry(
          kind: OptimizerEntryKind.notice,
          text: AssistantMessages.roundLimitNoticeToken,
        ),
      );
    } finally {
      if (persistSession) {
        // Persist whatever this turn produced, even on error/cancel.
        try {
          await persistence.sync(session, referenceImages);
        } catch (e) {
          onLog?.call('Session persistence failed: $e');
        }
      }
    }
  }

  Future<_RoundAction> _round(int turn) async {
    final finalRound = turn == maxTurns - 1;
    final hostedImageRequest =
        !finalRound && _imageGenerationRequested && !_hostedImageCompletedThisTurn;

    final activeTools = policy.toolsForRound(
      turn,
      contextExhausted: _contextExhausted,
      imageGenerationRequested: _imageGenerationRequested,
    );
    // What this request actually offers. Dispatch is gated on it below.
    final offered = {for (final t in activeTools) t.name};

    final trimmedHistory = trimForSend(
      session.history,
      keepCurrentTurnImages: policy.effectiveForceView,
    );
    final outgoing = [
      ...trimmedHistory,
      if (finalRound) LLMMessage(role: LLMRole.user, content: finalRoundNudge),
    ];
    final sentChars = AssistantContext.occupiedChars(systemPromptText, outgoing);

    final response = await requestRound(
      session: session,
      db: db,
      modelIdentifier: modelIdentifier,
      systemPromptText: systemPromptText,
      outgoing: outgoing,
      activeTools: activeTools,
      finalRound: finalRound,
      hostedImageRequest: hostedImageRequest,
      knowledgeMode: policy.knowledgeMode,
      outputKind: outputKind,
      contextId: contextId,
      isCancelled: isCancelled,
    );
    if (response == null) return _RoundAction.stop;

    // The race the hook alone cannot close: the reply may have arrived
    // complete a moment before stop was pressed, and everything below
    // writes it into the conversation and shows it. "I pressed stop and
    // it answered anyway" is the same bug whether the answer was
    // generated after the press or merely delivered after it.
    if (isCancelled?.call() ?? false) return _RoundAction.stop;

    if (response.metadata.isNotEmpty) {
      final cost = reportedCostOf(response.metadata);
      if (cost != null) onReportedCost?.call(cost);
    }

    final hostedImageCompleted =
        hostedImageRequest && response.metadata[responsesHostedImagesKey] is int;
    final imageDeliveryFailed =
        hostedImageCompleted && response.metadata[responsesUndeliveredImagesKey] is int;
    _hostedImageCompletedThisTurn |= hostedImageCompleted;

    final images = hostedImageCompleted
        ? await persistence.saveImages(session.id, response)
        : const <LLMAttachment>[];
    // Keep this check on the delivery side of the last await.
    if (isCancelled?.call() ?? false) {
      await persistence.discardImages(images);
      return _RoundAction.stop;
    }

    // Calibrate against what this request actually cost. Providers may
    // report no usage at all, in which case observedCharsPerToken stays as
    // it was and the conservative default keeps applying.
    final observed = ContextBudget.calibrate(
      charsSent: sentChars,
      promptTokens: LLMService.promptTokensOf(response.metadata),
    );
    if (observed != null) session.observedCharsPerToken = observed;

    final action = _recordResponse(
      response,
      images,
      hostedImageRequest: hostedImageRequest,
      hostedImageCompleted: hostedImageCompleted,
      imageDeliveryFailed: imageDeliveryFailed,
      finalRound: finalRound,
      outgoing: outgoing,
    );
    if (action != _RoundAction.dispatch) return action;
    final stop = await pairToolBatch(
      session,
      response.toolCalls,
      offered: offered,
      isCancelled: isCancelled,
      requestImage: () => _imageGenerationRequested = true,
      dispatch: (call, batch, pendingViews) => dispatchToolCall(
        call,
        batch,
        session,
        db: db,
        offered: offered,
        modelIdentifier: modelIdentifier,
        kbSubAgentModelIdentifier: kbSubAgentModelIdentifier,
        kbSubAgentContextWindow: kbSubAgentContextWindow,
        knowledgeRoot: knowledgeRoot,
        policy: policy,
        pendingViews: pendingViews,
        systemPromptText: systemPromptText,
        contextWindow: contextWindow,
        contextId: contextId,
        onLog: onLog,
        isCancelled: isCancelled,
        onContextExhausted: () => _contextExhausted = true,
      ),
    );

    return stop ? _RoundAction.stop : _RoundAction.next;
  }

  _RoundAction _recordResponse(
    LLMResponse response,
    List<LLMAttachment> images, {
    required bool hostedImageRequest,
    required bool hostedImageCompleted,
    required bool imageDeliveryFailed,
    required bool finalRound,
    required List<LLMMessage> outgoing,
  }) {
    // A truncated reply is not "the model ignoring instructions": a
    // submit_prompt cut mid-JSON parses as empty arguments, and executing
    // it burned a retry round on "prompt must not be empty" — after which
    // the model re-did the whole analysis and was cut in the same place.
    // Say what happened (streaming.md §2), and below, act on it.
    final truncated = response.outputTruncated;
    final emittedTokens = truncated ? LLMService.outputTokensOf(response.metadata) : 0;
    if (truncated) {
      onLog?.call(
        'The reply hit the model\'s output-token limit'
        '${emittedTokens > 0 ? ' after $emittedTokens tokens' : ''} and '
        'was cut off'
        '${response.toolCalls.isNotEmpty ? ' — none of its tool calls will run' : ''}.',
      );
    }

    if (response.toolCalls.isEmpty) {
      // Model is done: plain text is a chat reply (comment, clarifying
      // question, ...), never the deliverable itself.
      final text = response.text.trim();
      // Cut with nothing in it — thinking spent the whole cap before a
      // word of answer (③ with a small maxOutputTokens does exactly
      // this). Nothing to show, so it counts like a cut call: one
      // retry, then the card that names the setting.
      if (text.isEmpty && images.isEmpty && truncated) {
        _truncatedRounds++;
        if (hostedImageRequest || _truncatedRounds >= maxTruncatedRounds) {
          session.addEntry(
            OptimizerChatEntry(
              kind: OptimizerEntryKind.error,
              text: AssistantMessages.truncationStopNoticeToken,
              modelDbId: _modelDbId,
            ),
          );
          return _RoundAction.stop;
        }
        return _RoundAction.next;
      }
      // Under an analysis preset the reply that closes the turn is what
      // the turn was for (`A3e`). Not the last round's: that one is the
      // status report [finalRoundNudge] asks for, not an answer. Nor
      // the word that follows a delivered prompt: the card was the answer.
      final deliverable =
          !policy.knowledgeMode &&
          outputKind == PresetOutputKind.analysis &&
          !finalRound &&
          !lastBatchSubmittedPrompt(outgoing);
      recordRoundReply(
        session,
        response,
        images: images,
        imageDeliveryFailed: imageDeliveryFailed,
        deliverable: deliverable,
        modelDbId: _modelDbId,
      );
      if (finalRound &&
          !allowAskUser &&
          outputKind == PresetOutputKind.prompt &&
          session.refinedPrompt == null) {
        onLog?.call('Reached the maximum of $maxTurns agent turns — stopping.');
        session.addEntry(
          OptimizerChatEntry(
            kind: OptimizerEntryKind.notice,
            text: AssistantMessages.roundLimitNoticeToken,
          ),
        );
      }
      return _RoundAction.stop;
    }

    recordRoundReply(
      session,
      response,
      images: images,
      imageDeliveryFailed: imageDeliveryFailed,
      modelDbId: _modelDbId,
    );

    // A reply cut mid-call runs none of its calls: half a JSON argument
    // is not an argument. Every call is still paired — the history must
    // stay sendable — with a result that says what to do instead. One
    // cut earns the directed retry; a second in a row ends the turn,
    // because at that point the cap is the problem and only the user can
    // raise it. Ahead of `offered` and every executor, so a cut
    // write_knowledge_file never stages half a file.
    if (truncated) {
      _truncatedRounds++;
      for (final call in response.toolCalls) {
        session.history.add(
          LLMMessage(
            role: LLMRole.tool,
            content: jsonEncode(
              truncatedToolResult(emittedTokens: emittedTokens > 0 ? emittedTokens : null),
            ),
            toolCallId: call.id,
            toolName: call.name,
          ),
        );
      }
      if ((hostedImageRequest && !hostedImageCompleted) || _truncatedRounds >= maxTruncatedRounds) {
        onLog?.call(
          'Two consecutive replies were cut at the output limit '
          '— stopping this turn. Raise the model\'s max output in its '
          'settings.',
        );
        session.addEntry(
          OptimizerChatEntry(
            kind: OptimizerEntryKind.error,
            text: AssistantMessages.truncationStopNoticeToken,
            modelDbId: _modelDbId,
          ),
        );
        return _RoundAction.stop;
      }
      return _RoundAction.next;
    }
    _truncatedRounds = 0;

    return _RoundAction.dispatch;
  }

  /// Says in the conversation what the log alone used to say: the model
  /// answers without having seen the images. Under a preset that asks it to
  /// read them, that is the difference between an answer and an invention.
  ///
  /// Once per model, not per turn: the latest such notice naming the same
  /// model (and the same count) has already said it. A different model that
  /// is blind too, or more images, says it again.
  static void _noteImagesNotOffered(PromptOptimizerSession session, int count, int? modelDbId) {
    for (final e in session.transcript.reversed) {
      if (e.kind != OptimizerEntryKind.notice ||
          e.text != AssistantMessages.imagesNotOfferedNoticeToken) {
        continue;
      }
      if (e.modelDbId == modelDbId && e.note == '$count') return;
      break;
    }
    session.addEntry(
      OptimizerChatEntry(
        kind: OptimizerEntryKind.notice,
        text: AssistantMessages.imagesNotOfferedNoticeToken,
        note: '$count',
        modelDbId: modelDbId,
      ),
    );
  }
}

enum _RoundAction { stop, next, dispatch }
