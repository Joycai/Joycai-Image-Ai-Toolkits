import 'dart:convert';

import '../image_compression.dart';
import '../llm_types.dart';
import 'protocol.dart';

/// The `include` value that asks a Responses host for the encrypted
/// reasoning on each reasoning item — sent only where the vendor declares it
/// needs asking (`VendorProfile.responsesIncludeEncryptedReasoning`).
const String responsesEncryptedReasoningInclude = 'reasoning.encrypted_content';

bool offersResponsesImageGeneration(LLMTarget target, Map<String, dynamic>? options) {
  if (options?[responsesImageGenerationKey] != true ||
      !target.model.supportsResponsesImageGeneration) {
    return false;
  }
  final endpoint = Uri.tryParse(target.config.endpoint);
  return endpoint?.scheme == 'https' && endpoint?.host == 'api.openai.com';
}

/// The Responses API's spelling of the app's reasoning vocabulary, or null
/// for "send nothing" (reasoning 03 §7.1).
///
/// Default sends no `reasoning` object at all — each model's default differs
/// (GPT-5.4 `none`, 5.5/5.6 `medium`, Grok 4.5/4.6 `high`), and "unset" must
/// not be spelled as any of them. Off is `{effort: "none"}` with no summary.
/// Every other level carries `summary: "auto"`: without it the host streams
/// no summary events at all, and the thinking is billed but never seen.
///
/// The menu is not trimmed per model: GPT-5.4 rejects `max`, Grok 4.5/4.6
/// reject `none` and every Grok rejects `max`, each with a 400 that names
/// the value — the endpoint's own statement beats a guess from a model id
/// that a relay may have renamed.
Map<String, dynamic>? responsesReasoningField(ReasoningEffort? effort) => switch (effort) {
  null => null,
  ReasoningEffort.off => {'effort': 'none'},
  ReasoningEffort.low => {'effort': 'low', 'summary': 'auto'},
  ReasoningEffort.medium => {'effort': 'medium', 'summary': 'auto'},
  ReasoningEffort.high => {'effort': 'high', 'summary': 'auto'},
  ReasoningEffort.max => {'effort': 'max', 'summary': 'auto'},
};

/// The `tool_choice` for a request that declares function tools.
///
/// `auto` / `none` / `required` pass through; anything else names one
/// function, spelled **without** ①'s `function` wrapper:
/// `{type: "function", name}` (protocol 02 §7.1 rule 4). Never sent on a
/// request without function tools.
Object responsesToolChoice(Object? requested) {
  if (requested is String && requested.isNotEmpty) {
    if (const {'auto', 'none', 'required'}.contains(requested)) {
      return requested;
    }
    return {'type': 'function', 'name': requested};
  }
  return 'auto';
}

/// Every system message of [history], hoisted and joined by a blank line —
/// `""` when there is none.
///
/// Always sent, even empty (protocol 02 §7.1 rule 2): a New API relay that
/// finds `instructions` missing injects its own multi-thousand-token Codex
/// prompt, and nothing but the bill says so (provider layering 01 §9.2).
String responsesInstructions(List<LLMMessage> history) => history
    .where((m) => m.role == LLMRole.system)
    .map((m) => m.content)
    .where((c) => c.isNotEmpty)
    .join('\n\n');

/// [history] as Responses `input` items, for a request to [modelId].
///
/// * system → left out (it is [responsesInstructions]);
/// * user → `{role: user, content: [input_text, input_image…]}`, the image a
///   data URL in `image_url` — a string beside the part's other keys, never
///   an object the way ① nests it;
/// * a stateless tool-calling turn → its [LLMMessage.rawResponseItems] when
///   [modelId] produced them. These items already contain the calls.
/// * a stored tool-calling turn → locally rebuilt text and calls. Encrypted
///   reasoning may also be replayed within the original connection.
/// * plain assistant text → `{role: assistant, content: "…"}` — the easy
///   input message form, whose content may be a string;
/// * tool result → `{type: function_call_output, call_id, output}`.
List<Map<String, dynamic>> buildResponsesInput(
  List<LLMMessage> history, {
  required String modelId,
  String? sessionScope,
  List<int>? messageOffsets,
}) {
  final input = <Map<String, dynamic>>[];
  for (final msg in history) {
    messageOffsets?.add(input.length);
    switch (msg.role) {
      case LLMRole.system:
        continue;
      case LLMRole.tool:
        input.add({
          'type': 'function_call_output',
          'call_id': msg.toolCallId ?? '',
          'output': msg.content,
        });
      case LLMRole.assistant:
        final imageContext = msg.generatedImageContext;
        if (imageContext.isNotEmpty) {
          // Keep the delivery fact on full replay, and keep client function
          // calls adjacent to their outputs. The image itself stays local.
          input.add({'role': 'assistant', 'content': imageContext});
        }
        final raw = msg.rawResponseItems;
        final link = msg.responsesSession;
        final replayRaw =
            msg.toolCalls.isNotEmpty &&
            raw != null &&
            raw.isNotEmpty &&
            msg.rawThinkingModelId == modelId &&
            (link == null || link.scope == sessionScope);
        if (replayRaw) {
          // A deep copy, so nothing downstream of the payload can write into
          // stored history.
          for (final item in raw) {
            // Full replay must stand on its own after the provider expires
            // a stored response. Keep only locally replayable reasoning.
            if (item['type'] == 'item_reference') continue;
            if (link != null) {
              final encrypted = item['encrypted_content'];
              if (item['type'] != 'reasoning' || encrypted is! String || encrypted.isEmpty) {
                continue;
              }
            }
            input.add((jsonDecode(jsonEncode(item)) as Map).cast<String, dynamic>());
          }
          // Stored turns rebuild text and calls from local records. Raw
          // function items may still reference the expired response by ID.
          if (link == null) continue;
        }
        if (msg.content.isNotEmpty) {
          input.add({'role': 'assistant', 'content': msg.content});
        }
        for (final call in msg.toolCalls) {
          input.add({
            'type': 'function_call',
            'call_id': call.id,
            'name': call.name,
            'arguments': jsonEncode(call.arguments),
          });
        }
      case LLMRole.user:
        final parts = <Map<String, dynamic>>[
          if (msg.content.isNotEmpty || msg.attachments.isEmpty)
            {'type': 'input_text', 'text': msg.content},
        ];
        for (final attachment in msg.attachments) {
          if (attachment.path == null && attachment.bytes == null) continue;
          final resolved = ImageCompressor.readForApi(attachment);
          parts.add({
            'type': 'input_image',
            'image_url': 'data:${resolved.mimeType};base64,${base64Encode(resolved.bytes)}',
          });
        }
        input.add({'role': 'user', 'content': parts});
    }
  }
  return input;
}

/// Builds the complete wire body after the session has checked storage
/// consent. A verified anchor may subsequently narrow its input.
Map<String, dynamic> encodeResponsesPayload(
  LLMTarget target,
  List<LLMMessage> history, {
  Map<String, dynamic>? options,
  required bool isStreaming,
  required List<Map<String, dynamic>> input,
  required bool store,
  List<LLMTool>? tools,
}) {
  final config = target.config;
  final reasoning = responsesReasoningField(config.effectiveReasoningEffort);
  // The probe's one token or the model's stored cap; see [outputCapFor].
  final maxTokens = outputCapFor(target, options);
  final imageGeneration = offersResponsesImageGeneration(target, options);
  final instructions = responsesInstructions(history);
  final functions = tools ?? const <LLMTool>[];
  return {
    'model': config.modelId,
    'instructions': imageGeneration
        ? '$instructions\n\nUse image_generation when the user explicitly asks you to create '
              'or edit an actual image. For an edit, use the source image from the input or '
              'the continued Responses conversation. If you cannot access the source image, '
              'ask the user to attach it without calling image_generation. A text description '
              'or a notice that an image was generated does not supply the source image. '
              'When asked to write or refine a text prompt, '
              'follow the existing prompt workflow.'
        : instructions,
    'input': input,
    'store': store,
    if (functions.isNotEmpty || imageGeneration) ...{
      'tools': [
        for (final t in functions)
          {
            'type': 'function',
            'name': t.name,
            'description': t.description,
            'parameters': t.parameters,
            'strict': false,
          },
        if (imageGeneration) const {'type': 'image_generation', 'output_format': 'png'},
      ],
      'tool_choice': responsesToolChoice(options?['toolChoice']),
    },
    'reasoning': ?reasoning,
    if (target.vendor.includesResponsesEncryptedReasoning(config.endpoint, stored: store))
      'include': const [responsesEncryptedReasoningInclude],
    'max_output_tokens': ?maxTokens,
    if (isStreaming) 'stream': true,
  };
}
