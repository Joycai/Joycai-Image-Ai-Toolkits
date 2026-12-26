import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/media/character_analysis_service.dart';

void main() {
  ImageProcessingSource makeSource(int w, int h) {
    final im = img.Image(width: w, height: h, numChannels: 4);
    img.fillRect(im, x1: 0, y1: 0, x2: w - 1, y2: h - 1, color: img.ColorRgba8(200, 150, 120, 255));
    return ImageProcessingSource(
      path: 'char.png',
      name: 'char.png',
      width: w,
      height: h,
      png: img.encodePng(im),
    );
  }

  test('parses fenced JSON, clamps coordinates, and downscales oversized previews', () async {
    late LLMMessage sentMessage;
    final service = CharacterAnalysisService(
      request: (modelId, message) async {
        expect(modelId, 7);
        sentMessage = message;
        return '''
Here is the character analysis:
```json
{
  "hasTwinTails": false,
  "hasLongBackHair": true,
  "landmarks": {
    "headPivot": {"x": 2.5, "y": -0.5},
    "headCenter": {"x": 0.48, "y": 0.35},
    "faceRadius": {"rx": 0.9, "ry": 0.01},
    "leftEye": {"x": 0.41, "y": 0.36, "w": 0.09, "h": 0.05},
    "rightEye": {"x": 0.59, "y": 0.36, "w": 0.09, "h": 0.05},
    "mouth": {"x": 0.5, "y": 0.46, "w": 0.05, "h": 0.03},
    "leftBrow": {"x": 0.41, "y": 0.31, "w": 0.08},
    "rightBrow": {"x": 0.59, "y": 0.31, "w": 0.08},
    "leftCheek": {"x": 0.38, "y": 0.41},
    "rightCheek": {"x": 0.62, "y": 0.41},
    "bustCenter": {"x": 0.5, "y": 0.7, "w": 0.3, "h": 0.2},
    "hairRootL": {"x": 0.3, "y": 0.18},
    "hairRootR": {"x": 0.7, "y": 0.18},
    "bangsRoot": {"x": 0.5, "y": 0.14}
  }
}
```
''';
      },
    );

    final result = await service.analyze(source: makeSource(2048, 1024), modelId: 7);
    expect(result.detected, isTrue);
    expect(result.hasTwinTails, isFalse);
    expect(result.hasLongBackHair, isTrue);
    expect(result.landmarks.headPivot, (x: 0.98, y: 0.02));
    expect(result.landmarks.faceRadius, (rx: 0.35, ry: 0.04));
    expect(result.landmarks.leftEye.x, 0.41);

    final attachmentBytes = Uint8List.fromList(sentMessage.attachments.single.bytes!);
    final resized = img.decodePng(attachmentBytes)!;
    expect(resized.width, 1024);
    expect(resized.height, 512);
  });

  test(
    'falls back to defaults on malformed JSON, missing eye landmarks, or request errors',
    () async {
      final malformed = CharacterAnalysisService.parseResponse('not json at all');
      expect(malformed.detected, isFalse);
      expect(malformed.hasTwinTails, isTrue);
      expect(malformed.landmarks.toJson(), CharacterLandmarks.defaults().toJson());

      final incomplete = CharacterAnalysisService.parseResponse(
        jsonEncode({
          'hasTwinTails': false,
          'landmarks': {
            'headCenter': {'x': 0.5, 'y': 0.4},
          },
        }),
      );
      expect(incomplete.detected, isFalse);

      final throwingService = CharacterAnalysisService(
        request: (_, _) async => throw StateError('network error'),
      );
      final res = await throwingService.analyze(source: makeSource(64, 64), modelId: 1);
      expect(res.detected, isFalse);
      expect(res.hasTwinTails, isTrue);
    },
  );

  test('extracts balanced JSON object even when prose contains curly braces', () {
    const response = '''
Coordinates {x, y} are normalized from top-left {0, 0}.
{"hasTwinTails":false,"hasLongBackHair":true,"landmarks":{"leftEye":{"x":0.42,"y":0.36,"w":0.08,"h":0.05},"rightEye":{"x":0.58,"y":0.36,"w":0.08,"h":0.05}}}
Note: {rx, ry} in "quotes {"ignored": true}" can be omitted.
''';
    final parsed = CharacterAnalysisService.parseResponse(response);
    expect(parsed.detected, isTrue);
    expect(parsed.hasTwinTails, isFalse);
    expect(parsed.hasLongBackHair, isTrue);
    expect(parsed.landmarks.leftEye.x, 0.42);
    expect(parsed.landmarks.rightEye.x, 0.58);
  });
}
