import 'dart:convert';

/// Lifecycle state of a single node inside a workflow run.
enum WorkflowNodeStatus {
  idle,
  queued,
  running,
  pausedForReview,
  cached,
  completed,
  failed,
  cancelled,
  skipped,
}

/// Aggregate lifecycle state of a whole workflow run.
enum WorkflowRunStatus {
  pending,
  running,
  pausedForReview,
  completed,
  partialFailed,
  failed,
  cancelled,
}

/// Output produced by a completed or cached workflow node.
class WorkflowNodeArtifact {
  WorkflowNodeArtifact({
    required this.kind,
    this.text = '',
    List<String> imagePaths = const [],
    this.contentHash = '',
    this.modelLabel = '',
    this.durationMs,
    this.reportedCost,
    this.layerSetId,
    List<Map<String, dynamic>> items = const [],
  }) : imagePaths = List<String>.unmodifiable(imagePaths),
       items = List<Map<String, dynamic>>.unmodifiable(
         items.map(Map<String, dynamic>.unmodifiable),
       );

  /// `'text'` or `'image'`.
  final String kind;
  final String text;
  final List<String> imagePaths;
  final String contentHash;
  final String modelLabel;
  final int? durationMs;
  final double? reportedCost;

  /// Layer decomposition set ID when produced by `imageProcess` (`layers` mode).
  final String? layerSetId;

  /// Per-result metadata collected by `outputPreview`, `imageMux`, or `imageProcess` nodes.
  final List<Map<String, dynamic>> items;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'text': text,
    'imagePaths': imagePaths,
    'contentHash': contentHash,
    'modelLabel': modelLabel,
    'durationMs': durationMs,
    'reportedCost': reportedCost,
    if (layerSetId != null) 'layerSetId': layerSetId,
    if (items.isNotEmpty) 'items': items,
  };

  factory WorkflowNodeArtifact.fromJson(Map<String, dynamic> json) => WorkflowNodeArtifact(
    kind: json['kind']?.toString() ?? 'text',
    text: json['text']?.toString() ?? '',
    imagePaths: json['imagePaths'] is List
        ? (json['imagePaths'] as List).whereType<String>().toList()
        : const [],
    contentHash: json['contentHash']?.toString() ?? '',
    modelLabel: json['modelLabel']?.toString() ?? '',
    durationMs: (json['durationMs'] as num?)?.toInt(),
    reportedCost: (json['reportedCost'] as num?)?.toDouble(),
    layerSetId: json['layerSetId']?.toString(),
    items: json['items'] is List
        ? [
            for (final item in json['items'] as List)
              if (item is Map) Map<String, dynamic>.from(item),
          ]
        : const [],
  );
}

/// Durable checkpoint and live UI projection for one node in a run.
class WorkflowNodeRunState {
  const WorkflowNodeRunState({
    required this.nodeId,
    this.status = WorkflowNodeStatus.idle,
    this.attempt = 0,
    this.inputSignature = '',
    this.artifact,
    this.streamingText = '',
    this.errorCode,
    this.errorMessage,
    this.startedAt,
    this.finishedAt,
    this.pausedPromptDraft,
    this.manualOverrideLocked = false,
  });

  final String nodeId;
  final WorkflowNodeStatus status;
  final int attempt;
  final String inputSignature;
  final WorkflowNodeArtifact? artifact;
  final String streamingText;
  final String? errorCode;
  final String? errorMessage;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final String? pausedPromptDraft;
  final bool manualOverrideLocked;

  bool get isTerminal =>
      status == WorkflowNodeStatus.completed ||
      status == WorkflowNodeStatus.cached ||
      status == WorkflowNodeStatus.failed ||
      status == WorkflowNodeStatus.cancelled ||
      status == WorkflowNodeStatus.skipped;

  bool get succeeded =>
      status == WorkflowNodeStatus.completed || status == WorkflowNodeStatus.cached;

  WorkflowNodeRunState copyWith({
    WorkflowNodeStatus? status,
    int? attempt,
    String? inputSignature,
    WorkflowNodeArtifact? artifact,
    bool clearArtifact = false,
    String? streamingText,
    String? errorCode,
    String? errorMessage,
    bool clearError = false,
    DateTime? startedAt,
    DateTime? finishedAt,
    String? pausedPromptDraft,
    bool clearPausedDraft = false,
    bool? manualOverrideLocked,
  }) => WorkflowNodeRunState(
    nodeId: nodeId,
    status: status ?? this.status,
    attempt: attempt ?? this.attempt,
    inputSignature: inputSignature ?? this.inputSignature,
    artifact: clearArtifact ? null : (artifact ?? this.artifact),
    streamingText: streamingText ?? this.streamingText,
    errorCode: clearError ? null : (errorCode ?? this.errorCode),
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt ?? this.finishedAt,
    pausedPromptDraft: clearPausedDraft ? null : (pausedPromptDraft ?? this.pausedPromptDraft),
    manualOverrideLocked: manualOverrideLocked ?? this.manualOverrideLocked,
  );

  Map<String, dynamic> toJson() => {
    'nodeId': nodeId,
    'status': status.name,
    'attempt': attempt,
    'inputSignature': inputSignature,
    if (artifact != null) 'artifact': artifact!.toJson(),
    if (streamingText.isNotEmpty) 'streamingText': streamingText,
    if (errorCode != null) 'errorCode': errorCode,
    if (errorMessage != null) 'errorMessage': errorMessage,
    if (startedAt != null) 'startedAt': startedAt!.toIso8601String(),
    if (finishedAt != null) 'finishedAt': finishedAt!.toIso8601String(),
    if (pausedPromptDraft != null) 'pausedPromptDraft': pausedPromptDraft,
    'manualOverrideLocked': manualOverrideLocked,
  };

  factory WorkflowNodeRunState.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? WorkflowNodeStatus.idle.name;
    final status = WorkflowNodeStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => WorkflowNodeStatus.idle,
    );
    return WorkflowNodeRunState(
      nodeId: json['nodeId']?.toString() ?? '',
      status: status,
      attempt: (json['attempt'] as num?)?.toInt() ?? 0,
      inputSignature: json['inputSignature']?.toString() ?? '',
      artifact: json['artifact'] is Map
          ? WorkflowNodeArtifact.fromJson(Map<String, dynamic>.from(json['artifact'] as Map))
          : null,
      streamingText: json['streamingText']?.toString() ?? '',
      errorCode: json['errorCode']?.toString(),
      errorMessage: json['errorMessage']?.toString(),
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? ''),
      finishedAt: DateTime.tryParse(json['finishedAt']?.toString() ?? ''),
      pausedPromptDraft: json['pausedPromptDraft']?.toString(),
      manualOverrideLocked: json['manualOverrideLocked'] == true,
    );
  }
}

/// Execution record for a single row inside a batch workflow run.
class WorkflowBatchItemRun {
  WorkflowBatchItemRun({
    required this.rowId,
    required this.label,
    this.status = WorkflowRunStatus.pending,
    List<String> outputImagePaths = const [],
    Map<String, WorkflowNodeRunState> nodes = const {},
    this.errorMessage,
    this.startedAt,
    this.finishedAt,
  }) : outputImagePaths = List<String>.unmodifiable(outputImagePaths),
       nodes = Map<String, WorkflowNodeRunState>.unmodifiable(nodes);

  final String rowId;
  final String label;
  final WorkflowRunStatus status;
  final List<String> outputImagePaths;
  final Map<String, WorkflowNodeRunState> nodes;
  final String? errorMessage;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  bool get isTerminal =>
      status == WorkflowRunStatus.completed ||
      status == WorkflowRunStatus.partialFailed ||
      status == WorkflowRunStatus.failed ||
      status == WorkflowRunStatus.cancelled;

  WorkflowBatchItemRun copyWith({
    String? rowId,
    String? label,
    WorkflowRunStatus? status,
    List<String>? outputImagePaths,
    Map<String, WorkflowNodeRunState>? nodes,
    String? errorMessage,
    bool clearError = false,
    DateTime? startedAt,
    DateTime? finishedAt,
  }) => WorkflowBatchItemRun(
    rowId: rowId ?? this.rowId,
    label: label ?? this.label,
    status: status ?? this.status,
    outputImagePaths: outputImagePaths ?? this.outputImagePaths,
    nodes: nodes ?? this.nodes,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt ?? this.finishedAt,
  );

  Map<String, dynamic> toJson() => {
    'rowId': rowId,
    'label': label,
    'status': status.name,
    if (outputImagePaths.isNotEmpty) 'outputImagePaths': outputImagePaths,
    if (nodes.isNotEmpty)
      'nodes': {for (final entry in nodes.entries) entry.key: entry.value.toJson()},
    if (errorMessage != null) 'errorMessage': errorMessage,
    if (startedAt != null) 'startedAt': startedAt!.toIso8601String(),
    if (finishedAt != null) 'finishedAt': finishedAt!.toIso8601String(),
  };

  factory WorkflowBatchItemRun.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? WorkflowRunStatus.pending.name;
    final status = WorkflowRunStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => WorkflowRunStatus.pending,
    );
    final rawNodes = json['nodes'];
    final nodes = <String, WorkflowNodeRunState>{};
    if (rawNodes is Map) {
      for (final entry in rawNodes.entries) {
        if (entry.value is Map) {
          nodes[entry.key.toString()] = WorkflowNodeRunState.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }
    return WorkflowBatchItemRun(
      rowId: json['rowId']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      status: status,
      outputImagePaths: json['outputImagePaths'] is List
          ? (json['outputImagePaths'] as List).whereType<String>().toList()
          : const [],
      nodes: nodes,
      errorMessage: json['errorMessage']?.toString(),
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? ''),
      finishedAt: DateTime.tryParse(json['finishedAt']?.toString() ?? ''),
    );
  }
}

/// Complete snapshot of one execution of a [WorkflowDocument].
///
/// Stored both in the `workflow_runs` table and inside `TaskItem.parameters[taskKey]`.
class WorkflowRunDocument {
  static const String taskKey = 'workflowRun';

  WorkflowRunDocument({
    required this.runId,
    required this.workflowId,
    required this.workflowName,
    this.taskId,
    this.status = WorkflowRunStatus.pending,
    DateTime? startedAt,
    this.finishedAt,
    Map<String, WorkflowNodeRunState> nodes = const {},
    List<String> nodeOrder = const [],
    Set<String> dirtyNodeIds = const {},
    Set<String>? targetNodeIds,
    Set<String> forceRerunNodeIds = const {},
    List<WorkflowBatchItemRun> batchItems = const [],
    this.activeBatchIndex,
  }) : startedAt = startedAt ?? DateTime.now(),
       nodes = Map<String, WorkflowNodeRunState>.unmodifiable(nodes),
       nodeOrder = List<String>.unmodifiable(nodeOrder),
       dirtyNodeIds = Set<String>.unmodifiable(dirtyNodeIds),
       targetNodeIds = targetNodeIds == null ? null : Set<String>.unmodifiable(targetNodeIds),
       forceRerunNodeIds = Set<String>.unmodifiable(forceRerunNodeIds),
       batchItems = List<WorkflowBatchItemRun>.unmodifiable(batchItems);

  final String runId;
  final String workflowId;
  final String workflowName;
  final String? taskId;
  final WorkflowRunStatus status;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final Map<String, WorkflowNodeRunState> nodes;
  final List<String> nodeOrder;
  final Set<String> dirtyNodeIds;
  final Set<String>? targetNodeIds;
  final Set<String> forceRerunNodeIds;
  final List<WorkflowBatchItemRun> batchItems;
  final int? activeBatchIndex;

  bool get isBatchRun => batchItems.isNotEmpty;

  int get completedBatchCount => batchItems
      .where(
        (b) =>
            b.status == WorkflowRunStatus.completed || b.status == WorkflowRunStatus.partialFailed,
      )
      .length;

  int get skippedCount => nodes.values.where((n) => n.status == WorkflowNodeStatus.skipped).length;

  int get totalCount {
    bool counts(WorkflowNodeStatus status) {
      if (status == WorkflowNodeStatus.skipped) return false;
      if (targetNodeIds != null && status == WorkflowNodeStatus.idle) return false;
      return true;
    }

    return nodeOrder.isNotEmpty
        ? nodeOrder.where((id) => counts(stateOf(id).status)).length
        : nodes.values.where((n) => counts(n.status)).length;
  }

  int get completedCount => nodes.values.where((n) => n.succeeded).length;

  double get _nodeProgress => totalCount == 0 ? 0 : (completedCount / totalCount).clamp(0.0, 1.0);

  double get progress {
    if (!isBatchRun) return _nodeProgress;
    final idx = activeBatchIndex;
    final activeExtra =
        idx != null && idx >= 0 && idx < batchItems.length && !batchItems[idx].isTerminal
        ? _nodeProgress
        : 0.0;
    return ((completedBatchCount + activeExtra) / batchItems.length).clamp(0.0, 1.0);
  }

  List<String> get pausedNodeIds => [
    for (final entry in nodes.entries)
      if (entry.value.status == WorkflowNodeStatus.pausedForReview) entry.key,
  ];

  List<String> get failedNodeIds => [
    for (final entry in nodes.entries)
      if (entry.value.status == WorkflowNodeStatus.failed) entry.key,
  ];

  List<String> get outputImagePaths {
    if (isBatchRun) {
      return [for (final item in batchItems) ...item.outputImagePaths];
    }
    return [
      for (final state in nodes.values)
        if (state.succeeded && state.artifact?.kind == 'image') ...state.artifact!.imagePaths,
    ];
  }

  WorkflowNodeRunState stateOf(String nodeId) =>
      nodes[nodeId] ?? WorkflowNodeRunState(nodeId: nodeId);

  WorkflowRunDocument withNodeState(WorkflowNodeRunState state) =>
      copyWith(nodes: {...nodes, state.nodeId: state});

  WorkflowRunDocument copyWith({
    String? runId,
    String? workflowId,
    String? workflowName,
    String? taskId,
    WorkflowRunStatus? status,
    DateTime? startedAt,
    DateTime? finishedAt,
    bool clearFinishedAt = false,
    Map<String, WorkflowNodeRunState>? nodes,
    List<String>? nodeOrder,
    Set<String>? dirtyNodeIds,
    Set<String>? targetNodeIds,
    bool clearTargetNodeIds = false,
    Set<String>? forceRerunNodeIds,
    List<WorkflowBatchItemRun>? batchItems,
    int? activeBatchIndex,
    bool clearActiveBatchIndex = false,
  }) => WorkflowRunDocument(
    runId: runId ?? this.runId,
    workflowId: workflowId ?? this.workflowId,
    workflowName: workflowName ?? this.workflowName,
    taskId: taskId ?? this.taskId,
    status: status ?? this.status,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: clearFinishedAt ? null : (finishedAt ?? this.finishedAt),
    nodes: nodes ?? this.nodes,
    nodeOrder: nodeOrder ?? this.nodeOrder,
    dirtyNodeIds: dirtyNodeIds ?? this.dirtyNodeIds,
    targetNodeIds: clearTargetNodeIds ? null : (targetNodeIds ?? this.targetNodeIds),
    forceRerunNodeIds: forceRerunNodeIds ?? this.forceRerunNodeIds,
    batchItems: batchItems ?? this.batchItems,
    activeBatchIndex: clearActiveBatchIndex ? null : (activeBatchIndex ?? this.activeBatchIndex),
  );

  Map<String, dynamic> toJson() => {
    'runId': runId,
    'workflowId': workflowId,
    'workflowName': workflowName,
    if (taskId != null) 'taskId': taskId,
    'status': status.name,
    'startedAt': startedAt.toIso8601String(),
    if (finishedAt != null) 'finishedAt': finishedAt!.toIso8601String(),
    'nodes': {for (final entry in nodes.entries) entry.key: entry.value.toJson()},
    'nodeOrder': nodeOrder,
    if (dirtyNodeIds.isNotEmpty) 'dirtyNodeIds': dirtyNodeIds.toList(),
    if (targetNodeIds != null) 'targetNodeIds': targetNodeIds!.toList(),
    if (forceRerunNodeIds.isNotEmpty) 'forceRerunNodeIds': forceRerunNodeIds.toList(),
    if (batchItems.isNotEmpty) 'batchItems': [for (final item in batchItems) item.toJson()],
    if (activeBatchIndex != null) 'activeBatchIndex': activeBatchIndex,
  };

  factory WorkflowRunDocument.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? WorkflowRunStatus.pending.name;
    final status = WorkflowRunStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => WorkflowRunStatus.pending,
    );
    final rawNodes = json['nodes'];
    final nodes = <String, WorkflowNodeRunState>{};
    if (rawNodes is Map) {
      for (final entry in rawNodes.entries) {
        if (entry.value is Map) {
          nodes[entry.key.toString()] = WorkflowNodeRunState.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }
    return WorkflowRunDocument(
      runId: json['runId']?.toString() ?? '',
      workflowId: json['workflowId']?.toString() ?? '',
      workflowName: json['workflowName']?.toString() ?? '',
      taskId: json['taskId']?.toString(),
      status: status,
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ?? DateTime.now(),
      finishedAt: DateTime.tryParse(json['finishedAt']?.toString() ?? ''),
      nodes: nodes,
      nodeOrder: json['nodeOrder'] is List
          ? (json['nodeOrder'] as List).whereType<String>().toList()
          : nodes.keys.toList(),
      dirtyNodeIds: json['dirtyNodeIds'] is List
          ? (json['dirtyNodeIds'] as List).whereType<String>().toSet()
          : const {},
      targetNodeIds: json['targetNodeIds'] is List
          ? (json['targetNodeIds'] as List).whereType<String>().toSet()
          : null,
      forceRerunNodeIds: json['forceRerunNodeIds'] is List
          ? (json['forceRerunNodeIds'] as List).whereType<String>().toSet()
          : const {},
      batchItems: json['batchItems'] is List
          ? [
              for (final item in json['batchItems'] as List)
                if (item is Map) WorkflowBatchItemRun.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      activeBatchIndex: (json['activeBatchIndex'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toRow() => {
    'id': runId,
    'workflow_id': workflowId,
    'task_id': taskId,
    'status': status.name,
    'run_json': jsonEncode(toJson()),
    'created_at': startedAt.toIso8601String(),
    'updated_at': (finishedAt ?? DateTime.now()).toIso8601String(),
  };

  factory WorkflowRunDocument.fromRow(Map<String, dynamic> row) {
    final raw = row['run_json'];
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return WorkflowRunDocument.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }
    return WorkflowRunDocument(
      runId: row['id']?.toString() ?? '',
      workflowId: row['workflow_id']?.toString() ?? '',
      workflowName: '',
      taskId: row['task_id']?.toString(),
      status: WorkflowRunStatus.values.firstWhere(
        (v) => v.name == row['status'],
        orElse: () => WorkflowRunStatus.failed,
      ),
      startedAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
