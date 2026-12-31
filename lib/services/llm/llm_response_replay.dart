import 'llm_types.dart';

/// Shared by every tool loop. A response can carry opaque provider state
/// even without a tool call (for example, a server-side search).
extension LLMResponseReplay on LLMResponse {
  /// Every protocol normalizes an output-token cutoff to this finish reason.
  /// Even syntactically valid arguments may be incomplete in such a reply.
  bool get outputTruncated => metadata['finish_reason'] == 'length';

  LLMMessage toAssistantMessage({
    String? content,
    List<LLMAttachment> deliveredImages = const [],
    bool imageDeliveryFailed = false,
    bool deliverable = false,
    int? modelDbId,
  }) => LLMMessage(
    role: LLMRole.assistant,
    content: content ?? text,
    generatedImages: deliveredImages,
    generatedImageUnavailable: imageDeliveryFailed,
    reasoningContent: reasoningContent,
    reasoningFieldName: reasoningFieldName,
    reasoningSignature: reasoningSignature,
    rawThinkingBlocks: rawThinkingBlocks,
    rawThinkingModelId: rawThinkingModelId,
    rawContentBlocks: rawContentBlocks,
    rawModelParts: rawModelParts,
    rawResponseItems: rawResponseItems,
    rawInteractionSteps: rawInteractionSteps,
    interactionId: interactionId,
    responsesSession: responsesSession,
    toolCalls: toolCalls,
    truncated: outputTruncated,
    deliverable: deliverable,
    modelDbId: modelDbId,
  );
}
