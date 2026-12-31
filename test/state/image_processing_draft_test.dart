import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing/image_processing_draft.dart';

void main() {
  test('layer edits keep prior names and reserve the first slot for the background', () {
    const mode = ImageProcessingMode.layers;
    final draft = ImageProcessingDraft(names: [' sky ', 'water', 'rock']);
    expect(draft.resize(mode, 2), same(draft));
    expect(draft.resize(mode, 7), same(draft));
    final expanded = draft.resize(mode, 4);
    expect(expanded.names, [' sky ', 'water', 'rock', '']);
    expect(expanded.validFor(mode), isFalse);
    final targets = draft.targets(mode);
    expect(targets.first.isBackground, isTrue);
    expect(targets.first.removeSubjects, ['sky', 'water', 'rock']);
    expect(targets.map((target) => target.slot), [0, 1, 2, 3]);
    expect(draft.names, [' sky ', 'water', 'rock']);
  });

  test('refresh keeps edits made while loading and reconciles empty output', () {
    final draft = ImageProcessingDraft(names: ['portrait'], selected: 2, hiddenSlots: {3});
    final refreshed = draft.withResults(
      mode: ImageProcessingMode.cutout,
      results: const [],
      prefill: null,
      fullAncestor: null,
      newId: () => throw StateError('unexpected custom part'),
    );
    expect(refreshed.names, ['portrait']);
    expect(refreshed.hiddenSlots, isEmpty);
    expect(refreshed.selected, 0);
    expect(draft.hiddenSlots, {3});
    expect(draft.selected, 2);
  });
}
