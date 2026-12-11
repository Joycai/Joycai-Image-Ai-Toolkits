import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/channel_probe_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_descriptor.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_chat_protocol.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_payload.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_veo_protocol.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/protocol.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  const expressEndpoint = 'https://aiplatform.googleapis.com/v1beta1/publishers/google';
  const regionalEndpoint =
      'https://us-central1-aiplatform.googleapis.com/v1beta1/projects/my-proj/locations/us-central1/publishers/google';

  group('Google Cloud auth headers and URL decoration', () {
    final vendor = Vendors.byId(Vendors.googleCloudVertex);

    test('API keys (AQ.* and AIza*) send x-goog-api-key only and never Bearer or ?key=', () {
      for (final key in ['AQ.Ab8RN6TestExpressKey', 'AIzaSyTestCloudKey']) {
        for (final ep in [expressEndpoint, regionalEndpoint]) {
          final headers = vendor.headers(key, ep);
          expect(headers['x-goog-api-key'], key);
          expect(headers.containsKey('Authorization'), isFalse);
          expect(vendor.downloadHeaders(key), {'x-goog-api-key': key});
        }
        final url = Uri.parse('$expressEndpoint/models/gemini-2.5-flash:generateContent');
        expect(vendor.decorateUrl(url, key), url);
      }
    });

    test('OAuth2 access tokens (ya29.*) send Authorization: Bearer only and never ?key=', () {
      const oauth = 'ya29.a0AfH6SMC_test_token';
      final headers = vendor.headers(oauth, regionalEndpoint);
      expect(headers['Authorization'], 'Bearer $oauth');
      expect(headers.containsKey('x-goog-api-key'), isFalse);
      expect(vendor.downloadHeaders(oauth), {'Authorization': 'Bearer $oauth'});

      final url = Uri.parse(
        '$regionalEndpoint/models/gemini-2.5-flash:streamGenerateContent?alt=sse',
      );
      expect(vendor.decorateUrl(url, oauth), url);
    });

    test('empty key sends no auth headers and leaves URL untouched', () {
      final headers = vendor.headers('', expressEndpoint);
      expect(headers, {'Content-Type': 'application/json'});
      expect(vendor.downloadHeaders(''), isEmpty);
      final url = Uri.parse('$expressEndpoint/models/gemini-2.5-flash:generateContent');
      expect(vendor.decorateUrl(url, ''), url);
    });
  });

  group('Nano Banana 3 payload formatting on Google Cloud', () {
    test('uses imageConfig.imageOutputOptions instead of responseFormat', () {
      final pngBody = prepareGooglePayload(
        [LLMMessage(role: LLMRole.user, content: 'Transparent sticker')],
        const {'background': 'transparent', 'outputFormat': 'png', 'imageSize': '4K'},
        expressEndpoint,
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
        useImageOutputOptions: true,
      );

      final genConfig = pngBody['generationConfig'] as Map<String, dynamic>;
      expect(genConfig.containsKey('responseFormat'), isFalse);
      expect(genConfig['imageConfig'], {
        'imageSize': '4K',
        'background': 'TRANSPARENT',
        'imageOutputOptions': {'mimeType': 'image/png'},
      });

      final jpegBody = prepareGooglePayload(
        [LLMMessage(role: LLMRole.user, content: 'Photo')],
        const {'outputFormat': 'jpeg'},
        expressEndpoint,
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
        useImageOutputOptions: true,
      );
      final jpegGenConfig = jpegBody['generationConfig'] as Map<String, dynamic>;
      expect(jpegGenConfig.containsKey('responseFormat'), isFalse);
      expect(jpegGenConfig['imageConfig'], {
        'imageOutputOptions': {'mimeType': 'image/jpeg'},
      });
    });

    test('rejects transparent background with jpeg when useImageOutputOptions is true', () {
      expect(
        () => prepareGooglePayload(
          [LLMMessage(role: LLMRole.user, content: 'Sticker')],
          const {'background': 'transparent', 'outputFormat': 'jpeg'},
          expressEndpoint,
          emitsImages: true,
          modelId: 'gemini-nano-banana-3',
          useImageOutputOptions: true,
        ),
        throwsA(isA<LLMApiException>()),
      );
    });
  });

  group('Model discovery and probe behavior', () {
    setUp(() {
      HttpOverrides.global = null;
    });

    test('GeminiDiscoveryProtocol parses publisherModels from Model Garden responses', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        LLMClientPool.disposeAll();
        await server.close(force: true);
      });
      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'publisherModels': [
              {'name': 'publishers/google/models/gemini-nano-banana-3'},
              {'name': 'publishers/google/models/gemini-4-neon'},
              {'name': 'models/gemini-2.5-flash'},
              {'name': 'publishers/google/models/'},
            ],
          }),
        );
        await request.response.close();
      });

      final config = LLMModelConfig(
        modelId: 'discovery',
        channelType: Vendors.googleCloudVertex,
        endpoint: 'http://127.0.0.1:${server.port}/v1beta1/publishers/google',
        apiKey: 'AQ.test',
      );
      final target = LLMTarget(
        config: config,
        vendor: Vendors.byId(config.channelType),
        model: ModelDescriptor.of(config.modelId),
      );
      final models = await GeminiDiscoveryProtocol().fetchModels(target);
      expect(models.map((m) => m.modelId), [
        'gemini-nano-banana-3',
        'gemini-4-neon',
        'gemini-2.5-flash',
      ]);
    });

    test('discoverModels falls back to Google Cloud catalog on 404 and rethrows 401/403', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        LLMClientPool.disposeAll();
        await server.close(force: true);
      });
      var status = 404;
      server.listen((request) async {
        request.response.statusCode = status;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'error': {'code': status, 'message': 'status $status'},
          }),
        );
        await request.response.close();
      });

      final base = 'http://127.0.0.1:${server.port}/v1beta1/publishers/google';
      final config = LLMModelConfig(
        modelId: 'discovery',
        channelType: Vendors.googleCloudVertex,
        endpoint: base,
        apiKey: 'AQ.test',
      );

      final catalog = await LLMDispatcher().discoverModels(config);
      expect(catalog, isNotEmpty);
      expect(catalog.every((m) => m.rawData['source'] == 'vendor-catalog'), isTrue);
      expect(catalog.map((m) => m.modelId), contains('gemini-nano-banana-3'));
      expect(catalog.map((m) => m.modelId), contains('gemini-4-neon'));

      for (final errCode in [401, 403]) {
        status = errCode;
        await expectLater(
          LLMDispatcher().discoverModels(config),
          throwsA(isA<LLMApiException>().having((e) => e.statusCode, 'statusCode', errCode)),
        );
      }
    });

    test(
      'ChannelProbeService verifies completion probe when discovery returns catalog only',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() async {
          LLMClientPool.disposeAll();
          await server.close(force: true);
        });
        var completionStatus = 400;
        var completionCount = 0;
        server.listen((request) async {
          request.response.headers.contentType = ContentType.json;
          if (request.method == 'GET') {
            request.response.statusCode = 404;
            request.response.write(
              jsonEncode({
                'error': {'code': 404, 'message': 'no listing'},
              }),
            );
          } else {
            completionCount++;
            request.response.statusCode = completionStatus;
            request.response.write(
              jsonEncode({
                'error': {'code': completionStatus, 'message': 'probe $completionStatus'},
              }),
            );
          }
          await request.response.close();
        });

        final config = LLMModelConfig(
          modelId: ChannelProbeService.probeModelId,
          channelType: Vendors.googleCloudVertex,
          endpoint: 'http://127.0.0.1:${server.port}/v1beta1/publishers/google',
          apiKey: 'AQ.test',
        );

        final connected = await ChannelProbeService().probe(config);
        expect(connected.status, ChannelProbeStatus.connectedNoModels);
        expect(completionCount, 1);

        completionStatus = 401;
        final authFailed = await ChannelProbeService().probe(config);
        expect(authFailed.status, ChannelProbeStatus.authFailed);
        expect(completionCount, 2);
      },
    );
  });

  group('End-to-end HTTP requests on Google Cloud vendor', () {
    setUp(() {
      HttpOverrides.global = null;
    });

    test(
      'sync Nano Banana 3 request sends x-goog-api-key, no ?key=, and imageOutputOptions',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() async {
          LLMClientPool.disposeAll();
          await server.close(force: true);
        });

        Uri? capturedUri;
        String? capturedAuth;
        String? capturedApiKey;
        Map<String, dynamic>? capturedBody;

        server.listen((request) async {
          capturedUri = request.uri;
          capturedAuth = request.headers.value('authorization');
          capturedApiKey = request.headers.value('x-goog-api-key');
          capturedBody =
              jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'ok'},
                    ],
                  },
                  'finishReason': 'STOP',
                },
              ],
            }),
          );
          await request.response.close();
        });

        final config = LLMModelConfig(
          modelId: 'gemini-nano-banana-3',
          channelType: Vendors.googleCloudVertex,
          endpoint: 'http://127.0.0.1:${server.port}/v1beta1/publishers/google/',
          apiKey: 'AQ.Ab8RN6_express',
        );
        final resp = await LLMDispatcher().generate(
          config,
          [LLMMessage(role: LLMRole.user, content: 'Render a cube')],
          options: const {'background': 'transparent', 'outputFormat': 'png'},
        );

        expect(resp.text, 'ok');
        expect(
          capturedUri?.path,
          '/v1beta1/publishers/google/models/gemini-nano-banana-3:generateContent',
        );
        expect(capturedUri?.queryParameters, isEmpty);
        expect(capturedApiKey, 'AQ.Ab8RN6_express');
        expect(capturedAuth, isNull);
        final genConfig = capturedBody?['generationConfig'] as Map<String, dynamic>;
        expect(genConfig.containsKey('responseFormat'), isFalse);
        expect(genConfig['imageConfig'], {
          'background': 'TRANSPARENT',
          'imageOutputOptions': {'mimeType': 'image/png'},
        });
      },
    );

    test('streaming request on project endpoint uses OAuth Bearer and SSE', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        LLMClientPool.disposeAll();
        await server.close(force: true);
      });

      Uri? capturedUri;
      String? capturedAuth;
      String? capturedApiKey;

      server.listen((request) async {
        capturedUri = request.uri;
        capturedAuth = request.headers.value('authorization');
        capturedApiKey = request.headers.value('x-goog-api-key');
        request.response.headers.contentType = ContentType(
          'text',
          'event-stream',
          charset: 'utf-8',
        );
        request.response.write(
          'data: ${jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'hello gcp'},
                  ],
                },
                'finishReason': 'STOP',
              },
            ],
          })}\n\n',
        );
        await request.response.close();
      });

      final config = LLMModelConfig(
        modelId: 'gemini-2.5-flash',
        channelType: Vendors.googleCloudVertex,
        endpoint:
            'http://127.0.0.1:${server.port}/v1beta1/projects/p1/locations/us-central1/publishers/google',
        apiKey: 'ya29.test_oauth_token',
      );
      final chunks = await LLMDispatcher().generateStream(config, [
        LLMMessage(role: LLMRole.user, content: 'hi'),
      ]).toList();

      expect(chunks.map((c) => c.textPart).whereType<String>().join(), 'hello gcp');
      expect(
        capturedUri?.path,
        '/v1beta1/projects/p1/locations/us-central1/publishers/google/models/gemini-2.5-flash:streamGenerateContent',
      );
      expect(capturedUri?.queryParameters, {'alt': 'sse'});
      expect(capturedAuth, 'Bearer ya29.test_oauth_token');
      expect(capturedApiKey, isNull);
    });
  });

  group('Veo polling on Google Cloud vs AI Studio', () {
    setUp(() {
      HttpOverrides.global = null;
    });

    test('polls via POST :fetchPredictOperation for google-cloud-vertex and GET for googleRest', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        LLMClientPool.disposeAll();
        await server.close(force: true);
      });

      final recorded = <({String method, String path, String body})>[];
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        recorded.add((method: request.method, path: request.uri.path, body: body));
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'name': 'op-1', 'done': false}));
        await request.response.close();
      });

      const opName =
          'projects/p1/locations/us-central1/publishers/google/models/veo-3.0-generate-001/operations/op-1';
      final gcpTarget = LLMTarget(
        config: LLMModelConfig(
          modelId: 'veo-3.0-generate-001',
          channelType: Vendors.googleCloudVertex,
          endpoint:
              'http://127.0.0.1:${server.port}/v1beta1/projects/p1/locations/us-central1/publishers/google',
          apiKey: 'ya29.token',
        ),
        vendor: Vendors.byId(Vendors.googleCloudVertex),
        model: ModelDescriptor.of('veo-3.0-generate-001'),
      );
      await GeminiVeoProtocol().poll(gcpTarget, opName);

      final restTarget = LLMTarget(
        config: LLMModelConfig(
          modelId: 'veo-3.0-generate-001',
          channelType: Vendors.googleRest,
          endpoint: 'http://127.0.0.1:${server.port}/v1beta',
          apiKey: 'AIza-key',
        ),
        vendor: Vendors.byId(Vendors.googleRest),
        model: ModelDescriptor.of('veo-3.0-generate-001'),
      );
      await GeminiVeoProtocol().poll(restTarget, 'operations/op-2');

      expect(recorded.length, 2);
      expect(recorded[0].method, 'POST');
      expect(
        recorded[0].path,
        '/v1beta1/projects/p1/locations/us-central1/publishers/google/models/veo-3.0-generate-001:fetchPredictOperation',
      );
      expect(jsonDecode(recorded[0].body), {'operationName': opName});

      expect(recorded[1].method, 'GET');
      expect(recorded[1].path, '/v1beta/operations/op-2');
      expect(recorded[1].body, isEmpty);
    });

    test(
      'veoPollResult converts Vertex inline bytesBase64Encoded videos into data-URI samples',
      () {
        final result = veoPollResult(
          {
            'name': 'op-1',
            'done': true,
            'response': {
              'videos': [
                {'bytesBase64Encoded': 'AAAA', 'mimeType': 'video/mp4'},
              ],
            },
          },
          'op-1',
          regionalEndpoint,
        );
        final response = result['response'] as Map<String, dynamic>;
        expect(response.containsKey('videos'), isFalse);
        final generated = response['generateVideoResponse'] as Map<String, dynamic>;
        final samples = generated['generatedSamples'] as List;
        expect(samples, hasLength(1));
        final video = (samples.first as Map)['video'] as Map<String, dynamic>;
        expect(video['uri'], 'data:video/mp4;base64,AAAA');
        expect(video[videoRequiresAuthKey], isFalse);
      },
    );

    test('veoPollResult surfaces a clear error for Vertex videos[] gcsUri payload', () {
      expect(
        () => veoPollResult(
          {
            'name': 'op-1',
            'done': true,
            'response': {
              'videos': [
                {'gcsUri': 'gs://bucket/output.mp4', 'mimeType': 'video/mp4'},
              ],
            },
          },
          'op-1',
          regionalEndpoint,
        ),
        throwsA(
          isA<LLMApiException>()
              .having((e) => e.isJobEnded, 'isJobEnded', isTrue)
              .having((e) => e.message, 'message', contains('gs://bucket/output.mp4'))
              .having((e) => e.message, 'message', contains('storageUri')),
        ),
      );
    });

    test('veoPollResult surfaces response-level raiMediaFilteredReasons when no videos exist', () {
      expect(
        () => veoPollResult(
          {
            'name': 'op-1',
            'done': true,
            'response': {
              'raiMediaFilteredReasons': ['SAFETY'],
            },
          },
          'op-1',
          regionalEndpoint,
        ),
        throwsA(
          isA<LLMApiException>()
              .having((e) => e.isJobEnded, 'isJobEnded', isTrue)
              .having((e) => e.message, 'message', contains('SAFETY')),
        ),
      );
    });
  });
}
