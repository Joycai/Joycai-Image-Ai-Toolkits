import 'dart:async';

import '../privacy/ai_consent_service.dart';
import 'job_poll.dart' show cancellationProbeOf;
import 'llm_types.dart';

/// Common attempt policy for streamed and non-streamed requests. Each caller
/// still owns its abort trigger and cancels its watcher in finally.
abstract final class LLMAttemptPolicy {
  /// Whether a failed attempt is worth retrying: network-level failures and
  /// transient HTTP codes (5xx / 429), nothing else.
  ///
  /// Structured errors ([LLMApiException]) answer directly. The regex is a
  /// legacy fallback for protocols still throwing plain Exceptions with
  /// `... failed: <status> - <body>` prose — anchored to that shape because
  /// the old version grabbed the *first* three-digit number anywhere in the
  /// message, which read "retry after 500ms" in an error body as a server
  /// error and re-sent a request that was going to fail (and bill) again.
  ///
  /// Public because the video executor's poll loop classifies poll failures
  /// with it: a transient one is ridden out, a terminal job state is not.
  static bool isRetryable(Object e) {
    // Belt and braces: nothing below matches [LLMCancelled] today, so the
    // fall-through would answer false anyway. Stated explicitly because
    // "false by accident" is one broadly-worded rule away from becoming true
    // — the socket-error check below matches on message text, and abandoning
    // a stream is a torn-down connection. Retrying a request the user
    // cancelled is the single behaviour this whole hook exists to remove, so
    // it should not rest on the absence of a matching rule.
    //
    // Not covered by a test: no input distinguishes this line from the
    // fall-through, which is exactly why it is written down here instead.
    if (e is LLMCancelled || e is AiConsentRequired) return false;
    // Explicit, even though it is not a TimeoutException and so would not
    // reach the branch below: distinguishing these two is the entire reason
    // the type exists. A generation that ran past its deadline will run past
    // it again; a stalled stream will not necessarily stall again.
    if (e is LLMDeadlineExceeded) return false;
    // An accepted job whose polling was abandoned: retrying re-submits and
    // pays for the same generation twice. Explicit because its message can
    // quote the last poll's "failed: 503", which the legacy regex below
    // would read as a transient server error.
    if (e is LLMJobAbandoned) return false;
    if (e is TimeoutException) return true;
    if (e is LLMApiException) return e.isTransient;

    final errorStr = e.toString();
    if (errorStr.contains('SocketException') || errorStr.contains('Connection closed')) {
      return true;
    }

    final statusCodeMatch = RegExp(r'failed:?\s+(\d{3})\b').firstMatch(errorStr);
    if (statusCodeMatch != null) {
      final code = int.tryParse(statusCodeMatch.group(1)!);
      if (code != null && (code == 429 || (code >= 500 && code < 600))) {
        return true;
      }
    }

    return false;
  }

  /// The retry decision for one failed attempt on a route whose billing
  /// posture is [billedOnSubmit] (`LLMDispatcher.isBilledOnSubmit`).
  ///
  /// A chat route keeps [isRetryable]. A billed route — image generation,
  /// Midjourney, any non-chat surface — retries only what
  /// [isRetryableBeforeAcceptance] can prove never reached upstream. A 502,
  /// a 524 or a "Connection closed" there is just as often a relay that gave
  /// up *after* upstream finished drawing; re-sending pays for the picture
  /// twice (standards 13 §4.3, 14 §3, 06 §3).
  static bool shouldRetry(Object e, {required bool billedOnSubmit}) =>
      billedOnSubmit ? isRetryableBeforeAcceptance(e) : isRetryable(e);

  /// [options] with a cancellation probe that asks both the caller's own
  /// probe ([llmCancellationProbeKey], an executor's) and [isCancelled].
  ///
  /// Chained, never replaced (pitfalls 11 §H72, errors 06 §4.2): a wrapper
  /// that installs its own hook over the caller's silently disconnects the
  /// caller. Returns [options] itself when there is nothing to chain, and a
  /// new map otherwise — the caller's map is never mutated (it may be const,
  /// and it may be shared).
  static Map<String, dynamic>? chainCancellationProbe(
    Map<String, dynamic>? options,
    bool Function()? isCancelled,
  ) {
    final caller = cancellationProbeOf(options);
    if (isCancelled == null) return options;
    bool chained() => (caller?.call() ?? false) || isCancelled();
    return {...?options, llmCancellationProbeKey: chained};
  }

  /// A watcher that completes [abort] once [probe] turns true, or null when
  /// there is no probe to watch. Cancelled by the attempt's `finally`.
  static Timer? abortWhenCancelled(bool Function()? probe, Completer<void> abort) {
    if (probe == null) return null;
    return Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (probe()) {
        timer.cancel();
        if (!abort.isCompleted) abort.complete();
      }
    });
  }

  /// The longest server-requested wait ([LLMApiException.retryAfter]) this
  /// service will sit out before a retry. A provider asking for more — a
  /// quota window measured in minutes or hours — is not a transient blip, and
  /// a turn silently parked that long reads as a hang; the error surfaces
  /// instead, naming the wait.
  static const Duration maxRetryAfter = Duration(seconds: 60);

  /// One step of the linear backoff: attempt n waits at least n × this.
  static const Duration retryBackoffStep = Duration(seconds: 2);

  /// How long to wait before retry number [attempt] (1-based) after [e], or
  /// null when [e] carries a server wait above [maxRetryAfter] and so must
  /// not be retried at all.
  ///
  /// Asked only *after* [shouldRetry] said yes, so it can never widen what is
  /// retried — the billed-route rule stays where it is. The wait is the larger
  /// of the linear backoff and the server's `Retry-After`: retrying a 429
  /// sooner than asked is a guaranteed second 429, and the old flat two
  /// seconds did exactly that.
  static Duration? retryDelayFor(Object e, int attempt) {
    final backoff = retryBackoffStep * (attempt < 1 ? 1 : attempt);
    final asked = e is LLMApiException ? e.retryAfter : null;
    if (asked == null) return backoff;
    if (asked > maxRetryAfter) return null;
    return asked > backoff ? asked : backoff;
  }

  static String describeDelay(Duration d) => d.inMilliseconds % 1000 == 0
      ? '${d.inSeconds} seconds'
      : '${(d.inMilliseconds / 1000).toStringAsFixed(1)} seconds';

  /// Failures that provably happened before any upstream accepted the
  /// request: a rate limit (429 is decided at the door), a refused connection,
  /// or a host name that did not resolve. Nothing else — not a 5xx, not a
  /// torn-down connection, not a timeout.
  static bool isRetryableBeforeAcceptance(Object e) {
    if (e is LLMCancelled || e is LLMDeadlineExceeded || e is LLMJobAbandoned) {
      return false;
    }
    if (e is LLMApiException) return e.statusCode == 429;
    return _neverConnected.hasMatch(e.toString());
  }

  /// Transport messages meaning the request never left this machine or never
  /// reached a listening host, across the dart:io / http spellings on
  /// Windows, macOS and Linux.
  static final RegExp _neverConnected = RegExp(
    r'Connection refused|actively refused|Failed host lookup|'
    r'No address associated with hostname|nodename nor servname|'
    r'No such host is known|Name or service not known',
    caseSensitive: false,
  );
}
