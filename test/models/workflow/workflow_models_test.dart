import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_batch.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_edge.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';

void main() {
  test('port compatibility permits same type and image -> imageList only', () {
    expect(isWorkflowPortCompatible(WorkflowPortType.image, WorkflowPortType.image), isTrue);
    expect(isWorkflowPortCompatible(WorkflowPortType.image, WorkflowPortType.imageList), isTrue);
    expect(isWorkflowPortCompatible(WorkflowPortType.text, WorkflowPortType.text), isTrue);
    expect(isWorkflowPortCompatible(WorkflowPortType.text, WorkflowPortType.image), isFalse);
    expect(isWorkflowPortCompatible(WorkflowPortType.image, WorkflowPortType.text), isFalse);
    expect(isWorkflowPortCompatible(WorkflowPortType.video, WorkflowPortType.image), isFalse);
    expect(isWorkflowPortCompatible(WorkflowPortType.audio, WorkflowPortType.video), isFalse);
  });

  test('LlmPromptNode defaults pauseForReview to true', () {
    final node = WorkflowNode(
      id: 'n1',
      type: WorkflowNodeType.llmPrompt,
      title: 'Prompt Gen',
      x: 10,
      y: 20,
    );
    expect(node.pauseForReview, isTrue);
    expect(node.llmMode, 'agent');
    expect(node.useKnowledgeBase, isFalse);
  });

  test('WorkflowDocument round-trips JSON and SQLite row immutably', () {
    final doc = WorkflowDocument(
      id: 'wf-1',
      name: 'Cosplay Flow',
      description: 'Test',
      sortOrder: 3,
      nodes: [
        WorkflowNode(
          id: 'n1',
          type: WorkflowNodeType.imageInput,
          title: 'Image 1',
          x: 40,
          y: 60,
          config: {'roleLabel': 'character', 'imagePath': '/tmp/a.png'},
        ),
        WorkflowNode(
          id: 'n2',
          type: WorkflowNodeType.textInput,
          title: 'Prompt',
          x: 40,
          y: 200,
          config: {'text': 'Blend cleanly'},
        ),
      ],
      edges: const [
        WorkflowEdge(
          id: 'e1',
          sourceNodeId: 'n1',
          sourcePortId: 'output',
          targetNodeId: 'n2',
          targetPortId: 'output',
          order: 0,
        ),
      ],
      viewport: const WorkflowViewport(offsetX: 12, offsetY: -8, scale: 0.9),
    );

    final fromJson = WorkflowDocument.fromJson(doc.toJson());
    expect(fromJson.id, 'wf-1');
    expect(fromJson.nodes.length, 2);
    expect(fromJson.edges.single, doc.edges.single);
    expect(fromJson.viewport.scale, 0.9);
    expect(() => fromJson.nodes.add(doc.nodes.first), throwsUnsupportedError);

    final fromRow = WorkflowDocument.fromRow(doc.toRow());
    expect(fromRow.name, 'Cosplay Flow');
    expect(fromRow.sortOrder, 3);
    expect(fromRow.nodes.first.roleLabel, 'character');
  });

  test('WorkflowRunDocument tracks derived progress and paused/failed nodes', () {
    final run = WorkflowRunDocument(
      runId: 'r1',
      workflowId: 'wf-1',
      workflowName: 'Cosplay',
      status: WorkflowRunStatus.pausedForReview,
      nodeOrder: const ['a', 'b', 'c'],
      nodes: {
        'a': const WorkflowNodeRunState(nodeId: 'a', status: WorkflowNodeStatus.completed),
        'b': const WorkflowNodeRunState(
          nodeId: 'b',
          status: WorkflowNodeStatus.pausedForReview,
          pausedPromptDraft: 'Draft prompt',
        ),
        'c': const WorkflowNodeRunState(nodeId: 'c', status: WorkflowNodeStatus.queued),
      },
    );
    expect(run.completedCount, 1);
    expect(run.totalCount, 3);
    expect(run.progress, closeTo(1 / 3, 0.001));
    expect(run.pausedNodeIds, ['b']);
    expect(run.failedNodeIds, isEmpty);

    final decoded = WorkflowRunDocument.fromJson(run.toJson());
    expect(decoded.status, WorkflowRunStatus.pausedForReview);
    expect(decoded.stateOf('b').pausedPromptDraft, 'Draft prompt');
  });

  test('imageMux and imageProcess defaults, batch round-trip, and applyWorkflowBatchRow', () {
    final mux = WorkflowNode(
      id: 'mux1',
      type: WorkflowNodeType.imageMux,
      title: 'Pack',
      x: 0,
      y: 0,
    );
    expect(mux.muxRoleNotes, isEmpty);
    expect(mux.inputPorts.single.id, 'images');
    expect(mux.outputPorts.single.id, 'images');

    final proc = WorkflowNode(
      id: 'proc1',
      type: WorkflowNodeType.imageProcess,
      title: 'Cutout',
      x: 200,
      y: 0,
    );
    expect(proc.processOperation, WorkflowImageProcessOperation.cutout);
    expect(proc.processImageSize, '2K');
    expect(proc.outputPorts.map((p) => p.id).toList(), ['image', 'images']);

    final batch = WorkflowBatchConfig(
      variableNodeIds: const ['img2', 'txt'],
      skipPauseForReview: true,
      rows: [
        WorkflowBatchRow(
          id: 'r1',
          label: 'Costume A',
          values: const {'img2': '/tmp/a.png', 'txt': 'Bright daylight'},
        ),
        WorkflowBatchRow(id: 'r2', label: 'Costume B', enabled: false),
      ],
    );
    final doc = WorkflowDocument(
      id: 'wf-batch',
      name: 'Batch Flow',
      nodes: [
        WorkflowNode(
          id: 'img2',
          type: WorkflowNodeType.imageInput,
          title: 'Costume',
          x: 0,
          y: 0,
          config: const {'imagePath': '/tmp/default.png'},
        ),
        WorkflowNode(
          id: 'txt',
          type: WorkflowNodeType.textInput,
          title: 'Prompt',
          x: 0,
          y: 120,
          config: const {'text': 'Default'},
        ),
        WorkflowNode(id: 'llm', type: WorkflowNodeType.llmPrompt, title: 'LLM', x: 260, y: 0),
      ],
      batchConfig: batch,
    );
    final fromRow = WorkflowDocument.fromRow(doc.toRow());
    expect(fromRow.batchConfig.rows, hasLength(2));
    expect(fromRow.batchConfig.enabledRows, hasLength(1));
    expect(fromRow.batchConfig.skipPauseForReview, isTrue);

    final applied = applyWorkflowBatchRow(
      fromRow,
      fromRow.batchConfig.enabledRows.first,
      skipPauseForReview: true,
    );
    expect(applied.nodeById('img2')!.imagePath, '/tmp/a.png');
    expect(applied.nodeById('txt')!.text, 'Bright daylight');
    expect(applied.nodeById('llm')!.pauseForReview, isFalse);

    final batchRun = WorkflowRunDocument(
      runId: 'br1',
      workflowId: 'wf-batch',
      workflowName: 'Batch Flow',
      status: WorkflowRunStatus.running,
      activeBatchIndex: 1,
      batchItems: [
        WorkflowBatchItemRun(
          rowId: 'r1',
          label: 'Costume A',
          status: WorkflowRunStatus.completed,
          outputImagePaths: const ['/tmp/out1.png'],
        ),
        WorkflowBatchItemRun(rowId: 'r2', label: 'Costume B', status: WorkflowRunStatus.running),
      ],
    );
    expect(batchRun.isBatchRun, isTrue);
    expect(batchRun.completedBatchCount, 1);
    expect(batchRun.outputImagePaths, ['/tmp/out1.png']);
    final roundTripRun = WorkflowRunDocument.fromJson(batchRun.toJson());
    expect(roundTripRun.batchItems, hasLength(2));
    expect(roundTripRun.activeBatchIndex, 1);
  });

  test('WorkflowNode.enabled defaults to true and round-trips JSON backward-compatibly', () {
    final defaultNode = WorkflowNode(
      id: 'n_en',
      type: WorkflowNodeType.textInput,
      title: 'Text',
      x: 0,
      y: 0,
    );
    expect(defaultNode.enabled, isTrue);

    final disabled = defaultNode.copyWith(enabled: false);
    expect(disabled.enabled, isFalse);
    final decoded = WorkflowNode.fromJson(disabled.toJson());
    expect(decoded.enabled, isFalse);

    // Legacy JSON without "enabled" key must default to true.
    final legacy = WorkflowNode.fromJson({
      'id': 'legacy',
      'type': 'textInput',
      'title': 'Legacy',
      'x': 0,
      'y': 0,
      'config': {},
    });
    expect(legacy.enabled, isTrue);
  });

  test('promptMerge ports, separator presets, and mergePromptTexts helper', () {
    final merge = WorkflowNode(
      id: 'm1',
      type: WorkflowNodeType.promptMerge,
      title: 'Merge',
      x: 0,
      y: 0,
    );
    expect(merge.inputPorts.map((p) => p.id).toList(), ['promptA', 'promptB']);
    expect(merge.outputPorts.map((p) => p.id).toList(), ['prompt']);
    expect(merge.promptMergeSeparatorMode, WorkflowPromptMergeSeparator.doubleNewline);
    expect(merge.promptMergeResolvedSeparator, '\n\n');

    final custom = merge.withConfigPatch({'separatorMode': 'custom', 'customSeparator': ' | '});
    expect(custom.promptMergeResolvedSeparator, ' | ');

    expect(WorkflowNode.mergePromptTexts('  A  ', '  B  ', ', '), 'A, B');
    expect(WorkflowNode.mergePromptTexts('  A  ', '   ', ', '), 'A');
    expect(WorkflowNode.mergePromptTexts('', '  B  ', ', '), 'B');
    expect(WorkflowNode.mergePromptTexts('  ', '  ', ', '), '');
  });

  test('WorkflowRunDocument progress excludes skipped nodes and treats skipped as terminal', () {
    const skippedState = WorkflowNodeRunState(nodeId: 'c', status: WorkflowNodeStatus.skipped);
    expect(skippedState.isTerminal, isTrue);
    expect(skippedState.succeeded, isFalse);

    final run = WorkflowRunDocument(
      runId: 'r_skip',
      workflowId: 'wf-1',
      workflowName: 'Skip',
      status: WorkflowRunStatus.completed,
      nodeOrder: const ['a', 'b', 'c'],
      nodes: const {
        'a': WorkflowNodeRunState(nodeId: 'a', status: WorkflowNodeStatus.completed),
        'b': WorkflowNodeRunState(nodeId: 'b', status: WorkflowNodeStatus.completed),
        'c': skippedState,
      },
    );
    expect(run.skippedCount, 1);
    expect(run.totalCount, 2);
    expect(run.completedCount, 2);
    expect(run.progress, closeTo(1.0, 0.001));
  });
}
