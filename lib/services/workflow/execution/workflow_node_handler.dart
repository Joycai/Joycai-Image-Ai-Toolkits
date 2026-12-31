import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../workflow_inputs.dart';
import '../workflow_node_runner.dart';
import '../workflow_signature.dart';
import '../workflow_validator.dart';
import 'workflow_execution_context.dart';

/// One attempt. The scheduler owns the current run and commits the returned
/// state. Provider calls also checkpoint their start before any paid work.
class WorkflowNodeHandler {
  const WorkflowNodeHandler({
    required this.context,
    required this.inputs,
    required this.prev,
    required this.sig,
    required this.startedAt,
    required this.updateNode,
    required this.streamText,
  });

  final WorkflowExecutionContext context;
  final WorkflowInputs inputs;
  final WorkflowNodeRunState prev;
  final String sig;
  final DateTime startedAt;
  final Future<void> Function(WorkflowNodeRunState) updateNode;
  final void Function(String) streamText;

  WorkflowNode get node => inputs.node;
  int get attempt => prev.attempt + 1;
  int get durationMs => DateTime.now().difference(startedAt).inMilliseconds;
  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();

  Future<WorkflowNodeRunState> execute() async {
    switch (node.type) {
      case WorkflowNodeType.imageInput:
        return _imageInput();
      case WorkflowNodeType.textInput:
        return _text(node.text);
      case WorkflowNodeType.promptMerge:
        return _text(inputs.mergedPrompt);
      case WorkflowNodeType.imageMux:
        return _imageMux();
      case WorkflowNodeType.llmPrompt:
        return _llmPrompt();
      case WorkflowNodeType.imageGenerate:
        return _generate();
      case WorkflowNodeType.imageProcess:
        return _process();
      case WorkflowNodeType.outputPreview:
        return _preview();
    }
  }

  WorkflowNodeRunState _complete(WorkflowNodeArtifact artifact) => prev.copyWith(
    status: WorkflowNodeStatus.completed,
    attempt: attempt,
    inputSignature: sig,
    artifact: artifact,
    clearError: true,
    startedAt: startedAt,
    finishedAt: DateTime.now(),
  );

  WorkflowNodeRunState _text(String text) => _complete(
    WorkflowNodeArtifact(kind: 'text', text: text, contentHash: _hash(text), durationMs: 0),
  );

  WorkflowNodeRunState _imageInput() {
    final path = node.imagePath.trim();
    final diskPath = inputs.snapshotPath(path);
    if (path.isEmpty || !File(diskPath).existsSync()) {
      throw StateError('Image input file is missing.');
    }
    final fileFp = context.inputFingerprints[path] ?? WorkflowSignature.fileFingerprint(diskPath);
    return _complete(
      WorkflowNodeArtifact(
        kind: 'image',
        imagePaths: [diskPath],
        contentHash: _hash('$fileFp|${node.roleLabel.trim()}'),
        durationMs: 0,
      ),
    );
  }

  WorkflowNodeRunState _imageMux() {
    final inputFingerprints = context.inputFingerprints;
    final images = inputs.images('images');
    final collectedPaths = [for (final image in images) image.path];
    final items = [for (final image in images) image.muxItem];
    final snapshotToFingerprint = <String, String>{
      for (final entry in inputs.inputSnapshots.entries)
        if (inputFingerprints.containsKey(entry.key)) entry.value: inputFingerprints[entry.key]!,
    };
    if (collectedPaths.isEmpty) {
      throw StateError('Image mux node "${node.title}" received no images.');
    }
    final hash = sha256
        .convert(
          utf8.encode(
            [
              for (final item in items)
                () {
                  final srcNode = inputs.workflow.nodeById(item['nodeId'] as String);
                  final fp =
                      (srcNode?.type == WorkflowNodeType.imageInput
                          ? inputFingerprints[srcNode!.imagePath.trim()]
                          : null) ??
                      snapshotToFingerprint[item['path']] ??
                      inputFingerprints[item['path']] ??
                      WorkflowSignature.fileFingerprint(item['path'] as String);
                  return '$fp|${item['role'] ?? ''}';
                }(),
            ].join('||'),
          ),
        )
        .toString();
    return _complete(
      WorkflowNodeArtifact(
        kind: 'image',
        imagePaths: collectedPaths,
        contentHash: hash,
        durationMs: 0,
        items: items,
      ),
    );
  }

  WorkflowNodeRunState _preview() {
    final images = inputs.images('images');
    final paths = [for (final image in images) image.path];
    return _complete(
      WorkflowNodeArtifact(
        kind: 'image',
        imagePaths: paths,
        contentHash: _hash(paths.join('|')),
        items: [for (final image in images) image.previewItem],
      ),
    );
  }

  Future<void> _start({bool text = false}) => updateNode(
    prev.copyWith(
      status: WorkflowNodeStatus.running,
      attempt: attempt,
      inputSignature: sig,
      streamingText: text ? '' : null,
      clearError: true,
      clearPausedDraft: text,
      startedAt: startedAt,
    ),
  );

  Future<WorkflowNodeRunState> _llmPrompt() async {
    final override = node.manualPromptOverride.trim();
    if (node.lockOverride && override.isNotEmpty) {
      return _text(override)
          .copyWith(streamingText: override, manualOverrideLocked: true, clearPausedDraft: true);
    }
    final images = inputs.images('images');
    final buffer = StringBuffer();
    await _start(text: true);
    final result = await context.runner.runLlmPromptNode(
      runId: inputs.run.runId,
      node: node,
      attempt: attempt,
      instruction: inputs.instructionWithRoles(images),
      imagePaths: [for (final image in images) image.path],
      isCancelled: context.cancelled,
      onTextChunk: (chunk) {
        buffer.write(chunk);
        streamText(buffer.toString());
      },
      onLog: context.onLog,
    );
    final artifact = WorkflowNodeArtifact(
      kind: 'text',
      text: result.text,
      contentHash: _hash(result.text),
      modelLabel: result.modelLabel,
      durationMs: durationMs,
      reportedCost: result.reportedCost,
    );
    if (node.pauseForReview && !prev.manualOverrideLocked) {
      return prev.copyWith(
        status: WorkflowNodeStatus.pausedForReview,
        attempt: attempt,
        inputSignature: sig,
        artifact: artifact,
        streamingText: result.text,
        pausedPromptDraft: result.text,
        clearError: true,
        startedAt: startedAt,
      );
    }
    return _complete(artifact).copyWith(streamingText: result.text, clearPausedDraft: true);
  }

  Future<WorkflowNodeRunState> _generate() async {
    final prompt = inputs.text('prompt', node.inlinePrompt);
    final paths = [for (final image in inputs.images('references')) image.path];
    await _start();
    final result = await context.runner.runImageGenerateNode(
      runId: inputs.run.runId,
      node: node,
      attempt: attempt,
      prompt: prompt,
      referencePaths: paths,
      outputDirectory: context.outputDir,
      isCancelled: context.cancelled,
      onImageSaved: _imageSaved,
      onLog: context.onLog,
    );
    return _imageResult(result, processed: false);
  }

  Future<WorkflowNodeRunState> _process() async {
    final path = inputs.images('image').firstOrNull?.path;
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      throw StateError('Image process node "${node.title}" has no valid input image.');
    }
    await _start();
    final result = await context.runner.runImageProcessNode(
      runId: inputs.run.runId,
      node: node,
      attempt: attempt,
      sourceImagePath: path,
      instruction: inputs.text('instruction', ''),
      outputDirectory: context.outputDir,
      isCancelled: context.cancelled,
      onImageSaved: _imageSaved,
      onLog: context.onLog,
    );
    return _imageResult(result, processed: true);
  }

  void _imageSaved(File file) => context.onImage(
    file,
    _shouldNotifyGalleryForNode(inputs.workflow, node.id, skippedIds: inputs.skippedIds),
  );

  WorkflowNodeRunState _imageResult(WorkflowImageResult result, {required bool processed}) {
    final duration = durationMs;
    final hash = _hash(result.imagePaths.map(WorkflowSignature.fileFingerprint).join('|'));
    return _complete(
      WorkflowNodeArtifact(
        kind: 'image',
        imagePaths: result.imagePaths,
        contentHash: hash,
        modelLabel: result.modelLabel,
        durationMs: duration,
        reportedCost: result.reportedCost,
        layerSetId: processed ? result.layerSetId : null,
        items: [
          if (processed)
            for (var i = 0; i < result.imagePaths.length; i++)
              {
                'nodeId': node.id,
                'path': result.imagePaths[i],
                'modelLabel': result.modelLabel,
                'durationMs': duration,
                if (i < result.itemLabels.length && result.itemLabels[i].isNotEmpty)
                  'label': result.itemLabels[i],
                if (result.layerSetId != null) 'layerSetId': result.layerSetId,
              },
        ],
      ),
    );
  }

  /// Returns `false` only when [nodeId] feeds one or more transitively
  /// reachable `outputPreview` nodes and ALL of them explicitly disable
  /// `autoSaveToGallery`.
  bool _shouldNotifyGalleryForNode(
    WorkflowDocument workflow,
    String nodeId, {
    Set<String> skippedIds = const {},
  }) {
    final downstream = WorkflowValidator.reachableDownstream(workflow, nodeId);
    final downstreamOutputs = <WorkflowNode>[];
    for (final id in downstream) {
      if (id == nodeId || skippedIds.contains(id)) continue;
      final target = workflow.nodeById(id);
      if (target != null && target.type == WorkflowNodeType.outputPreview) {
        downstreamOutputs.add(target);
      }
    }
    if (downstreamOutputs.isEmpty) return true;
    return downstreamOutputs.any((n) => n.autoSaveToGallery);
  }
}
