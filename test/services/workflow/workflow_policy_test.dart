import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_edge.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_inputs.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_model_resolver.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_process_policy.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_signature.dart';

void main() {
  WorkflowNode node(String id, WorkflowNodeType type, [Map<String, dynamic> config = const {}]) =>
      WorkflowNode(id: id, type: type, title: id, x: 0, y: 0, config: config);

  test('stale DB ids fall back, local ids win, operation changes retain a compatible model', () {
    final models = [
      LLMModel(id: 1, modelId: 'a', modelName: 'A', tag: 'image'),
      LLMModel(id: 2, modelId: 'b', modelName: 'B', tag: 'image'),
    ];
    final process = node('p', WorkflowNodeType.imageProcess, {
      'modelDbId': 99,
      'modelIdFallback': 'b',
      'imageSize': '4K',
    });
    expect(resolveWorkflowModel(process, models), same(models.last));
    expect(
      resolveWorkflowModel(process.withConfigPatch({'modelDbId': 1}), models),
      same(models.first),
    );
    expect(resolveWorkflowModel(process, []), isNull);
    expect(process.processImageSize, '2K');
    final patch = WorkflowProcessPolicy.operationPatch(
      process,
      WorkflowImageProcessOperation.layers,
      models,
    );
    expect(patch['modelDbId'], 2);
    expect(patch['imageSize'], '2K');
    expect(WorkflowImageProcessOperation.upscale.resolveSize('4K'), '4K');
    expect(WorkflowImageProcessOperation.upscale.resolveSize('1K'), '2K');
    String signature(WorkflowNode n) => WorkflowSignature.computeNodeSignature(
      workflow: WorkflowDocument(id: 'w', name: 'w', nodes: [n]),
      node: n,
      upstreamHashesByNodeId: const {},
    );
    expect(signature(process), signature(process.withConfigPatch({'imageSize': '2K'})));
  });

  test('ordered inputs share role numbering, snapshot paths and preview metadata', () {
    final target = node('target', WorkflowNodeType.llmPrompt);
    final doc = WorkflowDocument(
      id: 'w',
      name: 'w',
      nodes: [
        node('process', WorkflowNodeType.imageProcess),
        node('mux', WorkflowNodeType.imageMux),
        node('off', WorkflowNodeType.imageInput),
        target,
      ],
      edges: [
        for (final (id, port, order) in [
          ('process', 'images', 2),
          ('mux', 'images', 1),
          ('process', 'image', 0),
          ('off', 'image', 3),
        ])
          WorkflowEdge(
            id: 'e$order',
            sourceNodeId: id,
            sourcePortId: port,
            targetNodeId: 'target',
            targetPortId: 'images',
            order: order,
          ),
      ],
    );
    WorkflowNodeRunState result(
      String id,
      List<String> paths, [
      List<Map<String, dynamic>> items = const [],
    ]) => WorkflowNodeRunState(
      nodeId: id,
      status: WorkflowNodeStatus.cached,
      artifact: WorkflowNodeArtifact(
        kind: 'image',
        imagePaths: paths,
        items: items,
        layerSetId: id,
      ),
    );
    final run = WorkflowRunDocument(
      runId: 'r',
      workflowId: 'w',
      workflowName: 'w',
      nodes: {
        'process': result('process', ['a', 'b']),
        'mux': result(
          'mux',
          ['', 'c'],
          [
            {'role': 'empty'},
            {'role': 'costume'},
          ],
        ),
        'off': result('off', ['hidden']),
      },
    );
    final inputs = WorkflowInputs(
      doc,
      run,
      target,
      skippedIds: {'off'},
      inputSnapshots: {'c': 'copy'},
    );
    final images = inputs.images('images');
    expect(images.map((i) => i.path), ['a', 'copy', 'a', 'b']);
    expect(inputs.instructionWithRoles(images), endsWith('[2] costume'));
    expect(images[1].muxItem['role'], 'costume');
    expect(images.last.previewItem['layerSetId'], 'process');
  });
}
