import '../../models/workflow/workflow_edge.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../../models/workflow/workflow_run.dart';

/// A single projected image. Its role and output metadata travel with its
/// path so filtering a failed branch never shifts the numbering of role notes.
class WorkflowImageInput {
  const WorkflowImageInput(this.edge, this.artifact, this.path, this.role);

  final WorkflowEdge edge;
  final WorkflowNodeArtifact artifact;
  final String path;
  final String role;

  Map<String, dynamic> get muxItem => {
    'edgeId': edge.id,
    'nodeId': edge.sourceNodeId,
    'path': path,
    if (role.isNotEmpty) 'role': role,
  };

  Map<String, dynamic> get previewItem => {
    'nodeId': edge.sourceNodeId,
    'path': path,
    'modelLabel': artifact.modelLabel,
    'durationMs': artifact.durationMs,
    'reportedCost': artifact.reportedCost,
    if (artifact.layerSetId != null) 'layerSetId': artifact.layerSetId,
  };
}

/// Reads the completed upstream artifacts of a node at the start of its wave.
class WorkflowInputs {
  const WorkflowInputs(
    this.workflow,
    this.run,
    this.node, {
    this.skippedIds = const {},
    this.inputSnapshots = const {},
  });

  final WorkflowDocument workflow;
  final WorkflowRunDocument run;
  final WorkflowNode node;
  final Set<String> skippedIds;
  final Map<String, String> inputSnapshots;

  String snapshotPath(String path) => inputSnapshots[path.trim()] ?? path.trim();

  WorkflowNodeArtifact? _artifact(WorkflowEdge edge) {
    if (skippedIds.contains(edge.sourceNodeId)) return null;
    final state = run.stateOf(edge.sourceNodeId);
    return state.succeeded ? state.artifact : null;
  }

  String text(String portId, String fallback) {
    final incoming = workflow.incomingEdges(node.id, portId: portId);
    // A wired port must never resurrect hidden inline text on failure.
    if (incoming.isEmpty) return fallback;
    return [
      for (final edge in incoming)
        if (_artifact(edge)?.text.trim() case final text? when text.isNotEmpty) text,
    ].join('\n\n');
  }

  String get mergedPrompt => WorkflowNode.mergePromptTexts(
    text('promptA', node.inlinePromptA),
    text('promptB', node.inlinePromptB),
    node.promptMergeResolvedSeparator,
  );

  List<WorkflowImageInput> images(String portId) {
    final inputs = <WorkflowImageInput>[];
    final notes = node.muxRoleNotes;
    for (final edge in workflow.incomingEdges(node.id, portId: portId)) {
      final artifact = _artifact(edge);
      if (artifact == null) continue;
      final source = workflow.nodeById(edge.sourceNodeId);
      final paths = source?.type == WorkflowNodeType.imageProcess && edge.sourcePortId == 'image'
          ? artifact.imagePaths.take(1)
          : artifact.imagePaths;
      final override = notes[edge.id]?.trim() ?? '';
      for (final (index, rawPath) in paths.indexed) {
        if (rawPath.trim().isEmpty) continue;
        final role = source?.type == WorkflowNodeType.imageMux && index < artifact.items.length
            ? artifact.items[index]['role']?.toString().trim() ?? ''
            : source?.roleLabel.trim() ?? '';
        inputs.add(
          WorkflowImageInput(
            edge,
            artifact,
            snapshotPath(rawPath),
            override.isEmpty ? role : override,
          ),
        );
      }
    }
    return inputs;
  }

  String instructionWithRoles(List<WorkflowImageInput> images) {
    final instruction = text('instruction', node.inlineInstruction);
    final roles = [
      for (final (index, image) in images.indexed)
        if (image.role.isNotEmpty) '[${index + 1}] ${image.role}',
    ];
    return roles.isEmpty ? instruction : '$instruction\n\nReference roles:\n${roles.join('\n')}';
  }
}
