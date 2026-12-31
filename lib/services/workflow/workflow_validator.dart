import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/model_routes.dart';

import 'workflow_model_resolver.dart';
import 'workflow_process_policy.dart';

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

  // Retain the original validator entry points for existing clients.
  static const supportsImageProcessOperation = WorkflowProcessPolicy.supportsImageProcessOperation;
  static const imageProcessUsesNb3Workspace = WorkflowProcessPolicy.imageProcessUsesNb3Workspace;
  static const parseProcessSubjects = WorkflowProcessPolicy.parseProcessSubjects;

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
    for (final n in doc.nodes) {
      if (nodeById.containsKey(n.id)) {
        issues.add(
          WorkflowValidationIssue(code: WorkflowValidationCode.duplicateNodeId, nodeId: n.id),
        );
      } else {
        nodeById[n.id] = n;
      }
    }

    final waves = _validateGraph(doc, nodeById, issues);
    final topoOrder = waves.expand((wave) => wave).toList();
    final skippedNodeIds = computeSkippedNodeIds(doc, topologicalOrder: topoOrder);
    if (skippedNodeIds.length == nodeById.length) {
      issues.add(const WorkflowValidationIssue(code: WorkflowValidationCode.allNodesDisabled));
    }

    // Preserve document order, including duplicate nodes. For each node report
    // inputs before model binding, then process-specific settings.
    for (final node in doc.nodes) {
      if (skippedNodeIds.contains(node.id)) continue;
      bool connected(String portId) => doc
          .incomingEdges(node.id, portId: portId)
          .any((edge) => !skippedNodeIds.contains(edge.sourceNodeId));

      _validateInputs(node, connected, issues);
      if (node.type == WorkflowNodeType.llmPrompt ||
          node.type == WorkflowNodeType.imageGenerate ||
          node.type == WorkflowNodeType.imageProcess) {
        _validateModelBinding(
          node,
          models,
          channels,
          issues,
          generationProfiles: generationProfiles,
        );
      }
      if (node.type == WorkflowNodeType.imageProcess && !connected('instruction')) {
        _validateProcessSubjects(node, models, channels, generationProfiles, issues);
      }
    }

    return WorkflowValidationResult(
      issues: issues,
      waves: waves,
      topologicalOrder: topoOrder,
      skippedNodeIds: skippedNodeIds,
    );
  }

  static List<List<String>> _validateGraph(
    WorkflowDocument doc,
    Map<String, WorkflowNode> nodeById,
    List<WorkflowValidationIssue> issues,
  ) {
    final adjacency = <String, Set<String>>{for (final id in nodeById.keys) id: <String>{}};
    final inDegree = <String, int>{for (final id in nodeById.keys) id: 0};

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
        inDegree[dst.id] = inDegree[dst.id]! + 1;
      }
    }

    // Kahn waves start in document order and traverse neighbors in edge order.
    final waves = <List<String>>[];
    var currentWave = [
      for (final id in nodeById.keys)
        if (inDegree[id] == 0) id,
    ];
    while (currentWave.isNotEmpty) {
      waves.add(currentWave);
      final nextWave = <String>[];
      for (final id in currentWave) {
        for (final target in adjacency[id]!) {
          final degree = inDegree[target]! - 1;
          inDegree[target] = degree;
          if (degree == 0) nextWave.add(target);
        }
      }
      currentWave = nextWave;
    }

    // As before, diagnostics cover every blocked node, including descendants.
    for (final id in nodeById.keys) {
      if (inDegree[id]! > 0) {
        issues.add(WorkflowValidationIssue(code: WorkflowValidationCode.cycleDetected, nodeId: id));
      }
    }
    return waves;
  }

  static void _validateInputs(
    WorkflowNode node,
    bool Function(String) connected,
    List<WorkflowValidationIssue> issues,
  ) {
    void missing(String portId) {
      issues.add(
        WorkflowValidationIssue(
          code: WorkflowValidationCode.missingRequiredPort,
          nodeId: node.id,
          portId: portId,
        ),
      );
    }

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
        final hasA = connected('promptA') || node.inlinePromptA.trim().isNotEmpty;
        final hasB = connected('promptB') || node.inlinePromptB.trim().isNotEmpty;
        if (!hasA && !hasB) missing('promptA');
      case WorkflowNodeType.imageMux:
      case WorkflowNodeType.outputPreview:
        if (!connected('images')) missing('images');
      case WorkflowNodeType.llmPrompt:
        if (!connected('instruction') && node.inlineInstruction.trim().isEmpty) {
          missing('instruction');
        }
      case WorkflowNodeType.imageGenerate:
        if (!connected('prompt') && node.inlinePrompt.trim().isEmpty && !connected('references')) {
          missing('prompt');
        }
      case WorkflowNodeType.imageProcess:
        if (!connected('image')) missing('image');
    }
  }

  static void _validateProcessSubjects(
    WorkflowNode node,
    List<LLMModel>? models,
    List<LLMChannel>? channels,
    Map<int, String> generationProfiles,
    List<WorkflowValidationIssue> issues,
  ) {
    final op = node.processOperation;
    final count = node.processSubjects.length;
    if (op == WorkflowImageProcessOperation.segment) {
      if (count >= 2 && count <= 8) return;
    } else if (op == WorkflowImageProcessOperation.layers) {
      if (count >= 3 && count <= 6) return;
      final model = models == null ? null : resolveWorkflowModel(node, models);
      final channel = model == null ? null : _channelFor(model, channels);
      final requiresSubjects = model != null && channel != null
          ? imageProcessUsesNb3Workspace(
              model: model,
              channel: channel,
              operation: op,
              generationProfile: model.id != null ? generationProfiles[model.id!] : null,
            )
          : count != 0;
      if (!requiresSubjects) return;
    } else {
      return;
    }
    issues.add(
      WorkflowValidationIssue(code: WorkflowValidationCode.invalidProcessSubjects, nodeId: node.id),
    );
  }

  static LLMChannel? _channelFor(LLMModel model, List<LLMChannel>? channels) =>
      channels?.where((channel) => channel.id == model.channelId).firstOrNull;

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
    final model = resolveWorkflowModel(node, models);
    if (model == null) {
      issues.add(
        WorkflowValidationIssue(code: WorkflowValidationCode.missingModel, nodeId: node.id),
      );
      return;
    }
    if (channels == null) return;
    final channel = _channelFor(model, channels);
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
