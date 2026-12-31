import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_run.dart';
import '../workflow_validator.dart';

/// Immutable transitions shared by interactive and batch workflow runs.
abstract final class WorkflowRunReducer {
  static Set<String>? scope(WorkflowDocument workflow, Set<String>? targetNodeIds) {
    if (targetNodeIds == null) return null;
    final scope = <String>{...targetNodeIds};
    for (final id in targetNodeIds) {
      scope.addAll(WorkflowValidator.reachableUpstream(workflow, id));
    }
    return scope;
  }

  static WorkflowRunDocument? approve(
    WorkflowRunDocument run,
    String nodeId, {
    required DateTime now,
    String? overridePrompt,
    bool lockOverride = false,
  }) {
    final currentNode = run.stateOf(nodeId);
    if (currentNode.status != WorkflowNodeStatus.pausedForReview) return null;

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
      finishedAt: now,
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
    return nextRun;
  }

  static WorkflowRunDocument retry(WorkflowRunDocument run, {Set<String>? scope}) {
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
    return run.copyWith(
      status: WorkflowRunStatus.pending,
      clearFinishedAt: true,
      nodes: nextNodes,
      batchItems: nextBatchItems,
      clearActiveBatchIndex: true,
    );
  }

  static Map<String, WorkflowNodeRunState> reconcileNodes(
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

  static WorkflowRunDocument terminate(
    WorkflowRunDocument run,
    WorkflowRunStatus status, {
    required DateTime now,
    String? errorMessage,
  }) {
    final nodeStatus = status == WorkflowRunStatus.cancelled
        ? WorkflowNodeStatus.cancelled
        : WorkflowNodeStatus.failed;
    var next = run.copyWith(
      status: status,
      clearActiveBatchIndex: true,
      finishedAt: now,
      nodes: reconcileNodes(run.nodes, nodeStatus, now, errorMessage: errorMessage),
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
                nodes: reconcileNodes(item.nodes, nodeStatus, now, errorMessage: errorMessage),
              ),
        ],
      );
    }
    return next;
  }
}
