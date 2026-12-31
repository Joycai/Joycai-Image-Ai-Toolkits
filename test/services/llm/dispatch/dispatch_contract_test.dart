import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/dispatch/dispatch_deadline_policy.dart';
import 'package:joycai_image_ai_toolkits/services/llm/dispatch/dispatch_discovery_executor.dart';
import 'package:joycai_image_ai_toolkits/services/llm/dispatch/dispatch_stream_adapter.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart' show LLMDispatcher;
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  final dispatcher = LLMDispatcher();
  LLMModelConfig config(String vendor, String model, {int? cap, String? pin}) => LLMModelConfig(
    channelType: vendor,
    modelId: model,
    apiKey: 'unused',
    endpoint: 'https://example.invalid',
    maxOutputTokens: cap,
    wireProtocol: pin,
  );

  test('deadline follows wire cap, then stored cap, then hint, without changing options', () {
    final options = {expectedOutputTokensKey: 9000};
    final uncapped = config(Vendors.openAIRest, 'chat');
    final capped = config(Vendors.openAIRest, 'chat', cap: 6000);
    expect(dispatcher.generateTimeout(uncapped, options: options), const Duration(seconds: 420));
    expect(dispatcher.generateTimeout(capped, options: options), const Duration(seconds: 300));
    expect(
      dispatcher.generateTimeout(capped, options: {...options, 'maxTokens': 1}),
      const Duration(minutes: 2),
    );
    expect(
      dispatcher.generateTimeout(uncapped, options: {'maxTokens': 99999}),
      const Duration(minutes: 10),
    );
    expect(options, {expectedOutputTokensKey: 9000});
  });

  test('layer and group deadlines share the image ceiling', () {
    expect(DispatchDeadlinePolicy.images(null), const Duration(minutes: 5));
    expect(DispatchDeadlinePolicy.images({'maxImages': '2'}), const Duration(seconds: 340));
    expect(
      DispatchDeadlinePolicy.images({'imageTask': 'layers', 'maxImages': 1}),
      const Duration(minutes: 15),
    );
  });

  test('buffered generation keeps billing and layer data on the correct image', () async {
    final first = Uint8List.fromList([1]);
    final second = Uint8List.fromList([2]);
    const layer = GeneratedImageLayer(zIndex: 3);
    const metadata = {'input_image_count': 1, 'reported_cost_usd': 0.5};
    final response = LLMResponse(
      text: 'caption',
      generatedImages: [first, second],
      imageLayers: const [layer],
      metadata: metadata,
    );
    final chunks = await singleShotChunks(response).toList();
    expect(chunks, hasLength(4));
    expect(chunks.first.textPart, 'caption');
    expect(chunks[1].imagePart, same(first));
    expect(chunks[1].imageLayer, same(layer));
    expect(chunks[2].imagePart, same(second));
    expect(chunks[2].imageLayer, isNull);
    expect(chunks.skip(1).map((chunk) => chunk.metadata), everyElement(metadata));
    expect(chunks.map((chunk) => chunk.isDone), [false, false, false, true]);
  });

  test('catalog fallback cannot hide credentials, server or transport failures', () async {
    final target = dispatcher.resolveTarget(config(Vendors.minimax, 'MiniMax-M3'));
    for (final status in [404, 405]) {
      final listed = await discoverWithCatalog(
        target,
        (_) async => throw LLMApiException('missing', statusCode: status),
      );
      expect(listed.map((model) => model.modelId), contains('image-01'));
    }
    for (final failure in [
      for (final status in [401, 403, 429, 500]) LLMApiException('failed', statusCode: status),
      StateError('connection failed'),
    ]) {
      await expectLater(
        discoverWithCatalog(target, (_) async => throw failure),
        throwsA(same(failure)),
      );
    }
  });

  test('native, relay and stale pin image routes keep streaming and billing decisions aligned', () {
    for (final (vendor, model, pin, buffered) in [
      (Vendors.dashscope, 'wan2.7-image', 'dashscope-images-async', true),
      (Vendors.dashscope, 'wan2.7-image', 'unknown', true),
      (Vendors.openAIRest, 'wan2.7-image', null, false),
      (Vendors.minimaxAnthropic, 'image-01', null, true),
      (Vendors.openAIRest, 'image-01', null, false),
    ]) {
      final input = config(vendor, model, pin: pin);
      expect(dispatcher.streamIsSingleShot(input), buffered, reason: '$vendor $model $pin');
      expect(dispatcher.isBilledOnSubmit(input), isTrue, reason: '$vendor $model $pin');
    }
  });
}
