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

  test('reads v1 documents and round-trips v2 characterParts metadata and skipped steps', () {
    final v1 = TaskItem.fromMap({
      'id': 'v1-task',
      'type': 'imageDecomposition',
      'parameters': jsonEncode({
        ImageDecompositionTaskData.key: {
          'version': 1,
          'workspaceId': 'a' * 64,
          'intent': {
            'sourceDigest': 'b' * 64,
            'sourceName': 'v1.png',
            'width': 320,
            'height': 240,
            'routeDigest': 'c' * 64,
            'mode': 'cutout',
            'targets': [
              {'slot': 0, 'subject': 'Cat', 'background': false, 'remove': [], 'pins': []},
            ],
            'correction': '',
            'single': false,
          },
          'steps': [
            {'slot': 0, 'status': 'saved', 'attempt': 1, 'output': 'v1-task_0_1.png'},
          ],
          'disposition': 'adopted',
        },
      }),
    });
    expect(v1.readDecomposition().imageSize, ImageProcessingSize.s2k);
    expect(v1.readDecomposition().removeBgFirst, isFalse);
    expect(v1.readDecomposition().concurrency, 1);

    final landmarks = CharacterLandmarks.fromJson({
      'headPivot': {'x': 5.0, 'y': -1.0},
      'faceRadius': {'rx': 0.9, 'ry': 0.01},
    });
    expect(landmarks.headPivot, (x: 0.98, y: 0.02));
    expect(landmarks.faceRadius, (rx: 0.35, ry: 0.04));

    final v2 = ImageDecompositionTaskData(
      workspaceId: 'a' * 64,
      sourceDigest: 'b' * 64,
      sourceName: 'avatar.png',
      width: 1024,
      height: 1024,
      routeDigest: 'c' * 64,
      mode: ImageProcessingMode.characterParts,
      imageSize: ImageProcessingSize.s1k,
      removeBgFirst: true,
      concurrency: 3,
      characterPreset: CharacterPartPreset.light,
      landmarks: landmarks,
      landmarksDetected: true,
      compositeCoverage: 0.78,
      targets: [
        ImageProcessingTarget(
          slot: 0,
          subject: 'clean_source',
          role: 'clean_source',
          zIndex: 0,
          partKind: CharacterPartKind.cleanSource,
          isPreprocess: true,
        ),
        ImageProcessingTarget(
          slot: 1,
          subject: 'Back hair',
          role: 'back_hair',
          zIndex: 10,
          partKind: CharacterPartKind.amodal,
          promptOverride: 'Custom prompt',
        ),
        ImageProcessingTarget(
          slot: 2,
          subject: 'Closed eyes',
          role: 'eye_closed',
          zIndex: 54,
          partKind: CharacterPartKind.generatedDiff,
          optional: true,
        ),
      ],
      steps: const [
        DecompositionStep(
          0,
          status: DecompositionStepStatus.saved,
          attempt: 1,
          output: '0.png',
          quality: LayerQualityReport(
            flags: [LayerQualityFlag.interiorHole],
            interiorHoleRatio: 0.12,
            interiorHolePixels: 180,
            centroid: (x: 0.5, y: 0.4),
          ),
        ),
        DecompositionStep(1, status: DecompositionStepStatus.saved, attempt: 1, output: '1.png'),
        DecompositionStep(2, status: DecompositionStepStatus.skipped, attempt: 1, error: 'failed'),
      ],
    );
    expect(v2.allFinished, isTrue);
    expect(v2.savedNonPreprocessCount, 1);
    expect(v2.steps.first.needsConfirmation, isFalse);

    final reloaded = ImageDecompositionTaskData.fromJson(v2.toJson());
    expect(reloaded.toJson(), v2.toJson());
    expect(reloaded.imageSize, ImageProcessingSize.s1k);
    expect(reloaded.removeBgFirst, isTrue);
    expect(reloaded.concurrency, 3);
    expect(v2.update().concurrency, 3);
    expect(reloaded.landmarksDetected, isTrue);
    expect(reloaded.compositeCoverage, 0.78);
    expect(reloaded.steps.first.quality!.flags, [LayerQualityFlag.interiorHole]);
    expect(reloaded.steps.first.quality!.interiorHolePixels, 180);
    expect(reloaded.characterPreset, CharacterPartPreset.light);
    expect(reloaded.landmarks!.headPivot, (x: 0.98, y: 0.02));

    expect(
      () => ImageDecompositionTaskData(
        workspaceId: 'a' * 64,
        sourceDigest: 'b' * 64,
        sourceName: 'avatar.png',
        width: 1024,
        height: 1024,
        routeDigest: 'c' * 64,
        mode: ImageProcessingMode.characterParts,
        compositeCoverage: 1.2,
        targets: [
          ImageProcessingTarget(
            slot: 0,
            subject: 'Back hair',
            role: 'back_hair',
            zIndex: 10,
            partKind: CharacterPartKind.amodal,
          ),
        ],
      ),
      throwsFormatException,
    );

    expect(
      () => ImageDecompositionTaskData.fromJson({
        ...v2.toJson(),
        'intent': {...(v2.toJson()['intent'] as Map<String, dynamic>), 'concurrency': '2'},
      }),
      throwsFormatException,
    );
    for (final badConcurrency in [0, 4]) {
      expect(
        () => ImageDecompositionTaskData(
          workspaceId: 'a' * 64,
          sourceDigest: 'b' * 64,
          sourceName: 'avatar.png',
          width: 1024,
          height: 1024,
          routeDigest: 'c' * 64,
          mode: ImageProcessingMode.characterParts,
          concurrency: badConcurrency,
          targets: [
            ImageProcessingTarget(
              slot: 0,
              subject: 'Back hair',
              role: 'back_hair',
              zIndex: 10,
              partKind: CharacterPartKind.amodal,
            ),
          ],
        ),
        throwsFormatException,
      );
    }

    expect(
      () => ImageDecompositionTaskData(
        workspaceId: 'a' * 64,
        sourceDigest: 'b' * 64,
        sourceName: 'avatar.png',
        width: 1024,
        height: 1024,
        routeDigest: 'c' * 64,
        mode: ImageProcessingMode.characterParts,
        removeBgFirst: true,
        baseId: 'base',
        single: true,
        targets: [
          ImageProcessingTarget(
            slot: 0,
            subject: 'clean_source',
            role: 'clean_source',
            zIndex: 0,
            partKind: CharacterPartKind.cleanSource,
            isPreprocess: true,
          ),
        ],
      ),
      throwsFormatException,
    );
    expect(
      const DecompositionStep(
        2,
        status: DecompositionStepStatus.skipped,
        attempt: 1,
        error: 'invalidAlpha',
      ).needsConfirmation,
      isFalse,
    );
  });
}
