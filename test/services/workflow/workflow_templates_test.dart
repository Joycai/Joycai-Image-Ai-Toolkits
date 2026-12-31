import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';

void main() {
  final first = LLMModel(modelId: 'first', modelName: '', tag: 'image');
  final second = LLMModel(id: 2, modelId: 'second', modelName: 'Second', tag: 'image');

  test('blank workflows keep their supplied labels and independent identity', () {
    const labels = WorkflowTemplateLabels.blankFallback;
    final blank = WorkflowTemplates.build(WorkflowTemplateId.blank, labels: labels, sortOrder: 5);
    expect(blank.id, isNot(WorkflowTemplates.build(WorkflowTemplateId.blank).id));
    expect(blank.createdAt, blank.updatedAt);
    expect(blank.sortOrder, 5);
    expect(blank.name, labels.name);
    expect(blank.description, labels.description);
    expect(blank.nodes, isEmpty);
    expect(blank.edges, isEmpty);
  });

  test('benchmark keeps model order, title fallback and direct mode', () {
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.multiModelBenchmark,
      imageModels: [first, second],
    );
    expect(doc.nodes.map((n) => n.id), ['n_text', 'n_llm', 'n_gen_a', 'n_gen_b', 'n_out']);
    expect(doc.nodeById('n_llm')!.llmMode, 'direct');
    expect(doc.nodeById('n_gen_a')!.title, 'Image Gen A · first');
    expect(doc.nodeById('n_gen_a')!.config, isNot(contains('modelDbId')));
    expect(doc.nodeById('n_gen_b')!.title, 'Image Gen B · Second');
    expect(doc.nodeById('n_gen_b')!.modelDbId, 2);
    expect(doc.incomingEdges('n_out').map((e) => e.id), ['e_gen_a_out', 'e_gen_b_out']);
  });

  test('dual synthesis preserves reference order and reuses the only generator', () {
    final doc = WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      imageModels: [second],
      image1Path: 'source.png',
      image2Path: '',
    );
    expect(doc.nodeById('n_img_1')!.config['imagePath'], 'source.png');
    expect(doc.nodeById('n_img_2')!.config, isNot(contains('imagePath')));
    expect(doc.nodeById('n_llm')!.llmMode, 'agent');
    for (final id in ['n_gen_a', 'n_gen_b']) {
      expect(doc.nodeById(id)!.modelDbId, 2);
      final refs = doc.incomingEdges(id, portId: 'references');
      expect(refs.map((e) => (e.sourceNodeId, e.order)), [('n_img_1', 0), ('n_img_2', 1)]);
    }
  });

  test('process overrides and fallback survive serialization with original output first', () {
    for (final dedicated in [true, false]) {
      final doc = WorkflowTemplates.build(
        WorkflowTemplateId.cosplaySynthesisAndProcess,
        imageModels: [first],
        imageProcessModels: [if (dedicated) second],
      );
      final restored = WorkflowDocument.fromJson(jsonDecode(jsonEncode(doc.toJson())));
      expect(restored.nodeById('n_proc')!.modelIdFallback, dedicated ? 'second' : 'first');
      expect(restored.nodeById('n_proc')!.config['operation'], 'cutout');
      expect(restored.incomingEdges('n_out').map((e) => (e.sourceNodeId, e.order)), [
        ('n_gen_a', 0),
        ('n_proc', 1),
      ]);
    }
  });
}
