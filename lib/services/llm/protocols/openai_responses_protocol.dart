import 'dart:convert';

import 'package:http/http.dart' as http;

import '../llm_debug_logger.dart';
import '../llm_types.dart';
import 'openai_responses_assembler.dart';
import 'openai_responses_payload.dart';
import 'openai_responses_session.dart';
import 'protocol.dart';

export 'openai_responses_assembler.dart';
export 'openai_responses_payload.dart' hide encodeResponsesPayload;
export 'openai_responses_session.dart' show buildResponsesPayload;

/// OpenAI `POST {base}/responses` — the ② chat wire, served by the same base
/// URL and bearer auth as ①.
class OpenAIResponsesProtocol implements ChatProtocol {
  static const String _apiName = 'OpenAI Responses API';

  @override
  bool get streamingDeclaresTools => true;

  @override
  Future<LLMResponse> generate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    final config = target.config;
    final url = Uri.parse(openaiResponsesUrl(config.endpoint));
    logger?.call('Preparing OpenAI Responses request to: ${url.host}', level: 'DEBUG');
    final headers = target.headers();
    final request = ResponsesRequest(
      target,
      history,
      options: options,
      isStreaming: false,
      tools: tools,
    );
    final payload = request.payload;

    final client = config.createClient();
    LLMDebugLog? debugFile;
    try {
      if (LLMDebugLogger.enabled) {
        debugFile = await LLMDebugLogger.startLog(config.modelId, 'OpenAI (Responses)', {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
      }
      final response = await http.Response.fromStream(
        await _send(client, url, headers, request, options, logger, debugFile),
      );
      if (debugFile != null) {
        await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(debugFile, 'Body: ${response.body}');
      }
      final data = decodeJsonBody(response, apiName: _apiName, checkEnvelope: false);
      if (request.rejectsSessionBody(data)) {
        throw LLMServerSessionUnsupported(null);
      }
      final acceptHostedImages = offersResponsesImageGeneration(target, options);
      if (!acceptHostedImages || data['status'] != 'failed') throwIfEnvelopeError(data);
      return responsesResponseFromBody(
        data,
        acceptHostedImages: acceptHostedImages,
        modelId: config.modelId,
        sentEffort: (payload['reasoning'] as Map?)?['effort'] as String?,
        requestLabel: '$_apiName (${redactUrl(url)})',
        logger: logger,
        sessionLink: request.replayLink,
      );
    } finally {
      client.close();
      await LLMDebugLogger.finish(debugFile);
    }
  }

  @override
  Stream<LLMResponseChunk> generateStream(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async* {
    final config = target.config;
    final url = Uri.parse(openaiResponsesUrl(config.endpoint));
    logger?.call('Starting OpenAI Responses stream: ${url.host}', level: 'DEBUG');
    final headers = target.headers();
    final request = ResponsesRequest(
      target,
      history,
      options: options,
      isStreaming: true,
      tools: tools,
    );

    final payload = request.payload;

    final client = config.createClient();
    LLMDebugLog? debugFile;
    if (LLMDebugLogger.enabled) {
      debugFile = await LLMDebugLogger.startLog(config.modelId, 'OpenAI (Responses Stream)', {
        'url': redactUrl(url),
        'headers': headers,
        'body': payload,
      });
    }

    final http.StreamedResponse response;
    try {
      response = await _send(client, url, headers, request, options, logger, debugFile);
    } catch (_) {
      client.close();
      await LLMDebugLogger.finish(debugFile);
      rethrow;
    }

    if (response.statusCode != 200) {
      try {
        final body = await response.stream.bytesToString();
        await LLMDebugLogger.appendLine(debugFile, 'Error Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(debugFile, 'Error Body: $body');
        throw LLMApiException(
          '$_apiName Stream Request failed: ${response.statusCode} '
          '(${redactUrl(url)}) - '
          '${body.length > 500 ? '${body.substring(0, 500)}…' : body}',
          statusCode: response.statusCode,
          retryAfter: parseRetryAfter(response.headers),
        );
      } finally {
        client.close();
        await LLMDebugLogger.finish(debugFile);
      }
    }
    await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');

    final assembler = ResponsesStreamAssembler(
      acceptHostedImages: offersResponsesImageGeneration(target, options),
      sentEffort: (payload['reasoning'] as Map?)?['effort'] as String?,
      requestLabel: '$_apiName (${redactUrl(url)})',
      logger: logger,
    );

    final text = StringBuffer();
    Map<String, dynamic>? completed;
    try {
      await for (final line
          in response.stream.transform(utf8.decoder).transform(const LineSplitter())) {
        if (debugFile != null && line.isNotEmpty) {
          await LLMDebugLogger.appendStreamLine(debugFile, line);
        }
        // The `event:` line repeats the payload's own `type`.
        if (line.startsWith('event:')) continue;
        final data = sseDataPayload(line);
        if (data == null) continue;
        Map<String, dynamic>? event;
        try {
          final decoded = jsonDecode(data);
          if (decoded is Map<String, dynamic>) event = decoded;
        } catch (_) {
          continue; // Non-JSON SSE noise.
        }
        if (event == null) continue;
        if (request.rejectsSessionEvent(event)) {
          throw LLMServerSessionUnsupported(null);
        }
        if (request.storesHistory && event['type'] == 'response.completed') {
          final body = event['response'];
          if (body is Map<String, dynamic>) completed = body;
        }
        for (final chunk in assembler.feed(event)) {
          if (request.storesHistory && chunk.textPart != null) text.write(chunk.textPart);
          yield chunk;
        }
        if (assembler.acceptHostedImages && assembler.receivedTerminal) break;
      }
    } finally {
      client.close();
      await LLMDebugLogger.finish(debugFile);
    }

    // Outside the finally: a stream that died mid-call must fail, not deliver.
    final finalChunks = assembler.finish();
    final calls = <LLMToolCall>[];
    List<Map<String, dynamic>>? items;
    for (final chunk in finalChunks) {
      if (request.storesHistory) {
        if (chunk.textPart != null) text.write(chunk.textPart);
        if (chunk.toolCallPart != null) calls.add(chunk.toolCallPart!);
        items = chunk.rawResponseItems ?? items;
      }
      yield chunk;
    }
    yield LLMResponseChunk(
      isDone: true,
      responsesSession: request.replayLink(completed ?? const {}, text.toString(), calls, items),
    );
  }

  Future<http.StreamedResponse> _send(
    http.Client client,
    Uri url,
    Map<String, String> headers,
    ResponsesRequest request,
    Map<String, dynamic>? options,
    LLMLogger? logger,
    LLMDebugLog? debugFile,
  ) async {
    Future<http.StreamedResponse> send(Map<String, dynamic> payload) => client.send(
      trackBodySent(
        buildJsonRequest(
          'POST',
          url,
          headers: headers,
          body: jsonEncode(payload),
          options: options,
        ),
        options,
      ),
    );

    var payload = request.payload;
    while (true) {
      final response = await send(payload);
      if (payload['store'] != true || response.statusCode < 400) {
        return response;
      }
      final bytes = await response.stream.toBytes();
      final failure = classifyResponsesFailure(
        response.statusCode,
        bytes,
        payload['previous_response_id'],
      );
      if (debugFile != null && failure != ResponsesSessionFailure.other) {
        await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(
          debugFile,
          'Body: ${utf8.decode(bytes, allowMalformed: true)}',
        );
      }
      if (failure == ResponsesSessionFailure.unsupported) {
        throw LLMServerSessionUnsupported(response.statusCode);
      }
      if (failure == ResponsesSessionFailure.staleAnchor) {
        logger?.call(
          'Stored Responses turn unavailable. Replaying conversation history.',
          level: 'WARN',
        );
        payload = request.fullPayload;
        await LLMDebugLogger.appendRetryRequest(debugFile, {
          'url': redactUrl(url),
          'headers': headers,
          'body': payload,
        });
        continue;
      }
      return http.StreamedResponse(
        Stream.value(bytes),
        response.statusCode,
        headers: response.headers,
        request: response.request,
        reasonPhrase: response.reasonPhrase,
      );
    }
  }
}

/// The Responses request address for base [base] — shared with the channel
/// editor's address preview.
String openaiResponsesUrl(String base) => '${trimBaseUrl(base)}/responses';
