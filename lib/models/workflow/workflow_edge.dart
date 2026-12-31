/// Immutable directed edge between two node ports in a [WorkflowDocument].
///
/// Pure Dart — no Flutter imports.
class WorkflowEdge {
  const WorkflowEdge({
    required this.id,
    required this.sourceNodeId,
    required this.sourcePortId,
    required this.targetNodeId,
    required this.targetPortId,
    this.order = 0,
  });

  final String id;
  final String sourceNodeId;
  final String sourcePortId;
  final String targetNodeId;
  final String targetPortId;

  /// Deterministic fan-in ordering (`[1]`, `[2]`, …) for `imageList` ports.
  final int order;

  WorkflowEdge copyWith({
    String? id,
    String? sourceNodeId,
    String? sourcePortId,
    String? targetNodeId,
    String? targetPortId,
    int? order,
  }) => WorkflowEdge(
    id: id ?? this.id,
    sourceNodeId: sourceNodeId ?? this.sourceNodeId,
    sourcePortId: sourcePortId ?? this.sourcePortId,
    targetNodeId: targetNodeId ?? this.targetNodeId,
    targetPortId: targetPortId ?? this.targetPortId,
    order: order ?? this.order,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'sourceNodeId': sourceNodeId,
    'sourcePortId': sourcePortId,
    'targetNodeId': targetNodeId,
    'targetPortId': targetPortId,
    'order': order,
  };

  factory WorkflowEdge.fromJson(Map<String, dynamic> json) => WorkflowEdge(
    id: json['id']?.toString() ?? '',
    sourceNodeId: json['sourceNodeId']?.toString() ?? '',
    sourcePortId: json['sourcePortId']?.toString() ?? '',
    targetNodeId: json['targetNodeId']?.toString() ?? '',
    targetPortId: json['targetPortId']?.toString() ?? '',
    order: json['order'] is num ? (json['order'] as num).toInt() : 0,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkflowEdge &&
          other.id == id &&
          other.sourceNodeId == sourceNodeId &&
          other.sourcePortId == sourcePortId &&
          other.targetNodeId == targetNodeId &&
          other.targetPortId == targetPortId &&
          other.order == order;

  @override
  int get hashCode =>
      Object.hash(id, sourceNodeId, sourcePortId, targetNodeId, targetPortId, order);
}
