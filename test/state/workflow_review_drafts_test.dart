import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/state/workflow_review_drafts.dart';

void main() {
  test(
    'duplicate approvals are suppressed and a failed approval retains the right draft',
    () async {
      final drafts = WorkflowReviewDrafts();
      final run = WorkflowRunDocument(
        runId: 'run:1',
        workflowId: 'workflow',
        workflowName: 'workflow',
        activeBatchIndex: 1,
        nodes: const {
          'a:b': WorkflowNodeRunState(nodeId: 'a:b', status: WorkflowNodeStatus.pausedForReview),
        },
      );
      final second = run.copyWith(activeBatchIndex: 2);
      expect(drafts.write(run, 'a:b', 'first'), isTrue);
      expect(drafts.write(second, 'a:b', 'second'), isTrue);
      final wait = Completer<void>();
      final approval = drafts.approve(run, 'a:b', (text) async {
        expect(text, 'first');
        await wait.future;
        throw StateError('paused');
      });
      await drafts.approve(run, 'a:b', (_) async => fail('duplicate approval'));
      wait.complete();
      await expectLater(approval, throwsStateError);
      expect(drafts.read(run, 'a:b'), 'first');
      await drafts.approve(run, 'a:b', (text) async => expect(text, 'first'));
      expect(drafts.read(run, 'a:b'), isNull);
      expect(drafts.read(second, 'a:b'), 'second');
      drafts.clearRun('run');
      expect(drafts.read(second, 'a:b'), 'second');
      drafts.clearRun('run:1');
      expect(drafts.read(second, 'a:b'), isNull);
    },
  );
}
