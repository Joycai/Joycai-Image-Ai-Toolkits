import 'package:http/http.dart' as http;

import '../job_poll.dart' show cancellableSleep;
import '../llm_attempt_policy.dart';
import '../llm_types.dart';

/// Returns false to let the caller rethrow with the original stack trace.
/// A buffered response is still private to the service. Once a consumer
/// has seen a chunk, replay would duplicate text or images on disk.
Future<bool> waitForRetry(
  Object error, {
  required int attempt,
  required int maxRetries,
  required bool billedOnSubmit,
  required bool Function()? isCancelled,
  required void Function(String message) warn,
  required bool streaming,
  required bool deliveredAnyChunk,
}) async {
  if (error is http.RequestAbortedException) {
    if (isCancelled?.call() ?? false) throw const LLMCancelled();
    return false;
  }
  if (deliveredAnyChunk ||
      attempt > maxRetries ||
      !LLMAttemptPolicy.shouldRetry(error, billedOnSubmit: billedOnSubmit)) {
    return false;
  }
  if (!streaming && (isCancelled?.call() ?? false)) throw const LLMCancelled();
  final delay = LLMAttemptPolicy.retryDelayFor(error, attempt);
  final label = streaming ? 'Stream' : 'Request';
  if (delay == null) {
    warn(
      '$label failed: $error. The server asked to wait longer than '
      '${LLMAttemptPolicy.maxRetryAfter.inSeconds}s before retrying; not retrying.',
    );
    return false;
  }
  warn('$label failed: $error. Retrying in ${LLMAttemptPolicy.describeDelay(delay)}...');
  await cancellableSleep(delay, isCancelled);
  if (isCancelled?.call() ?? false) throw const LLMCancelled();
  return true;
}
