import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/media/video_source_probe.dart';
import 'package:joycai_image_ai_toolkits/state/workbench_ui_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();
  late WorkbenchUIState state;
  final paths = <String>[];
  final reads = <Completer<VideoSourceProbe>>[];

  setUp(() async {
    paths.clear();
    reads.clear();
    final db = await openTestDatabase();
    addTearDown(() => closeTestDatabase(db));
    state = WorkbenchUIState(
      database: db,
      videoProbe: (path) {
        paths.add(path);
        final read = Completer<VideoSourceProbe>();
        reads.add(read);
        return read.future;
      },
    );
  });

  Future<void> finish(int index, int bytes) async {
    reads[index].complete(VideoSourceProbe(bytes: bytes));
    await reads[index].future;
  }

  test('removing and re-adding the same path ignores a late older read', () async {
    addTearDown(state.dispose);
    state.addVideoReferenceFiles(['a'], audio: false);
    state.removeVideoReferenceFile('a', audio: false);
    state.addVideoReferenceFiles(['a'], audio: false);
    expect(paths, ['a', 'a']);
    await finish(1, 42);
    final fresh = state.videoReferenceProbes;
    expect(fresh['a']?.bytes, 42);
    await finish(0, 7);
    expect(state.videoReferenceProbes, same(fresh));
  });

  test('duplicates coalesce, queued removals never read, and audio stays separate', () async {
    addTearDown(state.dispose);
    state.addVideoReferenceFiles(['a', 'a', 'b', 'c', 'd'], audio: false);
    state.addVideoReferenceFiles(['a', 'd'], audio: false);
    state.addVideoReferenceFiles(['b'], audio: true);
    state.removeVideoReferenceFile('b', audio: true);
    state.removeVideoReferenceFile('c', audio: false);
    expect(state.videoReferenceVideos, ['a', 'b', 'd']);
    expect(paths, ['a', 'b']);
    state.removeVideoReferenceFile('a', audio: false);
    expect(paths, ['a', 'b']);
    await finish(0, 10);
    expect(paths, ['a', 'b', 'd']);
    expect(state.videoReferenceProbes, isEmpty);
    await finish(2, 30);
    final previous = state.videoReferenceProbes;
    await finish(1, 20);
    expect(previous.keys, ['d']);
    expect(state.videoReferenceProbes.keys, unorderedEquals(['b', 'd']));
    expect(state.videoReferenceProbes['b']?.bytes, 20);
    state.addVideoReferenceFiles(['b'], audio: false);
    expect(state.videoReferenceProbes.keys, ['d']);
    expect(state.videoReferenceVideos, ['b', 'd']);
    await finish(3, 40);
    expect(state.videoReferenceProbes['b']?.bytes, 40);
  });

  test('dispose invalidates outstanding source and reference reads and drops the queue', () async {
    final source = state.setVideoSourceVideo('source');
    state.addVideoReferenceFiles(['a', 'b', 'c'], audio: false);
    state.dispose();
    await finish(0, 10);
    await source;
    await finish(1, 20);
    await finish(2, 30);
    expect(state.videoSourceProbe, isNull);
    expect(state.videoReferenceProbes, isEmpty);
    expect(paths, ['source', 'a', 'b']);
  });
}
