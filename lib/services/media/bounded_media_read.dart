import 'dart:io';
import 'dart:typed_data';

/// Shared by local video previews and the final task input check.
const maxVideoInputBytes = 100 * 1024 * 1024;

class MediaSizeExceeded implements Exception {
  const MediaSizeExceeded([this.fileSize]);

  /// Unknown when a growing file crossed the limit during streaming.
  final int? fileSize;
}

/// Reads at most [limit] bytes into the result. Path authorization remains
/// with the caller, which must check the actual file again when staging.
Future<Uint8List> readBoundedMedia(File file, int limit) async {
  final size = await file.length();
  if (size > limit) throw MediaSizeExceeded(size);
  final builder = BytesBuilder(copy: false);
  await for (final chunk in file.openRead()) {
    if (builder.length + chunk.length > limit) throw const MediaSizeExceeded();
    builder.add(chunk);
  }
  return builder.takeBytes();
}
