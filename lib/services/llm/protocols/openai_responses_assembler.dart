import 'dart:convert';
import 'dart:typed_data';

import '../../../core/image_magic.dart';
import '../llm_types.dart';
import 'openai_chat_parsing.dart' show decodeToolArguments, resolveToolCallId;
import 'protocol.dart';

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
