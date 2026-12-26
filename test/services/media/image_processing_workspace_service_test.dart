import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';

void main() {
  late Directory folder;
  late ImageProcessingSource source;
  final transparent = _png(32, 24);
  final subject = ImageProcessingTarget(slot: 4, subject: 'Lamp');
  final base = ImageProcessingTarget(
    slot: 0,
    subject: '',
    isBackground: true,
    removeSubjects: ['Desk', 'Lamp', 'Title'],
  );

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('processing-service-');
    final path = '${folder.path}/original.png';
    await File(path).writeAsBytes(_png(64, 48, opaque: true));
    source = await ImageProcessingService().loadSource(path);
  });
  tearDown(() => folder.delete(recursive: true));

  test('requests one real alpha image and puts points in a separate reference', () async {
    final marked = ImageProcessingTarget(slot: 4, subject: 'Lamp', pins: [(x: .5, y: .5)]);
    var calls = 0;
    final service = ImageProcessingService(
      request: (model, message, options, cancelled) async {
        calls++;
        expect(model, 17);
        expect(options, containsPair('background', 'transparent'));
        expect(options, containsPair('outputFormat', 'png'));
        expect(options, containsPair('aspectRatio', '4:3'));
        expect(options, isNot(contains('imageTask')));
        expect(message.content, contains('Lamp'));
        expect(message.content, contains('Keep the cable'));
        expect(message.attachments, hasLength(2));
        final original = img.decodePng(message.attachments[0].bytes!)!;
        final pins = img.decodePng(message.attachments[1].bytes!)!;
        expect(original.getPixel(32, 24).r, isNot(220));
        expect(pins.getPixel(32, 24).r, 220);
        return [transparent];
      },
    );
    final result = await service.process(
      source: source,
      target: marked,
      modelId: 17,
      cancelled: () => false,
      correction: 'Keep the cable',
    );
    expect(calls, 1);
    final decoded = img.decodePng(result)!;
    expect((decoded.width, decoded.height), (64, 48));
    expect(decoded.getPixel(0, 0).a, 0);
    expect(decoded.getPixel(32, 24).a, 255);
  });

  test('reconstructs only the background, accepts opaque JPEG, and exports PNG', () async {
    final jpeg = img.encodeJpg(img.Image(width: 32, height: 24));
    final service = ImageProcessingService(
      request: (_, message, options, _) async {
        expect(options, containsPair('background', 'opaque'));
        expect(message.attachments, hasLength(1));
        expect(message.content, contains('Desk'));
        expect(message.content, contains('Lamp'));
        expect(message.content, contains('Title'));
        return [jpeg];
      },
    );
    final result = await service.process(
      source: source,
      target: base,
      modelId: 17,
      cancelled: () => false,
    );
    final decoded = img.decodePng(result)!;
    expect((decoded.width, decoded.height), (64, 48));
    expect(decoded.getPixel(0, 0).a, 255);
  });

  test('rejects missing, multiple, misaligned or alpha-less outputs', () async {
    for (final (bytes, failure) in <(List<Uint8List>, ImageProcessingFailure)>[
      ([], ImageProcessingFailure.invalidImage),
      ([transparent, transparent], ImageProcessingFailure.invalidImage),
      ([_png(64, 32)], ImageProcessingFailure.misaligned),
      ([_png(32, 24, opaque: true)], ImageProcessingFailure.invalidAlpha),
      (
        [img.encodePng(img.Image(width: 32, height: 24, numChannels: 4))],
        ImageProcessingFailure.invalidAlpha,
      ),
    ]) {
      final service = ImageProcessingService(request: (_, _, _, _) async => bytes);
      await expectLater(
        service.process(source: source, target: subject, modelId: 17, cancelled: () => false),
        throwsA(failure),
      );
    }
  });

  test('rejects foregrounds that lose subject or transparency on the source canvas', () async {
    for (final subjectPixel in [true, false]) {
      final output = img.Image(width: 128, height: 96, numChannels: 4);
      if (!subjectPixel) img.fill(output, color: img.ColorRgba8(80, 120, 160, 255));
      // Downsampling from 128×96 to 64×48 skips these odd coordinates.
      output.setPixelRgba(3, 3, 80, 120, 160, subjectPixel ? 255 : 0);
      final service = ImageProcessingService(
        request: (_, _, _, _) async => [img.encodePng(output)],
      );
      await expectLater(
        service.process(source: source, target: subject, modelId: 17, cancelled: () => false),
        throwsA(ImageProcessingFailure.invalidAlpha),
      );
    }
  });

  test('does not send a cancelled image or deliver a cancelled response', () async {
    var calls = 0;
    var cancelled = true;
    final service = ImageProcessingService(
      request: (_, _, _, _) async {
        calls++;
        cancelled = true;
        return [transparent];
      },
    );
    Future<Uint8List> run() =>
        service.process(source: source, target: subject, modelId: 17, cancelled: () => cancelled);
    await expectLater(run(), throwsA(isA<LLMCancelled>()));
    expect(calls, 0);
    cancelled = false;
    await expectLater(run(), throwsA(isA<LLMCancelled>()));
    expect(calls, 1);
  });

  test('detects source transparency and sends promptOverride/isPreprocess with 1K size', () async {
    final transparentSourcePath = '${folder.path}/transparent.png';
    await File(transparentSourcePath).writeAsBytes(transparent);
    final transparentSource = await ImageProcessingService().loadSource(transparentSourcePath);
    expect(source.hasTransparency, isFalse);
    expect(transparentSource.hasTransparency, isTrue);

    final preprocess = ImageProcessingTarget(
      slot: 0,
      subject: 'clean_source',
      role: 'clean_source',
      isPreprocess: true,
    );
    final part = ImageProcessingTarget(
      slot: 1,
      subject: 'Back hair',
      role: 'back_hair',
      promptOverride: 'CUSTOM PART PROMPT',
    );
    final prompts = <String>[];
    final sizes = <Object?>[];
    final service = ImageProcessingService(
      request: (_, message, options, _) async {
        prompts.add(message.content);
        sizes.add(options['imageSize']);
        return [transparent];
      },
    );
    await service.process(
      source: source,
      target: preprocess,
      modelId: 17,
      imageSize: ImageProcessingSize.s1k,
      cancelled: () => false,
    );
    await service.process(
      source: transparentSource,
      target: part,
      modelId: 17,
      imageSize: ImageProcessingSize.s1k,
      correction: 'More shadow',
      cancelled: () => false,
    );
    expect(sizes, ['1K', '1K']);
    expect(prompts[0], contains('Isolate the anime character cleanly'));
    expect(prompts[0], contains('pure transparent background'));
    expect(prompts[1], contains('CUSTOM PART PROMPT'));
    expect(prompts[1], contains('Additional user refinement: More shadow'));
  });
}

Uint8List _png(int width, int height, {bool opaque = false}) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  img.fillRect(
    image,
    x1: opaque ? 0 : width ~/ 4,
    y1: opaque ? 0 : height ~/ 4,
    x2: opaque ? width - 1 : width * 3 ~/ 4,
    y2: opaque ? height - 1 : height * 3 ~/ 4,
    color: img.ColorRgba8(80, 120, 160, 255),
  );
  return img.encodePng(image);
}
