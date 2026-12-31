import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/safety_settings.dart';
import '../llm_debug_logger.dart';
import '../llm_types.dart';
import 'chat_image_extraction.dart';
import 'inline_think.dart';
import 'openai_chat_assembler.dart';
import 'openai_chat_parsing.dart';
import 'openai_chat_payload.dart';
import 'protocol.dart';

export 'openai_chat_assembler.dart' show StreamedImageTextGate;

/// OpenAI `POST /chat/completions` — JSON request, JSON or SSE response.
///
/// The base envelope is identical for every model. Gemini-family models
/// reached through an OpenAI-shaped vendor additionally receive the
/// Gemini-via-OpenAI compatibility extensions (`modalities`, `image_config`,
/// `safety_settings`) — flagged by [ModelDescriptor.isGeminiFamily], never
/// sniffed here. Native OpenAI models must never receive them (400).
class OpenAIChatProtocol implements ChatProtocol {
  @override
  Future<LLMResponse> generate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    final config = target.config;
    // Trimmed like every sibling protocol's base URL. [LLMModelConfig.endpoint]
    // already guarantees no trailing slash; this keeps the call sites uniform
    // so the next one copied from here cannot reintroduce `//chat/completions`.
    final url = Uri.parse(openaiChatUrl(config.endpoint));
    logger?.call('Preparing OpenAI request to: ${url.host}', level: 'DEBUG');
    final headers = target.headers();
    final payload = prepareOpenAIChatPayload(
      target,
      history,
      options,
      isStreaming: false,
      tools: tools,
    );
    if (payload.containsKey('safety_settings')) {
      logger?.call(
        'Safety settings: ${SafetySettings.describe(options?[SafetySettings.paramKey])}',
        level: 'DEBUG',
      );
    }

    logger?.call('Sending POST request...', level: 'DEBUG');
    final client = config.createClient();
    try {
      LLMDebugLog? debugFile;
      if (LLMDebugLogger.enabled) {
        debugFile = await LLMDebugLogger.startLog(config.modelId, 'OpenAI (Standard)', {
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

      logger?.call('Response received, parsing data...', level: 'DEBUG');
      // Status → JSON → shape → envelope, in that order (decodeJsonBody).
      final data = decodeJsonBody(response, apiName: 'OpenAI API');
      String text = '';
      final List<Uint8List> images = [];
      final List<LLMToolCall> toolCalls = [];
      String? reasoningContent;
      String? reasoningFieldName;

      final choice = firstChoice(data);
      final rawMessage = choice?['message'];
      final message = rawMessage is Map ? rawMessage.cast<String, dynamic>() : null;
      if (message == null) {
        // Previously this fell through to an empty LLMResponse, which callers
        // (the assistant loop above all) read as "the model chose to say
        // nothing" — an expired key looked like a silent no-op.
        final body = response.body;
        throw LLMApiException(
          'OpenAI API returned no choices: '
          '${body.length > 500 ? '${body.substring(0, 500)}…' : body}',
        );
      }
      {
        text = contentToText(message['content']);

        // ① family chain-of-thought: field-based (DeepSeek reasoning_content,
        // OpenRouter reasoning — no standard spelling exists, so probe the
        // known candidates and remember which one answered)...
        final picked = pickReasoningField(message);
        if (picked != null) {
          reasoningContent = picked.text;
          reasoningFieldName = picked.field;
        }
        // ...or inline <think> spans glued into content (MiniMax default).
        // Inline reasoning is display/accounting-only — it carries no echo
        // obligation, hence no field name. It is never merged into a native
        // field's text: that text is echoed back under the field's name, and
        // the inline span would ride along into a key the host reads as its
        // own (reasoning 03 §6 rule 3). With both present, the native one
        // is what the response carries.
        final inline = stripInlineThink(text);
        if (inline.reasoning != null) {
          text = inline.text;
          if (reasoningContent == null) {
            reasoningContent = inline.reasoning;
          } else {
            logger?.call(
              'Inline <think> reasoning (not echoed): ${inline.reasoning}',
              level: 'DEBUG',
            );
          }
        }

        // Native tool/function calls.
        final rawToolCalls = message['tool_calls'];
        if (rawToolCalls is List) {
          for (int i = 0; i < rawToolCalls.length; i++) {
            final tc = rawToolCalls[i];
            final fn = tc is Map ? tc['function'] : null;
            if (fn is! Map) continue;
            final args = decodeToolArguments(fn['arguments'], logger: logger);
            toolCalls.add(
              LLMToolCall(
                id: resolveToolCallId(tc['id'], i),
                name: fn['name']?.toString() ?? '',
                arguments: args,
              ),
            );
          }
          if (toolCalls.isNotEmpty) {
            logger?.call('Model requested ${toolCalls.length} tool call(s).', level: 'DEBUG');
          }
        }

        // Some OpenAI-compat relays expose images via a structured field —
        // sometimes the same picture in several of them at once, hence the
        // de-duplication across every source below.
        final dedupe = ImageDeduper();
        final structured = extractStructuredImages(message);
        images.addAll(dedupe.filter(structured.bytes));
        images.addAll(
          dedupe.filter(
            await _fetchImageUrls(
              structured.urls,
              config,
              logger,
              abortTrigger: abortTriggerOf(options),
            ),
          ),
        );

        if (text.isNotEmpty) {
          logger?.call('Extracting images from text response...', level: 'DEBUG');
          final result = await _processTextAndExtractImages(
            text,
            config,
            imageReply: target.model.capabilities.isImageGenerator,
            logger: logger,
            abortTrigger: abortTriggerOf(options),
          );
          text = result.text;
          images.addAll(dedupe.filter(result.images));
        }
      }

      logger?.call(
        'Parse complete. Text length: ${text.length}, Images: ${images.length}',
        level: 'DEBUG',
      );

      final metadata = <String, dynamic>{...?normalizeOpenAIUsage(data['usage'])};
      final finishMetadata = openaiFinishMetadata(choice?['finish_reason']);
      metadata.addAll(finishMetadata);
      final finishReason = finishMetadata['finish_reason'];

      // A message with nothing in it — no text, reasoning, tool calls or
      // images — is not "the model chose to say nothing" (pitfalls 11 §A6).
      // `length` and `content_filter` are real endings with their own
      // handling downstream, so they pass through — and so does the one
      // caller that declared an empty ending legitimate
      // ([emptyReplyEndsTurnKey]: an agent continuing after a tool result).
      if (text.isEmpty &&
          reasoningContent == null &&
          toolCalls.isEmpty &&
          images.isEmpty &&
          finishReason != 'length' &&
          finishReason != contentFilterFinishReason &&
          !_emptyReplyEndsTurn(options, logger)) {
        throw LLMApiException(
          'OpenAI API (${redactUrl(url)}) returned no content — no text, '
          'reasoning, tool calls or images '
          '(finish_reason: ${finishReason ?? 'none'}, '
          'usage: ${data['usage'] ?? 'none'}).',
        );
      }

      return LLMResponse(
        text: text,
        generatedImages: images,
        metadata: metadata,
        reasoningContent: reasoningContent,
        reasoningFieldName: reasoningFieldName,
        // The replay scope of the field — see the payload builder's echo rule.
        rawThinkingModelId: reasoningFieldName == null ? null : config.modelId,
        toolCalls: toolCalls,
      );
    } finally {
      client.close();
    }
  }

  /// True since [OpenAIChatAssembler] taught this surface to
  /// reassemble a call out of `delta.tool_calls[]` fragments, grouped by
  /// `index` rather than `id` (docs/api/tools.md §4).
  ///
  /// What it buys is not incremental display — an agent loop cannot act on
  /// half a batch — but the per-chunk idle guard: on the synchronous path
  /// nothing arrives until the last token, so the whole generation has to fit
  /// inside one deadline, and a 6–7 K-token answer did not
  /// (docs/plans/2026-08-assistant-timeout.md).
  @override
  bool get streamingDeclaresTools => true;

  /// Whether the caller declared an empty reply a legitimate end of turn
  /// (see [emptyReplyEndsTurnKey]). Logged, so a log that shows a 200 with
  /// nothing in it also shows why it was not failed.
  static bool _emptyReplyEndsTurn(Map<String, dynamic>? options, LLMLogger? logger) {
    if (options?[emptyReplyEndsTurnKey] != true) return false;
    logger?.call(
      'The reply carried no content; the caller declared that a legitimate '
      'end of turn, so it is delivered empty rather than failed.',
      level: 'DEBUG',
    );
    return true;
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
    final url = Uri.parse(openaiChatUrl(config.endpoint));
    logger?.call('Starting OpenAI stream: ${url.host}', level: 'DEBUG');
    final headers = target.headers();
    final payload = prepareOpenAIChatPayload(
      target,
      history,
      options,
      isStreaming: true,
      tools: tools,
    );
    if (payload.containsKey('safety_settings')) {
      logger?.call(
        'Safety settings: ${SafetySettings.describe(options?[SafetySettings.paramKey])}',
        level: 'DEBUG',
      );
    }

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
      debugFile = await LLMDebugLogger.startLog(config.modelId, 'OpenAI (Stream)', {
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
      // Read unconditionally, not just for the debug log: the body carries
      // the provider's actual complaint, and draining it also settles the
      // pooled client's transfer count the moment it happens rather than at
      // the handle's close.
      final body = await response.stream.bytesToString();
      if (debugFile != null) {
        await LLMDebugLogger.appendLine(debugFile, 'Error Status: ${response.statusCode}');
        await LLMDebugLogger.appendLine(debugFile, 'Error Body: $body');
        await LLMDebugLogger.finish(debugFile);
      }
      logger?.call('Stream request failed with status: ${response.statusCode}', level: 'ERROR');
      client.close();
      throw LLMApiException(
        'OpenAI API Stream Request failed: ${response.statusCode} '
        '(${redactUrl(url)}) - '
        '${body.length > 500 ? '${body.substring(0, 500)}…' : body}',
        statusCode: response.statusCode,
        retryAfter: parseRetryAfter(response.headers),
      );
    }

    logger?.call('Stream connection established, waiting for chunks...', level: 'DEBUG');

    if (debugFile != null) {
      await LLMDebugLogger.appendLine(debugFile, 'Status: ${response.statusCode}');
    }

    final assembler = OpenAIChatAssembler();

    try {
      await for (final line
          in response.stream.transform(utf8.decoder).transform(const LineSplitter())) {
        if (debugFile != null && line.isNotEmpty) {
          await LLMDebugLogger.appendStreamLine(debugFile, line);
        }
        final delta = assembler.readDelta(line);
        if (delta == null) continue;
        final pulse = assembler.toolPulse(delta);
        if (pulse != null) yield pulse;

        final structured = extractStructuredImages(delta);
        for (final image in assembler.images(structured.bytes)) {
          yield image;
        }
        final downloaded = await _fetchImageUrls(
          structured.urls,
          config,
          logger,
          abortTrigger: abortTriggerOf(options),
        );
        for (final image in assembler.images(downloaded)) {
          yield image;
        }
        for (final chunk in assembler.content(delta)) {
          yield chunk;
        }
      }

      for (final chunk in assembler.flushText()) {
        yield chunk;
      }
      final text = assembler.text;
      if (text.isNotEmpty) {
        final result = await _processTextAndExtractImages(
          text,
          config,
          imageReply: target.model.capabilities.isImageGenerator,
          logger: logger,
          abortTrigger: abortTriggerOf(options),
        );
        final rest = assembler.remainingText(result.text);
        if (rest.isNotEmpty) yield LLMResponseChunk(textPart: rest);

        for (final image in assembler.images(result.images)) {
          yield image;
        }
      }
    } finally {
      client.close();
      // In the finally so a stream that failed mid-flight still records how
      // long it ran before it did.
      await LLMDebugLogger.finish(debugFile);
    }

    for (final chunk in assembler.finish(
      url,
      emptyReplyEndsTurn: () => _emptyReplyEndsTurn(options, logger),
      logger: logger,
    )) {
      yield chunk;
    }
  }

  /// Downloads images a relay returned by reference rather than by value.
  ///
  /// Through the shared [resolveImageRefs]: the bytes must be an image (a
  /// relay's `200` + HTML page for an expired link used to be kept as a
  /// picture), a link gets one retry, and a partial result is warned about.
  /// A failed fetch is still skipped — one dead link must not lose the images
  /// that did arrive.
  Future<List<Uint8List>> _fetchImageUrls(
    List<String> urls,
    LLMModelConfig config,
    LLMLogger? logger, {
    Future<void>? abortTrigger,
  }) async {
    if (urls.isEmpty) return const [];
    final client = config.createClient();
    try {
      return await resolveImageRefs(
        urls,
        client,
        logger,
        source: 'OpenAI chat image links',
        abortTrigger: abortTrigger,
      );
    } finally {
      client.close();
    }
  }

  Future<_TextProcessResult> _processTextAndExtractImages(
    String text,
    LLMModelConfig config, {
    required bool imageReply,
    LLMLogger? logger,
    Future<void>? abortTrigger,
  }) async {
    final client = config.createClient();
    try {
      final result = await extractTextImages(
        text,
        client,
        imageReply: imageReply,
        logger: logger,
        abortTrigger: abortTrigger,
      );
      return _TextProcessResult(result.text, result.images);
    } finally {
      client.close();
    }
  }

  /// Images carried by a chat reply's *text*, and the text left over.
  ///
  /// Both link spellings — the whole reply being one link, and links inside
  /// markdown / Google storage URLs ([imageUrlsInText]) — are fetched through
  /// the shared [resolveImageRef] / [resolveImageRefs]: the bytes must be an
  /// image, a link gets one retry, and a failure is logged instead of the old
  /// silent `/* ignore */` (a text link answered with an HTML page used to be
  /// kept as a picture). Inline `data:` payloads are decoded as before.
  ///
  /// Static and handed its [client] so it can be pinned without a socket.
  @visibleForTesting
  static Future<({String text, List<Uint8List> images})> extractTextImages(
    String text,
    http.Client client, {
    required bool imageReply,
    LLMLogger? logger,
    Duration retryDelay = const Duration(seconds: 1),
    Future<void>? abortTrigger,
  }) async {
    final List<Uint8List> images = [];
    String cleanText = text;

    // 0. The whole reply *is* the image: bare base64, or (for an image
    //    model) a bare link. Both are relay shapes with no markdown and no
    //    `data:` prefix, which the two scans below cannot see.
    final whole = wholeContentImage(text, imageReply: imageReply);
    if (whole != null) {
      if (whole.bytes != null) {
        images.add(whole.bytes!);
      } else if (whole.url != null) {
        final bytes = await resolveImageRef(
          whole.url!,
          client,
          logger,
          retryDelay: retryDelay,
          abortTrigger: abortTrigger,
        );
        if (bytes != null) images.add(bytes);
      }
      if (images.isNotEmpty) return (text: '', images: images);
    }

    // 1. Extract and remove Inline Base64
    final base64Regex = RegExp(r'data:image/[^;]+;base64,([a-zA-Z0-9+/=]+)');
    final b64Matches = base64Regex.allMatches(text);
    for (final match in b64Matches) {
      try {
        images.add(base64Decode(match.group(1)!));
        cleanText = cleanText.replaceFirst(match.group(0)!, '[Image Data]');
      } catch (e) {
        /* ignore */
      }
    }

    // 2. Fetch images the text points at rather than embeds.
    images.addAll(
      await resolveImageRefs(
        imageUrlsInText(text),
        client,
        logger,
        source: 'OpenAI chat reply links',
        retryDelay: retryDelay,
        abortTrigger: abortTrigger,
      ),
    );

    return (text: cleanText.trim(), images: images);
  }

  /// Exposes the payload builder to tests — request-shape rules (reasoning
  /// echo-back, tool nesting, image parts) are pinned in
  /// `test/services/llm/openai_chat_payload_test.dart`.
  @visibleForTesting
  Map<String, dynamic> buildChatPayloadForTest(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    required bool isStreaming,
    List<LLMTool>? tools,
  }) => prepareOpenAIChatPayload(target, history, options, isStreaming: isStreaming, tools: tools);
}

class _TextProcessResult {
  final String text;
  final List<Uint8List> images;
  _TextProcessResult(this.text, this.images);
}

/// OpenAI `GET /models` discovery listing.
class OpenAIDiscoveryProtocol implements DiscoveryProtocol {
  @override
  Future<List<DiscoveredModel>> fetchModels(LLMTarget target) async {
    final config = target.config;
    final url = Uri.parse('${trimBaseUrl(config.endpoint)}/models');
    final headers = target.headers();

    // Use the configured client so discovery honors the same proxy and
    // connection pool as generation.
    final client = config.createClient();
    try {
      final response = await client.get(url, headers: headers);
      final data = decodeJsonBody(response, apiName: 'OpenAI models');
      final rawModels = data['data'];
      final List<dynamic> modelsJson = rawModels is List ? rawModels : const [];

      return modelsJson
          .whereType<Map>()
          .map((m) {
            final id = m['id']?.toString().trim() ?? '';
            if (id.isEmpty) return null;
            return DiscoveredModel(
              modelId: id,
              displayName: id,
              description: 'Owned by: ${m['owned_by'] ?? 'unknown'}',
              rawData: m.cast<String, dynamic>(),
            );
          })
          .whereType<DiscoveredModel>()
          .toList();
    } finally {
      client.close();
    }
  }
}

/// The Chat Completions request address for base [base] — the one spelling
/// the requests above and the channel editor's address preview share.
String openaiChatUrl(String base) => '${trimBaseUrl(base)}/chat/completions';
