import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../llm_types.dart';
import 'chat_image_extraction.dart';
import 'inline_think.dart';
import 'openai_chat_parsing.dart';
import 'protocol.dart';
import 'streaming_tool_calls.dart';

/// Per-request state for Chat Completions. The protocol owns transport and
/// resolves image links between the tool pulse and the text in each delta.
/// Synchronous iterables leave cancellation and backpressure with that stream.
final class OpenAIChatAssembler {
  final _textGate = StreamedImageTextGate();
  // <think> tags arrive split across chunks; the filter reassembles them
  // and keeps the thinking out of the text channel.
  final _thinkFilter = InlineThinkStreamFilter();
  // Usage and finish_reason arrive on different chunks (and, on some relays,
  // alongside content rather than on a choices-less tail chunk), so they are
  // collected here and emitted once at stream end — the consumer keeps the
  // last metadata it sees, so a single final chunk cannot be overwritten by
  // a later one carrying only half the picture.
  Map<String, dynamic>? _usageMetadata;
  String? _finishReason;
  // The host's own spelling, when [openaiFinishReason] renamed it.
  String? _finishReasonRaw;
  // Fragments only become calls at stream end — ① has no per-call
  // terminator — so this holds them until the loop is over.
  final _streamedToolCalls = StreamingToolCallAccumulator();
  // One copy of each picture, whichever field(s) it arrives in.
  final _dedupe = ImageDeduper();
  // Whether a single protocol-shaped chunk arrived. A 200 whose body is an
  // HTML page, or a stream of nothing but keep-alives and `[DONE]`, decodes
  // to no chunk at all and used to end as a successful empty reply — the
  // synchronous path throws "returned no choices" for the same body.
  bool _sawChunk = false;
  // Whether any of those chunks carried something: text (base64 included),
  // reasoning, a tool-call fragment or an image. Separate from [_sawChunk]
  // because a relay can stream well-formed chunks that hold nothing.
  bool _sawOutput = false;

  String get text => _textGate.text;

  /// Record envelope metadata even for a choices-less usage frame.
  Map<String, dynamic>? readDelta(String line) {
    final dataLine = sseDataPayload(line);
    if (dataLine == null) return null;

    Map<String, dynamic>? chunkData;
    try {
      final decoded = jsonDecode(dataLine);
      if (decoded is Map<String, dynamic>) chunkData = decoded;
    } catch (_) {
      return null; // Non-JSON SSE noise.
    }
    if (chunkData == null) return null;
    _sawChunk = true;

    // Deliberately outside the shape-tolerant content parser: an in-body error
    // event must terminate the stream as a failure, not be swallowed as
    // a malformed chunk (streaming.md §3.1/§3.2).
    throwIfEnvelopeError(chunkData);

    // Same: usage is the whole point of the choices-less tail chunk, so it
    // is read before any parsing that is allowed to fail.
    final usage = chunkData['usage'];
    if (usage is Map) _usageMetadata = normalizeOpenAIUsage(usage);

    final choice = firstChoice(chunkData);
    if (choice == null) return null;
    final rawFinish = choice['finish_reason'];
    final normalisedFinish = openaiFinishReason(rawFinish);
    if (normalisedFinish != null) {
      _finishReason = normalisedFinish;
      _finishReasonRaw = normalisedFinish == rawFinish ? null : rawFinish as String;
    }

    // Structured image fields, read separately from the text for the same
    // reason as usage: on a relay that answers with `delta.images[]`
    // instead of a markdown data URI in the text, these *are* the reply.
    // Only `image_data` used to be read here, so those relays streamed
    // zero images and the task reported success with nothing in it.
    final rawDelta = choice['delta'];
    return rawDelta is Map ? rawDelta.cast<String, dynamic>() : null;
  }

  LLMResponseChunk? toolPulse(Map<String, dynamic> delta) {
    final rawToolCalls = delta['tool_calls'];
    _streamedToolCalls.feed(rawToolCalls);
    if (rawToolCalls is List && rawToolCalls.isNotEmpty) {
      _sawOutput = true;
      // Keepalive. Fragments buffer silently until the flush after the
      // loop, but the consumer's idle guard resets only on chunks it
      // receives — a model answering with one long tool call and no
      // text would otherwise look like a dead connection at exactly
      // the moment it is delivering
      // (docs/plans/2026-08-assistant-timeout.md, the case streaming
      // tools exists to fix).
      return LLMResponseChunk(toolArgumentChars: _streamedToolCalls.argumentChars);
    }

    return null;
  }

  Iterable<LLMResponseChunk> images(Iterable<Uint8List> bytes) sync* {
    for (final image in _dedupe.filter(bytes)) {
      _sawOutput = true;
      yield LLMResponseChunk(imagePart: image);
    }
  }

  Iterable<LLMResponseChunk> content(Map<String, dynamic> delta) sync* {
    try {
      // Same shape tolerance as the sync path — a delta carrying a content
      // array would otherwise throw into the catch below and be dropped as
      // "parse noise", losing the reply one chunk at a time.
      final text = contentToText(delta['content']);
      final picked = pickReasoningField(delta);

      if (picked != null) {
        _sawOutput = true;
        // Dedicated channel: consumers that accumulate textPart into a
        // deliverable must never glue the thinking into it. The field
        // *name* rides along — same probe as the sync path — because a
        // tool-calling turn's replay must echo the reasoning under the
        // key it arrived with (reasoning.md §3), and the stream consumer
        // cannot recover the name from the text alone.
        yield LLMResponseChunk(reasoningPart: picked.text, reasoningFieldName: picked.field);
      }

      if (text.isNotEmpty) {
        _sawOutput = true;
        final split = _thinkFilter.feed(text);
        if (split.reasoning.isNotEmpty) {
          yield LLMResponseChunk(reasoningPart: split.reasoning);
        }
        final shown = _textGate.feed(split.text);
        if (shown.isNotEmpty) yield LLMResponseChunk(textPart: shown);
      }
    } catch (_) {
      // Ignore malformed text fields only.
    }
  }

  Iterable<LLMResponseChunk> flushText() sync* {
    final tail = _thinkFilter.flush();
    if (tail.reasoning.isNotEmpty) {
      yield LLMResponseChunk(reasoningPart: tail.reasoning);
    }
    final shownTail = _textGate.feed(tail.text);
    if (shownTail.isNotEmpty) yield LLMResponseChunk(textPart: shownTail);
  }

  String remainingText(String cleaned) => _textGate.finish(cleaned);

  /// Only called after the transport has ended normally and been closed.
  Iterable<LLMResponseChunk> finish(
    Uri url, {
    required bool Function() emptyReplyEndsTurn,
    LLMLogger? logger,
  }) sync* {
    if (!_sawChunk) {
      throw LLMApiException(
        'OpenAI API stream ended without a single chunk — the base URL may '
        'point at something that is not this API, or the relay answered '
        'with an empty stream.',
        isNonJsonBody: true,
      );
    }

    // Chunks arrived, but nothing in them: no text, no reasoning, no tool
    // call, no image. A 200 like that used to end as a successful empty
    // reply (pitfalls 11 §A6). `length` and `content_filter` are exempt —
    // those are real endings with their own handling downstream (the
    // truncation warning, [contentBlockedFailure]).
    if (!_sawOutput &&
        _finishReason != 'length' &&
        _finishReason != contentFilterFinishReason &&
        !emptyReplyEndsTurn()) {
      throw LLMApiException(
        'OpenAI API stream (${redactUrl(url)}) returned no content — no '
        'text, reasoning, tool calls or images '
        '(finish_reason: ${_finishReason ?? 'none'}, '
        'usage: ${_usageMetadata ?? 'none'}).',
      );
    }

    // A stream that closes cleanly without ever sending a finish_reason was
    // cut off: every ① host sends one on the last choice chunk. With tool
    // fragments pending that is a hard failure — [flush] would decode the
    // cut-off arguments to `{}` with a WARN and the agent loop would execute
    // the call. Text alone is delivered, marked `length` (the one truncation
    // signal every caller already honours) and flagged `stream_incomplete`.
    var streamIncomplete = false;
    if (_finishReason == null) {
      if (!_streamedToolCalls.isEmpty) {
        throw LLMApiException(
          'OpenAI API stream (${redactUrl(url)}) closed without a '
          'finish_reason while tool call arguments were still arriving — '
          'the stream was truncated, and a call with cut-off arguments must '
          'not be executed.',
        );
      }
      logger?.call(
        'The stream closed without a finish_reason — the reply was probably '
        'cut off in transit. Treating it as truncated.',
        level: 'WARN',
      );
      _finishReason = 'length';
      streamIncomplete = true;
    }

    // After the loop, never inside it: a call is whole only once the last
    // fragment has arrived, and [LLMResponseChunk.toolCallPart] promises
    // consumers they can act on whatever reaches them. Deliberately outside
    // the `finally` too — a stream that died mid-arguments must fail, not
    // deliver a half-built call.
    final assembled = _streamedToolCalls.flush(logger: logger);
    if (assembled.isNotEmpty) {
      logger?.call('Model requested ${assembled.length} tool call(s).', level: 'DEBUG');
    }
    for (final call in assembled) {
      yield LLMResponseChunk(toolCallPart: call);
    }

    // Last, so it wins over any metadata attached to an earlier chunk. Without
    // it a streamed request recorded no token usage at all — the sync path's
    // `usage` + `finish_reason` are reported here in the same shape.
    //
    // Unconditional: llama.cpp, LM Studio and many relays send no usage
    // block at all, and gating this chunk on usage meant `length` and
    // `content_filter` never reached the truncation warning or the
    // content-block check on exactly those hosts. A finish reason is always
    // known by now — a stream that sent none was resolved above.
    yield LLMResponseChunk(
      metadata: {
        ...?_usageMetadata,
        'finish_reason': _finishReason,
        'finish_reason_raw': ?_finishReasonRaw,
        if (streamIncomplete) 'stream_incomplete': true,
      },
    );

    yield LLMResponseChunk(isDone: true);
  }
}

/// Decides which streamed reply text reaches the consumer while an inline
/// image may be arriving as text (`data:image/…;base64,…`, or bare base64).
///
/// Text is shown as it arrives until something looks like image data; from
/// then on it is held back, and [finish] hands over only what the image
/// extraction left that was not already shown. The gate it replaces dropped
/// a suspicious chunk for good, and at stream end re-yielded the *whole*
/// cleaned text once it had flipped — so every character shown before the
/// flip appeared twice, and text after an inline image was lost whenever the
/// leftover was under a tenth of the raw length.
@visibleForTesting
class StreamedImageTextGate {
  final StringBuffer _all = StringBuffer();
  final StringBuffer _shown = StringBuffer();
  bool _holding = false;

  /// Everything fed so far — what image extraction runs over.
  String get text => _all.toString();

  /// Feeds one piece of reply text; returns the part to show now.
  String feed(String piece) {
    if (piece.isEmpty) return '';
    _all.write(piece);
    if (!_holding &&
        (looksLikeImageData(piece) || (_all.length > 500 && looksLikeImageData(text)))) {
      _holding = true;
    }
    if (_holding) return '';
    _shown.write(piece);
    return piece;
  }

  /// Given the text left after image extraction, returns what still has to
  /// be shown: the part past what [feed] already showed. Nothing when the
  /// gate never held back, or when the remainder is itself image data.
  String finish(String cleaned) {
    if (!_holding) return '';
    final shown = _shown.toString().trimLeft();
    var common = 0;
    final limit = math.min(shown.length, cleaned.length);
    while (common < limit && shown.codeUnitAt(common) == cleaned.codeUnitAt(common)) {
      common++;
    }
    final rest = cleaned.substring(common);
    if (rest.trim().isEmpty || looksLikeImageData(rest)) return '';
    return rest;
  }

  /// A `data:image/` payload, or a long run of base64 with no spaces.
  static bool looksLikeImageData(String text) {
    if (text.length < 64) return false;
    if (text.contains('data:image/')) return true;
    return text.length > 200 &&
        !text.contains(' ') &&
        RegExp(r'^[A-Za-z0-9+/=]+$').hasMatch(text.substring(0, 100));
  }
}
