import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/image_decomposition_fixture.dart';
import '../support/in_memory_database.dart';
import '../support/real_async.dart';

void main() {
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
    app.navigateToScreen(2);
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
}
