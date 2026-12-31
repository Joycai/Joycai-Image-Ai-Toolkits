import 'workflow_graph.dart';
import 'workflow_port.dart';

/// One variable override row in a workflow batch variable list.
///
/// Pure Dart — no Flutter imports.
class WorkflowBatchRow {
  WorkflowBatchRow({
    required this.id,
    required this.label,
    this.enabled = true,
    Map<String, String> values = const {},
  }) : values = Map<String, String>.unmodifiable(values);

  final String id;
  final String label;
  final bool enabled;

  /// Maps `nodeId -> override string` (`imagePath` for `imageInput`, `text` for `textInput`).
  final Map<String, String> values;

  WorkflowBatchRow copyWith({
    String? id,
    String? label,
    bool? enabled,
    Map<String, String>? values,
  }) => WorkflowBatchRow(
    id: id ?? this.id,
    label: label ?? this.label,
    enabled: enabled ?? this.enabled,
    values: values ?? this.values,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'enabled': enabled,
    if (values.isNotEmpty) 'values': Map<String, String>.of(values),
  };

  factory WorkflowBatchRow.fromJson(Map<String, dynamic> json) {
    final rawValues = json['values'];
    final values = <String, String>{};
    if (rawValues is Map) {
      for (final entry in rawValues.entries) {
        values[entry.key.toString()] = entry.value?.toString() ?? '';
      }
    }
    return WorkflowBatchRow(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      values: values,
    );
  }
}

/// Batch variable list configuration stored inside `WorkflowDocument` (`graph_json`).
///
/// Pure Dart — no Flutter imports.
class WorkflowBatchConfig {
  WorkflowBatchConfig({
    List<String> variableNodeIds = const [],
    List<WorkflowBatchRow> rows = const [],
    this.skipPauseForReview = true,
  }) : variableNodeIds = List<String>.unmodifiable(variableNodeIds),
       rows = List<WorkflowBatchRow>.unmodifiable(rows);

  final List<String> variableNodeIds;
  final List<WorkflowBatchRow> rows;
  final bool skipPauseForReview;

  List<WorkflowBatchRow> get enabledRows => [
    for (final row in rows)
      if (row.enabled) row,
  ];

  bool get hasEnabledRows => rows.any((row) => row.enabled);
  bool get isEmpty => variableNodeIds.isEmpty && rows.isEmpty;

  WorkflowBatchConfig copyWith({
    List<String>? variableNodeIds,
    List<WorkflowBatchRow>? rows,
    bool? skipPauseForReview,
  }) => WorkflowBatchConfig(
    variableNodeIds: variableNodeIds ?? this.variableNodeIds,
    rows: rows ?? this.rows,
    skipPauseForReview: skipPauseForReview ?? this.skipPauseForReview,
  );

  Map<String, dynamic> toJson() => {
    if (variableNodeIds.isNotEmpty) 'variableNodeIds': List<String>.of(variableNodeIds),
    if (rows.isNotEmpty) 'rows': [for (final row in rows) row.toJson()],
    'skipPauseForReview': skipPauseForReview,
  };

  factory WorkflowBatchConfig.fromJson(Map<String, dynamic> json) {
    final rawVars = json['variableNodeIds'];
    final rawRows = json['rows'];
    return WorkflowBatchConfig(
      variableNodeIds: rawVars is List ? rawVars.whereType<String>().toList() : const [],
      rows: rawRows is List
          ? [
              for (final item in rawRows)
                if (item is Map) WorkflowBatchRow.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      skipPauseForReview: json['skipPauseForReview'] is bool
          ? json['skipPauseForReview'] as bool
          : true,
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
