import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/image_layer_repository.dart';
import 'package:joycai_image_ai_toolkits/services/media/character_analysis_service.dart';
import 'package:joycai_image_ai_toolkits/services/media/decomposition_export_service.dart';
import 'package:joycai_image_ai_toolkits/services/media/layer_quality_validator.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/shell/app_destinations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/image_decomposition_fixture.dart';
import '../support/in_memory_database.dart';
import '../support/private_data_dir.dart';
import '../support/real_async.dart';

void main() {
  usePrivateDataDir('joycai_image_processing_state_test');
  sqfliteFfiInit();
  late ImageDecompositionFixture fixture;
  late DatabaseService db;
  late Directory root;
  late TaskQueueService queue;
  late AppState app;
  late ImageProcessingState state;

  setUp(() async {
    db = await openTestDatabase();
    root = await Directory.systemTemp.createTemp('decomposition-state-');
    fixture = await ImageDecompositionFixture.create(db, root);
    queue = fixture.createQueue();
    app = AppState.forTesting(db, queue);
    state = app.imageProcessingState;
    await state.addSource(fixture.sourcePath);
    await databaseIdle();
  });
  tearDown(() async {
    await state.viewReady;
    await databaseIdle();
    app.dispose();
    queue.dispose();
    await closeTestDatabase(db);
    await root.delete(recursive: true);
  });

  Future<void> finish([TaskStatus status = TaskStatus.completed]) async {
    await waitForDecomposition(queue, state.taskId!, status);
    await state.viewReady;
  }

  test('both navigation paths leave the same queued task and preserve completion', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    fixture.service.onProcess = (_) async {
      started.complete();
      await release.future;
    };
    app.setWorkbenchTab(AppConstants.workbenchImageProcessingTab);
    state.setName(0, 'Chair');
    await state.run(fixture.modelId);
    final id = state.taskId;
    await started.future;
    app.setWorkbenchTab(0);
    app.setWorkbenchTab(AppConstants.workbenchImageProcessingTab);
    app.navigateToScreen(AppDestination.tasks.index);
    expect(fixture.service.calls.single.cancelled(), isFalse);
    release.complete();
    await finish();
    app.navigateToScreen(0);
    expect(state.taskId, id);
    expect(state.draft.results.single.target.subject, 'Chair');
    expect(fixture.service.slots, [0]);
  });

  test('single-slot review survives closing and restarting the queue and state', () async {
    state.selectMode(ImageProcessingMode.segment);
    state.setName(0, 'Chair');
    state.setName(1, 'Lamp');
    await state.run(fixture.modelId);
    await finish();
    final first = state.draft.results;
    state.setName(1, 'Other name in draft');
    expect(state.openReview(slot: 1), isTrue);
    final started = Completer<void>();
    final release = Completer<void>();
    fixture.service.onProcess = (_) async {
      started.complete();
      await release.future;
    };
    await state.run(fixture.modelId, correction: 'Keep the cable');
    await started.future;
    state.closeReview();
    expect(fixture.service.calls.last.cancelled(), isFalse);
    release.complete();
    await finish();
    expect(fixture.service.calls.map((c) => c.target.subject), ['Chair', 'Lamp', 'Lamp']);
    expect(state.draft.results[0], same(first[0]));
    expect(state.candidates.single.version, 2);
    final candidate = state.taskId!;

    final restoredQueue = fixture.createQueue();
    final restored = ImageProcessingState(restoredQueue);
    addTearDown(() {
      restored.dispose();
      restoredQueue.dispose();
    });
    await restored.showTask(candidate);
    expect(restored.draft.results.map((r) => r.version), [1, 1]);
    expect(restored.openReview(), isTrue);
    expect(restored.correction, 'Keep the cable');
    expect(restored.reviewSlot, 1);
    await restored.adopt();
    expect(restored.draft.results.map((r) => r.version), [1, 2]);
    expect(restored.draft.results[1].target.subject, 'Lamp');
  });

  test('maximum layers and changed group need explicit adoption', () async {
    state.selectMode(ImageProcessingMode.layers);
    state.setCount(6);
    for (var i = 0; i < 6; i++) {
      state.setName(i, 'Layer ${i + 1}');
    }
    await state.run(fixture.modelId);
    await finish();
    expect(state.draft.results, hasLength(7));
    expect(fixture.service.calls.first.target.removeSubjects, hasLength(6));
    expect(fixture.service.slots, [0, 1, 2, 3, 4, 5, 6]);
    state.setCount(3);
    expect(state.openReview(), isTrue);
    await state.run(fixture.modelId);
    await finish();
    expect(state.candidates, hasLength(4));
    expect(state.draft.results, hasLength(7));
    await state.adopt();
    expect(state.draft.results.map((r) => r.version), [2, 2, 2, 2]);
    state.showComposite();
    expect(state.draft.composite, isTrue);
  });

  test('restarting from the workspace uses the current draft after closing review', () async {
    state.selectMode(ImageProcessingMode.segment);
    state.setName(0, 'Chair');
    state.setName(1, 'Lamp');
    await state.run(fixture.modelId);
    await finish();

    expect(state.openReview(slot: 1), isTrue);
    fixture.service.failSlot = 1;
    await state.run(fixture.modelId, correction: 'Keep the cable');
    await finish(TaskStatus.failed);
    state.closeReview();

    state.setName(1, 'Desk');
    fixture.service.failSlot = null;
    await state.run(fixture.modelId, restart: true);
    await finish();
    expect(state.taskData!.single, isFalse);
    expect(state.taskData!.correction, isEmpty);
    expect(state.candidates.map((result) => result.target.subject), ['Chair', 'Desk']);
  });

  test('relink repairs the ancestor that owns a missing slot', () async {
    state.selectMode(ImageProcessingMode.segment);
    state.setName(0, 'Chair');
    state.setName(1, 'Lamp');
    await state.run(fixture.modelId);
    await finish();
    final ancestor = state.task!;

    expect(state.openReview(slot: 1), isTrue);
    await state.run(fixture.modelId);
    await finish();
    await state.adopt();
    final adoptedId = state.taskId!;

    final replacement = await File(fixture.sourcePath).copy(p.join(root.path, 'relinked.png'));
    await File(fixture.sourcePath).delete();
    await File(
      p.join(root.path, 'media', 'decomposition', ancestor.decomposition!.steps.first.output!),
    ).delete();
    await state.showTask(adoptedId);
    expect(state.retryTaskId, ancestor.id);

    await state.retry(confirmResend: true);
    await waitForDecomposition(queue, ancestor.id, TaskStatus.failed);
    await state.viewReady;
    expect(state.needsRelink, isTrue);
    await state.addSource(replacement.path, relink: true);
    expect(state.taskId, adoptedId);
    expect(
      (await queue.decompositionSource((await queue.decompositionTask(ancestor.id))!)).path,
      replacement.path,
    );

    await state.retry();
    await waitForDecomposition(queue, ancestor.id, TaskStatus.completed);
    await state.viewReady;
    expect(state.draft.results.map((result) => result.version), [1, 2]);
  });

  for (final preprocess in [true, false]) {
    test(
      'a larger preset keeps custom parts and caps new defaults (preprocess=$preprocess)',
      () async {
        state.selectMode(ImageProcessingMode.characterParts);
        state.setCharacterPreset(CharacterPartPreset.light);
        for (var i = 0; i < 5; i++) {
          state.addCustomCharacterPart('custom $i');
        }
        state.setCharacterPreset(CharacterPartPreset.detailed);
        state.setRemoveBgFirst(preprocess);
        expect(state.draft.characterParts, hasLength(17));
        expect(state.draft.enabledPartCount, 16);
        expect(state.draft.characterParts.where((p) => p.isCustom && p.enabled), hasLength(5));
        final off = state.draft.characterParts.indexWhere((part) => !part.enabled);
        state.toggleCharacterPart(off);
        state.addCustomCharacterPart('overflow');
        expect(state.draft.enabledPartCount, 16);
        expect(state.draft.characterParts, hasLength(17));
        expect(state.valid, isTrue);
        await state.run(fixture.modelId);
        await finish();
        expect(fixture.service.calls, hasLength(preprocess ? 17 : 16));
        if (preprocess) {
          expect(state.openReview(slot: 16), isTrue);
          await state.run(fixture.modelId);
          await finish();
          expect(fixture.service.slots.last, 16);
        }
      },
    );
  }

  test('characterParts mode detects transparency, edits parts, runs, toggles visibility, and adopts', () async {
    state.selectMode(ImageProcessingMode.characterParts);
    expect(state.draft.removeBgFirst, isTrue);
    expect(state.draft.characterParts, hasLength(12));

    // Switch to light preset and toggle optional/expressions + custom part.
    state.setCharacterPreset(CharacterPartPreset.light);
    expect(state.draft.characterParts, hasLength(6));
    state.setIncludeExpressions(false);
    expect(state.draft.characterParts, hasLength(4));
    state.addCustomCharacterPart('Ribbon');
    expect(state.draft.characterParts, hasLength(5));
    state.setImageSize(ImageProcessingSize.s1k);

    await state.run(fixture.modelId);
    await finish();

    // Slot 0 was preprocess (clean_source) and must NOT appear in results.
    expect(fixture.service.calls, hasLength(6));
    expect(fixture.service.calls.first.target.isPreprocess, isTrue);
    expect(state.draft.results, hasLength(5));
    expect(state.draft.results.any((r) => r.target.isPreprocess), isFalse);

    // Visibility toggles produce a new set without mutating in place.
    final beforeHidden = state.draft.hiddenSlots;
    state.toggleResultVisibility(state.draft.results.first.target.slot);
    expect(identical(state.draft.hiddenSlots, beforeHidden), isFalse);
    expect(state.draft.hiddenSlots, contains(state.draft.results.first.target.slot));
    state.showComposite();
    expect(state.draft.composite, isTrue);

    // Single-part rerun + adopt.
    final slotToRerun = state.draft.results.first.target.slot;
    expect(state.openReview(slot: slotToRerun), isTrue);
    await state.run(fixture.modelId, correction: 'Fix strands');
    await finish();
    expect(state.canAdopt, isTrue);
    await state.adopt();
    expect(state.draft.results.first.version, 2);

    // Transparent source defaults removeBgFirst to false.
    final transparentImg = img.Image(width: 4, height: 3, numChannels: 4);
    transparentImg.setPixelRgba(1, 1, 10, 20, 30, 255);
    final transparentPath = p.join(root.path, 'transparent_char.png');
    await File(transparentPath).writeAsBytes(img.encodePng(transparentImg));
    await state.addSource(transparentPath);
    expect(state.source!.hasTransparency, isTrue);
    expect(state.draft.removeBgFirst, isFalse);

    // Skipped optional diff must NOT trigger false outputMissing, and hiddenSlots prunes on rerun.
    state.setCharacterPreset(CharacterPartPreset.light);
    fixture.service.failSlot = 3; // slot 3 is eye_closed (optional) when removeBgFirst is false
    await state.run(fixture.modelId);
    await finish();
    expect(state.error, isNull);
    expect(state.canRetry, isFalse);
    expect(state.draft.results, hasLength(5));

    state.toggleResultVisibility(4);
    expect(state.draft.hiddenSlots, {4});
    fixture.service.failSlot = null;
    state.setIncludeExpressions(false);
    expect(state.openReview(), isTrue);
    await state.run(fixture.modelId);
    await finish();
    await state.adopt();
    expect(state.draft.results, hasLength(4)); // slots 0..3
    expect(state.draft.hiddenSlots, isEmpty);

    // An earlier skipped optional step's error does not mask a later required step's error.
    state.setIncludeExpressions(true);
    fixture.service.onProcess = (target) async {
      if (target.slot == 3) throw ImageProcessingFailure.invalidAlpha;
      if (target.slot == 5) throw fixture.service.failure;
    };
    expect(state.openReview(), isTrue);
    await state.run(fixture.modelId);
    await finish(TaskStatus.failed);
    expect(
      state.error,
      isA<DecompositionFailure>().having((e) => e.code, 'code', 'providerAuthentication'),
    );
  });

  test('characterParts exposes concurrent activeTargets, streams partial previews, and restores concurrency', () async {
    state.selectMode(ImageProcessingMode.characterParts);
    state.setCharacterPreset(CharacterPartPreset.light);
    state.setIncludeExpressions(false);
    state.setRemoveBgFirst(false);
    expect(state.draft.characterConcurrency, 2);

    state.setCharacterConcurrency(0);
    state.setCharacterConcurrency(4);
    expect(state.draft.characterConcurrency, 2);
    state.setCharacterConcurrency(3);
    expect(state.draft.characterConcurrency, 3);
    state.setCharacterConcurrency(2);

    final bothStarted = Completer<void>();
    final releaseSlot0 = Completer<void>();
    final releaseSlot1 = Completer<void>();
    final releaseRest = Completer<void>();
    var entered = 0;

    fixture.service.onProcess = (target) async {
      if (target.slot == 0 || target.slot == 1) {
        entered++;
        if (entered == 2 && !bothStarted.isCompleted) bothStarted.complete();
        if (target.slot == 0) await releaseSlot0.future;
        if (target.slot == 1) await releaseSlot1.future;
      } else {
        await releaseRest.future;
      }
    };

    await state.run(fixture.modelId);
    await bothStarted.future.timeout(const Duration(seconds: 5));
    await state.viewReady;
    expect(state.activeTargets.map((t) => t.slot), unorderedEquals([0, 1]));

    releaseSlot0.complete();
    await waitForState(() => state.partial.length == 1);
    expect(state.partial.single.target.slot, 0);
    expect(state.activeTargets.map((t) => t.slot), contains(1));

    releaseSlot1.complete();
    releaseRest.complete();
    await finish();
    expect(state.draft.results, hasLength(4));

    // Restoring the task in a fresh state pre-populates characterConcurrency.
    state.setCharacterConcurrency(3);
    final savedTaskId = state.taskId!;
    final fresh = ImageProcessingState(queue);
    addTearDown(fresh.dispose);
    await fresh.showTask(savedTaskId);
    expect(fresh.draft.characterConcurrency, 2);
  });

  test(
    'characterParts surfaces persisted QA flags, low coverage, and guided initialCorrection',
    () async {
      final src64 = img.Image(width: 64, height: 64, numChannels: 4);
      img.fillRect(src64, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(210, 80, 60, 255));
      final hollow = img.Image(width: 64, height: 64, numChannels: 4);
      img.fillRect(hollow, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(210, 80, 60, 255));
      img.fillRect(
        hollow,
        x1: 22,
        y1: 22,
        x2: 41,
        y2: 41,
        color: img.ColorRgba8(0, 0, 0, 0),
        alphaBlend: false,
      );

      final charPath = p.join(root.path, 'qa_char64.png');
      await File(charPath).writeAsBytes(img.encodePng(src64));
      final hollowBytes = img.encodePng(hollow);
      await state.addSource(charPath);
      state.selectMode(ImageProcessingMode.characterParts);
      state.setCharacterPreset(CharacterPartPreset.light);
      state.setIncludeExpressions(false);
      // Keep only back_hair enabled so missing body/head/front leaves low coverage as well.
      for (var i = 1; i < state.draft.characterParts.length; i++) {
        state.toggleCharacterPart(i);
      }
      fixture.service.onResult = (_) => hollowBytes;

      await state.run(fixture.modelId);
      await finish();

      expect(state.draft.results.single.quality, isNotNull);
      expect(state.draft.results.single.quality!.flags, contains(LayerQualityFlag.interiorHole));
      expect(state.hasLowCoverage, isTrue);
      expect(state.compositeCoverage, lessThan(kLayerLowCoverageThreshold));

      final hint = LayerQualityValidator.guidedRetryHintFor(state.draft.results.single.quality!);
      expect(state.openReview(slot: 0, initialCorrection: hint), isTrue);
      expect(state.correction, hint);
    },
  );

  test(
    'analyzeCharacter enables position QA, builds LayerCanvas set, and exports KomaRig bundle',
    () async {
      final analysis = CharacterAnalysisService(
        request: (_, _) async => jsonEncode({
          'hasTwinTails': false,
          'hasLongBackHair': true,
          'landmarks': {
            'headCenter': {'x': 0.5, 'y': 0.35},
            'leftEye': {'x': 0.4, 'y': 0.35, 'w': 0.08, 'h': 0.05},
            'rightEye': {'x': 0.6, 'y': 0.35, 'w': 0.08, 'h': 0.05},
            'mouth': {'x': 0.5, 'y': 0.46, 'w': 0.06, 'h': 0.03},
          },
        }),
      );
      final analyzedState = ImageProcessingState(
        queue,
        database: db,
        characterAnalysis: analysis,
        exportService: DecompositionExportService(database: db),
      );
      addTearDown(() async {
        await analyzedState.viewReady;
        analyzedState.dispose();
      });

      final src64 = img.Image(width: 64, height: 64, numChannels: 4);
      img.fillRect(
        src64,
        x1: 12,
        y1: 12,
        x2: 51,
        y2: 51,
        color: img.ColorRgba8(220, 180, 160, 255),
      );
      final driftedEye = img.Image(width: 64, height: 64, numChannels: 4);
      // Placed near bottom-right corner far from leftEye (0.4, 0.35).
      img.fillRect(
        driftedEye,
        x1: 52,
        y1: 52,
        x2: 58,
        y2: 58,
        color: img.ColorRgba8(40, 40, 40, 255),
      );
      final driftedBytes = img.encodePng(driftedEye);
      final charPath = p.join(root.path, 'analyzed_char.png');
      await File(charPath).writeAsBytes(img.encodePng(src64));

      await analyzedState.addSource(charPath);
      analyzedState.selectMode(ImageProcessingMode.characterParts);
      expect(analyzedState.draft.includeTwinTails, isTrue);

      final res = await analyzedState.analyzeCharacter(99);
      expect(res!.detected, isTrue);
      expect(analyzedState.draft.landmarksDetected, isTrue);
      expect(analyzedState.draft.includeTwinTails, isFalse);
      expect(analyzedState.draft.characterParts, hasLength(10));

      // Keep only left eye enabled so positionDrift QA triggers on drifted output.
      for (var i = 0; i < analyzedState.draft.characterParts.length; i++) {
        if (analyzedState.draft.characterParts[i].role != 'eye_l') {
          analyzedState.toggleCharacterPart(i);
        }
      }
      fixture.service.onResult = (_) => driftedBytes;
      await analyzedState.run(fixture.modelId);
      await waitForDecomposition(queue, analyzedState.taskId!, TaskStatus.completed);
      await analyzedState.viewReady;

      expect(
        analyzedState.draft.results.single.quality!.flags,
        contains(LayerQualityFlag.positionDrift),
      );

      final layerSet = await analyzedState.buildLayerSetForCanvas();
      expect(layerSet, isNotNull);
      expect(layerSet!.overlays, hasLength(1));

      final exportOut = await Directory(p.join(root.path, 'exports')).create();
      final exported = await analyzedState.exportCharacterBundle(exportOut.path);
      expect(exported, isNotNull);
      expect(await File(exported!.manifestPath).exists(), isTrue);
      expect(
        ImageLayerRepository.layeredPaths.value.containsKey(exported.partPaths.single),
        isTrue,
      );
    },
  );

  test('failed character analysis fallback preserves previously detected landmarks', () async {
    var shouldFail = false;
    final analysis = CharacterAnalysisService(
      request: (_, _) async {
        if (shouldFail) return 'invalid prose without landmarks';
        return jsonEncode({
          'hasTwinTails': false,
          'hasLongBackHair': false,
          'landmarks': {
            'leftEye': {'x': 0.41, 'y': 0.34, 'w': 0.08, 'h': 0.05},
            'rightEye': {'x': 0.59, 'y': 0.34, 'w': 0.08, 'h': 0.05},
          },
        });
      },
    );
    final analyzedState = ImageProcessingState(
      queue,
      database: db,
      characterAnalysis: analysis,
      exportService: DecompositionExportService(database: db),
    );
    addTearDown(() async {
      await analyzedState.viewReady;
      analyzedState.dispose();
    });

    await analyzedState.addSource(fixture.sourcePath);
    analyzedState.selectMode(ImageProcessingMode.characterParts);

    final first = await analyzedState.analyzeCharacter(99);
    expect(first!.detected, isTrue);
    expect(analyzedState.draft.landmarksDetected, isTrue);
    expect(analyzedState.draft.landmarks!.leftEye.x, 0.41);
    expect(analyzedState.draft.includeTwinTails, isFalse);

    shouldFail = true;
    final second = await analyzedState.analyzeCharacter(99);
    expect(second!.detected, isFalse);
    expect(analyzedState.draft.landmarksDetected, isTrue);
    expect(analyzedState.draft.landmarks!.leftEye.x, 0.41);
    expect(analyzedState.draft.includeTwinTails, isFalse);
  });

  test('restoring after adopting single characterPart rerun inherits full ancestor config and historical view exports historical id', () async {
    await state.addSource(fixture.sourcePath);
    state.selectMode(ImageProcessingMode.characterParts);
    state.setCharacterPreset(CharacterPartPreset.light);
    state.setImageSize(ImageProcessingSize.s1k);
    state.setCharacterConcurrency(3);
    state.setRemoveBgFirst(false);
    state.setIncludeExpressions(false);

    await state.run(fixture.modelId);
    final firstId = state.taskId!;
    await finish();
    expect(state.draft.characterParts, hasLength(4));

    // Single-part rerun and adopt.
    expect(state.openReview(slot: 0, initialCorrection: 'Sharper outline'), isTrue);
    await state.run(fixture.modelId);
    final singleId = state.taskId!;
    await waitForDecomposition(queue, singleId, TaskStatus.completed);
    await state.viewReady;
    await state.adopt();
    await state.viewReady;

    // Fresh state opened from latest adopted single rerun still restores full config from lineage.
    final fresh = ImageProcessingState(
      queue,
      database: db,
      exportService: DecompositionExportService(database: db),
    );
    addTearDown(() async {
      await fresh.viewReady;
      fresh.dispose();
    });
    await fresh.showTask(singleId);
    expect(fresh.draft.characterPreset, CharacterPartPreset.light);
    expect(fresh.draft.imageSize, ImageProcessingSize.s1k);
    expect(fresh.draft.characterConcurrency, 3);
    expect(fresh.draft.removeBgFirst, isFalse);
    expect(fresh.draft.characterParts, hasLength(4));

    // Viewing the earlier historical version exports and opens LayerCanvas under its historical id.
    await fresh.showTask(firstId);
    expect(fresh.viewingHistorical, isTrue);
    final historicalCanvas = await fresh.buildLayerSetForCanvas();
    expect(historicalCanvas, isNotNull);
    expect(historicalCanvas!.setId, 'workspace:$firstId');

    final exportOut = await Directory(p.join(root.path, 'historical_export')).create();
    final exported = await fresh.exportCharacterBundle(exportOut.path);
    expect(exported, isNotNull);
    final manifest =
        jsonDecode(File(exported!.manifestPath).readAsStringSync()) as Map<String, dynamic>;
    expect(manifest['id'], firstId);
  });
}

Future<void> waitForState(bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!ready()) {
    if (DateTime.now().isAfter(deadline)) fail('Timed out waiting for ImageProcessingState');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
