import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  const developer = 'https://generativelanguage.googleapis.com/v1beta';
  const vertex = 'https://aiplatform.googleapis.com/v1beta1/projects/test/locations/global';
  final dispatcher = LLMDispatcher();
  LLMModelConfig route({
    String vendor = Vendors.officialGoogle,
    String endpoint = developer,
    String model = 'gemini-nano-banana-3',
    String tag = 'image',
    String? protocol,
    String? profile,
    String key = 'test',
  }) => LLMModelConfig(
    modelId: model,
    channelType: vendor,
    endpoint: endpoint,
    apiKey: key,
    tag: tag,
    wireProtocol: protocol,
    generationProfile: profile,
  );

  test('allows documented native alpha routes for the actual model', () {
    for (final config in [
      route(),
      route(vendor: Vendors.googleRest),
      route(protocol: WireProtocol.geminiInteractionsImage.id),
      route(vendor: Vendors.googleCloudVertex, endpoint: '$vertex/publishers/google'),
      route(
        vendor: Vendors.googleCloudVertex,
        endpoint: '$vertex/publishers/google',
        protocol: WireProtocol.geminiInteractionsImage.id,
      ),
    ]) {
      expect(
        dispatcher.canProcessImage(config),
        isTrue,
        reason: '${config.endpoint} ${config.wireProtocol}',
      );
    }
  });

  test('rejects incompatible routes, missing credentials and profile-only claims', () {
    for (final config in [
      route(key: ' '),
      route(model: 'gemini-3-pro-image-preview', profile: 'geminiImageV3'),
      route(profile: 'openaiImage'),
      route(protocol: WireProtocol.geminiInteractionsImage.id, profile: 'unknown-profile'),
      route(tag: 'chat'),
      route(vendor: Vendors.newApiGemini),
      route(endpoint: developer.replaceFirst('v1beta', 'v1')),
      route(endpoint: '$developer/openai'),
      route(endpoint: 'https://relay.invalid/v1beta'),
      route(
        vendor: Vendors.googleCloudVertex,
        endpoint: 'https://aiplatform.googleapis.com/v1beta1/publishers/google',
      ),
    ]) {
      expect(
        dispatcher.canProcessImage(config),
        isFalse,
        reason: '${config.endpoint} ${config.wireProtocol}',
      );
    }
  });

  test('NB3 image processing requires a global Vertex endpoint on either wire', () {
    for (final region in ['us', 'eu']) {
      final regional = vertex.replaceFirst('/global', '/$region');
      for (final pin in [null, WireProtocol.geminiInteractionsImage.id]) {
        expect(
          dispatcher.canProcessImage(
            route(
              vendor: Vendors.googleCloudVertex,
              endpoint: '$regional/publishers/google',
              protocol: pin,
            ),
          ),
          isFalse,
          reason: '$region $pin',
        );
      }
    }
  });
}
