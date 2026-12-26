import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../models/image_processing.dart';
import '../db/database_service.dart';
import '../llm/generation/generation_request.dart';
import '../llm/llm_service.dart';
import '../llm/llm_types.dart';
import 'character_part_presets.dart';

/// One configured request per target. This makes a rerun independent of the
/// provider's output ordering and prevents it from replacing adjacent layers.
class ImageProcessingService {
  ImageProcessingService({DatabaseService? database, this._request})
    : _llm = LLMService(database: database);

  final ImageProcessingRequest? _request;
  final LLMService _llm;

  Future<ImageProcessingSource> loadSource(String path) => compute(_loadSource, path);

  Future<Uint8List> process({
    required ImageProcessingSource source,
    required ImageProcessingTarget target,
    required int modelId,
    required bool Function() cancelled,
    String correction = '',
    ImageProcessingSize imageSize = ImageProcessingSize.s2k,
    ImageProcessingExecution? execution,
  }) async {
    final attachments = await compute(_references, (source.png, target.pins));
    if (cancelled()) throw const LLMCancelled();
    final extra = correction.trim();
    final String fullPrompt;
    if (target.isPreprocess) {
      final basePrompt = target.promptOverride ?? kRemoveBgPrompt;
      fullPrompt =
          '$basePrompt\nOutput as a crisp RGBA PNG with a pure transparent background.'
          '${extra.isEmpty ? '' : '\nAdditional user refinement: $extra'}';
    } else if (target.promptOverride != null && target.promptOverride!.trim().isNotEmpty) {
      fullPrompt =
          '${target.promptOverride!.trim()}\n'
          'Output as a crisp RGBA PNG with a pure transparent background.'
          '${extra.isEmpty ? '' : '\nAdditional user refinement: $extra'}';
    } else {
      final subjects = target.removeSubjects.map((subject) => '• $subject').join('\n');
      final prompt = target.isBackground
          ? 'Return just the reconstructed background as one opaque image. '
                'Remove these foreground elements and fill the areas they hid:\n$subjects'
          : 'Extract only this subject as one transparent PNG, with real alpha. '
                'Keep the subject appearance and remove all other pixels, including any '
                'unrelated shadows. Subject: ${target.subject}';
      final marked = target.pins.isEmpty
          ? ''
          : '\nThe second reference shows point markers for the subject only. '
                'Work from the unmarked first reference. Do not copy the markers.';
      fullPrompt =
          '$prompt\nUse the entire first reference as the canvas; keep its aspect ratio, '
          'orientation, framing, scale, and pixel-relative positions. Do not crop, center, '
          'zoom, add margins, or produce multiple images.$marked'
          '${extra.isEmpty ? '' : '\nCorrection for this output: $extra'}';
    }
    final ratio = _supportedRatio(source.width, source.height);
    final message = LLMMessage(
      role: LLMRole.user,
      content: fullPrompt,
      attachments: [for (final bytes in attachments) LLMAttachment.fromBytes(bytes, 'image/png')],
    );
    final options = <String, dynamic>{
      'outputFormat': 'png',
      'imageSize': imageSize.apiValue,
      'aspectRatio': ?ratio,
      ...?execution?.intent.legacyOptions,
      'background': target.isBackground ? 'opaque' : 'transparent',
    };
    final stub = _request;
    final output = stub != null
        ? await stub(modelId, message, options, cancelled)
        : (await _llm.request(
            modelIdentifier: modelId,
            messages: [message],
            contextId: execution?.taskId,
            options: options,
            isCancelled: cancelled,
            useStream: false,
            requireImageProcessing: true,
            imageProcessingIntent: execution?.intent,
            imageProcessingRouteDigest: execution?.routeDigest,
            usageRowId: execution?.usageRowId,
          )).generatedImages;
    if (cancelled()) throw const LLMCancelled();
    if (output.length != 1) throw ImageProcessingFailure.invalidImage;
    return compute(_normalize, (output.single, source.width, source.height, target.isBackground));
  }
}

typedef ImageProcessingExecution = ({
  GenerationRequest intent,
  String routeDigest,
  String taskId,
  String usageRowId,
});

typedef ImageProcessingRequest = Future<List<Uint8List>> Function(
  int modelId,
  LLMMessage message,
  Map<String, dynamic> options,
  bool Function() cancelled,
);

// Bound decoded dimensions and isolate the expensive image codec work from UI.
const _maxPixels = 24 * 1000 * 1000;
const _maxFileBytes = 80 * 1024 * 1024;

img.Image _decode(Uint8List bytes, ImageProcessingFailure failure) {
  if (bytes.lengthInBytes > _maxFileBytes) throw failure;
  try {
    final decoder = img.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (info == null ||
        info.width < 1 ||
        info.height < 1 ||
        info.width * info.height > _maxPixels ||
        decoder!.numFrames() != 1) {
      throw failure;
    }
    return decoder.decodeFrame(0) ?? (throw failure);
  } on Exception {
    throw failure;
  }
}

Future<ImageProcessingSource> _loadSource(String path) async {
  final file = File(path);
  if (await file.length() > _maxFileBytes) throw ImageProcessingFailure.invalidSource;
  final image = img.bakeOrientation(
    _decode(await file.readAsBytes(), ImageProcessingFailure.invalidSource),
  );
  final hasTransparency = image.hasAlpha && image.any((pixel) => pixel.a < image.maxChannelValue);
  return ImageProcessingSource(
    path: p.normalize(p.absolute(path)),
    name: p.basename(path),
    width: image.width,
    height: image.height,
    png: img.encodePng(image),
    hasTransparency: hasTransparency,
  );
}

List<Uint8List> _references((Uint8List, List<ImageProcessingPin>) args) {
  final (source, pins) = args;
  var image = _decode(source, ImageProcessingFailure.invalidSource);
  // Bound the inline request (including two base64 representations when marked).
  const edge = 1280;
  if (math.max(image.width, image.height) > edge) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? edge : null,
      height: image.height > image.width ? edge : null,
      interpolation: img.Interpolation.average,
    );
  }
  final result = [img.encodePng(image)];
  if (pins.isEmpty) return result;
  final radius = math.max(2, math.min(image.width, image.height) ~/ 40);
  for (final point in pins) {
    final x = (point.x.clamp(0, 1) * (image.width - 1)).round();
    final y = (point.y.clamp(0, 1) * (image.height - 1)).round();
    img.fillCircle(image, x: x, y: y, radius: radius + 2, color: img.ColorRgb8(255, 255, 255));
    img.fillCircle(image, x: x, y: y, radius: radius, color: img.ColorRgb8(220, 35, 110));
  }
  return [...result, img.encodePng(image)];
}

String? _supportedRatio(int width, int height) {
  const ratios = [
    (1, 1),
    (2, 3),
    (3, 2),
    (3, 4),
    (4, 3),
    (4, 5),
    (5, 4),
    (9, 16),
    (16, 9),
    (21, 9),
    (1, 4),
    (4, 1),
    (1, 8),
    (8, 1),
  ];
  for (final (w, h) in ratios) {
    if (width * h == height * w) return '$w:$h';
  }
  return null;
}

Uint8List _normalize((Uint8List, int, int, bool) args) {
  final (bytes, width, height, background) = args;
  if (!background && !img.PngDecoder().isValidFile(bytes)) {
    throw ImageProcessingFailure.invalidImage;
  }
  var image = img.bakeOrientation(_decode(bytes, ImageProcessingFailure.invalidImage));
  // Tolerate integer rounding in the provider's output grid, never a change of crop.
  final ratioDifference = (image.width * height - image.height * width).abs();
  if (ratioDifference > math.max(2 * math.max(width, height), image.height * width * .015)) {
    throw ImageProcessingFailure.misaligned;
  }
  image = image.convert(numChannels: 4);
  if (background && image.any((pixel) => pixel.a < image.maxChannelValue)) {
    throw ImageProcessingFailure.invalidAlpha;
  }
  if (image.width != width || image.height != height) {
    image = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.nearest,
    );
  }
  if (!background) {
    // Validate the delivered mask: resampling can remove small subjects or
    // the only fully transparent pixels on a much smaller source canvas.
    var hasSubject = false;
    var hasBackground = false;
    for (final pixel in image) {
      hasSubject |= pixel.a > 0;
      hasBackground |= pixel.a == 0;
      if (hasSubject && hasBackground) break;
    }
    if (!hasSubject || !hasBackground) throw ImageProcessingFailure.invalidAlpha;
  }
  return img.encodePng(image);
}
