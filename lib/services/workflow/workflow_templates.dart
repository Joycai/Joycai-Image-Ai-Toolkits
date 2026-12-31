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
    final chatModel = chatModels.isNotEmpty ? chatModels.first : null;
    final imgA = imageModels.isNotEmpty ? imageModels.first : null;
    final imgB = imageModels.length > 1 ? imageModels[1] : imgA;
    final procModel = imageProcessModels.isNotEmpty ? imageProcessModels.first : imgA;

    switch (id) {
      case WorkflowTemplateId.blank:
        return WorkflowDocument(
          id: workflowId,
          name: labels.name,
          description: labels.description,
          sortOrder: sortOrder,
          createdAt: now,
          updatedAt: now,
        );

      case WorkflowTemplateId.multiModelBenchmark:
        const textId = 'n_text';
        const llmId = 'n_llm';
        const genAId = 'n_gen_a';
        const genBId = 'n_gen_b';
        const outId = 'n_out';
        return WorkflowDocument(
          id: workflowId,
          name: labels.name,
          description: labels.description,
          sortOrder: sortOrder,
          createdAt: now,
          updatedAt: now,
          nodes: [
            WorkflowNode(
              id: textId,
              type: WorkflowNodeType.textInput,
              title: labels.textInputTask,
              x: 48,
              y: 190,
              config: {'text': labels.defaultBenchmarkInstruction},
            ),
            WorkflowNode(
              id: llmId,
              type: WorkflowNodeType.llmPrompt,
              title: labels.llmPromptTitle,
              x: 368,
              y: 170,
              config: {
                'mode': 'direct',
                'pauseForReview': true,
                'useKnowledgeBase': false,
                if (chatModel?.id != null) 'modelDbId': chatModel!.id,
                if (chatModel != null) 'modelIdFallback': chatModel.modelId,
              },
            ),
            WorkflowNode(
              id: genAId,
              type: WorkflowNodeType.imageGenerate,
              title: imgA != null
                  ? '${labels.imageGenATitle} · ${imgA.modelName.isNotEmpty ? imgA.modelName : imgA.modelId}'
                  : labels.imageGenATitle,
              x: 688,
              y: 70,
              config: {
                if (imgA?.id != null) 'modelDbId': imgA!.id,
                if (imgA != null) 'modelIdFallback': imgA.modelId,
                'useStream': true,
                'params': const <String, String>{},
              },
            ),
            WorkflowNode(
              id: genBId,
              type: WorkflowNodeType.imageGenerate,
              title: imgB != null
                  ? '${labels.imageGenBTitle} · ${imgB.modelName.isNotEmpty ? imgB.modelName : imgB.modelId}'
                  : labels.imageGenBTitle,
              x: 688,
              y: 290,
              config: {
                if (imgB?.id != null) 'modelDbId': imgB!.id,
                if (imgB != null) 'modelIdFallback': imgB.modelId,
                'useStream': true,
                'params': const <String, String>{},
              },
            ),
            WorkflowNode(
              id: outId,
              type: WorkflowNodeType.outputPreview,
              title: labels.outputPreviewTitle,
              x: 1008,
              y: 170,
            ),
          ],
          edges: const [
            WorkflowEdge(
              id: 'e_text_llm',
              sourceNodeId: textId,
              sourcePortId: 'output',
              targetNodeId: llmId,
              targetPortId: 'instruction',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_llm_gen_a',
              sourceNodeId: llmId,
              sourcePortId: 'prompt',
              targetNodeId: genAId,
              targetPortId: 'prompt',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_llm_gen_b',
              sourceNodeId: llmId,
              sourcePortId: 'prompt',
              targetNodeId: genBId,
              targetPortId: 'prompt',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_gen_a_out',
              sourceNodeId: genAId,
              sourcePortId: 'image',
              targetNodeId: outId,
              targetPortId: 'images',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_gen_b_out',
              sourceNodeId: genBId,
              sourcePortId: 'image',
              targetNodeId: outId,
              targetPortId: 'images',
              order: 1,
            ),
          ],
        );

      case WorkflowTemplateId.cosplayDualSynthesis:
        const img1Id = 'n_img_1';
        const img2Id = 'n_img_2';
        const textId = 'n_text';
        const llmId = 'n_llm';
        const genAId = 'n_gen_a';
        const genBId = 'n_gen_b';
        const outId = 'n_out';
        return WorkflowDocument(
          id: workflowId,
          name: labels.name,
          description: labels.description,
          sortOrder: sortOrder,
          createdAt: now,
          updatedAt: now,
          nodes: [
            WorkflowNode(
              id: img1Id,
              type: WorkflowNodeType.imageInput,
              title: labels.imageInputCharacter,
              x: 48,
              y: 12,
              config: {
                'roleLabel': 'character',
                if (image1Path != null && image1Path.isNotEmpty) 'imagePath': image1Path,
              },
            ),
            WorkflowNode(
              id: img2Id,
              type: WorkflowNodeType.imageInput,
              title: labels.imageInputCostume,
              x: 48,
              y: 212,
              config: {
                'roleLabel': 'costume',
                if (image2Path != null && image2Path.isNotEmpty) 'imagePath': image2Path,
              },
            ),
            WorkflowNode(
              id: textId,
              type: WorkflowNodeType.textInput,
              title: labels.textInputTask,
              x: 48,
              y: 470,
              config: {'text': labels.defaultCosplayInstruction},
            ),
            WorkflowNode(
              id: llmId,
              type: WorkflowNodeType.llmPrompt,
              title: labels.llmPromptTitle,
              x: 368,
              y: 440,
              config: {
                'mode': 'agent',
                'pauseForReview': true,
                'useKnowledgeBase': false,
                if (chatModel?.id != null) 'modelDbId': chatModel!.id,
                if (chatModel != null) 'modelIdFallback': chatModel.modelId,
              },
            ),
            WorkflowNode(
              id: genAId,
              type: WorkflowNodeType.imageGenerate,
              title: imgA != null
                  ? '${labels.imageGenATitle} · ${imgA.modelName.isNotEmpty ? imgA.modelName : imgA.modelId}'
                  : labels.imageGenATitle,
              x: 688,
              y: 36,
              config: {
                if (imgA?.id != null) 'modelDbId': imgA!.id,
                if (imgA != null) 'modelIdFallback': imgA.modelId,
                'useStream': true,
                'params': const <String, String>{},
              },
            ),
            WorkflowNode(
              id: genBId,
              type: WorkflowNodeType.imageGenerate,
              title: imgB != null
                  ? '${labels.imageGenBTitle} · ${imgB.modelName.isNotEmpty ? imgB.modelName : imgB.modelId}'
                  : labels.imageGenBTitle,
              x: 688,
              y: 264,
              config: {
                if (imgB?.id != null) 'modelDbId': imgB!.id,
                if (imgB != null) 'modelIdFallback': imgB.modelId,
                'useStream': true,
                'params': const <String, String>{},
              },
            ),
            WorkflowNode(
              id: outId,
              type: WorkflowNodeType.outputPreview,
              title: labels.outputPreviewTitle,
              x: 1008,
              y: 152,
            ),
          ],
          edges: const [
            WorkflowEdge(
              id: 'e_img1_llm',
              sourceNodeId: img1Id,
              sourcePortId: 'output',
              targetNodeId: llmId,
              targetPortId: 'images',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_img2_llm',
              sourceNodeId: img2Id,
              sourcePortId: 'output',
              targetNodeId: llmId,
              targetPortId: 'images',
              order: 1,
            ),
            WorkflowEdge(
              id: 'e_text_llm',
              sourceNodeId: textId,
              sourcePortId: 'output',
              targetNodeId: llmId,
              targetPortId: 'instruction',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_img1_gen_a',
              sourceNodeId: img1Id,
              sourcePortId: 'output',
              targetNodeId: genAId,
              targetPortId: 'references',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_img2_gen_a',
              sourceNodeId: img2Id,
              sourcePortId: 'output',
              targetNodeId: genAId,
              targetPortId: 'references',
              order: 1,
            ),
            WorkflowEdge(
              id: 'e_llm_gen_a',
              sourceNodeId: llmId,
              sourcePortId: 'prompt',
              targetNodeId: genAId,
              targetPortId: 'prompt',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_img1_gen_b',
              sourceNodeId: img1Id,
              sourcePortId: 'output',
              targetNodeId: genBId,
              targetPortId: 'references',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_img2_gen_b',
              sourceNodeId: img2Id,
              sourcePortId: 'output',
              targetNodeId: genBId,
              targetPortId: 'references',
              order: 1,
            ),
            WorkflowEdge(
              id: 'e_llm_gen_b',
              sourceNodeId: llmId,
              sourcePortId: 'prompt',
              targetNodeId: genBId,
              targetPortId: 'prompt',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_gen_a_out',
              sourceNodeId: genAId,
              sourcePortId: 'image',
              targetNodeId: outId,
              targetPortId: 'images',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_gen_b_out',
              sourceNodeId: genBId,
              sourcePortId: 'image',
              targetNodeId: outId,
              targetPortId: 'images',
              order: 1,
            ),
          ],
        );

      case WorkflowTemplateId.cosplaySynthesisAndProcess:
        const img1Id = 'n_img_1';
        const img2Id = 'n_img_2';
        const textId = 'n_text';
        const muxId = 'n_mux';
        const llmId = 'n_llm';
        const genAId = 'n_gen_a';
        const procId = 'n_proc';
        const outId = 'n_out';
        return WorkflowDocument(
          id: workflowId,
          name: labels.name,
          description: labels.description,
          sortOrder: sortOrder,
          createdAt: now,
          updatedAt: now,
          nodes: [
            WorkflowNode(
              id: img1Id,
              type: WorkflowNodeType.imageInput,
              title: labels.imageInputCharacter,
              x: 48,
              y: 24,
              config: {
                'roleLabel': 'character',
                if (image1Path != null && image1Path.isNotEmpty) 'imagePath': image1Path,
              },
            ),
            WorkflowNode(
              id: img2Id,
              type: WorkflowNodeType.imageInput,
              title: labels.imageInputCostume,
              x: 48,
              y: 260,
              config: {
                'roleLabel': 'costume',
                if (image2Path != null && image2Path.isNotEmpty) 'imagePath': image2Path,
              },
            ),
            WorkflowNode(
              id: textId,
              type: WorkflowNodeType.textInput,
              title: labels.textInputTask,
              x: 48,
              y: 496,
              config: {'text': labels.defaultCosplayInstruction},
            ),
            WorkflowNode(
              id: muxId,
              type: WorkflowNodeType.imageMux,
              title: labels.imageMuxTitle,
              x: 368,
              y: 128,
            ),
            WorkflowNode(
              id: llmId,
              type: WorkflowNodeType.llmPrompt,
              title: labels.llmPromptTitle,
              x: 688,
              y: 316,
              config: {
                'mode': 'agent',
                'pauseForReview': true,
                'useKnowledgeBase': false,
                if (chatModel?.id != null) 'modelDbId': chatModel!.id,
                if (chatModel != null) 'modelIdFallback': chatModel.modelId,
              },
            ),
            WorkflowNode(
              id: genAId,
              type: WorkflowNodeType.imageGenerate,
              title: imgA != null
                  ? '${labels.imageGenATitle} · ${imgA.modelName.isNotEmpty ? imgA.modelName : imgA.modelId}'
                  : labels.imageGenATitle,
              x: 1008,
              y: 128,
              config: {
                if (imgA?.id != null) 'modelDbId': imgA!.id,
                if (imgA != null) 'modelIdFallback': imgA.modelId,
                'useStream': true,
                'params': const <String, String>{},
              },
            ),
            WorkflowNode(
              id: procId,
              type: WorkflowNodeType.imageProcess,
              title: labels.imageProcessTitle,
              x: 1328,
              y: 128,
              config: {
                'operation': WorkflowImageProcessOperation.cutout.name,
                'imageSize': WorkflowImageProcessOperation.defaultSize,
                if (procModel?.id != null) 'modelDbId': procModel!.id,
                if (procModel != null) 'modelIdFallback': procModel.modelId,
              },
            ),
            WorkflowNode(
              id: outId,
              type: WorkflowNodeType.outputPreview,
              title: labels.outputPreviewTitle,
              x: 1648,
              y: 128,
            ),
          ],
          edges: const [
            WorkflowEdge(
              id: 'e_img1_mux',
              sourceNodeId: img1Id,
              sourcePortId: 'output',
              targetNodeId: muxId,
              targetPortId: 'images',
              order: 0,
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
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_text_llm',
              sourceNodeId: textId,
              sourcePortId: 'output',
              targetNodeId: llmId,
              targetPortId: 'instruction',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_mux_gen_a',
              sourceNodeId: muxId,
              sourcePortId: 'images',
              targetNodeId: genAId,
              targetPortId: 'references',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_llm_gen_a',
              sourceNodeId: llmId,
              sourcePortId: 'prompt',
              targetNodeId: genAId,
              targetPortId: 'prompt',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_gen_a_proc',
              sourceNodeId: genAId,
              sourcePortId: 'image',
              targetNodeId: procId,
              targetPortId: 'image',
              order: 0,
            ),
            WorkflowEdge(
              id: 'e_gen_a_out',
              sourceNodeId: genAId,
              sourcePortId: 'image',
              targetNodeId: outId,
              targetPortId: 'images',
              order: 0,
            ),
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
    }
  }
}
