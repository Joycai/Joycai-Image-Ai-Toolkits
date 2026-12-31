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

  /// Filter the editable draft once at submission. Explicit rows are already
  /// caller-selected, just like frozen rows from previously queued tasks.
  List<WorkflowBatchRow> resolveRows([List<WorkflowBatchRow>? explicitRows]) {
    if (explicitRows != null) return explicitRows.where((row) => row.enabled).toList();
    final selected = variableNodeIds.toSet();
    return [
      for (final row in enabledRows)
        row.copyWith(
          values: {
            for (final entry in row.values.entries)
              if (selected.contains(entry.key)) entry.key: entry.value,
          },
        ),
    ];
  }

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
