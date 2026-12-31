import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/image_magic.dart';
import '../../models/image_processing.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../llm/generation/generation_request.dart';
import '../llm/generation/generation_schema.dart';
import '../llm/generation/generation_value.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/llm_types.dart';
import '../llm/output_spec.dart' show reportedCostOf;
import '../media/image_processing_workspace_service.dart';
import 'workflow_process_policy.dart';

typedef WorkflowProcessedImage = ({
  int slot,
  Uint8List bytes,
  String label,
  GeneratedImageLayer? layer,
});

/// Keep original provider slots aligned with their metadata, even when an
/// invalid native image is skipped during persistence.
class WorkflowProcessedImages {
  WorkflowProcessedImages._(
    this.images, {
    required this.hasLayers,
    required this.emptyReason,
    this.reportedCost,
  });

  final Iterable<WorkflowProcessedImage?> images;
  final bool hasLayers;
  final String emptyReason;
  final double? reportedCost;

  factory WorkflowProcessedImages.fromNative(LLMResponse response) {
    return WorkflowProcessedImages._(
      response.generatedImages.indexed.map((entry) {
        final (slot, bytes) = entry;
        if (imageMimeFromBytes(bytes) == null) return null;
        final meta = response.imageLayers.elementAtOrNull(slot);
        return (slot: slot, bytes: bytes, label: meta?.name ?? '', layer: meta);
      }),
      hasLayers: response.imageLayers.isNotEmpty,
      emptyReason: 'returned no valid images',
      reportedCost: response.metadata.isNotEmpty ? reportedCostOf(response.metadata) : null,
    );
  }
}

const _maxConcurrentTargets = 2;

/// One independently billed request per target. Wait for all workers before
/// publishing files, keeping request identity independent of completion order.
Future<WorkflowProcessedImages> processWorkspaceImages({
  required ImageProcessingService service,
  required WorkflowNode node,
  required String sourceImagePath,
  required String instruction,
  required String contextId,
  required bool Function() isCancelled,
  required LLMModelConfig config,
  required GenerationSchema schema,
}) async {
  final source = await service.loadSource(sourceImagePath);
  final size = node.processImageSize == '1K' ? ImageProcessingSize.s1k : ImageProcessingSize.s2k;
  final intent = GenerationRequest(
    prompt: '',
    operation: GenerationOperation.editImage,
    values: {
      'outputFormat': const GenerationValue(GenerationValueKind.choice, 'png'),
      'imageSize': GenerationValue(GenerationValueKind.choice, size.apiValue),
    },
    media: [GenerationMedia(GenerationMediaRole.source, source.path)],
    modelId: config.modelId,
    modelRowId: config.id!,
    channelRowId: config.channelId!,
    channelType: config.channelType,
    protocolId: schema.protocol?.id,
    profileId: schema.profileId,
  );
  final routeDigest = LLMDispatcher().imageProcessingRouteDigest(config);
  final targets = _workspaceTargets(node, instruction);
  final outputs = List<WorkflowProcessedImage?>.filled(targets.length, null);
  final workerCount = math.min(_maxConcurrentTargets, targets.length);
  var cursor = 0;
  Object? fatalError;

  Future<void> worker() async {
    while (cursor < targets.length) {
      if (isCancelled()) throw const LLMCancelled();
      if (fatalError != null) return;
      final index = cursor++;
      final target = targets[index];
      try {
        final png = await service.process(
          source: source,
          target: target,
          modelId: config.id!,
          cancelled: () => isCancelled() || fatalError != null,
          correction: node.processCorrection.trim(),
          imageSize: size,
          execution: (
            intent: intent,
            routeDigest: routeDigest,
            taskId: contextId,
            usageRowId: '$contextId:s${target.slot}',
          ),
        );
        final label = target.isBackground ? 'background' : target.subject;
        outputs[index] = (
          slot: target.slot,
          bytes: png,
          label: label,
          layer: node.processOperation == WorkflowImageProcessOperation.layers
              ? GeneratedImageLayer(zIndex: target.slot, name: label)
              : null,
        );
      } on LLMCancelled {
        if (fatalError != null) return;
        rethrow;
      } on Object catch (e) {
        fatalError ??= e;
        rethrow;
      }
    }
  }

  await Future.wait(List.generate(workerCount, (_) => worker()));
  if (isCancelled()) throw const LLMCancelled();

  return WorkflowProcessedImages._(
    outputs,
    hasLayers: node.processOperation == WorkflowImageProcessOperation.layers,
    emptyReason: 'produced no images',
  );
}

List<ImageProcessingTarget> _workspaceTargets(WorkflowNode node, String instruction) {
  final operation = node.processOperation;
  if (operation == WorkflowImageProcessOperation.cutout) {
    final subject = node.processSubject.trim().isNotEmpty
        ? node.processSubject.trim()
        : (instruction.trim().isNotEmpty ? instruction.trim() : 'the main subject');
    return [ImageProcessingTarget(slot: 0, subject: subject)];
  }
  final subjects = WorkflowProcessPolicy.parseProcessSubjects(node.processSubjects, instruction);
  if (operation == WorkflowImageProcessOperation.segment) {
    if (subjects.length < 2 || subjects.length > 8) {
      throw StateError('Segmentation requires between 2 and 8 subjects.');
    }
    return [
      for (var i = 0; i < subjects.length; i++)
        ImageProcessingTarget(slot: i, subject: subjects[i]),
    ];
  }
  if (subjects.length < 3 || subjects.length > 6) {
    throw StateError('Layer decomposition requires between 3 and 6 subjects.');
  }
  return [
    ImageProcessingTarget(
      slot: 0,
      subject: 'background',
      isBackground: true,
      removeSubjects: subjects,
    ),
    for (var i = 0; i < subjects.length; i++)
      ImageProcessingTarget(slot: i + 1, subject: subjects[i]),
  ];
}
