part of 'task_queue_service.dart';

/// Public queue operations and DAG wave executor for [TaskType.workflowRun].
extension WorkflowQueue on TaskQueueService {
  static const String _workflowSnapshotKey = 'workflowSnapshot';
  static const String _workflowOutputDirKey = 'workflowOutputDirectory';
  static const String _workflowBatchRowsKey = 'workflowBatchRows';
  static const String _workflowBatchSkipPauseKey = 'workflowBatchSkipPause';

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

    var effectiveWorkflow = workflow;
    if (_preserveTaskInputs) {
      final sourcePaths = <String>[
        for (final node in workflow.nodes)
          if (node.type == WorkflowNodeType.imageInput && node.imagePath.trim().isNotEmpty)
            node.imagePath.trim(),
      ];
      if (sourcePaths.isNotEmpty) {
        final copies = await _media.snapshot(sourcePaths);
        effectiveWorkflow = workflow.copyWith(
          nodes: [
            for (final node in workflow.nodes)
              if (node.type == WorkflowNodeType.imageInput && copies[node.imagePath.trim()] != null)
                node.withConfigPatch({'imagePath': copies[node.imagePath.trim()]})
              else
                node,
          ],
        );
      }
    }

    final runId = _uuid.v4();
    final taskId = _uuid.v4();
    final initialNodes = <String, WorkflowNodeRunState>{};
    for (final node in effectiveWorkflow.nodes) {
      final prev = previousRun?.nodes[node.id];
      final willSkip = targetNodeIds != null && !targetNodeIds.contains(node.id);
      if (prev != null && willSkip && prev.succeeded) {
        initialNodes[node.id] = prev;
      } else if (prev != null &&
          prev.succeeded &&
          !(forceRerunNodeIds?.contains(node.id) ?? false)) {
        // Carry prior succeeded state into the run document so the scheduler
        // can reuse it when its deterministic inputSignature still matches.
        initialNodes[node.id] = prev;
      } else {
        initialNodes[node.id] = WorkflowNodeRunState(
          nodeId: node.id,
          status: WorkflowNodeStatus.queued,
          manualOverrideLocked: prev?.manualOverrideLocked ?? false,
        );
      }
    }

    final run = WorkflowRunDocument(
      runId: runId,
      workflowId: effectiveWorkflow.id,
      workflowName: effectiveWorkflow.name,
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
      _workflowSnapshotKey: effectiveWorkflow.toJson(),
      _workflowOutputDirKey: ?outputDirectory,
    };

    await addTask(
      const [],
      effectiveWorkflow.name,
      params,
      modelIdDisplay: effectiveWorkflow.name,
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

    var effectiveWorkflow = workflow;
    var snapshotRows = effectiveRows;
    if (_preserveTaskInputs) {
      final imageInputIds = {
        for (final node in workflow.nodes)
          if (node.type == WorkflowNodeType.imageInput) node.id,
      };
      final sourcePaths = <String>{
        for (final node in workflow.nodes)
          if (node.type == WorkflowNodeType.imageInput && node.imagePath.trim().isNotEmpty)
            node.imagePath.trim(),
        for (final row in effectiveRows)
          for (final entry in row.values.entries)
            if (imageInputIds.contains(entry.key) && entry.value.trim().isNotEmpty)
              entry.value.trim(),
      }.toList();
      if (sourcePaths.isNotEmpty) {
        final copies = await _media.snapshot(sourcePaths);
        effectiveWorkflow = workflow.copyWith(
          nodes: [
            for (final node in workflow.nodes)
              if (node.type == WorkflowNodeType.imageInput && copies[node.imagePath.trim()] != null)
                node.withConfigPatch({'imagePath': copies[node.imagePath.trim()]})
              else
                node,
          ],
        );
        snapshotRows = [
          for (final row in effectiveRows)
            row.copyWith(
              values: {
                for (final entry in row.values.entries)
                  entry.key: imageInputIds.contains(entry.key) && copies[entry.value.trim()] != null
                      ? copies[entry.value.trim()]!
                      : entry.value,
              },
            ),
        ];
      }
    }

    final runId = _uuid.v4();
    final taskId = _uuid.v4();
    final initialNodes = <String, WorkflowNodeRunState>{
      for (final node in effectiveWorkflow.nodes)
        node.id: (previousRun?.nodes[node.id]?.succeeded == true)
            ? previousRun!.nodes[node.id]!.copyWith(manualOverrideLocked: false)
            : WorkflowNodeRunState(nodeId: node.id, status: WorkflowNodeStatus.queued),
    };
    final batchItems = [
      for (final row in snapshotRows)
        WorkflowBatchItemRun(rowId: row.id, label: row.label, status: WorkflowRunStatus.pending),
    ];

    final run = WorkflowRunDocument(
      runId: runId,
      workflowId: effectiveWorkflow.id,
      workflowName: effectiveWorkflow.name,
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
      _workflowSnapshotKey: effectiveWorkflow.toJson(),
      _workflowBatchRowsKey: [for (final row in snapshotRows) row.toJson()],
      _workflowBatchSkipPauseKey:
          skipPauseForReview ?? effectiveWorkflow.batchConfig.skipPauseForReview,
      _workflowOutputDirKey: ?outputDirectory,
    };

    await addTask(
      const [],
      effectiveWorkflow.name,
      params,
      modelIdDisplay: '${effectiveWorkflow.name} (×${snapshotRows.length})',
      type: TaskType.workflowRun,
      useStream: true,
      id: taskId,
    );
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
    final task = _queuedTask(taskId);
    if (_disposed || task == null || task.type != TaskType.workflowRun) return;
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
    await _persistWorkflowRun(task, nextRun);

    if (stillPaused) {
      task.status = TaskStatus.awaitingRemote;
      task.progress = nextRun.progress;
      task.addLog('Approved workflow node $nodeId; awaiting remaining paused nodes.');
      await _db.saveTask(task);
      _emit(task.id, TaskEventType.workflowNodeUpdated, nextRun.toJson());
      _emit(task.id, TaskEventType.statusChanged, task.status);
      _notify();
      return;
    }

    task.status = TaskStatus.pending;
    task.error = null;
    task.progress = nextRun.progress;
    task.addLog('Approved workflow node $nodeId; resuming downstream.');
    await _db.saveTask(task);
    _emit(task.id, TaskEventType.workflowNodeUpdated, nextRun.toJson());
    _emit(task.id, TaskEventType.statusChanged, task.status);
    _notify();
    _attemptNextExecution();
  });

  /// Resets failed/cancelled workflow run and batch item states for a task retry
  /// while preserving completed nodes and completed batch rows.
  void _resetWorkflowRunForRetry(TaskItem pending) {
    final run = pending.workflowRun;
    if (run == null) return;
    final nextNodes = <String, WorkflowNodeRunState>{
      for (final entry in run.nodes.entries)
        entry.key:
            (entry.value.status == WorkflowNodeStatus.failed ||
                entry.value.status == WorkflowNodeStatus.cancelled ||
                entry.value.status == WorkflowNodeStatus.running ||
                entry.value.status == WorkflowNodeStatus.pausedForReview)
            ? entry.value.copyWith(
                status: WorkflowNodeStatus.queued,
                clearError: true,
                clearPausedDraft: true,
              )
            : entry.value,
    };
    final nextBatchItems = [
      for (final item in run.batchItems)
        if (item.status == WorkflowRunStatus.completed)
          item
        else
          item.copyWith(
            status: WorkflowRunStatus.pending,
            clearError: true,
            nodes: {
              for (final entry in item.nodes.entries)
                entry.key:
                    (entry.value.status == WorkflowNodeStatus.failed ||
                        entry.value.status == WorkflowNodeStatus.cancelled ||
                        entry.value.status == WorkflowNodeStatus.running ||
                        entry.value.status == WorkflowNodeStatus.pausedForReview)
                    ? entry.value.copyWith(
                        status: WorkflowNodeStatus.queued,
                        clearError: true,
                        clearPausedDraft: true,
                      )
                    : entry.value,
            },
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
    task.status = TaskStatus.cancelled;
    task.endTime = DateTime.now();
    task.addLog('Workflow cancelled while paused for review.');
    if (run != null) {
      var next = run.copyWith(
        status: WorkflowRunStatus.cancelled,
        clearActiveBatchIndex: true,
        finishedAt: DateTime.now(),
      );
      for (final nodeId in run.nodeOrder) {
        final state = run.stateOf(nodeId);
        if (!state.isTerminal) {
          next = next.withNodeState(
            state.copyWith(
              status: WorkflowNodeStatus.cancelled,
              clearPausedDraft: true,
              finishedAt: DateTime.now(),
            ),
          );
        }
      }
      if (run.isBatchRun) {
        next = next.copyWith(
          batchItems: [
            for (final item in run.batchItems)
              if (item.isTerminal)
                item
              else
                item.copyWith(status: WorkflowRunStatus.cancelled, finishedAt: DateTime.now()),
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
    var next = run.copyWith(status: status, clearActiveBatchIndex: true, finishedAt: now);
    for (final nodeId in run.nodeOrder) {
      final state = next.stateOf(nodeId);
      if (!state.isTerminal) {
        next = next.withNodeState(
          state.copyWith(
            status: nodeStatus,
            clearPausedDraft: true,
            errorMessage: errorMessage,
            finishedAt: now,
          ),
        );
      }
    }
    if (next.isBatchRun) {
      next = next.copyWith(
        batchItems: [
          for (final item in next.batchItems)
            if (item.isTerminal)
              item
            else
              item.copyWith(status: status, errorMessage: errorMessage, finishedAt: now),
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
      final rawBatchRows = task.parameters[_workflowBatchRowsKey];
      if (rawBatchRows is List && rawBatchRows.isNotEmpty) {
        return await _executeWorkflowBatchRunTask(
          task: task,
          workflow: workflow,
          initialRun: initialRun,
          rawBatchRows: rawBatchRows,
          skipPause: task.parameters[_workflowBatchSkipPauseKey] == true,
          outputDir: outputDir,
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
        final pausedRun = result.run.copyWith(status: WorkflowRunStatus.pausedForReview);
        latestRun = pausedRun;
        task.status = TaskStatus.awaitingRemote;
        task.addLog('Workflow paused for user review.');
        await _persistWorkflowRun(task, pausedRun);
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
      await _persistWorkflowRun(task, cancelledRun);
      rethrow;
    } on Object catch (error) {
      if (latestRun.status == WorkflowRunStatus.pending ||
          latestRun.status == WorkflowRunStatus.running) {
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
        run = _markWorkflowRunTerminal(run, WorkflowRunStatus.cancelled);
        onLatestRun(run);
        await _persistWorkflowRun(task, run);
        throw const LLMCancelled();
      }
      final existingItem = batchItems[i];
      if (existingItem.isTerminal) continue;

      final row = batchRows[i];
      final rowStartedAt = existingItem.startedAt ?? DateTime.now();
      final rowDoc = applyWorkflowBatchRow(workflow, row, skipPauseForReview: skipPause);
      final rowValidation = WorkflowValidator.validate(rowDoc);

      final seededNodes = <String, WorkflowNodeRunState>{
        if (existingItem.nodes.isNotEmpty)
          ...existingItem.nodes
        else
          for (final node in rowDoc.nodes)
            node.id: cacheSeed[node.id]?.succeeded == true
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
          task.status = TaskStatus.awaitingRemote;
          task.addLog('Workflow batch paused on row "${row.label}" for review.');
          await _persistWorkflowRun(task, run);
          _emit(task.id, TaskEventType.statusChanged, task.status);
          _notify();
          return true;
        }

        final rowRun = outcome.run;
        final rowOutputs = _preferredOutputsOfRun(rowDoc, rowRun);
        batchItems[i] = batchItems[i].copyWith(
          status: rowRun.status,
          nodes: rowRun.nodes,
          outputImagePaths: rowOutputs,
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
        batchItems[i] = batchItems[i].copyWith(
          status: WorkflowRunStatus.cancelled,
          finishedAt: DateTime.now(),
        );
        run = _markWorkflowRunTerminal(
          run.copyWith(batchItems: batchItems),
          WorkflowRunStatus.cancelled,
        );
        onLatestRun(run);
        await _persistWorkflowRun(task, run);
        rethrow;
      } on Object catch (error) {
        anyRowFailure = true;
        final failure = taskFailure(error, locale: taskLocale?.call());
        final message = error is StateError
            ? error.message
            : (failure['message']?.toString() ?? error.toString());
        batchItems[i] = batchItems[i].copyWith(
          status: WorkflowRunStatus.failed,
          errorMessage: message,
          finishedAt: DateTime.now(),
        );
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
    return fromOutputNodes.isNotEmpty ? fromOutputNodes : run.outputImagePaths;
  }

  Future<({WorkflowRunDocument run, bool paused})> _executeSingleWorkflowDag({
    required TaskItem task,
    required WorkflowDocument workflow,
    required WorkflowRunDocument initialRun,
    required String runIdOverride,
    required String? outputDir,
    required bool Function() cancelled,
    required Future<void> Function(WorkflowRunDocument run) onRunProgress,
    void Function(WorkflowRunDocument run)? onStreamUpdate,
  }) async {
    final validation = WorkflowValidator.validate(workflow);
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
        final sig = WorkflowSignature.computeNodeSignature(
          workflow: workflow,
          node: node,
          upstreamHashesByNodeId: resolvedHashes,
          modelFingerprint: modelFingerprints[nodeId],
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
        final inTarget = run.targetNodeIds == null || run.targetNodeIds!.contains(nodeId);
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

        if (!inTarget && prev.succeeded && filesOk) {
          resolvedHashes[nodeId] = prev.artifact?.contentHash.isNotEmpty == true
              ? prev.artifact!.contentHash
              : sig;
          continue;
        }

        // Check if any required upstream node failed/cancelled.
        final incoming = workflow.incomingEdges(nodeId);
        final hasFailedRequiredUpstream = incoming.any((edge) {
          final upstreamState = run.stateOf(edge.sourceNodeId);
          if (node.type == WorkflowNodeType.outputPreview) return false;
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
              errorCode: 'upstreamFailed',
              errorMessage: 'Upstream required node did not complete.',
              finishedAt: DateTime.now(),
            ),
          );
          continue;
        }

        // For outputPreview, proceed if at least one upstream image exists; if
        // every single upstream failed/cancelled, mark cancelled.
        if (node.type == WorkflowNodeType.outputPreview &&
            incoming.isNotEmpty &&
            incoming.every((e) => !run.stateOf(e.sourceNodeId).succeeded)) {
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.cancelled,
              inputSignature: sig,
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
        );
        final startedAt = DateTime.now();

        try {
          if (cancelled()) throw const LLMCancelled();
          await waitForCooldown();
          if (cancelled()) throw const LLMCancelled();

          switch (node.type) {
            case WorkflowNodeType.imageInput:
              final path = node.imagePath.trim();
              if (path.isEmpty || !File(path).existsSync()) {
                throw StateError('Image input file is missing.');
              }
              final hash = WorkflowSignature.fileFingerprint(path);
              final artifact = WorkflowNodeArtifact(
                kind: 'image',
                imagePaths: [path],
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

            case WorkflowNodeType.imageMux:
              final incoming = workflow.incomingEdges(nodeId, portId: 'images');
              final collectedPaths = <String>[];
              final items = <Map<String, dynamic>>[];
              final roleNotes = node.muxRoleNotes;
              for (final edge in incoming) {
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
                          '${WorkflowSignature.fileFingerprint(item['path'] as String)}|${item['role'] ?? ''}',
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
              );
              final roleNotes = _collectMuxRoleNotes(workflow, run, node, 'images');
              final instruction = roleNotes.isEmpty
                  ? baseInstruction
                  : '$baseInstruction\n\nReference roles:\n$roleNotes';
              final imagePaths = _collectImageInputs(workflow, run, node, 'images');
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
              final prompt = _collectTextInput(workflow, run, node, 'prompt', node.inlinePrompt);
              final refPaths = _collectImageInputs(workflow, run, node, 'references');
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.running,
                  attempt: attempt,
                  inputSignature: sig,
                  clearError: true,
                  startedAt: startedAt,
                ),
              );
              final notifyGallery = _shouldNotifyGalleryForNode(workflow, nodeId);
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
              final sourcePaths = _collectImageInputs(workflow, run, node, 'image');
              final sourcePath = sourcePaths.firstOrNull;
              if (sourcePath == null || sourcePath.isEmpty || !File(sourcePath).existsSync()) {
                throw StateError('Image process node "${node.title}" has no valid input image.');
              }
              final instruction = _collectTextInput(workflow, run, node, 'instruction', '');
              await updateNode(
                prev.copyWith(
                  status: WorkflowNodeStatus.running,
                  attempt: attempt,
                  inputSignature: sig,
                  clearError: true,
                  startedAt: startedAt,
                ),
              );
              final notifyGallery = _shouldNotifyGalleryForNode(workflow, nodeId);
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

    final anySucceeded = _hasSucceededDeliverableNode(workflow, run);
    final finalStatus = anyFailure
        ? (anySucceeded ? WorkflowRunStatus.partialFailed : WorkflowRunStatus.failed)
        : WorkflowRunStatus.completed;
    return (run: run.copyWith(status: finalStatus, finishedAt: DateTime.now()), paused: false);
  }

  bool _hasSucceededDeliverableNode(WorkflowDocument workflow, WorkflowRunDocument run) {
    final scope = run.targetNodeIds == null
        ? workflow.nodes
        : [
            for (final n in workflow.nodes)
              if (run.targetNodeIds!.contains(n.id)) n,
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
    String fallback,
  ) {
    final incoming = workflow.incomingEdges(node.id, portId: portId);
    if (incoming.isEmpty) return fallback;
    final parts = <String>[];
    for (final edge in incoming) {
      final art = run.stateOf(edge.sourceNodeId).artifact;
      if (art != null && art.text.trim().isNotEmpty) {
        parts.add(art.text.trim());
      }
    }
    return parts.isEmpty ? fallback : parts.join('\n\n');
  }

  List<String> _collectImageInputs(
    WorkflowDocument workflow,
    WorkflowRunDocument run,
    WorkflowNode node,
    String portId,
  ) {
    final paths = <String>[];
    for (final edge in workflow.incomingEdges(node.id, portId: portId)) {
      final srcNode = workflow.nodeById(edge.sourceNodeId);
      final art = run.stateOf(edge.sourceNodeId).artifact;
      if (art == null) continue;
      final selected =
          (srcNode?.type == WorkflowNodeType.imageProcess &&
              edge.sourcePortId == 'image' &&
              art.imagePaths.isNotEmpty)
          ? [art.imagePaths.first]
          : art.imagePaths;
      paths.addAll(selected.where((p) => p.isNotEmpty));
    }
    return paths;
  }

  String _collectMuxRoleNotes(
    WorkflowDocument workflow,
    WorkflowRunDocument run,
    WorkflowNode node,
    String portId,
  ) {
    final lines = <String>[];
    var imageIndex = 0;
    for (final edge in workflow.incomingEdges(node.id, portId: portId)) {
      final srcNode = workflow.nodeById(edge.sourceNodeId);
      final art = run.stateOf(edge.sourceNodeId).artifact;
      if (art == null) continue;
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
  bool _shouldNotifyGalleryForNode(WorkflowDocument workflow, String nodeId) {
    final downstream = WorkflowValidator.reachableDownstream(workflow, nodeId);
    final downstreamOutputs = <WorkflowNode>[];
    for (final id in downstream) {
      if (id == nodeId) continue;
      final target = workflow.nodeById(id);
      if (target != null && target.type == WorkflowNodeType.outputPreview) {
        downstreamOutputs.add(target);
      }
    }
    if (downstreamOutputs.isEmpty) return true;
    return downstreamOutputs.any((n) => n.autoSaveToGallery);
  }
}
