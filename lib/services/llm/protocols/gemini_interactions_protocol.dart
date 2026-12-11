import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/safety_settings.dart';
import '../llm_debug_logger.dart';
import '../llm_types.dart';
import 'gemini_interactions_payload.dart';
import 'gemini_interactions_stream.dart';
import 'protocol.dart';

/// Gemini's **Interactions API** — `POST {base}/interactions` (sync) and the
/// same address with `?alt=sse` (streaming). Google's current interface
/// beside the classic `:generateContent` (`GeminiChatProtocol`): text
/// conversation, multimodal input and image output ride this one surface,
/// stateless (`store: false`) with the conversation replayed as `input` steps
/// unless the model's server-side session switch is on (`store: true` +
/// `previous_interaction_id`, [LLMMessage.interactionId]).
///
/// Selected manually — a chat route of its own on the Google platforms, and
/// an image-protocol choice beside ③'s native image surface. Nothing migrates
/// to it automatically.
class GeminiInteractionsProtocol implements ChatProtocol {
  /// The revision the official REST examples pin. Sent on every request;
  /// without it the endpoint may answer in an older shape.
  static const String apiRevision = '2026-05-20';

  Map<String, dynamic> _payload(
    LLMTarget target,
    List<LLMMessage> history,
    Map<String, dynamic>? options, {
    List<LLMTool>? tools,
    LLMLogger? logger,
    required bool stream,
    bool resumeServerSession = true,
  }) {
    final config = target.config;
    return prepareInteractionsPayload(
      history,
      optionsWithCheckedSize(target, options, logger: logger),
      tools: tools,
      emitsImages: target.model.capabilities.isImageGenerator,
      modelId: config.modelId,
      // Layer 3 says which field generation; the config says how hard.
      thinking: target.model.geminiThinking,
      reasoningEffort: config.effectiveReasoningEffort,
      outputCap: outputCapFor(target, options),
      stream: stream,
      streamToolArguments: interactionsAcceptsStreamedToolArgs(config.endpoint),
      serverSession: config.serverSession,
      resumeServerSession: resumeServerSession,
    );
  }

  /// Whether [e] is the server rejecting the continuation id this [payload]
  /// carried — a 400/404 on a request with `previous_interaction_id`. The id
  /// is scoped to the project/key that stored it: a channel change or an
  /// expired interaction meets exactly this, and the remedy is one full
  /// replay under the same `store: true`, starting a new chain. Anything
  /// else (auth, quota, a 400 on the body itself) is the request's own
  /// failure and is never retried here.
  static bool _rejectedContinuation(LLMApiException e, Map<String, dynamic> payload) =>
      payload['previous_interaction_id'] != null && (e.statusCode == 400 || e.statusCode == 404);

  @override
  Future<LLMResponse> generate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    final config = target.config;
    final url = Uri.parse(geminiInteractionsUrl(config.endpoint));
    logger?.call('Preparing Gemini Interactions request to: ${url.host}', level: 'DEBUG');
    final headers = {...target.headers(), 'Api-Revision': apiRevision};
    var payload = _payload(target, history, options, tools: tools, logger: logger, stream: false);
    logger?.call(
      'Safety settings: ${SafetySettings.describe(options?[SafetySettings.paramKey])}',
      level: 'DEBUG',
    );

    logger?.call('Sending POST request...', level: 'DEBUG');
    final client = config.createClient();
    LLMDebugLog? debugFile;
    try {
      if (LLMDebugLogger.enabled) {
        debugFile = await LLMDebugLogger.startLog(config.modelId, 'Gemini Interactions', {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
      }

      // Abortable: LLMService cancels or times out a non-streaming request
      // through the options' trigger (sendJsonRequest). A rejected
      // continuation id is retried once as a full replay ([_rejectedContinuation]).
      Map<String, dynamic>? data;
      for (var attempt = 0; data == null; attempt++) {
        try {
          final response = await sendJsonRequest(
            client,
            url,
            headers: headers,
            body: jsonEncode(payload),
            options: options,
          );

          if (debugFile != null) {
            await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
            await LLMDebugLogger.appendLine(debugFile, 'Body: ${response.body}');
          }

          data = decodeJsonBody(response, apiName: 'Gemini Interactions');
        } on LLMApiException catch (e) {
          if (attempt > 0 || !_rejectedContinuation(e, payload)) rethrow;
          logger?.call(
            'The server rejected previous_interaction_id (${e.statusCode}); '
            'replaying the history in full under store: true.',
            level: 'WARN',
          );
          payload = _payload(
            target,
            history,
            options,
            tools: tools,
            logger: logger,
            stream: false,
            resumeServerSession: false,
          );
          await LLMDebugLogger.appendLine(debugFile, 'Retry body: ${jsonEncode(payload)}');
        }
      }

      logger?.call('Response received, parsing steps...', level: 'DEBUG');

      String text = '';
      String reasoning = '';
      final List<Uint8List> images = [];
      final List<LLMToolCall> toolCalls = [];
      Map<String, dynamic> metadata = {};

      for (final chunk in parseInteractionsResponse(data, logger: logger)) {
        if (chunk.textPart != null) text += chunk.textPart!;
        if (chunk.reasoningPart != null) reasoning += chunk.reasoningPart!;
        if (chunk.imagePart != null) images.add(chunk.imagePart!);
        if (chunk.toolCallPart != null) toolCalls.add(chunk.toolCallPart!);
        if (chunk.metadata != null) metadata = chunk.metadata!;
      }

      logger?.call(
        'Parse complete. Text length: ${text.length}, Images: ${images.length}, Tool calls: ${toolCalls.length}',
        level: 'DEBUG',
      );

      final emptyEnd = interactionsEmptyEndFailure(
        metadata,
        sawOutput:
            text.isNotEmpty || reasoning.isNotEmpty || images.isNotEmpty || toolCalls.isNotEmpty,
      );
      if (emptyEnd != null) throw emptyEnd;

      // The replay carrier: the turn's model-generated steps verbatim, only
      // when it called tools ([LLMMessage.rawInteractionSteps]).
      final rawSteps = (InteractionsStepsCollector()..feedSteps(data['steps'])).toolTurnSteps;

      // The server-side chain: only a stored turn's id may be continued.
      final rawId = metadata['interaction_id'];
      final interactionId = payload['store'] == true && rawId is String && rawId.isNotEmpty
          ? rawId
          : null;

      return LLMResponse(
        text: text,
        generatedImages: images,
        metadata: metadata,
        // Thought summaries, kept off the deliverable. No field name: the
        // replay obligation is the raw steps and their signatures, not this.
        reasoningContent: reasoning.isEmpty ? null : reasoning,
        rawInteractionSteps: rawSteps,
        interactionId: interactionId,
        // Replayed only to the model that produced the steps.
        rawThinkingModelId: rawSteps != null || interactionId != null ? config.modelId : null,
        toolCalls: toolCalls,
      );
    } finally {
      client.close();
      await LLMDebugLogger.finish(debugFile);
    }
  }

  /// Calls arrive as `arguments_delta` fragments per step index; the
  /// assembler buffers them and emits one whole call at `step.stop` — the
  /// same guarantee ④'s stream gives, so the agent loop can act on whatever
  /// reaches [LLMResponseChunk.toolCallPart].
  @override
  bool get streamingDeclaresTools => true;

  @override
  Stream<LLMResponseChunk> generateStream(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async* {
    final config = target.config;
    final url = Uri.parse(geminiInteractionsUrl(config.endpoint))
        .replace(queryParameters: {'alt': 'sse'});
    logger?.call('Starting Gemini Interactions stream: ${url.host}', level: 'DEBUG');
    final headers = {...target.headers(), 'Api-Revision': apiRevision};
    var payload = _payload(target, history, options, tools: tools, logger: logger, stream: true);
    logger?.call(
      'Safety settings: ${SafetySettings.describe(options?[SafetySettings.paramKey])}',
      level: 'DEBUG',
    );

    final client = config.createClient();
    LLMDebugLog? debugFile;
    final assembler = InteractionsStreamAssembler(logger: logger);
    var sawOutput = false;
    try {
      if (LLMDebugLogger.enabled) {
        debugFile = await LLMDebugLogger.startLog(config.modelId, 'Gemini Interactions (Stream)', {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
      }
      // A rejected continuation id is retried once as a full replay before
      // any event reaches the caller ([_rejectedContinuation]); a failure
      // mid-stream is never retried — output may already be delivered.
      http.StreamedResponse? opened;
      for (var attempt = 0; opened == null; attempt++) {
        try {
          final request = buildJsonRequest(
            'POST',
            url,
            headers: headers,
            body: jsonEncode(payload),
            options: options,
          );
          final response = await client.send(request);
          if (response.statusCode < 200 || response.statusCode >= 300) {
            final error = await http.Response.fromStream(response);
            await LLMDebugLogger.appendLine(debugFile, 'Error Status: ${error.statusCode}');
            await LLMDebugLogger.appendLine(debugFile, 'Error Body: ${error.body}');
            decodeJsonBody(error, apiName: 'Gemini Interactions stream');
          }
          opened = response;
        } on LLMApiException catch (e) {
          if (attempt > 0 || !_rejectedContinuation(e, payload)) rethrow;
          logger?.call(
            'The server rejected previous_interaction_id (${e.statusCode}); '
            'replaying the history in full under store: true.',
            level: 'WARN',
          );
          payload = _payload(
            target,
            history,
            options,
            tools: tools,
            logger: logger,
            stream: true,
            resumeServerSession: false,
          );
          await LLMDebugLogger.appendLine(debugFile, 'Retry body: ${jsonEncode(payload)}');
        }
      }
      final response = opened;

      if (debugFile != null) {
        await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
      }
      await for (final line
          in response.stream.transform(utf8.decoder).transform(const LineSplitter())) {
        if (line.isEmpty) continue;

        if (debugFile != null) {
          await LLMDebugLogger.appendStreamLine(debugFile, line);
        }

        for (final chunk in interactionsChunksFromSseLine(line, assembler)) {
          if (chunk.textPart != null ||
              chunk.reasoningPart != null ||
              chunk.imagePart != null ||
              chunk.toolCallPart != null) {
            sawOutput = true;
          }
          yield chunk;
        }
      }
    } finally {
      client.close();
      // In the finally so a stream that failed mid-flight still records how
      // long it ran before it did.
      await LLMDebugLogger.finish(debugFile);
    }

    // The guard every streaming surface has: a 200 whose body is an HTML
    // page, or nothing but keep-alives, decodes to no event and used to end
    // as a successful empty reply (pitfalls 11 §A6).
    if (!assembler.sawEvent) {
      throw LLMApiException(
        'Gemini Interactions stream (${redactUrl(url)}) ended without a single '
        'event — the base URL may point at something that is not this API, '
        'or the relay answered with an empty stream.',
        isNonJsonBody: true,
      );
    }

    final emptyEnd = interactionsEmptyEndFailure(assembler.lastMetadata, sawOutput: sawOutput);
    if (emptyEnd != null) throw emptyEnd;
    final incomplete = assembler.finish();
    if (incomplete != null) yield incomplete;

    // Once, whole, at the end — the same arrangement as ②'s raw items.
    final rawSteps = incomplete == null ? assembler.toolTurnSteps : null;
    if (rawSteps != null) {
      yield LLMResponseChunk(rawInteractionSteps: rawSteps);
    }

    // The server-side chain's link, only for a stored turn that finished
    // normally — an interrupted stream's interaction is not continued from.
    final rawId = assembler.lastMetadata?['interaction_id'];
    if (incomplete == null && payload['store'] == true && rawId is String && rawId.isNotEmpty) {
      yield LLMResponseChunk(interactionId: rawId);
    }

    yield LLMResponseChunk(isDone: true);
  }
}
