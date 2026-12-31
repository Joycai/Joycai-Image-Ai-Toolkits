import 'dart:convert';

import '../../models/prompt.dart';
import '../db/database_service.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/llm_response_replay.dart';
import '../llm/llm_types.dart';
import 'assistant_context_window.dart';
import 'assistant_messages.dart';
import 'assistant_toolset.dart';
import 'execution/assistant_request.dart';
import 'prompt_optimizer_session.dart';

/// Sends an already budgeted round. A cancelled request has no reply and
/// must never add a message or an error card to history.
Future<LLMResponse?> requestRound({
  required PromptOptimizerSession session,
  required DatabaseService db,
  required dynamic modelIdentifier,
  required String systemPromptText,
  required List<LLMMessage> outgoing,
  required List<LLMTool> activeTools,
  required bool finalRound,
  required bool hostedImageRequest,
  required bool knowledgeMode,
  required PresetOutputKind outputKind,
  required String? contextId,
  required bool Function()? isCancelled,
}) async {
  // The two fixed costs of *this* request, for the usage readout. Here
  // rather than once per turn: activeTools shrinks when the window runs
  // out, and this is the last point before the request where what is
  // actually being sent is known.
  session.recordRequestBasis(
    systemPromptChars: systemPromptText.length,
    toolSchemaChars: AssistantContext.toolSchemaChars(activeTools),
  );

  try {
    return await AssistantRequest.send(
      modelIdentifier: modelIdentifier,
      database: db,
      messages: [
        LLMMessage(role: LLMRole.system, content: systemPromptText),
        ...outgoing,
      ],
      tools: finalRound ? null : activeTools,
      contextId: contextId,
      options: {
        if (hostedImageRequest) responsesImageGenerationKey: true,
        // Transient relay/proxy disconnects (e.g. errno 10054) should
        // not kill the whole agent turn — retry a couple of times.
        'retryCount': 2,
        // A submit_prompt is a 6-7 K-token document, measured. Only ④
        // sends a cap, so without this the deadline for ① and ③ is
        // sized against a 4096 guess that is roughly half the real
        // answer. Changes no payload — see [expectedOutputTokensKey].
        expectedOutputTokensKey: 8192,
        // A request that continues after tool results may come back
        // with nothing in it: once submit_prompt has staged the
        // deliverable, GPT-5.x ends the turn with an empty `stop`,
        // which ① otherwise fails as a broken reply — and the user saw
        // "request failed" under a prompt that had just been delivered.
        // A turn opening on the user's message (or the final-round
        // nudge) keeps the failure: an empty answer there is one.
        // Under an analysis preset the answer *is* the reply, so only
        // a batch that delivered a prompt can be followed by silence:
        // after a view_image, an empty reply is a missing answer.
        if (outgoing.last.role == LLMRole.tool &&
            (knowledgeMode ||
                outputKind != PresetOutputKind.analysis ||
                lastBatchSubmittedPrompt(outgoing)))
          emptyReplyEndsTurnKey: true,
      },
      // Streamed where the route can carry tool calls over it (④
      // today), and silently downgraded everywhere else. Not for
      // incremental display — nothing here consumes a partial batch —
      // but because the streaming guard resets on every chunk while
      // the non-streaming one has to cover the whole generation. A
      // submit_prompt runs 6–7 K tokens, which is what used to time
      // out mid-write every single time
      // (docs/plans/2026-08-assistant-timeout.md).
      useStream: true,
      // Without this the turn kept going after the user pressed stop:
      // the retry loop re-sent the request (retryCount is 2 above), and
      // the stream ran to completion because nothing was watching. The
      // only cancellation checkpoints were between turns and between
      // tool calls, which is the wrong grain — a single turn is one long
      // request and almost all of the waiting happens inside it.
      isCancelled: isCancelled,
      onToolArgumentChars: (chars) => session.streamingToolArgumentChars.value = chars,
    );
  } on LLMCancelled {
    // The user pressed stop. Not a failure, so no error card: being
    // told "Request cancelled by the caller" after pressing cancel is
    // noise. Nothing from this turn reaches history — the assistant
    // message is written below this block, never above it.
    return null;
  } catch (e) {
    session.addEntry(
      OptimizerChatEntry(
        kind: OptimizerEntryKind.error,
        text: e is LLMServerSessionUnsupported
            ? AssistantMessages.unsupportedServerSessionNoticeToken
            : e.toString(),
      ),
    );
    rethrow;
  } finally {
    // Whatever the request ended in, the count describes a call that is
    // no longer streaming — the next step's row starts from nothing.
    session.streamingToolArgumentChars.value = null;
  }
}

/// Persist all provider state, including a tool-only reply that has no
/// chat bubble. Narration keeps its original whitespace for provider replay.
void recordRoundReply(
  PromptOptimizerSession session,
  LLMResponse response, {
  required List<LLMAttachment> images,
  required bool imageDeliveryFailed,
  required int? modelDbId,
  bool deliverable = false,
}) {
  final text = response.text.trim();
  final visible = text.isNotEmpty || images.isNotEmpty || imageDeliveryFailed;
  if (!visible && response.toolCalls.isEmpty) return;
  session.history.add(
    response.toAssistantMessage(
      content: response.toolCalls.isEmpty ? text : response.text,
      deliveredImages: images,
      imageDeliveryFailed: imageDeliveryFailed,
      deliverable: deliverable,
      modelDbId: modelDbId,
    ),
  );
  if (visible) {
    session.addEntry(
      OptimizerChatEntry(
        kind: OptimizerEntryKind.assistant,
        text: text,
        generatedImages: images,
        generatedImageUnavailable: imageDeliveryFailed,
        truncated: response.outputTruncated,
        deliverable: deliverable,
        modelDbId: modelDbId,
      ),
    );
  }
}

/// Pairs a complete tool batch. Return true to stop the turn, including a
/// pause for the user's answer. Delivery of views always follows all results.
Future<bool> pairToolBatch(
  PromptOptimizerSession session,
  List<LLMToolCall> calls, {
  required Set<String> offered,
  required bool Function()? isCancelled,
  required void Function() requestImage,
  required Future<Map<String, dynamic>?> Function(
    LLMToolCall call,
    List<LLMToolCall> batch,
    List<Map<String, String>> pendingViews,
  )
  dispatch,
}) async {
  // Images requested this turn; attached after all tool results so the
  // history stays valid for providers whose tool results are text-only.
  final pendingViews = <Map<String, String>>[];

  // A question takes priority over the rest of a batch. Pair the other
  // calls as deferred without executing them: in particular, a viewed
  // image must not land between the question and the user's answer.
  // Keep the original assistant message (including provider signatures)
  // intact, and leave just one valid question unanswered.
  LLMToolCall? priorityAsk;
  if (offered.contains('ask_user')) {
    for (final call in calls) {
      if (call.name == 'ask_user' &&
          call.id.isNotEmpty &&
          AskUserQuestion.tryParse(call.arguments['questions']) != null) {
        priorityAsk = call;
        break;
      }
    }
  }

  // Every tool call in the batch MUST get a paired tool result before
  // this method returns: the assistant message (with its toolCalls) is
  // already in history, and the finally block persists whatever is
  // there. An unpaired tool call would poison the session — both
  // OpenAI-compatible and Gemini endpoints reject such a history — so
  // on cancellation the remaining calls get a synthetic "cancelled"
  // result, and a throwing tool becomes an error result instead of
  // escaping the loop.
  //
  // The ONE deliberate exception is the priority ask_user call: it
  // stays dangling and the turn returns, because its result IS the
  // user's answer. This is safe — nothing sends the history while it
  // dangles (the turn has ended), every path back into a turn pairs it
  // first (answerAskUser, resolvePendingAskUserAsFreeText, or the
  // self-healing guard at the top of runTurn). All sibling calls are
  // deferred, so only tool results can follow the owning message and
  // the user's answer still lands inside its own batch.
  var cancelledMidBatch = false;
  String? pendingAskCallId;
  for (final call in calls) {
    Map<String, dynamic> result;
    if (cancelledMidBatch || (isCancelled?.call() ?? false)) {
      cancelledMidBatch = true;
      result = {
        'status': 'cancelled',
        'message': 'The user cancelled the task before this tool ran.',
      };
    } else if (priorityAsk != null && !identical(call, priorityAsk)) {
      result = {
        'status': 'deferred',
        'message':
            'This call was deferred because ask_user paused the turn. '
            'It did not run. Reissue it after the user answers if still needed.',
      };
    } else {
      final dispatched = await dispatch(call, priorityAsk == null ? calls : [call], pendingViews);
      if (dispatched == null) {
        pendingAskCallId = call.id;
        continue; // Deliberately NO paired result — see comment above.
      }
      result = dispatched;
    }
    session.history.add(
      LLMMessage(
        role: LLMRole.tool,
        content: jsonEncode(result),
        toolCallId: call.id,
        toolName: call.name,
      ),
    );
    if (call.name == requestImageGenerationTool.name && result['status'] == 'ready') {
      requestImage();
    }
  }

  for (final view in pendingViews) {
    session.history.add(
      LLMMessage(
        role: LLMRole.user,
        userOrigin: UserMessageOrigin.viewResult,
        content:
            '${AssistantMessages.viewResultMarker} Reference image #${view['id']} (${view['name']}) is attached.',
        attachments: [viewAttachment(view['path']!)],
      ),
    );
  }

  // Stop only after the batch is fully paired and executed views are
  // attached, so the persisted history stays valid for the next turn.
  if (cancelledMidBatch) return true;
  // A staged question ends the turn: the model asked, now the user
  // answers. The resumed turn (after answerAskUser or a free-text
  // reply) gets a fresh maxTurns budget.
  return pendingAskCallId != null;
}

bool lastBatchSubmittedPrompt(List<LLMMessage> messages) {
  final deferredCalls = deferredToolCallIds(messages);
  for (final m in messages.reversed) {
    if (m.role == LLMRole.tool) continue;
    // The image a view_image in the same batch attached: part of the
    // batch's results, not a turn of the user's.
    if (m.role == LLMRole.user && m.assistantOrigin == UserMessageOrigin.viewResult) continue;
    return m.role == LLMRole.assistant &&
        m.toolCalls.any((c) => c.name == 'submit_prompt' && !deferredCalls.contains(c.id));
  }
  return false;
}
