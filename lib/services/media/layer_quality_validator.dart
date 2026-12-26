import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import '../../models/image_processing.dart';

/// Programmatic quality checks for decomposed character part layers, executed
/// off the UI isolate.
class LayerQualityValidator {
  LayerQualityValidator._();

  static Future<LayerQualityReport> validatePart({
    required Uint8List sourcePng,
    required Uint8List layerPng,
    required CharacterPartKind partKind,
    String? role,
    CharacterLandmarks? detectedLandmarks,
  }) => compute(_validatePartSync, (
    sourcePng: sourcePng,
    layerPng: layerPng,
    partKind: partKind,
    role: role,
    landmarksJson: detectedLandmarks?.toJson(),
  ));

  static Future<double?> validateCompositeCoverage({
    required Uint8List sourcePng,
    required bool sourceHasTransparency,
    required List<Uint8List> layerPngs,
  }) {
    if (!sourceHasTransparency || layerPngs.isEmpty) return Future.value(null);
    return compute(_validateCompositeCoverageSync, (sourcePng: sourcePng, layerPngs: layerPngs));
  }

  static String guidedRetryHintFor(LayerQualityReport report) {
    final hints = <String>[];
    for (final flag in report.flags) {
      switch (flag) {
        case LayerQualityFlag.interiorHole:
          hints.add(
            'Solidly fill all enclosed transparent holes inside the silhouette with continuous '
            'opaque color, inner shadow, and lineart; leave zero hollow cutouts.',
          );
        case LayerQualityFlag.alignmentMismatch:
          hints.add(
            "Match the original illustration's exact pixel position, scale, colors, and lineart "
            '1:1 without shifting, zooming, or redrawing visible details.',
          );
        case LayerQualityFlag.positionDrift:
          hints.add(
            'Place this part at the exact original facial coordinates without shifting or '
            'recentering.',
          );
        case LayerQualityFlag.lowCoverage:
          break;
      }
    }
    return hints.join(' ');
  }
}

typedef _ValidatePartArgs = ({
  Uint8List sourcePng,
  Uint8List layerPng,
  CharacterPartKind partKind,
  String? role,
  Map<String, dynamic>? landmarksJson,
});

typedef _ValidateCoverageArgs = ({Uint8List sourcePng, List<Uint8List> layerPngs});

LayerQualityReport _validatePartSync(_ValidatePartArgs args) {
  final sourceImg = img.decodePng(args.sourcePng);
  final layerImg = img.decodePng(args.layerPng);
  if (sourceImg == null ||
      layerImg == null ||
      sourceImg.width != layerImg.width ||
      sourceImg.height != layerImg.height ||
      layerImg.width < 1 ||
      layerImg.height < 1) {
    return const LayerQualityReport();
  }

  final w = layerImg.width;
  final h = layerImg.height;
  final total = w * h;
  final srcBytes = sourceImg
      .convert(format: img.Format.uint8, numChannels: 4)
      .getBytes(order: img.ChannelOrder.rgba);
  final layerBytes = layerImg
      .convert(format: img.Format.uint8, numChannels: 4)
      .getBytes(order: img.ChannelOrder.rgba);

  var visibleCount = 0;
  var opaqueCount = 0;
  var sumX = 0.0;
  var sumY = 0.0;
  var alphaSum = 0.0;
  var rgbDiffSum = 0;
  var comparedCount = 0;

  final solid = args.partKind == CharacterPartKind.amodal ? Uint8List(total) : null;

  for (var i = 0; i < total; i++) {
    final off = i * 4;
    final la = layerBytes[off + 3];
    if (la >= 32) {
      visibleCount++;
      if (solid != null) solid[i] = 1;
      final x = i % w;
      final y = i ~/ w;
      sumX += x * la;
      sumY += y * la;
      alphaSum += la;
    }
    if (la >= 200) {
      opaqueCount++;
      if (args.partKind == CharacterPartKind.extract) {
        final sa = srcBytes[off + 3];
        if (sa >= 200) {
          rgbDiffSum +=
              (layerBytes[off] - srcBytes[off]).abs() +
              (layerBytes[off + 1] - srcBytes[off + 1]).abs() +
              (layerBytes[off + 2] - srcBytes[off + 2]).abs();
          comparedCount++;
        }
      }
    }
  }

  final CharacterPoint? centroid = visibleCount > 0 && alphaSum > 0
      ? (x: (sumX / alphaSum) / (w > 1 ? w - 1 : 1), y: (sumY / alphaSum) / (h > 1 ? h - 1 : 1))
      : null;

  final flags = <LayerQualityFlag>[];
  double? alignmentMae;
  if (args.partKind == CharacterPartKind.extract) {
    if (comparedCount >= 16) {
      alignmentMae = rgbDiffSum / (comparedCount * 3.0);
    }
    final highMae = alignmentMae != null && alignmentMae > 42.0;
    final mostlyOutside = opaqueCount >= 16 && comparedCount < opaqueCount * 0.5;
    if (highMae || mostlyOutside) {
      flags.add(LayerQualityFlag.alignmentMismatch);
    }
  }

  double? interiorHoleRatio;
  int? interiorHolePixels;
  if (solid != null && visibleCount >= 64) {
    final visited = Uint8List(total);
    final queue = Int32List(total);
    var head = 0;
    var tail = 0;

    void enqueue(int idx) {
      if (visited[idx] == 0 && solid[idx] == 0) {
        visited[idx] = 1;
        queue[tail++] = idx;
      }
    }

    for (var x = 0; x < w; x++) {
      enqueue(x);
      enqueue((h - 1) * w + x);
    }
    for (var y = 1; y < h - 1; y++) {
      enqueue(y * w);
      enqueue(y * w + w - 1);
    }

    while (head < tail) {
      final cur = queue[head++];
      final cx = cur % w;
      final cy = cur ~/ w;
      if (cx > 0) enqueue(cur - 1);
      if (cx + 1 < w) enqueue(cur + 1);
      if (cy > 0) enqueue(cur - w);
      if (cy + 1 < h) enqueue(cur + w);
    }

    var holes = 0;
    for (var i = 0; i < total; i++) {
      if (solid[i] == 0 && visited[i] == 0) holes++;
    }
    interiorHolePixels = holes;
    interiorHoleRatio = holes / (visibleCount + holes);
    final threshold = args.role == 'front_hair' ? 0.04 : 0.015;
    if (holes >= 32 && interiorHoleRatio >= threshold) {
      flags.add(LayerQualityFlag.interiorHole);
    }
  }

  if (args.landmarksJson != null && centroid != null && visibleCount >= 16) {
    final l = CharacterLandmarks.fromJson(args.landmarksJson!);
    final box = switch (args.role) {
      'eye_l' => (
        cx: l.leftEye.x,
        cy: l.leftEye.y,
        tolX: math.max(l.leftEye.w, 0.08),
        tolY: math.max(l.leftEye.h, 0.08),
      ),
      'eye_r' => (
        cx: l.rightEye.x,
        cy: l.rightEye.y,
        tolX: math.max(l.rightEye.w, 0.08),
        tolY: math.max(l.rightEye.h, 0.08),
      ),
      'eye_closed' => (
        cx: (l.leftEye.x + l.rightEye.x) / 2,
        cy: (l.leftEye.y + l.rightEye.y) / 2,
        tolX: math.max((l.rightEye.x - l.leftEye.x).abs() * 0.6 + 0.08, 0.14),
        tolY: math.max(math.max(l.leftEye.h, l.rightEye.h), 0.08),
      ),
      'mouth' || 'mouth_open' => (
        cx: l.mouth.x,
        cy: l.mouth.y,
        tolX: math.max(l.mouth.w, 0.08),
        tolY: math.max(l.mouth.h, 0.08),
      ),
      'eyebrows' => (
        cx: (l.leftBrow.x + l.rightBrow.x) / 2,
        cy: (l.leftBrow.y + l.rightBrow.y) / 2,
        tolX: math.max((l.rightBrow.x - l.leftBrow.x).abs() * 0.6 + 0.08, 0.14),
        tolY: 0.08,
      ),
      _ => null,
    };
    if (box != null &&
        ((centroid.x - box.cx).abs() > box.tolX || (centroid.y - box.cy).abs() > box.tolY)) {
      flags.add(LayerQualityFlag.positionDrift);
    }
  }

  return LayerQualityReport(
    flags: List.unmodifiable(flags),
    alignmentMae: alignmentMae,
    interiorHoleRatio: interiorHoleRatio,
    interiorHolePixels: interiorHolePixels,
    centroid: centroid,
  );
}

double? _validateCompositeCoverageSync(_ValidateCoverageArgs args) {
  final sourceImg = img.decodePng(args.sourcePng);
  if (sourceImg == null || sourceImg.width < 1 || sourceImg.height < 1) return null;
  final w = sourceImg.width;
  final h = sourceImg.height;
  final total = w * h;
  final srcBytes = sourceImg
      .convert(format: img.Format.uint8, numChannels: 4)
      .getBytes(order: img.ChannelOrder.rgba);
  final covered = Uint8List(total);

  for (final png in args.layerPngs) {
    final layerImg = img.decodePng(png);
    if (layerImg == null || layerImg.width != w || layerImg.height != h) continue;
    final bytes = layerImg
        .convert(format: img.Format.uint8, numChannels: 4)
        .getBytes(order: img.ChannelOrder.rgba);
    for (var i = 0; i < total; i++) {
      if (bytes[i * 4 + 3] >= 64) covered[i] = 1;
    }
  }

  var sourceOpaque = 0;
  var sourceCovered = 0;
  for (var i = 0; i < total; i++) {
    if (srcBytes[i * 4 + 3] >= 128) {
      sourceOpaque++;
      if (covered[i] == 1) sourceCovered++;
    }
  }
  if (sourceOpaque < 64) return null;
  return sourceCovered / sourceOpaque;
}
