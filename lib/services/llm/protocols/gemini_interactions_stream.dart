import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../llm_types.dart';
import 'gemini_interactions_payload.dart';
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

/// Content already present in a synchronous step or an SSE `step.start`.
/// The stream emits function calls only after `step.stop`.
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
      final id = step['id'];
      final name = step['name'];
      final arguments = step['arguments'];
      if (id is! String || id.isEmpty || name is! String || name.isEmpty || arguments is! Map) {
        throw LLMApiException('Gemini Interactions returned a malformed function call.');
      }
      yield LLMResponseChunk(
        toolCallPart: LLMToolCall(id: id, name: name, arguments: arguments.cast<String, dynamic>()),
      );
  }
}

/// The metadata an Interactions body or `interaction.completed` event stands
/// for: the usage mapped into the Gemini `usageMetadata` spelling the usage
/// recorder reads, plus the finish in both vocabularies and the interaction's
/// id/model.
Map<String, dynamic> interactionsMetadata(Map<String, dynamic> resource) {
  final status = resource['status'];
  final effectiveStatus = status is String ? status : null;
  return {
    ...interactionsUsageMetadata(resource['usage']),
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
  final Map<int, Map<String, dynamic>> _completedSteps = {};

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
  List<Map<String, dynamic>>? get toolTurnSteps {
    final indexes = _completedSteps.keys.toList()..sort();
    return (InteractionsStepsCollector()
          ..feedSteps([for (final index in indexes) _completedSteps[index]!]))
        .toolTurnSteps;
  }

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
        final token = status == 'requires_continuation' ? event['continuation_token'] : null;
        yield _mergeMetadata({
          ...interactionsUsageMetadata(event['usage']),
          if (status != null && status != 'in_progress') ...{
            'finish_reason_raw': status,
            'finish_reason': interactionsFinishReason(status),
          },
          if (token is String && token.isNotEmpty) 'continuation_token': token,
        });
        return;
      case 'interaction.completed':
        sawEvent = true;
        final interaction = event['interaction'];
        if (interaction is! Map) return;
        final resource = interaction.cast<String, dynamic>();
        _throwOnDeadStatus(resource['status'] is String ? resource['status'] as String : null);
        yield _mergeMetadata(interactionsMetadata(resource));
        return;
      case 'step.start':
        sawEvent = true;
        final index = event['index'];
        final step = event['step'];
        if (index is! int || step is! Map) return;
        final copy = _deepCopy(step.cast<String, dynamic>());
        _steps[index] = copy;
        if (copy['type'] != 'function_call') {
          yield* _wholeStepChunks(copy, logger: logger);
        }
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
        if (event['usage'] is Map) {
          yield _mergeMetadata(interactionsUsageMetadata(event['usage']));
        }
        return;
      default:
        // An event this app does not know is not a failure — the wire may
        // grow new ones. Logged and skipped.
        logger?.call('Unknown Interactions event: $type', level: 'DEBUG');
        return;
    }
  }

  LLMResponseChunk _mergeMetadata(Map<String, dynamic> metadata) {
    lastMetadata = {...?lastMetadata, ...metadata};
    return LLMResponseChunk(metadata: lastMetadata);
  }

  /// An interrupted tool turn must not reach the caller as an executable batch.
  LLMResponseChunk? finish() {
    final status = lastMetadata?['finish_reason_raw'];
    if (_steps.isEmpty &&
        const {
          'completed',
          'requires_action',
          'incomplete',
          'requires_continuation',
        }.contains(status)) {
      return null;
    }
    if (_completedSteps.values.any((step) => step['type'] == 'function_call') ||
        _steps.values.any((step) => step['type'] == 'function_call')) {
      throw LLMApiException('Gemini Interactions disconnected before the tool turn finished.');
    }
    return _mergeMetadata({'finish_reason': 'length', 'stream_incomplete': true});
  }

  Iterable<LLMResponseChunk> _applyDelta(int index, Map<String, dynamic> delta) sync* {
    final step = _steps[index];
    if (step == null) return;
    switch (delta['type']) {
      case 'text':
        final text = delta['text'];
        if (step['type'] != 'model_output' || text is! String || text.isEmpty) return;
        _appendContent(step, {'type': 'text', 'text': text}, mergeText: true);
        yield LLMResponseChunk(textPart: text);
      case 'thought_summary':
        final item = delta['content'];
        if (item is! Map) return;
        final copy = _deepCopy(item.cast<String, dynamic>());
        final summary = step['summary'] ??= <dynamic>[];
        if (summary is List) summary.add(copy);
        if (copy['type'] == 'text' && copy['text'] is String) {
          final text = copy['text'] as String;
          if (text.isNotEmpty) yield LLMResponseChunk(reasoningPart: text);
        }
      case 'thought_signature':
        final signature = delta['signature'];
        if (signature is! String || signature.isEmpty) return;
        // Signature pieces concatenate onto whatever the step already carries.
        step['signature'] = '${step['signature'] is String ? step['signature'] : ''}$signature';
      case 'arguments_delta':
        final piece = delta['arguments'];
        if (piece is! String || piece.isEmpty) return;
        (_arguments[index] ??= StringBuffer()).write(piece);
        _argumentChars += piece.length;
        yield LLMResponseChunk(toolArgumentChars: _argumentChars);
      case 'image':
        if (step['type'] != 'model_output') return;
        _appendContent(step, _deepCopy(delta));
        final bytes = _imageBytes(delta, logger: logger);
        if (bytes == null) return;
        yield LLMResponseChunk(imagePart: bytes);
      case 'tool_search_call':
      case 'tool_search_result':
      case 'processing_call':
      case 'processing_result':
        if (step['type'] == delta['type']) step.addAll(_deepCopy(delta));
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
      if (buffered != null) {
        try {
          step['arguments'] = jsonDecode(buffered);
        } on FormatException {
          throw LLMApiException('Gemini Interactions returned incomplete tool arguments.');
        }
      }
      step['arguments'] ??= <String, dynamic>{};
      yield* _wholeStepChunks(step, logger: logger);
    }
    _completedSteps[index] = step;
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
