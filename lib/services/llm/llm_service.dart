import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../models/token_usage.dart';
import '../billing/media_accounting.dart';
import '../billing/spec_billing.dart';
import '../db/database_service.dart';
import '../db/repositories/usage_repository.dart';
import 'execution/request_preflight.dart' as preflight;
import 'execution/request_retry.dart';
import 'execution/stream_request.dart';
import 'execution/stream_response_collector.dart' as collector;
import 'execution/video_operations.dart';
import 'generation/generation_request.dart';
import 'google_service_account_auth.dart';
import 'gpt_image_timeout.dart';
import 'image_batch_session.dart';
import 'job_poll.dart' show cancellationProbeOf;
import 'llm_attempt_policy.dart';
import 'llm_config_resolver.dart';
import 'llm_debug_logger.dart';
import 'llm_dispatcher.dart';
import 'llm_stream_idle_guard.dart';
import 'llm_types.dart';
import 'llm_usage_policy.dart';
import 'output_spec.dart';
import 'protocols/usage_normalization.dart';
import 'turn_continuation.dart';

part 'llm_usage_recording.dart';

class LLMService {
  static final LLMService _instance = LLMService._internal();
  factory LLMService({DatabaseService? database}) =>
      database == null || identical(database, DatabaseService())
      ? _instance
      : LLMService._internal(database);
  LLMService._internal([DatabaseService? database])
    : _db = database ?? DatabaseService(),
      _configResolver = LLMConfigResolver(database: database);

  final DatabaseService _db;
  final LLMConfigResolver _configResolver;
  final LLMDispatcher _dispatcher = LLMDispatcher();

  late final _video = VideoOperations(_dispatcher, _readConfig, _emitLog);

  Future<bool> supportsResponsesImageGeneration(dynamic modelIdentifier) async {
    try {
      return _dispatcher.supportsResponsesImageGeneration(
        await _configResolver.resolveConfig(modelIdentifier),
      );
    } on LLMConfigException {
      // The regular request path reports configuration problems to the caller.
      return false;
    }
  }

  Future<ImageBatchSession> imageBatchSession(
    dynamic modelIdentifier, {
    Map<String, dynamic>? snapshot,
  }) async {
    var config = await GoogleServiceAccountAuth.instance.authorize(
      await _configResolver.resolveConfig(modelIdentifier),
    );
    if (snapshot != null) {
      if (config.channelId != snapshot['channelId'] ||
          config.endpoint != snapshot['endpoint'] ||
          config.channelType != snapshot['channelType']) {
        throw LLMApiException(
          'Batch connection changed. Restore the original channel endpoint to refresh.',
        );
      }
      // A saved job is not re-routed by a later model or protocol edit.
      config = LLMModelConfig(
        modelId: snapshot['modelId'] as String,
        id: config.id,
        channelId: config.channelId,
        channelType: config.channelType,
        endpoint: config.endpoint,
        apiKey: config.apiKey,
        wireProtocol: 'openai-images',
        proxyEnabled: config.proxyEnabled,
        proxyUrl: config.proxyUrl,
        proxyUsername: config.proxyUsername,
        proxyPassword: config.proxyPassword,
      );
    }
    return ImageBatchSession(_dispatcher.imageBatchTarget(config));
  }

  Future<Map<String, dynamic>> prepareImageBatch(
    dynamic modelIdentifier,
    List<LLMMessage> messages,
    Map<String, dynamic> options,
  ) async {
    final config = await GoogleServiceAccountAuth.instance.authorize(
      await _configResolver.resolveConfig(modelIdentifier),
    );
    return _dispatcher.imageBatchPayload(config, messages, options);
  }

  /// Serial of `request` / `requestStream` calls, for the debug log's
  /// correlation header ([LLMLogCorrelation.request]).
  static int _requestSerial = 0;

  /// Everyone listening to this service's execution log.
  ///
  /// A list, not one assignable field (pitfalls 11 §H72, errors 06 §4.2): a
  /// second consumer that *assigned* the old `onLogAdded` silently replaced
  /// the app's console sink, and whichever ran last won. Listeners are called
  /// in registration order over a snapshot, so one that removes itself while
  /// being called does not skip its neighbour.
  final List<LLMLogListener> _logListeners = [];

  /// Registers [listener]; returns it so a caller can keep the handle for
  /// [removeLogListener]. Adding the same function twice is a no-op.
  LLMLogListener addLogListener(LLMLogListener listener) {
    if (!_logListeners.contains(listener)) _logListeners.add(listener);
    return listener;
  }

  void removeLogListener(LLMLogListener listener) => _logListeners.remove(listener);

  /// Delivers one log line to every listener. A listener that throws is
  /// skipped rather than allowed to break the request it is observing.
  void _emitLog(String msg, {String level = 'INFO', String? contextId}) {
    for (final listener in List.of(_logListeners)) {
      try {
        listener(msg, level: level, contextId: contextId);
      } catch (_) {}
    }
  }

  /// Test door onto [_emitLog].
  @visibleForTesting
  void emitLogForTest(String msg, {String level = 'INFO', String? contextId}) =>
      _emitLog(msg, level: level, contextId: contextId);

  /// [isCancelled] is polled at the points where this method would
  /// otherwise keep working for a caller that has already withdrawn: before
  /// each attempt, between stream chunks, and once the reply is complete.
  ///
  /// Both paths abort the request itself. The HTTP client is pooled and
  /// shared per endpoint ([LLMModelConfig.createClient]), so it cannot be
  /// closed for one request; instead each attempt carries an abort trigger in
  /// its options ([llmAbortTriggerKey]), which the protocols' shared
  /// non-streaming send (`sendJsonRequest`) wires to an abortable request. It
  /// fires when [isCancelled] (or a probe the caller already put in
  /// [options]) turns true, and whenever an attempt ends without a response —
  /// the non-streaming deadline included, which used to leave the request
  /// running and billing upstream. On the streaming path abandoning the
  /// subscription still cancels the response stream as before.
  ///
  /// One call may take more than one request. A host running a server-side
  /// tool can stop a turn halfway — ④'s `pause_turn`, or MiniMax's `end_turn`
  /// on a search result — and the turn is then continued here, up to
  /// [maxTurnContinuations] times, with the partial replies folded into the
  /// one the caller receives ([mergeTurnParts]). Every part is billed and is
  /// recorded as usage on its own.
  Future<LLMResponse> request({
    required dynamic modelIdentifier, // Can be String (legacy ID) or int (DbId)
    required List<LLMMessage> messages,
    String? contextId,
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    bool useStream = true,
    bool Function()? isCancelled,
    bool requireImageProcessing = false,
    GenerationRequest? imageProcessingIntent,
    String? imageProcessingRouteDigest,
    String? usageRowId,
    // Called with [LLMResponseChunk.toolArgumentChars] as a streamed call
    // grows. Progress for display only; restarts from zero on a retry.
    void Function(int chars)? onToolArgumentChars,
  }) async {
    final config = await _resolveConfig(
      modelIdentifier,
      logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
      options: options,
    );
    if (requireImageProcessing) {
      _dispatcher.validateImageProcessingRoute(
        config,
        intent: imageProcessingIntent,
        routeDigest: imageProcessingRouteDigest,
      );
    }
    options = await _imageTimeoutOptions(config, options);
    // Tool calling reaches the streaming surface only where the protocol
    // assembles calls out of deltas — every chat family does now, but
    // Midjourney's stream still cannot, see
    // [ChatProtocol.streamingDeclaresTools]. Everywhere else, downgrading
    // silently beats honouring useStream: a caller that passed tools needs
    // them, and a stream that never declares them just answers as if there
    // were none, which is the one failure an agent loop cannot detect.
    //
    // This has to come *after* resolveConfig — the answer is a property of
    // the resolved route, not of the caller.
    final bool toolBearing = tools != null && tools.isNotEmpty;
    if (toolBearing && !_dispatcher.streamSupportsTools(config)) {
      useStream = false;
    }
    final int maxRetries = options?['retryCount'] ?? 0;
    // Asked once: on a route that bills at acceptance only failures provably
    // before acceptance are retried — see [shouldRetry].
    final billedOnSubmit = _dispatcher.isBilledOnSubmit(config, options: options);
    int attempt = 0;
    void log(String msg, {String level = 'INFO'}) =>
        _emitLog(msg, level: level, contextId: contextId);

    // Before anything is sent, and outside the retry loop: an oversized
    // request fails the same way every time.
    final oversized = preflightContextSize(config, messages, tools);
    if (oversized != null) {
      log(oversized.toString(), level: 'ERROR');
      throw oversized;
    }

    // The turn so far: the history this request is asked against (grows by
    // one continuation at a time) and the partial replies collected on the
    // way to a finished one.
    // The caller's own probe (an executor passes one in the options) and the
    // isCancelled hook, chained — never one replacing the other (pitfalls 11
    // §H72). Protocols that poll (job_poll) and the abort watcher read it.
    final requestOptions = chainCancellationProbe(options, isCancelled);
    final cancelProbe = cancellationProbeOf(requestOptions);
    final requestSerial = ++_requestSerial;

    var turnHistory = messages;
    final parts = <LLMResponse>[];
    // [usageMissing] is warned about once per call, not once per leg.
    var warnedMissingUsage = false;

    while (true) {
      // Checked before opening a connection rather than only after: the
      // window between the user pressing stop and this loop starting its
      // next attempt is exactly where a cancelled turn used to spend another
      // full request.
      if (cancelProbe?.call() ?? false) throw const LLMCancelled();
      // One trigger per attempt, fired by the watcher on cancel and by the
      // `finally` below whenever the attempt ends — completing it after the
      // response has fully arrived has no effect.
      final abort = Completer<void>();
      final cancelWatch = LLMAttemptPolicy.abortWhenCancelled(cancelProbe, abort);
      // Every debug log this attempt opens is stamped with it, and gets the
      // normalised outcome appended (errors 06 §4).
      final correlation = LLMLogCorrelation(
        contextId: contextId,
        request: requestSerial,
        leg: parts.length,
        attempt: attempt,
      );
      final attemptOptions = <String, dynamic>{
        ...?requestOptions,
        llmAbortTriggerKey: abort.future,
      };
      Map<String, dynamic>? hostedImageEvidence;
      var usageSettled = false;
      try {
        final LLMResponse response;
        var cancelledMidStream = false;
        if (useStream) {
          log(
            'Connecting to ${config.channelType} (streaming)... ${attempt > 0 ? "(Retry $attempt/$maxRetries)" : ""}',
            level: 'DEBUG',
          );
          final streamed = await LLMDebugLogger.runCorrelated(
            correlation,
            () => collector.collectStreamResponse(
              config,
              guardResponseStream(
                _dispatcher.generateStream(
                  config,
                  turnHistory,
                  options: attemptOptions,
                  tools: tools,
                  logger: log,
                ),
                dispatcher: _dispatcher,
                config: config,
                options: attemptOptions,
                onSlowResponse: () => logSlowImageResponse(LLMDebugLogger.currentCorrelation, log),
              ),
              toolBearing: toolBearing,
              isCancelled: cancelProbe,
              log: log,
              onToolArgumentChars: onToolArgumentChars,
              onHostedImageEvidence: attemptOptions[responsesImageGenerationKey] == true
                  ? (metadata) => hostedImageEvidence = metadata
                  : null,
            ),
          );
          response = streamed.response;
          cancelledMidStream = streamed.cancelled;
        } else {
          log(
            'Connecting to ${config.channelType} (standard)... ${attempt > 0 ? "(Retry $attempt/$maxRetries)" : ""}',
            level: 'DEBUG',
          );
          final deadline = _dispatcher.generateTimeout(config, options: options);
          final pending = LLMDebugLogger.runCorrelated(
            correlation,
            () => _dispatcher.generate(
              config,
              turnHistory,
              options: attemptOptions,
              tools: tools,
              logger: log,
            ),
          );
          response = await pending.timeout(
            deadline,
            onTimeout: () {
              if (_dispatcher.keepsLateImageResults(config)) {
                logSlowImageResponse(correlation, log);
                return pending;
              }
              throw LLMDeadlineExceeded(deadline);
            },
          );
          if (response.text.isNotEmpty) {
            log('[AI]: ${response.text}');
          }
        }

        await LLMDebugLogger.appendSummaries(correlation, response.metadata);

        // Record usage per part, before anything else: whatever the provider
        // generated was billed, whether or not the turn goes on or the caller
        // is still there.
        //
        // A spec-billed group prices the pictures, not the usage payload, so
        // for it a response that carried images is recorded even when the
        // provider reported no usage at all — relays that draw through the
        // chat surface commonly report none.
        final specBilled = config.billingMode == specBillingMode;
        if (response.metadata.isNotEmpty || (specBilled && response.generatedImages.isNotEmpty)) {
          await _recordUsage(
            config.modelId,
            config,
            response.metadata,
            modelDbId: modelIdentifier is int ? modelIdentifier : null,
            taskTag: options?['usageTag']?.toString(),
            options: options,
            imageCount: response.generatedImages.length,
            rowId: usageRowId == null ? null : '$usageRowId:${parts.length}',
          );
        }
        usageSettled = true;

        if (!warnedMissingUsage && usageMissing(config, response.metadata)) {
          warnedMissingUsage = true;
          log(LLMUsagePolicy.missingUsageWarning(config), level: 'WARN');
        }

        // Deliberately after [_recordUsage] and before the session is
        // touched: whatever the provider streamed before an abort was
        // generated and billed, so it belongs in the usage table — but a
        // half-received reply must never enter a conversation, and a caller
        // that already stopped must not be handed one to display.
        if (cancelledMidStream || (cancelProbe?.call() ?? false)) {
          throw const LLMCancelled();
        }

        // Also after [_recordUsage]: a content-filter stop voids the reply
        // even when text had already arrived (see [contentBlockedFailure]).
        final blocked = contentBlockedFailure(response.metadata);
        if (blocked != null) throw blocked;

        parts.add(response);

        // A turn the host stopped halfway is asked to go on — up to the cap.
        // The retry counter is untouched: this is not a failure, and a
        // continuation that then fails still gets its own retries.
        final continuation = continuationFor(response, config.modelId);
        if (continuation != null) {
          final done = parts.length - 1;
          if (done < maxTurnContinuations) {
            log(
              'The host paused the turn after a server-side tool run; '
              'continuing (${done + 1}/$maxTurnContinuations).',
            );
            turnHistory = [...turnHistory, ...continuation];
            attempt = 0;
            continue;
          }
          log(
            'The host paused the turn $done times; delivering the partial '
            'answer as-is.',
            level: 'WARN',
          );
        }

        return mergeTurnParts(parts);
      } catch (e) {
        if (e is LLMHostedImageDeliveryFailed) {
          hostedImageEvidence = mergeChunkMetadata(hostedImageEvidence, e.usage);
        }
        await LLMDebugLogger.appendSummaries(correlation, null, error: e);
        if (!await waitForRetry(
          e,
          attempt: ++attempt,
          maxRetries: maxRetries,
          billedOnSubmit: billedOnSubmit,
          isCancelled: cancelProbe,
          warn: (message) => log(message, level: 'WARN'),
          streaming: false,
          deliveredAnyChunk: false,
        )) {
          rethrow;
        }
      } finally {
        cancelWatch?.cancel();
        // Ends whatever this attempt still has in flight — a timed-out
        // non-streaming request, a single-shot generation behind a stream
        // whose first-chunk guard expired. No effect on a finished one.
        if (!abort.isCompleted) abort.complete();
        if (!usageSettled && hostedImageEvidence != null) {
          await _recordUsage(
            config.modelId,
            config,
            hostedImageEvidence!,
            modelDbId: modelIdentifier is int ? modelIdentifier : null,
            taskTag: options?['usageTag']?.toString(),
            options: options,
            rowId: usageRowId == null ? null : '$usageRowId:${parts.length}',
          );
        }
      }
    }
  }

  @visibleForTesting
  static Map<String, dynamic>? mergeChunkMetadata(
    Map<String, dynamic>? previous,
    Map<String, dynamic>? next,
  ) => collector.mergeChunkMetadata(previous, next);

  Future<Map<String, dynamic>?> _imageTimeoutOptions(
    LLMModelConfig config,
    Map<String, dynamic>? options,
  ) async {
    if (!_dispatcher.keepsLateImageResults(config)) return options;
    return {
      ...?options,
      GptImageTimeout.settingKey: GptImageTimeout.normalize(
        options?[GptImageTimeout.settingKey] ?? await _db.getSetting(GptImageTimeout.settingKey),
      ),
    };
  }

  @visibleForTesting
  static Stream<T> idleGuardedForTest<T>(
    Stream<T> stream, {
    required Duration first,
    required Duration subsequent,
    bool firstIsDeadline = false,
    void Function()? onSlowResponse,
  }) => guardStreamGaps(
    stream,
    first: first,
    subsequent: subsequent,
    firstIsDeadline: firstIsDeadline,
    onSlowResponse: onSlowResponse,
  );

  // Public compatibility surface shared with task executors.
  static bool isRetryable(Object e) => LLMAttemptPolicy.isRetryable(e);

  @visibleForTesting
  static bool shouldRetry(Object e, {required bool billedOnSubmit}) =>
      LLMAttemptPolicy.shouldRetry(e, billedOnSubmit: billedOnSubmit);

  @visibleForTesting
  static LLMContextSizeError? preflightContextSize(
    LLMModelConfig config,
    List<LLMMessage> messages,
    List<LLMTool>? tools,
  ) => preflight.preflightContextSize(config, messages, tools);

  @visibleForTesting
  static Map<String, dynamic>? chainCancellationProbe(
    Map<String, dynamic>? options,
    bool Function()? isCancelled,
  ) => LLMAttemptPolicy.chainCancellationProbe(options, isCancelled);

  static const Duration maxRetryAfter = LLMAttemptPolicy.maxRetryAfter;
  static const Duration retryBackoffStep = LLMAttemptPolicy.retryBackoffStep;
  static Duration? retryDelayFor(Object e, int attempt) =>
      LLMAttemptPolicy.retryDelayFor(e, attempt);
  static bool isRetryableBeforeAcceptance(Object e) =>
      LLMAttemptPolicy.isRetryableBeforeAcceptance(e);

  Stream<LLMResponseChunk> requestStream({
    required dynamic modelIdentifier, // Can be String (legacy ID) or int (DbId)
    required List<LLMMessage> messages,
    String? contextId,
    Map<String, dynamic>? options,
  }) => runStreamRequest(
    dispatcher: _dispatcher,
    messages: messages,
    contextId: contextId,
    nextRequestSerial: () => ++_requestSerial,
    log: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
    prepare: () async {
      _emitLog(
        'Preparing request for model: $modelIdentifier',
        level: 'DEBUG',
        contextId: contextId,
      );

      final config = await _resolveConfig(
        modelIdentifier,
        logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
        options: options,
      );
      final resolved = await _imageTimeoutOptions(config, options);

      return (config, resolved);
    },
    recordUsage: (config, resolved, metadata, count) => _recordUsage(
      config.modelId,
      config,
      metadata,
      modelDbId: modelIdentifier is int ? modelIdentifier : null,
      options: resolved,
      imageCount: count,
    ),
  );

  @visibleForTesting
  static bool usageMissing(LLMModelConfig config, Map<String, dynamic> metadata) =>
      LLMUsagePolicy.usageMissing(config, metadata);

  /// Where usage rows are written. Null means the real database; tests swap
  /// in a sink that throws to pin that recording is best-effort.
  @visibleForTesting
  static Future<void> Function(TokenUsage row)? usageSinkOverride;

  /// Test door in front of [LLMConfigResolver]: when set, every entry point
  /// takes its config from here instead of the model database.
  @visibleForTesting
  static LLMModelConfig Function(dynamic modelIdentifier)? configResolverOverride;

  Future<LLMModelConfig> _resolveConfig(
    dynamic modelIdentifier, {
    required Function(String, {String level}) logger,
    Map<String, dynamic>? options,
  }) async {
    final config = await _readConfig(modelIdentifier, logger: logger);
    return GoogleServiceAccountAuth.instance.authorize(configForCall(config, options));
  }

  Future<LLMModelConfig> _readConfig(
    dynamic modelIdentifier, {
    required Function(String, {String level}) logger,
  }) async {
    final override = configResolverOverride;
    return override != null
        ? override(modelIdentifier)
        : await _configResolver.resolveConfig(modelIdentifier, logger: logger);
  }

  /// [config] as one call sees it: per-call options that narrow the model's
  /// stored settings ([llmNoServerToolsKey]) are applied here, once, so no
  /// protocol has to know about them.
  @visibleForTesting
  static LLMModelConfig configForCall(LLMModelConfig config, Map<String, dynamic>? options) =>
      options?[llmNoServerToolsKey] == true ? config.withoutServerTools() : config;

  /// Test door onto [_recordUsage].
  @visibleForTesting
  Future<void> recordUsageForTest(
    LLMModelConfig config,
    Map<String, dynamic> metadata, {
    Map<String, dynamic>? options,
    int imageCount = 0,
  }) => _recordUsage(config.modelId, config, metadata, options: options, imageCount: imageCount);

  @visibleForTesting
  static SpecUsage? specUsageFor(
    LLMModelConfig config,
    Map<String, dynamic>? options,
    Map<String, dynamic> metadata, {
    required int imageCount,
  }) => LLMUsagePolicy.specUsageFor(config, options, metadata, imageCount: imageCount);

  @visibleForTesting
  static UsageSpecBilling? requestInputBilling(
    LLMModelConfig config,
    Map<String, dynamic> metadata,
  ) => LLMUsagePolicy.requestInputBilling(config, metadata);

  static int outputTokensOf(Map<String, dynamic> metadata) =>
      LLMUsagePolicy.outputTokensOf(metadata);

  static int? promptTokensOf(Map<String, dynamic> metadata) =>
      LLMUsagePolicy.promptTokensOf(metadata);

  Future<LLMOperationTicket> startLongRunning({
    required dynamic modelIdentifier,
    required List<LLMMessage> messages,
    String? contextId,
    Map<String, dynamic>? options,
  }) async {
    final config = await _resolveConfig(
      modelIdentifier,
      logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
    );
    final ticket = await _video.submit(config, messages, contextId: contextId, options: options);
    // Submission is only an estimate, not evidence of a charge. Persist the
    // complete applicable price rules now; terminal evidence reprices against
    // these rules, never a later edit. Failures/cancellation remain pending
    // unless the provider supplies billing evidence.
    await _recordUsage(
      config.modelId,
      config,
      {
        'operation': 'submit',
        inputImageCountKey: ticket.inputImages,
        'input_video_seconds': ticket.inputVideoSeconds,
      },
      modelDbId: modelIdentifier is int ? modelIdentifier : null,
      options: options,
      // Durable, so [settleVideoUsage] can find the row again — also from a
      // run that resumed the job after a restart.
      rowId: videoUsageRowId(ticket.name, scope: contextId),
    );
    return ticket;
  }

  /// The usage row a video submit is recorded under.
  static String videoUsageRowId(String operationName, {String? scope}) =>
      scope == null ? 'video:$operationName' : 'video:$scope:$operationName';

  /// Apply terminal evidence atomically to the submitted rule snapshot. A
  /// failure leaves a durable replay event, never a resubmitted generation.
  Future<void> settleVideoUsage({
    required dynamic modelIdentifier,
    required String operationName,
    num? renderedSeconds,
    double? reportedCost,
    Map<String, dynamic>? options,
    String? contextId,
    String? usageRowId,
    Map<String, dynamic>? evidence,
  }) async {
    try {
      await UsageRepository(db: _db).settleMedia(
        usageRowId ?? videoUsageRowId(operationName, scope: contextId),
        {'output_seconds': ?renderedSeconds, ...?evidence},
        reportedCost: reportedCost,
      );
    } catch (e) {
      _emitLog(
        'Video $operationName accounting is pending; replay will retry durable events: $e',
        level: 'WARN',
        contextId: contextId,
      );
    }
  }

  Future<({Map<String, dynamic> status, LLMModelConfig config})> checkOperation({
    required dynamic modelIdentifier,
    required String operationName,
    required String? operationSurface,
    required String origin,
    String? contextId,
    bool Function()? isCancelled,
  }) => _video.checkOperation(
    modelIdentifier: modelIdentifier,
    operationName: operationName,
    operationSurface: operationSurface,
    origin: origin,
    contextId: contextId,
    isCancelled: isCancelled,
  );

  /// Credential headers for downloading a generated asset from this model's
  /// channel. Callers apply them only to a URL its protocol marked as needing
  /// auth (`videoRequiresAuthKey`); a signed storage link gets none.
  Map<String, String> videoDownloadHeaders(LLMModelConfig config) =>
      _dispatcher.downloadHeaders(config);

  Future<String?> cancelOperation({
    required dynamic modelIdentifier,
    required String operationName,
    required String? operationSurface,
    required String origin,
    String? contextId,
  }) => _video.cancelOperation(
    modelIdentifier: modelIdentifier,
    operationName: operationName,
    operationSurface: operationSurface,
    origin: origin,
    contextId: contextId,
  );
}
