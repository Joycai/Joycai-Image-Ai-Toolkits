import '../../models/image_processing.dart';
import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/llm_types.dart';
import '../llm/model_routes.dart';

import 'workflow_model_resolver.dart';

/// One capability and model-selection policy for templates, editing and execution.
abstract final class WorkflowProcessPolicy {
  static List<LLMModel> eligibleModels({
    required Iterable<LLMModel> models,
    required List<LLMChannel> channels,
    required String? Function(int?) profileFor,
    WorkflowImageProcessOperation operation = WorkflowImageProcessOperation.cutout,
  }) => [
    for (final model in models)
      if (channels.any(
        (channel) =>
            channel.id == model.channelId &&
            supportsImageProcessOperation(
              model: model,
              channel: channel,
              operation: operation,
              generationProfile: profileFor(model.id),
            ),
      ))
        model,
  ];

  static Map<String, dynamic> operationPatch(
    WorkflowNode node,
    WorkflowImageProcessOperation operation,
    List<LLMModel> eligible,
  ) {
    final model = resolveWorkflowModel(node, eligible) ?? eligible.firstOrNull;
    return {
      'operation': operation.name,
      'imageSize': operation.resolveSize(node.processImageSize),
      'modelDbId': model?.id,
      'modelIdFallback': model?.modelId ?? '',
    };
  }

  /// Returns true when [model] on [channel] executes [operation] through the
  /// NB3 prompt-driven image processing workspace ([LLMDispatcher.imageProcessingModes]).
  static bool imageProcessUsesNb3Workspace({
    required LLMModel model,
    required LLMChannel channel,
    required WorkflowImageProcessOperation operation,
    String? generationProfile,
  }) {
    if (operation == WorkflowImageProcessOperation.upscale) return false;
    final routed = RoutedChannel.forModel(channel, model);
    if (routed.missing) return false;
    final config = LLMModelConfig(
      modelId: model.modelId,
      id: model.id,
      channelId: channel.id,
      channelType: routed.channelType,
      endpoint: routed.endpoint,
      apiKey: channel.apiKey,
      tag: model.tag,
      wireProtocol: routed.wireProtocol,
      faceBases: routed.faceBases,
      generationProfile: generationProfile,
    );
    final modes = LLMDispatcher().imageProcessingModes(config);
    return switch (operation) {
      WorkflowImageProcessOperation.cutout => modes.contains(ImageProcessingMode.cutout),
      WorkflowImageProcessOperation.segment => modes.contains(ImageProcessingMode.segment),
      WorkflowImageProcessOperation.layers => modes.contains(ImageProcessingMode.layers),
      WorkflowImageProcessOperation.upscale => false,
    };
  }

  /// Checks whether [model] on [channel] supports [operation] via
  /// [LLMDispatcher] and [GenerationSchema] (zero model-ID sniffing).
  static bool supportsImageProcessOperation({
    required LLMModel model,
    required LLMChannel channel,
    required WorkflowImageProcessOperation operation,
    String? generationProfile,
  }) {
    final routed = RoutedChannel.forModel(channel, model);
    if (routed.missing) return false;
    if (imageProcessUsesNb3Workspace(
      model: model,
      channel: channel,
      operation: operation,
      generationProfile: generationProfile,
    )) {
      return true;
    }
    final schema = LLMDispatcher.generationSchemaFor(
      channelType: routed.channelType,
      modelId: model.modelId,
      tag: model.tag,
      wireProtocol: routed.wireProtocol,
      profile: generationProfile,
    );
    final imageTaskOptions = schema.params
        .where((p) => p.key == 'imageTask')
        .firstOrNull
        ?.legacy
        .options
        .map((o) => o.value)
        .toSet();
    if (imageTaskOptions == null || imageTaskOptions.isEmpty) return false;
    return switch (operation) {
      WorkflowImageProcessOperation.cutout => imageTaskOptions.contains('transparent'),
      WorkflowImageProcessOperation.upscale => imageTaskOptions.contains('upscale'),
      WorkflowImageProcessOperation.segment => false,
      WorkflowImageProcessOperation.layers => imageTaskOptions.contains('layers'),
    };
  }

  /// Resolves subjects list from configured [configured] entries or by splitting
  /// an optional [incomingInstruction] string on newlines / commas.
  static List<String> parseProcessSubjects(List<String> configured, String? incomingInstruction) {
    final cleaned = [
      for (final item in configured)
        if (item.trim().isNotEmpty) item.trim(),
    ];
    if (cleaned.isNotEmpty) return cleaned;
    if (incomingInstruction == null || incomingInstruction.trim().isEmpty) {
      return const [];
    }
    return [
      for (final part in incomingInstruction.split(RegExp(r'[\r\n,，、]+')))
        if (part.trim().isNotEmpty) part.trim(),
    ];
  }
}
