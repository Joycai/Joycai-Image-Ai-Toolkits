import 'dart:async';

import 'package:http/http.dart' as http;

import '../google_service_account_auth.dart';
import '../job_poll.dart' show cancellationProbeOf;
import '../llm_attempt_policy.dart';
import '../llm_config_error.dart';
import '../llm_dispatcher.dart';
import '../llm_types.dart';

/// Video transport owns upload cancellation, ticket-origin validation and
/// the poll/cancel requests. The service settles usage after a ticket arrives.
final class VideoOperations {
  VideoOperations(this._dispatcher, this._readConfig, this._emitLog);

  final LLMDispatcher _dispatcher;
  final Future<LLMModelConfig> Function(dynamic, {required Function(String, {String level}) logger})
  _readConfig;
  final LLMLogListener _emitLog;

  Future<LLMOperationTicket> submit(
    LLMModelConfig config,
    List<LLMMessage> messages, {
    String? contextId,
    Map<String, dynamic>? options,
  }) async {
    final cancelProbe = cancellationProbeOf(options);
    if (cancelProbe?.call() ?? false) throw const LLMCancelled();

    // Video submissions bypass request()/requestStream(), so translate the
    // executor's cancellation probe into the same per-request abort trigger —
    // but only while the body is still uploading ([llmBodySentKey]). A cancel
    // there stops a large upload before upstream can create a job from it.
    // Once the body is out the server may already have accepted and billed
    // the job, and aborting would lose its id: the submit is left to finish,
    // the ticket is recorded and persisted, and the executor's first poll
    // sees the cancel and cancels the job upstream by that id.
    final abort = Completer<void>();
    var bodySent = false;
    final cancelWatch = cancelProbe == null
        ? null
        : LLMAttemptPolicy.abortWhenCancelled(() => !bodySent && cancelProbe(), abort);
    final submitOptions = <String, dynamic>{
      ...?options,
      llmAbortTriggerKey: abort.future,
      llmBodySentKey: () => bodySent = true,
    };
    final LLMOperationTicket ticket;
    try {
      ticket = await _dispatcher.startLongRunning(
        config,
        messages,
        options: submitOptions,
        logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
      );
    } on http.RequestAbortedException {
      if (cancelProbe?.call() ?? false) throw const LLMCancelled();
      rethrow;
    } finally {
      cancelWatch?.cancel();
      if (!abort.isCompleted) abort.complete();
    }
    return ticket;
  }

  Future<LLMModelConfig> _resolveVideoJobConfig({
    required dynamic modelIdentifier,
    required String operationName,
    required String? operationSurface,
    required String origin,
    String? contextId,
  }) async {
    final LLMModelConfig config;
    try {
      config = await _readConfig(
        modelIdentifier,
        logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
      );
    } on LLMConfigException {
      throw VideoJobOriginFailure.changed;
    }
    if (!_dispatcher.matchesVideoOrigin(config, operationName, operationSurface, origin)) {
      throw VideoJobOriginFailure.changed;
    }
    // Verify before even exchanging a service-account credential. The
    // authorized copy keeps the validated routing and changes only the key.
    return GoogleServiceAccountAuth.instance.authorize(config);
  }

  Future<({Map<String, dynamic> status, LLMModelConfig config})> checkOperation({
    required dynamic modelIdentifier,
    required String operationName,
    required String? operationSurface,
    required String origin,
    String? contextId,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() ?? false) throw const LLMCancelled();
    final config = await _resolveVideoJobConfig(
      modelIdentifier: modelIdentifier,
      operationName: operationName,
      operationSurface: operationSurface,
      origin: origin,
      contextId: contextId,
    );
    if (isCancelled?.call() ?? false) throw const LLMCancelled();
    final abort = Completer<void>();
    final cancelWatch = LLMAttemptPolicy.abortWhenCancelled(isCancelled, abort);
    try {
      final status = await _dispatcher.checkOperation(
        config,
        operationName,
        surfaceId: operationSurface,
        options: {llmAbortTriggerKey: abort.future},
        logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
      );
      return (status: status, config: config);
    } on http.RequestAbortedException {
      if (isCancelled?.call() ?? false) throw const LLMCancelled();
      rethrow;
    } finally {
      cancelWatch?.cancel();
      if (!abort.isCompleted) abort.complete();
    }
  }

  /// How long an upstream cancel may take before the local task gives up on
  /// it. Short on purpose: see [cancelOperation].
  static const Duration _cancelTimeout = Duration(seconds: 20);

  /// Best-effort: ask upstream to stop an operation the user cancelled here.
  ///
  /// Swallows provider failures. This runs on a task that is already being abandoned
  /// — the user pressed cancel and the local work is over — so a failure to
  /// reach upstream must not surface as a task error on top of that. Returns
  /// what upstream reports it did, or null when it had no cancel to offer,
  /// declined, or could not be reached.
  Future<String?> cancelOperation({
    required dynamic modelIdentifier,
    required String operationName,
    required String? operationSurface,
    required String origin,
    String? contextId,
  }) async {
    try {
      if (operationSurface == null) return null; // Simulated job.
      final config = await _resolveVideoJobConfig(
        modelIdentifier: modelIdentifier,
        operationName: operationName,
        operationSurface: operationSurface,
        origin: origin,
        contextId: contextId,
      );
      // Bounded, unlike the poll it replaces. This runs on a user pressing
      // cancel, and the caller cannot finalize the task until it returns —
      // the queue slot stays held, so an unreachable host would make "cancel"
      // hang for as long as the socket takes to give up. Whatever upstream
      // would have said is worth less than releasing the slot.
      return await _dispatcher
          .cancelOperation(
            config,
            operationName,
            surfaceId: operationSurface,
            logger: (msg, {level = 'INFO'}) => _emitLog(msg, level: level, contextId: contextId),
          )
          .timeout(_cancelTimeout);
    } on VideoJobOriginFailure {
      rethrow;
    } catch (e) {
      _emitLog(
        'Upstream cancel failed for $operationName: $e',
        level: 'WARN',
        contextId: contextId,
      );
      return null;
    }
  }
}
