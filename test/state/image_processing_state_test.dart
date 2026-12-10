import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';

void main() {
  late _ProcessingStub service;
  late ImageProcessingState state;

  setUp(() async {
    service = _ProcessingStub();
    state = ImageProcessingState(service);
    await state.addSource('/a.png');
  });
  tearDown(() => state.dispose());

  test('segmentation reruns one original target and only adoption replaces it', () async {
    state.selectMode(ImageProcessingMode.segment);
    state.setName(0, 'Chair');
    state.setName(1, 'Lamp');
    await state.run(8);
    final first = state.draft.results;
    expect(first.map((r) => r.target.subject), ['Chair', 'Lamp']);
    expect(first.map((r) => r.version), [1, 1]);
    state.setName(1, 'Other name in draft');
    final beforeReview = state.draft.results;
    expect(state.openReview(slot: 1), isTrue);
    await state.run(8, correction: 'Keep the cable');
    expect(service.calls.map((c) => c.target.subject), ['Chair', 'Lamp', 'Lamp']);
    expect(service.calls.last.correction, 'Keep the cable');
    expect(state.draft.results, same(beforeReview));
    expect(state.draft.results[1], same(first[1]));
    expect(state.candidates.single.version, 2);
    state.adopt();
    expect(state.draft.results[0], same(first[0]));
    expect(state.draft.results[1].version, 2);
    expect(state.draft.results[1].target.subject, 'Lamp');
    expect(state.candidates, isEmpty);
  });

  test('six foreground layers plus base; a changed group needs explicit adoption', () async {
    state.selectMode(ImageProcessingMode.layers);
    state.setCount(6);
    for (var i = 0; i < 6; i++) {
      state.setName(i, 'Layer ${i + 1}');
    }
    await state.run(8);
    expect(state.draft.results, hasLength(7));
    expect(service.calls.first.target.isBackground, isTrue);
    expect(service.calls.first.target.removeSubjects, hasLength(6));
    expect(service.calls.map((c) => c.target.slot), [0, 1, 2, 3, 4, 5, 6]);
    state.setCount(3);
    expect(state.openReview(), isTrue);
    await state.run(8);
    expect(state.candidates, hasLength(4));
    expect(state.draft.results, hasLength(7));
    state.adopt();
    expect(state.draft.results.map((r) => r.version), [2, 2, 2, 2]);
    state.showComposite();
    expect(state.draft.composite, isTrue);
    state.selectResult(0);
    expect(state.draft.composite, isFalse);
  });

  test('late, failed and dismissed candidates cannot overwrite the current version', () async {
    state.setName(0, 'Chair');
    await state.run(8);
    final original = state.draft.results.single;
    expect(state.openReview(slot: 0), isTrue);
    service.pending = Completer<Uint8List>();
    final pending = state.run(8);
    expect(state.busy, isTrue);
    state.dismissReview();
    expect(service.calls.last.cancelled(), isTrue);
    service.pending!.complete(Uint8List.fromList([6]));
    await pending;
    expect(state.draft.results.single, same(original));
    expect(state.candidates, isEmpty);
    service.pending = null;
    service.failure = ImageProcessingFailure.invalidAlpha;
    expect(state.openReview(slot: 0), isTrue);
    await state.run(8);
    expect(state.error, ImageProcessingFailure.invalidAlpha);
    state.adopt();
    expect(state.draft.results.single, same(original));
    expect(state.candidates, isEmpty);
    service.failure = null;
    await state.run(8);
    expect(state.candidates, hasLength(1));
    state.leave();
    expect(state.draft.results.single, same(original));
    expect(state.reviewing, isFalse);
  });

  test('keeps independent source drafts and remembers model per mode', () async {
    const modes = {ImageProcessingMode.cutout, ImageProcessingMode.segment};
    const models = [
      ImageProcessingModel(id: 8, model: 'NB3', channel: 'First', modes: modes),
      ImageProcessingModel(id: 9, model: 'NB3', channel: 'Second', modes: modes),
    ];
    final a = state.source!;
    state.setName(0, 'Chair');
    state.chooseModel(9);
    state.toggleMarking();
    state.addPin((x: .3, y: .4));
    await state.run(9);
    expect(service.calls.single.target.pins, [(x: .3, y: .4)]);
    await state.addSource('/b.png');
    expect(state.draft.results, isEmpty);
    expect(state.draft.names, ['']);
    state.selectMode(ImageProcessingMode.segment);
    expect(state.activeModel(models), 8);
    state.selectSource(a);
    expect(state.draft.results, isEmpty);
    state.selectMode(ImageProcessingMode.cutout);
    expect(state.draft.results.single.target.subject, 'Chair');
    expect(state.activeModel(models), 9);
    expect(state.activeModel(models.take(1).toList()), isNull);
    expect(state.activeModel([]), isNull);
  });
}

class _ProcessingStub extends ImageProcessingService {
  _ProcessingStub() : super(request: (_, _, _, _) => throw StateError('Unexpected transport call'));

  final calls =
      <
        ({
          ImageProcessingSource source,
          ImageProcessingTarget target,
          int modelId,
          String correction,
          bool Function() cancelled,
        })
      >[];
  Completer<Uint8List>? pending;
  Object? failure;

  @override
  Future<ImageProcessingSource> loadSource(String path) async =>
      ImageProcessingSource(path: path, name: path, width: 1, height: 1, png: Uint8List(1));

  @override
  Future<Uint8List> process({
    required ImageProcessingSource source,
    required ImageProcessingTarget target,
    required int modelId,
    required bool Function() cancelled,
    String correction = '',
  }) async {
    calls.add((
      source: source,
      target: target,
      modelId: modelId,
      correction: correction,
      cancelled: cancelled,
    ));
    if (failure case final error?) throw error;
    if (pending case final next?) return next.future;
    return Uint8List.fromList([calls.length]);
  }
}
