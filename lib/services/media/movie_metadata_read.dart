import 'dart:io';
import 'dart:typed_data';

import 'bounded_media_read.dart';

// Keep seeks and allocation bounded even for fragmented or unusual movies.
// These are optimization budgets, not input restrictions.
const _maxRootBoxes = 128;
const _metadataBudget = 4 * 1024 * 1024;

/// Read only the two boxes used by the movie parser, or request a full read.
/// Scan to EOF even after finding both so a malformed trailer cannot be hidden.
Future<({Uint8List metadata, int size})?> readMovieMetadata(File file) async {
  final handle = await file.open();
  try {
    final size = await handle.length();
    if (size > maxVideoInputBytes) throw MediaSizeExceeded(size);
    Uint8List? brand;
    Uint8List? movie;
    var count = 0;
    var remaining = _metadataBudget;
    for (var offset = 0; offset < size;) {
      if (++count > _maxRootBoxes || size - offset < 8) return null;
      await handle.setPosition(offset);
      final header = await handle.read(8);
      if (header.length != 8) return null;
      final length = ByteData.sublistView(header).getUint32(0);
      // This also sends extended sizes and zero (to EOF) to the general parser.
      if (length < 8 || length > size - offset) return null;
      final type = String.fromCharCodes(header, 4);
      if (type == 'ftyp' || type == 'moov') {
        if (length > remaining) return null;
        remaining -= length;
        final box = Uint8List(length)..setAll(0, header);
        if (await handle.readInto(box, 8) != length - 8) return null;
        if (type == 'ftyp') {
          // The brand read must never reach into the next, now adjacent box.
          if (brand != null || length < 12) return null;
          brand = box;
        } else {
          if (movie != null) return null;
          movie = box;
        }
      }
      offset += length;
    }
    final finalSize = await handle.length();
    if (finalSize > maxVideoInputBytes) throw MediaSizeExceeded(finalSize);
    if (finalSize != size || brand == null || movie == null) return null;
    // Keep moov last. Truncated metadata cannot consume bytes from a new neighbor.
    final metadata = Uint8List(brand.length + movie.length)
      ..setAll(0, brand)
      ..setAll(brand.length, movie);
    return (metadata: metadata, size: size);
  } finally {
    await handle.close();
  }
}
