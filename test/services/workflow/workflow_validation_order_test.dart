import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_edge.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_validator.dart';

WorkflowNode _node(
  String id,
  WorkflowNodeType type, {
  bool enabled = true,
  Map<String, dynamic> config = const {},
}) => WorkflowNode(id: id, title: id, type: type, enabled: enabled, config: config, x: 0, y: 0);

WorkflowEdge _edge(String id, String from, String output, String to, String input) => WorkflowEdge(
  id: id,
  sourceNodeId: from,
  sourcePortId: output,
  targetNodeId: to,
  targetPortId: input,
);

void main() {
  test('report duplicates, edges, blocked nodes, then each active node in document order', () {
    final doc = WorkflowDocument(
      id: 'invalid',
      name: 'Invalid',
      nodes: [
        _node('text', WorkflowNodeType.textInput),
        _node('b', WorkflowNodeType.promptMerge),
        _node('a', WorkflowNodeType.promptMerge),
        _node('blocked', WorkflowNodeType.promptMerge),
        _node('process', WorkflowNodeType.imageProcess, config: {'operation': 'segment'}),
        _node('text', WorkflowNodeType.imageInput),
        _node('off', WorkflowNodeType.imageInput, enabled: false),
        _node('skip', WorkflowNodeType.imageGenerate),
        _node('generate', WorkflowNodeType.imageGenerate),
      ],
      edges: [
        _edge('no-node', 'unknown', 'output', 'a', 'promptA'),
        _edge('wrong-type', 'process', 'image', 'a', 'promptB'),
        _edge('no-port', 'text', 'unknown', 'b', 'unknown'),
        _edge('ab', 'a', 'prompt', 'b', 'promptA'),
        _edge('ba', 'b', 'prompt', 'a', 'promptA'),
        _edge('child', 'b', 'prompt', 'blocked', 'promptA'),
        _edge('disabled', 'off', 'output', 'skip', 'references'),
      ],
    );

    final result = WorkflowValidator.validate(doc);
    expect(result.waves, [
      ['text', 'process', 'off', 'generate'],
      ['skip'],
    ]);
    expect(result.topologicalOrder, ['text', 'process', 'off', 'generate', 'skip']);
    expect(result.skippedNodeIds, {'off', 'skip'});
    expect(
      [for (final i in result.issues) (i.code, i.nodeId, i.edgeId, i.portId, i.isError)],
      [
        (WorkflowValidationCode.duplicateNodeId, 'text', null, null, true),
        (WorkflowValidationCode.danglingEdge, 'a', 'no-node', null, true),
        (WorkflowValidationCode.incompatiblePort, 'a', 'wrong-type', 'promptB', true),
        (WorkflowValidationCode.danglingEdge, 'b', 'no-port', 'unknown', true),
        (WorkflowValidationCode.cycleDetected, 'b', null, null, true),
        (WorkflowValidationCode.cycleDetected, 'a', null, null, true),
        (WorkflowValidationCode.cycleDetected, 'blocked', null, null, true),
        (WorkflowValidationCode.missingTextInput, 'text', null, null, false),
        (WorkflowValidationCode.missingRequiredPort, 'process', null, 'image', true),
        (WorkflowValidationCode.missingModel, 'process', null, null, true),
        (WorkflowValidationCode.invalidProcessSubjects, 'process', null, null, true),
        (WorkflowValidationCode.missingImageInput, 'text', null, null, false),
        (WorkflowValidationCode.missingRequiredPort, 'generate', null, 'prompt', true),
        (WorkflowValidationCode.missingModel, 'generate', null, null, true),
      ],
    );
  });

  test('first wave follows document order, neighbors follow first edge order', () {
    final doc = WorkflowDocument(
      id: 'waves',
      name: 'Waves',
      nodes: [
        _node('text', WorkflowNodeType.textInput, config: {'text': 'input'}),
        _node('image', WorkflowNodeType.imageInput, config: {'imagePath': 'ref.png'}),
        _node('first', WorkflowNodeType.promptMerge),
        _node('second', WorkflowNodeType.promptMerge),
        _node('out', WorkflowNodeType.outputPreview),
      ],
      edges: [
        _edge('preview', 'image', 'output', 'out', 'images'),
        _edge('two', 'text', 'output', 'second', 'promptA'),
        _edge('one', 'text', 'output', 'first', 'promptA'),
        _edge('again', 'text', 'output', 'second', 'promptB'),
      ],
    );
    final result = WorkflowValidator.validate(doc);
    expect(result.issues, isEmpty);
    expect(result.waves, [
      ['text', 'image'],
      ['second', 'first', 'out'],
    ]);
    expect(result.topologicalOrder, ['text', 'image', 'second', 'first', 'out']);
  });
}
