import 'dart:convert';

import '../context_budget.dart';
import '../llm_types.dart';

/// The pre-send size failure for [messages] + [tools] on [config], or null
/// when the request may go out (provider layering 01 §6, pitfalls 11 §A5).
///
/// Counts what a request carries — message text, replayed reasoning,
/// tool-call arguments, one flat cost per attachment, and the tool schemas
/// — and asks [ContextBudget] (the only reader of the window tri-state)
/// whether that is clearly over. An unset or unlimited window is never
/// checked. The estimate is deliberately a floor, so this is a backstop for
/// the silent head-truncation local servers do, not a budget: the Prompt
/// Assistant compacts against a budget this check cannot pre-empt.
LLMContextSizeError? preflightContextSize(
  LLMModelConfig config,
  List<LLMMessage> messages,
  List<LLMTool>? tools,
) {
  final window = config.contextWindow;
  if (ContextBudget.modeOf(window) != ContextWindowMode.specified) {
    return null;
  }
  var chars = 0;
  var images = 0;
  for (final m in messages) {
    chars += m.content.length + (m.reasoningContent?.length ?? 0);
    images += m.attachments.length;
    for (final call in m.toolCalls) {
      chars += call.name.length + _jsonLength(call.arguments);
    }
  }
  var schemaChars = 0;
  for (final tool in tools ?? const <LLMTool>[]) {
    schemaChars += tool.name.length + tool.description.length + _jsonLength(tool.parameters);
  }
  final estimate = ContextBudget.estimateRequestTokens(
    chars: chars,
    toolSchemaChars: schemaChars,
    images: images,
  );
  return ContextBudget.exceedsWindow(estimate, window)
      ? LLMContextSizeError(estimate, window!)
      : null;
}

int _jsonLength(Object? value) {
  try {
    return jsonEncode(value).length;
  } catch (_) {
    return value.toString().length;
  }
}
