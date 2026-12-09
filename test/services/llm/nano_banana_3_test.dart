import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_profiles.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_schema.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_capabilities.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_descriptor.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_family.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_payload.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/openai_chat_payload.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/protocol.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  const id = 'gemini-nano-banana-3';
  final history = [LLMMessage(role: LLMRole.user, content: 'Draw a transparent sticker')];
  final dispatcher = LLMDispatcher();
  final schema = LLMDispatcher.generationSchemaFor(
    channelType: Vendors.officialGoogle,
    modelId: id,
  );

  test('official and namespaced IDs discover as image models with geminiImageV3', () {
    for (final name in [id, 'models/$id', 'google/$id', id.toUpperCase()]) {
      expect(ModelFamilyClassifier.classify(name), ModelFamily.geminiImage);
      expect(ModelFamilyClassifier.inferTag(name), 'image');
      final caps = ModelCapabilities.forModel(name);
      expect(caps.profileId, 'geminiImageV3');
      expect(caps.longRunning, isTrue);
      expect(caps.maxReferenceImages, 14);
    }
    expect(schema.protocol, WireProtocol.chatImage);
    expect(GenerationProfiles.compatible(WireProtocol.geminiImage), contains('geminiImageV3'));
    expect(
      GenerationProfiles.resolve('geminiImageV3', WireProtocol.geminiImage),
      same(ModelCapabilities.profiles['geminiImageV3']),
    );
    final config = LLMModelConfig(
      modelId: id,
      channelType: Vendors.officialGoogle,
      endpoint: 'https://generativelanguage.googleapis.com/v1beta',
      apiKey: 'test',
    );
    expect(dispatcher.generateTimeout(config), const Duration(minutes: 5));
  });

  test('schema accepts 8K, background, png/jpeg and rejects 512px, transparent+jpeg, 15th ref', () {
    final valid = schema.readLegacy({
      'imageSize': '8K',
      'aspectRatio': '1:8',
      'thinkingLevel': 'high',
      'background': 'transparent',
      'outputFormat': 'png',
    });
    final media = List.generate(
      14,
      (i) => GenerationMedia(GenerationMediaRole.reference, '$i.png'),
    );
    expect(schema.validate(valid, media), isEmpty);
    expect(
      schema
          .validate(valid, [
            ...media,
            const GenerationMedia(GenerationMediaRole.reference, '15.png'),
          ])
          .map((d) => d.code),
      contains('tooManyReferences'),
    );
    for (final values in [
      {'imageSize': '512'},
      {'thinkingLevel': 'low'},
      {'aspectRatio': '7:1'},
      {'background': 'checkerboard'},
      {'outputFormat': 'webp'},
    ]) {
      expect(
        schema.validate(schema.readLegacy(values), []).map((d) => d.code),
        contains('invalidParameter'),
      );
    }
    expect(
      schema
          .validate(schema.readLegacy({'background': 'transparent', 'outputFormat': 'jpeg'}), [])
          .map((d) => d.code),
      contains('transparentJpeg'),
    );
    final aspect = schema.params.firstWhere((p) => p.key == 'aspectRatio');
    expect(aspect.legacy.options.where((o) => o.value != 'not_set'), hasLength(14));
  });

  test(
    'native payload encodes 8K, thinking, background and responseFormat; defaults omit them',
    () {
      final payload = prepareGooglePayload(
        history,
        schema.legacyOptions(
          schema.readLegacy({
            'thinkingLevel': 'medium',
            'aspectRatio': '16:9',
            'imageSize': '8K',
            'background': 'transparent',
            'outputFormat': 'png',
          }),
        ),
        null,
        emitsImages: true,
      );
      expect(payload['generationConfig'], {
        'responseModalities': ['TEXT', 'IMAGE'],
        'thinkingConfig': {'thinkingLevel': 'MEDIUM'},
        'imageConfig': {'aspectRatio': '16:9', 'imageSize': '8K', 'background': 'TRANSPARENT'},
        'responseFormat': {
          'image': {'mimeType': 'IMAGE_PNG'},
        },
      });

      final opaqueJpeg = prepareGooglePayload(
        history,
        schema.legacyOptions(schema.readLegacy({'background': 'opaque', 'outputFormat': 'jpeg'})),
        null,
        emitsImages: true,
      );
      expect(opaqueJpeg['generationConfig'], {
        'responseModalities': ['TEXT', 'IMAGE'],
        'imageConfig': {'background': 'OPAQUE'},
        'responseFormat': {
          'image': {'mimeType': 'IMAGE_JPEG'},
        },
      });

      final autoBg = prepareGooglePayload(
        history,
        schema.legacyOptions(schema.readLegacy({'background': 'auto'})),
        null,
        emitsImages: true,
      );
      expect(autoBg['generationConfig'], {
        'responseModalities': ['TEXT', 'IMAGE'],
        'imageConfig': {'background': 'AUTO'},
      });

      final defaults = prepareGooglePayload(
        history,
        schema.legacyOptions(schema.readLegacy({})),
        null,
        emitsImages: true,
      );
      expect(defaults['generationConfig'], {
        'responseModalities': ['TEXT', 'IMAGE'],
      });

      // No structural key in the native payload may contain an underscore.
      void assertCamelCaseKeys(Object? node) {
        if (node is Map) {
          for (final entry in node.entries) {
            expect(entry.key.toString(), isNot(contains('_')));
            assertCamelCaseKeys(entry.value);
          }
        } else if (node is List) {
          for (final item in node) {
            assertCamelCaseKeys(item);
          }
        }
      }

      assertCamelCaseKeys(payload..remove('safetySettings'));

      expect(
        () => prepareGooglePayload(
          history,
          {'background': 'transparent', 'outputFormat': 'jpeg'},
          null,
          emitsImages: true,
        ),
        throwsA(isA<LLMApiException>()),
      );
      expect(
        () => prepareGooglePayload(history, {'background': 'bad'}, null, emitsImages: true),
        throwsA(isA<LLMApiException>()),
      );
      expect(
        () => prepareGooglePayload(history, {'outputFormat': 'webp'}, null, emitsImages: true),
        throwsA(isA<LLMApiException>()),
      );
    },
  );

  test('compatible chat carries 8K, background, response_format and thinking without effort', () {
    final config = LLMModelConfig(
      modelId: id,
      channelType: Vendors.newApiOpenAI,
      endpoint: 'https://relay.example/v1',
      apiKey: 'test',
      reasoningEffort: ReasoningEffort.high,
    );
    final target = LLMTarget(
      config: config,
      vendor: Vendors.byId(config.channelType),
      model: ModelDescriptor.of(id),
    );
    final payload = prepareOpenAIChatPayload(target, history, {
      'imageSize': '8K',
      'background': 'transparent',
      'outputFormat': 'png',
      'thinkingLevel': 'minimal',
    }, isStreaming: false);
    expect(payload['modalities'], ['image', 'text']);
    expect(payload['image_config'], {
      'person_generation': 'allow_all',
      'image_size': '8K',
      'background': 'transparent',
      'number_of_images': 1,
    });
    expect(payload['extra_body'], {
      'google': {
        'image_config': {'image_size': '8K', 'background': 'transparent'},
        'thinking_config': {'thinking_level': 'minimal'},
        'response_format': {
          'image': {'mime_type': 'IMAGE_PNG'},
        },
      },
    });
    expect(payload.containsKey('reasoning_effort'), isFalse);

    final formatOnly = prepareOpenAIChatPayload(target, history, {
      'outputFormat': 'jpeg',
    }, isStreaming: false);
    expect(formatOnly.containsKey('image_config'), isFalse);
    expect(formatOnly['extra_body'], {
      'google': {
        'response_format': {
          'image': {'mime_type': 'IMAGE_JPEG'},
        },
      },
    });

    final defaultPayload = prepareOpenAIChatPayload(target, history, {
      'background': 'not_set',
      'outputFormat': 'not_set',
    }, isStreaming: false);
    expect(defaultPayload.containsKey('extra_body'), isFalse);
    expect(defaultPayload.containsKey('image_config'), isFalse);

    expect(
      () => prepareOpenAIChatPayload(target, history, {
        'background': 'transparent',
        'outputFormat': 'jpeg',
      }, isStreaming: false),
      throwsA(isA<LLMApiException>()),
    );
  });

  test(
    'sync and streaming endpoints send identical Nano Banana 3 options and filter thoughts',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final seen = <(String, Map<String, dynamic>)>[];
      final responseBody = {
        'candidates': [
          {
            'content': {
              'parts': [
                {
                  'thought': true,
                  'inlineData': {
                    'data': base64Encode([9]),
                  },
                },
                {
                  'inlineData': {
                    'mimeType': 'image/png',
                    'data': base64Encode([1, 2, 3]),
                  },
                },
              ],
            },
            'finishReason': 'STOP',
          },
        ],
      };
      server.listen((request) async {
        final body = jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;
        seen.add((request.uri.path, body));
        if (request.uri.path.endsWith(':streamGenerateContent')) {
          request.response.headers.contentType = ContentType('text', 'event-stream');
          request.response.write('data: ${jsonEncode(responseBody)}\n\n');
        } else {
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(responseBody));
        }
        await request.response.close();
      });

      final config = LLMModelConfig(
        modelId: id,
        channelType: Vendors.officialGoogle,
        endpoint: 'http://127.0.0.1:${server.port}/v1beta',
        apiKey: 'test',
      );
      final options = {
        'thinkingLevel': 'high',
        'aspectRatio': '21:9',
        'imageSize': '8K',
        'background': 'transparent',
        'outputFormat': 'png',
      };

      final result = await dispatcher.generate(config, history, options: options);
      expect(result.generatedImages.single, [1, 2, 3]);
      final chunks = await dispatcher.generateStream(config, history, options: options).toList();
      expect(chunks.where((c) => c.imagePart != null).single.imagePart, [1, 2, 3]);
      expect(seen.map((r) => r.$1), [
        '/v1beta/models/$id:generateContent',
        '/v1beta/models/$id:streamGenerateContent',
      ]);
      expect(seen.first.$2, seen.last.$2);
      expect(seen.first.$2['generationConfig']['thinkingConfig'], {'thinkingLevel': 'HIGH'});
      expect(seen.first.$2['generationConfig']['imageConfig'], {
        'aspectRatio': '21:9',
        'imageSize': '8K',
        'background': 'TRANSPARENT',
      });
      expect(seen.first.$2['generationConfig']['responseFormat'], {
        'image': {'mimeType': 'IMAGE_PNG'},
      });
    },
  );
}
