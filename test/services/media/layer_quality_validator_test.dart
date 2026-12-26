import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/media/layer_quality_validator.dart';

void main() {
  Uint8List makeCanvas(void Function(img.Image image) draw, {int width = 64, int height = 64}) {
    final image = img.Image(width: width, height: height, numChannels: 4);
    draw(image);
    return img.encodePng(image);
  }

  void fillRect(
    img.Image image,
    int x1,
    int y1,
    int x2,
    int y2, {
    int r = 200,
    int g = 100,
    int b = 80,
    int a = 255,
  }) {
    img.fillRect(
      image,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      color: img.ColorRgba8(r, g, b, a),
      alphaBlend: false,
    );
  }

  test(
    'amodal validator passes solid sheet and flags enclosed holes but ignores edge notches',
    () async {
      final source = makeCanvas((im) => fillRect(im, 12, 12, 51, 51));
      final solid = makeCanvas((im) => fillRect(im, 12, 12, 51, 51));

      final cleanReport = await LayerQualityValidator.validatePart(
        sourcePng: source,
        layerPng: solid,
        partKind: CharacterPartKind.amodal,
        role: 'back_hair',
      );
      expect(cleanReport.hasWarnings, isFalse);
      expect(cleanReport.interiorHolePixels, 0);
      expect(cleanReport.interiorHoleRatio, 0.0);

      final hollow = makeCanvas((im) {
        fillRect(im, 12, 12, 51, 51);
        fillRect(im, 24, 24, 39, 39, r: 0, g: 0, b: 0, a: 0);
      });
      final hollowReport = await LayerQualityValidator.validatePart(
        sourcePng: source,
        layerPng: hollow,
        partKind: CharacterPartKind.amodal,
        role: 'back_hair',
      );
      expect(hollowReport.flags, contains(LayerQualityFlag.interiorHole));
      expect(hollowReport.interiorHolePixels, 256);
      expect(hollowReport.interiorHoleRatio, greaterThan(0.1));

      // An indentation connected to the canvas border is NOT an enclosed interior hole.
      final cShape = makeCanvas((im) {
        fillRect(im, 12, 0, 51, 51);
        fillRect(im, 24, 0, 39, 35, r: 0, g: 0, b: 0, a: 0);
      });
      final openNotchReport = await LayerQualityValidator.validatePart(
        sourcePng: source,
        layerPng: cShape,
        partKind: CharacterPartKind.amodal,
        role: 'back_hair',
      );
      expect(openNotchReport.hasWarnings, isFalse);
      expect(openNotchReport.interiorHolePixels, 0);
    },
  );

  test('extract validator measures RGB alignment MAE cleanly', () async {
    final source = makeCanvas((im) => fillRect(im, 10, 10, 30, 30, r: 220, g: 30, b: 30));
    final aligned = makeCanvas((im) => fillRect(im, 10, 10, 30, 30, r: 220, g: 30, b: 30));
    final mismatched = makeCanvas((im) => fillRect(im, 10, 10, 30, 30, r: 20, g: 30, b: 220));

    final ok = await LayerQualityValidator.validatePart(
      sourcePng: source,
      layerPng: aligned,
      partKind: CharacterPartKind.extract,
      role: 'eye_l',
    );
    expect(ok.hasWarnings, isFalse);
    expect(ok.alignmentMae, 0.0);

    final bad = await LayerQualityValidator.validatePart(
      sourcePng: source,
      layerPng: mismatched,
      partKind: CharacterPartKind.extract,
      role: 'eye_l',
    );
    expect(bad.flags, contains(LayerQualityFlag.alignmentMismatch));
    expect(bad.alignmentMae, greaterThan(42.0));
  });

  test('extract validator flags alignmentMismatch when most opaque pixels fall outside source silhouette', () async {
    // 5x4 = 20 opaque pixels in source
    final source = makeCanvas((im) => fillRect(im, 10, 10, 14, 13, r: 220, g: 30, b: 30));
    // 20x10 = 200 opaque pixels in layer; only 20 overlap source with identical RGB
    final driftedOutside = makeCanvas((im) => fillRect(im, 10, 10, 29, 19, r: 220, g: 30, b: 30));

    final report = await LayerQualityValidator.validatePart(
      sourcePng: source,
      layerPng: driftedOutside,
      partKind: CharacterPartKind.extract,
      role: 'eye_l',
    );
    expect(report.alignmentMae, 0.0);
    expect(report.flags, contains(LayerQualityFlag.alignmentMismatch));
  });

  test('centroid drift uses detected landmarks and generatedDiff skips RGB/hole checks', () async {
    final landmarks = CharacterLandmarks.defaults();
    final source = makeCanvas((im) => fillRect(im, 0, 0, 63, 63, r: 240, g: 240, b: 240));

    // Left eye near (0.425, 0.365) -> ~(27, 23) on 64x64.
    final centeredEye = makeCanvas((im) => fillRect(im, 24, 20, 30, 26, r: 240, g: 240, b: 240));
    final ok = await LayerQualityValidator.validatePart(
      sourcePng: source,
      layerPng: centeredEye,
      partKind: CharacterPartKind.extract,
      role: 'eye_l',
      detectedLandmarks: landmarks,
    );
    expect(ok.hasWarnings, isFalse);

    // Drifted eye near bottom-right corner.
    final driftedEye = makeCanvas((im) => fillRect(im, 52, 52, 58, 58, r: 240, g: 240, b: 240));
    final drifted = await LayerQualityValidator.validatePart(
      sourcePng: source,
      layerPng: driftedEye,
      partKind: CharacterPartKind.extract,
      role: 'eye_l',
      detectedLandmarks: landmarks,
    );
    expect(drifted.flags, contains(LayerQualityFlag.positionDrift));

    // generatedDiff with different RGB + hole does NOT raise alignmentMismatch or interiorHole.
    final closedEyes = makeCanvas((im) {
      fillRect(im, 22, 18, 42, 28, r: 30, g: 30, b: 30);
      fillRect(im, 28, 21, 35, 24, r: 0, g: 0, b: 0, a: 0);
    });
    final diffReport = await LayerQualityValidator.validatePart(
      sourcePng: source,
      layerPng: closedEyes,
      partKind: CharacterPartKind.generatedDiff,
      role: 'eye_closed',
      detectedLandmarks: landmarks,
    );
    expect(diffReport.hasWarnings, isFalse);
  });

  test('composite coverage computes ratio for transparent sources and guidedRetryHintFor combines flags', () async {
    final source = makeCanvas((im) => fillRect(im, 10, 10, 39, 39)); // 30x30 = 900 px
    final topHalf = makeCanvas((im) => fillRect(im, 10, 10, 39, 29)); // 30x20 = 600 px
    final bottomHalf = makeCanvas((im) => fillRect(im, 10, 30, 39, 39)); // 30x10 = 300 px

    expect(
      await LayerQualityValidator.validateCompositeCoverage(
        sourcePng: source,
        sourceHasTransparency: false,
        layerPngs: [topHalf],
      ),
      isNull,
    );
    expect(
      await LayerQualityValidator.validateCompositeCoverage(
        sourcePng: source,
        sourceHasTransparency: true,
        layerPngs: [topHalf, bottomHalf],
      ),
      1.0,
    );
    final partial = await LayerQualityValidator.validateCompositeCoverage(
      sourcePng: source,
      sourceHasTransparency: true,
      layerPngs: [topHalf],
    );
    expect(partial, closeTo(600 / 900, 0.01));

    final hint = LayerQualityValidator.guidedRetryHintFor(
      const LayerQualityReport(
        flags: [
          LayerQualityFlag.interiorHole,
          LayerQualityFlag.alignmentMismatch,
          LayerQualityFlag.positionDrift,
          LayerQualityFlag.lowCoverage,
        ],
      ),
    );
    expect(hint, contains('enclosed transparent holes'));
    expect(hint, contains('1:1'));
    expect(hint, contains('facial coordinates'));
  });
}
