import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/media/movie_metadata_read.dart';
import 'package:joycai_image_ai_toolkits/services/media/reference_media_probe.dart';
import 'package:joycai_image_ai_toolkits/services/media/video_source_probe.dart';

Uint8List _header(String type, int length) => Uint8List(8)
  ..setRange(0, 4, (ByteData(4)..setUint32(0, length)).buffer.asUint8List())
  ..setAll(4, type.codeUnits);

void main() {
  late File file;
  late Uint8List brand;
  late Uint8List movie;
  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('movie-metadata-');
    addTearDown(() => directory.delete(recursive: true));
    file = File('${directory.path}/movie.mp4');
    final sample = await File('test/support/reference_media/three_seconds.mp4').readAsBytes();
    final data = ByteData.sublistView(sample);
    for (var offset = 0; offset < sample.length;) {
      final end = offset + data.getUint32(offset);
      final type = String.fromCharCodes(sample, offset + 4, offset + 8);
      if (type == 'ftyp') brand = sample.sublist(offset, end);
      if (type == 'moov') movie = sample.sublist(offset, end);
      offset = end;
    }
  });

  for (final head in [true, false]) {
    test(
      'skip mdat and preserve original byte count with moov at ${head ? "head" : "tail"}',
      () async {
        const payload = 1024 * 1024;
        final out = await file.open(mode: FileMode.write);
        await out.writeFrom(brand);
        if (head) await out.writeFrom(movie);
        await out.writeFrom(_header('mdat', payload + 8));
        await out.truncate(await out.position() + payload);
        if (!head) {
          await out.setPosition(await out.length());
          await out.writeFrom(movie);
        }
        await out.close();
        final compact = await readMovieMetadata(file);
        expect(compact!.metadata, [...brand, ...movie]);
        final full = probeReferenceMedia(await file.readAsBytes(), video: true);
        final probe = await probeVideoSource(file.path);
        expect(probe.bytes, await file.length());
        final info = probe.info!;
        expect(
          (info.mime, info.width, info.height, info.fps, info.seconds),
          (full.mime, full.width, full.height, full.fps, full.seconds),
        );
      },
    );
  }

  test('malformed trailing root box still fails after both metadata boxes', () async {
    for (final tail in [
      [0],
      _header('free', 7),
      _header('mdat', 0xffffffff),
    ]) {
      await file.writeAsBytes([...brand, ...movie, ...tail]);
      expect(await readMovieMetadata(file), isNull);
      expect((await probeVideoSource(file.path)).error, 'unreadableMedia');
    }
  });

  test('unusual valid layouts fall back to bounded full parsing', () async {
    for (final tail in [
      _header('mdat', 0),
      [..._header('free', 1), ...(ByteData(8)..setUint64(0, 16)).buffer.asUint8List()],
      [for (var i = 0; i < 150; i++) ..._header('free', 8)],
    ]) {
      await file.writeAsBytes([...brand, ...movie, ...tail]);
      expect(await readMovieMetadata(file), isNull);
      final probe = await probeVideoSource(file.path);
      expect(probe.bytes, await file.length());
      expect(probe.info!.seconds, 3);
    }
  });

  test('short brands cannot read bytes from a different adjacent box', () async {
    await file.writeAsBytes([..._header('ftyp', 8), ..._header('free', 8), ...movie]);
    expect(await readMovieMetadata(file), isNull);
    final full = probeReferenceMedia(await file.readAsBytes(), video: true);
    expect((await probeVideoSource(file.path)).info?.mime, full.mime);
  });
}
