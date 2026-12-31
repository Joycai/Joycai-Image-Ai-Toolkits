import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_batch.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_node_runner.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

class _FakeWorkflowRunner extends WorkflowNodeRunner {
  _FakeWorkflowRunner({required this.tempDir, this.failNodeIds = const {}, super.database});

  final Directory tempDir;
  final Set<String> failNodeIds;
  final List<String> llmCalls = [];
  final List<String> imageCalls = [];
  final List<String> processCalls = [];
  final List<String> receivedPrompts = [];
  final List<String> receivedInstructions = [];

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
}
