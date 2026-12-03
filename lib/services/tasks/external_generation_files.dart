import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../core/image_magic.dart';
import '../files/directory_access_service.dart';
import '../llm/generation/generation_schema.dart';
import '../media/reference_media_probe.dart';
import 'generation_submission_error.dart';
import 'reference_folder_rule.dart';

/// Only checked reference bytes and task-owned output paths cross this boundary.
class ExternalGenerationFiles {
  static const maxBytes = 20 * 1024 * 1024;
  static const maxPixels = 64 * 1024 * 1024;
  static const maxVideoBytes = 100 * 1024 * 1024;

  static Future<Uint8List> read(String path) => _read(path, maxBytes, image: true);

  static Future<Uint8List> _read(String path, int limit, {required bool image}) async {
    final file = File(path);
    if (await FileSystemEntity.type(path, followLinks: false) != FileSystemEntityType.file ||
        await file.resolveSymbolicLinks() != p.normalize(p.absolute(path))) {
      throw const GenerationSubmissionError('fileNotFound', 'The media file no longer exists.');
    }
    // Bound the actual read as well as the initial stat (the file can grow).
    final out = BytesBuilder(copy: false);
    await for (final chunk in file.openRead()) {
      if (out.length + chunk.length > limit) {
        throw GenerationSubmissionError(
          image ? 'imageTooLarge' : 'mediaTooLarge',
          'The file exceeds the ${limit ~/ (1024 * 1024)} MiB input limit.',
        );
      }
      out.add(chunk);
    }
    if (await file.resolveSymbolicLinks() != p.normalize(p.absolute(path))) {
      throw const GenerationSubmissionError('fileChanged', 'The media path changed while reading.');
    }
    return out.takeBytes();
  }

  static Future<Map<String, int>> dimensions(
    Uint8List bytes, {
    bool decode = false,
    bool requireAlpha = false,
  }) => Isolate.run(() {
    try {
      if (imageMimeFromBytes(bytes) == null) throw const FormatException();
      final decoder = img.findDecoderForData(bytes);
      final info = decoder?.startDecode(bytes);
      if (info == null ||
          info.width <= 0 ||
          info.height <= 0 ||
          info.width * info.height > maxPixels ||
          // The executor/compressor may decode the whole reference later.
          // Bound total animation pixels, not only the first frame's canvas.
          info.numFrames > maxPixels ~/ (info.width * info.height)) {
        throw const FormatException();
      }
      // Frame descriptors are independent of the canvas header. Reject a
      // forged small canvas hiding an oversized frame before allocation.
      final frames = switch (info) {
        img.GifInfo() => info.frames.map((f) => (f.x, f.y, f.width, f.height)),
        img.PngInfo() => info.frames.map((f) => (f.xOffset, f.yOffset, f.width, f.height)),
        img.WebPInfo() => info.frames.map((f) => (f.x, f.y, f.width, f.height)),
        _ => const <(int, int, int, int)>[],
      };
      for (final (x, y, width, height) in frames) {
        if (x < 0 ||
            y < 0 ||
            width <= 0 ||
            height <= 0 ||
            x + width > info.width ||
            y + height > info.height) {
          throw const FormatException();
        }
      }
      if (decode || requireAlpha) {
        final frame = decoder!.decodeFrame(0);
        if (frame == null) throw const FormatException();
        if (requireAlpha && !frame.hasAlpha) {
          throw const GenerationSubmissionError(
            'alphaSourceRequired',
            'Transparent-layer editing requires a reference image with an alpha channel.',
            field: 'references',
          );
        }
      }
      return {'width': info.width, 'height': info.height};
    } on GenerationSubmissionError {
      rethrow;
    } catch (_) {
      throw const GenerationSubmissionError(
        'invalidImage',
        'Use a valid image with at most 64 megapixels across all frames.',
      );
    }
  });

  static Future<String> stage(
    String path,
    List<String> roots,
    Directory directory,
    int index, {
    bool registeredOutput = false,
    GenerationMediaRole role = GenerationMediaRole.reference,
    bool requireAlpha = false,
  }) async {
    // Restore grants again for offline volumes returning after startup. A
    // missing OS grant never becomes an application allowlist grant.
    final authorizedRoots = <String>[];
    if (!registeredOutput) {
      for (final root in roots) {
        try {
          if (await DirectoryAccessService.instance.restore(
                ReferenceFolderRule.parse(root).directory,
              ) ==
              DirectoryAccessStatus.available) {
            authorizedRoots.add(root);
          }
        } on FormatException {
          continue;
        }
      }
    }
    final canonical = await File(path).resolveSymbolicLinks();
    var allowed = registeredOutput;
    if (!registeredOutput) {
      for (final root in authorizedRoots) {
        try {
          if (await ReferenceFolderRule.parse(root).allows(canonical)) {
            allowed = true;
          }
        } on FileSystemException {
          continue;
        } on FormatException {
          continue;
        }
      }
    }
    if (!allowed) {
      throw const GenerationSubmissionError(
        'referenceNotAllowed',
        'Choose a file inside an allowed reference folder in MCP settings.',
      );
    }
    final video =
        role == GenerationMediaRole.sourceVideo || role == GenerationMediaRole.referenceVideo;
    final audio = role == GenerationMediaRole.referenceAudio;
    final bytes = await _read(canonical, video ? maxVideoBytes : maxBytes, image: !video && !audio);
    final String extension;
    if (video || audio) {
      try {
        final info = await Isolate.run(() => probeReferenceMedia(bytes, video: video));
        extension = switch (info.mime) {
          'video/mp4' => '.mp4',
          'video/quicktime' => '.mov',
          'audio/mpeg' => '.mp3',
          'audio/wav' => '.wav',
          _ => throw const FormatException(),
        };
      } on FormatException {
        throw GenerationSubmissionError(
          'invalidReferenceMedia',
          video ? 'Use a valid MP4 or MOV video.' : 'Use a valid WAV or MP3 audio file.',
        );
      }
    } else {
      await dimensions(bytes, decode: true, requireAlpha: requireAlpha);
      extension = imageExtensionFromBytes(bytes);
    }
    await directory.create(recursive: true);
    final copy = File(p.join(directory.path, '$index$extension'));
    await copy.writeAsBytes(bytes, flush: true);
    return copy.path;
  }

  static Future<Uint8List> preview(Uint8List bytes, {bool preserveAlpha = false}) =>
      Isolate.run(() {
        final decoded = img.decodeImage(bytes, frame: 0);
        if (decoded == null) {
          throw const GenerationSubmissionError('invalidImage', 'Invalid output image.');
        }
        final resized = decoded.width > 1024 || decoded.height > 1024
            ? img.copyResize(
                decoded,
                width: decoded.width >= decoded.height ? 1024 : null,
                height: decoded.height > decoded.width ? 1024 : null,
              )
            : decoded;
        return preserveAlpha ? img.encodePng(resized) : img.encodeJpg(resized, quality: 85);
      });
}
