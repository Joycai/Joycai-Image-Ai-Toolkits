import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../../../core/image_magic.dart';
import '../image_compression.dart';
import '../llm_debug_logger.dart';
import '../llm_types.dart';
import '../responses_session_scope.dart';
import 'openai_chat_parsing.dart' show decodeToolArguments, resolveToolCallId;
import 'protocol.dart';

part 'openai_responses_session.dart';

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

/// The `POST /responses` body for [target].
///
/// Rules that fail silently when broken (protocol 02 §7.1):
/// * `instructions` always, even `""`;
/// * `store: false` by default. The model's server session opt-in allows
///   storage and resumes only a verified Responses history prefix;
/// * function tools flat with an explicit `strict: false` — omitted, the
///   official host promotes the tool to strict and rewrites every schema
///   with optional fields into an "all required or 400" contract;
/// * `tool_choice` only beside function tools;
/// * `max_output_tokens` only when the caller capped the output;
/// * `include: ["reasoning.encrypted_content"]` only where the vendor
///   declares it needs asking.
Map<String, dynamic> buildResponsesPayload(
  LLMTarget target,
  List<LLMMessage> history, {
  Map<String, dynamic>? options,
  required bool isStreaming,
  List<LLMTool>? tools,
}) {
  return _ResponsesRequest(
    target,
    history,
    isStreaming: isStreaming,
    options: options,
    tools: tools,
  ).payload;
}

Map<String, dynamic> _buildResponsesPayload(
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

/// One function call under construction, keyed by `output_index`.
class _PendingResponsesCall {
  String callId = '';
  String name = '';
  final StringBuffer deltas = StringBuffer();

  /// The whole arguments string from `function_call_arguments.done` or the
  /// finished item. Wins over [deltas] whenever it arrived.
  String? whole;
}

/// Turns Responses stream events into chunks — pure, so every rule is
/// pinned without a socket (the `AnthropicStreamAssembler` pattern).
///
/// Reads (protocol 02 §7.2):
/// * text from `response.output_text.delta` (only `delta`: the
///   `obfuscation` padding beside it is noise), reasoning from
///   `response.reasoning_summary_text.delta` and
///   `response.reasoning_text.delta`;
/// * function calls grouped by **`output_index`** — some relays drop
///   `item_id` from the delta events — with the whole string from
///   `function_call_arguments.done` / `output_item.done` beating the
///   accumulated deltas; a host that sends only one of the two still yields
///   the whole call;
/// * the replay carrier straight from `output_item.done` (reasoning,
///   function_call, message — never a server tool's item), not rebuilt from
///   deltas;
/// * the terminal event: `response.completed`, `response.incomplete`
///   (`max_output_tokens` → `length`, `content_filter` → `content_filter`,
///   which `LLMService` turns into the failure), `response.failed` / `error`
///   / a bare `{error}` → [LLMApiException].
///
/// The synchronous path replays its body's `output[]` through the same class
/// ([responsesResponseFromBody]), so the two cannot disagree.
class ResponsesStreamAssembler {
  /// The `reasoning.effort` this request sent, for the echo comparison — or
  /// null when it sent none, in which case nothing is compared.
  final String? sentEffort;

  /// Names the request in thrown errors (already redacted).
  final String requestLabel;

  final LLMLogger? logger;
  final bool acceptHostedImages;

  ResponsesStreamAssembler({
    this.acceptHostedImages = false,
    this.sentEffort,
    this.requestLabel = 'OpenAI Responses API',
    this.logger,
  });

  final Map<int, _PendingResponsesCall> _calls = {};
  final Map<int, Map<String, dynamic>> _items = {};
  final Map<int, String> _imageResults = {};
  final Set<int> _completedImageCalls = {};
  final Set<int> _textStreamed = {};
  final Set<int> _reasoningStreamed = {};

  bool _sawEvent = false;
  bool _sawOutput = false;
  bool _sawHostedImageActivity = false;

  /// Whether a `refusal` content part arrived, by event or inside an item.
  bool _refused = false;
  final StringBuffer _refusal = StringBuffer();
  bool _terminal = false;

  /// Argument characters received across every call, for
  /// [LLMResponseChunk.toolArgumentChars].
  int _toolArgumentChars = 0;
  String? _finishReason;
  String? _finishRaw;
  Map<String, dynamic>? _usage;
  List<Map<String, dynamic>>? _rewrites;

  /// Whether a single protocol event arrived.
  bool get sawEvent => _sawEvent;
  bool get receivedTerminal => _terminal;

  static int _index(Map<String, dynamic> event) {
    final raw = event['output_index'];
    return raw is num ? raw.toInt() : -1;
  }

  /// Consume one decoded `data:` payload; returns what became deliverable.
  List<LLMResponseChunk> feed(Map<String, dynamic> event) {
    final type = event['type'];
    if (type is! String) {
      // A bare `{error: …}` with no event type is a relay's failure
      // envelope inside the stream.
      if (event['error'] != null) {
        _sawEvent = true;
        throwIfEnvelopeError(event);
      }
      return const [];
    }
    _sawEvent = true;
    switch (type) {
      case 'response.output_text.delta':
        final delta = event['delta'];
        if (delta is! String || delta.isEmpty) return const [];
        _sawOutput = true;
        _textStreamed.add(_index(event));
        return [LLMResponseChunk(textPart: delta)];

      // A refusal is not reply text: it ends the turn as `content_filter`,
      // like ④'s `refusal`, and LLMService fails the request after recording
      // usage. The text is kept only for the log line.
      case 'response.refusal.delta':
        final delta = event['delta'];
        _refused = true;
        if (delta is String) _refusal.write(delta);
        return [LLMResponseChunk()];

      case 'response.refusal.done':
        final whole = event['refusal'];
        _refused = true;
        if (whole is String) {
          _refusal
            ..clear()
            ..write(whole);
        }
        return const [];

      case 'response.reasoning_summary_text.delta':
      case 'response.reasoning_text.delta':
        final delta = event['delta'];
        if (delta is! String || delta.isEmpty) return const [];
        _sawOutput = true;
        _reasoningStreamed.add(_index(event));
        return [LLMResponseChunk(reasoningPart: delta)];

      case 'response.output_item.added':
        final item = event['item'];
        if (acceptHostedImages && item is Map && item['type'] == 'image_generation_call') {
          _sawHostedImageActivity = true;
          return [LLMResponseChunk()];
        }
        if (item is Map && item['type'] == 'function_call') {
          final call = _calls.putIfAbsent(_index(event), _PendingResponsesCall.new);
          call.callId = item['call_id']?.toString() ?? call.callId;
          call.name = item['name']?.toString() ?? call.name;
          _sawOutput = true;
          // Keepalive: a call buffers until it is whole, and the consumer's
          // idle guard resets only on chunks it receives.
          return [LLMResponseChunk()];
        }
        return const [];

      case 'response.function_call_arguments.delta':
        final delta = event['delta'];
        final call = _calls.putIfAbsent(_index(event), _PendingResponsesCall.new);
        if (delta is String) {
          call.deltas.write(delta);
          _toolArgumentChars += delta.length;
        }
        _sawOutput = true;
        // Keepalive and progress in one: the call is still buffering.
        return [LLMResponseChunk(toolArgumentChars: _toolArgumentChars)];

      case 'response.function_call_arguments.done':
        final args = event['arguments'];
        final call = _calls.putIfAbsent(_index(event), _PendingResponsesCall.new);
        if (args is String) call.whole = args;
        _sawOutput = true;
        return const [];

      case 'response.output_item.done':
        final raw = event['item'];
        if (raw is! Map) return const [];
        return _itemDone(_index(event), raw.cast<String, dynamic>());

      case 'response.image_generation_call.in_progress':
      case 'response.image_generation_call.generating':
      case 'response.image_generation_call.partial_image':
        _sawHostedImageActivity |= acceptHostedImages;
        return [LLMResponseChunk()];
      case 'response.image_generation_call.completed':
        _sawHostedImageActivity |= acceptHostedImages;
        return acceptHostedImages && _completedImageCalls.add(_index(event))
            ? [_imageEvidence()]
            : [LLMResponseChunk()];

      case 'response.completed':
      case 'response.incomplete':
        _readTerminal(event['response'], type);
        return _completedImageCalls.isNotEmpty ? [_imageEvidence()] : const [];

      case 'response.failed':
        _terminal = true;
        final response = event['response'];
        if (response is Map) _readTerminalEvidence(response);
        final error = response is Map ? response['error'] : null;
        final message = error is Map
            ? '${error['message'] ?? error}'
                  '${error['code'] == null ? '' : ' (${error['code']})'}'
            : 'no error detail';
        final failure = '$requestLabel reported the response as failed: $message';
        if (_completedImageCalls.isNotEmpty) {
          throw LLMHostedImageDeliveryFailed(failure, _hostedImageUsage());
        }
        throw LLMApiException(failure, isEnvelope: true);

      case 'error':
        _terminal = true;
        final code = event['code'];
        throw LLMApiException(
          '$requestLabel stream error: ${event['message'] ?? event}'
          '${code == null ? '' : ' ($code)'}',
          isEnvelope: true,
        );

      default:
        return const [];
    }
  }

  List<LLMResponseChunk> _itemDone(int index, Map<String, dynamic> item) {
    final chunks = <LLMResponseChunk>[];
    switch (item['type']) {
      case 'image_generation_call':
        final countBefore = _completedImageCalls.length;
        _recordImage(index, item);
        if (_completedImageCalls.length > countBefore) {
          chunks.add(_imageEvidence());
        }
      case 'function_call':
        final call = _calls.putIfAbsent(index, _PendingResponsesCall.new);
        call.callId = item['call_id']?.toString() ?? call.callId;
        call.name = item['name']?.toString() ?? call.name;
        final args = item['arguments'];
        if (args is String) call.whole = args;
        _sawOutput = true;
        _items[index] = _copy(item);
      case 'message':
        _items[index] = _copy(item);
        // A message the server itself marked completed is the model's answer
        // even when its text is empty: after a tool delivered the result
        // (submit_prompt), GPT-5.x ends the turn with an empty `final_answer`.
        // The broken 200 the no-content check exists for carries no item.
        if (item['status'] == 'completed') _sawOutput = true;
        final refusal = _refusalText(item);
        if (refusal != null) {
          _refused = true;
          if (_refusal.isEmpty) _refusal.write(refusal);
        }
        // A host that sent the item without its text deltas still delivers
        // the text.
        if (!_textStreamed.contains(index)) {
          final text = _messageText(item);
          if (text.isNotEmpty) {
            _sawOutput = true;
            chunks.add(LLMResponseChunk(textPart: text));
          }
        }
      case 'reasoning':
        _items[index] = _copy(item);
        if (!_reasoningStreamed.contains(index)) {
          final text = _reasoningText(item);
          if (text.isNotEmpty) {
            _sawOutput = true;
            chunks.add(LLMResponseChunk(reasoningPart: text));
          }
        }
      default:
        // Server tools (`web_search_call` …) ran upstream; they are not
        // replayed, and the answer they fed arrives as a message item.
        break;
    }
    return chunks;
  }

  void _recordImage(int index, Map item) {
    if (!acceptHostedImages || item['type'] != 'image_generation_call') return;
    _sawHostedImageActivity = true;
    final status = item['status'];
    final result = item['result'];
    if (status == 'completed') _completedImageCalls.add(index);
    if ((status == 'completed' || status == null) && result is String && result.isNotEmpty) {
      _completedImageCalls.add(index);
      _imageResults[index] = result;
    }
  }

  LLMResponseChunk _imageEvidence() => LLMResponseChunk(metadata: _hostedImageUsage());

  Map<String, dynamic> _hostedImageUsage() => {
    ...?_usage,
    responsesHostedImagesKey: _completedImageCalls.length,
  };

  void _readTerminalEvidence(Map response) {
    final output = response['output'];
    if (output is List) {
      for (final (index, item) in output.indexed) {
        if (item is Map) _recordImage(index, item);
      }
    }
    final usage = response['usage'];
    if (usage is Map) _usage = responsesUsageMetadata(usage.cast<String, dynamic>());
  }

  void _readTerminal(Object? raw, String type) {
    _terminal = true;
    final response = raw is Map ? raw.cast<String, dynamic>() : const <String, dynamic>{};
    _readTerminalEvidence(response);

    final details = response['incomplete_details'];
    final reason = details is Map ? details['reason']?.toString() : null;
    if (type == 'response.incomplete' || reason != null) {
      _finishRaw = reason ?? 'incomplete';
      _finishReason = reason == contentFilterFinishReason ? contentFilterFinishReason : 'length';
    } else {
      _finishReason = 'stop';
    }

    // Echo comparison (errors 06 §4.1): report, never retry; a missing echo
    // says nothing.
    final reasoning = response['reasoning'];
    final echoed = reasoning is Map ? reasoning['effort'] : null;
    if (sentEffort != null && echoed is String && echoed != sentEffort) {
      _rewrites = [
        {'field': 'reasoning.effort', 'sent': sentEffort, 'echoed': echoed},
      ];
      logger?.call(
        'The endpoint changed reasoning.effort from "$sentEffort" to '
        '"$echoed" — the request ran with a different reasoning level than '
        'configured.',
        level: 'WARN',
      );
    }
  }

  /// The closing chunks: whole calls, the replay carrier, metadata. Throws
  /// where the stream cannot be delivered as a turn.
  List<LLMResponseChunk> finish() {
    if (!_sawEvent) {
      throw LLMApiException(
        '$requestLabel stream ended without a single event — the base URL may '
        'point at something that is not this API, or the relay answered with '
        'an empty stream.',
        isNonJsonBody: true,
      );
    }

    var streamIncomplete = false;
    if (!_terminal) {
      // Ends without response.completed happen (protocol 02 §7.2). Text is
      // delivered, marked as truncated like ①'s cut stream; a turn with
      // calls is not — nothing proves the batch was whole.
      if (_sawHostedImageActivity || _calls.isNotEmpty) {
        throw LLMApiException(
          '$requestLabel stream closed without a terminal event while tool calls were '
          'in flight. The incomplete tool results cannot be delivered.',
        );
      }
      logger?.call(
        'The Responses stream closed without a terminal event — the reply was '
        'probably cut off in transit. Treating it as truncated.',
        level: 'WARN',
      );
      _finishReason = 'length';
      streamIncomplete = true;
    }

    if (_refused) {
      _finishReason = contentFilterFinishReason;
      _finishRaw = 'refusal';
      logger?.call(
        'The model refused (Responses refusal part): ${_refusal.toString()}',
        level: 'WARN',
      );
    }

    final chunks = <LLMResponseChunk>[];
    for (final index in _imageResults.keys.toList()..sort()) {
      if (_finishReason == contentFilterFinishReason) break;
      try {
        final bytes = base64Decode(_imageResults[index]!);
        if (imageMimeFromBytes(bytes) != null) {
          _sawOutput = true;
          chunks.add(LLMResponseChunk(imagePart: bytes));
        }
      } on FormatException {
        // An invalid result cannot be shown as a generated image.
      }
    }
    final undeliveredImages = _completedImageCalls.length - chunks.length;
    if (_finishReason != contentFilterFinishReason &&
        _completedImageCalls.isNotEmpty &&
        chunks.isEmpty &&
        _calls.isEmpty &&
        _textStreamed.isEmpty &&
        !_items.values.any((item) => _messageText(item).isNotEmpty)) {
      throw LLMHostedImageDeliveryFailed(
        '$requestLabel completed an image call without a usable image.',
        _hostedImageUsage(),
      );
    }
    if (!_sawOutput && _finishReason != 'length' && _finishReason != contentFilterFinishReason) {
      throw LLMApiException(
        '$requestLabel returned no content — no image, text, reasoning or function '
        'calls (usage: ${_usage ?? 'none'}).',
      );
    }

    final indices = _calls.keys.toList()..sort();
    final calls = <LLMToolCall>[];
    for (final index in indices) {
      final pending = _calls[index]!;
      calls.add(
        LLMToolCall(
          id: resolveToolCallId(pending.callId, index < 0 ? calls.length : index),
          name: pending.name,
          arguments: decodeToolArguments(
            pending.whole ?? pending.deltas.toString(),
            logger: logger,
          ),
        ),
      );
    }
    for (final call in calls) {
      chunks.add(LLMResponseChunk(toolCallPart: call));
    }

    // The carrier stands for the calls only if it contains every one of them;
    // a call assembled from deltas alone has no item to replay, and verbatim
    // reasoning without its call would break the pairing.
    if (calls.isNotEmpty) {
      final ordered = [for (final i in (_items.keys.toList()..sort())) _items[i]!];
      final itemCallIds = {
        for (final item in ordered)
          if (item['type'] == 'function_call') item['call_id']?.toString(),
      };
      if (calls.every((c) => itemCallIds.contains(c.id))) {
        chunks.add(LLMResponseChunk(rawResponseItems: ordered));
      }
    }

    chunks.add(
      LLMResponseChunk(
        metadata: {
          ...?_usage,
          if (undeliveredImages > 0) responsesUndeliveredImagesKey: undeliveredImages,
          if (_completedImageCalls.isNotEmpty)
            responsesHostedImagesKey: _completedImageCalls.length,
          'finish_reason': calls.isNotEmpty && _finishReason == 'stop'
              ? 'tool_calls'
              : _finishReason,
          'finish_reason_raw': ?_finishRaw,
          if (streamIncomplete) 'stream_incomplete': true,
          'wire_rewrites': ?_rewrites,
        },
      ),
    );
    return chunks;
  }

  static Map<String, dynamic> _copy(Map<String, dynamic> item) =>
      (jsonDecode(jsonEncode(item)) as Map).cast<String, dynamic>();

  static String _messageText(Map<String, dynamic> item) {
    final content = item['content'];
    if (content is! List) return '';
    final buffer = StringBuffer();
    for (final part in content) {
      if (part is! Map || part['type'] == 'refusal') continue;
      final text = part['text'];
      if (text is String) buffer.write(text);
    }
    return buffer.toString();
  }

  /// The text of the item's `{type: "refusal", refusal}` part, `''` for one
  /// without text, or null when the item holds no refusal.
  static String? _refusalText(Map<String, dynamic> item) {
    final content = item['content'];
    if (content is! List) return null;
    for (final part in content) {
      if (part is Map && part['type'] == 'refusal') {
        final text = part['refusal'];
        return text is String ? text : '';
      }
    }
    return null;
  }

  static String _reasoningText(Map<String, dynamic> item) {
    final texts = <String>[];
    for (final key in const ['summary', 'content']) {
      final list = item[key];
      if (list is! List) continue;
      for (final part in list) {
        final text = part is Map ? part['text'] : null;
        if (text is String && text.isNotEmpty) texts.add(text);
      }
      if (texts.isNotEmpty) break;
    }
    return texts.join('\n\n');
  }
}

/// A Responses `usage` block in the shape `LLMService` records: ①'s
/// spellings, so the recorder needs no branch of its own.
///
/// `input_tokens_details.cached_tokens` is a subset of `input_tokens`, as
/// ①'s `cached_tokens` is of `prompt_tokens`; `output_tokens` already counts
/// reasoning (`output_tokens_details.reasoning_tokens` is a breakdown).
Map<String, dynamic> responsesUsageMetadata(Map<String, dynamic> usage) {
  final input = usage['input_tokens'];
  final output = usage['output_tokens'];
  final inputDetails = usage['input_tokens_details'];
  final outputDetails = usage['output_tokens_details'];
  final cached = inputDetails is Map ? inputDetails['cached_tokens'] : null;
  final reasoning = outputDetails is Map ? outputDetails['reasoning_tokens'] : null;
  return {
    'prompt_tokens': ?input,
    'completion_tokens': ?output,
    'total_tokens': ?usage['total_tokens'],
    if (cached != null) 'prompt_tokens_details': {'cached_tokens': cached},
    if (reasoning != null) 'completion_tokens_details': {'reasoning_tokens': reasoning},
  };
}

/// A synchronous Responses body as an [LLMResponse], through the stream
/// assembler: every output item is fed as its `output_item.done`, then the
/// body itself as the terminal event its `status` names.
LLMResponse responsesResponseFromBody(
  Map<String, dynamic> body, {
  bool acceptHostedImages = false,
  required String modelId,
  String? sentEffort,
  String requestLabel = 'OpenAI Responses API',
  LLMLogger? logger,
  ResponsesSessionLink? Function(
    Map<String, dynamic>,
    String,
    List<LLMToolCall>,
    List<Map<String, dynamic>>?,
  )?
  sessionLink,
}) {
  final assembler = ResponsesStreamAssembler(
    acceptHostedImages: acceptHostedImages,
    sentEffort: sentEffort,
    requestLabel: requestLabel,
    logger: logger,
  );
  final chunks = <LLMResponseChunk>[];
  final output = body['output'];
  if (output is List) {
    for (var i = 0; i < output.length; i++) {
      final item = output[i];
      if (item is! Map) continue;
      chunks.addAll(
        assembler.feed({'type': 'response.output_item.done', 'output_index': i, 'item': item}),
      );
    }
  }
  final status = body['status'];
  chunks.addAll(
    assembler.feed({
      'type': switch (status) {
        'failed' => 'response.failed',
        'incomplete' => 'response.incomplete',
        _ => 'response.completed',
      },
      'response': body,
    }),
  );
  chunks.addAll(assembler.finish());

  final text = StringBuffer();
  final reasoning = StringBuffer();
  final calls = <LLMToolCall>[];
  final images = <Uint8List>[];
  List<Map<String, dynamic>>? items;
  Map<String, dynamic> metadata = const {};
  for (final chunk in chunks) {
    if (chunk.textPart != null) text.write(chunk.textPart);
    if (chunk.reasoningPart != null) {
      if (reasoning.isNotEmpty) reasoning.write('\n\n');
      reasoning.write(chunk.reasoningPart);
    }
    if (chunk.toolCallPart != null) calls.add(chunk.toolCallPart!);
    if (chunk.imagePart != null) images.add(chunk.imagePart!);
    if (chunk.rawResponseItems != null) items = chunk.rawResponseItems;
    if (chunk.metadata != null) metadata = chunk.metadata!;
  }
  return LLMResponse(
    text: text.toString(),
    generatedImages: images,
    metadata: metadata,
    reasoningContent: reasoning.isEmpty ? null : reasoning.toString(),
    rawResponseItems: items,
    responsesSession: sessionLink?.call(body, text.toString(), calls, items),
    // The producer of the items, which are replayed only to the same model.
    rawThinkingModelId: items == null ? null : modelId,
    toolCalls: calls,
  );
}

/// OpenAI `POST {base}/responses` — the ② chat wire, served by the same base
/// URL and bearer auth as ①.
class OpenAIResponsesProtocol implements ChatProtocol {
  static const String _apiName = 'OpenAI Responses API';

  @override
  bool get streamingDeclaresTools => true;

  @override
  Future<LLMResponse> generate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    final config = target.config;
    final url = Uri.parse(openaiResponsesUrl(config.endpoint));
    logger?.call('Preparing OpenAI Responses request to: ${url.host}', level: 'DEBUG');
    final headers = target.headers();
    final request = _ResponsesRequest(
      target,
      history,
      options: options,
      isStreaming: false,
      tools: tools,
    );
    final payload = request.payload;

    final client = config.createClient();
    LLMDebugLog? debugFile;
    try {
      if (LLMDebugLogger.enabled) {
        debugFile = await LLMDebugLogger.startLog(config.modelId, 'OpenAI (Responses)', {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
      }
      final response = await http.Response.fromStream(
        await _send(client, url, headers, request, options, logger, debugFile),
      );
      if (debugFile != null) {
        await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(debugFile, 'Body: ${response.body}');
      }
      final data = decodeJsonBody(response, apiName: _apiName, checkEnvelope: false);
      if (request.historyDigest != null &&
          _unsupportedResponsesSession(_responsesErrorField(data))) {
        throw LLMServerSessionUnsupported(null);
      }
      final acceptHostedImages = offersResponsesImageGeneration(target, options);
      if (!acceptHostedImages || data['status'] != 'failed') throwIfEnvelopeError(data);
      return responsesResponseFromBody(
        data,
        acceptHostedImages: acceptHostedImages,
        modelId: config.modelId,
        sentEffort: (payload['reasoning'] as Map?)?['effort'] as String?,
        requestLabel: '$_apiName (${redactUrl(url)})',
        logger: logger,
        sessionLink: request.replayLink,
      );
    } finally {
      client.close();
      await LLMDebugLogger.finish(debugFile);
    }
  }

  @override
  Stream<LLMResponseChunk> generateStream(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async* {
    final config = target.config;
    final url = Uri.parse(openaiResponsesUrl(config.endpoint));
    logger?.call('Starting OpenAI Responses stream: ${url.host}', level: 'DEBUG');
    final headers = target.headers();
    final request = _ResponsesRequest(
      target,
      history,
      options: options,
      isStreaming: true,
      tools: tools,
    );

    final payload = request.payload;

    final client = config.createClient();
    LLMDebugLog? debugFile;
    if (LLMDebugLogger.enabled) {
      debugFile = await LLMDebugLogger.startLog(config.modelId, 'OpenAI (Responses Stream)', {
        'url': redactUrl(url),
        'headers': headers,
        'body': payload,
      });
    }

    final http.StreamedResponse response;
    try {
      response = await _send(client, url, headers, request, options, logger, debugFile);
    } catch (_) {
      client.close();
      await LLMDebugLogger.finish(debugFile);
      rethrow;
    }

    if (response.statusCode != 200) {
      try {
        final body = await response.stream.bytesToString();
        await LLMDebugLogger.appendLine(debugFile, 'Error Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(debugFile, 'Error Body: $body');
        throw LLMApiException(
          '$_apiName Stream Request failed: ${response.statusCode} '
          '(${redactUrl(url)}) - '
          '${body.length > 500 ? '${body.substring(0, 500)}…' : body}',
          statusCode: response.statusCode,
          retryAfter: parseRetryAfter(response.headers),
        );
      } finally {
        client.close();
        await LLMDebugLogger.finish(debugFile);
      }
    }
    await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');

    final assembler = ResponsesStreamAssembler(
      acceptHostedImages: offersResponsesImageGeneration(target, options),
      sentEffort: (payload['reasoning'] as Map?)?['effort'] as String?,
      requestLabel: '$_apiName (${redactUrl(url)})',
      logger: logger,
    );

    final text = StringBuffer();
    Map<String, dynamic>? completed;
    try {
      await for (final line
          in response.stream.transform(utf8.decoder).transform(const LineSplitter())) {
        if (debugFile != null && line.isNotEmpty) {
          await LLMDebugLogger.appendStreamLine(debugFile, line);
        }
        // The `event:` line repeats the payload's own `type`.
        if (line.startsWith('event:')) continue;
        final data = sseDataPayload(line);
        if (data == null) continue;
        Map<String, dynamic>? event;
        try {
          final decoded = jsonDecode(data);
          if (decoded is Map<String, dynamic>) event = decoded;
        } catch (_) {
          continue; // Non-JSON SSE noise.
        }
        if (event == null) continue;
        if (request.historyDigest != null &&
            _unsupportedResponsesSession(_responsesEventError(event))) {
          throw LLMServerSessionUnsupported(null);
        }
        if (request.historyDigest != null && event['type'] == 'response.completed') {
          final body = event['response'];
          if (body is Map<String, dynamic>) completed = body;
        }
        for (final chunk in assembler.feed(event)) {
          if (request.historyDigest != null && chunk.textPart != null) text.write(chunk.textPart);
          yield chunk;
        }
        if (assembler.acceptHostedImages && assembler.receivedTerminal) break;
      }
    } finally {
      client.close();
      await LLMDebugLogger.finish(debugFile);
    }

    // Outside the finally: a stream that died mid-call must fail, not deliver.
    final finalChunks = assembler.finish();
    final calls = <LLMToolCall>[];
    List<Map<String, dynamic>>? items;
    for (final chunk in finalChunks) {
      if (request.historyDigest != null) {
        if (chunk.textPart != null) text.write(chunk.textPart);
        if (chunk.toolCallPart != null) calls.add(chunk.toolCallPart!);
        items = chunk.rawResponseItems ?? items;
      }
      yield chunk;
    }
    yield LLMResponseChunk(
      isDone: true,
      responsesSession: request.replayLink(completed ?? const {}, text.toString(), calls, items),
    );
  }

  Future<http.StreamedResponse> _send(
    http.Client client,
    Uri url,
    Map<String, String> headers,
    _ResponsesRequest request,
    Map<String, dynamic>? options,
    LLMLogger? logger,
    LLMDebugLog? debugFile,
  ) async {
    Future<http.StreamedResponse> send(Map<String, dynamic> payload) => client.send(
      trackBodySent(
        buildJsonRequest(
          'POST',
          url,
          headers: headers,
          body: jsonEncode(payload),
          options: options,
        ),
        options,
      ),
    );

    var payload = request.payload;
    while (true) {
      final response = await send(payload);
      final mayHaveStaleAnchor = response.statusCode == 400 || response.statusCode == 404;
      if (payload['store'] != true || response.statusCode < 400) {
        return response;
      }
      final bytes = await response.stream.toBytes();
      final error = _responsesError(bytes);
      final unsupported = _unsupportedResponsesSession(error);
      final previousId = payload['previous_response_id'];
      final retry =
          !unsupported &&
          mayHaveStaleAnchor &&
          previousId is String &&
          _rejectedResponsesAnchor(error, previousId);
      if (debugFile != null && (unsupported || retry)) {
        await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(
          debugFile,
          'Body: ${utf8.decode(bytes, allowMalformed: true)}',
        );
      }
      if (unsupported) throw LLMServerSessionUnsupported(response.statusCode);
      if (retry) {
        logger?.call(
          'Stored Responses turn unavailable. Replaying conversation history.',
          level: 'WARN',
        );
        payload = request.fullPayload;
        await LLMDebugLogger.appendRetryRequest(debugFile, {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
        continue;
      }
      return http.StreamedResponse(
        Stream.value(bytes),
        response.statusCode,
        headers: response.headers,
        request: response.request,
        reasonPhrase: response.reasonPhrase,
      );
    }
  }
}

/// The Responses request address for base [base] — shared with the channel
/// editor's address preview.
String openaiResponsesUrl(String base) => '${trimBaseUrl(base)}/responses';
