import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/image_decomposition_task_data.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/models/task_item.dart';

void main() {
  test('typed workspace intent and checkpoints round-trip through the task row', () {
    final data = ImageDecompositionTaskData(
      workspaceId: 'a' * 64,
      sourceDigest: 'b' * 64,
      sourceName: 'original.webp',
      width: 640,
      height: 480,
      routeDigest: 'c' * 64,
      mode: ImageProcessingMode.cutout,
      targets: [
        ImageProcessingTarget(slot: 0, subject: 'Plant', pins: [(x: .25, y: .5)]),
      ],
      correction: 'Keep the leaves',
      baseId: 'base',
      single: true,
      steps: const [DecompositionStep(0, status: DecompositionStepStatus.sending, attempt: 2)],
    );
    final task = TaskItem(
      id: 'candidate',
      type: TaskType.imageDecomposition,
      imagePaths: [],
      modelId: 'Nano Banana 3',
      modelDbId: 17,
      parameters: {ImageDecompositionTaskData.key: data.toJson()},
    );
    final read = TaskItem.fromMap(task.toMap());
    expect(read.modelDbId, 17);
    expect(read.decomposition!.toJson(), data.toJson());
    expect(read.decomposition!.needsConfirmation, isTrue);
    expect(read.decomposition!.completed, 0);
  });

  test('unknown document survives task history and strict execution reads reject it', () {
    final newer = TaskItem.fromMap({
      'id': 'unknown',
      'type': 'imageDecomposition',
      'parameters': jsonEncode({
        ImageDecompositionTaskData.key: {'version': 999},
      }),
    });
    expect(newer.type, TaskType.imageDecomposition);
    expect(newer.decomposition, isNull);
    expect(newer.readDecomposition, throwsFormatException);
    final legacy = TaskItem.fromMap({'id': 'old', 'type': 'imageProcess'});
    expect(legacy.decomposition, isNull);
    expect(legacy.type, TaskType.imageProcess);
  });
}
