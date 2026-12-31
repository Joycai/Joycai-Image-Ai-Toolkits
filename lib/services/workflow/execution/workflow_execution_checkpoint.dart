import '../../../models/workflow/workflow_run.dart';
import 'workflow_execution_context.dart';

/// Serializes durable changes for a single DAG. Text chunks update the live
/// projection immediately, even while a previous snapshot is being saved.
class WorkflowExecutionCheckpoint {
  WorkflowExecutionCheckpoint(this._run, this._onRunProgress, this._onStreamUpdate);

  WorkflowRunDocument _run;
  final Future<void> Function(WorkflowRunDocument) _onRunProgress;
  final void Function(WorkflowRunDocument) _onStreamUpdate;
  Future<void> _tail = Future<void>.value();
  WorkflowCheckpointFailure? _failure;

  WorkflowRunDocument get run => _run;

  void streamText(String nodeId, String text) {
    final current = _run.stateOf(nodeId);
    _run = _run.withNodeState(current.copyWith(streamingText: text));
    _onStreamUpdate(_run);
  }

  Future<void> updateNode(WorkflowNodeRunState state) {
    final op = _tail.then((_) async {
      // A provider waits on its own start checkpoint. Once persistence fails,
      // even starts already queued behind that write must fail before dispatch.
      if (_failure case final failure?) throw failure;
      _run = _run.withNodeState(state);
      if (state.succeeded && _run.forceRerunNodeIds.contains(state.nodeId)) {
        _run = _run.copyWith(forceRerunNodeIds: {..._run.forceRerunNodeIds}..remove(state.nodeId));
      }
      try {
        await _onRunProgress(_run);
      } on WorkflowCheckpointFailure catch (failure) {
        _failure = failure;
        rethrow;
      }
    });
    // Return errors to the originating worker. The queue itself advances so
    // each waiting worker observes the same persistence failure.
    _tail = op.then((_) {}, onError: (Object _, StackTrace _) {});
    return op;
  }
}
