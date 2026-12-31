import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/workflow_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late DatabaseService db;
  late WorkflowRepository repo;

  setUp(() async {
    db = await openTestDatabase();
    repo = WorkflowRepository(db: db);
  });

  tearDown(() async => closeTestDatabase(db));

  test('updateWorkflow preserves sort_order written by updateWorkflowOrder', () async {
    final wf1 = WorkflowDocument(id: 'w1', name: 'First', sortOrder: 0);
    final wf2 = WorkflowDocument(id: 'w2', name: 'Second', sortOrder: 1);
    await repo.saveWorkflow(wf1);
    await repo.saveWorkflow(wf2);

    await repo.updateWorkflowOrder(['w2', 'w1']);
    // Save stale copy of w1 (sortOrder: 0) with a new name.
    await repo.updateWorkflow(wf1.copyWith(name: 'First Renamed', sortOrder: 0));

    final list = await repo.getWorkflows();
    expect(list.map((w) => w.id).toList(), ['w2', 'w1']);
    expect(list.last.name, 'First Renamed');
    expect(list.last.sortOrder, 1);
  });

  test('workflow_runs CRUD and cascade delete with workflow', () async {
    final wf = WorkflowDocument(
      id: 'w-run',
      name: 'With Runs',
      nodes: [WorkflowNode(id: 't1', type: WorkflowNodeType.textInput, title: 'T', x: 0, y: 0)],
    );
    await repo.saveWorkflow(wf);

    final run = WorkflowRunDocument(
      runId: 'run-1',
      workflowId: wf.id,
      workflowName: wf.name,
      taskId: 'task-1',
      status: WorkflowRunStatus.pausedForReview,
      nodeOrder: const ['t1'],
    );
    await repo.saveWorkflowRun(run);
    expect((await repo.getLatestWorkflowRun(wf.id))?.runId, 'run-1');

    await repo.deleteWorkflow(wf.id);
    expect(await repo.getWorkflow(wf.id), isNull);
    expect(await repo.getWorkflowRuns(wf.id), isEmpty);
  });
}
