import 'dart:convert';

import '../../../core/safety_settings.dart';
import '../image_compression.dart';
import '../llm_types.dart';
import '../model_descriptor.dart' show GeminiThinkingGeneration;
import 'protocol.dart' show trimBaseUrl, upstreamUsage;

/// Pure request-payload builders and response parsing for Gemini's
/// **Interactions API** (`POST {base}/interactions`) — layer 1, isolated from
/// network orchestration so the logic can be unit-tested directly.
///
/// The Interactions wire is Google's current interface beside the classic
/// `:generateContent` ([gemini_payload.dart]). By default it is **stateless**
/// (`store: false`): the client owns the conversation and replays it as a
/// `steps` array in `input`, the way the Responses API replays `input` items
/// under `store: false`. The body (`model` + `input` steps), the typed SSE
/// events and the replay carrier ([LLMMessage.rawInteractionSteps]) are all
/// different from `generateContent`, which is why it is a protocol of its own
/// rather than a flag on the ③ one.
///
/// The opt-in **server-side session** (`store: true`, the model editor's
/// switch) lets the server keep each turn. The next request then carries
/// `previous_interaction_id` and only the steps produced *since* that turn —
/// the anchor rule is [_serverAnchor]. A session that cannot continue (model
/// switch, rewritten history, a stateless turn in between) replays in full
/// under `store: true` and starts a new chain; it never sends a stale id.
///
/// Every structural key is spelled **snake_case** — the Interactions API's own
/// convention (`system_instruction`, `generation_config`, `response_format`,
/// `mime_type`), unlike `generateContent`'s camelCase. The official REST
/// examples are the source of truth for the shapes below.

/// The non-streaming Interactions address at base [base] — shared with the
/// channel editor's address preview. Streaming appends `?alt=sse`.
String geminiInteractionsUrl(String base) => '${trimBaseUrl(base)}/interactions';

/// Whether the Interactions address at [base] takes
/// `generation_config.stream_function_call_arguments`. Verified live on Vertex
/// (2026-12-11): the stable `/v1/` surface answers 400 `Unknown parameter`,
/// `/v1beta1/` accepts it (and streams `arguments_delta`). AI Studio's
/// `/v1beta/` accepts it too.
bool interactionsAcceptsStreamedToolArgs(String base) =>
    !RegExp(r'/v1(?:/|$)').hasMatch(Uri.tryParse(base)?.path ?? base);

/// The Interactions `generation_config.thinking_level` for [effort] on a model
/// of [generation], or null for "send nothing".
///
/// The same ladder as `geminiThinkingConfig`, but the Interactions enum is
/// **lowercase** (`minimal` / `low` / `medium` / `high` / `xhigh`) and lives
/// directly under `generation_config` rather than in a `thinkingConfig`
/// object. The Gemini 4 rules carry over: `minimal` is never sent on the
/// no-minimal generations (an Off that reached this far is sent as `low`), and
/// `xhigh` is the top only where the model takes it.
///
/// [GeminiThinkingGeneration.budget] (Gemini 2.5) has no budget field on this
/// wire; it rides the same level ladder as [GeminiThinkingGeneration.level].
/// Whether a 2.5-era model is served on Interactions at all is unverified —
/// the mapping is the least-surprising one if it is.
String? interactionsThinkingLevel(GeminiThinkingGeneration generation, ReasoningEffort? effort) {
  if (effort == null) return null;
  switch (generation) {
    case GeminiThinkingGeneration.none:
      return null;
    case GeminiThinkingGeneration.level:
    case GeminiThinkingGeneration.budget:
      return switch (effort) {
        ReasoningEffort.off => 'minimal',
        ReasoningEffort.low => 'low',
        ReasoningEffort.medium => 'medium',
        ReasoningEffort.high || ReasoningEffort.max => 'high',
      };
    case GeminiThinkingGeneration.levelNoMinimal:
      return switch (effort) {
        ReasoningEffort.off || ReasoningEffort.low => 'low',
        ReasoningEffort.medium => 'medium',
        ReasoningEffort.high || ReasoningEffort.max => 'high',
      };
    case GeminiThinkingGeneration.levelXhigh:
      return switch (effort) {
        ReasoningEffort.off || ReasoningEffort.low => 'low',
        ReasoningEffort.medium => 'medium',
        ReasoningEffort.high => 'high',
        ReasoningEffort.max => 'xhigh',
      };
  }
}

/// The Interactions `safety_settings` list from the app's category→threshold
/// map. The wire spells the category lowercase without the `HARM_CATEGORY_`
/// prefix and the threshold lowercase; it has no `block_none`, so both
/// `BLOCK_NONE` and `OFF` (the two "do not block" rungs) map to `off`.
List<Map<String, String>> interactionsSafetySettings(dynamic raw) {
  final map = SafetySettings.normalize(raw is Map ? raw : null);
  return [
    for (final entry in map.entries)
      {
        'type': entry.key.replaceFirst('HARM_CATEGORY_', '').toLowerCase(),
        'threshold': switch (entry.value) {
          'BLOCK_LOW_AND_ABOVE' => 'block_low_and_above',
          'BLOCK_MEDIUM_AND_ABOVE' => 'block_medium_and_above',
          'BLOCK_ONLY_HIGH' => 'block_only_high',
          // BLOCK_NONE and OFF both disable blocking; the wire has one rung.
          _ => 'off',
        },
      },
  ];
}

/// Whether a step of [type] is model-generated — the ones the stateless replay
/// must resend verbatim. `user_input` and `function_result` are the client's
/// own steps and are rebuilt from history, never carried. Everything else
/// (`thought`, `model_output`, `function_call`, and any built-in-tool step a
/// future declaration may produce) passes through unchanged.
bool interactionsModelStep(String? type) => type != 'user_input' && type != 'function_result';

/// The continuation anchor of a server-side session: the last assistant turn
/// when it recorded an [LLMMessage.interactionId], the request goes to the
/// model that produced it, and everything after it is client-owned steps
/// (tool results and user input) — the only shape whose delta the server can
/// append to the stored turn. `start` is the first conversation index to
/// replay. Null when the session must be replayed in full: a stateless or
/// rewritten last turn breaks the chain, and so does an empty tail (there is
/// nothing new to say).
({String id, int start})? _serverAnchor(List<LLMMessage> conversation, String? modelId) {
  for (var i = conversation.length - 1; i >= 0; i--) {
    final m = conversation[i];
    if (m.role != LLMRole.assistant) continue;
    final id = m.interactionId;
    if (id == null) return null;
    if (modelId != null && m.rawThinkingModelId != modelId) return null;
    if (i + 1 >= conversation.length) return null;
    for (var j = i + 1; j < conversation.length; j++) {
      final role = conversation[j].role;
      if (role != LLMRole.tool && role != LLMRole.user) return null;
    }
    return (id: id, start: i + 1);
  }
  return null;
}

/// The Interactions request body for one turn.
///
/// [history] is the whole conversation; [modelId] is the model the request goes
/// to (a replayed turn's carrier is echoed only to the model that produced it,
/// reasoning 03 §5 rule 2). [emitsImages] declares image output via
/// `response_format: {type: "image"}` — it comes from the model descriptor's
/// capabilities, never from the id. [stream] adds `stream: true` and asks for
/// streamed function arguments so the assembler receives `arguments_delta`.
///
/// [serverSession] sends `store: true` and continues the stored chain when
/// [_serverAnchor] finds one. [resumeServerSession] (default true) allows the
/// continuation; the protocol's one-shot fallback after a rejected id passes
/// false to replay in full under the same `store: true`.
Map<String, dynamic> prepareInteractionsPayload(
  List<LLMMessage> history,
  Map<String, dynamic>? options, {
  List<LLMTool>? tools,
  bool emitsImages = false,
  String? modelId,
  GeminiThinkingGeneration thinking = GeminiThinkingGeneration.none,
  ReasoningEffort? reasoningEffort,
  int? outputCap,
  bool stream = false,
  bool streamToolArguments = true,
  bool serverSession = false,
  bool resumeServerSession = true,
}) {
  final systemMessages = history.where((m) => m.role == LLMRole.system).toList();
  final conversation = history.where((m) => m.role != LLMRole.system).toList();

  // The tool name behind each call id, for a result persisted without one.
  // Built over the whole conversation: a continued turn's results answer
  // calls that live in the anchor turn, which is not replayed.
  final callNames = <String, String>{
    for (final m in conversation)
      for (final tc in m.toolCalls)
        if (tc.name.isNotEmpty) tc.id: tc.name,
  };

  final anchor = serverSession && resumeServerSession ? _serverAnchor(conversation, modelId) : null;
  final replayed = anchor == null ? conversation : conversation.sublist(anchor.start);

  final upscale = emitsImages && options?['imageTask'] == 'upscale';
  final input = <Map<String, dynamic>>[];
  for (final msg in replayed) {
    if (msg.role == LLMRole.tool) {
      // A tool result → a `function_result` step. The official stateless
      // example sends the result as a text content array holding the JSON
      // string; `call_id` pairs it with the call, `name` is the tool's name.
      final name = (msg.toolName != null && msg.toolName!.isNotEmpty)
          ? msg.toolName!
          : (callNames[msg.toolCallId] ?? '');
      input.add({
        'type': 'function_result',
        'call_id': msg.toolCallId ?? '',
        'name': name,
        'result': [
          {'type': 'text', 'text': msg.content},
        ],
      });
      continue;
    }

    if (msg.role == LLMRole.assistant) {
      // A tool-calling model turn goes back as the steps it arrived as, when
      // the model it goes to is the one that produced them: thought steps with
      // their signatures, the function_call steps, the order. A copy, so
      // nothing downstream can write into stored history.
      final raw = msg.rawInteractionSteps;
      final replayRaw =
          msg.toolCalls.isNotEmpty &&
          raw != null &&
          raw.isNotEmpty &&
          (modelId == null || msg.rawThinkingModelId == modelId);
      if (replayRaw) {
        for (final step in raw) {
          input.add((jsonDecode(jsonEncode(step)) as Map).cast<String, dynamic>());
        }
        continue;
      }
      // Rebuilt: the answer text as a model_output step, then bare
      // function_call steps. Interactions function_call steps carry no
      // signature (those live on thought steps), so a mismatched-model rebuild
      // drops the thoughts and keeps the calls — still a 200, only the
      // reasoning continuity is lost, exactly like ②'s bare-item rebuild.
      final content = <Map<String, dynamic>>[];
      if (msg.content.isNotEmpty) content.add({'type': 'text', 'text': msg.content});
      if (content.isNotEmpty) input.add({'type': 'model_output', 'content': content});
      for (final tc in msg.toolCalls) {
        input.add({
          'type': 'function_call',
          'id': tc.id,
          'name': tc.name,
          'arguments': tc.arguments,
        });
      }
      continue;
    }

    // User turn → a `user_input` step: the text plus every attachment as an
    // image content block (base64 `data` + `mime_type`).
    final content = <Map<String, dynamic>>[];
    if (msg.content.isNotEmpty) content.add({'type': 'text', 'text': msg.content});
    for (final attachment in msg.attachments) {
      if (attachment.path == null && attachment.bytes == null) continue;
      final resolved = ImageCompressor.readForApi(attachment);
      content.add({
        'type': 'image',
        'mime_type': resolved.mimeType,
        'data': base64Encode(resolved.bytes),
      });
    }
    if (content.isEmpty) continue;
    if (upscale) {
      input.addAll(content.where((part) => part['type'] == 'image'));
    } else {
      input.add({'type': 'user_input', 'content': content});
    }
  }

  final generationConfig = <String, dynamic>{};
  final level = upscale ? null : interactionsThinkingLevel(thinking, reasoningEffort);
  if (level != null) {
    generationConfig['thinking_level'] = level;
    // Ask for thought summaries so the reasoning is visible; the signatures
    // the replay needs arrive whether or not summaries do.
    generationConfig['thinking_summaries'] = 'auto';
  }
  if (options != null) {
    // The image models' own thinking control, spelled lowercase here.
    final imageThinking = options['thinkingLevel'];
    if (emitsImages && imageThinking is String && imageThinking != 'not_set') {
      if (!const ['minimal', 'medium', 'high'].contains(imageThinking)) {
        throw LLMApiException('Unsupported image thinking level: $imageThinking');
      }
      generationConfig['thinking_level'] = imageThinking;
    }
    // The task enum rides `generation_config.image_config`, lowercase on this
    // wire; `generate` sends nothing.
    final task = options['imageTask'];
    if (emitsImages && task is String && task.isNotEmpty && task != 'generate') {
      if (task != 'upscale') {
        throw LLMApiException('Unsupported image task: $task');
      }
      generationConfig['image_config'] = {'task': 'upscale'};
    }
  }
  final maxTokens = outputCap ?? requestedMaxTokens(options);
  if (maxTokens != null) generationConfig['max_output_tokens'] = maxTokens;
  if (stream && streamToolArguments && tools != null && tools.isNotEmpty) {
    // Stream the arguments of a call as `arguments_delta` pieces; the
    // assembler buffers them per step index and parses JSON at step.stop.
    generationConfig['stream_function_call_arguments'] = true;
  }

  // Image output: a single ImageResponseFormat. The official examples send
  // `response_format` alone (no `response_modalities`); whether the two may
  // travel together is unverified, so only the documented one is sent.
  Map<String, dynamic>? responseFormat;
  if (emitsImages) {
    responseFormat = <String, dynamic>{'type': 'image'};
    if (options != null) {
      final ratio = options['aspectRatio'];
      if (ratio is String && ratio.isNotEmpty && ratio != 'not_set') {
        responseFormat['aspect_ratio'] = ratio;
      }
      final size = options['imageSize'];
      if (size is String && size.isNotEmpty && size != 'not_set') {
        responseFormat['image_size'] = size;
      }
      final background = options['background'];
      if (background is String && background.isNotEmpty && background != 'not_set') {
        if (!const ['auto', 'opaque', 'transparent'].contains(background)) {
          throw LLMApiException('Unsupported image background: $background');
        }
        responseFormat['background'] = background;
      }
      final outputFormat = options['outputFormat'];
      if (outputFormat is String && outputFormat.isNotEmpty && outputFormat != 'not_set') {
        final mime = switch (outputFormat) {
          'png' => 'image/png',
          'jpeg' => 'image/jpeg',
          _ => throw LLMApiException('Unsupported image output format: $outputFormat'),
        };
        if (background == 'transparent' && outputFormat == 'jpeg') {
          throw LLMApiException('Transparent background cannot be combined with JPEG output.');
        }
        responseFormat['mime_type'] = mime;
      }
    }
  }

  return {
    'model': modelId,
    if (systemMessages.isNotEmpty)
      'system_instruction': systemMessages.map((m) => m.content).join('\n\n'),
    'input': input,
    if (tools != null && tools.isNotEmpty)
      'tools': [
        for (final t in tools)
          {
            'type': 'function',
            'name': t.name,
            'description': t.description,
            'parameters': t.parameters,
          },
      ],
    if (generationConfig.isNotEmpty) 'generation_config': generationConfig,
    'response_format': ?responseFormat,
    'safety_settings': interactionsSafetySettings(options?[SafetySettings.paramKey]),
    // Stateless by default: the client owns the history. The opt-in
    // server-side session stores each turn and continues the last one.
    'store': serverSession,
    if (anchor != null) 'previous_interaction_id': anchor.id,
    if (stream) 'stream': true,
  };
}

/// One modality breakdown (`[{modality, tokens}]`, lowercase) into the Gemini
/// `usageMetadata` detail shape (`[{modality: TEXT, tokenCount}]`) that
/// `normalizeTokenUsage` reads. Null for an absent or empty list.
List<Map<String, dynamic>>? _modalityDetails(Object? list) {
  if (list is! List || list.isEmpty) return null;
  final out = <Map<String, dynamic>>[];
  for (final item in list) {
    if (item is! Map) continue;
    final modality = item['modality'];
    final tokens = item['tokens'];
    if (modality is! String || tokens is! num) continue;
    out.add({'modality': modality.toUpperCase(), 'tokenCount': tokens});
  }
  return out.isEmpty ? null : out;
}

/// The Interactions `usage` object mapped into the Gemini `usageMetadata` shape
/// the shared normalizer (`normalizeTokenUsage`) and the usage recorder already
/// speak, then through [upstreamUsage] (the app's reserved keys removed).
///
/// `total_output_tokens` **excludes** thought tokens (verified against the
/// official SSE trace: input + output + thought = total), so it maps to
/// `candidatesTokenCount` and `total_thought_tokens` to `thoughtsTokenCount` —
/// the normalizer sums them back into the billable output, exactly as it does
/// for `generateContent`.
Map<String, dynamic> interactionsUsageMetadata(Object? raw) {
  if (raw is! Map) return const {};
  final usage = raw.cast<String, dynamic>();
  num? n(Object? v) => v is num ? v : null;
  final mapped = <String, dynamic>{
    'promptTokenCount': ?n(usage['total_input_tokens']),
    'candidatesTokenCount': ?n(usage['total_output_tokens']),
    'thoughtsTokenCount': ?n(usage['total_thought_tokens']),
    'totalTokenCount': ?n(usage['total_tokens']),
    'cachedContentTokenCount': ?n(usage['total_cached_tokens']),
    'promptTokensDetails': ?_modalityDetails(usage['input_tokens_by_modality']),
    'candidatesTokensDetails': ?_modalityDetails(usage['output_tokens_by_modality']),
    'cacheTokensDetails': ?_modalityDetails(usage['cached_tokens_by_modality']),
  };
  return upstreamUsage(mapped);
}

/// The Interactions `status` in ①'s `finish_reason` vocabulary. `incomplete`
/// is the max-tokens end (`length`); `requires_continuation` is a decode that
/// stopped at a checkpoint with more to come — also a cut reply (`length`),
/// since this round never sends the `continuation_token` back. A turn that
/// stopped to call tools (`requires_action`) reads as `stop`, the way ③'s
/// `STOP` does even when it carries calls. The raw status rides along as
/// `finish_reason_raw`.
String? interactionsFinishReason(String? status) {
  switch (status) {
    case null:
      return null;
    case 'incomplete':
    case 'requires_continuation':
      return 'length';
    default:
      return 'stop';
  }
}

/// The failure a finished Interactions response stands for when it carried no
/// output at all and ended for a status other than a normal end — or null.
///
/// `failed` and `cancelled` are thrown by the parser before this guard. A
/// normal end (`completed`, `requires_action`, `incomplete`,
/// `requires_continuation`) with nothing in it is left to LLMService's single
/// empty-reply check, which honours [emptyReplyEndsTurnKey] on an agent
/// continuation — the same arrangement as `geminiEmptyEndFailure`'s
/// `STOP`/`MAX_TOKENS`. What this guard catches is a stream that ended while
/// still `in_progress`, or any status this app does not know.
LLMApiException? interactionsEmptyEndFailure(
  Map<String, dynamic>? metadata, {
  required bool sawOutput,
}) {
  if (sawOutput || metadata == null) return null;
  final raw = metadata['finish_reason_raw'];
  if (raw is! String) return null;
  if (const ['completed', 'requires_action', 'incomplete', 'requires_continuation'].contains(raw)) {
    return null;
  }
  if (metadata['finish_reason'] == contentFilterFinishReason) return null;
  return LLMApiException('Gemini Interactions ended with status $raw and no content.');
}

/// Collects a turn's model-generated steps verbatim — the carrier behind
/// [LLMMessage.rawInteractionSteps].
///
/// Fed the whole response body (sync) or the assembled steps (stream). Only a
/// turn that called a function carries a replay obligation; a turn without
/// calls keeps nothing (reasoning 03 §5 rule 1). The client's own steps
/// (`user_input`, `function_result`) are never in the carrier — they are
/// rebuilt from history on the next request.
class InteractionsStepsCollector {
  final List<Map<String, dynamic>> _steps = [];
  bool _sawCall = false;

  void feedSteps(Object? steps) {
    if (steps is! List) return;
    for (final step in steps) {
      if (step is! Map) continue;
      final copy = step.cast<String, dynamic>();
      final type = copy['type'];
      if (type == 'function_call') _sawCall = true;
      if (interactionsModelStep(type is String ? type : null)) {
        _steps.add(copy);
      }
    }
  }

  /// The turn's model-generated steps when it called a tool, else null.
  List<Map<String, dynamic>>? get toolTurnSteps =>
      _sawCall && _steps.isNotEmpty ? List.of(_steps) : null;
}
