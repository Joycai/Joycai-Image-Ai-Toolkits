import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_batch.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_edge.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_codec.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_signature.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_validator.dart';

void main() {
  test('Cosplay template builds valid 7-node DAG with pauseForReview enabled', () {
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      chatModels: [
        LLMModel(id: 1, modelId: 'gemini-2.5-flash', modelName: 'Gemini', tag: 'multimodal'),
      ],
      imageModels: [
        LLMModel(id: 2, modelId: 'nano-banana-3', modelName: 'NB3', tag: 'image'),
        LLMModel(id: 3, modelId: 'gpt-image-2.6', modelName: 'GPT', tag: 'image'),
      ],
    );
    final result = WorkflowValidator.validate(doc);
    expect(result.isValid, isTrue);
    expect(result.waves.length, 4);
    final llmNode = doc.nodeById('n_llm')!;
    expect(llmNode.pauseForReview, isTrue);
    expect(llmNode.modelDbId, 1);
  });

  test('validator rejects cycles and detects wouldCreateCycle', () {
    final doc = WorkflowDocument(
      id: 'cyc',
      name: 'Cycle',
      nodes: [
        WorkflowNode(
          id: 'a',
          type: WorkflowNodeType.llmPrompt,
          title: 'A',
          x: 0,
          y: 0,
          config: {'modelDbId': 1},
        ),
        WorkflowNode(
          id: 'b',
          type: WorkflowNodeType.llmPrompt,
          title: 'B',
          x: 200,
          y: 0,
          config: {'modelDbId': 1},
        ),
      ],
      edges: const [
        WorkflowEdge(
          id: 'e1',
          sourceNodeId: 'a',
          sourcePortId: 'prompt',
          targetNodeId: 'b',
          targetPortId: 'instruction',
        ),
        WorkflowEdge(
          id: 'e2',
          sourceNodeId: 'b',
          sourcePortId: 'prompt',
          targetNodeId: 'a',
          targetPortId: 'instruction',
        ),
      ],
    );
    final result = WorkflowValidator.validate(doc);
    expect(result.isValid, isFalse);
    expect(result.issues.any((i) => i.code == WorkflowValidationCode.cycleDetected), isTrue);
    expect(WorkflowValidator.wouldCreateCycle(doc, 'b', 'a'), isTrue);
  });

  test('WorkflowSignature ignores visual coordinates and propagates dirty downstream', () {
    final base = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'Img A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'Img B', tag: 'image'),
      ],
    );
    final moved = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          n.id == 'n_gen_b' ? n.copyWith(x: n.x + 100, y: n.y + 50, title: 'Renamed') : n,
      ],
    );
    final sigBase = WorkflowSignature.computeNodeSignature(
      workflow: base,
      node: base.nodeById('n_gen_b')!,
      upstreamHashesByNodeId: const {'n_llm': 'h1'},
    );
    final sigMoved = WorkflowSignature.computeNodeSignature(
      workflow: moved,
      node: moved.nodeById('n_gen_b')!,
      upstreamHashesByNodeId: const {'n_llm': 'h1'},
    );
    expect(sigBase, sigMoved);

    // Build a run where all nodes succeeded with matching signatures.
    final sigs = <String, String>{};
    final runNodes = <String, WorkflowNodeRunState>{};
    for (final id in WorkflowValidator.validate(base).topologicalOrder) {
      final node = base.nodeById(id)!;
      final sig = WorkflowSignature.computeNodeSignature(
        workflow: base,
        node: node,
        upstreamHashesByNodeId: sigs,
      );
      sigs[id] = 'hash-$id';
      runNodes[id] = WorkflowNodeRunState(
        nodeId: id,
        status: WorkflowNodeStatus.completed,
        inputSignature: sig,
        artifact: WorkflowNodeArtifact(kind: 'text', contentHash: 'hash-$id'),
      );
    }
    final lastRun = WorkflowRunDocument(
      runId: 'r1',
      workflowId: base.id,
      workflowName: base.name,
      status: WorkflowRunStatus.completed,
      nodes: runNodes,
      nodeOrder: WorkflowValidator.validate(base).topologicalOrder,
    );

    // Change only branch B params -> branch A and LLM remain clean!
    final edited = base.copyWith(
      nodes: [
        for (final n in base.nodes)
          n.id == 'n_gen_b'
              ? n.withConfigPatch({
                  'params': {'aspectRatio': '3:4'},
                })
              : n,
      ],
    );
    final dirty = WorkflowSignature.computeDirtyNodes(edited, lastRun);
    expect(dirty, containsAll(['n_gen_b', 'n_out']));
    expect(dirty, isNot(contains('n_text')));
    expect(dirty, isNot(contains('n_llm')));
    expect(dirty, isNot(contains('n_gen_a')));
  });

  test('WorkflowCodec strips local paths and secret keys on export', () {
    final doc = WorkflowDocument(
      id: 'wf-sec',
      name: 'Secret Check',
      nodes: [
        WorkflowNode(
          id: 'img1',
          type: WorkflowNodeType.imageInput,
          title: 'Portrait',
          x: 0,
          y: 0,
          config: {
            'imagePath': '/Users/alice/private/cosplay.png',
            'apiKey': 'should-never-export',
          },
        ),
        WorkflowNode(
          id: 'gen1',
          type: WorkflowNodeType.imageGenerate,
          title: 'Gen',
          x: 300,
          y: 0,
          config: {'modelDbId': 99, 'modelIdFallback': 'nano-banana-3'},
        ),
      ],
    );
    final exported = WorkflowCodec.exportSanitizedJson(doc);
    expect(exported, isNot(contains('/Users/alice/private/cosplay.png')));
    expect(exported, isNot(contains('should-never-export')));
    expect(exported, isNot(contains('"modelDbId"')));
    expect(exported, contains('cosplay.png'));

    final imported = WorkflowCodec.importSanitizedJson(
      exported,
      models: [LLMModel(id: 7, modelId: 'nano-banana-3', modelName: 'NB3', tag: 'image')],
    );
    expect(imported.id, isNot(doc.id));
    expect(imported.nodeById('img1')!.imagePath, isEmpty);
    expect(imported.nodeById('img1')!.imageFilenameHint, 'cosplay.png');
    expect(imported.nodeById('gen1')!.modelDbId, 7);
  });

  test('cosplaySynthesisAndProcess template builds valid 8-node 6-wave DAG', () {
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplaySynthesisAndProcess,
      chatModels: [LLMModel(id: 1, modelId: 'gemini-2.5-flash', modelName: 'Flash', tag: 'chat')],
      imageModels: [LLMModel(id: 2, modelId: 'gpt-image-2.6', modelName: 'GPT', tag: 'image')],
      imageProcessModels: [
        LLMModel(id: 3, modelId: 'gemini-nano-banana-3', modelName: 'NB3', tag: 'image'),
      ],
    );
    final result = WorkflowValidator.validate(doc);
    expect(result.isValid, isTrue);
    expect(doc.nodes, hasLength(8));
    expect(result.waves, hasLength(6));
    expect(doc.nodeById('n_mux')!.type, WorkflowNodeType.imageMux);
    expect(doc.nodeById('n_proc')!.type, WorkflowNodeType.imageProcess);
    expect(doc.nodeById('n_proc')!.modelDbId, 3);
  });

  test('validator checks imageProcess operation support and subject counts', () {
    final nb3Channel = LLMChannel(
      id: 10,
      displayName: 'Google',
      type: Vendors.officialGoogle,
      endpoint: 'https://generativelanguage.googleapis.com/v1beta',
      apiKey: 'test-key',
    );
    final nb3Model = LLMModel(
      id: 20,
      channelId: 10,
      modelId: 'gemini-nano-banana-3',
      modelName: 'NB3',
      tag: 'image',
    );
    final plainModel = LLMModel(
      id: 21,
      channelId: 10,
      modelId: 'gpt-image-1',
      modelName: 'GPT',
      tag: 'image',
    );

    expect(
      WorkflowValidator.supportsImageProcessOperation(
        model: nb3Model,
        channel: nb3Channel,
        operation: WorkflowImageProcessOperation.cutout,
      ),
      isTrue,
    );
    expect(
      WorkflowValidator.supportsImageProcessOperation(
        model: nb3Model,
        channel: nb3Channel,
        operation: WorkflowImageProcessOperation.segment,
      ),
      isTrue,
    );
    expect(
      WorkflowValidator.supportsImageProcessOperation(
        model: nb3Model,
        channel: nb3Channel,
        operation: WorkflowImageProcessOperation.upscale,
      ),
      isTrue,
    );
    expect(
      WorkflowValidator.supportsImageProcessOperation(
        model: plainModel,
        channel: nb3Channel,
        operation: WorkflowImageProcessOperation.segment,
      ),
      isFalse,
    );

    final badDoc = WorkflowDocument(
      id: 'bad-proc',
      name: 'Bad',
      nodes: [
        WorkflowNode(id: 'img', type: WorkflowNodeType.imageInput, title: 'Src', x: 0, y: 0),
        WorkflowNode(
          id: 'proc',
          type: WorkflowNodeType.imageProcess,
          title: 'Seg',
          x: 240,
          y: 0,
          config: const {
            'operation': 'segment',
            'modelDbId': 20,
            'modelIdFallback': 'gemini-nano-banana-3',
            'subjects': ['only-one'],
          },
        ),
      ],
      edges: const [
        WorkflowEdge(
          id: 'e1',
          sourceNodeId: 'img',
          sourcePortId: 'output',
          targetNodeId: 'proc',
          targetPortId: 'image',
        ),
      ],
    );
    final res = WorkflowValidator.validate(badDoc, models: [nb3Model], channels: [nb3Channel]);
    expect(res.issues.any((i) => i.code == WorkflowValidationCode.invalidProcessSubjects), isTrue);
  });

  test('WorkflowCodec strips local image paths in batch rows and restores imageProcess model', () {
    final doc = WorkflowDocument(
      id: 'wf-batch-sec',
      name: 'Batch Sec',
      nodes: [
        WorkflowNode(
          id: 'img1',
          type: WorkflowNodeType.imageInput,
          title: 'Costume',
          x: 0,
          y: 0,
          config: const {'imagePath': '/Users/alice/default.png'},
        ),
        WorkflowNode(
          id: 'proc1',
          type: WorkflowNodeType.imageProcess,
          title: 'Cutout',
          x: 240,
          y: 0,
          config: const {'modelDbId': 44, 'modelIdFallback': 'gemini-nano-banana-3'},
        ),
      ],
      batchConfig: WorkflowBatchConfig(
        variableNodeIds: const ['img1'],
        rows: [
          WorkflowBatchRow(
            id: 'r1',
            label: 'Row 1',
            values: const {'img1': '/Users/alice/secret-costume.png'},
          ),
        ],
      ),
    );
    final json = WorkflowCodec.exportSanitizedJson(doc);
    expect(json, isNot(contains('/Users/alice/secret-costume.png')));
    expect(json, isNot(contains('/Users/alice/default.png')));
    expect(json, isNot(contains('"modelDbId"')));

    final imported = WorkflowCodec.importSanitizedJson(
      json,
      models: [LLMModel(id: 9, modelId: 'gemini-nano-banana-3', modelName: 'NB3', tag: 'image')],
    );
    expect(imported.nodeById('proc1')!.modelDbId, 9);
    expect(imported.batchConfig.rows.single.values['img1'], isNull);
  });

  test('WorkflowCodec import strips local paths, stale modelDbId, nested list secrets, and rejects invalid graphs', () {
    const untrusted = '''
    {
      "schemaVersion": 1,
      "name": "Untrusted",
      "nodes": [
        {
          "id": "img1",
          "type": "imageInput",
          "title": "Img",
          "x": 0,
          "y": 0,
          "config": {"imagePath": "/Users/victim/.ssh/id_rsa", "extra": [{"apiKey": "sk-secret", "ok": 1}]}
        },
        {
          "id": "llm1",
          "type": "llmPrompt",
          "title": "LLM",
          "x": 200,
          "y": 0,
          "config": {"modelDbId": 1, "modelIdFallback": "missing-model"}
        }
      ],
      "edges": [],
      "batch": {
        "variableNodeIds": ["img1"],
        "rows": [{"id": "r1", "label": "R1", "values": {"img1": "/etc/passwd"}}]
      }
    }
    ''';
    final imported = WorkflowCodec.importSanitizedJson(
      untrusted,
      models: [LLMModel(id: 1, modelId: 'other-model', modelName: 'Other', tag: 'chat')],
    );
    expect(imported.nodeById('img1')!.imagePath, isEmpty);
    expect(imported.nodeById('img1')!.config['extra'], [
      {'ok': 1},
    ]);
    expect(imported.nodeById('llm1')!.modelDbId, isNull);
    expect(imported.batchConfig.rows.single.values.containsKey('img1'), isFalse);

    expect(
      () => WorkflowCodec.importSanitizedJson('{"schemaVersion": 0, "nodes": []}'),
      throwsFormatException,
    );
    expect(
      () => WorkflowCodec.importSanitizedJson(
        '{"schemaVersion": 1, "nodes": [{"id": "a", "type": "futureUnknown", "title": "X"}]}',
      ),
      throwsFormatException,
    );
    expect(
      () => WorkflowCodec.importSanitizedJson(
        '{"schemaVersion": 1, "nodes": [{"id": "dup", "type": "textInput"}, {"id": "dup", "type": "textInput"}]}',
      ),
      throwsFormatException,
    );
  });

  test(
    'WorkflowValidator detects duplicate node ids and computeModelFingerprints resolves fallback',
    () {
      final dupDoc = WorkflowDocument(
        id: 'dup-doc',
        name: 'Dup',
        nodes: [
          WorkflowNode(id: 'n1', type: WorkflowNodeType.textInput, title: 'A', x: 0, y: 0),
          WorkflowNode(id: 'n1', type: WorkflowNodeType.textInput, title: 'B', x: 100, y: 0),
        ],
      );
      final validation = WorkflowValidator.validate(dupDoc);
      expect(validation.isValid, isFalse);
      expect(
        validation.issues.any((i) => i.code == WorkflowValidationCode.duplicateNodeId),
        isTrue,
      );

      final channel = LLMChannel(
        id: 7,
        displayName: 'Google',
        type: Vendors.officialGoogle,
        endpoint: 'https://generativelanguage.googleapis.com/v1beta',
        apiKey: 'k',
      );
      final model = LLMModel(
        id: 99,
        channelId: 7,
        modelId: 'gemini-nano-banana-3',
        modelName: 'NB3',
        tag: 'image',
      );
      final wf = WorkflowDocument(
        id: 'fp-doc',
        name: 'FP',
        nodes: [
          WorkflowNode(
            id: 'p1',
            type: WorkflowNodeType.imageProcess,
            title: 'P',
            x: 0,
            y: 0,
            config: const {'modelDbId': 999, 'modelIdFallback': 'gemini-nano-banana-3'},
          ),
        ],
      );
      final fps = WorkflowSignature.computeModelFingerprints(
        workflow: wf,
        models: [model],
        channels: [channel],
      );
      expect(fps['p1'], isNotNull);
      expect(fps['p1'], startsWith('99:gemini-nano-banana-3:7:'));
    },
  );

  test(
    'computeSkippedNodeIds propagates disabled nodes and keeps outputPreview if one branch lives',
    () {
      final base = WorkflowTemplates.build(
        WorkflowTemplateId.cosplayDualSynthesis,
        chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
        imageModels: [
          LLMModel(id: 2, modelId: 'i1', modelName: 'A', tag: 'image'),
          LLMModel(id: 3, modelId: 'i2', modelName: 'B', tag: 'image'),
        ],
      );

      // Disable only gen_b -> gen_a and n_out remain active.
      final oneBranchOff = base.copyWith(
        nodes: [for (final n in base.nodes) n.id == 'n_gen_b' ? n.copyWith(enabled: false) : n],
      );
      final resOneOff = WorkflowValidator.validate(oneBranchOff);
      expect(resOneOff.isValid, isTrue);
      expect(resOneOff.skippedNodeIds, {'n_gen_b'});

      // Disable both gen_a and gen_b -> n_out is skipped too.
      final bothBranchesOff = base.copyWith(
        nodes: [
          for (final n in base.nodes)
            (n.id == 'n_gen_a' || n.id == 'n_gen_b') ? n.copyWith(enabled: false) : n,
        ],
      );
      final resBothOff = WorkflowValidator.validate(bothBranchesOff);
      expect(resBothOff.isValid, isTrue);
      expect(resBothOff.skippedNodeIds, {'n_gen_a', 'n_gen_b', 'n_out'});

      // Disable n_llm -> downstream gen_a, gen_b, n_out are all skipped.
      final llmOff = base.copyWith(
        nodes: [for (final n in base.nodes) n.id == 'n_llm' ? n.copyWith(enabled: false) : n],
      );
      final resLlmOff = WorkflowValidator.validate(llmOff);
      expect(resLlmOff.isValid, isTrue);
      expect(resLlmOff.skippedNodeIds, {'n_llm', 'n_gen_a', 'n_gen_b', 'n_out'});

      // Disable an unconfigured node (missing model) -> validation error cleared.
      final unconfigured = WorkflowDocument(
        id: 'unconf',
        name: 'Unconf',
        nodes: [
          WorkflowNode(id: 't1', type: WorkflowNodeType.textInput, title: 'T', x: 0, y: 0),
          WorkflowNode(
            id: 'g_bad',
            type: WorkflowNodeType.imageGenerate,
            title: 'Bad',
            x: 200,
            y: 0,
            enabled: false,
          ),
        ],
      );
      final resUnconf = WorkflowValidator.validate(unconfigured);
      expect(resUnconf.isValid, isTrue);
      expect(resUnconf.skippedNodeIds, {'g_bad'});

      // Disable all nodes -> allNodesDisabled error.
      final allOff = base.copyWith(nodes: [for (final n in base.nodes) n.copyWith(enabled: false)]);
      final resAllOff = WorkflowValidator.validate(allOff);
      expect(resAllOff.isValid, isFalse);
      expect(
        resAllOff.issues.any((i) => i.code == WorkflowValidationCode.allNodesDisabled),
        isTrue,
      );
    },
  );

  test('validator checks promptMerge inputs and WorkflowSignature skips disabled nodes', () {
    final emptyMerge = WorkflowDocument(
      id: 'pm-empty',
      name: 'PM',
      nodes: [
        WorkflowNode(id: 'm1', type: WorkflowNodeType.promptMerge, title: 'Merge', x: 0, y: 0),
      ],
    );
    expect(WorkflowValidator.validate(emptyMerge).isValid, isFalse);

    final fallbackMerge = WorkflowDocument(
      id: 'pm-ok',
      name: 'PM OK',
      nodes: [
        WorkflowNode(
          id: 'm1',
          type: WorkflowNodeType.promptMerge,
          title: 'Merge',
          x: 0,
          y: 0,
          config: const {'inlinePromptA': 'Subject'},
        ),
      ],
    );
    expect(WorkflowValidator.validate(fallbackMerge).isValid, isTrue);

    final base = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      chatModels: [LLMModel(id: 1, modelId: 'c1', modelName: 'Chat', tag: 'chat')],
      imageModels: [
        LLMModel(id: 2, modelId: 'i1', modelName: 'Img A', tag: 'image'),
        LLMModel(id: 3, modelId: 'i2', modelName: 'Img B', tag: 'image'),
      ],
    );
    final sigs = <String, String>{};
    final runNodes = <String, WorkflowNodeRunState>{};
    for (final id in WorkflowValidator.validate(base).topologicalOrder) {
      final node = base.nodeById(id)!;
      final sig = WorkflowSignature.computeNodeSignature(
        workflow: base,
        node: node,
        upstreamHashesByNodeId: sigs,
      );
      sigs[id] = 'hash-$id';
      runNodes[id] = WorkflowNodeRunState(
        nodeId: id,
        status: WorkflowNodeStatus.completed,
        inputSignature: sig,
        artifact: WorkflowNodeArtifact(kind: 'text', contentHash: 'hash-$id'),
      );
    }
    final lastRun = WorkflowRunDocument(
      runId: 'r_sig',
      workflowId: base.id,
      workflowName: base.name,
      status: WorkflowRunStatus.completed,
      nodes: runNodes,
      nodeOrder: WorkflowValidator.validate(base).topologicalOrder,
    );
    final branchOff = base.copyWith(
      nodes: [for (final n in base.nodes) n.id == 'n_gen_b' ? n.copyWith(enabled: false) : n],
    );
    final dirty = WorkflowSignature.computeDirtyNodes(branchOff, lastRun);
    expect(dirty, isNot(contains('n_gen_b')));
    expect(dirty, isNot(contains('n_gen_a')));
    expect(dirty, contains('n_out'));

    // Codec round-trip preserves enabled: false and promptMerge config.
    final exportDoc = WorkflowDocument(
      id: 'exp',
      name: 'Exp',
      nodes: [
        WorkflowNode(
          id: 'm1',
          type: WorkflowNodeType.promptMerge,
          title: 'Merge',
          x: 0,
          y: 0,
          enabled: false,
          config: const {'separatorMode': 'comma', 'inlinePromptA': 'A', 'inlinePromptB': 'B'},
        ),
      ],
    );
    final imported = WorkflowCodec.importSanitizedJson(
      WorkflowCodec.exportSanitizedJson(exportDoc),
    );
    expect(imported.nodeById('m1')!.enabled, isFalse);
    expect(imported.nodeById('m1')!.promptMergeSeparatorMode, WorkflowPromptMergeSeparator.comma);
    expect(imported.nodeById('m1')!.inlinePromptA, 'A');
  });

  test('computeSkippedNodeIds propagates disabled upstream into cycles via fixed-point', () {
    final cyclic = WorkflowDocument(
      id: 'cyc-skip',
      name: 'Cyclic Skip',
      nodes: [
        WorkflowNode(
          id: 'src',
          type: WorkflowNodeType.textInput,
          title: 'Src',
          x: 0,
          y: 0,
          enabled: false,
        ),
        WorkflowNode(id: 'c1', type: WorkflowNodeType.llmPrompt, title: 'C1', x: 200, y: 0),
        WorkflowNode(id: 'c2', type: WorkflowNodeType.llmPrompt, title: 'C2', x: 400, y: 0),
      ],
      edges: const [
        WorkflowEdge(
          id: 'e1',
          sourceNodeId: 'src',
          sourcePortId: 'output',
          targetNodeId: 'c1',
          targetPortId: 'instruction',
        ),
        WorkflowEdge(
          id: 'e2',
          sourceNodeId: 'c1',
          sourcePortId: 'prompt',
          targetNodeId: 'c2',
          targetPortId: 'instruction',
        ),
        WorkflowEdge(
          id: 'e3',
          sourceNodeId: 'c2',
          sourcePortId: 'prompt',
          targetNodeId: 'c1',
          targetPortId: 'instruction',
        ),
      ],
    );
    expect(WorkflowValidator.computeSkippedNodeIds(cyclic), {'src', 'c1', 'c2'});
  });

  test('WorkflowCodec throws FormatException on malformed primitive types and trims ids', () {
    expect(
      () => WorkflowCodec.importSanitizedJson('{"schemaVersion": "1", "nodes": []}'),
      throwsFormatException,
    );
    expect(
      () => WorkflowCodec.importSanitizedJson(
        '{"schemaVersion": 1, "nodes": [{"id": "n1", "type": "textInput", "x": "bad"}]}',
      ),
      throwsFormatException,
    );
    expect(
      () => WorkflowCodec.importSanitizedJson(
        '{"schemaVersion": 1, "nodes": [{"id": "n1", "type": "textInput"}], "edges": [{"id": "e1", "order": "bad"}]}',
      ),
      throwsFormatException,
    );

    final trimmed = WorkflowCodec.importSanitizedJson(
      '{"schemaVersion": 1, "nodes": [{"id": " n1 ", "type": "promptMerge", "config": {"inlinePromptA": 123}}]}',
    );
    expect(trimmed.nodes.single.id, 'n1');
    expect(trimmed.nodes.single.inlinePromptA, '');

    final trimmedGraph = WorkflowCodec.importSanitizedJson(
      '{"schemaVersion": 1, "nodes": [{"id": " n1 ", "type": "textInput"}, {"id": " n2 ", "type": "promptMerge"}], "edges": [{"id": " e1 ", "sourceNodeId": " n1 ", "sourcePortId": "output", "targetNodeId": " n2 ", "targetPortId": "promptA"}], "batch": {"variableNodeIds": [" n1 "], "rows": [{"id": "r1", "label": "Row", "values": {" n1 ": "hello"}}]}}',
    );
    expect(trimmedGraph.edges.single.sourceNodeId, 'n1');
    expect(trimmedGraph.edges.single.targetNodeId, 'n2');
    expect(trimmedGraph.batchConfig.variableNodeIds, ['n1']);
    expect(trimmedGraph.batchConfig.rows.single.values, {'n1': 'hello'});
  });

  test('WorkflowSignature trims imagePath when looking up fileFingerprints', () {
    final doc = WorkflowDocument(
      id: 'sig-trim',
      name: 'Sig Trim',
      nodes: [
        WorkflowNode(
          id: 'img',
          type: WorkflowNodeType.imageInput,
          title: 'Img',
          x: 0,
          y: 0,
          config: const {'imagePath': ' /tmp/foo.png '},
        ),
      ],
    );
    final sig1 = WorkflowSignature.computeNodeSignature(
      workflow: doc,
      node: doc.nodes.single,
      upstreamHashesByNodeId: const {},
      fileFingerprints: const {'/tmp/foo.png': 'fp-v1'},
    );
    final sig2 = WorkflowSignature.computeNodeSignature(
      workflow: doc,
      node: doc.nodes.single,
      upstreamHashesByNodeId: const {},
      fileFingerprints: const {'/tmp/foo.png': 'fp-v2'},
    );
    expect(sig1, isNot(equals(sig2)));
  });

  test('WorkflowRunDocument.outputImagePaths excludes failed node stale artifacts', () {
    final run = WorkflowRunDocument(
      runId: 'out-filter',
      workflowId: 'wf',
      workflowName: 'WF',
      nodes: {
        'ok': WorkflowNodeRunState(
          nodeId: 'ok',
          status: WorkflowNodeStatus.completed,
          artifact: WorkflowNodeArtifact(kind: 'image', imagePaths: const ['/ok.png']),
        ),
        'bad': WorkflowNodeRunState(
          nodeId: 'bad',
          status: WorkflowNodeStatus.failed,
          artifact: WorkflowNodeArtifact(kind: 'image', imagePaths: const ['/stale.png']),
        ),
      },
    );
    expect(run.outputImagePaths, ['/ok.png']);
  });
}
