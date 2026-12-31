import 'dart:convert';
import 'dart:typed_data';

import 'image_decomposition_task_data.dart';
import 'workflow/workflow_run.dart';

/// Data model and enums for the task queue.
///
/// Extracted from `task_queue_service.dart` so the queue/executor logic stays
/// separate from the serializable data it operates on. The service re-exports
/// these symbols, so existing imports of `task_queue_service.dart` keep working.

enum TaskStatus { pending, processing, awaitingRemote, completed, failed, cancelled }

enum TaskExecutionMode { immediate, batch }

enum TaskType {
  imageProcess,
  imageDownload,
  promptRefine,
  aiRename,
  videoGenerate,
  imageDecomposition,
  workflowRun,
}

enum TaskEventType {
  textChunk,
  imageResult,
  imagePreview,
  progress,
  statusChanged,
  error,
  workflowNodeUpdated,
}

class TaskEvent {
  final String taskId;
  final TaskType? taskType;
  final TaskEventType type;
  final dynamic data;
  final DateTime timestamp;

  TaskEvent({required this.taskId, this.taskType, required this.type, this.data})
    : timestamp = DateTime.now();
}

class TaskItem {
  final String id;
  final TaskType type;
  final List<String> imagePaths;
  final Map<String, dynamic> parameters;
  final String modelId; // Legacy string ID
  final int? modelDbId; // New internal ID
  final String? channelTag;
  final int? channelColor;
  final bool useStream;
  final TaskExecutionMode executionMode;

  /// Durable Batch checkpoints; never contains credentials or image payloads.
  Map<String, dynamic>? batchState;

  bool get isBatch => executionMode == TaskExecutionMode.batch;
  bool get isTerminal =>
      status == TaskStatus.completed ||
      status == TaskStatus.failed ||
      status == TaskStatus.cancelled;
  bool get canRemove => isTerminal && (!isBatch || batchState?['settled'] == true);
  bool get canRefresh =>
      isBatch && !isTerminal && status != TaskStatus.pending && status != TaskStatus.processing;

  /// History can still display an unrecognized document. The executor reads
  /// it strictly and rejects the job before making any request.
  ImageDecompositionTaskData? get decomposition {
    if (type != TaskType.imageDecomposition) return null;
    try {
      return readDecomposition();
    } on Object {
      return null;
    }
  }

  ImageDecompositionTaskData readDecomposition() => ImageDecompositionTaskData.fromJson(
    parameters[ImageDecompositionTaskData.key] as Map<String, dynamic>,
  );

  /// Forgiving reader for a workflow run snapshot carried by a
  /// [TaskType.workflowRun] queue entry.
  WorkflowRunDocument? get workflowRun {
    if (type != TaskType.workflowRun) return null;
    final raw = parameters[WorkflowRunDocument.taskKey];
    if (raw is! Map) return null;
    try {
      return WorkflowRunDocument.fromJson(Map<String, dynamic>.from(raw));
    } on Object {
      return null;
    }
  }

  bool get hidesFromHistory => parameters['decompositionHistoryHidden'] == true;
  TaskStatus status;
  List<String> logs;
  List<String> resultPaths;
  Map<String, dynamic>? error;
  List<String> warnings;
  DateTime? startTime;
  DateTime? endTime;

  /// Latest in-memory preview. Never serialized or exposed as a saved output.
  Uint8List? imagePreview;

  double? progress; // 0.0 to 1.0 (transient)

  /// When the task was queued. The task list's one sort key (`C1 11a`).
  ///
  /// Distinct from [startTime], which is when execution began: a task that
  /// waited behind others, or was retried, starts long after it was created —
  /// and [retryTask] clears [startTime] but never this, so a re-run keeps its
  /// place in the list instead of jumping to the top.
  final DateTime createdAt;

  /// The wire surface that issued a long-running image or video job's operation id
  /// (a `WireProtocol.id` string), recorded once the submit is accepted. The
  /// poll loop passes it back so routing follows the job's provenance, not the
  /// channel's current wiring — a channel re-pointed at another vendor
  /// mid-job keeps polling where the job actually runs.
  ///
  String? operationSurface;

  /// The upstream id of a long-running image or video job, persisted the moment the
  /// submit is accepted (`tasks.operation_name`, v38).
  ///
  /// A submitted job is billed whether or not anyone polls it, so the id is
  /// the one thing a crash, a restart or a failed poll must not lose: with it
  /// the executor resumes polling instead of submitting — and paying — again,
  /// and a failure message can name the job for the user to look up. It used
  /// to live only in the poll loop's local scope; the column existed but was
  /// never written. `TaskRepository.cleanupStuckTasks` requeues an interrupted
  /// video task that carries one; a manual retry clears it.
  String? operationName;

  TaskItem({
    required this.id,
    this.type = TaskType.imageProcess,
    required this.imagePaths,
    required this.modelId,
    this.modelDbId,
    this.channelTag,
    this.channelColor,
    required this.parameters,
    this.useStream = true,
    this.executionMode = TaskExecutionMode.immediate,
    this.batchState,
    this.status = TaskStatus.pending,
    List<String>? logs,
    List<String>? resultPaths,
    this.error,
    List<String>? warnings,
    this.startTime,
    this.endTime,
    this.progress,
    this.imagePreview,
    this.operationSurface,
    this.operationName,
    DateTime? createdAt,
  }) : logs = logs ?? [],
       resultPaths = resultPaths ?? [],
       warnings = warnings ?? [],
       createdAt = createdAt ?? DateTime.now();

  /// This task under another display label. [modelId] is display-only — the
  /// executors route by [modelDbId] — and final, so relabelling a stored task
  /// takes a copy.
  TaskItem withModelId(String modelId) => TaskItem(
    id: id,
    type: type,
    imagePaths: imagePaths,
    modelId: modelId,
    modelDbId: modelDbId,
    channelTag: channelTag,
    channelColor: channelColor,
    parameters: parameters,
    useStream: useStream,
    executionMode: executionMode,
    batchState: batchState == null ? null : Map.of(batchState!),
    status: status,
    logs: logs,
    resultPaths: resultPaths,
    error: error,
    warnings: List.of(warnings),
    startTime: startTime,
    endTime: endTime,
    progress: progress,
    imagePreview: imagePreview,
    operationSurface: operationSurface,
    operationName: operationName,
    createdAt: createdAt,
  );

  /// Marks where [addLog] dropped the head of an over-long log.
  static const String logTruncationMarker =
      '[…] earlier lines dropped (log capped at $maxLogLines lines)';

  /// Ceiling on retained log lines. Streaming executors call [addLog] once per
  /// response chunk, so an uncapped log grows with the response and — now that
  /// logs are persisted — gets rewritten to SQLite on every status change.
  static const int maxLogLines = 500;

  void addLog(String message) {
    logs.add('[${DateTime.now().toIso8601String().split('T').last.substring(0, 8)}] $message');
    if (logs.length <= maxLogLines) return;
    // Oldest lines go first, but the marker is kept pinned at the head and
    // trimmed around, so a truncated log never reads as a complete one.
    if (logs.first != logTruncationMarker) logs.insert(0, logTruncationMarker);
    logs.removeRange(1, logs.length - maxLogLines + 1);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'image_path': jsonEncode(imagePaths),
      'model_id': modelId,
      'model_pk': modelDbId,
      'channel_tag': channelTag,
      'channel_color': channelColor,
      'use_stream': useStream ? 1 : 0,
      'execution_mode': executionMode.name,
      'batch_state': batchState == null ? null : jsonEncode(batchState),
      'status': status.name,
      'parameters': jsonEncode(parameters),
      'result_path': jsonEncode(resultPaths),
      'task_error': error == null ? null : jsonEncode(error),
      'warnings': jsonEncode(warnings),
      'logs': jsonEncode(logs),
      'start_time': startTime?.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'operation_surface': operationSurface,
      'operation_name': operationName,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Rows written before schema v39 have no `created_at`. The migration
  /// backfills it, but a backup restored from an older build lands its rows
  /// in the current schema without going through that step — so fall through
  /// the timestamps the row does have, in the order that best approximates
  /// when it was queued, rather than sinking the reload.
  static DateTime _decodeCreatedAt(Map<String, dynamic> map) {
    for (final key in const ['created_at', 'start_time', 'end_time']) {
      final raw = map[key];
      if (raw is String && raw.isNotEmpty) {
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) return parsed;
      }
    }
    return DateTime.now();
  }

  /// Tasks written before schema v31 have no `logs` value, and a hand-edited or
  /// half-written one shouldn't sink the whole queue reload — either way the
  /// task is still worth showing, just without its log.
  static List<String> _decodeLogs(Object? raw) {
    if (raw is! String || raw.isEmpty) return [];
    try {
      return List<String>.from(jsonDecode(raw) as List);
    } catch (_) {
      return [];
    }
  }

  static List<String> _decodeStringList(Object? raw) {
    if (raw is! String || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded.whereType<String>().toList() : [];
    } catch (_) {
      return [];
    }
  }

  static Map<String, dynamic> _decodeParameters(Object? raw) {
    if (raw is! String || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : {};
    } catch (_) {
      return {};
    }
  }

  static DateTime? _decodeDate(Object? raw) => raw is String ? DateTime.tryParse(raw) : null;

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    return TaskItem(
      id: map['id'],
      type: TaskType.values.firstWhere(
        (e) => e.name == (map['type'] ?? 'imageProcess'),
        orElse: () => TaskType.imageProcess,
      ),
      imagePaths: _decodeStringList(map['image_path']),
      modelId: map['model_id'] as String? ?? 'unknown',
      modelDbId: map['model_pk'] as int?,
      channelTag: map['channel_tag'] as String?,
      channelColor: map['channel_color'] as int?,
      useStream: (map['use_stream'] ?? 1) == 1,
      executionMode: map['execution_mode'] == 'batch'
          ? TaskExecutionMode.batch
          : TaskExecutionMode.immediate,
      batchState: map['batch_state'] == null ? null : _decodeParameters(map['batch_state']),
      status: TaskStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TaskStatus.failed,
      ),
      parameters: _decodeParameters(map['parameters']),
      resultPaths: _decodeStringList(map['result_path']),
      error: map['task_error'] == null ? null : _decodeParameters(map['task_error']),
      warnings: _decodeStringList(map['warnings']),
      logs: _decodeLogs(map['logs']),
      startTime: _decodeDate(map['start_time']),
      endTime: _decodeDate(map['end_time']),
      operationSurface: map['operation_surface'] as String?,
      operationName: map['operation_name'] as String?,
      createdAt: _decodeCreatedAt(map),
    );
  }
}
