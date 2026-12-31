part of 'task_queue_service.dart';

/// Public queue operations and DAG wave executor for [TaskType.workflowRun].
extension WorkflowQueue on TaskQueueService {
  static const String _workflowSnapshotKey = 'workflowSnapshot';
  static const String _workflowOutputDirKey = 'workflowOutputDirectory';
  static const String _workflowBatchRowsKey = 'workflowBatchRows';
  static const String _workflowBatchSkipPauseKey = 'workflowBatchSkipPause';
  static const String _workflowInputSnapshotsKey = 'workflowInputSnapshots';
  static const String _workflowInputFingerprintsKey = 'workflowInputFingerprints';

  static String _resolveSnapshotPath(String path, Map<String, String> inputSnapshots) {
    final trimmed = path.trim();
    return inputSnapshots[trimmed] ?? trimmed;
  }

  static Map<String, String> _readStringMap(dynamic raw) {
    if (raw is! Map) return const {};
    return {for (final entry in raw.entries) entry.key.toString(): entry.value?.toString() ?? ''};
  }

  static Set<String>? _executionScopeFor(WorkflowDocument workflow, Set<String>? targetNodeIds) {
    if (targetNodeIds == null) return null;
    final scope = <String>{...targetNodeIds};
    for (final id in targetNodeIds) {
      scope.addAll(WorkflowValidator.reachableUpstream(workflow, id));
    }
    return scope;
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

    final executionScope = _executionScopeFor(workflow, targetNodeIds);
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
    await _db.saveWorkflowRun(run);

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
    final effectiveRows = (rows ?? workflow.batchConfig.enabledRows)
        .where((r) => r.enabled)
        .toList();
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
    await _db.saveWorkflowRun(run);

    final params = <String, dynamic>{
      WorkflowRunDocument.taskKey: run.toJson(),
      _workflowSnapshotKey: workflow.toJson(),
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
    final currentNode = run.stateOf(nodeId);
    if (currentNode.status != WorkflowNodeStatus.pausedForReview) return;

    final approvedText =
        (overridePrompt ?? currentNode.pausedPromptDraft ?? currentNode.artifact?.text ?? '')
            .trim();
    final contentHash = sha256.convert(utf8.encode(approvedText)).toString();
    final approvedArtifact = WorkflowNodeArtifact(
      kind: 'text',
      text: approvedText,
      contentHash: contentHash,
      modelLabel: currentNode.artifact?.modelLabel ?? '',
      durationMs: currentNode.artifact?.durationMs,
      reportedCost: currentNode.artifact?.reportedCost,
    );
    final updatedNode = currentNode.copyWith(
      status: WorkflowNodeStatus.completed,
      artifact: approvedArtifact,
      streamingText: approvedText,
      clearPausedDraft: true,
      manualOverrideLocked: lockOverride || currentNode.manualOverrideLocked,
      finishedAt: DateTime.now(),
    );
    var nextRun = run
        .withNodeState(updatedNode)
        .copyWith(
          forceRerunNodeIds: {
            for (final id in run.forceRerunNodeIds)
              if (id != nodeId) id,
          },
        );
    final stillPaused = nextRun.pausedNodeIds.isNotEmpty;
    nextRun = nextRun.copyWith(
      status: stillPaused ? WorkflowRunStatus.pausedForReview : WorkflowRunStatus.pending,
    );
    if (run.isBatchRun &&
        run.activeBatchIndex != null &&
        run.activeBatchIndex! >= 0 &&
        run.activeBatchIndex! < run.batchItems.length) {
      final idx = run.activeBatchIndex!;
      final nextBatchItems = List<WorkflowBatchItemRun>.of(run.batchItems);
      final currentItem = nextBatchItems[idx];
      nextBatchItems[idx] = currentItem.copyWith(
        status: stillPaused ? WorkflowRunStatus.pausedForReview : WorkflowRunStatus.pending,
        nodes: {...currentItem.nodes, nodeId: updatedNode},
      );
      nextRun = nextRun.copyWith(batchItems: nextBatchItems);
    }
    if (stillPaused) {
      task.status = TaskStatus.awaitingRemote;
      task.addLog('Approved workflow node $nodeId; awaiting remaining paused nodes.');
      await _persistWorkflowRun(task, nextRun);
      _emit(task.id, TaskEventType.statusChanged, task.status);
      _notify();
      return;
    }

    task.status = TaskStatus.pending;
    task.error = null;
    task.addLog('Approved workflow node $nodeId; resuming downstream.');
    await _persistWorkflowRun(task, nextRun);
    _emit(task.id, TaskEventType.statusChanged, task.status);
    _notify();
    _attemptNextExecution();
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
        scope = _executionScopeFor(workflow, run.targetNodeIds);
      } catch (_) {}
    }

    WorkflowNodeRunState resetNode(WorkflowNodeRunState state) {
      final isRetryable =
          state.status == WorkflowNodeStatus.failed ||
          state.status == WorkflowNodeStatus.cancelled ||
          state.status == WorkflowNodeStatus.running ||
          state.status == WorkflowNodeStatus.pausedForReview;
      if (!isRetryable) return state;
      if (scope != null && !scope.contains(state.nodeId)) {
        return state.copyWith(
          status: WorkflowNodeStatus.idle,
          clearError: true,
          clearPausedDraft: true,
        );
      }
      return state.copyWith(
        status: WorkflowNodeStatus.queued,
        clearError: true,
        clearPausedDraft: true,
      );
    }

    final nextNodes = <String, WorkflowNodeRunState>{
      for (final entry in run.nodes.entries) entry.key: resetNode(entry.value),
    };
    final nextBatchItems = [
      for (final item in run.batchItems)
        if (item.status == WorkflowRunStatus.completed)
          item
        else
          item.copyWith(
            status: WorkflowRunStatus.pending,
            clearError: true,
            nodes: {for (final entry in item.nodes.entries) entry.key: resetNode(entry.value)},
          ),
    ];
    final nextRun = run.copyWith(
      status: WorkflowRunStatus.pending,
      clearFinishedAt: true,
      nodes: nextNodes,
      batchItems: nextBatchItems,
      clearActiveBatchIndex: true,
    );
    pending.parameters[WorkflowRunDocument.taskKey] = nextRun.toJson();
    pending.progress = nextRun.progress;
  }

  Map<String, WorkflowNodeRunState> _reconcileNodesTerminal(
    Map<String, WorkflowNodeRunState> nodes,
    WorkflowNodeStatus nodeStatus,
    DateTime now, {
    String? errorMessage,
  }) => {
    for (final entry in nodes.entries)
      entry.key: (entry.value.isTerminal || entry.value.status == WorkflowNodeStatus.idle)
          ? entry.value
          : entry.value.copyWith(
              status: nodeStatus,
              clearPausedDraft: true,
              errorMessage: errorMessage,
              finishedAt: now,
            ),
  };

  Future<void> _persistWorkflowRun(TaskItem task, WorkflowRunDocument run) async {
    task.parameters[WorkflowRunDocument.taskKey] = run.toJson();
    task.progress = run.progress;
    await _db.saveWorkflowRun(run);
    await _db.saveTask(task);
    _emit(task.id, TaskEventType.workflowNodeUpdated, run.toJson());
    _emit(task.id, TaskEventType.progress, task.progress);
  }

  /// Cancels a workflow run currently paused for review (`awaitingRemote`).
  Future<void> _cancelPausedWorkflowTask(TaskItem task) async {
    final run = task.workflowRun;
    final now = DateTime.now();
    task.status = TaskStatus.cancelled;
    task.endTime = now;
    task.addLog('Workflow cancelled while paused for review.');
    if (run != null) {
      final reconciledNodes = _reconcileNodesTerminal(run.nodes, WorkflowNodeStatus.cancelled, now);
      var next = run.copyWith(
        status: WorkflowRunStatus.cancelled,
        clearActiveBatchIndex: true,
        finishedAt: now,
        nodes: reconciledNodes,
      );
      if (run.isBatchRun) {
        next = next.copyWith(
          batchItems: [
            for (final item in run.batchItems)
              if (item.isTerminal)
                item
              else
                item.copyWith(
                  status: WorkflowRunStatus.cancelled,
                  finishedAt: now,
                  nodes: _reconcileNodesTerminal(item.nodes, WorkflowNodeStatus.cancelled, now),
                ),
          ],
        );
      }
      task.parameters[WorkflowRunDocument.taskKey] = next.toJson();
      await _db.saveWorkflowRun(next);
      _emit(task.id, TaskEventType.workflowNodeUpdated, next.toJson());
    }
    _emit(task.id, TaskEventType.statusChanged, task.status);
    try {
      await _db.saveTask(task);
    } finally {
      _notify();
    }
  }

  /// Executes the workflow DAG wave-by-wave.
  ///
  /// Returns `true` when the run paused at a checkpoint (`pausedForReview`) so
  /// [_executeTask] leaves the task in [TaskStatus.awaitingRemote] instead of
  /// marking it completed.
  WorkflowRunDocument _markWorkflowRunTerminal(
    WorkflowRunDocument run,
    WorkflowRunStatus status, {
    String? errorMessage,
  }) {
    final now = DateTime.now();
    final nodeStatus = status == WorkflowRunStatus.cancelled
        ? WorkflowNodeStatus.cancelled
        : WorkflowNodeStatus.failed;
    var next = run.copyWith(
      status: status,
      clearActiveBatchIndex: true,
      finishedAt: now,
      nodes: _reconcileNodesTerminal(run.nodes, nodeStatus, now, errorMessage: errorMessage),
    );
    if (next.isBatchRun) {
      next = next.copyWith(
        batchItems: [
          for (final item in next.batchItems)
            if (item.isTerminal)
              item
            else
              item.copyWith(
                status: status,
                errorMessage: errorMessage,
                finishedAt: now,
                nodes: _reconcileNodesTerminal(
                  item.nodes,
                  nodeStatus,
                  now,
                  errorMessage: errorMessage,
                ),
              ),
        ],
      );
    }
    return next;
  }

  Future<bool> _executeWorkflowRunTask(TaskItem task) async {
    final cancelled = _cancellationProbe(task);
    final rawWorkflow = task.parameters[_workflowSnapshotKey];
    final initialRun = task.workflowRun;
    if (rawWorkflow is! Map || initialRun == null) {
      if (initialRun != null) {
        await _persistWorkflowRun(
          task,
          _markWorkflowRunTerminal(
            initialRun,
            WorkflowRunStatus.failed,
            errorMessage: 'Workflow snapshot or run document is missing.',
          ),
        );
      }
      throw StateError('Workflow snapshot or run document is missing.');
    }

    var latestRun = initialRun;
    try {
      final workflow = WorkflowDocument.fromJson(Map<String, dynamic>.from(rawWorkflow));
      final validation = WorkflowValidator.validate(workflow);
      if (!validation.isValid) {
        throw StateError('Workflow graph is invalid.');
      }

      final outputDir = task.parameters[_workflowOutputDirKey] as String?;
      final inputSnapshots = _readStringMap(task.parameters[_workflowInputSnapshotsKey]);
      final inputFingerprints = _readStringMap(task.parameters[_workflowInputFingerprintsKey]);
      final rawBatchRows = task.parameters[_workflowBatchRowsKey];
      if (rawBatchRows is List && rawBatchRows.isNotEmpty) {
        return await _executeWorkflowBatchRunTask(
          task: task,
          workflow: workflow,
          initialRun: initialRun,
          rawBatchRows: rawBatchRows,
          skipPause: task.parameters[_workflowBatchSkipPauseKey] == true,
          outputDir: outputDir,
          inputSnapshots: inputSnapshots,
          inputFingerprints: inputFingerprints,
          cancelled: cancelled,
          onLatestRun: (r) => latestRun = r,
        );
      }

      final result = await _executeSingleWorkflowDag(
        task: task,
        workflow: workflow,
        initialRun: initialRun,
        runIdOverride: initialRun.runId,
        outputDir: outputDir,
        inputSnapshots: inputSnapshots,
        inputFingerprints: inputFingerprints,
        cancelled: cancelled,
        onRunProgress: (r) async {
          latestRun = r;
          await _persistWorkflowRun(task, r);
        },
        onStreamUpdate: (r) {
          latestRun = r;
          _emit(task.id, TaskEventType.workflowNodeUpdated, r.toJson());
        },
      );
      if (result.paused) {
        if (cancelled()) throw const LLMCancelled();
        final pausedRun = result.run.copyWith(status: WorkflowRunStatus.pausedForReview);
        latestRun = pausedRun;
        task.parameters[WorkflowRunDocument.taskKey] = pausedRun.toJson();
        task.progress = pausedRun.progress;
        await _db.saveWorkflowRun(pausedRun);
        if (cancelled()) throw const LLMCancelled();
        task.status = TaskStatus.awaitingRemote;
        task.addLog('Workflow paused for user review.');
        await _db.saveTask(task);
        if (cancelled()) throw const LLMCancelled();
        _emit(task.id, TaskEventType.workflowNodeUpdated, pausedRun.toJson());
        _emit(task.id, TaskEventType.progress, task.progress);
        _emit(task.id, TaskEventType.statusChanged, task.status);
        _notify();
        return true;
      }

      final finalRun = result.run;
      latestRun = finalRun;
      await _persistWorkflowRun(task, finalRun);
      if (finalRun.status == WorkflowRunStatus.failed) {
        final firstError = finalRun.nodes.values.firstWhere(
          (n) => n.status == WorkflowNodeStatus.failed,
        );
        throw StateError(firstError.errorMessage ?? 'Workflow failed.');
      }
      return false;
    } on LLMCancelled {
      final cancelledRun = _markWorkflowRunTerminal(latestRun, WorkflowRunStatus.cancelled);
      if (task.status != TaskStatus.cancelled) {
        task.status = TaskStatus.cancelled;
        task.endTime ??= DateTime.now();
        _emit(task.id, TaskEventType.statusChanged, task.status);
      }
      await _persistWorkflowRun(task, cancelledRun);
      rethrow;
    } on Object catch (error) {
      if (latestRun.status == WorkflowRunStatus.pending ||
          latestRun.status == WorkflowRunStatus.running ||
          latestRun.status == WorkflowRunStatus.pausedForReview) {
        final failedRun = _markWorkflowRunTerminal(
          latestRun,
          WorkflowRunStatus.failed,
          errorMessage: error.toString(),
        );
        await _persistWorkflowRun(task, failedRun);
      }
      rethrow;
    }
  }

  Future<bool> _executeWorkflowBatchRunTask({
    required TaskItem task,
    required WorkflowDocument workflow,
    required WorkflowRunDocument initialRun,
    required List<dynamic> rawBatchRows,
    required bool skipPause,
    required String? outputDir,
    Map<String, String> inputSnapshots = const {},
    Map<String, String> inputFingerprints = const {},
    required bool Function() cancelled,
    required void Function(WorkflowRunDocument run) onLatestRun,
  }) async {
    final batchRows = [
      for (final item in rawBatchRows)
        if (item is Map) WorkflowBatchRow.fromJson(Map<String, dynamic>.from(item)),
    ];
    if (batchRows.isEmpty) {
      throw StateError('Workflow batch run has no valid rows.');
    }

    var batchItems = List<WorkflowBatchItemRun>.of(initialRun.batchItems);
    if (batchItems.length != batchRows.length) {
      batchItems = [
        for (final row in batchRows)
          WorkflowBatchItemRun(rowId: row.id, label: row.label, status: WorkflowRunStatus.pending),
      ];
    }

    var run = initialRun.copyWith(
      status: WorkflowRunStatus.running,
      batchItems: batchItems,
      clearFinishedAt: true,
    );
    onLatestRun(run);
    await _persistWorkflowRun(task, run);

    // Track last completed row nodes so constant upstream nodes (e.g. fixed
    // character portrait) hit cache across batch rows. Never copy
    // `manualOverrideLocked` across rows so row 0's lock cannot poison row 1..N.
    Map<String, WorkflowNodeRunState> cacheSeed = {
      for (final entry in initialRun.nodes.entries)
        if (entry.value.succeeded) entry.key: entry.value.copyWith(manualOverrideLocked: false),
      for (final item in batchItems)
        if (item.status == WorkflowRunStatus.completed ||
            item.status == WorkflowRunStatus.partialFailed)
          for (final entry in item.nodes.entries)
            if (entry.value.succeeded) entry.key: entry.value.copyWith(manualOverrideLocked: false),
    };

    var anyRowFailure = batchItems.any(
      (i) => i.status == WorkflowRunStatus.failed || i.status == WorkflowRunStatus.partialFailed,
    );
    var anyRowSuccess = batchItems.any(
      (i) => i.status == WorkflowRunStatus.completed || i.status == WorkflowRunStatus.partialFailed,
    );

    for (var i = 0; i < batchRows.length; i++) {
      if (cancelled()) {
        throw const LLMCancelled();
      }
      final existingItem = batchItems[i];
      if (existingItem.isTerminal) continue;

      final row = batchRows[i];
      final rowStartedAt = existingItem.startedAt ?? DateTime.now();
      final rowDoc = applyWorkflowBatchRow(workflow, row, skipPauseForReview: skipPause);
      final rowValidation = WorkflowValidator.validate(rowDoc);
      final rowSkipped = rowValidation.skippedNodeIds;

      final seededNodes = <String, WorkflowNodeRunState>{
        if (existingItem.nodes.isNotEmpty)
          ...existingItem.nodes
        else
          for (final node in rowDoc.nodes)
            node.id: rowSkipped.contains(node.id)
                ? WorkflowNodeRunState(
                    nodeId: node.id,
                    status: WorkflowNodeStatus.skipped,
                    finishedAt: DateTime.now(),
                  )
                : cacheSeed[node.id]?.succeeded == true
                ? cacheSeed[node.id]!
                : WorkflowNodeRunState(nodeId: node.id, status: WorkflowNodeStatus.queued),
      };

      batchItems[i] = existingItem.copyWith(
        status: WorkflowRunStatus.running,
        nodes: seededNodes,
        clearError: true,
        startedAt: rowStartedAt,
      );
      run = run.copyWith(
        status: WorkflowRunStatus.running,
        nodes: seededNodes,
        nodeOrder: rowValidation.topologicalOrder,
        batchItems: batchItems,
        activeBatchIndex: i,
      );
      onLatestRun(run);
      await _persistWorkflowRun(task, run);

      final rowInitialRun = WorkflowRunDocument(
        runId: '${run.runId}:b$i',
        workflowId: rowDoc.id,
        workflowName: '${rowDoc.name} · ${row.label}',
        taskId: task.id,
        status: WorkflowRunStatus.running,
        nodes: seededNodes,
        nodeOrder: rowValidation.topologicalOrder,
      );

      try {
        final outcome = await _executeSingleWorkflowDag(
          task: task,
          workflow: rowDoc,
          initialRun: rowInitialRun,
          runIdOverride: '${run.runId}:b$i',
          outputDir: outputDir,
          inputSnapshots: inputSnapshots,
          inputFingerprints: inputFingerprints,
          cancelled: cancelled,
          onRunProgress: (innerRun) async {
            batchItems[i] = batchItems[i].copyWith(nodes: innerRun.nodes);
            run = run.copyWith(nodes: innerRun.nodes, batchItems: batchItems, activeBatchIndex: i);
            onLatestRun(run);
            await _persistWorkflowRun(task, run);
          },
          onStreamUpdate: (innerRun) {
            batchItems[i] = batchItems[i].copyWith(nodes: innerRun.nodes);
            run = run.copyWith(nodes: innerRun.nodes, batchItems: batchItems, activeBatchIndex: i);
            onLatestRun(run);
            _emit(task.id, TaskEventType.workflowNodeUpdated, run.toJson());
          },
        );

        if (outcome.paused) {
          if (cancelled()) throw const LLMCancelled();
          batchItems[i] = batchItems[i].copyWith(
            status: WorkflowRunStatus.pausedForReview,
            nodes: outcome.run.nodes,
          );
          run = run.copyWith(
            status: WorkflowRunStatus.pausedForReview,
            nodes: outcome.run.nodes,
            batchItems: batchItems,
            activeBatchIndex: i,
          );
          onLatestRun(run);
          task.parameters[WorkflowRunDocument.taskKey] = run.toJson();
          task.progress = run.progress;
          await _db.saveWorkflowRun(run);
          if (cancelled()) throw const LLMCancelled();
          task.status = TaskStatus.awaitingRemote;
          task.addLog('Workflow batch paused on row "${row.label}" for review.');
          await _db.saveTask(task);
          if (cancelled()) throw const LLMCancelled();
          _emit(task.id, TaskEventType.workflowNodeUpdated, run.toJson());
          _emit(task.id, TaskEventType.progress, task.progress);
          _emit(task.id, TaskEventType.statusChanged, task.status);
          _notify();
          return true;
        }

        final rowRun = outcome.run;
        final rowOutputs = _preferredOutputsOfRun(rowDoc, rowRun);
        final rowError =
            (rowRun.status == WorkflowRunStatus.failed ||
                rowRun.status == WorkflowRunStatus.partialFailed)
            ? rowRun.nodes.values
                  .where((n) => n.status == WorkflowNodeStatus.failed)
                  .map((n) => n.errorMessage)
                  .whereType<String>()
                  .firstWhere((m) => m.isNotEmpty, orElse: () => '')
            : '';
        batchItems[i] = batchItems[i].copyWith(
          status: rowRun.status,
          nodes: rowRun.nodes,
          outputImagePaths: rowOutputs,
          errorMessage: rowError.isEmpty ? null : rowError,
          finishedAt: DateTime.now(),
        );
        if (rowRun.status == WorkflowRunStatus.failed) {
          anyRowFailure = true;
        } else {
          anyRowSuccess = true;
          if (rowRun.status == WorkflowRunStatus.partialFailed) {
            anyRowFailure = true;
          }
          cacheSeed = {
            ...cacheSeed,
            for (final entry in rowRun.nodes.entries)
              if (entry.value.succeeded)
                entry.key: entry.value.copyWith(manualOverrideLocked: false),
          };
        }
      } on LLMCancelled {
        final now = DateTime.now();
        batchItems[i] = batchItems[i].copyWith(
          status: WorkflowRunStatus.cancelled,
          finishedAt: now,
          nodes: _reconcileNodesTerminal(batchItems[i].nodes, WorkflowNodeStatus.cancelled, now),
        );
        run = run.copyWith(batchItems: batchItems);
        onLatestRun(run);
        rethrow;
      } on Object catch (error) {
        anyRowFailure = true;
        final now = DateTime.now();
        final failure = taskFailure(error, locale: taskLocale?.call());
        final message = error is StateError
            ? error.message
            : (failure['message']?.toString() ?? error.toString());
        final failedNodes = _reconcileNodesTerminal(
          batchItems[i].nodes,
          WorkflowNodeStatus.failed,
          now,
          errorMessage: message,
        );
        batchItems[i] = batchItems[i].copyWith(
          status: WorkflowRunStatus.failed,
          errorMessage: message,
          finishedAt: now,
          nodes: failedNodes,
        );
        run = run.copyWith(nodes: failedNodes);
        task.addLog('Batch row "${row.label}" failed: $error');
      }

      run = run.copyWith(batchItems: batchItems);
      onLatestRun(run);
      await _persistWorkflowRun(task, run);
    }

    final finalStatus = anyRowFailure
        ? (anyRowSuccess ? WorkflowRunStatus.partialFailed : WorkflowRunStatus.failed)
        : WorkflowRunStatus.completed;
    run = run.copyWith(
      status: finalStatus,
      batchItems: batchItems,
      clearActiveBatchIndex: true,
      finishedAt: DateTime.now(),
    );
    onLatestRun(run);
    await _persistWorkflowRun(task, run);

    if (finalStatus == WorkflowRunStatus.failed) {
      final firstErr = batchItems.firstWhere((i) => i.status == WorkflowRunStatus.failed);
      throw StateError(firstErr.errorMessage ?? 'Workflow batch run failed.');
    }
    return false;
  }

  List<String> _preferredOutputsOfRun(WorkflowDocument workflow, WorkflowRunDocument run) {
    final fromOutputNodes = <String>[];
    for (final node in workflow.nodes) {
      if (node.type == WorkflowNodeType.outputPreview) {
        final paths = run.stateOf(node.id).artifact?.imagePaths ?? const [];
        fromOutputNodes.addAll(paths);
      }
    }
    if (fromOutputNodes.isNotEmpty) return fromOutputNodes;
    final fromMediaNodes = <String>[];
    for (final node in workflow.nodes) {
      if (node.type == WorkflowNodeType.imageGenerate ||
          node.type == WorkflowNodeType.imageProcess) {
        final state = run.stateOf(node.id);
        if (state.succeeded && state.artifact != null) {
          fromMediaNodes.addAll(state.artifact!.imagePaths);
        }
      }
    }
    return fromMediaNodes;
  }

  Future<({WorkflowRunDocument run, bool paused})> _executeSingleWorkflowDag({
    required TaskItem task,
    required WorkflowDocument workflow,
    required WorkflowRunDocument initialRun,
    required String runIdOverride,
    required String? outputDir,
    Map<String, String> inputSnapshots = const {},
    Map<String, String> inputFingerprints = const {},
    required bool Function() cancelled,
    required Future<void> Function(WorkflowRunDocument run) onRunProgress,
    void Function(WorkflowRunDocument run)? onStreamUpdate,
  }) async {
    final validation = WorkflowValidator.validate(workflow);
    final skippedIds = validation.skippedNodeIds;
    final executionScope = _executionScopeFor(workflow, initialRun.targetNodeIds);
    var run = initialRun.copyWith(status: WorkflowRunStatus.running, clearFinishedAt: true);
    await onRunProgress(run);

    // Track computed content hashes and resolved artifacts for downstream nodes.
    final resolvedHashes = <String, String>{};
    final models = await _db.getModels();
    final channels = await _db.getChannels();
    final modelFingerprints = WorkflowSignature.computeModelFingerprints(
      workflow: workflow,
      models: models,
      channels: channels,
    );

    var stateChain = Future<void>.value();
    Future<void> updateNode(WorkflowNodeRunState state) {
      final op = stateChain.then((_) async {
        var next = run.withNodeState(state);
        if (state.succeeded && next.forceRerunNodeIds.contains(state.nodeId)) {
          next = next.copyWith(
            forceRerunNodeIds: {
              for (final id in next.forceRerunNodeIds)
                if (id != state.nodeId) id,
            },
          );
        }
        run = next;
        await onRunProgress(run);
      });
      stateChain = op.then((_) {}, onError: (Object _, StackTrace _) {});
      return op;
    }

    DateTime? backoffUntil;
    void extendBackoff(Duration delay) {
      final target = DateTime.now().add(delay);
      if (backoffUntil == null || target.isAfter(backoffUntil!)) {
        backoffUntil = target;
      }
    }

    Future<void> waitForCooldown() async {
      while (true) {
        if (cancelled()) throw const LLMCancelled();
        final until = backoffUntil;
        if (until == null) return;
        final remaining = until.difference(DateTime.now());
        if (remaining <= Duration.zero) return;
        await cancellableSleep(remaining, cancelled);
      }
    }

    var pausedForReview = false;
    var anyFailure = false;

    for (final wave in validation.waves) {
      if (cancelled()) throw const LLMCancelled();
      if (pausedForReview) break;

      final runnable = <String>[];
      for (final nodeId in wave) {
        final node = workflow.nodeById(nodeId);
        if (node == null) continue;
        final prev = run.stateOf(nodeId);
        if (skippedIds.contains(nodeId)) {
          resolvedHashes[nodeId] = 'skipped';
          if (prev.status != WorkflowNodeStatus.skipped || prev.artifact != null) {
            await updateNode(
              WorkflowNodeRunState(
                nodeId: nodeId,
                status: WorkflowNodeStatus.skipped,
                finishedAt: DateTime.now(),
              ),
            );
          }
          continue;
        }
        if (executionScope != null && !executionScope.contains(nodeId)) {
          if (prev.succeeded) {
            resolvedHashes[nodeId] = prev.artifact?.contentHash.isNotEmpty == true
                ? prev.artifact!.contentHash
                : prev.inputSignature;
          }
          continue;
        }
        final sig = WorkflowSignature.computeNodeSignature(
          workflow: workflow,
          node: node,
          upstreamHashesByNodeId: resolvedHashes,
          modelFingerprint: modelFingerprints[nodeId],
          fileFingerprints: inputFingerprints,
        );

        // If the user explicitly approved a paused node before resume, preserve
        // its completed artifact and hash without re-calling the LLM.
        if (prev.status == WorkflowNodeStatus.completed &&
            prev.artifact != null &&
            prev.manualOverrideLocked &&
            !run.forceRerunNodeIds.contains(nodeId)) {
          resolvedHashes[nodeId] = prev.artifact!.contentHash.isNotEmpty
              ? prev.artifact!.contentHash
              : sig;
          continue;
        }

        // Cache hit: same signature, previously succeeded, not forced, files exist.
        final filesOk =
            prev.artifact == null ||
            prev.artifact!.imagePaths.every((path) => path.isEmpty || File(path).existsSync());
        final forceRerun = run.forceRerunNodeIds.contains(nodeId);

        if (prev.succeeded &&
            prev.inputSignature.isNotEmpty &&
            prev.inputSignature == sig &&
            filesOk &&
            !forceRerun) {
          resolvedHashes[nodeId] = prev.artifact?.contentHash.isNotEmpty == true
              ? prev.artifact!.contentHash
              : sig;
          if (prev.status != WorkflowNodeStatus.cached) {
            await updateNode(
              prev.copyWith(status: WorkflowNodeStatus.cached, finishedAt: DateTime.now()),
            );
          }
          continue;
        }

        // Check if any required upstream node failed/cancelled.
        final incoming = workflow.incomingEdges(nodeId);
        final hasFailedRequiredUpstream = incoming.any((edge) {
          if (skippedIds.contains(edge.sourceNodeId)) return false;
          final upstreamState = run.stateOf(edge.sourceNodeId);
          if (node.type == WorkflowNodeType.outputPreview) return false;
          if (node.type == WorkflowNodeType.promptMerge) {
            return upstreamState.status == WorkflowNodeStatus.failed ||
                upstreamState.status == WorkflowNodeStatus.cancelled;
          }
          final port = workflowPortById(node.type, edge.targetPortId, WorkflowPortDirection.input);
          final isRequired = port?.required ?? false;
          return isRequired &&
              (upstreamState.status == WorkflowNodeStatus.failed ||
                  upstreamState.status == WorkflowNodeStatus.cancelled);
        });
        if (hasFailedRequiredUpstream) {
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.cancelled,
              inputSignature: sig,
              clearArtifact: true,
              errorCode: 'upstreamFailed',
              errorMessage: 'Upstream required node did not complete.',
              finishedAt: DateTime.now(),
            ),
          );
          continue;
        }

        // For outputPreview, proceed if at least one active upstream image exists;
        // if every active upstream failed/cancelled, mark cancelled.
        final activeIncoming = incoming.where((e) => !skippedIds.contains(e.sourceNodeId)).toList();
        if (node.type == WorkflowNodeType.outputPreview &&
            activeIncoming.isNotEmpty &&
            activeIncoming.every((e) => !run.stateOf(e.sourceNodeId).succeeded)) {
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.cancelled,
              inputSignature: sig,
              clearArtifact: true,
              errorCode: 'upstreamFailed',
              errorMessage: 'No upstream image branch succeeded.',
              finishedAt: DateTime.now(),
            ),
          );
          continue;
        }

        runnable.add(nodeId);
      }

      if (runnable.isEmpty) continue;

      Future<void> executeSingleNode(String nodeId) async {
        final node = workflow.nodeById(nodeId)!;
        final prev = run.stateOf(nodeId);
        final attempt = prev.attempt + 1;
        final sig = WorkflowSignature.computeNodeSignature(
          workflow: workflow,
          node: node,
          upstreamHashesByNodeId: resolvedHashes,
          modelFingerprint: modelFingerprints[nodeId],
          fileFingerprints: inputFingerprints,
        );
        final startedAt = DateTime.now();

        try {
          if (cancelled()) throw const LLMCancelled();
          await waitForCooldown();
          if (cancelled()) throw const LLMCancelled();

          switch (node.type) {
            case WorkflowNodeType.imageInput:
              final path = node.imagePath.trim();
              final diskPath = _resolveSnapshotPath(path, inputSnapshots);
              if (path.isEmpty || !File(diskPath).existsSync()) {
                throw StateError('Image input file is missing.');
              }
              final fileFp = inputFingerprints[path] ?? WorkflowSignature.fileFingerprint(diskPath);
              final hash = sha256
                  .convert(utf8.encode('$fileFp|${node.roleLabel.trim()}'))
                  .toString();
              final artifact = WorkflowNodeArtifact(
                kind: 'image',
                imagePaths: [diskPath],
                contentHash: hash,
                durationMs: 0,
              );
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: artifact,
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );

            case WorkflowNodeType.textInput:
              final text = node.text;
              final hash = sha256.convert(utf8.encode(text)).toString();
              final artifact = WorkflowNodeArtifact(
                kind: 'text',
                text: text,
                contentHash: hash,
                durationMs: 0,
              );
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: artifact,
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );

            case WorkflowNodeType.promptMerge:
              final textA = _collectTextInput(
                workflow,
                run,
                node,
                'promptA',
                node.inlinePromptA,
                skippedIds: skippedIds,
              );
              final textB = _collectTextInput(
                workflow,
                run,
                node,
                'promptB',
                node.inlinePromptB,
                skippedIds: skippedIds,
              );
              final merged = WorkflowNode.mergePromptTexts(
                textA,
                textB,
                node.promptMergeResolvedSeparator,
              );
              final hash = sha256.convert(utf8.encode(merged)).toString();
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: WorkflowNodeArtifact(
                    kind: 'text',
                    text: merged,
                    contentHash: hash,
                    durationMs: 0,
                  ),
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );

            case WorkflowNodeType.imageMux:
              final incoming = workflow.incomingEdges(nodeId, portId: 'images');
              final collectedPaths = <String>[];
              final items = <Map<String, dynamic>>[];
              final roleNotes = node.muxRoleNotes;
              final snapshotToFingerprint = <String, String>{
                for (final entry in inputSnapshots.entries)
                  if (inputFingerprints.containsKey(entry.key))
                    entry.value: inputFingerprints[entry.key]!,
              };
              for (final edge in incoming) {
                if (skippedIds.contains(edge.sourceNodeId)) continue;
                final srcNode = workflow.nodeById(edge.sourceNodeId);
                final srcState = run.stateOf(edge.sourceNodeId);
                if (!srcState.succeeded || srcState.artifact == null) continue;
                final art = srcState.artifact!;
                final paths =
                    (srcNode?.type == WorkflowNodeType.imageProcess &&
                        edge.sourcePortId == 'image' &&
                        art.imagePaths.isNotEmpty)
                    ? [art.imagePaths.first]
                    : art.imagePaths;
                final note = (roleNotes[edge.id]?.trim().isNotEmpty ?? false)
                    ? roleNotes[edge.id]!.trim()
                    : (srcNode?.roleLabel.trim() ?? '');
                for (final path in paths) {
                  if (path.isEmpty) continue;
                  collectedPaths.add(path);
                  items.add({
                    'edgeId': edge.id,
                    'nodeId': edge.sourceNodeId,
                    'path': path,
                    if (note.isNotEmpty) 'role': note,
                  });
                }
              }
              if (collectedPaths.isEmpty) {
                throw StateError('Image mux node "${node.title}" received no images.');
              }
              final hash = sha256
                  .convert(
                    utf8.encode(
                      [
                        for (final item in items)
                          () {
                            final srcNode = workflow.nodeById(item['nodeId'] as String);
                            final fp =
                                (srcNode?.type == WorkflowNodeType.imageInput
                                    ? inputFingerprints[srcNode!.imagePath.trim()]
                                    : null) ??
                                snapshotToFingerprint[item['path']] ??
                                inputFingerprints[item['path']] ??
                                WorkflowSignature.fileFingerprint(item['path'] as String);
                            return '$fp|${item['role'] ?? ''}';
                          }(),
                      ].join('||'),
                    ),
                  )
                  .toString();
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: WorkflowNodeArtifact(
                    kind: 'image',
                    imagePaths: collectedPaths,
                    contentHash: hash,
                    durationMs: 0,
                    items: items,
                  ),
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );

            case WorkflowNodeType.llmPrompt:
              if (node.lockOverride && node.manualPromptOverride.trim().isNotEmpty) {
                final overrideText = node.manualPromptOverride.trim();
                final hash = sha256.convert(utf8.encode(overrideText)).toString();
                resolvedHashes[nodeId] = hash;
                await updateNode(
                  prev.copyWith(
                    status: WorkflowNodeStatus.completed,
                    attempt: attempt,
                    inputSignature: sig,
                    artifact: WorkflowNodeArtifact(
                      kind: 'text',
                      text: overrideText,
                      contentHash: hash,
                      durationMs: 0,
                    ),
                    streamingText: overrideText,
                    manualOverrideLocked: true,
                    clearError: true,
                    clearPausedDraft: true,
                    startedAt: startedAt,
                    finishedAt: DateTime.now(),
                  ),
                );
                break;
              }
              final baseInstruction = _collectTextInput(
                workflow,
                run,
                node,
                'instruction',
                node.inlineInstruction,
                skippedIds: skippedIds,
              );
              final roleNotes = _collectMuxRoleNotes(
                workflow,
                run,
                node,
                'images',
                skippedIds: skippedIds,
              );
              final instruction = roleNotes.isEmpty
                  ? baseInstruction
                  : '$baseInstruction\n\nReference roles:\n$roleNotes';
              final imagePaths = _collectImageInputs(
                workflow,
                run,
                node,
                'images',
                inputSnapshots: inputSnapshots,
                skippedIds: skippedIds,
              );
              final streamBuffer = StringBuffer();
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.running,
                  attempt: attempt,
                  inputSignature: sig,
                  streamingText: '',
                  clearError: true,
                  clearPausedDraft: true,
                  startedAt: startedAt,
                ),
              );
              final result = await _workflowRunner.runLlmPromptNode(
                runId: runIdOverride,
                node: node,
                attempt: attempt,
                instruction: instruction,
                imagePaths: imagePaths,
                isCancelled: cancelled,
                onTextChunk: (chunk) {
                  streamBuffer.write(chunk);
                  final current = run.stateOf(nodeId);
                  run = run.withNodeState(current.copyWith(streamingText: streamBuffer.toString()));
                  if (onStreamUpdate != null) {
                    onStreamUpdate(run);
                  } else {
                    _emit(task.id, TaskEventType.workflowNodeUpdated, run.toJson());
                  }
                },
                onLog: (msg) => task.addLog(msg),
              );
              final durationMs = DateTime.now().difference(startedAt).inMilliseconds;
              final hash = sha256.convert(utf8.encode(result.text)).toString();
              final artifact = WorkflowNodeArtifact(
                kind: 'text',
                text: result.text,
                contentHash: hash,
                modelLabel: result.modelLabel,
                durationMs: durationMs,
                reportedCost: result.reportedCost,
              );
              // Pause-for-review checkpoint before spending on downstream image models.
              if (node.pauseForReview && !prev.manualOverrideLocked) {
                pausedForReview = true;
                await updateNode(
                  prev.copyWith(
                    status: WorkflowNodeStatus.pausedForReview,
                    attempt: attempt,
                    inputSignature: sig,
                    artifact: artifact,
                    streamingText: result.text,
                    pausedPromptDraft: result.text,
                    clearError: true,
                    startedAt: startedAt,
                  ),
                );
              } else {
                resolvedHashes[nodeId] = hash;
                await updateNode(
                  prev.copyWith(
                    status: WorkflowNodeStatus.completed,
                    attempt: attempt,
                    inputSignature: sig,
                    artifact: artifact,
                    streamingText: result.text,
                    clearError: true,
                    clearPausedDraft: true,
                    startedAt: startedAt,
                    finishedAt: DateTime.now(),
                  ),
                );
              }

            case WorkflowNodeType.imageGenerate:
              final prompt = _collectTextInput(
                workflow,
                run,
                node,
                'prompt',
                node.inlinePrompt,
                skippedIds: skippedIds,
              );
              final refPaths = _collectImageInputs(
                workflow,
                run,
                node,
                'references',
                inputSnapshots: inputSnapshots,
                skippedIds: skippedIds,
              );
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.running,
                  attempt: attempt,
                  inputSignature: sig,
                  clearError: true,
                  startedAt: startedAt,
                ),
              );
              final notifyGallery = _shouldNotifyGalleryForNode(
                workflow,
                nodeId,
                skippedIds: skippedIds,
              );
              final result = await _workflowRunner.runImageGenerateNode(
                runId: runIdOverride,
                node: node,
                attempt: attempt,
                prompt: prompt,
                referencePaths: refPaths,
                outputDirectory: outputDir,
                isCancelled: cancelled,
                onImageSaved: (file) {
                  task.resultPaths.add(file.path);
                  _emit(task.id, TaskEventType.imageResult, file.path);
                  if (notifyGallery) onTaskCompleted?.call(file);
                },
                onLog: (msg) => task.addLog(msg),
              );
              final durationMs = DateTime.now().difference(startedAt).inMilliseconds;
              final hash = sha256
                  .convert(
                    utf8.encode(result.imagePaths.map(WorkflowSignature.fileFingerprint).join('|')),
                  )
                  .toString();
              final artifact = WorkflowNodeArtifact(
                kind: 'image',
                imagePaths: result.imagePaths,
                contentHash: hash,
                modelLabel: result.modelLabel,
                durationMs: durationMs,
                reportedCost: result.reportedCost,
              );
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: artifact,
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );

            case WorkflowNodeType.imageProcess:
              final sourcePaths = _collectImageInputs(
                workflow,
                run,
                node,
                'image',
                inputSnapshots: inputSnapshots,
                skippedIds: skippedIds,
              );
              final sourcePath = sourcePaths.firstOrNull;
              if (sourcePath == null || sourcePath.isEmpty || !File(sourcePath).existsSync()) {
                throw StateError('Image process node "${node.title}" has no valid input image.');
              }
              final instruction = _collectTextInput(
                workflow,
                run,
                node,
                'instruction',
                '',
                skippedIds: skippedIds,
              );
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.running,
                  attempt: attempt,
                  inputSignature: sig,
                  clearError: true,
                  startedAt: startedAt,
                ),
              );
              final notifyGallery = _shouldNotifyGalleryForNode(
                workflow,
                nodeId,
                skippedIds: skippedIds,
              );
              final result = await _workflowRunner.runImageProcessNode(
                runId: runIdOverride,
                node: node,
                attempt: attempt,
                sourceImagePath: sourcePath,
                instruction: instruction,
                outputDirectory: outputDir,
                isCancelled: cancelled,
                onImageSaved: (file) {
                  task.resultPaths.add(file.path);
                  _emit(task.id, TaskEventType.imageResult, file.path);
                  if (notifyGallery) onTaskCompleted?.call(file);
                },
                onLog: (msg) => task.addLog(msg),
              );
              final durationMs = DateTime.now().difference(startedAt).inMilliseconds;
              final hash = sha256
                  .convert(
                    utf8.encode(result.imagePaths.map(WorkflowSignature.fileFingerprint).join('|')),
                  )
                  .toString();
              final items = <Map<String, dynamic>>[
                for (var i = 0; i < result.imagePaths.length; i++)
                  {
                    'nodeId': nodeId,
                    'path': result.imagePaths[i],
                    'modelLabel': result.modelLabel,
                    'durationMs': durationMs,
                    if (i < result.itemLabels.length && result.itemLabels[i].isNotEmpty)
                      'label': result.itemLabels[i],
                    if (result.layerSetId != null) 'layerSetId': result.layerSetId,
                  },
              ];
              final artifact = WorkflowNodeArtifact(
                kind: 'image',
                imagePaths: result.imagePaths,
                contentHash: hash,
                modelLabel: result.modelLabel,
                durationMs: durationMs,
                reportedCost: result.reportedCost,
                layerSetId: result.layerSetId,
                items: items,
              );
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: artifact,
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );

            case WorkflowNodeType.outputPreview:
              final items = <Map<String, dynamic>>[];
              final collectedPaths = <String>[];
              for (final edge in workflow.incomingEdges(nodeId, portId: 'images')) {
                final srcNode = workflow.nodeById(edge.sourceNodeId);
                final srcState = run.stateOf(edge.sourceNodeId);
                if (!srcState.succeeded || srcState.artifact == null) continue;
                final art = srcState.artifact!;
                final paths =
                    (srcNode?.type == WorkflowNodeType.imageProcess &&
                        edge.sourcePortId == 'image' &&
                        art.imagePaths.isNotEmpty)
                    ? [art.imagePaths.first]
                    : art.imagePaths;
                for (final path in paths) {
                  collectedPaths.add(path);
                  items.add({
                    'nodeId': edge.sourceNodeId,
                    'path': path,
                    'modelLabel': art.modelLabel,
                    'durationMs': art.durationMs,
                    'reportedCost': art.reportedCost,
                    if (art.layerSetId != null) 'layerSetId': art.layerSetId,
                  });
                }
              }
              final hash = sha256.convert(utf8.encode(collectedPaths.join('|'))).toString();
              resolvedHashes[nodeId] = hash;
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.completed,
                  attempt: attempt,
                  inputSignature: sig,
                  artifact: WorkflowNodeArtifact(
                    kind: 'image',
                    imagePaths: collectedPaths,
                    contentHash: hash,
                    items: items,
                  ),
                  clearError: true,
                  startedAt: startedAt,
                  finishedAt: DateTime.now(),
                ),
              );
          }
        } on LLMCancelled {
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.cancelled,
              attempt: attempt,
              inputSignature: sig,
              clearArtifact: true,
              startedAt: startedAt,
              finishedAt: DateTime.now(),
            ),
          );
          rethrow;
        } on Object catch (error) {
          anyFailure = true;
          if (error is LLMApiException && error.statusCode == 429) {
            final delay = LLMService.retryDelayFor(error, 1);
            if (delay != null) extendBackoff(delay);
          }
          final failure = taskFailure(error, locale: taskLocale?.call());
          final message = error is StateError
              ? error.message
              : (failure['message']?.toString() ?? error.toString());
          task.addLog('Node "${node.title}" failed: $error');
          // Branch failure isolation: do NOT throw so sibling image branches
          // keep running and finish cleanly.
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.failed,
              attempt: attempt,
              inputSignature: sig,
              clearArtifact: true,
              errorCode: failure['code']?.toString(),
              errorMessage: message,
              startedAt: startedAt,
              finishedAt: DateTime.now(),
            ),
          );
        }
      }

      // Run nodes in the same wave concurrently, bounded by concurrencyLimit.
      final workerCount = math.min(_concurrencyLimit.clamp(1, 4), runnable.length);
      if (workerCount <= 1) {
        for (final nodeId in runnable) {
          if (pausedForReview) break;
          await executeSingleNode(nodeId);
        }
      } else {
        var cursor = 0;
        Future<void> worker() async {
          while (true) {
            if (cancelled() || pausedForReview || cursor >= runnable.length) return;
            final nodeId = runnable[cursor++];
            await executeSingleNode(nodeId);
          }
        }

        await Future.wait(List.generate(workerCount, (_) => worker()));
      }
    }

    if (cancelled()) throw const LLMCancelled();

    if (pausedForReview) {
      return (run: run.copyWith(status: WorkflowRunStatus.pausedForReview), paused: true);
    }

    final anySucceeded = _hasSucceededDeliverableNode(workflow, run, skippedIds: skippedIds);
    final finalStatus = anyFailure
        ? (anySucceeded ? WorkflowRunStatus.partialFailed : WorkflowRunStatus.failed)
        : WorkflowRunStatus.completed;
    return (run: run.copyWith(status: finalStatus, finishedAt: DateTime.now()), paused: false);
  }

  bool _hasSucceededDeliverableNode(
    WorkflowDocument workflow,
    WorkflowRunDocument run, {
    Set<String> skippedIds = const {},
  }) {
    final scope = [
      for (final n in workflow.nodes)
        if (!skippedIds.contains(n.id) &&
            (run.targetNodeIds == null || run.targetNodeIds!.contains(n.id)))
          n,
    ];
    final mediaNodes = [
      for (final n in scope)
        if (n.type == WorkflowNodeType.imageGenerate || n.type == WorkflowNodeType.imageProcess) n,
    ];
    if (mediaNodes.isNotEmpty) {
      return mediaNodes.any((n) => run.stateOf(n.id).succeeded);
    }
    final llmNodes = [
      for (final n in scope)
        if (n.type == WorkflowNodeType.llmPrompt) n,
    ];
    if (llmNodes.isNotEmpty) {
      return llmNodes.any((n) => run.stateOf(n.id).succeeded);
    }
    return scope.any((n) => run.stateOf(n.id).succeeded);
  }

  String _collectTextInput(
    WorkflowDocument workflow,
    WorkflowRunDocument run,
    WorkflowNode node,
    String portId,
    String fallback, {
    Set<String> skippedIds = const {},
  }) {
    final incoming = workflow.incomingEdges(node.id, portId: portId);
    if (incoming.isEmpty) return fallback;
    final parts = <String>[];
    for (final edge in incoming) {
      if (skippedIds.contains(edge.sourceNodeId)) continue;
      final state = run.stateOf(edge.sourceNodeId);
      if (!state.succeeded) continue;
      final art = state.artifact;
      if (art != null && art.text.trim().isNotEmpty) {
        parts.add(art.text.trim());
      }
    }
    return parts.join('\n\n');
  }

  List<String> _collectImageInputs(
    WorkflowDocument workflow,
    WorkflowRunDocument run,
    WorkflowNode node,
    String portId, {
    Map<String, String> inputSnapshots = const {},
    Set<String> skippedIds = const {},
  }) {
    final paths = <String>[];
    for (final edge in workflow.incomingEdges(node.id, portId: portId)) {
      if (skippedIds.contains(edge.sourceNodeId)) continue;
      final srcNode = workflow.nodeById(edge.sourceNodeId);
      final state = run.stateOf(edge.sourceNodeId);
      if (!state.succeeded || state.artifact == null) continue;
      final art = state.artifact!;
      final selected =
          (srcNode?.type == WorkflowNodeType.imageProcess &&
              edge.sourcePortId == 'image' &&
              art.imagePaths.isNotEmpty)
          ? [art.imagePaths.first]
          : art.imagePaths;
      paths.addAll(
        selected.where((p) => p.isNotEmpty).map((p) => _resolveSnapshotPath(p, inputSnapshots)),
      );
    }
    return paths;
  }

  String _collectMuxRoleNotes(
    WorkflowDocument workflow,
    WorkflowRunDocument run,
    WorkflowNode node,
    String portId, {
    Set<String> skippedIds = const {},
  }) {
    final lines = <String>[];
    var imageIndex = 0;
    for (final edge in workflow.incomingEdges(node.id, portId: portId)) {
      if (skippedIds.contains(edge.sourceNodeId)) continue;
      final srcNode = workflow.nodeById(edge.sourceNodeId);
      final state = run.stateOf(edge.sourceNodeId);
      if (!state.succeeded || state.artifact == null) continue;
      final art = state.artifact!;
      if (srcNode?.type == WorkflowNodeType.imageMux && art.items.isNotEmpty) {
        for (final item in art.items) {
          imageIndex++;
          final role = item['role']?.toString().trim() ?? '';
          if (role.isNotEmpty) {
            lines.add('[$imageIndex] $role');
          }
        }
      } else {
        final selected =
            (srcNode?.type == WorkflowNodeType.imageProcess &&
                edge.sourcePortId == 'image' &&
                art.imagePaths.isNotEmpty)
            ? [art.imagePaths.first]
            : art.imagePaths;
        final paths = selected.where((p) => p.isNotEmpty);
        final role = srcNode?.roleLabel.trim() ?? '';
        for (final _ in paths) {
          imageIndex++;
          if (role.isNotEmpty) {
            lines.add('[$imageIndex] $role');
          }
        }
      }
    }
    return lines.join('\n');
  }

  /// Returns `false` only when [nodeId] feeds one or more transitively
  /// reachable `outputPreview` nodes and ALL of them explicitly disable
  /// `autoSaveToGallery`.
  bool _shouldNotifyGalleryForNode(
    WorkflowDocument workflow,
    String nodeId, {
    Set<String> skippedIds = const {},
  }) {
    final downstream = WorkflowValidator.reachableDownstream(workflow, nodeId);
    final downstreamOutputs = <WorkflowNode>[];
    for (final id in downstream) {
      if (id == nodeId || skippedIds.contains(id)) continue;
      final target = workflow.nodeById(id);
      if (target != null && target.type == WorkflowNodeType.outputPreview) {
        downstreamOutputs.add(target);
      }
    }
    if (downstreamOutputs.isEmpty) return true;
    return downstreamOutputs.any((n) => n.autoSaveToGallery);
  }
}
