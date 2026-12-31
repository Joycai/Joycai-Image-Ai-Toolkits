import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../models/image_decomposition_task_data.dart';
import '../../models/image_processing.dart';
import '../../models/llm_model.dart';
import '../../models/task_item.dart';
import '../../models/workflow/workflow_batch.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_port.dart';
import '../../models/workflow/workflow_run.dart';
import '../db/database_service.dart';
import '../db/repositories/task_repository.dart';
import '../db/repositories/usage_repository.dart';
import '../files/persistent_media_service.dart';
import '../llm/generation/generation_profile_store.dart';
import '../llm/generation/generation_request.dart';
import '../llm/generation/generation_schema.dart';
import '../llm/generation/generation_value.dart';
import '../llm/image_batch_session.dart';
import '../llm/image_job.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/llm_service.dart';
import '../llm/llm_types.dart';
import '../llm/model_routes.dart';
import '../media/image_processing_workspace_service.dart';
import '../workflow/execution/workflow_batch_executor.dart';
import '../workflow/execution/workflow_dag_executor.dart';
import '../workflow/execution/workflow_execution_context.dart';
import '../workflow/execution/workflow_run_reducer.dart';
import '../workflow/workflow_node_runner.dart';
import '../workflow/workflow_signature.dart';
import '../workflow/workflow_validator.dart';
import 'execution/image_batch_executor.dart';
import 'execution/image_decomposition_executor.dart';
import 'generation_task_data.dart';
import 'recovery/cancellation_journal.dart';
import 'recovery/task_recovery_policy.dart';
import 'task_executors.dart';
import 'task_failure.dart';
import 'task_media_snapshot.dart';

// Re-export the task data model so existing importers of this file keep working.
export '../../models/task_item.dart';
export 'execution/image_decomposition_executor.dart'
    show DecompositionFailure, decompositionSourceDigest, decompositionWorkspaceId;
export 'task_executors.dart' show imageTaskFailure, videoSettlementOf;

part 'image_decomposition_tasks.dart';
part 'workflow_tasks.dart';

class TaskQueueService extends ChangeNotifier {
  /// Never edited in place: every change goes through [_setQueue], so the
  /// list [queue] hands out is a snapshot and its identity moves with its
  /// content.
  List<TaskItem> _queue = const [];
  Future<void> _decompositionSerial = Future.value();
  final _taskRuns = <String, _TaskRun>{};
  final _cancellingWorkflows = <String>{};
  final _taskActions = <String, Future<void>>{};
  final _taskRetries = <String, Future<void>>{};
  final Future<ImageBatchSession> Function(TaskItem)? batchSessionFactory;
  final Future<Map<String, dynamic>> Function(TaskItem)? batchPayloadBuilder;
  int _concurrencyLimit = 2;
  int _runningCount = 0;
  final _uuid = const Uuid();
  Timer? _progressTimer;
  List<LLMModel>? _cachedModelsForProgress;

  // Event stream for real-time subscriptions
  final _eventController = StreamController<TaskEvent>.broadcast();
  Stream<TaskEvent> get eventStream => _eventController.stream;
  late final Future<void> _loadFuture;
  bool _disposed = false;

  void _setQueue(Iterable<TaskItem> tasks) => _queue = List.unmodifiable(tasks);

  /// Every notification carries a new list, not only the ones that add or
  /// remove a task. A [TaskItem] is mutable, so when one starts, finishes or
  /// is cancelled the list's content has changed with nothing in the list to
  /// show for it — and list identity is the only signal a `select` has. A
  /// selector returning [queue], or a slice of it, would otherwise never
  /// rebuild, silently. The copy is one reference per task — a queue is as
  /// long as a user makes it, [reloadLimit] of them on launch — and the 500ms
  /// progress estimate does not come through here (see [progressTick]).
  void _notify() {
    if (_disposed) return;
    _setQueue(_queue);
    notifyListeners();
  }

  /// Ticks twice a second while anything is running, and carries nothing but
  /// the fact that the estimated progress written onto the running tasks has
  /// moved.
  ///
  /// Separate from [notifyListeners] because the two have different
  /// audiences. The queue's *shape* — what is in it, what state each task is
  /// in — changes when a task is added, started, finished or removed, and
  /// that is what the task screen draws. Progress is an estimate recomputed
  /// on a 500ms timer, and the only things that show it are the running
  /// cards' progress edges and the shell's capsule.
  ///
  /// Broadcasting the estimate through the notifier meant the whole task
  /// screen rebuilt twice a second for as long as anything ran — re-running
  /// the filter, the sort and the queue-position pass, and rebuilding every
  /// visible card, ~1000 widget builds a tick with seven tasks in the queue —
  /// to move a 3px bar on one of them.
  final ValueNotifier<int> progressTick = ValueNotifier<int>(0);

  /// Returns a stream of events filtered by a specific task ID
  Stream<TaskEvent> subscribeToTask(String taskId) {
    return eventStream.where((event) => event.taskId == taskId);
  }

  void _emit(String taskId, TaskEventType type, [dynamic data]) {
    if (_disposed) return;
    final task = _queue.cast<TaskItem?>().firstWhere((t) => t?.id == taskId, orElse: () => null);
    _eventController.add(TaskEvent(taskId: taskId, taskType: task?.type, type: type, data: data));
  }

  Function(File)? onTaskCompleted;
  Function(TaskItem)? onTaskFinished;
  Function(String, {String level, String? taskId})? onLogAdded;
  Locale? Function()? taskLocale;

  /// The tasks, oldest first. Unmodifiable, and a new list on every
  /// notification — see [_notify].
  List<TaskItem> get queue => _queue;

  /// Puts [tasks] in the queue as they are: nothing is persisted, nothing is
  /// started. [addTask] would try to run them.
  @visibleForTesting
  void setQueueForTest(Iterable<TaskItem> tasks, {bool restored = false}) {
    if (restored) tasks.forEach(_recovery.holdPending);
    _setQueue(tasks);
    _notify();
  }

  /// Whether a Prompt Assistant turn of session [sessionId] is queued or
  /// running. Wider than the session's own `isRunning`, which only flips once
  /// the turn starts: a queued turn has already fixed the reference images it
  /// sends, in the order they had when it was added.
  bool hasLiveAssistantTurn(String sessionId) => _queue.any(
    (t) =>
        t.type == TaskType.promptRefine &&
        t.parameters['sessionId'] == sessionId &&
        (t.status == TaskStatus.pending || t.status == TaskStatus.processing),
  );
  int get concurrencyLimit => _concurrencyLimit;
  int get runningCount => _runningCount;

  TaskQueueService({
    DatabaseService? database,
    this.batchSessionFactory,
    this.batchPayloadBuilder,
    PersistentMediaService? mediaStorage,
    bool? preserveTaskInputs,
    ImageProcessingService? imageProcessing,
    WorkflowNodeRunner? workflowRunner,
    CancellationJournal? cancellationJournal,
  }) : _db = database ?? DatabaseService(),
       _media = mediaStorage ?? PersistentMediaService.instance,
       _preserveTaskInputs = preserveTaskInputs ?? (defaultTargetPlatform == TargetPlatform.macOS),
       _imageProcessing = imageProcessing ?? ImageProcessingService(database: database),
       _workflowRunner =
           workflowRunner ??
           WorkflowNodeRunner(
             database: database,
             mediaStorage: mediaStorage,
             imageProcessing: imageProcessing,
           ),
       _llm = LLMService(database: database) {
    _recovery = TaskRecoveryPolicy(
      cancellationJournal ??
          CancellationJournal.alongsideDatabase(() async => (await _db.database).path),
    );
    _loadFuture = _loadRecentTasks();
  }

  /// The database this queue and its executors read and write. Defaults to
  /// the app's one [DatabaseService]; [AppState] hands down its own, so the
  /// state layer has a single point where the database enters.
  final DatabaseService _db;
  final LLMService _llm;
  late final _execution = TaskExecutionContext(
    database: _db,
    media: _media,
    llm: _llm,
    notify: _notify,
    emit: _emit,
    onFile: (file) => onTaskCompleted?.call(file),
    locale: () => taskLocale?.call(),
    isDisposed: () => _disposed,
  );
  late final _decomposition = ImageDecompositionExecutor(
    _execution,
    _imageProcessing,
    decompositionHistory,
  );
  late final _batch = ImageBatchExecutor(
    _execution,
    snapshot: () => _queue,
    isRunning: _taskRuns.containsKey,
    onFinished: (task) => onTaskFinished?.call(task),
    onCheckpointError: (error, id) =>
        onLogAdded?.call('Batch checkpoint failed: $error', level: 'ERROR', taskId: id),
    batchSessionFactory: batchSessionFactory,
    batchPayloadBuilder: batchPayloadBuilder,
  );

  bool isBatchRefreshing(String id) => _batch.isBatchRefreshing(id);
  Future<void> refreshBatchTask(String id) => _batch.refreshBatchTask(id);
  Future<void> refreshBatchTasks() => _batch.refreshBatchTasks();

  final PersistentMediaService _media;
  final bool _preserveTaskInputs;
  final ImageProcessingService _imageProcessing;
  final WorkflowNodeRunner _workflowRunner;
  late final TaskRecoveryPolicy _recovery;

  bool workflowHeld(String taskId) => _recovery.held(taskId);
  bool workflowCancellationPending(String taskId) => _recovery.cancellationPending(taskId);
  TaskRepository get _tasks => TaskRepository(db: _db);

  /// How many tasks come back from the database on launch.
  ///
  /// Was 10, which made the history a window rather than a list: a session
  /// of a dozen generations lost its first two on the next launch. Rows are
  /// cheap to hold (the log is capped at [TaskItem.maxLogLines]); the list
  /// is a builder, so nothing is laid out until scrolled to.
  static const int reloadLimit = 200;

  Future<void> _loadRecentTasks() async {
    try {
      await UsageRepository(db: _db).replayPending();
    } catch (e) {
      debugPrint('Usage recovery remains pending: $e');
    }
    await _db.cleanupStuckTasks();
    final tasks = await _relabelled(await _db.getRecentTasks(reloadLimit));
    for (final task in tasks) {
      await _recovery.restore(task, _restoreCancelledWorkflow);
    }
    if (tasks.any((task) => task.type == TaskType.imageDecomposition)) {
      await _cleanOrphanedDecompositionFiles();
    }
    if (_preserveTaskInputs) {
      for (var i = 0; i < tasks.length; i++) {
        final task = tasks[i];
        if (task.status != TaskStatus.pending ||
            task.isBatch ||
            task.operationName != null ||
            task.parameters['_privateMediaVersion'] == 1 ||
            task.type == TaskType.aiRename ||
            task.type == TaskType.imageDownload ||
            task.type == TaskType.workflowRun) {
          continue;
        }
        try {
          final snapshot = await snapshotTaskMedia(
            task.imagePaths,
            task.parameters,
            task.type,
            storage: _media,
          );
          final row = task.toMap();
          row['image_path'] = jsonEncode(snapshot.images);
          row['parameters'] = jsonEncode(snapshot.parameters);
          final rescued = TaskItem.fromMap(row);
          await _db.saveTask(rescued);
          tasks[i] = rescued;
        } catch (error) {
          // Never submit/pay for an old queued request whose input could not
          // be rescued. Preserve the paths for explicit recovery/retry.
          task.status = TaskStatus.failed;
          task.error = {'code': 'inputUnavailable', 'message': '$error', 'retrySafe': true};
          await _db.saveTask(task);
        }
      }
    }
    if (_disposed) return;
    // Newest-first from the query, reversed so the queue itself runs oldest
    // to newest — the order `_attemptNextExecution` walks it in, which is
    // what makes a task submitted earlier run earlier.
    _setQueue(tasks.reversed);
    _notify();
  }

  /// Starts pending work after the host has finished restoring application
  /// settings and providers. Keeping this explicit prevents constructors from
  /// opening network requests while a host is still wiring its dependency tree.
  Future<void> resumePendingTasks() async {
    await _loadFuture;
    if (_disposed) return;
    _attemptNextExecution();
    _batch.schedulePoll();
  }

  /// Repairs titles that hold a model's row id instead of its name.
  ///
  /// Rows written before [addTask] resolved the name carry the primary key
  /// ("88") as their label, because the label was the identifier the caller
  /// passed stringified. The label is display-only — the executors route by
  /// `model_pk` — so the history is relabelled as it loads rather than
  /// migrated, and a task whose model has since been deleted keeps the id it
  /// was stored with.
  Future<List<TaskItem>> _relabelled(List<TaskItem> tasks) async {
    bool needsName(TaskItem task) =>
        task.modelDbId != null && task.modelId == task.modelDbId.toString();

    if (!tasks.any(needsName)) return tasks;
    final models = await _db.getModels();
    final names = {
      for (final m in models)
        if (m.id != null) m.id!: m.modelName.isNotEmpty ? m.modelName : m.modelId,
    };
    return [
      for (final task in tasks)
        if (needsName(task) && names[task.modelDbId] != null)
          task.withModelId(names[task.modelDbId]!)
        else
          task,
    ];
  }

  Future<void> addTask(
    List<String> imagePaths,
    dynamic modelIdentifier,
    Map<String, dynamic> params, {
    String? modelIdDisplay,
    TaskType type = TaskType.imageProcess,
    bool useStream = true,
    String? id,
  }) async {
    await _loadFuture;
    if (_disposed) return;
    // Display only: the executors route by [modelDbId]. Callers that pass the
    // row id and no display string used to label the task with the primary
    // key ("88") — the lookup below replaces it with the model's own name.
    String modelIdStr = modelIdDisplay ?? modelIdentifier.toString();
    int? modelDbId;
    String? channelTag;
    int? channelColor;
    var taskParams = Map<String, dynamic>.of(params);

    if (modelIdentifier is int ||
        type == TaskType.imageProcess ||
        type == TaskType.videoGenerate ||
        type == TaskType.imageDecomposition) {
      modelDbId = modelIdentifier is int ? modelIdentifier : null;
      // Fetch model and channel info for visual continuity in history
      final models = await _db.getModels();
      final model = models.cast<LLMModel?>().firstWhere(
        (m) => modelIdentifier is int ? m?.id == modelDbId : m?.modelId == modelIdentifier,
        orElse: () => null,
      );
      if (model != null) {
        modelDbId = model.id;
        if (modelIdDisplay == null) {
          modelIdStr = model.modelName.isNotEmpty ? model.modelName : model.modelId;
        }
        final channelId = model.channelId;
        if (channelId != null) {
          final channel = await _db.getChannel(channelId);
          if (channel != null) {
            channelTag = channel.tag;
            channelColor = channel.tagColor;
            taskParams = snapshotGenerationTask(
              model: model,
              channel: channel,
              type: type,
              imagePaths: imagePaths,
              options: params,
              profile: await GenerationProfileStore.read(_db, model.id),
            );
          }
        }
      }
    }

    if (_preserveTaskInputs) {
      final snapshot = await snapshotTaskMedia(imagePaths, taskParams, type, storage: _media);
      imagePaths = snapshot.images;
      taskParams = snapshot.parameters;
    }
    if (type == TaskType.imageDecomposition) {
      final intent = GenerationRequest.fromTask(taskParams);
      if (intent == null || intent.modelRowId != modelDbId || modelDbId == null) {
        throw const DecompositionFailure('configurationChanged');
      }
      final data = ImageDecompositionTaskData.fromJson(
        taskParams[ImageDecompositionTaskData.key] as Map<String, dynamic>,
      );
      await _decomposition.loadSource(intent, data);
    }
    if (_disposed) return;

    final task = TaskItem(
      id: id ?? _uuid.v4(),
      type: type,
      imagePaths: imagePaths,
      modelId: modelIdStr,
      modelDbId: modelDbId,
      channelTag: channelTag,
      channelColor: channelColor,
      parameters: taskParams,
      executionMode: params['executionMode'] == 'batch' && type == TaskType.imageProcess
          ? TaskExecutionMode.batch
          : TaskExecutionMode.immediate,
      useStream: useStream,
    );
    if (type == TaskType.imageProcess) {
      task.addLog('Task created for ${imagePaths.length} images using $modelIdStr.');
    } else if (type == TaskType.imageDownload) {
      task.addLog('Download task created for ${imagePaths.length} URLs.');
    } else if (type == TaskType.promptRefine) {
      task.addLog('Prompt refinement task created using $modelIdStr.');
    } else if (type == TaskType.aiRename) {
      task.addLog('AI Batch Rename task created for ${imagePaths.length} files using $modelIdStr.');
    } else if (type == TaskType.videoGenerate) {
      task.addLog('Video generation task created using $modelIdStr.');
    } else if (type == TaskType.imageDecomposition) {
      task.addLog('Image processing task created using $modelIdStr.');
    } else if (type == TaskType.workflowRun) {
      task.addLog('Workflow task created: $modelIdStr.');
    }

    if (task.isBatch) await _batch.prepare(task);
    // Publish only after durable acceptance.
    await _db.saveTask(task);
    _setQueue([..._queue, task]);

    _notify();
    _attemptNextExecution();
  }

  /// Adopt a task atomically persisted by an external submission service.
  Future<void> enqueuePersistedTask(TaskItem task) async {
    await _loadFuture;
    if (_disposed) throw StateError('Task queue is closed');
    if (task.type == TaskType.workflowRun && _queuedTask(task.id) == null) {
      await _recovery.restore(task, _restoreCancelledWorkflow);
      if (_disposed) throw StateError('Task queue is closed');
    }
    if (_queuedTask(task.id) == null) _setQueue([..._queue, task]);
    _notify();
    _attemptNextExecution();
  }

  Future<void> get ready => _loadFuture;

  // Actions for different IDs are independent. The executor does not acquire
  // this lock, so an action can safely wait for its final save.
  Future<void> _serializeTaskAction(String id, Future<void> Function() action) async {
    final previous = _taskActions[id] ?? _loadFuture;
    final next = previous.then((_) async {
      if (!_disposed) await action();
    });
    final settled = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    _taskActions[id] = settled;
    try {
      await next;
    } finally {
      if (identical(_taskActions[id], settled)) unawaited(_taskActions.remove(id));
    }
  }

  TaskItem? _queuedTask(String id) => _queue.where((task) => task.id == id).firstOrNull;

  bool Function() _cancellationProbe(TaskItem task) {
    final run = _taskRuns[task.id]!;
    return () => run.cancelled || run.finishing || _disposed;
  }

  /// Install every cancellation before waiting on I/O. One rejected save
  /// must not abort the other requests or allow them to start in the meantime.
  Future<List<String>> cancelTasks(Iterable<String> ids) async {
    final results = await Future.wait(
      ids.map((id) async {
        try {
          await cancelTask(id);
          return null;
        } catch (_) {
          return id;
        }
      }),
    );
    return results.whereType<String>().toList();
  }

  Future<void> cancelTask(String taskId) => _serializeTaskAction(taskId, () async {
    final task = _queuedTask(taskId);
    if (task == null) return;
    if (task.isBatch) {
      await _batch.cancel(task);
      return;
    }
    if (task.type == TaskType.workflowRun && !task.isTerminal) {
      await _requestWorkflowCancellation(task);
      return;
    }
    final run = _taskRuns[taskId];
    if (run?.finishing == true ||
        (task.status != TaskStatus.pending && task.status != TaskStatus.processing)) {
      return;
    }
    if (run != null) run.cancelled = true;
    task.imagePreview = null;
    task.status = TaskStatus.cancelled;
    task.addLog('Task cancelled by user.');
    _emit(task.id, TaskEventType.statusChanged, task.status);
    try {
      await _db.saveTask(task);
    } finally {
      _notify();
    }
  });

  /// Whether [task] can pick its upstream job back up instead of submitting
  /// a new one: an async image or video task that ended — failed, or cancelled — after its
  /// job was accepted (and billed). The poll gave up at its deadline, a poll
  /// failed three times running, the download broke, or the user stopped
  /// watching: in every case the result may exist upstream already, and a
  /// [retryTask] would pay for it again.
  static bool canResumeVideoJob(TaskItem task) =>
      (task.type == TaskType.videoGenerate ||
          (task.type == TaskType.imageProcess &&
              task.operationSurface == ImageJob.surface &&
              ImageJob.fromJson(task.parameters[ImageJob.taskKey])?.id == task.operationName)) &&
      (task.operationName?.isNotEmpty ?? false) &&
      (task.status == TaskStatus.failed || task.status == TaskStatus.cancelled);

  /// Re-queues a task on its existing upstream job: the executor
  /// resumes polling it (with a fresh deadline) and downloads the result,
  /// submitting nothing. See [canResumeVideoJob].
  Future<void> resumeVideoJob(String taskId) => _serializeTaskAction(taskId, () async {
    if (_queuedTask(taskId)?.isTerminal != true) return;
    await _taskRuns[taskId]?.done.future;
    final task = _queuedTask(taskId);
    if (_disposed || task == null) return;
    if (!canResumeVideoJob(task)) return;
    await _requeue(task, (pending) {
      pending.addLog('Resuming upstream job ${task.operationName}; no new job is submitted.');
    });
  });

  /// Re-queues a failed or cancelled task for another attempt.
  Future<void> retryTask(String taskId, {bool confirmDecompositionResend = false}) {
    if (_taskRetries[taskId] case final existing?) return existing;
    final retry =
        _serializeTaskAction(taskId, () async {
          final decomposition = await _decompositionTaskForAction(taskId);
          if (decomposition != null) {
            await _retryDecomposition(taskId, confirmResend: confirmDecompositionResend);
            return;
          }
          if (_queuedTask(taskId)?.isTerminal != true) return;
          await _taskRuns[taskId]?.done.future;
          await _batch.waitForRefresh(taskId);
          final task = _queuedTask(taskId);
          if (_disposed || task == null) return;
          if (task.status != TaskStatus.failed && task.status != TaskStatus.cancelled) {
            return;
          }
          if (task.isBatch) {
            if (!task.canRemove) return;
            await addTask(task.imagePaths, task.modelDbId ?? task.modelId, {
              ...task.parameters,
              'executionMode': 'batch',
            }, useStream: false);
            return;
          }
          // A retry is a request for a fresh attempt, so a video task forgets its
          // upstream job and submits a new one. Only an interrupted run resumes
          // its job (see TaskRepository.cleanupStuckTasks), or the user asking for
          // exactly that ([resumeVideoJob]).
          await _requeue(task, (pending) {
            if (pending.type == TaskType.workflowRun) {
              _resetWorkflowRunForRetry(pending);
              return;
            }
            if (pending.operationName == null && pending.type != TaskType.videoGenerate) return;
            pending.parameters.remove(videoJobOriginKey);
            pending.parameters.remove('video_usage_row_id');
            if (pending.operationName case final previous?) {
              pending.addLog(
                'Previous upstream job $previous is not reused; a new job will be submitted.',
              );
            }
            pending.operationName = null;
            pending.operationSurface = null;
            pending.parameters.remove(ImageJob.taskKey);
          });
        }).whenComplete(() {
          _taskRetries.remove(taskId);
        });
    _taskRetries[taskId] = retry;
    return retry;
  }

  Future<void> _requeue(TaskItem task, void Function(TaskItem) prepare) async {
    final previousAttempt = task.workflowRun == null ? null : CancellationIntent.fromTask(task);
    final pending = TaskItem.fromMap(task.toMap());
    if (previousAttempt != null) pending.parameters[CancellationIntent.attemptKey] = _uuid.v4();
    prepare(pending);
    _prepareRequeue(pending);
    await _db.saveTask(pending);
    if (previousAttempt != null) await _recovery.clear(previousAttempt);
    task
      ..status = pending.status
      ..logs = pending.logs
      ..error = pending.error
      ..warnings = pending.warnings
      ..progress = pending.progress
      ..startTime = pending.startTime
      ..endTime = pending.endTime
      ..operationName = pending.operationName
      ..operationSurface = pending.operationSurface;
    task.parameters
      ..clear()
      ..addAll(pending.parameters);
    if (previousAttempt != null) _recovery.release(task.id);
    if (task.type == TaskType.workflowRun && task.workflowRun != null) {
      _emit(task.id, TaskEventType.workflowNodeUpdated, task.workflowRun!.toJson());
    }
    _notify();
    _attemptNextExecution();
  }

  void _prepareRequeue(TaskItem task) {
    task.error = null;
    task.warnings = [];
    task.status = TaskStatus.pending;
    final decomposition = task.decomposition;
    task.progress = decomposition == null
        ? (task.type == TaskType.workflowRun ? task.workflowRun?.progress : null)
        : decomposition.completed / decomposition.steps.length;
    task.startTime = null;
    task.endTime = null;
    task.addLog('Task re-queued by user.');
  }

  /// Removes a finished task — completed, failed or cancelled — from the
  /// queue and deletes its row.
  ///
  /// A waiting or running task is left alone, row included. The row used to be
  /// deleted unconditionally while the in-memory guard kept the task queued,
  /// so "Clear All" on a queue with waiting tasks silently dropped their rows:
  /// they vanished on the next launch, and every later save of their progress
  /// wrote back into a table that no longer had them.
  ///
  /// An id that is not in the queue at all only has its row deleted — a stale
  /// row is still worth clearing.
  Future<void> removeTask(String taskId) => _serializeTaskAction(taskId, () async {
    if (_queuedTask(taskId) case final task? when !task.canRemove) return;
    await _taskRuns[taskId]?.done.future;
    await _batch.waitForRefresh(taskId);
    if (_disposed) return;
    if (await _decompositionTaskForAction(taskId) != null) {
      await _removeDecomposition(taskId);
      return;
    }
    if (_queuedTask(taskId) case final task? when !task.canRemove) return;
    await _db.deleteTask(taskId);
    _setQueue(_queue.where((task) => task.id != taskId));
    _notify();
  });

  void updateConcurrency(int newLimit) {
    _concurrencyLimit = newLimit;
    _notify();
    _attemptNextExecution();
  }

  void refreshQueue() {
    _notify();
  }

  void _attemptNextExecution() {
    while (!_disposed && _runningCount < _concurrencyLimit) {
      final nextTask = _queue
          .where(
            (task) =>
                task.status == TaskStatus.pending &&
                !_taskRuns.containsKey(task.id) &&
                !_cancellingWorkflows.contains(task.id) &&
                !_recovery.held(task.id),
          )
          .firstOrNull;
      if (nextTask == null) return;
      final run = _TaskRun();
      _taskRuns[nextTask.id] = run;
      _runningCount++;
      if (nextTask.type != TaskType.imageDecomposition && nextTask.type != TaskType.workflowRun) {
        _startProgressTimer();
      }
      unawaited(_executeTask(nextTask, run));
    }
  }

  Future<void> _executeTask(TaskItem task, _TaskRun run) async {
    try {
      if (task.type == TaskType.workflowRun) {
        await _executeWorkflowRunTask(task, run);
      } else {
        await _executeOrdinaryTask(task, run);
      }
    } finally {
      _runningCount--;
      _taskRuns.remove(task.id);
      run.done.complete();
      if (task.isBatch) {
        if (task.canRefresh && task.batchState?['cancelRequested'] == true) {
          unawaited(refreshBatchTask(task.id).catchError((Object _) {}));
        }
        _batch.schedulePoll();
      }
      _notify();
      _attemptNextExecution();
    }
  }

  Future<void> _executeOrdinaryTask(TaskItem task, _TaskRun run) async {
    var succeeded = false;
    var batchCheckpointed = false;
    task.error = null;
    task.imagePreview = null;
    task.status = TaskStatus.processing;
    task.startTime = DateTime.now();
    try {
      _emit(task.id, TaskEventType.statusChanged, task.status);
      onLogAdded?.call(
        'Processing task ${_shortId(task.id)}...',
        level: 'RUNNING',
        taskId: task.id,
      );
      _notify();
      // A provider must never receive work still marked pending on disk: a
      // restart would otherwise resubmit a potentially billed request.
      await _db.saveTask(task);
      if (run.cancelled || _disposed) return;
      final attempt = TaskAttempt(
        _execution,
        task,
        cancelled: _cancellationProbe(task),
        canCheckpoint: () => identical(_taskRuns[task.id], run) && !run.finishing,
      );
      if (task.type == TaskType.imageProcess) {
        if (task.isBatch) {
          await _batch.submit(task);
          batchCheckpointed = true;
          return;
        }
        await attempt.executeImageProcess();
      } else if (task.type == TaskType.imageDownload) {
        await attempt.executeDownload();
      } else if (task.type == TaskType.promptRefine) {
        await attempt.executePromptRefine();
      } else if (task.type == TaskType.aiRename) {
        await attempt.executeAiRename();
      } else if (task.type == TaskType.videoGenerate) {
        await attempt.executeVideoGenerate();
      } else if (task.type == TaskType.imageDecomposition) {
        await _decomposition.execute(task, attempt.cancelled);
      }

      succeeded = !run.cancelled && !_disposed;
    } catch (e) {
      if (task.type == TaskType.imageProcess && e is LLMApiException && e.isJobEnded) {
        task.operationName = null;
        task.operationSurface = null;
        task.parameters.remove(ImageJob.taskKey);
      }
      if (!run.cancelled && !_disposed) {
        task.status = task.isBatch ? TaskStatus.awaitingRemote : TaskStatus.failed;
        if (task.isBatch) {
          task.batchState?['lastError'] = e.toString();
          task.batchState?['paused'] = true;
          if (task.batchState?['phase'] == 'submitting' &&
              e is LLMApiException &&
              const [400, 401, 403, 404, 413, 422, 429].contains(e.statusCode)) {
            task.batchState?['settled'] = true;
            task.batchState?['phase'] = 'rejected';
            task.status = TaskStatus.failed;
          }
        }
        task.error = e is DecompositionFailure
            ? {'code': e.code, 'message': e.toString(), 'retrySafe': false}
            : taskFailure(e, locale: taskLocale?.call());
        final message = e is VideoJobOriginFailure ? task.error!['message'] as String : '$e';
        _emit(task.id, TaskEventType.statusChanged, task.status);
        _emit(task.id, TaskEventType.error, message);
        task.addLog('Error: $message');
        onLogAdded?.call(
          'Task ${_shortId(task.id)} failed: $message',
          level: 'ERROR',
          taskId: task.id,
        );
      }
    } finally {
      run.finishing = true;
      task.imagePreview = null;
      if (task.isTerminal) task.endTime ??= DateTime.now();

      var saved = false;
      try {
        if (succeeded) {
          final completed = TaskItem.fromMap(task.toMap())
            ..status = TaskStatus.completed
            ..endTime = DateTime.now()
            ..addLog('Task completed successfully.');
          if (task.type == TaskType.imageDecomposition) _completeDecomposition(completed);
          await _db.saveTask(completed);
          task
            ..status = completed.status
            ..endTime = completed.endTime
            ..logs = completed.logs;
          task.parameters
            ..clear()
            ..addAll(completed.parameters);
        } else if (!batchCheckpointed) {
          await _db.saveTask(task);
        }
        saved = true;
      } catch (error) {
        if (!run.cancelled) {
          task.status = task.isBatch && task.batchState?['settled'] != true
              ? TaskStatus.awaitingRemote
              : TaskStatus.failed;
        }
        if (task.isTerminal) task.endTime ??= DateTime.now();
        task.error = taskFailure(error);
        task.addLog('Could not save task state: $error');
        _emit(task.id, TaskEventType.statusChanged, task.status);
        _emit(task.id, TaskEventType.error, error.toString());
      }
      if (saved && task.isTerminal) {
        if (succeeded) {
          _emit(task.id, TaskEventType.statusChanged, task.status);
          _reportTaskCompletion(task);
          if (task.modelDbId case final id? when task.type != TaskType.imageDecomposition) {
            unawaited(
              _handleEstimationCheckpoint(id).catchError((Object error) {
                debugPrint('Could not save task timing for model $id: $error');
              }),
            );
          }
        }
        if (!_disposed) onTaskFinished?.call(task);
      }
    }
  }

  void _reportTaskCompletion(TaskItem task) {
    onLogAdded?.call('Task ${_shortId(task.id)} finished.', level: 'SUCCESS', taskId: task.id);
  }

  String _shortId(String id) => id.length <= 8 ? id : id.substring(0, 8);

  Future<void> _handleEstimationCheckpoint(int modelDbId) async {
    final models = await _db.getModels();
    final model = models.cast<LLMModel?>().firstWhere(
      (m) => m?.id == modelDbId,
      orElse: () => null,
    );

    if (model != null) {
      final int count = model.tasksSinceUpdate + 1;
      final mean = model.estMeanMs ?? 0.0;

      if (count >= 10 || mean == 0) {
        await _updateModelCheckpoint(modelDbId);
      } else {
        await _db.updateModelEstimation(modelDbId, mean, model.estSdMs ?? 0.0, count);
      }
    }
  }

  void _startProgressTimer() {
    _progressTimer?.cancel();
    _cachedModelsForProgress = null;
    _progressTimer = Timer.periodic(const Duration(milliseconds: 500), (_) => _updateProgress());
  }

  void _stopProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _cachedModelsForProgress = null;
  }

  Future<void> _updateProgress() async {
    bool hasActive = false;
    _cachedModelsForProgress ??= await _db.getModels();
    final models = _cachedModelsForProgress!;

    for (final task in _queue) {
      if (!task.isBatch &&
          task.type != TaskType.imageDecomposition &&
          task.type != TaskType.workflowRun &&
          task.status == TaskStatus.processing &&
          task.startTime != null) {
        hasActive = true;
        // Find checkpoint for this model
        final model = models.cast<LLMModel?>().firstWhere(
          (m) => m?.id == task.modelDbId,
          orElse: () => null,
        );

        if (model != null) {
          final mean = model.estMeanMs ?? 0.0;
          final sd = model.estSdMs ?? 0.0;

          if (mean > 0) {
            final targetMs = mean + (2 * sd);
            final elapsed = DateTime.now().difference(task.startTime!).inMilliseconds;
            task.progress = math.min(elapsed / targetMs, 0.99);
          }
        }
      }
    }

    if (hasActive) {
      if (!_disposed) progressTick.value++;
    } else {
      _stopProgressTimer();
    }
  }

  Future<void> _updateModelCheckpoint(int modelDbId) async {
    final durations = await _db.getTaskDurations(modelDbId, 50);

    if (durations.length >= 3) {
      // Calculate Mean
      final mean = durations.reduce((a, b) => a + b) / durations.length;
      // Calculate Standard Deviation
      final variance =
          durations.map((d) => math.pow(d - mean, 2)).reduce((a, b) => a + b) / durations.length;
      final sd = math.sqrt(variance);

      await _db.updateModelEstimation(modelDbId, mean, sd, 0);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _batch.dispose();
    _progressTimer?.cancel();
    _eventController.close();
    progressTick.dispose();
    super.dispose();
  }
}

class _TaskRun {
  Object? cancellationError;
  Future<void>? cancellationMarker;
  final done = Completer<void>();
  bool cancelled = false;
  bool finishing = false;
}
