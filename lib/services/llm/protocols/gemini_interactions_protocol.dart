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
/// stateless (`store: false`) with the conversation replayed as `input` steps.
///
/// Selected manually — a chat route of its own on the Google platforms, and
/// an image-protocol choice beside ③'s native image surface. Nothing migrates
/// to it automatically.
class GeminiInteractionsProtocol implements ChatProtocol {
  /// The revision the official REST examples pin. Sent on every request;
  /// without it the endpoint may answer in an older shape.
  static const String apiRevision = '2026-05-20';

  /// Vertex Express (`…/v1/publishers/google`) cannot serve Interactions:
  /// the API needs a project-scoped address
  /// (`…/v1/projects/{project}/locations/{global|us|eu}`), which an Express
  /// key has no project to build. The route derivation leaves an Express
  /// endpoint unchanged rather than inventing one, so the refusal happens
  /// here, at request time, with a message that says what to do instead.
  void _guardExpressEndpoint(String endpoint) {
    if (trimBaseUrl(endpoint).endsWith('/publishers/google')) {
      throw LLMApiException(
        'The Interactions API is not available on a Vertex Express endpoint. '
        'Use a Vertex project endpoint (/v1/projects/{project}/locations/global) '
        'or the Google AI Studio endpoint instead.',
      );
    }
  }

  Map<String, dynamic> _payload(
    LLMTarget target,
    List<LLMMessage> history,
    Map<String, dynamic>? options, {
    List<LLMTool>? tools,
    LLMLogger? logger,
    required bool stream,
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
    );
  }

  @override
  Future<LLMResponse> generate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    final config = target.config;
    _guardExpressEndpoint(config.endpoint);
    final url = target.decorateUrl(Uri.parse(geminiInteractionsUrl(trimBaseUrl(config.endpoint))));
    logger?.call('Preparing Gemini Interactions request to: ${url.host}', level: 'DEBUG');
    final headers = {...target.headers(), 'Api-Revision': apiRevision};
    final payload = _payload(target, history, options, tools: tools, logger: logger, stream: false);
    logger?.call(
      'Safety settings: ${SafetySettings.describe(options?[SafetySettings.paramKey])}',
      level: 'DEBUG',
    );

    logger?.call('Sending POST request...', level: 'DEBUG');
    final client = config.createClient();
    try {
      LLMDebugLog? debugFile;
      if (LLMDebugLogger.enabled) {
        debugFile = await LLMDebugLogger.startLog(config.modelId, 'Gemini Interactions', {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
      }

      // Abortable: LLMService cancels or times out a non-streaming request
      // through the options' trigger (sendJsonRequest).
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
        await LLMDebugLogger.finish(debugFile);
      }

      final data = decodeJsonBody(response, apiName: 'Gemini Interactions');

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

      return LLMResponse(
        text: text,
        generatedImages: images,
        metadata: metadata,
        // Thought summaries, kept off the deliverable. No field name: the
        // replay obligation is the raw steps and their signatures, not this.
        reasoningContent: reasoning.isEmpty ? null : reasoning,
        rawInteractionSteps: rawSteps,
        // Replayed only to the model that produced the steps.
        rawThinkingModelId: rawSteps != null ? config.modelId : null,
        toolCalls: toolCalls,
      );
    } finally {
      client.close();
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
    _guardExpressEndpoint(config.endpoint);
    final baseUrl = trimBaseUrl(config.endpoint);
    final url = target.decorateUrl(Uri.parse('$baseUrl/interactions?alt=sse'));
    logger?.call('Starting Gemini Interactions stream: ${url.host}', level: 'DEBUG');
    final headers = {...target.headers(), 'Api-Revision': apiRevision};
    final payload = _payload(target, history, options, tools: tools, logger: logger, stream: true);
    logger?.call(
      'Safety settings: ${SafetySettings.describe(options?[SafetySettings.paramKey])}',
      level: 'DEBUG',
    );

    final request = buildJsonRequest(
      'POST',
      url,
      headers: headers,
      body: jsonEncode(payload),
      options: options,
    );

    final client = config.createClient();
    LLMDebugLog? debugFile;
    if (LLMDebugLogger.enabled) {
      debugFile = await LLMDebugLogger.startLog(config.modelId, 'Gemini Interactions (Stream)', {
        'url': redactUrl(url),
        'headers': headers,
        'body': payload,
      });
    }

    final http.StreamedResponse response;
    try {
      response = await client.send(request);
    } catch (_) {
      client.close();
      rethrow;
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      if (debugFile != null) {
        await LLMDebugLogger.appendLine(debugFile, 'Error Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(debugFile, 'Error Body: $body');
        await LLMDebugLogger.finish(debugFile);
      }
      client.close();
      logger?.call('Stream request failed with status: ${response.statusCode}', level: 'ERROR');
      // The shared decoder owns the message shape and always throws on
      // non-2xx; headers ride along so a 429's Retry-After reaches the retry
      // loop.
      decodeJsonBody(
        http.Response(
          body,
          response.statusCode,
          request: response.request,
          headers: response.headers,
        ),
        apiName: 'Gemini Interactions stream',
      );
      throw LLMApiException(
        'Gemini Interactions stream request failed: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    logger?.call('Stream connection established, waiting for events...', level: 'DEBUG');

    final assembler = InteractionsStreamAssembler(logger: logger);
    var sawOutput = false;

    try {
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

    // Once, whole, at the end — the same arrangement as ②'s raw items.
    final rawSteps = assembler.toolTurnSteps;
    if (rawSteps != null) {
      yield LLMResponseChunk(rawInteractionSteps: rawSteps);
    }

    yield LLMResponseChunk(isDone: true);
  }
}
