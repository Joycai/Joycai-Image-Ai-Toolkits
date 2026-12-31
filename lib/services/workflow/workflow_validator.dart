import '../../models/image_processing.dart';
import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/llm_types.dart';
import '../llm/model_routes.dart';

enum WorkflowValidationCode {
  emptyWorkflow,
  allNodesDisabled,
  duplicateNodeId,
  cycleDetected,
  danglingEdge,
  incompatiblePort,
  missingRequiredPort,
  missingImageInput,
  missingTextInput,
  missingModel,
  missingChannel,
  missingRoute,
  unsupportedOperation,
  invalidProcessSubjects,
}

class WorkflowValidationIssue {
  const WorkflowValidationIssue({
    required this.code,
    this.nodeId,
    this.edgeId,
    this.portId,
    this.isError = true,
  });

  final WorkflowValidationCode code;
  final String? nodeId;
  final String? edgeId;
  final String? portId;
  final bool isError;
}

class WorkflowValidationResult {
  WorkflowValidationResult({
    List<WorkflowValidationIssue> issues = const [],
    List<List<String>> waves = const [],
    List<String> topologicalOrder = const [],
    Set<String> skippedNodeIds = const {},
  }) : issues = List.unmodifiable(issues),
       waves = List.unmodifiable(waves.map(List<String>.unmodifiable)),
       topologicalOrder = List.unmodifiable(topologicalOrder),
       skippedNodeIds = Set.unmodifiable(skippedNodeIds);

  final List<WorkflowValidationIssue> issues;
  final List<List<String>> waves;
  final List<String> topologicalOrder;
  final Set<String> skippedNodeIds;

  bool get isValid => !issues.any((i) => i.isError);

  List<WorkflowValidationIssue> issuesForNode(String nodeId) => [
    for (final issue in issues)
      if (issue.nodeId == nodeId) issue,
  ];
}

/// Validates workflow DAG structure, port compatibility, cycles, required
/// inputs, and model routes via [LLMDispatcher] (no model-ID sniffing).
class WorkflowValidator {
  const WorkflowValidator._();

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

  static WorkflowValidationResult validate(
    WorkflowDocument doc, {
    List<LLMModel>? models,
    List<LLMChannel>? channels,
    Map<int, String> generationProfiles = const {},
  }) {
    final issues = <WorkflowValidationIssue>[];
    if (doc.nodes.isEmpty) {
      issues.add(const WorkflowValidationIssue(code: WorkflowValidationCode.emptyWorkflow));
      return WorkflowValidationResult(issues: issues);
    }

    final nodeById = <String, WorkflowNode>{};
    final duplicateIds = <String>{};
    for (final n in doc.nodes) {
      if (nodeById.containsKey(n.id)) {
        duplicateIds.add(n.id);
        issues.add(
          WorkflowValidationIssue(code: WorkflowValidationCode.duplicateNodeId, nodeId: n.id),
        );
      } else {
        nodeById[n.id] = n;
      }
    }

    // Validate edges first.
    final adjacency = <String, Set<String>>{for (final n in nodeById.values) n.id: <String>{}};
    final inDegree = <String, int>{for (final n in nodeById.values) n.id: 0};

    for (final edge in doc.edges) {
      final src = nodeById[edge.sourceNodeId];
      final dst = nodeById[edge.targetNodeId];
      if (src == null || dst == null) {
        issues.add(
          WorkflowValidationIssue(
            code: WorkflowValidationCode.danglingEdge,
            edgeId: edge.id,
            nodeId: dst?.id ?? src?.id,
          ),
        );
        continue;
      }
      final srcPort = workflowPortById(src.type, edge.sourcePortId, WorkflowPortDirection.output);
      final dstPort = workflowPortById(dst.type, edge.targetPortId, WorkflowPortDirection.input);
      if (srcPort == null || dstPort == null) {
        issues.add(
          WorkflowValidationIssue(
            code: WorkflowValidationCode.danglingEdge,
            edgeId: edge.id,
            nodeId: dst.id,
            portId: edge.targetPortId,
          ),
        );
        continue;
      }
      if (!isWorkflowPortCompatible(srcPort.type, dstPort.type)) {
        issues.add(
          WorkflowValidationIssue(
            code: WorkflowValidationCode.incompatiblePort,
            edgeId: edge.id,
            nodeId: dst.id,
            portId: dstPort.id,
          ),
        );
        continue;
      }
      if (adjacency[src.id]!.add(dst.id)) {
        inDegree[dst.id] = (inDegree[dst.id] ?? 0) + 1;
      }
    }

    // Kahn topological wave sort.
    final uniqueNodes = nodeById.values.toList();
    final waves = <List<String>>[];
    final topoOrder = <String>[];
    var currentWave = [
      for (final node in uniqueNodes)
        if ((inDegree[node.id] ?? 0) == 0) node.id,
    ];
    while (currentWave.isNotEmpty) {
      waves.add(List.of(currentWave));
      topoOrder.addAll(currentWave);
      final nextWave = <String>[];
      for (final id in currentWave) {
        for (final target in adjacency[id] ?? const <String>{}) {
          final deg = (inDegree[target] ?? 1) - 1;
          inDegree[target] = deg;
          if (deg == 0) nextWave.add(target);
        }
      }
      currentWave = nextWave;
    }

    if (topoOrder.length != uniqueNodes.length) {
      final cycleNodes = uniqueNodes.map((n) => n.id).where((id) => !topoOrder.contains(id));
      for (final id in cycleNodes) {
        issues.add(WorkflowValidationIssue(code: WorkflowValidationCode.cycleDetected, nodeId: id));
      }
    }

    // Compute disabled / downstream-skipped nodes before per-node checks.
    final skippedNodeIds = computeSkippedNodeIds(doc, topologicalOrder: topoOrder);
    if (doc.nodes.isNotEmpty && skippedNodeIds.length == nodeById.length) {
      issues.add(const WorkflowValidationIssue(code: WorkflowValidationCode.allNodesDisabled));
    }

    bool hasActiveEdge(String nodeId, String portId) => doc
        .incomingEdges(nodeId, portId: portId)
        .any((e) => !skippedNodeIds.contains(e.sourceNodeId));

    // Per-node required inputs & optional model route check.
    for (final node in doc.nodes) {
      if (skippedNodeIds.contains(node.id)) continue;
      switch (node.type) {
        case WorkflowNodeType.imageInput:
          if (node.imagePath.trim().isEmpty) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingImageInput,
                nodeId: node.id,
                isError: false,
              ),
            );
          }
        case WorkflowNodeType.textInput:
          if (node.text.trim().isEmpty) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingTextInput,
                nodeId: node.id,
                isError: false,
              ),
            );
          }
        case WorkflowNodeType.promptMerge:
          final hasA = hasActiveEdge(node.id, 'promptA') || node.inlinePromptA.trim().isNotEmpty;
          final hasB = hasActiveEdge(node.id, 'promptB') || node.inlinePromptB.trim().isNotEmpty;
          if (!hasA && !hasB) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingRequiredPort,
                nodeId: node.id,
                portId: 'promptA',
              ),
            );
          }
        case WorkflowNodeType.imageMux:
          final hasImagesEdge = hasActiveEdge(node.id, 'images');
          if (!hasImagesEdge) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingRequiredPort,
                nodeId: node.id,
                portId: 'images',
              ),
            );
          }
        case WorkflowNodeType.llmPrompt:
          final hasInstructionEdge = hasActiveEdge(node.id, 'instruction');
          if (!hasInstructionEdge && node.inlineInstruction.trim().isEmpty) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingRequiredPort,
                nodeId: node.id,
                portId: 'instruction',
              ),
            );
          }
          _validateModelBinding(
            node,
            models,
            channels,
            issues,
            generationProfiles: generationProfiles,
          );
        case WorkflowNodeType.imageGenerate:
          final hasPromptEdge = hasActiveEdge(node.id, 'prompt');
          final hasRefEdge = hasActiveEdge(node.id, 'references');
          if (!hasPromptEdge && node.inlinePrompt.trim().isEmpty && !hasRefEdge) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingRequiredPort,
                nodeId: node.id,
                portId: 'prompt',
              ),
            );
          }
          _validateModelBinding(
            node,
            models,
            channels,
            issues,
            generationProfiles: generationProfiles,
          );
        case WorkflowNodeType.imageProcess:
          final hasImageEdge = hasActiveEdge(node.id, 'image');
          if (!hasImageEdge) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingRequiredPort,
                nodeId: node.id,
                portId: 'image',
              ),
            );
          }
          _validateModelBinding(
            node,
            models,
            channels,
            issues,
            generationProfiles: generationProfiles,
          );
          final hasInstructionEdge = hasActiveEdge(node.id, 'instruction');
          if (!hasInstructionEdge) {
            final op = node.processOperation;
            final subjects = node.processSubjects;
            if (op == WorkflowImageProcessOperation.segment &&
                (subjects.length < 2 || subjects.length > 8)) {
              issues.add(
                WorkflowValidationIssue(
                  code: WorkflowValidationCode.invalidProcessSubjects,
                  nodeId: node.id,
                ),
              );
            } else if (op == WorkflowImageProcessOperation.layers) {
              var requiresSubjects = subjects.isNotEmpty;
              if (models != null && channels != null) {
                final model = _resolveModel(node, models);
                final channel = model == null
                    ? null
                    : channels.cast<LLMChannel?>().firstWhere(
                        (c) => c?.id == model.channelId,
                        orElse: () => null,
                      );
                if (model != null && channel != null) {
                  requiresSubjects = imageProcessUsesNb3Workspace(
                    model: model,
                    channel: channel,
                    operation: op,
                    generationProfile: model.id != null ? generationProfiles[model.id!] : null,
                  );
                }
              }
              if (requiresSubjects && (subjects.length < 3 || subjects.length > 6)) {
                issues.add(
                  WorkflowValidationIssue(
                    code: WorkflowValidationCode.invalidProcessSubjects,
                    nodeId: node.id,
                  ),
                );
              }
            }
          }
        case WorkflowNodeType.outputPreview:
          final hasImagesEdge = hasActiveEdge(node.id, 'images');
          if (!hasImagesEdge) {
            issues.add(
              WorkflowValidationIssue(
                code: WorkflowValidationCode.missingRequiredPort,
                nodeId: node.id,
                portId: 'images',
              ),
            );
          }
      }
    }

    return WorkflowValidationResult(
      issues: issues,
      waves: waves,
      topologicalOrder: topoOrder,
      skippedNodeIds: skippedNodeIds,
    );
  }

  static void _validateModelBinding(
    WorkflowNode node,
    List<LLMModel>? models,
    List<LLMChannel>? channels,
    List<WorkflowValidationIssue> issues, {
    Map<int, String> generationProfiles = const {},
  }) {
    if (models == null) {
      if (node.modelDbId == null && node.modelIdFallback.isEmpty) {
        issues.add(
          WorkflowValidationIssue(code: WorkflowValidationCode.missingModel, nodeId: node.id),
        );
      }
      return;
    }
    final model = _resolveModel(node, models);
    if (model == null) {
      issues.add(
        WorkflowValidationIssue(code: WorkflowValidationCode.missingModel, nodeId: node.id),
      );
      return;
    }
    if (channels == null) return;
    final channel = channels.cast<LLMChannel?>().firstWhere(
      (c) => c?.id == model.channelId,
      orElse: () => null,
    );
    if (channel == null) {
      issues.add(
        WorkflowValidationIssue(code: WorkflowValidationCode.missingChannel, nodeId: node.id),
      );
      return;
    }
    final routed = RoutedChannel.forModel(channel, model);
    if (routed.missing) {
      issues.add(
        WorkflowValidationIssue(code: WorkflowValidationCode.missingRoute, nodeId: node.id),
      );
      return;
    }
    final profile = model.id != null ? generationProfiles[model.id!] : null;
    if (node.type == WorkflowNodeType.imageGenerate) {
      // Confirm schema resolution succeeds without sniffing model ids here.
      LLMDispatcher.generationSchemaFor(
        channelType: routed.channelType,
        modelId: model.modelId,
        tag: model.tag,
        wireProtocol: routed.wireProtocol,
        profile: profile,
      );
    } else if (node.type == WorkflowNodeType.imageProcess) {
      if (!supportsImageProcessOperation(
        model: model,
        channel: channel,
        operation: node.processOperation,
        generationProfile: profile,
      )) {
        issues.add(
          WorkflowValidationIssue(
            code: WorkflowValidationCode.unsupportedOperation,
            nodeId: node.id,
          ),
        );
      }
    }
  }

  static LLMModel? _resolveModel(WorkflowNode node, List<LLMModel> models) {
    if (node.modelDbId != null) {
      for (final m in models) {
        if (m.id == node.modelDbId) return m;
      }
    }
    if (node.modelIdFallback.isNotEmpty) {
      for (final m in models) {
        if (m.modelId == node.modelIdFallback) return m;
      }
    }
    return null;
  }

  /// Returns true if adding an edge from [sourceNodeId] to [targetNodeId]
  /// would introduce a cycle (or self-loop).
  static bool wouldCreateCycle(WorkflowDocument doc, String sourceNodeId, String targetNodeId) {
    if (sourceNodeId == targetNodeId) return true;
    final visited = <String>{};
    final stack = <String>[targetNodeId];
    while (stack.isNotEmpty) {
      final current = stack.removeLast();
      if (current == sourceNodeId) return true;
      if (!visited.add(current)) continue;
      for (final edge in doc.outgoingEdges(current)) {
        stack.add(edge.targetNodeId);
      }
    }
    return false;
  }

  /// Computes nodes that will be skipped because they are disabled or depend on
  /// disabled upstream nodes.
  ///
  /// For multi-branch `outputPreview` sinks, the sink remains active as long as
  /// at least one incoming branch is active, and is skipped only when every
  /// incoming branch is skipped.
  static Set<String> computeSkippedNodeIds(WorkflowDocument doc, {List<String>? topologicalOrder}) {
    if (doc.nodes.isEmpty) return const {};
    final nodeById = <String, WorkflowNode>{for (final n in doc.nodes) n.id: n};
    final skipped = <String>{
      for (final node in nodeById.values)
        if (!node.enabled) node.id,
    };

    var changed = true;
    while (changed) {
      changed = false;
      for (final node in nodeById.values) {
        if (skipped.contains(node.id)) continue;
        final incoming = doc.incomingEdges(node.id);
        if (incoming.isEmpty) continue;
        final shouldSkip = node.type == WorkflowNodeType.outputPreview
            ? incoming.every((e) => skipped.contains(e.sourceNodeId))
            : incoming.any((e) => skipped.contains(e.sourceNodeId));
        if (shouldSkip && skipped.add(node.id)) {
          changed = true;
        }
      }
    }

    return Set<String>.unmodifiable(skipped);
  }

  /// All nodes reachable from [startNodeId], inclusive.
  static Set<String> reachableDownstream(WorkflowDocument doc, String startNodeId) {
    final result = <String>{};
    final stack = <String>[startNodeId];
    while (stack.isNotEmpty) {
      final current = stack.removeLast();
      if (!result.add(current)) continue;
      for (final edge in doc.outgoingEdges(current)) {
        stack.add(edge.targetNodeId);
      }
    }
    return result;
  }

  /// All upstream ancestors of [targetNodeId], inclusive.
  static Set<String> reachableUpstream(WorkflowDocument doc, String targetNodeId) {
    final result = <String>{};
    final stack = <String>[targetNodeId];
    while (stack.isNotEmpty) {
      final current = stack.removeLast();
      if (!result.add(current)) continue;
      for (final edge in doc.incomingEdges(current)) {
        stack.add(edge.sourceNodeId);
      }
    }
    return result;
  }

  /// Computes a clean left-to-right layered layout using Kahn waves.
  static WorkflowDocument autoLayoutWaves(
    WorkflowDocument doc, {
    double startX = 48,
    double startY = 48,
    double columnSpacing = 320,
    double rowSpacing = 220,
  }) {
    final result = validate(doc);
    if (result.waves.isEmpty) return doc;
    final maxWaveSize = result.waves.fold<int>(1, (m, w) => w.length > m ? w.length : m);
    final totalHeight = (maxWaveSize - 1) * rowSpacing;
    final positions = <String, (double, double)>{};
    for (var col = 0; col < result.waves.length; col++) {
      final wave = result.waves[col];
      final colHeight = (wave.length - 1) * rowSpacing;
      final topOffset = startY + (totalHeight - colHeight) / 2;
      for (var row = 0; row < wave.length; row++) {
        positions[wave[row]] = (startX + col * columnSpacing, topOffset + row * rowSpacing);
      }
    }
    final nextNodes = [
      for (final node in doc.nodes)
        if (positions[node.id] case final pos?) node.copyWith(x: pos.$1, y: pos.$2) else node,
    ];
    return doc.copyWith(nodes: nextNodes, updatedAt: DateTime.now());
  }
}
