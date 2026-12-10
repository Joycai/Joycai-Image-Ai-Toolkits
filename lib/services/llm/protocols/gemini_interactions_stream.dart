import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../llm_types.dart';
import 'gemini_interactions_payload.dart';
import 'gemini_payload.dart' show GeminiToolCallIds;
import 'openai_chat_parsing.dart' show decodeToolArguments;
import 'protocol.dart';

/// Response parsing for Gemini's Interactions API — the synchronous body
/// ([parseInteractionsResponse]) and the typed SSE event stream
/// ([InteractionsStreamAssembler]). Pure logic, no network: the protocol file
/// owns the HTTP and feeds decoded JSON maps in here.
///
/// The wire's unit is a **step**, not a candidate part: a turn is an ordered
/// list of `thought` / `model_output` / `function_call` steps, streamed as
/// `step.start` → `step.delta`* → `step.stop` per step index, then closed by
/// `interaction.completed` carrying the status and usage.

/// The text of a Content array's text items, joined — thought summaries and
/// model output alike. Non-text items contribute nothing.
String _contentText(Object? content) {
  if (content is! List) return '';
  final buffer = StringBuffer();
  for (final item in content) {
    if (item is Map && item['type'] == 'text' && item['text'] is String) {
      buffer.write(item['text']);
    }
  }
  return buffer.toString();
}

/// One image content item's bytes, or null when it carries no inline `data`
/// (a `uri`-only delivery this round does not download) or the base64 is bad.
Uint8List? _imageBytes(Map item, {LLMLogger? logger}) {
  final data = item['data'];
  if (data is! String || data.isEmpty) {
    if (item['uri'] is String) {
      logger?.call(
        'Interactions image arrived as a uri, not inline data — skipped.',
        level: 'WARN',
      );
    }
    return null;
  }
  try {
    return base64Decode(data);
  } on FormatException catch (e) {
    logger?.call('Interactions image data was not valid base64: $e', level: 'WARN');
    return null;
  }
}

/// The chunks one *whole* step stands for — the synchronous path's view.
/// The stream emits the same content incrementally from deltas instead, and
/// only uses this for nothing: its `step.stop` finalization emits the tool
/// call alone (text and images already went out as deltas).
Iterable<LLMResponseChunk> _wholeStepChunks(Map<String, dynamic> step, {LLMLogger? logger}) sync* {
  switch (step['type']) {
    case 'model_output':
      final content = step['content'];
      if (content is! List) return;
      for (final item in content) {
        if (item is! Map) continue;
        if (item['type'] == 'text' && item['text'] is String) {
          final text = item['text'] as String;
          if (text.isNotEmpty) yield LLMResponseChunk(textPart: text);
        } else if (item['type'] == 'image') {
          final bytes = _imageBytes(item, logger: logger);
          if (bytes != null) yield LLMResponseChunk(imagePart: bytes);
        }
      }
    case 'thought':
      final text = _contentText(step['summary']);
      if (text.isNotEmpty) yield LLMResponseChunk(reasoningPart: text);
    case 'function_call':
      yield LLMResponseChunk(
        toolCallPart: LLMToolCall(
          id: step['id'] is String && (step['id'] as String).isNotEmpty
              ? step['id'] as String
              : GeminiToolCallIds().next(),
          name: step['name'] is String ? step['name'] as String : '',
          arguments: decodeToolArguments(step['arguments'], logger: logger),
        ),
      );
  }
}

/// The metadata an Interactions body or `interaction.completed` event stands
/// for: the usage mapped into the Gemini `usageMetadata` spelling the usage
/// recorder reads, plus the finish in both vocabularies and the interaction's
/// id/model. [status] and [usage] come from the same resource.
Map<String, dynamic> interactionsMetadata(
  Map<String, dynamic> resource, {
  String? status,
  Object? usage,
}) {
  final effectiveStatus =
      status ?? (resource['status'] is String ? resource['status'] as String : null);
  return {
    ...interactionsUsageMetadata(usage ?? resource['usage']),
    if (resource['id'] is String) 'interaction_id': resource['id'],
    if (resource['model'] is String) 'model': resource['model'],
    'finish_reason_raw': ?effectiveStatus,
    'finish_reason': ?interactionsFinishReason(effectiveStatus),
  };
}

/// A terminal status the request cannot continue from — `failed` or
/// `cancelled`. Thrown as an envelope error: the transport succeeded, the
/// interaction itself did not, and a retry would meet the same end.
void _throwOnDeadStatus(String? status, {String? detail}) {
  if (status == 'failed' || status == 'cancelled') {
    throw LLMApiException(
      'Gemini Interactions ended with status $status'
      '${detail != null && detail.isNotEmpty ? ': $detail' : ''}.',
      isEnvelope: true,
    );
  }
}

/// Parses one synchronous Interactions response body into chunks — the same
/// shape `parseGoogleChunks` gives the ③ surface: content chunks first, the
/// metadata (usage + finish) last, so a consumer keeping the last metadata it
/// sees ends up with both.
///
/// The replay carrier is *not* collected here: the protocol feeds the body's
/// `steps` to an [InteractionsStepsCollector] itself, the way ③'s protocol
/// feeds `GeminiModelPartsCollector`.
Iterable<LLMResponseChunk> parseInteractionsResponse(
  Map<String, dynamic> data, {
  LLMLogger? logger,
}) sync* {
  final status = data['status'] is String ? data['status'] as String : null;
  _throwOnDeadStatus(status);

  final steps = data['steps'];
  if (steps is List) {
    for (final step in steps) {
      if (step is! Map) continue;
      yield* _wholeStepChunks(step.cast<String, dynamic>(), logger: logger);
    }
  }

  yield LLMResponseChunk(metadata: interactionsMetadata(data));
}

/// Assembles one Interactions SSE stream into [LLMResponseChunk]s.
///
/// Feed every decoded event map in arrival order; each [feed] returns the
/// chunks that event stands for (usually zero or one). The assembler keeps
/// the per-index step buffers the deltas accumulate into, and at the end
/// [toolTurnSteps] answers the turn's model-generated steps verbatim — the
/// carrier behind [LLMMessage.rawInteractionSteps] — built from the same
/// buffers, so what is replayed is exactly what arrived.
///
/// Event handling follows the official contract:
/// * `step.start` opens a buffer with the step's initial shape (`type`, and a
///   `function_call`'s `name`/`id`);
/// * `step.delta` appends — `text` into the model output's content,
///   `thought_summary` items into the thought's `summary`,
///   `thought_signature` pieces onto the thought's `signature`,
///   `arguments_delta` strings into a per-step argument buffer, `image`
///   whole into the content;
/// * `step.stop` finalizes: a `function_call`'s accumulated arguments are
///   JSON-decoded once and the complete call goes out as [LLMResponseChunk.toolCallPart]
///   (never a fragment — the same guarantee ④'s stream gives);
/// * `interaction.completed` publishes the status and usage as metadata;
/// * `interaction.status_update` watches for `failed`/`cancelled` (thrown)
///   and records a `continuation_token` this round does not use;
/// * `error` throws as an envelope error.
class InteractionsStreamAssembler {
  final LLMLogger? logger;
  final InteractionsStepsCollector _collector = InteractionsStepsCollector();
  final GeminiToolCallIds _callIds = GeminiToolCallIds();

  /// The step being built at each index, in its wire shape.
  final Map<int, Map<String, dynamic>> _steps = {};

  /// Accumulated `arguments_delta` strings per function_call step index.
  final Map<int, StringBuffer> _arguments = {};

  /// Running total of streamed argument characters — progress only, the
  /// same contract as [LLMResponseChunk.toolArgumentChars].
  int _argumentChars = 0;

  /// Whether any recognized event arrived — the stream's `sawChunk` guard.
  bool sawEvent = false;

  /// The last metadata published (usage settles on `interaction.completed`).
  Map<String, dynamic>? lastMetadata;

  /// The turn's model steps when it called a tool, else null.
  List<Map<String, dynamic>>? get toolTurnSteps => _collector.toolTurnSteps;

  InteractionsStreamAssembler({this.logger});

  Iterable<LLMResponseChunk> feed(Map<String, dynamic> event) sync* {
    final type = event['event_type'];
    if (type is! String) return;
    switch (type) {
      case 'error':
        final err = event['error'];
        final msg = err is Map ? err['message'] : err;
        logger?.call('Interactions stream error: $msg', level: 'ERROR');
        throw LLMApiException('Gemini Interactions stream error: $msg', isEnvelope: true);
      case 'interaction.created':
        sawEvent = true;
        return;
      case 'interaction.status_update':
        sawEvent = true;
        final status = event['status'] is String ? event['status'] as String : null;
        _throwOnDeadStatus(status);
        final token = event['continuation_token'];
        if (token is String && token.isNotEmpty) {
          // Recorded, never sent back this round: server-side continuation
          // is a later round. The finish maps to `length`, so a cut reply is
          // marked truncated rather than read as complete.
          lastMetadata = {
            ...?lastMetadata,
            'finish_reason_raw': ?status,
            'finish_reason': ?interactionsFinishReason(status),
            'continuation_token': token,
          };
          yield LLMResponseChunk(metadata: lastMetadata);
        }
        return;
      case 'interaction.completed':
        sawEvent = true;
        final interaction = event['interaction'];
        if (interaction is! Map) return;
        final resource = interaction.cast<String, dynamic>();
        _throwOnDeadStatus(resource['status'] is String ? resource['status'] as String : null);
        lastMetadata = {...?lastMetadata, ...interactionsMetadata(resource)};
        yield LLMResponseChunk(metadata: lastMetadata);
        return;
      case 'step.start':
        sawEvent = true;
        final index = event['index'];
        final step = event['step'];
        if (index is! int || step is! Map) return;
        _steps[index] = _deepCopy(step.cast<String, dynamic>());
        return;
      case 'step.delta':
        sawEvent = true;
        final index = event['index'];
        final delta = event['delta'];
        if (index is! int || delta is! Map) return;
        yield* _applyDelta(index, delta.cast<String, dynamic>());
        return;
      case 'step.stop':
        sawEvent = true;
        final index = event['index'];
        if (index is! int) return;
        yield* _stopStep(index);
        return;
      default:
        // An event this app does not know is not a failure — the wire may
        // grow new ones. Logged and skipped.
        logger?.call('Unknown Interactions event: $type', level: 'DEBUG');
        return;
    }
  }

  Iterable<LLMResponseChunk> _applyDelta(int index, Map<String, dynamic> delta) sync* {
    final step = _steps[index];
    switch (delta['type']) {
      case 'text':
        final text = delta['text'];
        if (text is! String || text.isEmpty) return;
        if (step != null) _appendContent(step, {'type': 'text', 'text': text}, mergeText: true);
        yield LLMResponseChunk(textPart: text);
      case 'thought_summary':
        final item = delta['content'];
        if (item is! Map) return;
        final copy = _deepCopy(item.cast<String, dynamic>());
        if (step != null) {
          final summary = step['summary'];
          if (summary is List) {
            summary.add(copy);
          } else {
            step['summary'] = [copy];
          }
        }
        if (copy['type'] == 'text' && copy['text'] is String) {
          final text = copy['text'] as String;
          if (text.isNotEmpty) yield LLMResponseChunk(reasoningPart: text);
        }
      case 'thought_signature':
        final signature = delta['signature'];
        if (signature is! String || signature.isEmpty || step == null) return;
        // Signature pieces concatenate onto whatever the step already carries.
        step['signature'] = '${step['signature'] is String ? step['signature'] : ''}$signature';
      case 'arguments_delta':
        final piece = delta['arguments'];
        if (piece is! String || piece.isEmpty) return;
        (_arguments[index] ??= StringBuffer()).write(piece);
        _argumentChars += piece.length;
        yield LLMResponseChunk(toolArgumentChars: _argumentChars);
      case 'image':
        final bytes = _imageBytes(delta, logger: logger);
        if (bytes == null) return;
        if (step != null) {
          _appendContent(step, {
            'type': 'image',
            if (delta['mime_type'] is String) 'mime_type': delta['mime_type'],
            'data': delta['data'],
          });
        }
        yield LLMResponseChunk(imagePart: bytes);
      default:
        // Built-in-tool deltas (`tool_search_call`, `tool_search_result`,
        // audio…) — this round declares function tools only. Skipped, not
        // fatal: the step buffers keep whatever `step.start` carried.
        logger?.call('Unhandled Interactions delta: ${delta['type']}', level: 'DEBUG');
    }
  }

  Iterable<LLMResponseChunk> _stopStep(int index) sync* {
    final step = _steps.remove(index);
    if (step == null) return;
    if (step['type'] == 'function_call') {
      final buffered = _arguments.remove(index)?.toString();
      // The accumulated string becomes the decoded object in the carrier —
      // the wire's FunctionCallStep.arguments is an object, and the replay
      // must resend the step in its wire shape, not as streamed fragments.
      final arguments = decodeToolArguments(buffered ?? step['arguments'], logger: logger);
      step['arguments'] = arguments;
      final id = step['id'];
      yield LLMResponseChunk(
        toolCallPart: LLMToolCall(
          id: id is String && id.isNotEmpty ? id : _callIds.next(),
          name: step['name'] is String ? step['name'] as String : '',
          arguments: arguments,
        ),
      );
    }
    _collector.feedSteps([step]);
  }

  /// Appends a content item to a `model_output` step's `content`, merging a
  /// text item into a trailing text item so the carrier holds one text block
  /// per contiguous run — the shape a synchronous body would have carried.
  void _appendContent(
    Map<String, dynamic> step,
    Map<String, dynamic> item, {
    bool mergeText = false,
  }) {
    final content = step['content'];
    final list = content is List ? content : (step['content'] = <dynamic>[]);
    if (mergeText && list.isNotEmpty) {
      final last = list.last;
      if (last is Map && last['type'] == 'text' && last['text'] is String) {
        last['text'] = '${last['text']}${item['text']}';
        return;
      }
    }
    list.add(item);
  }

  Map<String, dynamic> _deepCopy(Map<String, dynamic> map) =>
      (jsonDecode(jsonEncode(map)) as Map).cast<String, dynamic>();
}

/// The chunks carried by one SSE line of an Interactions stream — empty for
/// lines with no payload. The same tolerant framing as ③'s
/// `geminiChunksFromSseLine`: named `event:` lines skipped, the optional space
/// after `data:` honoured, unparseable lines ignored as relay noise. An
/// `error` event still throws — that is the request failing, not noise.
Iterable<LLMResponseChunk> interactionsChunksFromSseLine(
  String line,
  InteractionsStreamAssembler assembler,
) {
  if (line.startsWith('event:')) return const [];
  final payload = sseDataPayload(line);
  if (payload == null) return const [];
  final Object? decoded;
  try {
    decoded = jsonDecode(payload);
  } on FormatException {
    return const [];
  }
  if (decoded is! Map) return const [];
  return assembler.feed(decoded.cast<String, dynamic>());
}
