import 'dart:async';

import '../../billing/spec_billing.dart';
import '../job_poll.dart' show cancellationProbeOf;
import '../llm_attempt_policy.dart';
import '../llm_debug_logger.dart';
import '../llm_dispatcher.dart';
import '../llm_stream_idle_guard.dart';
import '../llm_types.dart';
import '../llm_usage_policy.dart';
import '../turn_continuation.dart';
import 'request_preflight.dart';
import 'request_retry.dart';
import 'stream_response_collector.dart';

/// One generator owns the subscription from lazy setup to cancellation.
/// This keeps a consumer's early exit inside the attempt's accounting finally.
Stream<LLMResponseChunk> runStreamRequest({
  required LLMDispatcher dispatcher,
  required List<LLMMessage> messages,
  required String? contextId,
  required Future<(LLMModelConfig, Map<String, dynamic>?)> Function() prepare,
  required int Function() nextRequestSerial,
  required void Function(String, {String level}) log,
  required Future<void> Function(LLMModelConfig, Map<String, dynamic>?, Map<String, dynamic>, int)
  recordUsage,
}) async* {
  final (config, options) = await prepare();
  log('Connecting to ${config.channelType}...', level: 'DEBUG');

  final int maxRetries = options?['retryCount'] ?? 0;
  // The workbench's Retry Count reaches image tasks through here — see
  // [LLMAttemptPolicy.shouldRetry] for why a billed route retries almost nothing.
  final billedOnSubmit = dispatcher.isBilledOnSubmit(config, options: options);
  int attempt = 0;
  // Chunks already yielded to the consumer cannot be retracted, and there
  // is no reset signal in the chunk protocol — a retry after the first
  // yield would replay the stream from the start and duplicate everything
  // downstream (doubled text, duplicate images written to disk). So retry
  // only covers failures that happen before any chunk was delivered.
  var deliveredAnyChunk = false;

  final oversized = preflightContextSize(config, messages, null);
  if (oversized != null) {
    log(oversized.toString(), level: 'ERROR');
    throw oversized;
  }

  // The executor's probe rides in the options; nothing to chain here.
  final streamProbe = cancellationProbeOf(options);
  final requestSerial = nextRequestSerial();

  // Same turn continuation as request(): a host that paused the turn after
  // a server-side tool run is asked to go on, and the legs stream out one
  // after another. Without it a streamed call on a search-enabled ④ model
  // ended at the search and delivered a half answer as the whole one.
  var turnHistory = messages;
  var leg = 0;
  // Whether an earlier leg showed text: the next leg's text is then set
  // off by a blank line, as [mergeTurnParts] joins the legs.
  var legTextShown = false;

  while (true) {
    if (streamProbe?.call() ?? false) throw const LLMCancelled();
    final abort = Completer<void>();
    final cancelWatch = LLMAttemptPolicy.abortWhenCancelled(streamProbe, abort);
    final correlation = LLMLogCorrelation(
      contextId: contextId,
      request: requestSerial,
      leg: leg,
      attempt: attempt,
    );
    final attemptOptions = <String, dynamic>{...?options, llmAbortTriggerKey: abort.future};
    // Per attempt, outside the try: the finally below reads them.
    int imageCount = 0;
    Map<String, dynamic>? finalMetadata;
    var usageSettled = false;
    // What a continuation replays: this leg's reply and carriers.
    final legText = StringBuffer();
    final legReasoning = StringBuffer();
    List<Map<String, dynamic>>? legRawThinking;
    List<Map<String, dynamic>>? legRawContent;
    String? legSignature;
    var separatorOwed = legTextShown;
    try {
      // Opened and listened to inside the correlation's zone: this method
      // is itself a generator and cannot wrap its own `await for`.
      final stream = LLMDebugLogger.correlatedStream(
        correlation,
        () => dispatcher.generateStream(config, turnHistory, options: attemptOptions, logger: log),
      );

      await for (final chunk in guardResponseStream(
        stream,
        dispatcher: dispatcher,
        config: config,
        options: options,
        onSlowResponse: () => logSlowImageResponse(correlation, log),
      )) {
        if (chunk.reasoningPart != null) {
          log('[AI thinking]: ${chunk.reasoningPart}', level: 'DEBUG');
        }
        if (chunk.textPart != null) {
          log('[AI]: ${chunk.textPart}', level: 'INFO');
        }
        if (chunk.imagePart != null) {
          imageCount++;
          log('Received image part ($imageCount)', level: 'DEBUG');
        }
        finalMetadata = mergeChunkMetadata(finalMetadata, chunk.metadata);
        if (chunk.textPart != null) legText.write(chunk.textPart);
        if (chunk.reasoningPart != null) {
          legReasoning.write(chunk.reasoningPart);
        }
        legRawThinking = chunk.rawThinkingBlocks ?? legRawThinking;
        legRawContent = chunk.rawContentBlocks ?? legRawContent;
        legSignature = chunk.reasoningSignature ?? legSignature;
        deliveredAnyChunk = true;
        if (separatorOwed && (chunk.textPart?.trim().isNotEmpty ?? false)) {
          separatorOwed = false;
          yield LLMResponseChunk(textPart: '\n\n');
        }
        yield chunk;
      }

      log('Stream completed. Total images: $imageCount', level: 'DEBUG');

      // Unified Token Usage Recording. Same rule as request(): a
      // spec-billed group bills the pictures whether or not the stream
      // ended with a usage payload.
      final specBilled = config.billingMode == specBillingMode;
      if (finalMetadata != null || (specBilled && imageCount > 0)) {
        log('Recording token usage...', level: 'DEBUG');
        await recordUsage(config, options, finalMetadata ?? const {}, imageCount);
      }

      usageSettled = true;

      await LLMDebugLogger.appendSummaries(correlation, finalMetadata);

      if (LLMUsagePolicy.usageMissing(config, finalMetadata ?? const {})) {
        log(LLMUsagePolicy.missingUsageWarning(config), level: 'WARN');
      }

      // After usage, same as request(): a stream that ran to its end was
      // generated and billed even if the caller stopped in the meantime,
      // so it is recorded before the cancel is reported.
      if (streamProbe?.call() ?? false) throw const LLMCancelled();

      // After usage, same as request(): the chunks already delivered were
      // blocked output, and the consumer must see a failure, not a success.
      final blocked = contentBlockedFailure(finalMetadata);
      if (blocked != null) throw blocked;

      final continuation = continuationFor(
        LLMResponse(
          text: legText.toString(),
          metadata: finalMetadata ?? const {},
          reasoningContent: legReasoning.isEmpty ? null : legReasoning.toString(),
          reasoningSignature: legSignature,
          rawThinkingBlocks: legRawThinking,
          rawThinkingModelId: legRawThinking == null ? null : config.modelId,
          rawContentBlocks: legRawContent,
        ),
        config.modelId,
      );
      if (continuation != null) {
        if (leg < maxTurnContinuations) {
          leg++;
          log(
            'The host paused the turn after a server-side tool run; '
            'continuing ($leg/$maxTurnContinuations).',
          );
          turnHistory = [...turnHistory, ...continuation];
          legTextShown = legTextShown || legText.toString().trim().isNotEmpty;
          // A new request: nothing of it has reached the consumer yet, so
          // it gets its own retries, as in request().
          attempt = 0;
          deliveredAnyChunk = false;
          continue;
        }
        log(
          'The host paused the turn $leg times; delivering the partial '
          'answer as-is.',
          level: 'WARN',
        );
      }

      return; // Success, exit retry loop
    } catch (e) {
      if (e is LLMHostedImageDeliveryFailed) {
        finalMetadata = mergeChunkMetadata(finalMetadata, e.usage);
      }
      await LLMDebugLogger.appendSummaries(correlation, null, error: e);
      if (!await waitForRetry(
        e,
        attempt: ++attempt,
        maxRetries: maxRetries,
        billedOnSubmit: billedOnSubmit,
        isCancelled: streamProbe,
        warn: (message) => log(message, level: 'WARN'),
        streaming: true,
        deliveredAnyChunk: deliveredAnyChunk,
      )) {
        rethrow;
      }
    } finally {
      cancelWatch?.cancel();
      // Also runs when the consumer stops listening (an executor breaking
      // out on cancel): a single-shot generation still in flight behind
      // the stream is aborted instead of finishing, and billing, unseen.
      if (!abort.isCompleted) abort.complete();
      // A billed stream that delivered pictures and then failed, timed
      // out or was abandoned: those pictures were drawn and billed (Ark
      // streams them one by one, and the executor has already saved
      // them), so they are recorded — the success path above never ran.
      if (!usageSettled &&
          billedOnSubmit &&
          (imageCount > 0 ||
              (options?[responsesImageGenerationKey] == true &&
                  finalMetadata?.containsKey(responsesHostedImagesKey) == true))) {
        log(
          'Stream ended early after $imageCount image(s); recording their '
          'usage.',
          level: 'WARN',
        );
        await recordUsage(config, options, {
          ...?finalMetadata,
          if (imageCount > 0) 'image_count': imageCount,
        }, imageCount);
      }
    }
  }
}
