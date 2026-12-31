import '../../models/llm_model.dart';
import '../../models/workflow/workflow_node.dart';

/// Local bindings take precedence. A deleted binding can still resolve by its
/// portable model ID, preserving catalogue order when channels share an ID.
LLMModel? resolveWorkflowModel(WorkflowNode node, Iterable<LLMModel> models) {
  final id = node.modelDbId;
  if (id != null) {
    final match = models.where((model) => model.id == id).firstOrNull;
    if (match != null) return match;
  }
  final fallback = node.modelIdFallback;
  return fallback.isEmpty ? null : models.where((model) => model.modelId == fallback).firstOrNull;
}
