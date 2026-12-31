import '../models/workflow/workflow_graph.dart';
import '../models/workflow/workflow_run.dart';
import '../services/tasks/task_queue_service.dart';
import '../services/workflow/workflow_validator.dart';

/// All run entry points share the same save-before-submit and reentrancy guard.
class WorkflowRunController {
  WorkflowRunController(
    this.queue, {
    required this.currentDocument,
    required this.currentRun,
    required this.save,
    required this.clearDrafts,
    required this.onChanged,
  });

  final TaskQueueService queue;
  final WorkflowDocument? Function() currentDocument;
  final WorkflowRunDocument? Function() currentRun;
  final Future<void> Function() save;
  final void Function() clearDrafts;
  final void Function() onChanged;
  bool _submitting = false;

  bool get active {
    final status = currentRun()?.status;
    return _submitting ||
        status == WorkflowRunStatus.pending ||
        status == WorkflowRunStatus.running;
  }

  bool get paused => currentRun()?.status == WorkflowRunStatus.pausedForReview;

  Future<String?> submit({
    bool batch = false,
    bool? skipPauseForReview,
    bool forceFullRerun = false,
    String? nodeId,
    bool downstream = false,
    String? outputDirectory,
  }) async {
    final doc = currentDocument();
    if (doc == null || active || paused) return null;
    if (downstream && WorkflowValidator.computeSkippedNodeIds(doc).contains(nodeId)) {
      throw StateError('Target nodes are disabled.');
    }
    final previous = currentRun();
    final reuse = !forceFullRerun && previous?.workflowId == doc.id ? previous : null;
    _submitting = true;
    onChanged();
    try {
      await save();
      if (currentDocument()?.id != doc.id) return null;
      clearDrafts();
      if (batch) {
        return await queue.submitWorkflowBatchRun(
          workflow: doc,
          previousRun: reuse,
          skipPauseForReview: skipPauseForReview,
          outputDirectory: outputDirectory,
        );
      }
      return await queue.submitWorkflowRun(
        workflow: doc,
        previousRun: reuse,
        targetNodeIds: nodeId == null
            ? null
            : downstream
            ? WorkflowValidator.reachableDownstream(doc, nodeId)
            : {nodeId},
        forceRerunNodeIds: {
          if (forceFullRerun)
            for (final n in doc.nodes) n.id,
          ?nodeId,
        },
        outputDirectory: outputDirectory,
      );
    } finally {
      _submitting = false;
      onChanged();
    }
  }
}
