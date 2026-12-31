import 'package:uuid/uuid.dart';

import '../../models/llm_model.dart';
import '../../models/workflow/workflow_edge.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';

enum WorkflowTemplateId {
  cosplayDualSynthesis,
  cosplaySynthesisAndProcess,
  multiModelBenchmark,
  blank,
}

/// Built-in Phase 1 workflow templates.
///
/// Titles are supplied via [WorkflowTemplateLabels] so the service stays free
/// of `l10n` imports while the UI passes localized strings in all 4 languages.
class WorkflowTemplateLabels {
  const WorkflowTemplateLabels({
    required this.name,
    required this.description,
    required this.imageInputCharacter,
    required this.imageInputCostume,
    required this.textInputTask,
    required this.llmPromptTitle,
    required this.imageGenATitle,
    required this.imageGenBTitle,
    required this.outputPreviewTitle,
    required this.defaultCosplayInstruction,
    required this.defaultBenchmarkInstruction,
    this.imageMuxTitle = 'Reference Pack',
    this.imageProcessTitle = 'Image Process · Cutout',
  });

  final String name;
  final String description;
  final String imageInputCharacter;
  final String imageInputCostume;
  final String textInputTask;
  final String llmPromptTitle;
  final String imageGenATitle;
  final String imageGenBTitle;
  final String outputPreviewTitle;
  final String defaultCosplayInstruction;
  final String defaultBenchmarkInstruction;
  final String imageMuxTitle;
  final String imageProcessTitle;

  static const WorkflowTemplateLabels fallback = WorkflowTemplateLabels(
    name: 'Cosplay Dual-Image Synthesis',
    description: 'Combine portrait + costume refs via LLM prompt review and parallel image models.',
    imageInputCharacter: 'Image 1 · Character',
    imageInputCostume: 'Image 2 · Costume / Scene',
    textInputTask: 'Task Instruction',
    llmPromptTitle: 'LLM Prompt Generator',
    imageGenATitle: 'Image Gen A',
    imageGenBTitle: 'Image Gen B',
    outputPreviewTitle: 'Output Comparison',
    defaultCosplayInstruction: 'Blend the character portrait from Image 1 into the costume and lighting of Image 2 while keeping facial identity, natural skin texture, and authentic fabric detail.',
    defaultBenchmarkInstruction: 'A cinematic portrait in warm golden-hour lighting with shallow depth of field and natural film grain.',
  );

  static const WorkflowTemplateLabels blankFallback = WorkflowTemplateLabels(
    name: 'Blank Workflow',
    description: 'Start from an empty DAG canvas.',
    imageInputCharacter: 'Image 1 · Character',
    imageInputCostume: 'Image 2 · Costume / Scene',
    textInputTask: 'Task Instruction',
    llmPromptTitle: 'LLM Prompt Generator',
    imageGenATitle: 'Image Gen A',
    imageGenBTitle: 'Image Gen B',
    outputPreviewTitle: 'Output Comparison',
    defaultCosplayInstruction: 'Blend the character portrait from Image 1 into the costume and lighting of Image 2 while keeping facial identity, natural skin texture, and authentic fabric detail.',
    defaultBenchmarkInstruction: 'A cinematic portrait in warm golden-hour lighting with shallow depth of field and natural film grain.',
  );
}

class WorkflowTemplates {
  const WorkflowTemplates._();
  static const _uuid = Uuid();

  static WorkflowDocument build(
    WorkflowTemplateId id, {
    WorkflowTemplateLabels labels = WorkflowTemplateLabels.fallback,
    List<LLMModel> chatModels = const [],
    List<LLMModel> imageModels = const [],
    List<LLMModel> imageProcessModels = const [],
    String? image1Path,
    String? image2Path,
    int sortOrder = 0,
  }) {
    final now = DateTime.now();
    final workflowId = _uuid.v4();
    final imageA = imageModels.firstOrNull;
    final template = _TemplateBuilder(
      labels: labels,
      chat: chatModels.firstOrNull,
      imageA: imageA,
      imageB: imageModels.length > 1 ? imageModels[1] : imageA,
      process: imageProcessModels.firstOrNull ?? imageA,
      image1Path: image1Path,
      image2Path: image2Path,
    );
    final _TemplateGraph graph = switch (id) {
      WorkflowTemplateId.blank => (nodes: const [], edges: const []),
      WorkflowTemplateId.multiModelBenchmark => template.benchmark(),
      WorkflowTemplateId.cosplayDualSynthesis => template.dualSynthesis(),
      WorkflowTemplateId.cosplaySynthesisAndProcess => template.synthesisAndProcess(),
    };
    return WorkflowDocument(
      id: workflowId,
      name: labels.name,
      description: labels.description,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
      nodes: graph.nodes,
      edges: graph.edges,
    );
  }
}

typedef _TemplateGraph = ({List<WorkflowNode> nodes, List<WorkflowEdge> edges});

class _TemplateBuilder {
  const _TemplateBuilder({
    required this.labels,
    required this.chat,
    required this.imageA,
    required this.imageB,
    required this.process,
    required this.image1Path,
    required this.image2Path,
  });

  final WorkflowTemplateLabels labels;
  final LLMModel? chat;
  final LLMModel? imageA;
  final LLMModel? imageB;
  final LLMModel? process;
  final String? image1Path;
  final String? image2Path;

  static const img1Id = 'n_img_1';
  static const img2Id = 'n_img_2';
  static const textId = 'n_text';
  static const muxId = 'n_mux';
  static const llmId = 'n_llm';
  static const genAId = 'n_gen_a';
  static const genBId = 'n_gen_b';
  static const procId = 'n_proc';
  static const outId = 'n_out';

  _TemplateGraph benchmark() => (
    nodes: [
      _instruction(labels.defaultBenchmarkInstruction, y: 190),
      _prompt(mode: 'direct', x: 368, y: 170),
      _generate(genAId, labels.imageGenATitle, imageA, x: 688, y: 70),
      _generate(genBId, labels.imageGenBTitle, imageB, x: 688, y: 290),
      _preview(x: 1008, y: 170),
    ],
    edges: const [_instructionEdge, _promptA, _promptB, _outputA, _outputB],
  );

  _TemplateGraph dualSynthesis() => (
    nodes: [
      ..._cosplayInputs(characterY: 12, costumeY: 212, textY: 470),
      _prompt(mode: 'agent', x: 368, y: 440),
      _generate(genAId, labels.imageGenATitle, imageA, x: 688, y: 36),
      _generate(genBId, labels.imageGenBTitle, imageB, x: 688, y: 264),
      _preview(x: 1008, y: 152),
    ],
    edges: const [
      WorkflowEdge(
        id: 'e_img1_llm',
        sourceNodeId: img1Id,
        sourcePortId: 'output',
        targetNodeId: llmId,
        targetPortId: 'images',
      ),
      WorkflowEdge(
        id: 'e_img2_llm',
        sourceNodeId: img2Id,
        sourcePortId: 'output',
        targetNodeId: llmId,
        targetPortId: 'images',
        order: 1,
      ),
      _instructionEdge,
      WorkflowEdge(
        id: 'e_img1_gen_a',
        sourceNodeId: img1Id,
        sourcePortId: 'output',
        targetNodeId: genAId,
        targetPortId: 'references',
      ),
      WorkflowEdge(
        id: 'e_img2_gen_a',
        sourceNodeId: img2Id,
        sourcePortId: 'output',
        targetNodeId: genAId,
        targetPortId: 'references',
        order: 1,
      ),
      _promptA,
      WorkflowEdge(
        id: 'e_img1_gen_b',
        sourceNodeId: img1Id,
        sourcePortId: 'output',
        targetNodeId: genBId,
        targetPortId: 'references',
      ),
      WorkflowEdge(
        id: 'e_img2_gen_b',
        sourceNodeId: img2Id,
        sourcePortId: 'output',
        targetNodeId: genBId,
        targetPortId: 'references',
        order: 1,
      ),
      _promptB,
      _outputA,
      _outputB,
    ],
  );

  _TemplateGraph synthesisAndProcess() => (
    nodes: [
      ..._cosplayInputs(characterY: 24, costumeY: 260, textY: 496),
      WorkflowNode(
        id: muxId,
        type: WorkflowNodeType.imageMux,
        title: labels.imageMuxTitle,
        x: 368,
        y: 128,
      ),
      _prompt(mode: 'agent', x: 688, y: 316),
      _generate(genAId, labels.imageGenATitle, imageA, x: 1008, y: 128),
      WorkflowNode(
        id: procId,
        type: WorkflowNodeType.imageProcess,
        title: labels.imageProcessTitle,
        x: 1328,
        y: 128,
        config: {
          'operation': WorkflowImageProcessOperation.cutout.name,
          'imageSize': WorkflowImageProcessOperation.defaultSize,
          ..._modelConfig(process),
        },
      ),
      _preview(x: 1648, y: 128),
    ],
    edges: const [
      WorkflowEdge(
        id: 'e_img1_mux',
        sourceNodeId: img1Id,
        sourcePortId: 'output',
        targetNodeId: muxId,
        targetPortId: 'images',
      ),
      WorkflowEdge(
        id: 'e_img2_mux',
        sourceNodeId: img2Id,
        sourcePortId: 'output',
        targetNodeId: muxId,
        targetPortId: 'images',
        order: 1,
      ),
      WorkflowEdge(
        id: 'e_mux_llm',
        sourceNodeId: muxId,
        sourcePortId: 'images',
        targetNodeId: llmId,
        targetPortId: 'images',
      ),
      _instructionEdge,
      WorkflowEdge(
        id: 'e_mux_gen_a',
        sourceNodeId: muxId,
        sourcePortId: 'images',
        targetNodeId: genAId,
        targetPortId: 'references',
      ),
      _promptA,
      WorkflowEdge(
        id: 'e_gen_a_proc',
        sourceNodeId: genAId,
        sourcePortId: 'image',
        targetNodeId: procId,
        targetPortId: 'image',
      ),
      _outputA,
      WorkflowEdge(
        id: 'e_proc_out',
        sourceNodeId: procId,
        sourcePortId: 'image',
        targetNodeId: outId,
        targetPortId: 'images',
        order: 1,
      ),
    ],
  );

  List<WorkflowNode> _cosplayInputs({
    required double characterY,
    required double costumeY,
    required double textY,
  }) => [
    WorkflowNode(
      id: img1Id,
      type: WorkflowNodeType.imageInput,
      title: labels.imageInputCharacter,
      x: 48,
      y: characterY,
      config: {
        'roleLabel': 'character',
        if (image1Path?.isNotEmpty ?? false) 'imagePath': image1Path,
      },
    ),
    WorkflowNode(
      id: img2Id,
      type: WorkflowNodeType.imageInput,
      title: labels.imageInputCostume,
      x: 48,
      y: costumeY,
      config: {
        'roleLabel': 'costume',
        if (image2Path?.isNotEmpty ?? false) 'imagePath': image2Path,
      },
    ),
    _instruction(labels.defaultCosplayInstruction, y: textY),
  ];

  WorkflowNode _instruction(String text, {required double y}) => WorkflowNode(
    id: textId,
    type: WorkflowNodeType.textInput,
    title: labels.textInputTask,
    x: 48,
    y: y,
    config: {'text': text},
  );

  WorkflowNode _prompt({required String mode, required double x, required double y}) =>
      WorkflowNode(
        id: llmId,
        type: WorkflowNodeType.llmPrompt,
        title: labels.llmPromptTitle,
        x: x,
        y: y,
        config: {
          'mode': mode,
          'pauseForReview': true,
          'useKnowledgeBase': false,
          ..._modelConfig(chat),
        },
      );

  WorkflowNode _generate(
    String id,
    String title,
    LLMModel? model, {
    required double x,
    required double y,
  }) => WorkflowNode(
    id: id,
    type: WorkflowNodeType.imageGenerate,
    title: model == null
        ? title
        : '$title · ${model.modelName.isNotEmpty ? model.modelName : model.modelId}',
    x: x,
    y: y,
    config: {..._modelConfig(model), 'useStream': true, 'params': const <String, String>{}},
  );

  WorkflowNode _preview({required double x, required double y}) => WorkflowNode(
    id: outId,
    type: WorkflowNodeType.outputPreview,
    title: labels.outputPreviewTitle,
    x: x,
    y: y,
  );

  static Map<String, dynamic> _modelConfig(LLMModel? model) => {
    if (model?.id != null) 'modelDbId': model!.id,
    if (model != null) 'modelIdFallback': model.modelId,
  };

  static const _instructionEdge = WorkflowEdge(
    id: 'e_text_llm',
    sourceNodeId: textId,
    sourcePortId: 'output',
    targetNodeId: llmId,
    targetPortId: 'instruction',
  );

  static const _promptA = WorkflowEdge(
    id: 'e_llm_gen_a',
    sourceNodeId: llmId,
    sourcePortId: 'prompt',
    targetNodeId: genAId,
    targetPortId: 'prompt',
  );

  static const _promptB = WorkflowEdge(
    id: 'e_llm_gen_b',
    sourceNodeId: llmId,
    sourcePortId: 'prompt',
    targetNodeId: genBId,
    targetPortId: 'prompt',
  );

  static const _outputA = WorkflowEdge(
    id: 'e_gen_a_out',
    sourceNodeId: genAId,
    sourcePortId: 'image',
    targetNodeId: outId,
    targetPortId: 'images',
  );

  static const _outputB = WorkflowEdge(
    id: 'e_gen_b_out',
    sourceNodeId: genBId,
    sourcePortId: 'image',
    targetNodeId: outId,
    targetPortId: 'images',
    order: 1,
  );
}
