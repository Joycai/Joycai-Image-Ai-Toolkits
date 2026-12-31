import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/media/bounded_media_read.dart';

class _GrowingFile extends Fake implements File {
  @override
  Future<int> length() async => 2;

  @override
  Stream<List<int>> openRead([int? start, int? end]) async* {
    yield [1, 2];
    yield [3];
  }
}

void main() {
  test('exact byte limit is inclusive across chunks', () async {
    expect(await readBoundedMedia(_GrowingFile(), 3), [1, 2, 3]);
  });

  test('file growth after the size check cannot bypass the byte limit', () async {
    await expectLater(readBoundedMedia(_GrowingFile(), 2), throwsA(isA<MediaSizeExceeded>()));
  });
}
