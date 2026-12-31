import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/canvas/workflow_canvas_controller.dart';

void main() {
  const viewport = Size(833, 591);
  const initialPan = Offset(42, -138);
  late WorkflowCanvasController controller;

  setUp(() {
    controller = WorkflowCanvasController();
    controller.pan.value = initialPan;
    addTearDown(controller.dispose);
  });

  test('button zoom keeps the center fixed and round trips without drift', () {
    final initialScale = controller.scale.value;
    final center = viewport.center(Offset.zero);
    final world = controller.screenToWorld(center);
    for (var i = 0; i < 100; i++) {
      controller.zoomIn(viewport);
      expect(controller.scale.value, closeTo(initialScale * 1.15, 1e-10));
      expect((controller.worldToScreen(world) - center).distance, lessThan(1e-9));
      controller.zoomOut(viewport);
    }
    expect(controller.scale.value, closeTo(initialScale, 1e-10));
    expect((controller.pan.value - initialPan).distance, lessThan(1e-9));
  });

  test('wheel zoom anchors the pointer, ignores horizontal scroll and reverses exactly', () {
    const pointer = Offset(14, 219);
    final initialScale = controller.scale.value;
    final world = controller.screenToWorld(pointer);
    controller.zoomFromScroll(0, pointer);
    expect(controller.scale.value, initialScale);
    for (var i = 0; i < 100; i++) {
      controller.zoomFromScroll(-10, pointer);
      expect(controller.scale.value, closeTo(initialScale * 1.08, 1e-10));
      expect((controller.worldToScreen(world) - pointer).distance, lessThan(1e-9));
      controller.zoomFromScroll(10, pointer);
    }
    expect(controller.scale.value, closeTo(initialScale, 1e-10));
    expect((controller.pan.value - initialPan).distance, lessThan(1e-9));
  });

  test('both controls respect canvas limits', () {
    for (var i = 0; i < 20; i++) {
      controller.zoomIn(viewport);
    }
    expect(controller.scale.value, WorkflowCanvasController.maxScale);
    for (var i = 0; i < 30; i++) {
      controller.zoomFromScroll(1, Offset.zero);
    }
    expect(controller.scale.value, WorkflowCanvasController.minScale);
  });
}
