import 'dart:typed_data';

import '../llm_types.dart';

/// One streamed request, assembled into a whole [LLMResponse].
///
/// [cancelled] is true when the caller withdrew mid-stream. The partial
/// reply is still returned — its usage has to be recorded, since whatever
/// arrived was generated and billed — and it is the caller's job to throw
/// [LLMCancelled] instead of using it.
Future<({LLMResponse response, bool cancelled})> collectStreamResponse(
  LLMModelConfig config,
  Stream<LLMResponseChunk> stream, {
  required bool toolBearing,
  required bool Function()? isCancelled,
  required void Function(String msg, {String level}) log,
  void Function(int chars)? onToolArgumentChars,
  required void Function(Map<String, dynamic>)? onHostedImageEvidence,
}) async {
  String accumulatedText = '';
  String accumulatedReasoning = '';
  String fieldReasoning = '';
  String? reasoningFieldName;
  final List<Uint8List> accumulatedImages = [];
  final List<GeneratedImageLayer?> accumulatedLayers = [];
  final List<LLMToolCall> accumulatedToolCalls = [];
  Map<String, dynamic>? finalMetadata;
  List<Map<String, dynamic>>? rawThinkingBlocks;
  List<Map<String, dynamic>>? rawContentBlocks;
  List<Map<String, dynamic>>? rawModelParts;
  List<Map<String, dynamic>>? rawResponseItems;
  List<Map<String, dynamic>>? rawInteractionSteps;
  String? interactionId;
  ResponsesSessionLink? responsesSession;
  String? reasoningSignature;

  var cancelledMidStream = false;
  await for (final chunk in stream) {
    final chunkMetadata = chunk.metadata;
    if (chunkMetadata != null && chunkMetadata.containsKey(responsesHostedImagesKey)) {
      finalMetadata = mergeChunkMetadata(finalMetadata, chunkMetadata);
      onHostedImageEvidence?.call(finalMetadata!);
    }
    if (isCancelled?.call() ?? false) {
      // Leaving the loop is the abort. `await for` cancels its
      // subscription on break, which propagates to the response
      // stream and drops this request's connection — the only
      // interruption available while the client itself is pooled.
      cancelledMidStream = true;
      break;
    }
    if (chunk.reasoningPart != null) {
      // Surfaced to the console and kept for replay, but never glued
      // into the deliverable — that must not contain the chain of
      // thought.
      accumulatedReasoning += chunk.reasoningPart!;
      // The part that arrived under a wire field is kept apart: it is the
      // only reasoning with an echo obligation, and inline `<think>` text
      // folded into it would be sent back under that field's name
      // (reasoning 03 §6 rule 3).
      if (chunk.reasoningFieldName != null) {
        fieldReasoning += chunk.reasoningPart!;
      }
      log('[AI thinking]: ${chunk.reasoningPart}', level: 'DEBUG');
    }
    // The ①/C2 echo-back key, carried per chunk — losing it here is
    // what silently dropped tool-turn reasoning from replayed history
    // and broke DeepSeek's echo-back contract once tool-bearing
    // requests started streaming. ④ never sets it, so its history
    // keeps a null field name and the ① payload builder does not
    // invent a key for a signed-block obligation.
    if (chunk.reasoningFieldName != null) {
      reasoningFieldName = chunk.reasoningFieldName;
    }
    if (chunk.textPart != null) {
      accumulatedText += chunk.textPart!;
      // A tool-bearing caller is an agent loop: it consumes whole
      // responses, and its console is a transcript rather than a live
      // feed. Logging every fragment would bury that transcript under
      // hundreds of lines, so the text goes out once at the end
      // exactly as the standard path does it.
      if (!toolBearing) {
        log('[AI]: ${chunk.textPart}');
      }
    }
    if (chunk.imagePart != null) {
      accumulatedImages.add(chunk.imagePart!);
      accumulatedLayers.add(chunk.imageLayer);
    }
    // Collected rather than ignored: a dropped tool call reads to the
    // caller as "the model chose to answer directly", which is the one
    // failure mode an agent loop cannot detect.
    if (chunk.toolCallPart != null) {
      accumulatedToolCalls.add(chunk.toolCallPart!);
    }
    // The replay carriers arrive once, whole, at stream end — a
    // tool-calling turn replayed without them is an incomplete
    // thinking history, which ④ silently strips rather than rejects;
    // a server-tool turn replayed without its content array loses the
    // search and cannot be continued.
    if (chunk.rawThinkingBlocks != null) {
      rawThinkingBlocks = chunk.rawThinkingBlocks;
    }
    if (chunk.rawContentBlocks != null) {
      rawContentBlocks = chunk.rawContentBlocks;
    }
    if (chunk.rawModelParts != null) {
      rawModelParts = chunk.rawModelParts;
    }
    if (chunk.rawResponseItems != null) {
      rawResponseItems = chunk.rawResponseItems;
    }
    if (chunk.rawInteractionSteps != null) {
      rawInteractionSteps = chunk.rawInteractionSteps;
    }
    responsesSession = chunk.responsesSession ?? responsesSession;
    if (chunk.interactionId != null) {
      interactionId = chunk.interactionId;
    }
    if (chunk.reasoningSignature != null) {
      reasoningSignature = chunk.reasoningSignature;
    }
    if (chunk.toolArgumentChars != null) {
      onToolArgumentChars?.call(chunk.toolArgumentChars!);
    }
    // Merged, not replaced: ③ can send a trailing usage-only chunk after
    // the one that carried `finishReason`, and replacing lost the finish —
    // a `content_filter` among them, which then passed as success.
    if (chunkMetadata == null || !chunkMetadata.containsKey(responsesHostedImagesKey)) {
      finalMetadata = mergeChunkMetadata(finalMetadata, chunkMetadata);
    }
  }

  if (toolBearing && accumulatedText.isNotEmpty) {
    log('[AI]: $accumulatedText');
  }

  final response = LLMResponse(
    text: accumulatedText,
    generatedImages: accumulatedImages,
    imageLayers: accumulatedLayers.any((l) => l != null) ? accumulatedLayers : const [],
    metadata: finalMetadata ?? {},
    toolCalls: accumulatedToolCalls,
    // With a native reasoning field present, the response carries that
    // field's text alone — it is what the next request echoes under
    // [reasoningFieldName]. Inline `<think>` reasoning is then console-only.
    reasoningContent: fieldReasoning.isNotEmpty
        ? fieldReasoning
        : (accumulatedReasoning.isEmpty ? null : accumulatedReasoning),
    reasoningFieldName: fieldReasoning.isEmpty ? null : reasoningFieldName,
    reasoningSignature: reasoningSignature,
    rawThinkingBlocks: rawThinkingBlocks,
    rawContentBlocks: rawContentBlocks,
    rawModelParts: rawModelParts,
    rawResponseItems: cancelledMidStream ? null : rawResponseItems,
    rawInteractionSteps: rawInteractionSteps,
    interactionId: interactionId,
    responsesSession: cancelledMidStream ? null : responsesSession,
    // The producer of every replay carrier this turn captured: ④'s blocks,
    // a ①/DashScope reasoning field, ③'s raw parts and thought signatures,
    // ②'s output items, Interactions' raw steps and stored interaction id.
    // The payload builders echo them only to the same model (reasoning 03
    // §5 rule 2) — a DeepSeek `reasoning_content` sent on to official
    // OpenAI is a 400, to a relay a bill.
    rawThinkingModelId:
        rawThinkingBlocks != null ||
            rawContentBlocks != null ||
            rawModelParts != null ||
            rawResponseItems != null ||
            rawInteractionSteps != null ||
            interactionId != null ||
            fieldReasoning.isNotEmpty ||
            accumulatedToolCalls.any((c) => c.thoughtSignature != null)
        ? config.modelId
        : null,
  );

  return (response: response, cancelled: cancelledMidStream);
}

/// [previous] metadata with [next]'s folded in, as one stream's chunks
/// arrive.
///
/// Later non-null values win — usage counters grow as a stream goes on, and
/// the last report is the complete one. Two things are never lost to a
/// later chunk: a key the later chunk simply does not carry (a ③ usage-only
/// chunk has no `finishReason`), and a `content_filter` finish once seen —
/// interception is sticky, and a later `STOP` must not turn blocked output
/// back into a success (errors 06 §2.3).
Map<String, dynamic>? mergeChunkMetadata(
  Map<String, dynamic>? previous,
  Map<String, dynamic>? next,
) {
  if (next == null) return previous;
  if (previous == null) return Map<String, dynamic>.of(next);
  final merged = Map<String, dynamic>.of(previous);
  final blocked = previous['finish_reason'] == contentFilterFinishReason;
  next.forEach((key, value) {
    if (value == null) return;
    if (blocked && (key == 'finish_reason' || key == 'finish_reason_raw')) {
      return;
    }
    merged[key] = value;
  });
  return merged;
}
