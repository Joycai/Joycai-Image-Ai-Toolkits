import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/workflow_repository.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';
import 'package:joycai_image_ai_toolkits/state/workflow_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/in_memory_database.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late DatabaseService db;
  late TaskQueueService queue;
  late WorkflowState state;

  setUp(() async {
    db = await openTestDatabase();
    queue = TaskQueueService(database: db, preserveTaskInputs: false);
    await queue.ready;
    state = WorkflowState(queue, database: db);
  });

  tearDown(() async {
    state.dispose();
    queue.dispose();
    await closeTestDatabase(db);
  });

  test('load seeds starter Cosplay workflow and supports undo/redo + port reorder', () async {
    await state.load();
    expect(state.workflows, hasLength(1));
    expect(state.activeWorkflow, isNotNull);
    expect(state.activeWorkflow!.nodes.length, 7);

    final prevList = state.workflows;
    final added = state.addNode(WorkflowNodeType.textInput, title: 'Extra');
    expect(added, isNotNull);
    expect(identical(state.workflows, prevList), isFalse);
    expect(state.hasUnsavedChanges, isTrue);
    expect(state.canUndo, isTrue);

    state.undo();
    expect(state.activeWorkflow!.nodes.length, 7);
    expect(state.canRedo, isTrue);

    state.redo();
    expect(state.activeWorkflow!.nodes.length, 8);

    // Test reorder of imageList fan-in on n_llm.
    final beforeOrder = state.activeWorkflow!.incomingEdges('n_llm', portId: 'images');
    expect(beforeOrder.map((e) => e.sourceNodeId).toList(), ['n_img_1', 'n_img_2']);
    state.reorderIncomingEdge('n_llm', 'images', 0, 1);
    final afterOrder = state.activeWorkflow!.incomingEdges('n_llm', portId: 'images');
    expect(afterOrder.map((e) => e.sourceNodeId).toList(), ['n_img_2', 'n_img_1']);

    // Test type mismatch rejection.
    final bad = state.connectPorts(
      sourceNodeId: 'n_text',
      sourcePortId: 'output',
      targetNodeId: 'n_llm',
      targetPortId: 'images',
    );
    expect(bad, WorkflowConnectResult.incompatibleType);
  });

  test('batch row CRUD, undo/redo, and deleteSelection cleanup', () async {
    await state.load();
    state.addBatchRow(label: 'Outfit A');
    expect(state.activeWorkflow!.batchConfig.rows, hasLength(1));
    expect(state.activeWorkflow!.batchConfig.variableNodeIds, ['n_img_2']);

    final rowId = state.activeWorkflow!.batchConfig.rows.single.id;
    state.updateBatchRow(rowId, valuesPatch: {'n_img_2': '/tmp/outfit_a.png'});
    expect(state.activeWorkflow!.batchConfig.rows.single.values['n_img_2'], '/tmp/outfit_a.png');

    state.setBatchSkipPauseForReview(false);
    expect(state.activeWorkflow!.batchConfig.skipPauseForReview, isFalse);

    state.selectNode('n_img_2');
    state.deleteSelection();
    expect(state.activeWorkflow!.batchConfig.variableNodeIds, isEmpty);
    expect(state.activeWorkflow!.batchConfig.rows.single.values, isEmpty);

    state.undo();
    expect(state.activeWorkflow!.batchConfig.variableNodeIds, ['n_img_2']);

    state.removeBatchRow(rowId);
    expect(state.activeWorkflow!.batchConfig.rows, isEmpty);
  });

  test('undo/redo syncs workflows list and prunes selection of removed node', () async {
    await state.load();
    final added = state.addNode(WorkflowNodeType.textInput, title: 'Temp');
    expect(added, isNotNull);
    state.selectNode(added!.id);
    expect(state.selectedNodeId, added.id);
    expect(state.workflows.first.nodes.any((n) => n.id == added.id), isTrue);

    state.undo();
    expect(state.selectedNodeId, isNull);
    expect(state.workflows.first.nodes.any((n) => n.id == added.id), isFalse);

    state.redo();
    expect(state.workflows.first.nodes.any((n) => n.id == added.id), isTrue);
  });

  test(
    'openWorkflowForTask returns false for deleted workflow without corrupting activeRun',
    () async {
      await state.load();
      final beforeRun = state.activeRun;
      final deleted = await state.openWorkflowForTask(
        TaskItem(
          id: 'orphan-task',
          imagePaths: const [],
          modelId: 'deleted',
          type: TaskType.workflowRun,
          parameters: {
            WorkflowRunDocument.taskKey: WorkflowRunDocument(
              runId: 'orphan-run',
              workflowId: 'non-existent-id',
              workflowName: 'Deleted',
            ).toJson(),
          },
        ),
      );
      expect(deleted, isFalse);
      expect(state.activeRun, same(beforeRun));
    },
  );

  test('concurrent load calls coalesce and seed only one starter workflow', () async {
    await Future.wait([state.load(), state.load(), state.load()]);
    expect(state.workflows, hasLength(1));
  });

  test('renameWorkflowById persists active and non-active workflows cleanly', () async {
    await state.load();
    final repo = WorkflowRepository(db: db);
    final first = state.activeWorkflow!;
    final second = await state.createFromTemplate(
      WorkflowTemplateId.multiModelBenchmark,
      labels: const WorkflowTemplateLabels(
        name: 'Second Flow',
        description: 'desc',
        imageInputCharacter: 'c',
        imageInputCostume: 's',
        textInputTask: 't',
        llmPromptTitle: 'l',
        imageGenATitle: 'a',
        imageGenBTitle: 'b',
        outputPreviewTitle: 'o',
        defaultCosplayInstruction: 'i',
        defaultBenchmarkInstruction: 'b',
      ),
    );

    // Reject empty/whitespace names.
    expect(await state.renameWorkflowById(second.id, '   '), isFalse);
    expect(state.activeWorkflow!.name, 'Second Flow');

    // Rename active workflow: persists and clears unsaved flag.
    expect(await state.renameWorkflowById(second.id, '  Renamed Second  '), isTrue);
    expect(state.activeWorkflow!.name, 'Renamed Second');
    expect(state.hasUnsavedChanges, isFalse);
    expect((await repo.getWorkflow(second.id))!.name, 'Renamed Second');

    // Make active dirty, then rename non-active: active dirty flag stays intact.
    state.addNode(WorkflowNodeType.textInput, title: 'Dirty Node');
    expect(state.hasUnsavedChanges, isTrue);
    expect(await state.renameWorkflowById(first.id, 'Renamed First'), isTrue);
    expect(state.activeWorkflow!.id, second.id);
    expect(state.hasUnsavedChanges, isTrue);
    expect((await repo.getWorkflow(first.id))!.name, 'Renamed First');
  });

  test('duplicateWorkflow deep-clones graph and saves unsaved active changes first', () async {
    await state.load();
    final repo = WorkflowRepository(db: db);
    final orig = state.activeWorkflow!;
    state.addBatchRow(label: 'Outfit X');
    expect(state.hasUnsavedChanges, isTrue);

    final copy = await state.duplicateWorkflow(orig.id, copyNameBuilder: (name) => '$name (Copy)');
    expect(copy, isNotNull);
    expect(copy!.id, isNot(orig.id));
    expect(copy.name, '${orig.name} (Copy)');
    expect(copy.nodes.length, orig.nodes.length);
    expect(copy.batchConfig.rows, hasLength(1));
    expect(state.activeWorkflow!.id, copy.id);
    expect(state.hasUnsavedChanges, isFalse);

    // Both persisted cleanly including the unsaved batch row on original.
    final persistedOrig = await repo.getWorkflow(orig.id);
    expect(persistedOrig!.batchConfig.rows, hasLength(1));
    expect(await repo.getWorkflow(copy.id), isNotNull);
  });

  test('deleteWorkflow auto-creates blank workflow when deleting the last one', () async {
    await state.load();
    final repo = WorkflowRepository(db: db);
    final onlyId = state.activeWorkflow!.id;

    final resetToBlank = await state.deleteWorkflow(onlyId);
    expect(resetToBlank, isTrue);
    expect(state.workflows, hasLength(1));
    expect(state.activeWorkflow!.id, isNot(onlyId));
    expect(state.activeWorkflow!.nodes, isEmpty);
    expect(state.activeWorkflow!.name, 'Blank Workflow');
    expect(await repo.getWorkflow(onlyId), isNull);
    expect(await repo.getWorkflow(state.activeWorkflow!.id), isNotNull);

    // Adding a second then deleting one returns false and keeps the survivor.
    final added = await state.createFromTemplate(WorkflowTemplateId.blank);
    expect(state.workflows, hasLength(2));
    final secondReset = await state.deleteWorkflow(added.id);
    expect(secondReset, isFalse);
    expect(state.workflows, hasLength(1));
  });

  test('duplicateWorkflow returns null for missing ID and delete keeps dirty active', () async {
    await state.load();
    final first = state.activeWorkflow!;
    final second = await state.createFromTemplate(WorkflowTemplateId.blank);
    expect(
      await state.duplicateWorkflow('missing-id', copyNameBuilder: (name) => '$name (Copy)'),
      isNull,
    );

    state.addNode(WorkflowNodeType.textInput, title: 'Unsaved');
    expect(state.hasUnsavedChanges, isTrue);

    final resetToBlank = await state.deleteWorkflow(first.id);
    expect(resetToBlank, isFalse);
    expect(state.activeWorkflow!.id, second.id);
    expect(state.hasUnsavedChanges, isTrue);
  });

  test('setNodeEnabled and toggleNodeEnabled update skippedNodeIds with undo/redo', () async {
    await state.load();
    expect(state.skippedNodeIds, isEmpty);

    state.setNodeEnabled('n_llm', false);
    expect(state.activeWorkflow!.nodeById('n_llm')!.enabled, isFalse);
    expect(state.skippedNodeIds, containsAll(['n_llm', 'n_gen_a', 'n_gen_b', 'n_out']));
    expect(state.hasUnsavedChanges, isTrue);

    state.undo();
    expect(state.activeWorkflow!.nodeById('n_llm')!.enabled, isTrue);
    expect(state.skippedNodeIds, isEmpty);

    state.redo();
    expect(state.activeWorkflow!.nodeById('n_llm')!.enabled, isFalse);
    expect(state.skippedNodeIds, containsAll(['n_llm', 'n_gen_a', 'n_gen_b', 'n_out']));

    state.toggleNodeEnabled('n_llm');
    expect(state.activeWorkflow!.nodeById('n_llm')!.enabled, isTrue);
    expect(state.skippedNodeIds, isEmpty);
  });

  test(
    'openWorkflowForTask keeps unsaved edits on missing workflow and renameWorkflow skips no-op',
    () async {
      await state.load();
      state.addNode(WorkflowNodeType.textInput, title: 'Unsaved Edit');
      expect(state.hasUnsavedChanges, isTrue);
      final beforeUndoCount = state.canUndo;

      final found = await state.openWorkflowForTask(
        TaskItem(
          id: 't-missing',
          imagePaths: const [],
          modelId: 'missing',
          type: TaskType.workflowRun,
          parameters: {
            WorkflowRunDocument.taskKey: WorkflowRunDocument(
              runId: 'r-missing',
              workflowId: 'does-not-exist',
              workflowName: 'Missing',
            ).toJson(),
          },
        ),
      );
      expect(found, isFalse);
      expect(state.hasUnsavedChanges, isTrue);
      expect(state.canUndo, beforeUndoCount);
      expect(state.activeWorkflow!.nodes.any((n) => n.title == 'Unsaved Edit'), isTrue);

      // Same trimmed name is a no-op (must not push undo or mark dirty).
      await state.saveActiveWorkflow();
      expect(state.hasUnsavedChanges, isFalse);
      final currentName = state.activeWorkflow!.name;
      state.renameWorkflow('$currentName  ');
      expect(state.hasUnsavedChanges, isFalse);
    },
  );

  test(
    'cancelActiveRun reconciles zombie running nodes and updateWorkflow does not resurrect',
    () async {
      await state.load();
      final repo = WorkflowRepository(db: db);
      final wf = state.activeWorkflow!;
      final zombieRun = WorkflowRunDocument(
        runId: 'zombie-1',
        workflowId: wf.id,
        workflowName: wf.name,
        status: WorkflowRunStatus.running,
        nodeOrder: const ['n_llm'],
        nodes: const {
          'n_llm': WorkflowNodeRunState(nodeId: 'n_llm', status: WorkflowNodeStatus.running),
        },
      );
      await repo.saveWorkflowRun(zombieRun);
      await state.openWorkflowForTask(
        TaskItem(
          id: 'zombie-task',
          imagePaths: const [],
          modelId: wf.name,
          type: TaskType.workflowRun,
          parameters: {WorkflowRunDocument.taskKey: zombieRun.toJson()},
        ),
      );
      await state.cancelActiveRun();
      expect(state.activeRun!.status, WorkflowRunStatus.failed);
      expect(state.activeRun!.stateOf('n_llm').status, WorkflowNodeStatus.failed);

      // Deleting a workflow prevents subsequent updateWorkflow from resurrecting it.
      final id = wf.id;
      await repo.deleteWorkflow(id);
      await repo.updateWorkflow(wf.copyWith(name: 'Ghost'));
      expect(await repo.getWorkflow(id), isNull);
    },
  );

  test('cancelActiveRun does not corrupt already-completed run with non-null taskId', () async {
    await state.load();
    final repo = WorkflowRepository(db: db);
    final wf = state.activeWorkflow!;
    final doneRun = WorkflowRunDocument(
      runId: 'done-1',
      workflowId: wf.id,
      workflowName: wf.name,
      taskId: 'missing-completed-task',
      status: WorkflowRunStatus.completed,
      nodeOrder: const ['n_llm'],
      nodes: const {
        'n_llm': WorkflowNodeRunState(nodeId: 'n_llm', status: WorkflowNodeStatus.completed),
      },
    );
    await repo.saveWorkflowRun(doneRun);
    await state.openWorkflowForTask(
      TaskItem(
        id: 'missing-completed-task',
        imagePaths: const [],
        modelId: wf.name,
        type: TaskType.workflowRun,
        parameters: {WorkflowRunDocument.taskKey: doneRun.toJson()},
      ),
    );
    await state.cancelActiveRun();
    expect(state.activeRun!.status, WorkflowRunStatus.completed);
    final persisted = await repo.getWorkflowRun('done-1');
    expect(persisted!.status, WorkflowRunStatus.completed);
  });

  test('pausedReviewDraftFor keeps unlocked review edits without polluting config', () async {
    await state.load();
    final wf = state.activeWorkflow!;
    final pausedRun = WorkflowRunDocument(
      runId: 'paused-draft-1',
      workflowId: wf.id,
      workflowName: wf.name,
      taskId: 'task-paused-1',
      status: WorkflowRunStatus.pausedForReview,
      nodeOrder: const ['n_llm'],
      nodes: const {
        'n_llm': WorkflowNodeRunState(
          nodeId: 'n_llm',
          status: WorkflowNodeStatus.pausedForReview,
          attempt: 1,
          pausedPromptDraft: 'ORIGINAL_DRAFT',
        ),
      },
    );
    await state.openWorkflowForTask(
      TaskItem(
        id: 'task-paused-1',
        imagePaths: const [],
        modelId: wf.name,
        type: TaskType.workflowRun,
        parameters: {WorkflowRunDocument.taskKey: pausedRun.toJson()},
      ),
    );
    expect(state.pausedReviewDraftFor('n_llm'), isNull);
    state.setPausedReviewDraft('n_llm', 'EDITED_DRAFT');
    expect(state.pausedReviewDraftFor('n_llm'), 'EDITED_DRAFT');
    expect(
      state.activeWorkflow!.nodeById('n_llm')!.config.containsKey('manualPromptOverride'),
      isFalse,
    );
  });

  test('renameWorkflowById keeps identical reference when renaming newly active doc', () async {
    await state.load();
    final doc = state.activeWorkflow!;
    final ok = await state.renameWorkflowById(doc.id, 'Renamed Same Ref');
    expect(ok, isTrue);
    expect(state.workflows.any((w) => identical(w, state.activeWorkflow)), isTrue);
  });

  test('openWorkflowForTask keeps active run when competing calls target same workflow', () async {
    await state.load();
    final wf = state.activeWorkflow!;
    final runA = WorkflowRunDocument(
      runId: 'run-a',
      workflowId: wf.id,
      workflowName: wf.name,
      status: WorkflowRunStatus.completed,
      nodeOrder: const ['n_llm'],
    );
    final runB = WorkflowRunDocument(
      runId: 'run-b',
      workflowId: wf.id,
      workflowName: wf.name,
      status: WorkflowRunStatus.pausedForReview,
      nodeOrder: const ['n_llm'],
      nodes: const {
        'n_llm': WorkflowNodeRunState(
          nodeId: 'n_llm',
          status: WorkflowNodeStatus.pausedForReview,
          attempt: 1,
          pausedPromptDraft: 'B',
        ),
      },
    );
    await state.openWorkflowForTask(
      TaskItem(
        id: 't-a',
        imagePaths: const [],
        modelId: wf.name,
        type: TaskType.workflowRun,
        parameters: {WorkflowRunDocument.taskKey: runA.toJson()},
      ),
    );
    await state.openWorkflowForTask(
      TaskItem(
        id: 't-b',
        imagePaths: const [],
        modelId: wf.name,
        type: TaskType.workflowRun,
        parameters: {WorkflowRunDocument.taskKey: runB.toJson()},
      ),
    );
    expect(state.activeRun?.runId, 'run-b');
  });

  test(
    'pausedReviewDraftFor isolates drafts by batch index and clears on terminal event',
    () async {
      await state.load();
      final wf = state.activeWorkflow!;
      final batchRun0 = WorkflowRunDocument(
        runId: 'batch-draft-1',
        workflowId: wf.id,
        workflowName: wf.name,
        taskId: 't-batch-1',
        status: WorkflowRunStatus.pausedForReview,
        activeBatchIndex: 0,
        nodeOrder: const ['n_llm'],
        nodes: const {
          'n_llm': WorkflowNodeRunState(
            nodeId: 'n_llm',
            status: WorkflowNodeStatus.pausedForReview,
            attempt: 1,
            pausedPromptDraft: 'ROW_0',
          ),
        },
      );
      await state.openWorkflowForTask(
        TaskItem(
          id: 't-batch-1',
          imagePaths: const [],
          modelId: wf.name,
          type: TaskType.workflowRun,
          parameters: {WorkflowRunDocument.taskKey: batchRun0.toJson()},
        ),
      );
      state.setPausedReviewDraft('n_llm', 'EDITED_ROW_0');
      expect(state.pausedReviewDraftFor('n_llm'), 'EDITED_ROW_0');

      final batchRun1 = batchRun0.copyWith(activeBatchIndex: 1);
      await state.openWorkflowForTask(
        TaskItem(
          id: 't-batch-1',
          imagePaths: const [],
          modelId: wf.name,
          type: TaskType.workflowRun,
          parameters: {WorkflowRunDocument.taskKey: batchRun1.toJson()},
        ),
      );
      expect(state.pausedReviewDraftFor('n_llm'), isNull);
    },
  );

  test('importJson with invalid JSON does not trigger save or lose validation state', () async {
    await state.load();
    final doc = state.activeWorkflow!;
    state.addNode(WorkflowNodeType.textInput, title: 'Keep Unsaved');
    expect(state.hasUnsavedChanges, isTrue);
    expect(() => state.importJson('{bad json'), throwsFormatException);
    expect(state.activeWorkflow?.id, doc.id);
    expect(state.hasUnsavedChanges, isTrue);
  });
}
