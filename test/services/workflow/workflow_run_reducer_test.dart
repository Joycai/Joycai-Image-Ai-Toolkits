import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/execution/workflow_run_reducer.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1);

  WorkflowRunDocument paused() {
    final nodes = {
      for (final id in ['a', 'b'])
        id: WorkflowNodeRunState(
          nodeId: id,
          status: WorkflowNodeStatus.pausedForReview,
          pausedPromptDraft: 'draft $id',
        ),
    };
    return WorkflowRunDocument(
      runId: 'run',
      workflowId: 'workflow',
      workflowName: 'workflow',
      status: WorkflowRunStatus.pausedForReview,
      nodes: nodes,
      nodeOrder: const ['a', 'b'],
      activeBatchIndex: 0,
      forceRerunNodeIds: const {'a', 'b'},
      batchItems: [
        WorkflowBatchItemRun(
          rowId: 'row',
          label: 'row',
          nodes: nodes,
          status: WorkflowRunStatus.pausedForReview,
        ),
      ],
    );
  }

  test('approval updates only its batch node and waits for every pending review', () {
    final run = paused();
    final first = WorkflowRunReducer.approve(
      run,
      'a',
      now: now,
      overridePrompt: ' edited ',
      lockOverride: true,
    )!;
    expect(first.status, WorkflowRunStatus.pausedForReview);
    expect(first.forceRerunNodeIds, {'b'});
    expect(first.batchItems.single.nodes['a']!.artifact!.text, 'edited');
    expect(first.stateOf('a').manualOverrideLocked, isTrue);
    expect(first.stateOf('a').finishedAt, now);
    expect(WorkflowRunReducer.approve(first, 'a', now: now), isNull);
    final second = WorkflowRunReducer.approve(first, 'b', now: now)!;
    expect(second.status, WorkflowRunStatus.pending);
    expect(second.batchItems.single.status, WorkflowRunStatus.pending);
    expect(second.stateOf('b').artifact!.text, 'draft b');
    expect(run.pausedNodeIds, unorderedEquals(['a', 'b']));
  });

  test('retry restores only in-scope nodes in the outer and nested run', () {
    final cancelled = WorkflowRunReducer.terminate(paused(), WorkflowRunStatus.cancelled, now: now);
    final retry = WorkflowRunReducer.retry(cancelled, scope: {'b'});
    expect(cancelled.stateOf('b').status, WorkflowNodeStatus.cancelled);
    expect(cancelled.finishedAt, now);
    expect(retry.finishedAt, isNull);
    for (final states in [retry.nodes, retry.batchItems.single.nodes]) {
      expect(states['a']!.status, WorkflowNodeStatus.idle);
      expect(states['b']!.status, WorkflowNodeStatus.queued);
      expect(states['b']!.pausedPromptDraft, isNull);
    }
  });
}
