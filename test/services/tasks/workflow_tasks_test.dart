import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_batch.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_edge.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/recovery/cancellation_journal.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_node_runner.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';
import 'package:joycai_image_ai_toolkits/state/workflow_state.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';
import '../../support/private_data_dir.dart';

class _FakeWorkflowRunner extends WorkflowNodeRunner {
  _FakeWorkflowRunner({required this.tempDir, this.failNodeIds = const {}, super.database});

  final Directory tempDir;
  final Set<String> failNodeIds;
  final List<String> llmCalls = [];
  final List<String> imageCalls = [];
  final List<String> processCalls = [];
  final List<String> receivedPrompts = [];
  final List<String> receivedInstructions = [];
  final List<List<String>> receivedImagePaths = [];

  @override
  Future<WorkflowLlmResult> runLlmPromptNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String instruction,
    required List<String> imagePaths,
    required bool Function() isCancelled,
    required void Function(String chunk) onTextChunk,
    required void Function(String message) onLog,
  }) async {
    llmCalls.add(node.id);
    receivedInstructions.add(instruction);
    receivedImagePaths.add(List<String>.of(imagePaths));
    if (failNodeIds.contains(node.id)) {
      throw StateError('Simulated LLM error');
    }
    const text = 'Synthesized cosplay prompt';
    onTextChunk(text);
    return const WorkflowLlmResult(text: text, modelLabel: 'Fake LLM');
  }

  @override
  Future<WorkflowImageResult> runImageProcessNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String sourceImagePath,
    required String instruction,
    required String? outputDirectory,
    required bool Function() isCancelled,
    required void Function(File file) onImageSaved,
    required void Function(String message) onLog,
  }) async {
    processCalls.add('$runId:${node.id}');
    if (failNodeIds.contains(node.id)) {
      throw StateError('Simulated process error');
    }
    final f1 = File(p.join(tempDir.path, '${node.id}_${processCalls.length}_0.png'));
    final f2 = File(p.join(tempDir.path, '${node.id}_${processCalls.length}_1.png'));
    await f1.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);
    await f2.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 11]);
    onImageSaved(f1);
    return WorkflowImageResult(
      imagePaths: [f1.path, f2.path],
      modelLabel: 'Fake Process',
      layerSetId: 'layer-set-1',
      itemLabels: const ['background', 'character'],
    );
  }

  @override
  Future<WorkflowImageResult> runImageGenerateNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String prompt,
    required List<String> referencePaths,
    required String? outputDirectory,
    required bool Function() isCancelled,
    required void Function(File file) onImageSaved,
    required void Function(String message) onLog,
  }) async {
    imageCalls.add(node.id);
    receivedPrompts.add(prompt);
    if (failNodeIds.contains(node.id)) {
      throw StateError('Simulated image error for ${node.id}');
    }
    final file = File(p.join(tempDir.path, '${node.id}_$attempt.png'));
    await file.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);
    onImageSaved(file);
    return WorkflowImageResult(imagePaths: [file.path], modelLabel: 'Fake ${node.id}');
  }
}

Future<void> _waitUntil(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('Condition not met within $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 15));
  }
}

void main() {
  usePrivateDataDir('joycai_workflow_tasks_test');
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;
  late DatabaseService db;
  late File img1;
  late File img2;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('joycai_wf_tasks_');
    img1 = File(p.join(tempDir.path, 'char.png'));
    img2 = File(p.join(tempDir.path, 'costume.png'));
    await img1.writeAsBytes([1, 2, 3, 4]);
    await img2.writeAsBytes([5, 6, 7, 8]);
    db = await openTestDatabase();
  });

  tearDown(() async {
    await closeTestDatabase(db);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'Cosplay DAG pauses for review, resumes with override, and caches on partial rerun',
    () async {
      final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
      final queue = TaskQueueService(
        database: db,
        preserveTaskInputs: false,
        workflowRunner: runner,
      );
      await queue.ready;

      final doc = WorkflowTemplates.build(
        WorkflowTemplateId.cosplayDualSynthesis,
        chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
        imageModels: [
          LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
          LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
        ],
        image1Path: img1.path,
        image2Path: img2.path,
      );
      await db.saveWorkflow(doc);

      final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
      await _waitUntil(
        () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
      );

      expect(runner.llmCalls, ['n_llm']);
      expect(runner.imageCalls, isEmpty);
      final pausedTask = queue.queue.firstWhere((t) => t.id == taskId);
      expect(pausedTask.workflowRun?.stateOf('n_llm').status, WorkflowNodeStatus.pausedForReview);

      await queue.resumePausedWorkflowNode(
        taskId: taskId,
        nodeId: 'n_llm',
        overridePrompt: 'Edited cosplay prompt',
        lockOverride: true,
      );
      await _waitUntil(
        () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.completed,
      );

      expect(runner.imageCalls.toSet(), {'n_gen_a', 'n_gen_b'});
      expect(runner.receivedPrompts, everyElement('Edited cosplay prompt'));
      final firstRun = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
      expect(firstRun.stateOf('n_out').artifact?.imagePaths.length, 2);

      // Modify only branch B params -> rerun should cache LLM and branch A!
      final edited = doc.copyWith(
        nodes: [
          for (final n in doc.nodes)
            n.id == 'n_gen_b'
                ? n.withConfigPatch({
                    'params': {'aspectRatio': '3:4'},
                  })
                : n,
        ],
      );
      runner.llmCalls.clear();
      runner.imageCalls.clear();

      final taskId2 = await queue.submitWorkflowRun(
        workflow: edited,
        previousRun: firstRun,
        outputDirectory: tempDir.path,
      );
      await _waitUntil(
        () => queue.queue.firstWhere((t) => t.id == taskId2).status == TaskStatus.completed,
      );

      expect(runner.llmCalls, isEmpty);
      expect(runner.imageCalls, ['n_gen_b']);
      final secondRun = queue.queue.firstWhere((t) => t.id == taskId2).workflowRun!;
      expect(secondRun.stateOf('n_gen_a').status, WorkflowNodeStatus.cached);
      queue.dispose();
    },
  );

  test('branch failure isolates failed image node while sibling succeeds', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, failNodeIds: {'n_gen_b'}, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
    );
    // Disable pause for direct execution.
    final noPause = doc.copyWith(
      nodes: [
        for (final n in doc.nodes)
          n.id == 'n_llm' ? n.withConfigPatch({'pauseForReview': false}) : n,
      ],
    );
    final taskId = await queue.submitWorkflowRun(workflow: noPause, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

    final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(run.status, WorkflowRunStatus.partialFailed);
    expect(run.stateOf('n_gen_a').status, WorkflowNodeStatus.completed);
    expect(run.stateOf('n_gen_b').status, WorkflowNodeStatus.failed);
    expect(run.stateOf('n_out').artifact?.imagePaths.length, 1);
    final task = queue.queue.firstWhere((t) => t.id == taskId);
    expect(task.logs.join('\n'), contains('Workflow finished with partial failures.'));
    expect(task.logs.join('\n'), isNot(contains('Task completed successfully.')));
    queue.dispose();
  });

  test('cancelTask cancels a workflow currently paused for review', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(
      () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
    );

    await queue.cancelTask(taskId);
    final cancelledTask = queue.queue.firstWhere((t) => t.id == taskId);
    expect(cancelledTask.status, TaskStatus.cancelled);
    expect(cancelledTask.workflowRun?.status, WorkflowRunStatus.cancelled);
    expect(cancelledTask.workflowRun?.stateOf('n_llm').status, WorkflowNodeStatus.cancelled);
    final persisted = await db.getWorkflowRun(cancelledTask.workflowRun!.runId);
    expect(persisted?.status, WorkflowRunStatus.cancelled);
    queue.dispose();
  });

  test('ImageMux role notes, ImageProcess single-port output, and batch execution', () async {
    final costume2 = File(p.join(tempDir.path, 'costume2.png'));
    await costume2.writeAsBytes([9, 10, 11, 12]);
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.cosplaySynthesisAndProcess,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
      imageProcessModels: [LLMModel(id: 3, modelId: 'p1', modelName: 'Proc', tag: 'image')],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    final doc = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          if (n.id == 'n_mux')
            n.withConfigPatch({
              'roleNotes': {'e_img1_mux': 'Main face', 'e_img2_mux': 'Armor outfit'},
            })
          else if (n.id == 'n_llm')
            n.withConfigPatch({'pauseForReview': false})
          else
            n,
      ],
      batchConfig: WorkflowBatchConfig(
        variableNodeIds: const ['n_img_2'],
        skipPauseForReview: true,
        rows: [
          WorkflowBatchRow(id: 'r1', label: 'Outfit 1', values: {'n_img_2': img2.path}),
          WorkflowBatchRow(id: 'r2', label: 'Outfit 2', values: {'n_img_2': costume2.path}),
        ],
      ),
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowBatchRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

    final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(run.isBatchRun, isTrue);
    expect(run.status, WorkflowRunStatus.completed);
    expect(run.batchItems, hasLength(2));
    // Role notes from ImageMux reached LLM instruction.
    expect(runner.receivedInstructions.first, contains('Main face'));
    expect(runner.receivedInstructions.first, contains('Armor outfit'));
    // Single 'image' port on ImageProcess yielded 1 image (plus 1 from n_gen_a = 2 outputs per row).
    expect(run.batchItems[0].outputImagePaths, hasLength(2));
    expect(run.batchItems[1].outputImagePaths, hasLength(2));
    expect(runner.processCalls, hasLength(2));
    expect(run.batchItems[0].nodes['n_proc']?.artifact?.layerSetId, 'layer-set-1');
    // Unchanged character image input cached on second row.
    expect(run.batchItems[1].nodes['n_img_1']?.status, WorkflowNodeStatus.cached);
    queue.dispose();
  });

  test('forceRerunNodeIds does not cause infinite pause loop on resume', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(
      workflow: doc,
      forceRerunNodeIds: {for (final n in doc.nodes) n.id},
      outputDirectory: tempDir.path,
    );
    await _waitUntil(
      () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
    );
    expect(runner.llmCalls, hasLength(1));

    await queue.resumePausedWorkflowNode(
      taskId: taskId,
      nodeId: 'n_llm',
      overridePrompt: 'Approved once',
      lockOverride: false,
    );
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
    final finished = queue.queue.firstWhere((t) => t.id == taskId);
    expect(finished.status, TaskStatus.completed);
    expect(runner.llmCalls, hasLength(1));
    expect(finished.workflowRun?.stateOf('n_llm').artifact?.text, 'Approved once');
    queue.dispose();
  });

  test('cleanupStuckTasks marks interrupted processing workflow_runs as failed', () async {
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    await db.saveWorkflow(doc);
    final run = WorkflowRunDocument(
      runId: 'stuck-run-1',
      workflowId: doc.id,
      workflowName: doc.name,
      taskId: 'stuck-task-1',
      status: WorkflowRunStatus.running,
      nodeOrder: const ['n_llm'],
      nodes: const {
        'n_llm': WorkflowNodeRunState(nodeId: 'n_llm', status: WorkflowNodeStatus.running),
      },
    );
    await db.saveWorkflowRun(run);
    await db.saveTask(
      TaskItem(
        id: 'stuck-task-1',
        imagePaths: const [],
        modelId: doc.name,
        type: TaskType.workflowRun,
        status: TaskStatus.processing,
        parameters: {WorkflowRunDocument.taskKey: run.toJson()},
      ),
    );

    await db.cleanupStuckTasks();
    final updatedRun = await db.getWorkflowRun('stuck-run-1');
    expect(updatedRun?.status, WorkflowRunStatus.failed);
    expect(updatedRun?.stateOf('n_llm').status, WorkflowNodeStatus.failed);
    expect(updatedRun?.stateOf('n_llm').errorCode, 'interrupted');
  });

  group('atomic workflow checkpoints', () {
    late _FakeWorkflowRunner runner;
    late TaskQueueService queue;
    late WorkflowDocument doc;
    late Database conn;

    late CancellationJournal journal;
    late Directory markers;

    TaskQueueService openQueue() => TaskQueueService(
      database: db,
      preserveTaskInputs: false,
      workflowRunner: runner,
      cancellationJournal: journal,
    );

    setUp(() async {
      runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
      markers = Directory(p.join(tempDir.path, 'markers'));
      journal = CancellationJournal(() async => markers);
      queue = openQueue();
      await queue.ready;
      queue.updateConcurrency(0);
      conn = await db.database;
      doc = WorkflowTemplates.build(
        WorkflowTemplateId.cosplayDualSynthesis,
        chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
        imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
        image1Path: img1.path,
        image2Path: img2.path,
      );
      await db.saveWorkflow(doc);
    });

    tearDown(() => queue.dispose());

    Future<void> reject(String status) => conn.execute(
      "CREATE TEMP TRIGGER fail_task BEFORE INSERT ON tasks WHEN NEW.status = '$status' "
      "BEGIN SELECT RAISE(ABORT, 'checkpoint rejected'); END",
    );

    Future<void> restart() async {
      queue.dispose();
      queue = openQueue();
      await queue.ready;
      await queue.resumePendingTasks();
    }

    Future<void> rejectBoth() => conn.execute(
      "CREATE TEMP TRIGGER fail_both BEFORE INSERT ON tasks WHEN NEW.status IN ('cancelled', 'failed') "
      "BEGIN SELECT RAISE(ABORT, 'no storage'); END",
    );

    void noRequests() {
      expect(runner.llmCalls, isEmpty);
      expect(runner.imageCalls, isEmpty);
      expect(runner.processCalls, isEmpty);
    }

    test(
      'two rejected saves leave a marker, replay is idempotent and can wait for storage',
      () async {
        final id = await queue.submitWorkflowRun(workflow: doc);
        final intent = CancellationIntent.fromTask(queue.queue.single);
        await rejectBoth();
        await expectLater(queue.cancelTask(id), throwsA(isA<DatabaseException>()));
        expect(await journal.contains(intent), isTrue);
        expect(queue.queue.single.status, TaskStatus.failed);
        expect((await db.getWorkflowRun(intent.runId))!.status, WorkflowRunStatus.pending);
        await restart();
        expect(queue.workflowCancellationPending(id), isTrue);
        await queue.confirmRestoredWorkflow(id);
        queue.updateConcurrency(3);
        expect(queue.queue.single.status, TaskStatus.pending);
        noRequests();
        await conn.execute('DROP TRIGGER fail_both');
        await restart();
        expect(queue.queue.single.status, TaskStatus.cancelled);
        expect((await db.getWorkflowRun(intent.runId))!.status, WorkflowRunStatus.cancelled);
        expect(await journal.contains(intent), isFalse);
        await restart();
        expect(queue.queue.single.status, TaskStatus.cancelled);
        noRequests();
      },
    );

    test('all storage unavailable holds pending work across every scheduler entry', () async {
      final id = await queue.submitWorkflowRun(workflow: doc);
      // A regular file in place of the journal directory rejects writes even as root.
      await File(markers.path).writeAsString('not a directory');
      await rejectBoth();
      await expectLater(queue.cancelTask(id), throwsA(isA<DatabaseException>()));
      await conn.execute('DROP TRIGGER fail_both');
      await restart();
      queue.updateConcurrency(3);
      expect(queue.workflowHeld(id), isTrue);
      noRequests();
      final fresh = await queue.submitWorkflowRun(workflow: doc);
      TaskItem task(String key) => queue.queue.singleWhere((t) => t.id == key);
      await _waitUntil(() => task(fresh).status == TaskStatus.awaitingRemote);
      expect(task(id).status, TaskStatus.pending);
      expect(runner.llmCalls, ['n_llm']);
      expect(runner.imageCalls, isEmpty);
      await queue.confirmRestoredWorkflow(id);
      await _waitUntil(() => task(id).status == TaskStatus.awaitingRemote);
      expect(runner.llmCalls, ['n_llm', 'n_llm']);
      expect(queue.workflowHeld(id), isFalse);
    });

    test('crash after writing an intent cancels the pending checkpoint on restart', () async {
      await queue.submitWorkflowRun(workflow: doc);
      final intent = CancellationIntent.fromTask(queue.queue.single);
      await journal.record(intent);
      await restart();
      expect(queue.queue.single.status, TaskStatus.cancelled);
      expect(await journal.contains(intent), isFalse);
      noRequests();
    });

    test('a corrupt marker and a failed confirmation both leave pending work held', () async {
      final id = await queue.submitWorkflowRun(workflow: doc);
      final intent = CancellationIntent.fromTask(queue.queue.single);
      await markers.create();
      await File(p.join(markers.path, intent.fileName)).writeAsString('{');
      await restart();
      expect(queue.workflowHeld(id), isTrue);
      await reject('pending');
      await expectLater(queue.confirmRestoredWorkflow(id), throwsA(isA<DatabaseException>()));
      queue.updateConcurrency(2);
      expect(queue.workflowHeld(id), isTrue);
      expect(queue.queue.single.status, TaskStatus.pending);
      noRequests();
    });

    test('leftover marker cannot cancel a later retry reusing the same run id', () async {
      final id = await queue.submitWorkflowRun(workflow: doc);
      final before = CancellationIntent.fromTask(queue.queue.single);
      await queue.cancelTask(id);
      expect(await journal.contains(before), isFalse);
      await journal.record(before);
      await restart();
      expect(queue.queue.single.status, TaskStatus.cancelled);
      expect(await journal.contains(before), isFalse);
      queue.updateConcurrency(0);
      await queue.retryTask(id);
      final after = CancellationIntent.fromTask(queue.queue.single);
      expect(after.runId, before.runId);
      expect(after.attempt, isNot(before.attempt));
      await journal.record(before);
      await restart();
      expect(queue.workflowHeld(id), isTrue);
      expect(queue.queue.single.status, TaskStatus.pending);
      noRequests();
    });

    test('bulk cancellation reports only failures and settles remaining tasks', () async {
      final first = await queue.submitWorkflowRun(workflow: doc);
      final second = await queue.submitWorkflowRun(workflow: doc);
      await conn.execute(
        "CREATE TEMP TRIGGER fail_first BEFORE INSERT ON tasks WHEN NEW.status = 'cancelled' AND NEW.id = '$first' "
        "BEGIN SELECT RAISE(ABORT, 'checkpoint rejected'); END",
      );
      expect(await queue.cancelTasks([first, second]), [first]);
      expect(queue.queue.first.status, TaskStatus.failed);
      expect(queue.queue.last.status, TaskStatus.cancelled);
      await restart();
      noRequests();
    });

    test('rejected submission leaves neither an orphan run nor a queued task', () async {
      await reject('pending');
      await expectLater(queue.submitWorkflowRun(workflow: doc), throwsA(isA<DatabaseException>()));
      expect(await db.getWorkflowRuns(doc.id), isEmpty);
      expect(queue.queue, isEmpty);
    });

    test('failed cancellation rolls back both copies and blocks replay', () async {
      final id = await queue.submitWorkflowRun(workflow: doc);
      final run = queue.queue.single.workflowRun!;
      final events = <TaskEvent>[];
      final subscription = queue.subscribeToTask(id).listen(events.add);
      await reject('cancelled');
      await expectLater(queue.cancelTask(id), throwsA(isA<DatabaseException>()));
      await subscription.cancel();
      expect(events.map((event) => event.data), isNot(contains(TaskStatus.cancelled)));
      expect(queue.queue.single.status, TaskStatus.failed);
      expect((await db.getWorkflowRun(run.runId))!.status, WorkflowRunStatus.failed);
      await restart();
      expect(queue.queue.single.status, TaskStatus.failed);
      expect(queue.queue.single.workflowRun!.status, WorkflowRunStatus.failed);
      expect(runner.llmCalls, isEmpty);
    });

    test(
      'a cancelled review cannot be approved while its cancellation is awaiting storage',
      () async {
        final id = await queue.submitWorkflowRun(workflow: doc);
        queue.updateConcurrency(1);
        await _waitUntil(() => queue.queue.single.status == TaskStatus.awaitingRemote);
        final intent = CancellationIntent.fromTask(queue.queue.single);
        await rejectBoth();
        await expectLater(queue.cancelTask(id), throwsA(isA<DatabaseException>()));
        expect(await journal.contains(intent), isTrue);
        await restart();
        expect(queue.queue.single.status, TaskStatus.awaitingRemote);
        expect(queue.workflowCancellationPending(id), isTrue);
        await expectLater(
          queue.resumePausedWorkflowNode(taskId: id, nodeId: 'n_llm'),
          throwsStateError,
        );
        expect(queue.queue.single.workflowRun!.pausedNodeIds, contains('n_llm'));
        expect(runner.llmCalls, ['n_llm']);
        expect(runner.imageCalls, isEmpty);
        await conn.execute('DROP TRIGGER fail_both');
        await queue.cancelTask(id);
        expect(queue.queue.single.status, TaskStatus.cancelled);
        expect(queue.workflowHeld(id), isFalse);
        expect(await journal.contains(intent), isFalse);
        await restart();
        expect(queue.queue.single.status, TaskStatus.cancelled);
        expect(runner.imageCalls, isEmpty);
      },
    );

    test('rejected approval keeps the review available in memory and on disk', () async {
      final id = await queue.submitWorkflowRun(workflow: doc);
      queue.updateConcurrency(1);
      await _waitUntil(() => queue.queue.single.status == TaskStatus.awaitingRemote);
      await reject('pending');
      await expectLater(
        queue.resumePausedWorkflowNode(taskId: id, nodeId: 'n_llm'),
        throwsA(isA<DatabaseException>()),
      );
      expect(queue.queue.single.status, TaskStatus.awaitingRemote);
      expect(queue.queue.single.workflowRun!.pausedNodeIds, contains('n_llm'));
      await restart();
      expect(queue.queue.single.status, TaskStatus.awaitingRemote);
      expect(runner.imageCalls, isEmpty);
    });

    test('rejected retry keeps both cancelled snapshots intact', () async {
      final id = await queue.submitWorkflowRun(workflow: doc);
      await queue.cancelTask(id);
      final run = queue.queue.single.workflowRun!;
      await reject('pending');
      await expectLater(queue.retryTask(id), throwsA(isA<DatabaseException>()));
      expect(queue.queue.single.status, TaskStatus.cancelled);
      expect((await db.getWorkflowRun(run.runId))!.status, WorkflowRunStatus.cancelled);
      await restart();
      expect(queue.queue.single.status, TaskStatus.cancelled);
      expect(runner.llmCalls, isEmpty);
    });

    test('a failed batch review checkpoint prevents the next row from starting', () async {
      await queue.submitWorkflowBatchRun(
        workflow: doc,
        skipPauseForReview: false,
        rows: [
          WorkflowBatchRow(id: 'one', label: 'First', values: {'n_img_2': img2.path}),
          WorkflowBatchRow(id: 'two', label: 'Second', values: {'n_img_2': img1.path}),
        ],
      );
      await reject('awaitingRemote');
      queue.updateConcurrency(1);
      await _waitUntil(() => queue.queue.single.isTerminal);
      final run = queue.queue.single.workflowRun!;
      expect(run.status, WorkflowRunStatus.failed);
      expect(run.batchItems.last.startedAt, isNull);
      expect((await db.getWorkflowRun(run.runId))!.status, WorkflowRunStatus.failed);
      await restart();
      expect(queue.queue.single.status, TaskStatus.failed);
      expect(runner.llmCalls, ['n_llm']);
      expect(runner.imageCalls, isEmpty);
    });

    test('legacy pending task with cancelled run never resumes', () async {
      await queue.submitWorkflowRun(workflow: doc);
      final run = queue.queue.single.workflowRun!;
      await db.saveWorkflowRun(run.copyWith(status: WorkflowRunStatus.cancelled));
      await restart();
      expect(queue.queue.single.status, TaskStatus.cancelled);
      expect(queue.queue.single.workflowRun!.status, WorkflowRunStatus.cancelled);
      expect(runner.llmCalls, isEmpty);
    });

    test('corrupt checkpoint cannot enable replay or break queue loading', () async {
      await queue.submitWorkflowRun(workflow: doc);
      await conn.update('workflow_runs', {'run_json': '{'});
      await restart();
      expect(queue.queue.single.status, TaskStatus.failed);
      expect(runner.llmCalls, isEmpty);
    });
  });

  test('cancelTask on pending workflowRun cancels the persisted workflowRun document', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;
    queue.updateConcurrency(0);

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await queue.cancelTask(taskId);
    final cancelled = queue.queue.firstWhere((t) => t.id == taskId);
    expect(cancelled.status, TaskStatus.cancelled);
    expect(cancelled.workflowRun?.status, WorkflowRunStatus.cancelled);
    final persisted = await db.getWorkflowRun(cancelled.workflowRun!.runId);
    expect(persisted?.status, WorkflowRunStatus.cancelled);
    queue.dispose();
  });

  test('lockOverride short-circuits LLM execution without calling runner', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    final doc = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          if (n.id == 'n_llm')
            n.withConfigPatch({'lockOverride': true, 'manualPromptOverride': 'Locked prompt text'})
          else
            n,
      ],
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
    expect(runner.llmCalls, isEmpty);
    final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(run.status, WorkflowRunStatus.completed);
    expect(run.stateOf('n_llm').artifact?.text, 'Locked prompt text');
    queue.dispose();
  });

  test('llmPrompt failure marks workflow and task as failed with real error log', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, failNodeIds: {'n_llm'}, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

    final task = queue.queue.firstWhere((t) => t.id == taskId);
    final run = task.workflowRun!;
    expect(run.status, WorkflowRunStatus.failed);
    expect(task.status, TaskStatus.failed);
    expect(run.stateOf('n_llm').errorMessage, contains('Simulated LLM error'));
    expect(task.logs.join('\n'), contains('Simulated LLM error'));
    expect(task.logs, isNot(contains('Task completed successfully.')));
    queue.dispose();
  });

  test('all imageGenerate nodes failing marks workflow and task as failed', () async {
    final runner = _FakeWorkflowRunner(
      tempDir: tempDir,
      failNodeIds: {'n_gen_a', 'n_gen_b'},
      database: db,
    );
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    final noPause = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          n.id == 'n_llm' ? n.withConfigPatch({'pauseForReview': false}) : n,
      ],
    );
    await db.saveWorkflow(noPause);

    final taskId = await queue.submitWorkflowRun(workflow: noPause, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

    final task = queue.queue.firstWhere((t) => t.id == taskId);
    final run = task.workflowRun!;
    expect(run.status, WorkflowRunStatus.failed);
    expect(task.status, TaskStatus.failed);
    expect(run.stateOf('n_llm').succeeded, isTrue);
    expect(task.logs, isNot(contains('Task completed successfully.')));
    queue.dispose();
  });

  test(
    'disabling one imageGenerate branch skips it while sibling and outputPreview succeed',
    () async {
      final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
      final queue = TaskQueueService(
        database: db,
        preserveTaskInputs: false,
        workflowRunner: runner,
      );
      await queue.ready;

      final base = WorkflowTemplates.build(
        WorkflowTemplateId.multiModelBenchmark,
        chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
        imageModels: [
          LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
          LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
        ],
      );
      final doc = base.copyWith(
        nodes: [
          for (final n in base.nodes)
            if (n.id == 'n_llm')
              n.withConfigPatch({'pauseForReview': false})
            else if (n.id == 'n_gen_b')
              n.copyWith(enabled: false)
            else
              n,
        ],
      );
      await db.saveWorkflow(doc);

      final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
      await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

      final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
      expect(run.status, WorkflowRunStatus.completed);
      expect(run.stateOf('n_gen_b').status, WorkflowNodeStatus.skipped);
      expect(run.stateOf('n_gen_a').status, WorkflowNodeStatus.completed);
      expect(run.stateOf('n_out').status, WorkflowNodeStatus.completed);
      expect(run.stateOf('n_out').artifact?.imagePaths, hasLength(1));
      expect(runner.imageCalls, ['n_gen_a']);
      expect(run.progress, closeTo(1.0, 0.001));
      queue.dispose();
    },
  );

  test('disabling llmPrompt skips all downstream nodes without invoking runners', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    final doc = base.copyWith(
      nodes: [for (final n in base.nodes) n.id == 'n_llm' ? n.copyWith(enabled: false) : n],
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

    final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(run.status, WorkflowRunStatus.completed);
    expect(runner.llmCalls, isEmpty);
    expect(runner.imageCalls, isEmpty);
    expect(run.stateOf('n_img_1').status, WorkflowNodeStatus.completed);
    expect(run.stateOf('n_llm').status, WorkflowNodeStatus.skipped);
    expect(run.stateOf('n_gen_a').status, WorkflowNodeStatus.skipped);
    expect(run.stateOf('n_gen_b').status, WorkflowNodeStatus.skipped);
    expect(run.stateOf('n_out').status, WorkflowNodeStatus.skipped);
    queue.dispose();
  });

  test(
    'promptMerge deterministically combines two prompt inputs with configured separator',
    () async {
      final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
      final queue = TaskQueueService(
        database: db,
        preserveTaskInputs: false,
        workflowRunner: runner,
      );
      await queue.ready;

      final doc = WorkflowDocument(
        id: 'wf-pm',
        name: 'Prompt Merge Flow',
        nodes: [
          WorkflowNode(
            id: 't_a',
            type: WorkflowNodeType.textInput,
            title: 'A',
            x: 0,
            y: 0,
            config: const {'text': 'cinematic portrait'},
          ),
          WorkflowNode(
            id: 't_b',
            type: WorkflowNodeType.textInput,
            title: 'B',
            x: 0,
            y: 120,
            config: const {'text': 'golden hour lighting'},
          ),
          WorkflowNode(
            id: 'm1',
            type: WorkflowNodeType.promptMerge,
            title: 'Merge',
            x: 240,
            y: 60,
            config: const {'separatorMode': 'comma'},
          ),
          WorkflowNode(
            id: 'gen',
            type: WorkflowNodeType.imageGenerate,
            title: 'Gen',
            x: 480,
            y: 60,
            config: const {'modelDbId': 2, 'modelIdFallback': 'i1'},
          ),
        ],
        edges: const [
          WorkflowEdge(
            id: 'e1',
            sourceNodeId: 't_a',
            sourcePortId: 'output',
            targetNodeId: 'm1',
            targetPortId: 'promptA',
          ),
          WorkflowEdge(
            id: 'e2',
            sourceNodeId: 't_b',
            sourcePortId: 'output',
            targetNodeId: 'm1',
            targetPortId: 'promptB',
          ),
          WorkflowEdge(
            id: 'e3',
            sourceNodeId: 'm1',
            sourcePortId: 'prompt',
            targetNodeId: 'gen',
            targetPortId: 'prompt',
          ),
        ],
      );
      await db.saveWorkflow(doc);

      final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
      await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);

      final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
      expect(run.status, WorkflowRunStatus.completed);
      expect(run.stateOf('m1').artifact?.text, 'cinematic portrait, golden hour lighting');
      expect(runner.receivedPrompts, ['cinematic portrait, golden hour lighting']);
      queue.dispose();
    },
  );

  test(
    'runNodeOnly skips unrun downstream nodes and runFromNodeDownstream rejects disabled root',
    () async {
      final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
      final queue = TaskQueueService(
        database: db,
        preserveTaskInputs: false,
        workflowRunner: runner,
      );
      await queue.ready;

      final base = WorkflowTemplates.build(
        WorkflowTemplateId.multiModelBenchmark,
        chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
        imageModels: [
          LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
          LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
        ],
      );
      final noPause = base.copyWith(
        nodes: [
          for (final n in base.nodes)
            n.id == 'n_llm' ? n.withConfigPatch({'pauseForReview': false}) : n,
        ],
      );
      await db.saveWorkflow(noPause);

      final taskId = await queue.submitWorkflowRun(
        workflow: noPause,
        targetNodeIds: const {'n_llm'},
        forceRerunNodeIds: const {'n_llm'},
        outputDirectory: tempDir.path,
      );
      await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
      final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
      expect(run.status, WorkflowRunStatus.completed);
      expect(runner.llmCalls, ['n_llm']);
      expect(runner.imageCalls, isEmpty);
      expect(run.stateOf('n_gen_a').status, WorkflowNodeStatus.idle);
      expect(run.stateOf('n_gen_b').status, WorkflowNodeStatus.idle);
      expect(run.progress, closeTo(1.0, 0.001));

      final disabledB = noPause.copyWith(
        nodes: [for (final n in noPause.nodes) n.id == 'n_gen_b' ? n.copyWith(enabled: false) : n],
      );
      expect(
        () => queue.submitWorkflowRun(
          workflow: disabledB,
          targetNodeIds: const {'n_gen_b', 'n_out'},
          forceRerunNodeIds: const {'n_gen_b'},
          outputDirectory: tempDir.path,
        ),
        throwsStateError,
      );
      queue.dispose();
    },
  );

  test(
    'promptMerge cancels cleanly on upstream failure and does not resurrect hidden fallback',
    () async {
      final runner = _FakeWorkflowRunner(tempDir: tempDir, failNodeIds: {'n_llm'}, database: db);
      final queue = TaskQueueService(
        database: db,
        preserveTaskInputs: false,
        workflowRunner: runner,
      );
      await queue.ready;

      final doc = WorkflowDocument(
        id: 'wf-pm-fail',
        name: 'PM Fail',
        nodes: [
          WorkflowNode(
            id: 't1',
            type: WorkflowNodeType.textInput,
            title: 'T1',
            x: 0,
            y: 0,
            config: const {'text': 'hi'},
          ),
          WorkflowNode(
            id: 'n_llm',
            type: WorkflowNodeType.llmPrompt,
            title: 'LLM',
            x: 200,
            y: 0,
            config: const {'modelDbId': 1, 'pauseForReview': false},
          ),
          WorkflowNode(
            id: 'm1',
            type: WorkflowNodeType.promptMerge,
            title: 'Merge',
            x: 400,
            y: 0,
            config: const {'inlinePromptA': 'HIDDEN STALE FALLBACK', 'inlinePromptB': 'suffix'},
          ),
          WorkflowNode(
            id: 'gen',
            type: WorkflowNodeType.imageGenerate,
            title: 'Gen',
            x: 600,
            y: 0,
            config: const {'modelDbId': 2},
          ),
        ],
        edges: const [
          WorkflowEdge(
            id: 'e1',
            sourceNodeId: 't1',
            sourcePortId: 'output',
            targetNodeId: 'n_llm',
            targetPortId: 'instruction',
          ),
          WorkflowEdge(
            id: 'e2',
            sourceNodeId: 'n_llm',
            sourcePortId: 'prompt',
            targetNodeId: 'm1',
            targetPortId: 'promptA',
          ),
          WorkflowEdge(
            id: 'e3',
            sourceNodeId: 'm1',
            sourcePortId: 'prompt',
            targetNodeId: 'gen',
            targetPortId: 'prompt',
          ),
        ],
      );
      await db.saveWorkflow(doc);

      final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
      await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
      final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
      expect(run.status, WorkflowRunStatus.failed);
      expect(run.stateOf('m1').status, WorkflowNodeStatus.cancelled);
      expect(run.stateOf('m1').errorCode, 'upstreamFailed');
      expect(run.stateOf('gen').status, WorkflowNodeStatus.cancelled);
      expect(runner.imageCalls, isEmpty);
      queue.dispose();
    },
  );

  test(
    'batch row failure populates errorMessage and does not leak input images as outputs',
    () async {
      final runner = _FakeWorkflowRunner(tempDir: tempDir, failNodeIds: {'n_gen_a'}, database: db);
      final queue = TaskQueueService(
        database: db,
        preserveTaskInputs: false,
        workflowRunner: runner,
      );
      await queue.ready;

      final base = WorkflowTemplates.build(
        WorkflowTemplateId.cosplayDualSynthesis,
        chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
        imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
        image1Path: img1.path,
        image2Path: img2.path,
      );
      final doc = base.copyWith(
        nodes: [
          for (final n in base.nodes)
            if (n.id == 'n_llm')
              n.withConfigPatch({'pauseForReview': false})
            else if (n.id == 'n_gen_b')
              n.copyWith(enabled: false)
            else
              n,
        ],
        batchConfig: WorkflowBatchConfig(
          variableNodeIds: const ['n_img_2'],
          skipPauseForReview: true,
          rows: [
            WorkflowBatchRow(id: 'r1', label: 'Row 1', values: {'n_img_2': img2.path}),
          ],
        ),
      );
      await db.saveWorkflow(doc);

      final taskId = await queue.submitWorkflowBatchRun(
        workflow: doc,
        outputDirectory: tempDir.path,
      );
      await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
      final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
      expect(run.status, WorkflowRunStatus.failed);
      expect(run.batchItems.single.errorMessage, contains('Simulated image error'));
      expect(run.batchItems.single.outputImagePaths, isEmpty);
      expect(run.outputImagePaths, isEmpty);
      queue.dispose();
    },
  );

  test('forced rerun on previously locked llmPrompt respects pauseForReview', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
    );
    await db.saveWorkflow(doc);

    final prevRun = WorkflowRunDocument(
      runId: 'prev-locked',
      workflowId: doc.id,
      workflowName: doc.name,
      status: WorkflowRunStatus.completed,
      nodeOrder: const ['n_text', 'n_llm', 'n_gen_a', 'n_gen_b', 'n_out'],
      nodes: const {
        'n_llm': WorkflowNodeRunState(
          nodeId: 'n_llm',
          status: WorkflowNodeStatus.completed,
          manualOverrideLocked: true,
        ),
      },
    );

    final taskId = await queue.submitWorkflowRun(
      workflow: doc,
      previousRun: prevRun,
      targetNodeIds: const {'n_llm'},
      forceRerunNodeIds: const {'n_llm'},
      outputDirectory: tempDir.path,
    );
    await _waitUntil(
      () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
    );
    expect(
      queue.queue.firstWhere((t) => t.id == taskId).workflowRun?.stateOf('n_llm').status,
      WorkflowNodeStatus.pausedForReview,
    );
    await queue.cancelTask(taskId);
    queue.dispose();
  });

  test('cleanupStuckTasks preserves skipped nodes instead of marking them failed', () async {
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
    );
    await db.saveWorkflow(doc);
    final run = WorkflowRunDocument(
      runId: 'stuck-skip-run',
      workflowId: doc.id,
      workflowName: doc.name,
      taskId: 'stuck-skip-task',
      status: WorkflowRunStatus.running,
      nodeOrder: const ['n_llm', 'n_gen_b'],
      nodes: const {
        'n_llm': WorkflowNodeRunState(nodeId: 'n_llm', status: WorkflowNodeStatus.running),
        'n_gen_b': WorkflowNodeRunState(nodeId: 'n_gen_b', status: WorkflowNodeStatus.skipped),
      },
    );
    await db.saveWorkflowRun(run);
    await db.saveTask(
      TaskItem(
        id: 'stuck-skip-task',
        imagePaths: const [],
        modelId: doc.name,
        type: TaskType.workflowRun,
        status: TaskStatus.processing,
        parameters: {WorkflowRunDocument.taskKey: run.toJson()},
      ),
    );

    await db.cleanupStuckTasks();
    final updated = await db.getWorkflowRun('stuck-skip-run');
    expect(updated?.stateOf('n_llm').status, WorkflowNodeStatus.failed);
    expect(updated?.stateOf('n_gen_b').status, WorkflowNodeStatus.skipped);
  });

  test('editing imageInput roleLabel invalidates downstream llmPrompt cache', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    final doc = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          if (n.id == 'n_llm')
            n.withConfigPatch({'pauseForReview': false})
          else if (n.id == 'n_img_1')
            n.withConfigPatch({'roleLabel': 'Role Alpha'})
          else
            n,
      ],
    );
    await db.saveWorkflow(doc);

    final taskId1 = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId1).isTerminal);
    expect(runner.llmCalls, hasLength(1));
    expect(runner.receivedInstructions.last, contains('Role Alpha'));
    final firstRun = queue.queue.firstWhere((t) => t.id == taskId1).workflowRun!;

    final renamedRole = doc.copyWith(
      nodes: [
        for (final n in doc.nodes)
          if (n.id == 'n_img_1') n.withConfigPatch({'roleLabel': 'Role Beta'}) else n,
      ],
    );
    final taskId2 = await queue.submitWorkflowRun(
      workflow: renamedRole,
      previousRun: firstRun,
      outputDirectory: tempDir.path,
    );
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId2).isTerminal);
    expect(runner.llmCalls, hasLength(2));
    expect(runner.receivedInstructions.last, contains('Role Beta'));
    queue.dispose();
  });

  test('failed optional upstream image node clears artifact and is not fed downstream', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowDocument(
      id: 'wf-stale-img',
      name: 'Stale Img',
      nodes: [
        WorkflowNode(
          id: 'i1',
          type: WorkflowNodeType.imageInput,
          title: 'I1',
          x: 0,
          y: 0,
          config: {'imagePath': img1.path},
        ),
        WorkflowNode(
          id: 'proc',
          type: WorkflowNodeType.imageProcess,
          title: 'Proc',
          x: 200,
          y: 0,
          config: const {'modelDbId': 2, 'operation': 'cutout'},
        ),
        WorkflowNode(
          id: 'llm',
          type: WorkflowNodeType.llmPrompt,
          title: 'LLM',
          x: 400,
          y: 0,
          config: const {
            'modelDbId': 1,
            'pauseForReview': false,
            'inlineInstruction': 'describe image',
          },
        ),
      ],
      edges: const [
        WorkflowEdge(
          id: 'e1',
          sourceNodeId: 'i1',
          sourcePortId: 'output',
          targetNodeId: 'proc',
          targetPortId: 'image',
        ),
        WorkflowEdge(
          id: 'e2',
          sourceNodeId: 'proc',
          sourcePortId: 'image',
          targetNodeId: 'llm',
          targetPortId: 'images',
        ),
      ],
    );
    await db.saveWorkflow(doc);

    final taskId1 = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId1).isTerminal);
    final run1 = queue.queue.firstWhere((t) => t.id == taskId1).workflowRun!;
    expect(run1.stateOf('proc').succeeded, isTrue);

    final failRunner = _FakeWorkflowRunner(tempDir: tempDir, failNodeIds: {'proc'}, database: db);
    final failQueue = TaskQueueService(
      database: db,
      preserveTaskInputs: false,
      workflowRunner: failRunner,
    );
    await failQueue.ready;
    final taskId2 = await failQueue.submitWorkflowRun(
      workflow: doc,
      previousRun: run1,
      forceRerunNodeIds: const {'proc'},
      outputDirectory: tempDir.path,
    );
    await _waitUntil(() => failQueue.queue.firstWhere((t) => t.id == taskId2).isTerminal);
    final run2 = failQueue.queue.firstWhere((t) => t.id == taskId2).workflowRun!;
    expect(run2.stateOf('proc').status, WorkflowNodeStatus.failed);
    expect(run2.stateOf('proc').artifact, isNull);
    expect(failRunner.receivedImagePaths.single, isEmpty);
    final staleProcPaths = run1.stateOf('proc').artifact!.imagePaths;
    for (final stale in staleProcPaths) {
      expect(run2.outputImagePaths, isNot(contains(stale)));
    }
    queue.dispose();
    failQueue.dispose();
  });

  test('locked manualPromptOverride edits take effect on normal reruns', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
    );
    final docV1 = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          if (n.id == 'n_llm')
            n.withConfigPatch({
              'pauseForReview': false,
              'lockOverride': true,
              'manualPromptOverride': 'PROMPT_V1',
            })
          else if (n.id == 'n_gen_b')
            n.copyWith(enabled: false)
          else
            n,
      ],
    );
    await db.saveWorkflow(docV1);
    final t1 = await queue.submitWorkflowRun(workflow: docV1, outputDirectory: tempDir.path);
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == t1).isTerminal);
    expect(runner.receivedPrompts.last, 'PROMPT_V1');
    final run1 = queue.queue.firstWhere((t) => t.id == t1).workflowRun!;

    final docV2 = docV1.copyWith(
      nodes: [
        for (final n in docV1.nodes)
          if (n.id == 'n_llm') n.withConfigPatch({'manualPromptOverride': 'PROMPT_V2'}) else n,
      ],
    );
    final t2 = await queue.submitWorkflowRun(
      workflow: docV2,
      previousRun: run1,
      outputDirectory: tempDir.path,
    );
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == t2).isTerminal);
    expect(runner.receivedPrompts.last, 'PROMPT_V2');
    queue.dispose();
  });

  test('partial run cancel keeps out-of-scope idle nodes idle and retry finishes at 1.0', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(
      workflow: doc,
      targetNodeIds: const {'n_llm'},
      forceRerunNodeIds: const {'n_llm'},
      outputDirectory: tempDir.path,
    );
    await _waitUntil(
      () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
    );
    await queue.cancelTask(taskId);
    final cancelledRun = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(cancelledRun.stateOf('n_gen_a').status, WorkflowNodeStatus.idle);
    expect(cancelledRun.stateOf('n_gen_b').status, WorkflowNodeStatus.idle);
    expect(cancelledRun.stateOf('n_out').status, WorkflowNodeStatus.idle);

    await queue.retryTask(taskId);
    await _waitUntil(
      () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
    );
    final retriedRun = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(retriedRun.stateOf('n_gen_a').status, WorkflowNodeStatus.idle);
    await queue.resumePausedWorkflowNode(taskId: taskId, nodeId: 'n_llm');
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
    final completedRun = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(completedRun.status, WorkflowRunStatus.completed);
    expect(completedRun.stateOf('n_gen_a').status, WorkflowNodeStatus.idle);
    expect(completedRun.progress, closeTo(1.0, 0.001));
    queue.dispose();
  });

  test('preserveTaskInputs snapshots only existing in-scope paths', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: true, workflowRunner: runner);
    await queue.ready;

    final missingPath = p.join(tempDir.path, 'does_not_exist.png');
    final doc = WorkflowDocument(
      id: 'wf-snap',
      name: 'Snap',
      nodes: [
        WorkflowNode(
          id: 'i1',
          type: WorkflowNodeType.imageInput,
          title: 'I1',
          x: 0,
          y: 0,
          config: {'imagePath': img1.path},
        ),
        WorkflowNode(
          id: 'i_missing',
          type: WorkflowNodeType.imageInput,
          title: 'Missing',
          x: 0,
          y: 200,
          config: {'imagePath': missingPath},
        ),
      ],
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(
      workflow: doc,
      targetNodeIds: const {'i1'},
      outputDirectory: tempDir.path,
    );
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
    final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(run.status, WorkflowRunStatus.completed);
    expect(run.stateOf('i1').status, WorkflowNodeStatus.completed);
    expect(run.stateOf('i_missing').status, WorkflowNodeStatus.idle);
    queue.dispose();
  });

  test('early cancel immediately after submitWorkflowRun marks run cancelled', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowRun(workflow: doc, outputDirectory: tempDir.path);
    await queue.cancelTask(taskId);
    final task = queue.queue.firstWhere((t) => t.id == taskId);
    expect(task.status, TaskStatus.cancelled);
    expect(task.workflowRun?.status, WorkflowRunStatus.cancelled);
    final persisted = await db.getWorkflowRun(task.workflowRun!.runId);
    expect(persisted?.status, WorkflowRunStatus.cancelled);
    queue.dispose();
  });

  test('partial run resets out-of-scope failed nodes to idle and finishes at 1.0', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
    );
    final doc = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          if (n.id == 'n_llm') n.withConfigPatch({'pauseForReview': false}) else n,
      ],
    );
    await db.saveWorkflow(doc);

    final prevFailedRun = WorkflowRunDocument(
      runId: 'prev-partial-fail',
      workflowId: doc.id,
      workflowName: doc.name,
      status: WorkflowRunStatus.partialFailed,
      nodeOrder: const ['n_text', 'n_llm', 'n_gen_a', 'n_gen_b', 'n_out'],
      nodes: const {
        'n_gen_b': WorkflowNodeRunState(
          nodeId: 'n_gen_b',
          status: WorkflowNodeStatus.failed,
          errorMessage: 'STALE_429',
        ),
      },
    );
    final taskId = await queue.submitWorkflowRun(
      workflow: doc,
      previousRun: prevFailedRun,
      targetNodeIds: const {'n_llm'},
      forceRerunNodeIds: const {'n_llm'},
      outputDirectory: tempDir.path,
    );
    await _waitUntil(() => queue.queue.firstWhere((t) => t.id == taskId).isTerminal);
    final run = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(run.status, WorkflowRunStatus.completed);
    expect(run.stateOf('n_gen_b').status, WorkflowNodeStatus.idle);
    expect(run.failedNodeIds, isEmpty);
    expect(run.progress, closeTo(1.0, 0.001));
    queue.dispose();
  });

  test('batch run pause, resume, and cancel reconcile nested batchItems nodes', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image')],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    final doc = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          if (n.id == 'n_gen_b') n.copyWith(enabled: false) else n,
      ],
      batchConfig: WorkflowBatchConfig(
        variableNodeIds: const ['n_img_2'],
        skipPauseForReview: false,
        rows: [
          WorkflowBatchRow(id: 'r1', label: 'Row 1', values: {'n_img_2': img2.path}),
          WorkflowBatchRow(id: 'r2', label: 'Row 2', values: {'n_img_2': img1.path}),
        ],
      ),
    );
    await db.saveWorkflow(doc);

    final taskId = await queue.submitWorkflowBatchRun(workflow: doc, outputDirectory: tempDir.path);
    await _waitUntil(
      () => queue.queue.firstWhere((t) => t.id == taskId).status == TaskStatus.awaitingRemote,
    );
    await queue.resumePausedWorkflowNode(
      taskId: taskId,
      nodeId: 'n_llm',
      overridePrompt: 'Approved batch row 1',
    );
    await _waitUntil(() {
      final t = queue.queue.firstWhere((t) => t.id == taskId);
      return t.status == TaskStatus.awaitingRemote && t.workflowRun?.activeBatchIndex == 1;
    });
    await queue.cancelTask(taskId);
    final cancelled = queue.queue.firstWhere((t) => t.id == taskId).workflowRun!;
    expect(cancelled.status, WorkflowRunStatus.cancelled);
    expect(cancelled.batchItems[0].status, WorkflowRunStatus.completed);
    expect(cancelled.batchItems[1].status, WorkflowRunStatus.cancelled);
    expect(
      cancelled.batchItems[1].nodes.values.every(
        (n) => n.isTerminal || n.status == WorkflowNodeStatus.idle,
      ),
      isTrue,
    );
    queue.dispose();
  });

  test('unchecked batch variables stay editable but never reach snapshots or execution', () async {
    final runner = _FakeWorkflowRunner(tempDir: tempDir, database: db);
    final queue = TaskQueueService(database: db, preserveTaskInputs: false, workflowRunner: runner);
    await queue.ready;
    final state = WorkflowState(queue, database: db);
    addTearDown(() {
      state.dispose();
      queue.dispose();
    });
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
      ],
      image1Path: img1.path,
      image2Path: img2.path,
    );
    await db.saveWorkflow(doc);
    await state.load();
    final hidden = File(p.join(tempDir.path, 'hidden.png'));
    await hidden.writeAsBytes([1, 3, 5]);
    state.addBatchRow(values: {'n_img_2': hidden.path, 'n_text': 'hidden draft'});
    state.toggleBatchVariableNode('n_img_2');
    state.addBatchRow();
    final config = state.activeWorkflow!.batchConfig;
    expect(config.variableNodeIds, isEmpty);
    expect(config.resolveRows(config.rows).first.values['n_img_2'], hidden.path);
    final id = await state.runBatch(outputDirectory: tempDir.path);
    expect(id, isNotNull);
    await _waitUntil(() => queue.queue.single.isTerminal);
    expect(queue.queue.single.status, TaskStatus.completed);
    expect(queue.queue.single.parameters.toString(), isNot(contains(hidden.path)));
    expect(queue.queue.single.parameters.toString(), isNot(contains('hidden draft')));
    expect(runner.receivedImagePaths, isNotEmpty);
    for (final paths in runner.receivedImagePaths) {
      expect(paths, [img1.path, img2.path]);
    }
    state.toggleBatchVariableNode('n_img_2');
    expect(state.activeWorkflow!.batchConfig.resolveRows().first.values, {'n_img_2': hidden.path});
  });
}
