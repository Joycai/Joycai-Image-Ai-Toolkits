import '../../../models/workflow/workflow_batch.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../llm/llm_types.dart';
import '../workflow_validator.dart';
import 'workflow_dag_executor.dart';
import 'workflow_execution_context.dart';
import 'workflow_run_reducer.dart';

/// Reuses completed rows and overlays a single row DAG onto the outer run.
class WorkflowBatchExecutor {
  const WorkflowBatchExecutor(this.dag);
  final WorkflowDagExecutor dag;

  Future<void> execute({
    required WorkflowCheckpoint checkpoint,
    required void Function(WorkflowRunDocument) onStreamUpdate,
    required WorkflowDocument workflow,
    required WorkflowRunDocument initialRun,
    required List<dynamic> rawBatchRows,
    required bool skipPause,
    required void Function(WorkflowRunDocument run) onLatestRun,
  }) async {
    final cancelled = dag.context.cancelled;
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
    await checkpoint(run);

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
      await checkpoint(run);

      final rowInitialRun = WorkflowRunDocument(
        runId: '${run.runId}:b$i',
        workflowId: rowDoc.id,
        workflowName: '${rowDoc.name} · ${row.label}',
        taskId: initialRun.taskId,
        status: WorkflowRunStatus.running,
        nodes: seededNodes,
        nodeOrder: rowValidation.topologicalOrder,
      );

      try {
        final outcome = await dag.execute(
          workflow: rowDoc,
          initialRun: rowInitialRun,
          onRunProgress: (innerRun) async {
            batchItems[i] = batchItems[i].copyWith(nodes: innerRun.nodes);
            run = run.copyWith(nodes: innerRun.nodes, batchItems: batchItems, activeBatchIndex: i);
            onLatestRun(run);
            await checkpoint(run);
          },
          onStreamUpdate: (innerRun) {
            batchItems[i] = batchItems[i].copyWith(nodes: innerRun.nodes);
            run = run.copyWith(nodes: innerRun.nodes, batchItems: batchItems, activeBatchIndex: i);
            onLatestRun(run);
            onStreamUpdate(run);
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
          await checkpoint(run, log: 'Workflow batch paused on row "${row.label}" for review.');
          return;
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
          nodes: WorkflowRunReducer.reconcileNodes(
            batchItems[i].nodes,
            WorkflowNodeStatus.cancelled,
            now,
          ),
        );
        run = run.copyWith(batchItems: batchItems);
        onLatestRun(run);
        rethrow;
      } on WorkflowCheckpointFailure {
        rethrow;
      } on Object catch (error) {
        anyRowFailure = true;
        final now = DateTime.now();
        final failure = dag.context.failure(error);
        final message = error is StateError
            ? error.message
            : (failure['message']?.toString() ?? error.toString());
        final failedNodes = WorkflowRunReducer.reconcileNodes(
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
        dag.context.onLog('Batch row "${row.label}" failed: $error');
      }

      run = run.copyWith(batchItems: batchItems);
      onLatestRun(run);
      await checkpoint(run);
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
    if (finalStatus == WorkflowRunStatus.failed) {
      final firstErr = batchItems.firstWhere((i) => i.status == WorkflowRunStatus.failed);
      throw StateError(firstErr.errorMessage ?? 'Workflow batch run failed.');
    }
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
}
