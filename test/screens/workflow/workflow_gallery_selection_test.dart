import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/widgets/workflow_gallery_selection.dart';

void main() {
  test('multi-selection preserves order, including removal and reselection', () {
    final selection = WorkflowGallerySelection(true, ['', 'a', 'b', 'a']);
    final now = DateTime.utc(2026);
    expect(selection.paths, ['a', 'b']);
    expect(selection.toggle('a', now), isFalse);
    expect(selection.toggle('a', now), isFalse);
    expect(selection.paths, ['b', 'a']);
    expect(() => selection.paths.clear(), throwsUnsupportedError);
  });

  test('single selection confirms only a repeated tap on the same image within 350ms', () {
    final selection = WorkflowGallerySelection(false, ['a', 'b']);
    final now = DateTime.utc(2026);
    expect(selection.paths, ['a']);
    expect(selection.toggle('a', now), isFalse);
    expect(selection.toggle('b', now), isFalse);
    expect(selection.toggle('b', now.add(const Duration(milliseconds: 350))), isFalse);
    expect(selection.toggle('b', now.add(const Duration(milliseconds: 699))), isTrue);
    expect(selection.paths, ['b']);
  });
}
