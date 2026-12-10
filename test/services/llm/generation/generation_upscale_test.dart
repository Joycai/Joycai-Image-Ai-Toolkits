import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_request.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_schema.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_validator.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_value.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_descriptor.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_interactions_payload.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_payload.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/openai_chat_payload.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/protocol.dart' show LLMTarget;
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

/// P3 first slice: NB3's `upscale` operation. The form converges (ratio,
/// thinking and group count hidden; target tiers 2K/4K/8K), a source is
/// required and a prompt is neither required nor sent, pre-task snapshots
/// stay runnable, and the three Gemini wires spell the task their own way.
void main() {
  final schema = LLMDispatcher.generationSchemaFor(
    channelType: Vendors.officialGoogle,
    modelId: 'gemini-nano-banana-3',
    tag: 'image',
  );

  GenerationValue choice(String value) => GenerationValue(GenerationValueKind.choice, value);

  Map<String, GenerationValue> draft(String task, {String size = 'not_set'}) => {
    'imageTask': choice(task),
    'aspectRatio': choice('16:9'),
    'thinkingLevel': choice('high'),
    'imageSize': choice(size),
    'background': choice('not_set'),
    'outputFormat': choice('not_set'),
  };

  group('schema', () {
    test('upscale is a mode of imageTask and converges the form', () {
      final media = [const GenerationMedia(GenerationMediaRole.reference, '/a.png')];
      expect(schema.operation(draft('upscale'), media), GenerationOperation.upscale);
      expect(schema.operation(draft('generate'), media), GenerationOperation.editImage);
      for (final key in ['aspectRatio', 'thinkingLevel', 'maxImages']) {
        expect(
          schema.fieldState(key, GenerationOperation.upscale),
          GenerationFieldState.inactive,
          reason: key,
        );
      }
      expect(
        schema.fieldState('imageSize', GenerationOperation.upscale),
        GenerationFieldState.active,
      );
      // Generate keeps the whole form.
      expect(
        schema.fieldState('aspectRatio', GenerationOperation.editImage),
        GenerationFieldState.active,
      );
    });

    test('the target tiers are 2K/4K/8K and a parked value lands in them', () {
      final spec = schema.params.firstWhere((p) => p.key == 'imageSize').legacy;
      expect(schema.optionsFor(spec, GenerationOperation.upscale).map((o) => o.value), [
        '2K',
        '4K',
        '8K',
      ]);
      expect(schema.optionsFor(spec, GenerationOperation.editImage), spec.options);
      for (final parked in ['not_set', '1K']) {
        final effective = schema.effective(
          draft('upscale', size: parked),
          GenerationOperation.upscale,
        );
        expect(effective['imageSize']!.value, '2K', reason: parked);
      }
      final kept = schema.effective(draft('upscale', size: '4K'), GenerationOperation.upscale);
      expect(kept['imageSize']!.value, '4K');
      // Absent draft takes the operation default, and inactive keys drop out.
      final absent = schema.effective({
        'imageTask': choice('upscale'),
      }, GenerationOperation.upscale);
      expect(absent['imageSize']!.value, '2K');
      expect(absent.containsKey('aspectRatio'), isFalse);
      expect(absent.containsKey('thinkingLevel'), isFalse);
    });

    test('a source is required; a prompt is neither required nor measured', () {
      final values = schema.effective(draft('upscale'), GenerationOperation.upscale);
      expect(
        schema.validate(values, const []).map((d) => d.code),
        contains('upscaleSourceRequired'),
      );
      final media = [const GenerationMedia(GenerationMediaRole.reference, '/a.png')];
      expect(
        schema.validate(values, media).map((d) => d.code),
        isNot(contains('upscaleSourceRequired')),
      );
      expect(schema.validatePrompt('', const [], GenerationOperation.upscale), isEmpty);
      expect(schema.validatePrompt('x' * 100000, media, GenerationOperation.upscale), isEmpty);
      // The prompt requirement for generate lives in the form's CTA, not in
      // this wire's contract; upscale's exemption is absolute either way.
      expect(schema.allowsEmptyPrompt(const [], operation: GenerationOperation.upscale), isTrue);
    });
  });

  group('queued snapshots', () {
    // A task queued before the task selector existed: no imageTask anywhere.
    // [size] is what the legacy options carry; [requestSize] what the snapshot
    // recorded — differing them is the tamper the guard must still catch.
    Map<String, dynamic> preTaskOptions({String size = 'not_set', String? requestSize}) {
      final request = GenerationRequest(
        prompt: 'enlarge this',
        operation: GenerationOperation.editImage,
        values: {
          'aspectRatio': choice('16:9'),
          // `not_set` encodes as the unset kind, exactly as a pre-task
          // snapshot wrote it.
          'thinkingLevel': const GenerationValue(GenerationValueKind.unset),
          'imageSize': requestSize == null
              ? const GenerationValue(GenerationValueKind.unset)
              : choice(requestSize),
          'background': const GenerationValue(GenerationValueKind.unset),
          'outputFormat': const GenerationValue(GenerationValueKind.unset),
        },
        media: [const GenerationMedia(GenerationMediaRole.reference, '')],
        modelId: 'gemini-nano-banana-3',
        channelType: Vendors.officialGoogle,
        protocolId: schema.protocol?.id,
        profileId: schema.profileId,
      );
      return {
        'prompt': 'enlarge this',
        'aspectRatio': '16:9',
        'imageSize': size,
        GenerationRequest.taskKey: request.toJson(),
      };
    }

    final history = [
      LLMMessage(
        role: LLMRole.user,
        content: 'enlarge this',
        attachments: [
          LLMAttachment.fromBytes(Uint8List.fromList([1, 2, 3]), 'image/png'),
        ],
      ),
    ];

    test('a pre-task snapshot gains only the missing generate default', () async {
      final out = await validateGeneration(schema, history, preTaskOptions());
      expect(out, isNotNull);
    });

    test('a changed explicit value still fails the snapshot guard', () async {
      await expectLater(
        validateGeneration(schema, history, preTaskOptions(size: '4K')),
        throwsA(isA<LLMApiException>()),
      );
    });
  });

  group('wire spelling', () {
    final history = [
      LLMMessage(
        role: LLMRole.user,
        content: '',
        attachments: [
          LLMAttachment.fromBytes(Uint8List.fromList([1, 2, 3]), 'image/png'),
        ],
      ),
    ];

    test('native generateContent sends imageConfig.task UPSCALE', () {
      // Options as `effective` hands them over: the ratio already dropped.
      final payload = prepareGooglePayload(
        history,
        {'imageTask': 'upscale', 'imageSize': '4K'},
        'https://generativelanguage.googleapis.com/v1beta',
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
      );
      expect(payload['generationConfig'], {
        'responseModalities': ['IMAGE'],
        'imageConfig': {'imageSize': '4K', 'task': 'UPSCALE'},
      });
      expect(payload['contents'], [
        {
          'role': 'user',
          'parts': [
            {
              'inlineData': {'mimeType': 'image/png', 'data': 'AQID'},
            },
          ],
        },
      ]);
      final generate = prepareGooglePayload(
        history,
        {'imageTask': 'generate'},
        'https://generativelanguage.googleapis.com/v1beta',
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
      );
      expect((generate['generationConfig'] as Map?)?['imageConfig'], isNull);
    });

    test('the OpenAI-compatible dialect sends lowercase task twice', () {
      final config = LLMModelConfig(
        modelId: 'gemini-nano-banana-3',
        channelType: Vendors.newApiGemini,
        endpoint: 'https://relay.example.com/v1',
        apiKey: 'k',
      );
      final target = LLMTarget(
        config: config,
        vendor: Vendors.byId(config.channelType),
        model: ModelDescriptor.of(config.modelId),
      );
      final payload = prepareOpenAIChatPayload(target, history, {
        'imageTask': 'upscale',
        'imageSize': '2K',
      }, isStreaming: false);
      expect(payload['image_config']['task'], 'upscale');
      expect(payload['extra_body']['google']['image_config']['task'], 'upscale');
    });

    test('Interactions sends generation_config.image_config.task', () {
      final payload = prepareInteractionsPayload(
        history,
        {'imageTask': 'upscale', 'imageSize': '2K'},
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
      );
      expect(payload['generation_config'], {
        'image_config': {'task': 'upscale'},
      });
      expect(payload['response_format'], {'type': 'image', 'image_size': '2K'});
      expect(payload['input'], [
        {'type': 'image', 'mime_type': 'image/png', 'data': 'AQID'},
      ]);
      final generate = prepareInteractionsPayload(
        history,
        {'imageTask': 'generate'},
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
      );
      expect((generate['generation_config'] as Map?)?['image_config'], isNull);
    });

    test('an unknown task value is refused before transport', () {
      expect(
        () => prepareGooglePayload(
          history,
          {'imageTask': 'layers'},
          'https://generativelanguage.googleapis.com/v1beta',
          emitsImages: true,
          modelId: 'gemini-nano-banana-3',
        ),
        throwsA(isA<LLMApiException>()),
      );
    });
  });
}
