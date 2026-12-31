part of 'task_queue_service.dart';

/// Queue operations and durable lifecycle transitions for [TaskType.workflowRun].
extension WorkflowQueue on TaskQueueService {
  static const String _workflowSnapshotKey = 'workflowSnapshot';
  static const String _workflowOutputDirKey = 'workflowOutputDirectory';
  static const String _workflowBatchRowsKey = 'workflowBatchRows';
  static const String _workflowBatchSkipPauseKey = 'workflowBatchSkipPause';
  static const String _workflowInputSnapshotsKey = 'workflowInputSnapshots';
  static const String _workflowInputFingerprintsKey = 'workflowInputFingerprints';

  static Map<String, String> _readStringMap(dynamic raw) {
    if (raw is! Map) return const {};
    return {for (final entry in raw.entries) entry.key.toString(): entry.value?.toString() ?? ''};
  }

  /// Submits a workflow DAG as a single [TaskType.workflowRun] queue entry.
  ///
  /// Snapshots external input images on macOS sandboxed hosts before queueing.
  Future<String> submitWorkflowRun({
    required WorkflowDocument workflow,
    WorkflowRunDocument? previousRun,
    Set<String>? targetNodeIds,
    Set<String>? forceRerunNodeIds,
    String? outputDirectory,
  }) async {
    await ready;
    final validation = WorkflowValidator.validate(workflow);
    if (!validation.isValid) {
      throw StateError(
        'Workflow validation failed: ${validation.issues.where((i) => i.isError).map((i) => i.code.name).join(', ')}',
      );
    }

    final skippedIds = validation.skippedNodeIds;
    if ((targetNodeIds != null &&
            targetNodeIds.isNotEmpty &&
            targetNodeIds.every(skippedIds.contains)) ||
        (forceRerunNodeIds != null &&
            forceRerunNodeIds.isNotEmpty &&
            forceRerunNodeIds.every(skippedIds.contains))) {
      throw StateError('Target nodes are disabled.');
    }

    final executionScope = WorkflowRunReducer.scope(workflow, targetNodeIds);
    final sourcePaths = <String>[
      for (final node in workflow.nodes)
        if (node.type == WorkflowNodeType.imageInput &&
            !skippedIds.contains(node.id) &&
            (executionScope == null || executionScope.contains(node.id)) &&
            node.imagePath.trim().isNotEmpty)
          node.imagePath.trim(),
    ];
    final inputFingerprints = <String, String>{
      for (final path in sourcePaths) path: WorkflowSignature.fileFingerprint(path),
    };
    final existingSourcePaths = [
      for (final path in sourcePaths)
        if (File(path).existsSync()) path,
    ];
    Map<String, String> inputSnapshots = const {};
    if (_preserveTaskInputs && existingSourcePaths.isNotEmpty) {
      inputSnapshots = await _media.snapshot(existingSourcePaths);
    }

    final runId = _uuid.v4();
    final taskId = _uuid.v4();
    final initialNodes = <String, WorkflowNodeRunState>{};
    for (final node in workflow.nodes) {
      if (skippedIds.contains(node.id)) {
        initialNodes[node.id] = WorkflowNodeRunState(
          nodeId: node.id,
          status: WorkflowNodeStatus.skipped,
          finishedAt: DateTime.now(),
        );
        continue;
      }
      final prev = previousRun?.nodes[node.id];
      final forced = forceRerunNodeIds?.contains(node.id) ?? false;
      if (executionScope != null && !executionScope.contains(node.id)) {
        initialNodes[node.id] = (prev != null && prev.succeeded)
            ? prev.copyWith(manualOverrideLocked: false)
            : WorkflowNodeRunState(nodeId: node.id);
      } else if (forced) {
        initialNodes[node.id] = WorkflowNodeRunState(
          nodeId: node.id,
          status: WorkflowNodeStatus.queued,
          manualOverrideLocked: false,
        );
      } else if (prev != null && prev.succeeded) {
        // Carry prior succeeded state into the run document so the scheduler
        // can reuse it when its deterministic inputSignature still matches.
        // Clear manualOverrideLocked across runs so edits to manualPromptOverride
        // or unlocking take effect immediately.
        initialNodes[node.id] = prev.copyWith(manualOverrideLocked: false);
      } else {
        initialNodes[node.id] = WorkflowNodeRunState(
          nodeId: node.id,
          status: WorkflowNodeStatus.queued,
          manualOverrideLocked: false,
        );
      }
    }

    final run = WorkflowRunDocument(
      runId: runId,
      workflowId: workflow.id,
      workflowName: workflow.name,
      taskId: taskId,
      status: WorkflowRunStatus.pending,
      nodes: initialNodes,
      nodeOrder: validation.topologicalOrder,
      targetNodeIds: targetNodeIds,
      forceRerunNodeIds: forceRerunNodeIds ?? const {},
    );

    final params = <String, dynamic>{
      WorkflowRunDocument.taskKey: run.toJson(),
      _workflowSnapshotKey: workflow.toJson(),
      if (inputSnapshots.isNotEmpty) _workflowInputSnapshotsKey: inputSnapshots,
      if (inputFingerprints.isNotEmpty) _workflowInputFingerprintsKey: inputFingerprints,
      _workflowOutputDirKey: ?outputDirectory,
    };

    await addTask(
      const [],
      workflow.name,
      params,
      modelIdDisplay: workflow.name,
      type: TaskType.workflowRun,
      useStream: true,
      id: taskId,
    );
    _emit(taskId, TaskEventType.workflowNodeUpdated, run.toJson());
    return taskId;
  }

  /// Submits a batch variable list run as a single [TaskType.workflowRun] queue entry.
  ///
  /// Snapshots every base `imageInput` path and every batch row override path on
  /// sandboxed hosts before queueing.
  Future<String> submitWorkflowBatchRun({
    required WorkflowDocument workflow,
    WorkflowRunDocument? previousRun,
    List<WorkflowBatchRow>? rows,
    bool? skipPauseForReview,
    String? outputDirectory,
  }) async {
    await ready;
    final effectiveRows = workflow.batchConfig.resolveRows(rows);
    if (effectiveRows.isEmpty) {
      throw StateError('Workflow batch run has no enabled rows.');
    }
    final validation = WorkflowValidator.validate(workflow);
    if (!validation.isValid) {
      throw StateError(
        'Workflow validation failed: ${validation.issues.where((i) => i.isError).map((i) => i.code.name).join(', ')}',
      );
    }

    final skippedIds = validation.skippedNodeIds;
    final imageInputIds = {
      for (final node in workflow.nodes)
        if (node.type == WorkflowNodeType.imageInput && !skippedIds.contains(node.id)) node.id,
    };
    final sourcePaths = <String>{
      for (final node in workflow.nodes)
        if (node.type == WorkflowNodeType.imageInput &&
            !skippedIds.contains(node.id) &&
            node.imagePath.trim().isNotEmpty &&
            effectiveRows.any((row) => (row.values[node.id] ?? '').trim().isEmpty))
          node.imagePath.trim(),
      for (final row in effectiveRows)
        for (final entry in row.values.entries)
          if (imageInputIds.contains(entry.key) && entry.value.trim().isNotEmpty)
            entry.value.trim(),
    }.toList();
    final inputFingerprints = <String, String>{
      for (final path in sourcePaths) path: WorkflowSignature.fileFingerprint(path),
    };
    final existingSourcePaths = [
      for (final path in sourcePaths)
        if (File(path).existsSync()) path,
    ];
    Map<String, String> inputSnapshots = const {};
    if (_preserveTaskInputs && existingSourcePaths.isNotEmpty) {
      inputSnapshots = await _media.snapshot(existingSourcePaths);
    }

    final runId = _uuid.v4();
    final taskId = _uuid.v4();
    final initialNodes = <String, WorkflowNodeRunState>{
      for (final node in workflow.nodes)
        node.id: skippedIds.contains(node.id)
            ? WorkflowNodeRunState(
                nodeId: node.id,
                status: WorkflowNodeStatus.skipped,
                finishedAt: DateTime.now(),
              )
            : (previousRun?.nodes[node.id]?.succeeded == true)
            ? previousRun!.nodes[node.id]!.copyWith(manualOverrideLocked: false)
            : WorkflowNodeRunState(nodeId: node.id, status: WorkflowNodeStatus.queued),
    };
    final batchItems = [
      for (final row in effectiveRows)
        WorkflowBatchItemRun(rowId: row.id, label: row.label, status: WorkflowRunStatus.pending),
    ];

    final run = WorkflowRunDocument(
      runId: runId,
      workflowId: workflow.id,
      workflowName: workflow.name,
      taskId: taskId,
      status: WorkflowRunStatus.pending,
      nodes: initialNodes,
      nodeOrder: validation.topologicalOrder,
      batchItems: batchItems,
      activeBatchIndex: 0,
    );

    final params = <String, dynamic>{
      WorkflowRunDocument.taskKey: run.toJson(),
      _workflowSnapshotKey: workflow
          .copyWith(batchConfig: workflow.batchConfig.copyWith(rows: effectiveRows))
          .toJson(),
      _workflowBatchRowsKey: [for (final row in effectiveRows) row.toJson()],
      _workflowBatchSkipPauseKey: skipPauseForReview ?? workflow.batchConfig.skipPauseForReview,
      if (inputSnapshots.isNotEmpty) _workflowInputSnapshotsKey: inputSnapshots,
      if (inputFingerprints.isNotEmpty) _workflowInputFingerprintsKey: inputFingerprints,
      _workflowOutputDirKey: ?outputDirectory,
    };

    await addTask(
      const [],
      workflow.name,
      params,
      modelIdDisplay: '${workflow.name} (×${effectiveRows.length})',
      type: TaskType.workflowRun,
      useStream: true,
      id: taskId,
    );
    _emit(taskId, TaskEventType.workflowNodeUpdated, run.toJson());
    return taskId;
  }

  /// Approves a node paused at `WorkflowNodeStatus.pausedForReview` and
  /// requeues the same `TaskItem` so downstream waves execute immediately.
  Future<void> resumePausedWorkflowNode({
    required String taskId,
    required String nodeId,
    String? overridePrompt,
    bool lockOverride = false,
  }) => _serializeTaskAction(taskId, () async {
    await _taskRuns[taskId]?.done.future;
    final task = _queuedTask(taskId);
    if (_disposed ||
        task == null ||
        task.type != TaskType.workflowRun ||
        task.status != TaskStatus.awaitingRemote) {
      return;
    }
    final run = task.workflowRun;
    if (run == null) return;
    if (_recovery.cancellationPending(task.id)) {
      throw StateError('Workflow cancellation awaiting storage recovery.');
    }
    final nextRun = WorkflowRunReducer.approve(
      run,
      nodeId,
      now: DateTime.now(),
      overridePrompt: overridePrompt,
      lockOverride: lockOverride,
    );
    if (nextRun == null) return;
    final stillPaused = nextRun.status == WorkflowRunStatus.pausedForReview;
    await _persistWorkflowRun(
      task,
      nextRun,
      log: stillPaused
          ? 'Approved workflow node $nodeId; awaiting remaining paused nodes.'
          : 'Approved workflow node $nodeId; resuming downstream.',
    );
    if (!stillPaused) _attemptNextExecution();
  });

  /// Resets failed/cancelled workflow run and batch item states for a task retry
  /// while preserving completed nodes and completed batch rows.
  void _resetWorkflowRunForRetry(TaskItem pending) {
    final run = pending.workflowRun;
    if (run == null) return;
    Set<String>? scope;
    final rawWorkflow = pending.parameters[_workflowSnapshotKey];
    if (run.targetNodeIds != null && rawWorkflow is Map) {
      try {
        final workflow = WorkflowDocument.fromJson(Map<String, dynamic>.from(rawWorkflow));
        scope = WorkflowRunReducer.scope(workflow, run.targetNodeIds);
      } catch (_) {}
    }

    final nextRun = WorkflowRunReducer.retry(run, scope: scope);
    pending.parameters[WorkflowRunDocument.taskKey] = nextRun.toJson();
    pending.progress = nextRun.progress;
  }

  /// Stage the checkpoint on a detached row. A rejected write must not make
  /// an approval runnable or publish a cancellation the database never saw.
  Future<void> _persistWorkflowRun(
    TaskItem task,
    WorkflowRunDocument run, {
    String? log,
    Object? error,
    bool publish = true,
  }) async {
    final status = switch (run.status) {
      WorkflowRunStatus.pending => TaskStatus.pending,
      WorkflowRunStatus.running => TaskStatus.processing,
      WorkflowRunStatus.pausedForReview => TaskStatus.awaitingRemote,
      WorkflowRunStatus.completed || WorkflowRunStatus.partialFailed => TaskStatus.completed,
      WorkflowRunStatus.failed => TaskStatus.failed,
      WorkflowRunStatus.cancelled => TaskStatus.cancelled,
    };
    final changed = task.status != status;
    final next = TaskItem.fromMap(task.toMap())
      ..status = status
      ..progress = run.progress
      ..error = error == null ? null : taskFailure(error, locale: taskLocale?.call());
    if (changed && status == TaskStatus.processing) next.startTime = DateTime.now();
    if (next.isTerminal) next.endTime = run.finishedAt ?? DateTime.now();
    if (log != null) next.addLog(log);
    next.parameters[WorkflowRunDocument.taskKey] = run.toJson();
    await _db.saveTask(next);
    task
      ..status = status
      ..startTime = next.startTime
      ..endTime = next.endTime
      ..error = next.error
      ..progress = next.progress;
    if (log != null) task.logs = next.logs;
    task.parameters[WorkflowRunDocument.taskKey] = next.parameters[WorkflowRunDocument.taskKey];
    if (!publish) return;
    _emit(task.id, TaskEventType.workflowNodeUpdated, run.toJson());
    _emit(task.id, TaskEventType.progress, task.progress);
    if (changed || log != null) {
      _emit(task.id, TaskEventType.statusChanged, task.status);
      _notify();
    }
  }

  /// Restored work cannot run on any scheduler tick until this explicit
  /// user action commits a fresh attempt. Keep the original node checkpoints.
  Future<void> confirmRestoredWorkflow(String taskId) => _serializeTaskAction(taskId, () async {
    final task = _queuedTask(taskId);
    if (task == null ||
        task.type != TaskType.workflowRun ||
        task.status != TaskStatus.pending ||
        !_recovery.held(taskId) ||
        _recovery.cancellationPending(taskId) ||
        task.workflowRun?.status != WorkflowRunStatus.pending) {
      return;
    }
    await _requeue(task, (_) {});
  });

  Future<void> _restoreCancelledWorkflow(TaskItem task) => _persistWorkflowRun(
    task,
    WorkflowRunReducer.terminate(
      task.workflowRun!,
      WorkflowRunStatus.cancelled,
      now: DateTime.now(),
    ),
    log: 'Recovered workflow cancellation.',
    publish: false,
  );

  Future<void> _requestWorkflowCancellation(TaskItem task) async {
    _cancellingWorkflows.add(task.id);
    try {
      final active = _taskRuns[task.id];
      if (active != null) {
        if (!active.finishing) {
          active.cancelled = true;
          active.cancellationMarker = _recovery.record(task);
        }
        await active.done.future;
        if (active.cancellationError case final error?) throw error;
      }
      if (!task.isTerminal) {
        await (active?.cancellationMarker ?? _recovery.record(task));
        await _cancelWorkflowTask(task);
      }
      if (task.status == TaskStatus.cancelled) {
        await _recovery.clear(CancellationIntent.fromTask(task));
        _recovery.release(task.id);
      }
    } finally {
      _cancellingWorkflows.remove(task.id);
    }
  }

  Future<void> _cancelWorkflowTask(TaskItem task) async {
    final run = task.workflowRun!;
    try {
      await _persistWorkflowRun(
        task,
        WorkflowRunReducer.terminate(run, WorkflowRunStatus.cancelled, now: DateTime.now()),
        log: 'Workflow cancelled by user.',
      );
    } catch (error) {
      // Neither a scheduler tick nor approving a paused node may resume it.
      await _failWorkflowTask(task, run, error);
      rethrow;
    }
  }

  Future<void> _failWorkflowTask(TaskItem task, WorkflowRunDocument run, Object error) async {
    final failed = run.status == WorkflowRunStatus.failed
        ? run
        : WorkflowRunReducer.terminate(
            run,
            WorkflowRunStatus.failed,
            now: DateTime.now(),
            errorMessage: error.toString(),
          );
    try {
      await _persistWorkflowRun(task, failed, log: 'Error: $error', error: error);
    } catch (saveError) {
      // With storage unavailable even a failure cannot be committed. Block
      // local execution and surface the fault, never publish an invented run.
      task.status = TaskStatus.failed;
      task.error = taskFailure(saveError);
      task.addLog('Could not save workflow state: $saveError');
      _notify();
    }
    _emit(task.id, TaskEventType.error, error.toString());
    onLogAdded?.call('Task ${_shortId(task.id)} failed: $error', level: 'ERROR', taskId: task.id);
  }

  Future<void> _executeWorkflowRunTask(TaskItem task, _TaskRun active) async {
    final cancelled = _cancellationProbe(task);
    final rawWorkflow = task.parameters[_workflowSnapshotKey];
    final initialRun = task.workflowRun;
    if (initialRun == null) {
      task.status = TaskStatus.failed;
      task.error = taskFailure(StateError('Workflow run document is missing.'));
      _emit(task.id, TaskEventType.error, task.error!['message']);
      return;
    }
    var latestRun = initialRun;
    try {
      if (rawWorkflow is! Map) throw StateError('Workflow snapshot is missing.');
      if (cancelled()) throw const LLMCancelled();
      onLogAdded?.call(
        'Processing task ${_shortId(task.id)}...',
        level: 'RUNNING',
        taskId: task.id,
      );
      final workflow = WorkflowDocument.fromJson(Map<String, dynamic>.from(rawWorkflow));
      final validation = WorkflowValidator.validate(workflow);
      if (!validation.isValid) {
        throw StateError('Workflow graph is invalid.');
      }

      final context = WorkflowExecutionContext(
        runner: _workflowRunner,
        cancelled: cancelled,
        concurrencyLimit: () => _concurrencyLimit,
        outputDir: task.parameters[_workflowOutputDirKey] as String?,
        inputSnapshots: _readStringMap(task.parameters[_workflowInputSnapshotsKey]),
        inputFingerprints: _readStringMap(task.parameters[_workflowInputFingerprintsKey]),
        failure: (error) => taskFailure(error, locale: taskLocale?.call()),
        onLog: task.addLog,
        onImage: (file, notifyGallery) {
          task.resultPaths.add(file.path);
          _emit(task.id, TaskEventType.imageResult, file.path);
          if (notifyGallery) onTaskCompleted?.call(file);
        },
      );
      final dag = WorkflowDagExecutor(context, database: _db);
      Future<void> checkpoint(WorkflowRunDocument run, {String? log}) async {
        latestRun = run;
        try {
          await _persistWorkflowRun(task, run, log: log);
        } catch (error) {
          throw WorkflowCheckpointFailure(error);
        }
      }

      void stream(WorkflowRunDocument run) {
        latestRun = run;
        _emit(task.id, TaskEventType.workflowNodeUpdated, run.toJson());
      }

      final rawBatchRows = task.parameters[_workflowBatchRowsKey];
      if (rawBatchRows is List && rawBatchRows.isNotEmpty) {
        await WorkflowBatchExecutor(dag).execute(
          workflow: workflow,
          initialRun: initialRun,
          rawBatchRows: rawBatchRows,
          skipPause: task.parameters[_workflowBatchSkipPauseKey] == true,
          checkpoint: checkpoint,
          onStreamUpdate: stream,
          onLatestRun: (r) => latestRun = r,
        );
      } else {
        final result = await dag.execute(
          workflow: workflow,
          initialRun: initialRun,
          onRunProgress: checkpoint,
          onStreamUpdate: stream,
        );
        if (result.paused) {
          if (cancelled()) throw const LLMCancelled();
          final pausedRun = result.run.copyWith(status: WorkflowRunStatus.pausedForReview);
          latestRun = pausedRun;
          await _persistWorkflowRun(task, pausedRun, log: 'Workflow paused for user review.');
        } else {
          latestRun = result.run;
          if (result.run.status == WorkflowRunStatus.failed) {
            final firstError = result.run.nodes.values.firstWhere(
              (n) => n.status == WorkflowNodeStatus.failed,
            );
            throw StateError(firstError.errorMessage ?? 'Workflow failed.');
          }
        }
      }
      if (cancelled()) throw const LLMCancelled();
      if (latestRun.status == WorkflowRunStatus.pausedForReview) return;
      active.finishing = true;
      await _persistWorkflowRun(
        task,
        latestRun,
        log: latestRun.status == WorkflowRunStatus.partialFailed
            ? 'Workflow finished with partial failures.'
            : 'Task completed successfully.',
      );
      _reportTaskCompletion(task);
    } catch (error) {
      active.finishing = true;
      if (active.cancelled || error is LLMCancelled) {
        await active.cancellationMarker;
        try {
          await _persistWorkflowRun(
            task,
            WorkflowRunReducer.terminate(
              latestRun,
              WorkflowRunStatus.cancelled,
              now: DateTime.now(),
            ),
            log: 'Workflow cancelled.',
          );
        } catch (saveError) {
          active.cancellationError = saveError;
          await _failWorkflowTask(task, latestRun, saveError);
        }
      } else {
        await _failWorkflowTask(task, latestRun, error);
      }
    }
    if (!_disposed && task.isTerminal) onTaskFinished?.call(task);
  }
}
