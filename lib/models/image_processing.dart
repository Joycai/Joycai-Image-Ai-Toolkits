import 'dart:typed_data';

enum ImageProcessingMode { cutout, segment, layers }

typedef ImageProcessingPin = ({double x, double y});

class ImageProcessingModel {
  const ImageProcessingModel({
    required this.id,
    required this.model,
    required this.channel,
    required this.modes,
  });

  final int id;
  final String model;
  final String channel;
  final Set<ImageProcessingMode> modes;
}

/// A snapshot, so a rerun never reads a changed file from the same path.
class ImageProcessingSource {
  final String path;
  final String name;
  final int width;
  final int height;
  final Uint8List png;

  ImageProcessingSource({
    required this.path,
    required this.name,
    required this.width,
    required this.height,
    required Uint8List png,
  }) : png = png.asUnmodifiableView();
}

/// The unit sent to the model and the identity used to apply a candidate.
class ImageProcessingTarget {
  final int slot;
  final String subject;
  final bool isBackground;
  final List<String> removeSubjects;
  final List<ImageProcessingPin> pins;

  ImageProcessingTarget({
    required this.slot,
    required this.subject,
    this.isBackground = false,
    Iterable<String> removeSubjects = const [],
    Iterable<ImageProcessingPin> pins = const [],
  }) : removeSubjects = List.unmodifiable(removeSubjects),
       pins = List.unmodifiable(pins);
}

class ImageProcessingResult {
  final ImageProcessingTarget target;
  final Uint8List png;
  final int version;

  ImageProcessingResult({required this.target, required Uint8List png, required this.version})
    : png = png.asUnmodifiableView();
}

enum ImageProcessingFailure implements Exception {
  invalidSource,
  invalidImage,
  invalidAlpha,
  misaligned,
}
