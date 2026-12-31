import '../models/workflow/workflow_run.dart';

typedef WorkflowReviewKey = ({String runId, int? batchIndex, String nodeId, int attempt});

/// A draft belongs to one review attempt. Duplicate approvals are suppressed
/// until that attempt finishes, even if the user switches documents meanwhile.
class WorkflowReviewDrafts {
  final _drafts = <WorkflowReviewKey, String>{};
  final _resuming = <WorkflowReviewKey>{};

  WorkflowReviewKey keyFor(WorkflowRunDocument run, String nodeId) => (
    runId: run.runId,
    batchIndex: run.activeBatchIndex,
    nodeId: nodeId,
    attempt: run.stateOf(nodeId).attempt,
  );

  String? read(WorkflowRunDocument? run, String nodeId) {
    if (run == null || run.stateOf(nodeId).status != WorkflowNodeStatus.pausedForReview) {
      return null;
    }
    return _drafts[keyFor(run, nodeId)];
  }

  bool write(WorkflowRunDocument? run, String nodeId, String text) {
    if (run == null || run.stateOf(nodeId).status != WorkflowNodeStatus.pausedForReview) {
      return false;
    }
    final key = keyFor(run, nodeId);
    if (_drafts[key] == text) return false;
    _drafts[key] = text;
    return true;
  }

  Future<void> approve(
    WorkflowRunDocument run,
    String nodeId,
    Future<void> Function(String?) resume,
  ) async {
    final key = keyFor(run, nodeId);
    if (!_resuming.add(key)) return;
    try {
      await resume(_drafts[key]);
      _drafts.remove(key);
    } finally {
      _resuming.remove(key);
    }
  }

  void clear() => _drafts.clear();
  void clearRun(String runId) => _drafts.removeWhere((key, _) => key.runId == runId);
}
