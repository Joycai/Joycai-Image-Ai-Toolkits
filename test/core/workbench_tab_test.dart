import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/workbench_tab.dart';

void main() {
  test('persisted workbench IDs stay stable across toolbar rearrangements', () {
    const tabs = [
      WorkbenchTab.image,
      WorkbenchTab.comparator,
      WorkbenchTab.mask,
      WorkbenchTab.crop,
      WorkbenchTab.assistant,
      WorkbenchTab.video,
      WorkbenchTab.imageProcessing,
    ];
    expect(tabs, [0, 1, 2, 3, 4, 5, 6]);
    expect(WorkbenchTab.count, tabs.length);
    expect(tabs.where(WorkbenchTab.isGallery), [WorkbenchTab.image, WorkbenchTab.video]);
  });
}
