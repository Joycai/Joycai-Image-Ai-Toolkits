import 'dart:convert';

import 'workflow_batch.dart';
import 'workflow_edge.dart';
import 'workflow_node.dart';
import 'workflow_port.dart';

/// Saved pan/zoom transform for a workflow canvas.
class WorkflowViewport {
  const WorkflowViewport({this.offsetX = 0, this.offsetY = 0, this.scale = 1});

  final double offsetX;
  final double offsetY;
  final double scale;

  WorkflowViewport copyWith({double? offsetX, double? offsetY, double? scale}) => WorkflowViewport(
    offsetX: offsetX ?? this.offsetX,
    offsetY: offsetY ?? this.offsetY,
    scale: scale ?? this.scale,
  );

  Map<String, dynamic> toJson() => {'offsetX': offsetX, 'offsetY': offsetY, 'scale': scale};

  factory WorkflowViewport.fromJson(Map<String, dynamic> json) => WorkflowViewport(
    offsetX: json['offsetX'] is num ? (json['offsetX'] as num).toDouble() : 0,
    offsetY: json['offsetY'] is num ? (json['offsetY'] as num).toDouble() : 0,
    scale: (json['scale'] is num ? (json['scale'] as num).toDouble() : 1.0).clamp(0.25, 2.5),
  );
}

/// Complete persisted workflow DAG document.
///
/// Pure Dart — no Flutter imports.
class WorkflowDocument {
  static const int currentSchemaVersion = 1;

  WorkflowDocument({
    required this.id,
    required this.name,
    this.description = '',
    this.schemaVersion = currentSchemaVersion,
    List<WorkflowNode> nodes = const [],
    List<WorkflowEdge> edges = const [],
    this.viewport = const WorkflowViewport(),
    WorkflowBatchConfig? batchConfig,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.sortOrder = 0,
  }) : nodes = List<WorkflowNode>.unmodifiable(nodes),
       edges = List<WorkflowEdge>.unmodifiable(edges),
       batchConfig = batchConfig ?? WorkflowBatchConfig(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String name;
  final String description;
  final int schemaVersion;
  final List<WorkflowNode> nodes;
  final List<WorkflowEdge> edges;
  final WorkflowViewport viewport;
  final WorkflowBatchConfig batchConfig;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int sortOrder;

  WorkflowNode? nodeById(String nodeId) {
    for (final node in nodes) {
      if (node.id == nodeId) return node;
    }
    return null;
  }

  List<WorkflowEdge> incomingEdges(String nodeId, {String? portId}) {
    final matches = [
      for (final edge in edges)
        if (edge.targetNodeId == nodeId && (portId == null || edge.targetPortId == portId)) edge,
    ]..sort((a, b) => a.order.compareTo(b.order));
    return matches;
  }

  List<WorkflowEdge> outgoingEdges(String nodeId, {String? portId}) => [
    for (final edge in edges)
      if (edge.sourceNodeId == nodeId && (portId == null || edge.sourcePortId == portId)) edge,
  ];

  WorkflowDocument copyWith({
    String? id,
    String? name,
    String? description,
    int? schemaVersion,
    List<WorkflowNode>? nodes,
    List<WorkflowEdge>? edges,
    WorkflowViewport? viewport,
    WorkflowBatchConfig? batchConfig,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? sortOrder,
  }) => WorkflowDocument(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    nodes: nodes ?? this.nodes,
    edges: edges ?? this.edges,
    viewport: viewport ?? this.viewport,
    batchConfig: batchConfig ?? this.batchConfig,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    sortOrder: sortOrder ?? this.sortOrder,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'name': name,
    'description': description,
    'nodes': [for (final n in nodes) n.toJson()],
    'edges': [for (final e in edges) e.toJson()],
    'viewport': viewport.toJson(),
    if (!batchConfig.isEmpty) 'batch': batchConfig.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'sortOrder': sortOrder,
  };

  factory WorkflowDocument.fromJson(Map<String, dynamic> json) {
    final rawNodes = json['nodes'];
    final rawEdges = json['edges'];
    final rawViewport = json['viewport'];
    final rawBatch = json['batch'];
    return WorkflowDocument(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Untitled Workflow',
      description: json['description']?.toString() ?? '',
      schemaVersion: json['schemaVersion'] is num
          ? (json['schemaVersion'] as num).toInt()
          : currentSchemaVersion,
      nodes: rawNodes is List
          ? [
              for (final item in rawNodes)
                if (item is Map) WorkflowNode.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      edges: rawEdges is List
          ? [
              for (final item in rawEdges)
                if (item is Map) WorkflowEdge.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      viewport: rawViewport is Map
          ? WorkflowViewport.fromJson(Map<String, dynamic>.from(rawViewport))
          : const WorkflowViewport(),
      batchConfig: rawBatch is Map
          ? WorkflowBatchConfig.fromJson(Map<String, dynamic>.from(rawBatch))
          : WorkflowBatchConfig(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
      sortOrder: json['sortOrder'] is num ? (json['sortOrder'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toRow() => {
    'id': id,
    'name': name,
    'description': description,
    'schema_version': schemaVersion,
    'graph_json': jsonEncode({
      'nodes': [for (final n in nodes) n.toJson()],
      'edges': [for (final e in edges) e.toJson()],
      if (!batchConfig.isEmpty) 'batch': batchConfig.toJson(),
    }),
    'viewport_json': jsonEncode(viewport.toJson()),
    'sort_order': sortOrder,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory WorkflowDocument.fromRow(Map<String, dynamic> row) {
    Map<String, dynamic> graph = const {};
    final rawGraph = row['graph_json'];
    if (rawGraph is String && rawGraph.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawGraph);
        if (decoded is Map) graph = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    Map<String, dynamic> vp = const {};
    final rawVp = row['viewport_json'];
    if (rawVp is String && rawVp.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawVp);
        if (decoded is Map) vp = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    final rawBatch = graph['batch'];
    return WorkflowDocument(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString() ?? 'Untitled Workflow',
      description: row['description']?.toString() ?? '',
      schemaVersion: (row['schema_version'] as num?)?.toInt() ?? currentSchemaVersion,
      nodes: graph['nodes'] is List
          ? [
              for (final item in graph['nodes'] as List)
                if (item is Map) WorkflowNode.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      edges: graph['edges'] is List
          ? [
              for (final item in graph['edges'] as List)
                if (item is Map) WorkflowEdge.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      viewport: WorkflowViewport.fromJson(vp),
      batchConfig: rawBatch is Map
          ? WorkflowBatchConfig.fromJson(Map<String, dynamic>.from(rawBatch))
          : WorkflowBatchConfig(),
      sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Applies [row]'s variable overrides onto a copy of [base].
///
/// Only overrides non-empty values for `imageInput` (`imagePath`) and
/// `textInput` (`text`). When [skipPauseForReview] is true, sets
/// `pauseForReview: false` on every `llmPrompt` node.
WorkflowDocument applyWorkflowBatchRow(
  WorkflowDocument base,
  WorkflowBatchRow row, {
  bool skipPauseForReview = false,
}) {
  final nextNodes = [
    for (final node in base.nodes)
      if (node.type == WorkflowNodeType.imageInput &&
          (row.values[node.id]?.trim().isNotEmpty ?? false))
        node.withConfigPatch({'imagePath': row.values[node.id]!.trim()})
      else if (node.type == WorkflowNodeType.textInput &&
          (row.values[node.id]?.trim().isNotEmpty ?? false))
        node.withConfigPatch({'text': row.values[node.id]!})
      else if (skipPauseForReview && node.type == WorkflowNodeType.llmPrompt)
        node.withConfigPatch({'pauseForReview': false})
      else
        node,
  ];
  return base.copyWith(nodes: nextNodes);
}
