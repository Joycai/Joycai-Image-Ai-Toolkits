import 'dart:async';

import 'llm_debug_logger.dart';
import 'llm_dispatcher.dart';
import 'llm_types.dart';

/// How long the *first* chunk may take.
///
/// Longer than [_idleGap] because a silent stream means different things
/// before and after the first byte. Afterwards, two minutes of nothing is a
/// dead connection. Beforehand it is ambiguous — a large prompt still
/// prefilling behind a queue at a busy relay looks exactly the same — and
/// treating that as a dead connection re-sends the entire request, which is
/// the waste this whole change set exists to remove
/// (docs/plans/2026-08-assistant-timeout.md).
const Duration _firstChunkGap = Duration(seconds: 180);

/// How long any subsequent chunk may take.
const Duration _idleGap = Duration(seconds: 120);

Stream<LLMResponseChunk> guardResponseStream(
  Stream<LLMResponseChunk> stream, {
  required LLMDispatcher dispatcher,
  required LLMModelConfig config,
  required Map<String, dynamic>? options,
  required void Function() onSlowResponse,
}) {
  final imageGap = dispatcher.imageStreamChunkGap(config, options: options);
  final singleShot = dispatcher.streamIsSingleShot(config);
  final softDeadline = dispatcher.keepsLateImageResults(config);
  final deadline =
      imageGap ?? (singleShot ? dispatcher.generateTimeout(config, options: options) : null);
  // A single-shot generation cannot produce a chunk before it finishes.
  // Keep at least the chat liveness window unless a soft image warning
  // was explicitly configured to arrive earlier.
  final first = deadline != null && (softDeadline || deadline > _firstChunkGap)
      ? deadline
      : _firstChunkGap;
  return guardStreamGaps(
    stream,
    first: first,
    subsequent: imageGap ?? _idleGap,
    firstIsDeadline: singleShot || imageGap != null,
    onSlowResponse: softDeadline ? onSlowResponse : null,
  );
}

/// [stream] with an idle guard that is generous about the first chunk.
///
/// Written over a [StreamIterator] rather than with `Stream.timeout`, which
/// takes one fixed duration for every element. The rewrite pays for itself
/// twice: cancelling the iterator in the `finally` actually tears down the
/// subscription, where the non-streaming `Future.timeout` leaves its request
/// running upstream and billing.
///
/// [firstIsDeadline] is for a route [LLMDispatcher.streamIsSingleShot]
/// calls out: there the first gap *is* the generation's deadline, so it
/// expiring throws [LLMDeadlineExceeded] — never retried — instead of the
/// plain [TimeoutException] that the retry policy reads as a dead connection.
/// The old spelling let a slow single-shot image generation time out and
/// be re-sent while upstream was still drawing (and billing) the first.
///
/// [onSlowResponse] makes both gaps soft: notify once for a pending read and
/// keep that same read alive. GPT Image uses it to retain paid late results;
/// its cancellation watcher still aborts the underlying request on explicit stop.
///
/// [subsequent] replaces [_idleGap] on a route whose chunks are whole
/// generations ([LLMDispatcher.imageStreamChunkGap]).
Stream<T> guardStreamGaps<T>(
  Stream<T> stream, {
  required Duration first,
  required Duration subsequent,
  bool firstIsDeadline = false,
  void Function()? onSlowResponse,
}) async* {
  final iterator = StreamIterator(stream);
  var gap = first;
  var awaitingFirst = true;
  try {
    while (true) {
      // Keep the exact in-flight moveNext. Cancelling it on a soft deadline
      // discards the paid image, even if cancellation waits for it to arrive.
      final pending = iterator.moveNext();
      final hasNext = await pending.timeout(
        gap,
        onTimeout: () {
          if (onSlowResponse != null) {
            onSlowResponse();
            return pending;
          }
          if (awaitingFirst && firstIsDeadline) {
            throw LLMDeadlineExceeded(first);
          }
          throw TimeoutException('No stream chunk within $gap', gap);
        },
      );
      if (!hasNext) break;
      awaitingFirst = false;
      gap = subsequent;
      yield iterator.current;
    }
  } finally {
    await iterator.cancel();
  }
}

void logSlowImageResponse(
  LLMLogCorrelation? correlation,
  void Function(String, {String level}) log,
) {
  const message =
      'GPT Image response is taking longer than the configured timeout. '
      'Still waiting on the original request; late images will be saved. '
      'Cancel the task to stop waiting. Nothing was resubmitted.';
  log(message, level: 'WARN');
  for (final file in correlation?.opened ?? <LLMDebugLog>[]) {
    unawaited(LLMDebugLogger.appendLine(file, 'Slow response: $message'));
  }
}
