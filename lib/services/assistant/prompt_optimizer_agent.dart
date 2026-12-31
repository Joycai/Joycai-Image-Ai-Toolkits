import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../models/assistant_mode.dart';
import '../../models/prompt.dart';
import '../db/database_service.dart';
import '../llm/context_budget.dart';
import '../llm/llm_types.dart';
import 'assistant_context_window.dart';
import 'assistant_messages.dart';
import 'assistant_round.dart';
import 'assistant_toolset.dart';
import 'execution/assistant_request.dart';
import 'execution/assistant_turn_runner.dart';
import 'persistence/assistant_session_persistence.dart';
import 'prompt_optimizer_session.dart';
import 'tools/assistant_delegate.dart' as tools;

export '../../models/assistant_mode.dart';
export 'assistant_messages.dart' show AssistantMessageOrigin;
export 'execution/assistant_request.dart' show AgentRequestFn;
export 'prompt_optimizer_session.dart'
    show
        PromptOptimizerSession,
        KbEditScope,
        KbEditState,
        AskUserState,
        AskUserOption,
        AskUserQuestion,
        AskUserAnswer,
        OptimizerEntryKind,
        OptimizerChatEntry;

/// Interactive prompt-optimization agent (tool-use loop).
///
/// The core tools are
///  * `list_reference_images` — metadata of the user's reference images.
///  * `view_image`            — attach one reference image on demand, so
///                              images cost tokens only when actually needed.
///  * `submit_prompt`         — deliver an optimized prompt (the only channel
///                              for results; keeps chat text and deliverable
///                              cleanly separated).
///  * `ask_user`              — ask structured clarifying questions; the turn
///                              suspends with the call left dangling until the
///                              user answers (see [answerAskUser]).
///
/// In [AssistantMode.knowledgeBase] two more tools are registered:
///  * `list_knowledge_files` / `read_knowledge_file` — progressive-disclosure
///    access to the user's local knowledge base folder.
///
/// Unlike [AiRenameAgent] this is conversational: the session accumulates
/// turns and the user can iterate ("make it more cinematic") with full
/// context preserved.
class PromptOptimizerAgent {
  static const viewResultMarker = AssistantMessages.viewResultMarker;
  static const summaryMarker = AssistantMessages.summaryMarker;
  static const latestPromptMarker = AssistantMessages.latestPromptMarker;
  static const resultFeedbackMarker = AssistantMessages.resultFeedbackMarker;
  static const kbDistillMarker = AssistantMessages.kbDistillMarker;
  static const kbEditOutcomesMarker = AssistantMessages.kbEditOutcomesMarker;
  static const builtinPresetInstructions = AssistantMessages.builtinPresetInstructions;
  static const compactedNoticeToken = AssistantMessages.compactedNoticeToken;
  static const imageMissingNoticeToken = AssistantMessages.imageMissingNoticeToken;
  static const kbEntryTooLargeNoticeToken = AssistantMessages.kbEntryTooLargeNoticeToken;
  static const imagesNotOfferedNoticeToken = AssistantMessages.imagesNotOfferedNoticeToken;
  static const kbDistillNoticeToken = AssistantMessages.kbDistillNoticeToken;
  static const kbUseMaintainNoticeToken = AssistantMessages.kbUseMaintainNoticeToken;
  static const kbUseWriteNoticeToken = AssistantMessages.kbUseWriteNoticeToken;
  static const roundLimitNoticeToken = AssistantMessages.roundLimitNoticeToken;
  static const unsupportedServerSessionNoticeToken =
      AssistantMessages.unsupportedServerSessionNoticeToken;
  static const truncationStopNoticeToken = AssistantMessages.truncationStopNoticeToken;
  static const tryParseResultFeedback = AssistantMessages.tryParseResultFeedback;
  static const resultImageInfoByName = AssistantMessages.resultImageInfoByName;
  static const shouldCompact = AssistantContext.shouldCompact;
  @visibleForTesting
  static const compactionBoundary = AssistantContext.compactionBoundary;
  static const occupiedChars = AssistantContext.occupiedChars;
  static const toolSchemaChars = AssistantContext.toolSchemaChars;
  static const measureContext = AssistantContext.measureContext;
  @visibleForTesting
  static const delegateToolFor = AssistantTools.delegateToolFor;
  @visibleForTesting
  static const toolsetFor = AssistantTools.toolsetFor;
  static const applyStagedKbEdit = SessionActions.applyStagedKbEdit;
  static const rejectStagedKbEdit = SessionActions.rejectStagedKbEdit;
  @visibleForTesting
  static const canStageAskUser = SessionActions.canStageAskUser;
  static const notRunStubMessage = SessionActions.notRunStubMessage;
  static const repairToolCallPairing = SessionActions.repairToolCallPairing;
  static const answerAskUser = SessionActions.answerAskUser;
  static const resolvePendingAskUserAsFreeText = SessionActions.resolvePendingAskUserAsFreeText;
  static const retentionSettingKey = AssistantSessionPersistence.retentionSettingKey;
  static const defaultRetention = AssistantSessionPersistence.defaultRetention;

  /// Fraction of the model's context window at which the conversation is
  /// summarized to make room ("hard summary limit").
  ///
  /// The headroom above it is not waste — it is what funds reading a knowledge
  /// file in one piece mid-turn, which compaction then reclaims at the next
  /// turn boundary. See [ContextBudget.readCapChars].
  static const String contextRatioSettingKey = 'assistant_context_ratio';

  /// Settings key for the knowledge sub-agent opt-in (default off). Read by
  /// the task executor and the settings screen; the agent itself only sees
  /// the resolved boolean via [runTurn]'s `kbSubAgentEnabled`.
  static const String kbSubAgentSettingKey = 'enable_kb_subagent';

  /// Settings key for the sub-agent's dedicated model binding: the model's
  /// DB id as a string, absent/empty meaning "follow the session's model".
  /// Resolved by the task executor; a binding pointing at a deleted model
  /// disables delegation for the turn (with a log) rather than silently
  /// falling back — the settings screen warns in place.
  static const String kbSubAgentModelSettingKey = 'kb_subagent_model';
  static const double defaultContextRatio = 0.6;

  /// Replaces every model request the agent makes — the turn loop's and
  /// compaction's — so the loop's invariants can be pinned without a network.
  /// Null in production.
  @visibleForTesting
  static AgentRequestFn? get debugRequestOverride => AssistantRequest.debugRequestOverride;
  @visibleForTesting
  static set debugRequestOverride(AgentRequestFn? value) =>
      AssistantRequest.debugRequestOverride = value;

  /// Live sessions by id, so the task-queue executor can resolve the session
  /// referenced by a queued task.
  static final Map<String, PromptOptimizerSession> sessions = {};

  /// Runs one agent turn: consumes the pending user message already appended
  /// to [session.history] and loops on tool calls until the model stops.
  ///
  /// [referenceImages] entries must contain `path` and `name`; ids exposed to
  /// the model are their 1-based positions in this list.
  ///
  /// [forceViewAllImages] (per-model setting) makes viewing every reference
  /// image a hard requirement before submit_prompt — for small local models
  /// that otherwise look at one image and stop.
  ///
  /// [database] carries every row this turn touches — the session and its
  /// messages, the retention setting, and the sub-agent notes `delegate`
  /// writes and `read_note` pages back. It defaults to the app's; a caller
  /// that already holds one (the task queue, a test) passes it. All of it or
  /// none: a note carries a `session_id`, so a turn whose session went to one
  /// database and whose notes went to another leaves `read_note` unable to
  /// find what `delegate` just saved.
  static Future<void> runTurn({
    required PromptOptimizerSession session,
    required dynamic modelIdentifier,
    String? systemPrompt,
    PresetOutputKind outputKind = PresetOutputKind.prompt,
    required List<Map<String, String>> referenceImages,
    bool forceViewAllImages = false,
    bool acceptsImageInput = true,
    bool supportsHostedImages = false,
    String? knowledgeRoot,
    String? knowledgeEntryContent,
    String? contextId,
    int? contextWindow,
    double contextRatio = defaultContextRatio,
    bool kbSubAgentEnabled = false,
    dynamic kbSubAgentModelIdentifier,
    int? kbSubAgentContextWindow,
    bool kbSubAgentAcceptsImages = true,
    void Function(String message)? onLog,
    void Function(double cost)? onReportedCost,
    bool Function()? isCancelled,
    DatabaseService? database,
    bool persistSession = true,
    bool allowAskUser = true,
  }) => AssistantTurnRunner(
    session: session,
    modelIdentifier: modelIdentifier,
    systemPrompt: systemPrompt,
    outputKind: outputKind,
    referenceImages: referenceImages,
    forceViewAllImages: forceViewAllImages,
    acceptsImageInput: acceptsImageInput,
    supportsHostedImages: supportsHostedImages,
    knowledgeRoot: knowledgeRoot,
    knowledgeEntryContent: knowledgeEntryContent,
    contextId: contextId,
    contextWindow: contextWindow,
    contextRatio: contextRatio,
    kbSubAgentEnabled: kbSubAgentEnabled,
    kbSubAgentModelIdentifier: kbSubAgentModelIdentifier,
    kbSubAgentContextWindow: kbSubAgentContextWindow,
    kbSubAgentAcceptsImages: kbSubAgentAcceptsImages,
    onLog: onLog,
    onReportedCost: onReportedCost,
    isCancelled: isCancelled,
    database: database,
    persistSession: persistSession,
    allowAskUser: allowAskUser,
  ).run();

  /// The knowledge files the current answer rests on, in the order the agent
  /// consulted them.
  ///
  /// The window is the live one — from [recentBoundary] — rather than
  /// strictly "this turn". A template read three turns ago and still being
  /// sent with every request *is* something the answer is grounded in, and a
  /// list that dropped it the moment the model stopped re-requesting it would
  /// shrink as the conversation went on, for no reason the user could see.
  /// Once layer 1 elides that read it genuinely has left the request, and it
  /// correctly leaves this list with it.
  ///
  /// Scans tool **results**, like every other "what has been read" question in
  /// this file — see the invariant documented on [liveReadPages]. A failed
  /// read carries neither content nor a path, so it cannot appear here.
  static List<String> citedKnowledgeFiles(PromptOptimizerSession session) {
    final history = session.history;
    final paths = <String>{};

    for (int i = recentBoundary(history); i < history.length; i++) {
      final m = history[i];
      if (m.role != LLMRole.tool || m.toolName != 'read_knowledge_file') continue;
      final Object? decoded;
      try {
        decoded = jsonDecode(m.content);
      } catch (_) {
        continue;
      }
      if (decoded is! Map) continue;
      final path = decoded['path'];
      if (path is String && path.isNotEmpty) paths.add(path);
    }

    // Insertion-ordered, so the list reads in the order the agent worked.
    return paths.toList();
  }

  /// Staged knowledge edits still waiting on the user, oldest first.
  ///
  /// Read off the transcript rather than tracked in a list of its own: the
  /// transcript is where an edit's state actually lives, and a parallel list
  /// would be one more thing that can disagree with the card on screen about
  /// whether something has already been written.
  static List<OptimizerChatEntry> pendingKbEdits(PromptOptimizerSession session) => [
    for (final e in session.transcript)
      if (e.kind == OptimizerEntryKind.kbEdit && e.editState == KbEditState.pending) e,
  ];

  /// How many tool steps the turn now running has taken.
  ///
  /// Counted from the last user turn rather than over the whole transcript, so
  /// the header's "step N" restarts with each question instead of climbing for
  /// the life of the conversation. Read off the transcript, not the history,
  /// because it answers a question about what is drawn on screen.
  ///
  /// `10i` writes this as `步骤 8 / 10`. There is no total here and there
  /// cannot be one — the agent decides how many tools to call as it goes — so
  /// the header reports the count alone.
  static int currentTurnSteps(PromptOptimizerSession session) {
    int steps = 0;
    final transcript = session.transcript;
    for (int i = transcript.length - 1; i >= 0; i--) {
      final kind = transcript[i].kind;
      if (kind == OptimizerEntryKind.user) break;
      if (kind == OptimizerEntryKind.tool) steps++;
    }
    return steps;
  }

  /// Whether the tool results [messages] ends on belong to a batch that called
  /// submit_prompt — after which the model has nothing left it must say.
  @visibleForTesting
  static bool lastBatchSubmittedPromptForTest(List<LLMMessage> messages) =>
      lastBatchSubmittedPrompt(messages);

  @visibleForTesting
  static Set<int> liveReadPagesForTest(PromptOptimizerSession session, String relPath) =>
      liveReadPages(session, relPath);

  @visibleForTesting
  static Set<String> liveViewedPathsForTest(
    PromptOptimizerSession session, {
    bool keepCurrentTurnImages = false,
  }) => liveViewedPaths(session, keepCurrentTurnImages: keepCurrentTurnImages);

  /// The outgoing copy of a whole history, windows applied.
  ///
  /// Exposed because the property worth pinning is not either window on its
  /// own but the agreement between them: what [trimForSend] still carries
  /// must be exactly what [liveViewedPaths] reports as live.
  @visibleForTesting
  static List<LLMMessage> trimForSendForTest(
    List<LLMMessage> history, {
    bool keepCurrentTurnImages = false,
  }) => trimForSend(history, keepCurrentTurnImages: keepCurrentTurnImages);

  @visibleForTesting
  static LLMMessage elideForTest(LLMMessage m, {bool bulk = true, bool attachments = true}) =>
      elide(m, bulk: bulk, attachments: attachments);

  @visibleForTesting
  static const buildDelegateTask = tools.buildDelegateTask;
  @visibleForTesting
  static void cancelDanglingAskUserForTest(PromptOptimizerSession session) =>
      cancelDanglingAskUser(session);
}
