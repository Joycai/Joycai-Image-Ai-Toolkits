import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/workflow/workflow_batch.dart';
import '../models/workflow/workflow_edge.dart';
import '../models/workflow/workflow_graph.dart';
import '../models/workflow/workflow_node.dart';
import '../models/workflow/workflow_port.dart';
import '../services/workflow/workflow_validator.dart';

/// Rejection reasons returned by [WorkflowEditor.connectPorts].
enum WorkflowConnectResult {
  connected,
  alreadyConnected,
  missingNodeOrPort,
  incompatibleType,
  wouldCreateCycle,
}

/// Editing only. The host owns persistence, task execution and derived state.
mixin WorkflowEditor on ChangeNotifier {
  WorkflowDocument? get activeWorkflow;
  @protected
  void publishEdit(WorkflowDocument document);

  static const _uuid = Uuid();
  static const _maxUndoDepth = 50;
  final List<WorkflowDocument> _undoStack = [];
  final List<WorkflowDocument> _redoStack = [];
  String? _selectedNodeId;
  String? _selectedEdgeId;

  @protected
  void resetEditor(WorkflowDocument? doc) {
    _undoStack.clear();
    _redoStack.clear();
    _selectedNodeId = doc?.nodes.firstOrNull?.id;
    _selectedEdgeId = null;
  }

  String? get selectedNodeId => _selectedNodeId;
  String? get selectedEdgeId => _selectedEdgeId;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  WorkflowNode? get selectedNode {
    final id = _selectedNodeId;
    if (id == null) return null;
    return activeWorkflow?.nodeById(id);
  }

  WorkflowEdge? get selectedEdge {
    final id = _selectedEdgeId;
    if (id == null || activeWorkflow == null) return null;
    for (final edge in activeWorkflow!.edges) {
      if (edge.id == id) return edge;
    }
    return null;
  }

  @protected
  void recordUndo(WorkflowDocument doc) {
    _undoStack.add(doc);
    if (_undoStack.length > _maxUndoDepth) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _applyEdit(WorkflowDocument next, {bool recordUndo = true}) {
    final prev = activeWorkflow;
    if (prev == null) return;
    if (recordUndo) this.recordUndo(prev);
    publishEdit(next.copyWith(updatedAt: DateTime.now()));
  }

  void _pruneSelection(WorkflowDocument? doc) {
    if (doc == null) {
      _selectedNodeId = null;
      _selectedEdgeId = null;
      return;
    }
    if (_selectedNodeId != null && doc.nodeById(_selectedNodeId!) == null) {
      _selectedNodeId = null;
    }
    if (_selectedEdgeId != null && !doc.edges.any((e) => e.id == _selectedEdgeId)) {
      _selectedEdgeId = null;
    }
  }

  void _restore(List<WorkflowDocument> from, List<WorkflowDocument> to) {
    final current = activeWorkflow;
    if (from.isEmpty || current == null) return;
    to.add(current);
    final restored = from.removeLast();
    _pruneSelection(restored);
    publishEdit(restored);
  }

  void undo() => _restore(_undoStack, _redoStack);
  void redo() => _restore(_redoStack, _undoStack);

  void selectNode(String? nodeId) {
    if (_selectedNodeId == nodeId && _selectedEdgeId == null) return;
    _selectedNodeId = nodeId;
    _selectedEdgeId = null;
    notifyListeners();
  }

  void selectEdge(String? edgeId) {
    if (_selectedEdgeId == edgeId && _selectedNodeId == null) return;
    _selectedEdgeId = edgeId;
    _selectedNodeId = null;
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedNodeId == null && _selectedEdgeId == null) return;
    _selectedNodeId = null;
    _selectedEdgeId = null;
    notifyListeners();
  }

  void renameWorkflow(String name) {
    final doc = activeWorkflow;
    final trimmed = name.trim();
    if (doc == null || trimmed.isEmpty || trimmed == doc.name) return;
    _applyEdit(doc.copyWith(name: trimmed));
  }

  WorkflowNode? addNode(
    WorkflowNodeType type, {
    required String title,
    double? x,
    double? y,
    Map<String, dynamic> config = const {},
  }) {
    final doc = activeWorkflow;
    if (doc == null) return null;
    final defaultX = x ?? (120.0 + (doc.nodes.length % 4) * 60.0);
    final defaultY = y ?? (120.0 + (doc.nodes.length % 4) * 48.0);
    final node = WorkflowNode(
      id: 'n_${_uuid.v4().substring(0, 8)}',
      type: type,
      title: title,
      x: defaultX,
      y: defaultY,
      config: config,
    );
    _selectedNodeId = node.id;
    _selectedEdgeId = null;
    _applyEdit(doc.copyWith(nodes: [...doc.nodes, node]));
    return node;
  }

  void moveNode(String nodeId, double x, double y, {bool recordUndo = true}) {
    final doc = activeWorkflow;
    if (doc == null || doc.nodeById(nodeId) == null) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.copyWith(x: x, y: y) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes), recordUndo: recordUndo);
  }

  void updateNodeTitle(String nodeId, String title) {
    final doc = activeWorkflow;
    if (doc == null || doc.nodeById(nodeId) == null) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.copyWith(title: title) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes));
  }

  void updateNodeConfig(String nodeId, Map<String, dynamic> patch) {
    final doc = activeWorkflow;
    if (doc == null || doc.nodeById(nodeId) == null) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.withConfigPatch(patch) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes));
  }

  void setNodeEnabled(String nodeId, bool enabled) {
    final doc = activeWorkflow;
    if (doc == null) return;
    final target = doc.nodeById(nodeId);
    if (target == null || target.enabled == enabled) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.copyWith(enabled: enabled) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes));
  }

  void toggleNodeEnabled(String nodeId) {
    final target = activeWorkflow?.nodeById(nodeId);
    if (target == null) return;
    setNodeEnabled(nodeId, !target.enabled);
  }

  void deleteSelection() {
    final doc = activeWorkflow;
    if (doc == null) return;
    if (_selectedNodeId != null) {
      final target = _selectedNodeId!;
      _selectedNodeId = null;
      final nextBatch = doc.batchConfig.copyWith(
        variableNodeIds: doc.batchConfig.variableNodeIds.where((id) => id != target).toList(),
        rows: [
          for (final row in doc.batchConfig.rows)
            row.copyWith(
              values: {
                for (final entry in row.values.entries)
                  if (entry.key != target) entry.key: entry.value,
              },
            ),
        ],
      );
      _applyEdit(
        doc.copyWith(
          nodes: doc.nodes.where((n) => n.id != target).toList(),
          edges: doc.edges
              .where((e) => e.sourceNodeId != target && e.targetNodeId != target)
              .toList(),
          batchConfig: nextBatch,
        ),
      );
    } else if (_selectedEdgeId != null) {
      disconnectEdge(_selectedEdgeId!);
    }
  }

  WorkflowConnectResult connectPorts({
    required String sourceNodeId,
    required String sourcePortId,
    required String targetNodeId,
    required String targetPortId,
  }) {
    final doc = activeWorkflow;
    if (doc == null) return WorkflowConnectResult.missingNodeOrPort;
    final src = doc.nodeById(sourceNodeId);
    final dst = doc.nodeById(targetNodeId);
    if (src == null || dst == null) return WorkflowConnectResult.missingNodeOrPort;

    final srcPort = workflowPortById(src.type, sourcePortId, WorkflowPortDirection.output);
    final dstPort = workflowPortById(dst.type, targetPortId, WorkflowPortDirection.input);
    if (srcPort == null || dstPort == null) return WorkflowConnectResult.missingNodeOrPort;

    if (!isWorkflowPortCompatible(srcPort.type, dstPort.type)) {
      return WorkflowConnectResult.incompatibleType;
    }
    if (WorkflowValidator.wouldCreateCycle(doc, sourceNodeId, targetNodeId)) {
      return WorkflowConnectResult.wouldCreateCycle;
    }
    final already = doc.edges.any(
      (e) =>
          e.sourceNodeId == sourceNodeId &&
          e.sourcePortId == sourcePortId &&
          e.targetNodeId == targetNodeId &&
          e.targetPortId == targetPortId,
    );
    if (already) return WorkflowConnectResult.alreadyConnected;

    final nextEdges = List<WorkflowEdge>.of(doc.edges);
    if (!dstPort.multiInput) {
      nextEdges.removeWhere(
        (e) => e.targetNodeId == targetNodeId && e.targetPortId == targetPortId,
      );
    }
    final existingCount = nextEdges
        .where((e) => e.targetNodeId == targetNodeId && e.targetPortId == targetPortId)
        .length;
    nextEdges.add(
      WorkflowEdge(
        id: 'e_${_uuid.v4().substring(0, 8)}',
        sourceNodeId: sourceNodeId,
        sourcePortId: sourcePortId,
        targetNodeId: targetNodeId,
        targetPortId: targetPortId,
        order: existingCount,
      ),
    );
    _applyEdit(doc.copyWith(edges: nextEdges));
    return WorkflowConnectResult.connected;
  }

  void disconnectEdge(String edgeId) {
    final doc = activeWorkflow;
    if (doc == null) return;
    final removed = doc.edges.cast<WorkflowEdge?>().firstWhere(
      (e) => e?.id == edgeId,
      orElse: () => null,
    );
    if (removed == null) return;
    if (_selectedEdgeId == edgeId) _selectedEdgeId = null;
    final remaining = doc.edges.where((e) => e.id != edgeId).toList();
    // Re-number sibling edges on the same target port cleanly.
    final siblings =
        remaining
            .where(
              (e) =>
                  e.targetNodeId == removed.targetNodeId && e.targetPortId == removed.targetPortId,
            )
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final orderMap = {for (var i = 0; i < siblings.length; i++) siblings[i].id: i};
    final renumbered = [
      for (final edge in remaining)
        if (orderMap[edge.id] case final ord?) edge.copyWith(order: ord) else edge,
    ];
    _applyEdit(doc.copyWith(edges: renumbered));
  }

  void reorderIncomingEdge(String targetNodeId, String targetPortId, int oldIndex, int newIndex) {
    final doc = activeWorkflow;
    if (doc == null) return;
    final incoming = doc.incomingEdges(targetNodeId, portId: targetPortId);
    if (oldIndex < 0 || oldIndex >= incoming.length) return;
    final clampedNew = newIndex.clamp(0, incoming.length - 1);
    if (oldIndex == clampedNew) return;
    final moved = incoming.removeAt(oldIndex);
    incoming.insert(clampedNew, moved);
    final orderMap = {for (var i = 0; i < incoming.length; i++) incoming[i].id: i};
    final nextEdges = [
      for (final edge in doc.edges)
        if (orderMap[edge.id] case final ord?) edge.copyWith(order: ord) else edge,
    ];
    _applyEdit(doc.copyWith(edges: nextEdges));
  }

  void autoLayout() {
    final doc = activeWorkflow;
    if (doc == null) return;
    _applyEdit(WorkflowValidator.autoLayoutWaves(doc));
  }

  // ── Batch variable list mutators ─────────────────────────────────────────

  void toggleBatchVariableNode(String nodeId) {
    final doc = activeWorkflow;
    if (doc == null) return;
    final current = List<String>.of(doc.batchConfig.variableNodeIds);
    if (current.contains(nodeId)) {
      current.remove(nodeId);
    } else {
      current.add(nodeId);
    }
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(variableNodeIds: current)));
  }

  List<String> _ensureDefaultBatchVariables(WorkflowDocument doc) {
    if (!doc.batchConfig.isEmpty) {
      return doc.batchConfig.variableNodeIds;
    }
    final images = doc.nodes.where((n) => n.type == WorkflowNodeType.imageInput).toList();
    final enabledImages = images.where((n) => n.enabled).toList();
    if (enabledImages.length >= 2) return [enabledImages[1].id];
    if (enabledImages.isNotEmpty) return [enabledImages.first.id];
    if (images.length >= 2) return [images[1].id];
    if (images.isNotEmpty) return [images.first.id];
    final texts = doc.nodes.where((n) => n.type == WorkflowNodeType.textInput).toList();
    final enabledTexts = texts.where((n) => n.enabled).toList();
    if (enabledTexts.isNotEmpty) return [enabledTexts.first.id];
    if (texts.isNotEmpty) return [texts.first.id];
    return const [];
  }

  void addBatchRow({String? label, Map<String, String> values = const {}}) {
    final doc = activeWorkflow;
    if (doc == null) return;
    final vars = _ensureDefaultBatchVariables(doc);
    final nextIndex = doc.batchConfig.rows.length + 1;
    final row = WorkflowBatchRow(
      id: 'b_${_uuid.v4().substring(0, 8)}',
      label: (label != null && label.trim().isNotEmpty) ? label.trim() : '#$nextIndex',
      values: values,
    );
    _applyEdit(
      doc.copyWith(
        batchConfig: doc.batchConfig.copyWith(
          variableNodeIds: vars,
          rows: [...doc.batchConfig.rows, row],
        ),
      ),
    );
  }

  void addBatchImageRows(String imageNodeId, List<String> paths) {
    final doc = activeWorkflow;
    if (doc == null || paths.isEmpty || doc.nodeById(imageNodeId) == null) return;
    final vars = List<String>.of(doc.batchConfig.variableNodeIds);
    if (!vars.contains(imageNodeId)) vars.add(imageNodeId);
    final added = [
      for (final path in paths)
        if (path.trim().isNotEmpty)
          WorkflowBatchRow(
            id: 'b_${_uuid.v4().substring(0, 8)}',
            label: p.basenameWithoutExtension(path),
            values: {imageNodeId: path.trim()},
          ),
    ];
    if (added.isEmpty) return;
    _applyEdit(
      doc.copyWith(
        batchConfig: doc.batchConfig.copyWith(
          variableNodeIds: vars,
          rows: [...doc.batchConfig.rows, ...added],
        ),
      ),
    );
  }

  void updateBatchRow(
    String rowId, {
    String? label,
    bool? enabled,
    Map<String, String>? valuesPatch,
  }) {
    final doc = activeWorkflow;
    if (doc == null || !doc.batchConfig.rows.any((r) => r.id == rowId)) return;
    final nextRows = [
      for (final row in doc.batchConfig.rows)
        if (row.id == rowId)
          row.copyWith(
            label: label ?? row.label,
            enabled: enabled ?? row.enabled,
            values: valuesPatch == null ? row.values : {...row.values, ...valuesPatch},
          )
        else
          row,
    ];
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(rows: nextRows)));
  }

  void removeBatchRow(String rowId) {
    final doc = activeWorkflow;
    if (doc == null) return;
    final nextRows = doc.batchConfig.rows.where((r) => r.id != rowId).toList();
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(rows: nextRows)));
  }

  void setBatchSkipPauseForReview(bool value) {
    final doc = activeWorkflow;
    if (doc == null) return;
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(skipPauseForReview: value)));
  }
}
