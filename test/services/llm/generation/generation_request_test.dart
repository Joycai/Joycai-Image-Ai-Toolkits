import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_request.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_schema.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_value.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_capabilities.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  final schema = LLMDispatcher.generationSchemaFor(
    channelType: Vendors.xaiApi,
    modelId: 'grok-imagine-video',
    tag: 'video',
  );
  GenerationRequest request() => GenerationRequest(
    prompt: 'a cat',
    operation: GenerationOperation.textVideo,
    values: schema.readLegacy({'seconds': '9'}),
    media: const [],
    modelId: 'grok-imagine-video',
    channelType: Vendors.xaiApi,
    protocolId: schema.protocol?.id,
    profileId: schema.profileId,
  );

  test(
    'versioned snapshot round trips typed values, media and intent without runtime controls',
    () {
      final restored = GenerationRequest.fromJson(
        jsonDecode(jsonEncode(request().toJson())) as Map<String, dynamic>,
      );
      expect(restored.values['seconds'], const GenerationValue(GenerationValueKind.integer, 9));
      expect(restored.prompt, 'a cat');
      expect(restored.operation, GenerationOperation.textVideo);
      expect(restored.toJson(), isNot(contains('apiKey')));
      expect(restored.values.clear, throwsUnsupportedError);
      expect(restored.media.clear, throwsUnsupportedError);
    },
  );

  test('nested intent wins over stray flat keys; legacy task metadata survives unchanged', () {
    final options = generationTaskOptions({
      'generation': request().toJson(),
      'seconds': '1',
      'imagePrefix': 'keep',
    });
    expect(options['seconds'], '9');
    expect(options['imagePrefix'], 'keep');
    expect(generationTaskOptions({'prompt': 'old', 'seconds': '5', 'retryCount': 2}), {
      'prompt': 'old',
      'seconds': '5',
      'retryCount': 2,
    });
  });

  test('an unknown future codec is rejected, never treated as a legacy request', () {
    expect(
      () => GenerationRequest.fromJson({...request().toJson(), 'version': 99}),
      throwsFormatException,
    );
  });

  test('changing the queued protocol rejects before network access', () async {
    final config = LLMModelConfig(
      modelId: 'grok-imagine-video',
      channelType: Vendors.openAIRest,
      endpoint: 'http://127.0.0.1:1/v1',
      apiKey: 'unused',
      tag: 'video',
    );
    await expectLater(
      LLMDispatcher().startLongRunning(
        config,
        [LLMMessage(role: LLMRole.user, content: 'a cat')],
        options: {'generation': request().toJson()},
      ),
      throwsA(isA<LLMApiException>().having((e) => e.toString(), 'reason', contains('changed'))),
    );
  });

  test('compatible credential or endpoint updates leave the semantic contract valid', () {
    expect(
      request().matches(model: 'grok-imagine-video', vendor: Vendors.xaiApi, schema: schema),
      isTrue,
    );
    expect(request().matches(model: 'new-model', vendor: Vendors.xaiApi, schema: schema), isFalse);
  });

  test('historical profiles round trip and match only forward on their original wire', () {
    const model = 'saved-image-model';
    const vendor = Vendors.openAIRest;
    for (final (wire, oldProfile, currentProfile) in [
      (WireProtocol.openaiImages, 'openaiImage2', 'openaiImage26'),
      (WireProtocol.dashscopeImagesSync, 'dashscopeQwenImage', 'dashscopeQwenImage21'),
      (WireProtocol.dashscopeImagesSync, 'dashscopeQwenImage', 'dashscopeQwenImage3'),
    ]) {
      final original = {
        ...request().toJson(),
        'modelId': model,
        'channelType': vendor,
        'operation': GenerationOperation.textImage.name,
        'protocolId': wire.id,
        'profileId': oldProfile,
        'modelRowId': 12,
        'channelRowId': 34,
      };
      GenerationRequest restore([Map<String, dynamic> overrides = const {}]) =>
          GenerationRequest.fromJson({...original, ...overrides});
      GenerationSchema effective(WireProtocol protocol, String profile) => GenerationSchema(
        protocol: protocol,
        capabilities: ModelCapabilities.profiles[profile]!,
        profileId: profile,
      );

      final current = effective(wire, currentProfile);
      final restored = restore();
      expect(restored.toJson(), original);
      expect(restored.matches(model: model, vendor: vendor, schema: current), isTrue);
      expect(restored.matches(model: 'other', vendor: vendor, schema: current), isFalse);
      expect(restored.matches(model: model, vendor: Vendors.xaiApi, schema: current), isFalse);
      expect(
        restore({'schemaVersion': GenerationSchema.version + 1})
            .matches(model: model, vendor: vendor, schema: current),
        isFalse,
      );
      expect(
        restore({'profileId': currentProfile})
            .matches(model: model, vendor: vendor, schema: effective(wire, oldProfile)),
        isFalse,
      );
      final otherWire = wire == WireProtocol.openaiImages
          ? WireProtocol.dashscopeImagesSync
          : WireProtocol.dashscopeImagesAsync;
      final otherSchema = effective(otherWire, currentProfile);
      expect(restored.matches(model: model, vendor: vendor, schema: otherSchema), isFalse);
      expect(
        restore({'protocolId': otherWire.id})
            .matches(model: model, vendor: vendor, schema: otherSchema),
        isFalse,
      );
    }
  });

  test('unchanged automatic and fixed routes retain their historical upgrades', () {
    for (final (vendor, model, wire, oldProfile, currentProfile) in [
      (
        Vendors.googleRest,
        'gpt-image-2.6',
        WireProtocol.chatImage,
        'openaiImage2',
        'openaiImage26',
      ),
      (
        Vendors.openAIRest,
        'qwen-image-3.0',
        WireProtocol.chatImage,
        'dashscopeQwenImage',
        'dashscopeQwenImage3',
      ),
      (Vendors.midjourneyProxy, 'gpt-image-2.6', null, 'openaiImage2', 'openaiImage26'),
    ]) {
      final current = LLMDispatcher.generationSchemaFor(
        channelType: vendor,
        modelId: model,
        tag: 'image',
      );
      expect(current.protocol, wire);
      expect(current.profileId, currentProfile);
      final restored = GenerationRequest.fromJson({
        ...request().toJson(),
        'modelId': model,
        'channelType': vendor,
        'operation': GenerationOperation.textImage.name,
        'protocolId': wire?.id,
        'profileId': oldProfile,
      });
      expect(restored.matches(model: model, vendor: vendor, schema: current), isTrue);
    }
  });
}
