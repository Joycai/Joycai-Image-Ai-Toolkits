import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/image_decomposition_task_data.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/task_repository.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/usage_repository.dart';
import 'package:joycai_image_ai_toolkits/services/files/persistent_media_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';
import 'package:joycai_image_ai_toolkits/services/media/layer_quality_validator.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/image_decomposition_fixture.dart';
import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();

  Future<ImageDecompositionFixture> fixtureForTest() async {
    final db = await openTestDatabase();
    final root = await Directory.systemTemp.createTemp('decomposition-queue-');
    addTearDown(() async {
      await closeTestDatabase(db);
      await root.delete(recursive: true);
    });
    return ImageDecompositionFixture.create(db, root);
  }

  Future<String> cutout(TaskQueueService queue, ImageDecompositionFixture fixture) async =>
      queue.submitDecomposition(
        source: await fixture.service.loadSource(fixture.sourcePath),
        mode: ImageProcessingMode.cutout,
        modelId: fixture.modelId,
        targets: [ImageProcessingTarget(slot: 0, subject: 'Chair')],
      );

  test('retry after step three requests only slots 2 and 3, including after restart', () async {
    final db = await openTestDatabase();
    final root = await Directory.systemTemp.createTemp('decomposition-queue-');
    final fixture = await ImageDecompositionFixture.create(db, root);
    final service = fixture.service;
    final media = PersistentMediaService(dataDirectory: () async => p.join(root.path, 'private'));
    TaskQueueService createQueue() =>
        TaskQueueService(database: db, mediaStorage: media, imageProcessing: service);
    var queue = createQueue();
    addTearDown(() async {
      queue.dispose();
      await closeTestDatabase(db);
      await root.delete(recursive: true);
    });
    final source = await service.loadSource(fixture.sourcePath);
    service.failSlot = 2;
    final id = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.layers,
      modelId: fixture.modelId,
      targets: [
        ImageProcessingTarget(
          slot: 0,
          subject: '',
          isBackground: true,
          removeSubjects: ['A', 'B', 'C'],
        ),
        for (final (i, name) in ['A', 'B', 'C'].indexed)
          ImageProcessingTarget(slot: i + 1, subject: name),
      ],
    );
    await waitForDecomposition(queue, id, TaskStatus.failed);
    final firstSteps = queue.queue.single.decomposition!.steps.take(2).toList();
    expect(service.slots, [0, 1, 2]);
    queue.dispose();
    queue = createQueue();
    await queue.ready;
    service.failSlot = null;
    await queue.retryTask(id);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(service.slots, [0, 1, 2, 2, 3]);
    final steps = queue.queue.single.decomposition!.steps;
    expect(steps.take(2).map((s) => s.toJson()), firstSteps.map((s) => s.toJson()));
  });

  test('unknown outcome survives restart and can only be resent with confirmation', () async {
    final fixture = await fixtureForTest();
    var queue = fixture.createQueue();
    addTearDown(() => queue.dispose());
    queue.updateConcurrency(0);
    final id = await cutout(queue, fixture);
    final row = queue.queue.single;
    row.status = TaskStatus.processing;
    row.parameters[ImageDecompositionTaskData.key] = row
        .readDecomposition()
        .update(
          steps: [const DecompositionStep(0, status: DecompositionStepStatus.sending, attempt: 1)],
        )
        .toJson();
    await fixture.db.saveTask(row);
    queue.dispose();
    queue = fixture.createQueue();
    await queue.resumePendingTasks();
    await waitForDecomposition(queue, id, TaskStatus.failed);
    expect(fixture.service.calls, isEmpty);
    expect(queue.queue.single.decomposition!.steps.single.status, DecompositionStepStatus.unknown);
    await expectLater(queue.retryTask(id), throwsA(isA<DecompositionFailure>()));
    expect(fixture.service.calls, isEmpty);
    await queue.retryTask(id, confirmDecompositionResend: true);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.calls.single.execution!.usageRowId, 'decomposition:$id:0:2');
  });

  test('file written before checkpoint failure is recovered without paying again', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final db = await fixture.db.database;
    await db.execute(r'''
      CREATE TRIGGER fail_decomposition_checkpoint BEFORE INSERT ON tasks
      WHEN NEW.type = 'imageDecomposition' AND NEW.status = 'processing'
        AND json_extract(NEW.parameters, '$.imageDecomposition.steps[0].status') = 'saved'
      BEGIN SELECT RAISE(ABORT, 'fixture disk failure'); END
    ''');
    final id = await cutout(queue, fixture);
    await waitForDecomposition(queue, id, TaskStatus.failed);
    expect(queue.queue.single.decomposition!.steps.single.status, DecompositionStepStatus.sending);
    await db.execute('DROP TRIGGER fail_decomposition_checkpoint');
    await queue.retryTask(id);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0]);
    expect(
      await queue.decompositionOutput(
        queue.queue.single,
        queue.queue.single.decomposition!.steps.single,
      ),
      isNotNull,
    );
  });

  test('successful terminal bookkeeping can be recovered with no input or provider', () async {
    final fixture = await fixtureForTest();
    var queue = fixture.createQueue();
    addTearDown(() => queue.dispose());
    final id = await cutout(queue, fixture);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    final row = queue.queue.single;
    row.status = TaskStatus.processing;
    await fixture.db.saveTask(row);
    await File(fixture.sourcePath).delete();
    queue.dispose();
    queue = fixture.createQueue();
    await queue.resumePendingTasks();
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0]);
  });

  test('a rejected completion write leaves the initial result open until retry', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final db = await fixture.db.database;
    await db.execute('''
      CREATE TRIGGER fail_decomposition_completion BEFORE INSERT ON tasks
      WHEN NEW.type = 'imageDecomposition' AND NEW.status = 'completed'
      BEGIN SELECT RAISE(ABORT, 'fixture disk failure'); END
    ''');
    final id = await cutout(queue, fixture);
    await waitForDecomposition(queue, id, TaskStatus.failed);
    expect(queue.queue.single.decomposition!.disposition, DecompositionDisposition.open);
    expect(queue.queue.single.decomposition!.completed, 1);
    expect(
      (await TaskRepository(db: fixture.db).getTask(id))!.decomposition!.disposition,
      DecompositionDisposition.open,
    );

    await db.execute('DROP TRIGGER fail_decomposition_completion');
    await File(fixture.sourcePath).delete();
    await queue.retryTask(id);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0]);
    expect(queue.queue.single.decomposition!.disposition, DecompositionDisposition.adopted);
  });

  test('a rejected retry write preserves the failed state and resend confirmation', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    fixture.service.onProcess = (_) async => throw StateError('uncertain response');
    final id = await cutout(queue, fixture);
    await waitForDecomposition(queue, id, TaskStatus.failed);
    final db = await fixture.db.database;
    await db.execute('''
      CREATE TRIGGER fail_decomposition_requeue BEFORE INSERT ON tasks
      WHEN NEW.type = 'imageDecomposition' AND NEW.status = 'pending'
      BEGIN SELECT RAISE(ABORT, 'fixture disk failure'); END
    ''');
    await expectLater(
      queue.retryTask(id, confirmDecompositionResend: true),
      throwsA(isA<DatabaseException>()),
    );
    expect(queue.queue.single.status, TaskStatus.failed);
    expect(queue.queue.single.decomposition!.needsConfirmation, isTrue);
    expect(
      (await TaskRepository(db: fixture.db).getTask(id))!.decomposition!.needsConfirmation,
      isTrue,
    );

    await db.execute('DROP TRIGGER fail_decomposition_requeue');
    await expectLater(queue.retryTask(id), throwsA(isA<DecompositionFailure>()));
    expect(fixture.service.slots, [0]);
    fixture.service.onProcess = null;
    await queue.retryTask(id, confirmDecompositionResend: true);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0, 0]);
  });

  test('a malformed row does not stop task history or workspace loading', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final id = await cutout(queue, fixture);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    final task = queue.queue.single;
    final db = await fixture.db.database;
    const malformedId = '00000000-0000-0000-0000-000000000001';
    await db.insert('tasks', {...task.toMap(), 'id': malformedId, 'parameters': '{invalid'});

    final reloaded = fixture.createQueue();
    addTearDown(reloaded.dispose);
    await reloaded.ready;
    expect(reloaded.queue.map((row) => row.id), unorderedEquals([id, malformedId]));
    final history = await reloaded.decompositionHistory(
      workspaceId: task.decomposition!.workspaceId,
    );
    expect(history.single.id, id);
  });

  test('missing output is reconciled locally first and only that slot is resent', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.segment,
      modelId: fixture.modelId,
      targets: [
        for (final i in [0, 1]) ImageProcessingTarget(slot: i, subject: 'Object $i'),
      ],
    );
    await waitForDecomposition(queue, id, TaskStatus.completed);
    final first = queue.queue.single.readDecomposition();
    final output = first.steps.last.output!;
    await File(p.join(fixture.root.path, 'media', 'decomposition', output)).delete();
    await expectLater(queue.retryTask(id), throwsA(isA<DecompositionFailure>()));
    expect(fixture.service.slots, [0, 1]);
    await queue.retryTask(id, confirmDecompositionResend: true);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0, 1, 1]);
    final current = queue.queue.single.readDecomposition();
    expect(current.steps.first.toJson(), first.steps.first.toJson());
    expect(current.steps.last.output, isNot(output));
  });

  test('double click is serialized and cancellation waits for the old attempt', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final entered = Completer<void>();
    final release = Completer<void>();
    fixture.service.onProcess = (_) async {
      entered.complete();
      await release.future;
      throw const LLMCancelled();
    };
    final source = await fixture.service.loadSource(fixture.sourcePath);
    Future<String> submit() => queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.cutout,
      modelId: fixture.modelId,
      targets: [ImageProcessingTarget(slot: 0, subject: 'Chair')],
    );
    final first = submit();
    final duplicate = expectLater(submit(), throwsA(isA<DecompositionFailure>()));
    final id = await first;
    await duplicate;
    await entered.future;
    await queue.cancelTask(id);
    final retry = expectLater(queue.retryTask(id), throwsA(isA<DecompositionFailure>()));
    expect(queue.isDecompositionExecuting(id), isTrue);
    expect(fixture.service.calls.single.cancelled(), isTrue);
    release.complete();
    await retry;
    fixture.service.onProcess = null;
    await queue.retryTask(id, confirmDecompositionResend: true);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0, 0]);
    expect(queue.queue.single.status, TaskStatus.completed);
  });

  test('changed original is rejected, or the preserved snapshot is used', () async {
    for (final preserve in [false, true]) {
      final fixture = await fixtureForTest();
      final queue = fixture.createQueue(preserve: preserve);
      addTearDown(queue.dispose);
      queue.updateConcurrency(0);
      final id = await cutout(queue, fixture);
      await File(fixture.sourcePath).writeAsBytes([1, 2, 3]);
      queue.updateConcurrency(1);
      await waitForDecomposition(queue, id, preserve ? TaskStatus.completed : TaskStatus.failed);
      expect(fixture.service.slots, preserve ? [0] : isEmpty);
      final task = queue.queue.single;
      expect(task.modelDbId, fixture.modelId);
      expect(task.imagePaths, isEmpty);
      if (!preserve) expect(task.error?['code'], 'inputChanged');
    }
  });

  test('adoption conflict and clear history preserve published and referenced files', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final base = await cutout(queue, fixture);
    await waitForDecomposition(queue, base, TaskStatus.completed);
    final source = await fixture.service.loadSource(fixture.sourcePath);
    Future<String> candidate(String correction) => queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.cutout,
      modelId: fixture.modelId,
      targets: [ImageProcessingTarget(slot: 0, subject: 'Chair')],
      baseId: base,
      single: true,
      correction: correction,
    );
    final one = await candidate('First');
    await waitForDecomposition(queue, one, TaskStatus.completed);
    final two = await candidate('Second');
    await waitForDecomposition(queue, two, TaskStatus.completed);
    await queue.adoptDecomposition(two);
    await expectLater(queue.adoptDecomposition(one), throwsA(isA<DecompositionFailure>()));
    final stale = (await queue.decompositionTask(one))!;
    final staleStep = stale.readDecomposition().steps.single;
    await queue.removeTask(base);
    await queue.removeTask(two);
    await queue.discardDecomposition(one);
    expect(await queue.decompositionOutput(stale, staleStep), isNull);
    expect(await File(fixture.sourcePath).exists(), isTrue);
    for (final id in [base, two]) {
      final task = (await queue.decompositionTask(id))!;
      expect(task.hidesFromHistory, isTrue);
      expect(
        await queue.decompositionOutput(task, task.readDecomposition().steps.single),
        isNotNull,
      );
    }
  });

  test('native request retries only a rejected 429 and records accepted usage once', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue(service: ImageProcessingService(database: fixture.db));
    LLMClientPool.disposeAll();
    addTearDown(LLMClientPool.disposeAll);
    addTearDown(queue.dispose);
    final result = img.Image(width: 4, height: 3, numChannels: 4);
    result.setPixelRgba(0, 0, 20, 30, 40, 255);
    var calls = 0;
    final mock = MockClient((request) async {
      calls++;
      expect(request.url.path, endsWith(':generateContent'));
      final imageConfig = jsonDecode(request.body)['generationConfig']['imageConfig'] as Map;
      expect(imageConfig['background'], 'TRANSPARENT');
      expect(imageConfig['imageSize'], '2K');
      if (calls == 1) {
        return http.Response(
          '{"error":{"message":"Rate limited"}}',
          429,
          headers: {'retry-after': '1', 'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'inlineData': {
                      'mimeType': 'image/png',
                      'data': base64Encode(img.encodePng(result)),
                    },
                  },
                ],
              },
              'finishReason': 'STOP',
            },
          ],
          'usageMetadata': {'promptTokenCount': 4, 'candidatesTokenCount': 5},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    await http.runWithClient(() async {
      final id = await queue.submitDecomposition(
        source: await ImageProcessingService(database: fixture.db).loadSource(fixture.sourcePath),
        mode: ImageProcessingMode.cutout,
        modelId: fixture.modelId,
        targets: [ImageProcessingTarget(slot: 0, subject: 'Chair')],
      );
      await waitForDecomposition(queue, id, TaskStatus.completed);
      final usage = UsageRepository(db: fixture.db);
      expect(await usage.usageFor('decomposition:$id:0:1:0'), isNull);
      expect((await usage.usageFor('decomposition:$id:0:2:0'))?.modelDbId, fixture.modelId);
      expect((await (await fixture.db.database).query('token_usage')).length, 1);
      expect(calls, 2);
    }, () => mock);
  });

  test('write failure keeps completed checkpoints and pauses an uncertain result', () async {
    final fixture = await fixtureForTest();
    final media = _FailingOutputStorage(fixture.root);
    final queue = TaskQueueService(
      database: fixture.db,
      mediaStorage: media,
      imageProcessing: fixture.service,
      preserveTaskInputs: false,
    );
    addTearDown(queue.dispose);
    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.segment,
      modelId: fixture.modelId,
      targets: [
        for (final i in [0, 1]) ImageProcessingTarget(slot: i, subject: 'Object $i'),
      ],
    );
    await waitForDecomposition(queue, id, TaskStatus.failed);
    expect(queue.queue.single.readDecomposition().completed, 1);
    await expectLater(queue.retryTask(id), throwsA(isA<DecompositionFailure>()));
    expect(fixture.service.slots, [0, 1]);
    media.fail = false;
    await queue.retryTask(id, confirmDecompositionResend: true);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0, 1, 1]);
  });

  test(
    'a full eight-target segment and an ordinary download share the concurrency limit',
    () async {
      final fixture = await fixtureForTest();
      final queue = fixture.createQueue();
      addTearDown(queue.dispose);
      queue.updateConcurrency(1);
      final release = Completer<void>();
      final started = Completer<void>();
      fixture.service.onProcess = (target) async {
        if (target.slot == 0) {
          started.complete();
          await release.future;
        }
      };
      final id = await queue.submitDecomposition(
        source: await fixture.service.loadSource(fixture.sourcePath),
        mode: ImageProcessingMode.segment,
        modelId: fixture.modelId,
        targets: List.generate(8, (i) => ImageProcessingTarget(slot: i, subject: 'Object $i')),
      );
      await started.future;
      await queue.addTask(
        [],
        'offline',
        {'outputDirectory': fixture.root.path},
        type: TaskType.imageDownload,
        id: 'offline-download',
      );
      expect(queue.runningCount, 1);
      expect(queue.queue.last.status, TaskStatus.pending);
      release.complete();
      await waitForDecomposition(queue, id, TaskStatus.completed);
      await waitForDecomposition(queue, 'offline-download', TaskStatus.completed);
      expect(fixture.service.slots, [0, 1, 2, 3, 4, 5, 6, 7]);
      expect(await fixture.db.getTaskDurations(fixture.modelId, 10), isEmpty);
    },
  );

  test('repeated first and last failures leave earlier successful attempts alone', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    fixture.service.failSlot = 0;
    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.segment,
      modelId: fixture.modelId,
      targets: [
        for (final i in [0, 1]) ImageProcessingTarget(slot: i, subject: 'Object $i'),
      ],
    );
    await waitForDecomposition(queue, id, TaskStatus.failed);
    expect(queue.queue.single.readDecomposition().completed, 0);
    fixture.service.failSlot = 1;
    for (var i = 0; i < 2; i++) {
      await queue.retryTask(id);
      await waitForDecomposition(queue, id, TaskStatus.failed);
      expect(queue.queue.single.readDecomposition().completed, 1);
    }
    fixture.service.failSlot = null;
    await queue.retryTask(id);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots, [0, 0, 1, 1, 1]);
  });

  test('startup prunes abandoned partials and keeps files used by the workspace', () async {
    final fixture = await fixtureForTest();
    var queue = fixture.createQueue();
    addTearDown(() => queue.dispose());
    final id = await cutout(queue, fixture);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    final root = p.join(fixture.root.path, 'media', 'decomposition');
    final partial = await File(p.join(root, '${id}_0_2.png.$id.partial')).writeAsString('partial');
    final orphan = await File(p.join(root, '${id}_0_2.png')).writeAsBytes(fixture.service.png);
    final published = File(
      p.join(root, queue.queue.single.readDecomposition().steps.single.output!),
    );
    queue.dispose();
    queue = fixture.createQueue();
    await queue.ready;
    expect(await partial.exists(), isFalse);
    expect(await orphan.exists(), isFalse);
    expect(await published.exists(), isTrue);
  });

  test('characterParts chains Stage 0 clean source across initial run and single-part rerun, '
      'and skips optional diffs on failure', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);

    final cleanImg = img.Image(width: 4, height: 3, numChannels: 4);
    cleanImg.setPixelRgba(1, 1, 99, 88, 77, 255);
    final cleanPng = img.encodePng(cleanImg);
    final partImg = img.Image(width: 4, height: 3, numChannels: 4);
    partImg.setPixelRgba(2, 2, 11, 22, 33, 255);
    final partPng = img.encodePng(partImg);

    fixture.service.onResult = (target) => target.isPreprocess ? cleanPng : partPng;
    fixture.service.failSlot = 2; // optional closed-eyes diff fails

    final source = await fixture.service.loadSource(fixture.sourcePath);
    final targets = [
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
      ),
      ImageProcessingTarget(
        slot: 2,
        subject: 'Closed eyes',
        role: 'eye_closed',
        zIndex: 54,
        partKind: CharacterPartKind.generatedDiff,
        optional: true,
      ),
    ];

    final id = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      targets: targets,
      correction: 'Keep hair crisp',
      imageSize: ImageProcessingSize.s1k,
      removeBgFirst: true,
      characterPreset: CharacterPartPreset.light,
      landmarks: CharacterLandmarks.defaults(),
    );
    await waitForDecomposition(queue, id, TaskStatus.completed);

    final task = queue.queue.single;
    final data = task.readDecomposition();
    expect(data.allFinished, isTrue);
    expect(data.savedNonPreprocessCount, 1);
    expect(data.steps[0].status, DecompositionStepStatus.saved);
    expect(data.steps[1].status, DecompositionStepStatus.saved);
    expect(data.steps[2].status, DecompositionStepStatus.skipped);
    expect(fixture.service.calls[0].source.png, source.png);
    expect(fixture.service.calls[0].correction, isEmpty);
    expect(fixture.service.calls[1].source.png, cleanPng);
    expect(fixture.service.calls[1].correction, 'Keep hair crisp');
    expect(fixture.service.calls[1].imageSize, ImageProcessingSize.s1k);

    // Single-part rerun on slot 1 must reuse the ancestor's clean source.
    fixture.service.failSlot = null;
    final rerunId = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      targets: [targets[1]],
      baseId: id,
      single: true,
      imageSize: ImageProcessingSize.s1k,
      removeBgFirst: false,
      characterPreset: CharacterPartPreset.light,
    );
    await waitForDecomposition(queue, rerunId, TaskStatus.completed);
    expect(fixture.service.calls.last.source.png, cleanPng);
    await queue.adoptDecomposition(rerunId);
    expect(
      (await queue.decompositionTask(rerunId))!.readDecomposition().disposition,
      DecompositionDisposition.adopted,
    );

    // Missing clean source on the active non-single ancestor fails with outputMissing.
    await File(p.join(fixture.root.path, 'media', 'decomposition', data.steps[0].output!)).delete();
    final missingCleanSingle = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      targets: [targets[1]],
      baseId: rerunId,
      single: true,
    );
    await waitForDecomposition(queue, missingCleanSingle, TaskStatus.failed);
    expect((await queue.decompositionTask(missingCleanSingle))!.error?['code'], 'outputMissing');

    // A full-group rerun without removeBgFirst stops clean-source lookup at itself.
    final fullNoBgId = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      targets: [
        ImageProcessingTarget(
          slot: 0,
          subject: 'Back hair',
          role: 'back_hair',
          zIndex: 10,
          partKind: CharacterPartKind.amodal,
        ),
      ],
      baseId: rerunId,
      removeBgFirst: false,
    );
    await waitForDecomposition(queue, fullNoBgId, TaskStatus.completed);
    await queue.adoptDecomposition(fullNoBgId);
    final singleAfterNoBg = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      targets: [
        ImageProcessingTarget(
          slot: 0,
          subject: 'Back hair',
          role: 'back_hair',
          zIndex: 10,
          partKind: CharacterPartKind.amodal,
        ),
      ],
      baseId: fullNoBgId,
      single: true,
    );
    await waitForDecomposition(queue, singleAfterNoBg, TaskStatus.completed);
    expect(fixture.service.calls.last.source.png, source.png);
  });

  test(
    'decompositionSource preserves hasTransparency and fails when all optional parts fail',
    () async {
      final fixture = await fixtureForTest();
      final queue = fixture.createQueue();
      addTearDown(queue.dispose);

      final transparentImg = img.Image(width: 4, height: 3, numChannels: 4);
      transparentImg.setPixelRgba(1, 1, 10, 20, 30, 255);
      await File(fixture.sourcePath).writeAsBytes(img.encodePng(transparentImg));
      final source = await fixture.service.loadSource(fixture.sourcePath);
      expect(source.hasTransparency, isTrue);

      fixture.service.failSlot = 0;
      final id = await queue.submitDecomposition(
        source: source,
        mode: ImageProcessingMode.characterParts,
        modelId: fixture.modelId,
        targets: [
          ImageProcessingTarget(
            slot: 0,
            subject: 'Closed eyes',
            role: 'eye_closed',
            zIndex: 54,
            partKind: CharacterPartKind.generatedDiff,
            optional: true,
          ),
        ],
      );
      await waitForDecomposition(queue, id, TaskStatus.failed);
      final task = (await queue.decompositionTask(id))!;
      expect((await queue.decompositionSource(task)).hasTransparency, isTrue);
    },
  );

  test(
    'skipped optional step with invalidAlpha does not require confirmation or re-run on retry',
    () async {
      final fixture = await fixtureForTest();
      final queue = fixture.createQueue();
      addTearDown(queue.dispose);

      var failFrontHair = true;
      fixture.service.onProcess = (target) async {
        if (target.slot == 0) throw ImageProcessingFailure.invalidAlpha;
        if (target.slot == 1 && failFrontHair) {
          throw LLMApiException('Forbidden', statusCode: 403);
        }
      };

      final source = await fixture.service.loadSource(fixture.sourcePath);
      final id = await queue.submitDecomposition(
        source: source,
        mode: ImageProcessingMode.characterParts,
        modelId: fixture.modelId,
        targets: [
          ImageProcessingTarget(
            slot: 0,
            subject: 'Closed eyes',
            role: 'eye_closed',
            zIndex: 54,
            partKind: CharacterPartKind.generatedDiff,
            optional: true,
          ),
          ImageProcessingTarget(
            slot: 1,
            subject: 'Front hair',
            role: 'front_hair',
            zIndex: 70,
            partKind: CharacterPartKind.amodal,
          ),
        ],
      );
      await waitForDecomposition(queue, id, TaskStatus.failed);
      expect(fixture.service.slots, [0, 1]);
      expect(
        queue.queue.single.readDecomposition().steps.first.status,
        DecompositionStepStatus.skipped,
      );
      expect(queue.queue.single.readDecomposition().needsConfirmation, isFalse);

      failFrontHair = false;
      await queue.retryTask(id);
      await waitForDecomposition(queue, id, TaskStatus.completed);
      expect(fixture.service.slots, [0, 1, 1]);
      expect(
        queue.queue.single.readDecomposition().steps.first.status,
        DecompositionStepStatus.skipped,
      );
    },
  );

  test(
    'Stage 0 runs before concurrent workers and bounded concurrency keeps checkpoints intact',
    () async {
      final fixture = await fixtureForTest();
      final queue = fixture.createQueue();
      addTearDown(queue.dispose);

      final cleanImg = img.Image(width: 4, height: 3, numChannels: 4);
      cleanImg.setPixelRgba(1, 1, 99, 88, 77, 255);
      final cleanPng = img.encodePng(cleanImg);
      fixture.service.onResult = (target) => target.isPreprocess ? cleanPng : fixture.service.png;

      var inFlight = 0;
      var maxInFlight = 0;
      final bothPartsRunning = Completer<void>();
      final releaseParts = Completer<void>();
      var stage0Done = false;

      fixture.service.onProcess = (target) async {
        if (target.isPreprocess) {
          expect(inFlight, 0);
          stage0Done = true;
          return;
        }
        expect(stage0Done, isTrue);
        inFlight++;
        if (inFlight > maxInFlight) maxInFlight = inFlight;
        if (target.slot == 1 || target.slot == 2) {
          if (inFlight == 2 && !bothPartsRunning.isCompleted) {
            bothPartsRunning.complete();
          }
          await releaseParts.future;
        }
        inFlight--;
      };

      final source = await fixture.service.loadSource(fixture.sourcePath);
      final id = await queue.submitDecomposition(
        source: source,
        mode: ImageProcessingMode.characterParts,
        modelId: fixture.modelId,
        removeBgFirst: true,
        concurrency: 2,
        targets: [
          ImageProcessingTarget(
            slot: 0,
            subject: 'clean_source',
            role: 'clean_source',
            zIndex: 0,
            partKind: CharacterPartKind.cleanSource,
            isPreprocess: true,
          ),
          for (final i in [1, 2, 3, 4])
            ImageProcessingTarget(
              slot: i,
              subject: 'Part $i',
              role: 'custom',
              zIndex: i * 10,
              partKind: CharacterPartKind.amodal,
            ),
        ],
      );

      await bothPartsRunning.future.timeout(const Duration(seconds: 5));
      expect(maxInFlight, 2);
      releaseParts.complete();
      await waitForDecomposition(queue, id, TaskStatus.completed);

      final data = queue.queue.single.readDecomposition();
      expect(data.allFinished, isTrue);
      expect(data.savedNonPreprocessCount, 4);
      expect(maxInFlight, 2);
      for (var i = 1; i < fixture.service.calls.length; i++) {
        expect(fixture.service.calls[i].source.png, cleanPng);
      }
    },
  );

  test('429 cooldown pauses sibling workers before dispatching queued slots', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);

    DateTime? rateLimitAt;
    DateTime? slot2StartAt;
    var slot0Calls = 0;

    fixture.service.onProcess = (target) async {
      if (target.slot == 0) {
        slot0Calls++;
        if (slot0Calls == 1) {
          rateLimitAt = DateTime.now();
          throw LLMApiException('Rate limited', statusCode: 429);
        }
      }
      if (target.slot == 2) {
        slot2StartAt = DateTime.now();
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    };

    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      concurrency: 2,
      targets: [
        for (final i in [0, 1, 2])
          ImageProcessingTarget(
            slot: i,
            subject: 'Part $i',
            role: 'custom',
            zIndex: (i + 1) * 10,
            partKind: CharacterPartKind.amodal,
          ),
      ],
    );

    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(slot0Calls, 2);
    expect(rateLimitAt, isNotNull);
    expect(slot2StartAt, isNotNull);
    expect(
      slot2StartAt!.difference(rateLimitAt!),
      greaterThanOrEqualTo(const Duration(milliseconds: 1800)),
    );
  });

  test('required failure stops dispatching new slots while saving in-flight sibling', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);

    final slot1Entered = Completer<void>();
    final releaseSlot1 = Completer<void>();
    final failureSaved = Completer<void>();
    void observeFailure() {
      if (!failureSaved.isCompleted &&
          queue.queue.singleOrNull?.decomposition?.steps.first.status ==
              DecompositionStepStatus.failed) {
        failureSaved.complete();
      }
    }

    queue.addListener(observeFailure);
    addTearDown(() => queue.removeListener(observeFailure));
    var failSlot0 = true;

    fixture.service.onProcess = (target) async {
      if (target.slot == 1) {
        if (!slot1Entered.isCompleted) slot1Entered.complete();
        await releaseSlot1.future;
      } else if (target.slot == 0 && failSlot0) {
        await slot1Entered.future;
        throw LLMApiException('Rejected', statusCode: 403);
      }
    };

    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      concurrency: 2,
      targets: [
        for (final i in [0, 1, 2])
          ImageProcessingTarget(
            slot: i,
            subject: 'Part $i',
            role: 'custom',
            zIndex: (i + 1) * 10,
            partKind: CharacterPartKind.amodal,
          ),
      ],
    );

    await slot1Entered.future;
    await failureSaved.future.timeout(const Duration(seconds: 10));
    releaseSlot1.complete();
    await waitForDecomposition(queue, id, TaskStatus.failed);

    final failedData = queue.queue.single.readDecomposition();
    expect(failedData.steps[0].status, DecompositionStepStatus.failed);
    expect(failedData.steps[1].status, DecompositionStepStatus.saved);
    expect(failedData.steps[2].status, DecompositionStepStatus.waiting);
    expect(fixture.service.slots, unorderedEquals([0, 1]));

    final repository = TaskRepository(db: fixture.db);
    final persisted = (await repository.getTask(id))!.readDecomposition();
    expect(persisted.steps.map((s) => s.toJson()), failedData.steps.map((s) => s.toJson()));

    failSlot0 = false;
    await queue.retryTask(id);
    await waitForDecomposition(queue, id, TaskStatus.completed);
    expect(fixture.service.slots.skip(2), unorderedEquals([0, 2]));
    expect(
      fixture.service.calls.map((call) => call.execution!.usageRowId),
      unorderedEquals([
        'decomposition:$id:0:1',
        'decomposition:$id:1:1',
        'decomposition:$id:0:2',
        'decomposition:$id:2:1',
      ]),
    );
    final recovered = (await repository.getTask(id))!.readDecomposition();
    expect(recovered.steps[1].toJson(), persisted.steps[1].toJson());
    expect(recovered.steps.map((step) => step.attempt), [2, 1, 1]);
  });

  test('optional failure under concurrency skips while sibling workers complete', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);

    fixture.service.failSlot = 0;
    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      concurrency: 2,
      targets: [
        ImageProcessingTarget(
          slot: 0,
          subject: 'Closed eyes',
          role: 'eye_closed',
          zIndex: 54,
          partKind: CharacterPartKind.generatedDiff,
          optional: true,
        ),
        ImageProcessingTarget(
          slot: 1,
          subject: 'Front hair',
          role: 'front_hair',
          zIndex: 70,
          partKind: CharacterPartKind.amodal,
        ),
      ],
    );

    await waitForDecomposition(queue, id, TaskStatus.completed);
    final data = queue.queue.single.readDecomposition();
    expect(data.steps[0].status, DecompositionStepStatus.skipped);
    expect(data.steps[1].status, DecompositionStepStatus.saved);
  });

  test('concurrent characterParts task occupies only one outer queue slot', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    queue.updateConcurrency(1);

    final allThreeActive = Completer<void>();
    final release = Completer<void>();
    var inFlight = 0;
    fixture.service.onProcess = (_) async {
      inFlight++;
      if (inFlight == 3 && !allThreeActive.isCompleted) {
        allThreeActive.complete();
      }
      await release.future;
      inFlight--;
    };

    final id = await queue.submitDecomposition(
      source: await fixture.service.loadSource(fixture.sourcePath),
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      concurrency: 3,
      targets: [
        for (final i in [0, 1, 2])
          ImageProcessingTarget(
            slot: i,
            subject: 'Part $i',
            role: 'custom',
            zIndex: (i + 1) * 10,
            partKind: CharacterPartKind.amodal,
          ),
      ],
    );
    await allThreeActive.future;
    await queue.addTask(
      [],
      'offline',
      {'outputDirectory': fixture.root.path},
      type: TaskType.imageDownload,
      id: 'offline-download',
    );
    expect(queue.runningCount, 1);
    expect(queue.queue.last.status, TaskStatus.pending);
    release.complete();
    await waitForDecomposition(queue, id, TaskStatus.completed);
    await waitForDecomposition(queue, 'offline-download', TaskStatus.completed);
  });

  test(
    'characterParts persists advisory step QA and composite coverage and clears on guided rerun',
    () async {
      final fixture = await fixtureForTest();
      final queue = fixture.createQueue();
      addTearDown(queue.dispose);

      Uint8List draw64(void Function(img.Image im) paint) {
        final im = img.Image(width: 64, height: 64, numChannels: 4);
        paint(im);
        return img.encodePng(im);
      }

      final src64 = draw64((im) {
        img.fillRect(im, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(220, 40, 40, 255));
      });
      final srcPath = p.join(fixture.root.path, 'char64.png');
      await File(srcPath).writeAsBytes(src64);
      final source = await fixture.service.loadSource(srcPath);
      expect(source.hasTransparency, isTrue);

      var useSolidBackHair = false;
      final hollowBackHair = draw64((im) {
        img.fillRect(im, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(220, 40, 40, 255));
        img.fillRect(
          im,
          x1: 22,
          y1: 22,
          x2: 41,
          y2: 41,
          color: img.ColorRgba8(0, 0, 0, 0),
          alphaBlend: false,
        );
      });
      final solidBackHair = draw64((im) {
        img.fillRect(im, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(220, 40, 40, 255));
      });
      final mismatchedEye = draw64((im) {
        img.fillRect(im, x1: 12, y1: 12, x2: 20, y2: 20, color: img.ColorRgba8(20, 40, 230, 255));
      });

      fixture.service.onResult = (target) => switch (target.slot) {
        0 => useSolidBackHair ? solidBackHair : hollowBackHair,
        _ => mismatchedEye,
      };

      final targets = [
        ImageProcessingTarget(
          slot: 0,
          subject: 'Back hair',
          role: 'back_hair',
          zIndex: 10,
          partKind: CharacterPartKind.amodal,
        ),
        ImageProcessingTarget(
          slot: 1,
          subject: 'Left eye',
          role: 'eye_l',
          zIndex: 50,
          partKind: CharacterPartKind.extract,
        ),
      ];

      final id = await queue.submitDecomposition(
        source: source,
        mode: ImageProcessingMode.characterParts,
        modelId: fixture.modelId,
        concurrency: 2,
        targets: targets,
      );
      await waitForDecomposition(queue, id, TaskStatus.completed);

      final data = queue.queue.single.readDecomposition();
      expect(data.needsConfirmation, isFalse);
      expect(data.steps[0].quality!.flags, contains(LayerQualityFlag.interiorHole));
      expect(data.steps[1].quality!.flags, contains(LayerQualityFlag.alignmentMismatch));
      expect(data.compositeCoverage, isNotNull);
      expect(data.compositeCoverage!, lessThan(kLayerLowCoverageThreshold));

      useSolidBackHair = true;
      final rerunId = await queue.submitDecomposition(
        source: source,
        mode: ImageProcessingMode.characterParts,
        modelId: fixture.modelId,
        baseId: id,
        single: true,
        correction: LayerQualityValidator.guidedRetryHintFor(data.steps[0].quality!),
        targets: [targets[0]],
      );
      await waitForDecomposition(queue, rerunId, TaskStatus.completed);
      final rerunData = (await queue.decompositionTask(rerunId))!.readDecomposition();
      expect(rerunData.steps.single.quality!.hasWarnings, isFalse);
    },
  );

  test('decompositionCleanSourceBytes applies only to single reruns unless current task has preprocess', () async {
    final fixture = await fixtureForTest();
    final queue = fixture.createQueue();
    addTearDown(queue.dispose);
    final source = await fixture.service.loadSource(fixture.sourcePath);

    final preprocessTargets = [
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
      ),
    ];
    final initialId = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      removeBgFirst: true,
      targets: preprocessTargets,
    );
    await waitForDecomposition(queue, initialId, TaskStatus.completed);
    final initialTask = (await queue.decompositionTask(initialId))!;
    expect(await queue.decompositionCleanSourceBytes(initialTask), isNotNull);

    final fullRerunId = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      baseId: initialId,
      single: false,
      removeBgFirst: false,
      targets: [
        ImageProcessingTarget(
          slot: 0,
          subject: 'Back hair',
          role: 'back_hair',
          zIndex: 10,
          partKind: CharacterPartKind.amodal,
        ),
      ],
    );
    await waitForDecomposition(queue, fullRerunId, TaskStatus.completed);
    final fullRerunTask = (await queue.decompositionTask(fullRerunId))!;
    expect(await queue.decompositionCleanSourceBytes(fullRerunTask), isNull);

    final singleRerunId = await queue.submitDecomposition(
      source: source,
      mode: ImageProcessingMode.characterParts,
      modelId: fixture.modelId,
      baseId: initialId,
      single: true,
      targets: [preprocessTargets[1]],
    );
    await waitForDecomposition(queue, singleRerunId, TaskStatus.completed);
    final singleRerunTask = (await queue.decompositionTask(singleRerunId))!;
    expect(await queue.decompositionCleanSourceBytes(singleRerunTask), isNotNull);
  });
}

class _FailingOutputStorage extends PersistentMediaService {
  _FailingOutputStorage(Directory root) : super(dataDirectory: () async => root.path);
  bool fail = true;

  @override
  Future<File> saveResult(Uint8List bytes, String preferredPath, {bool allowFallback = true}) {
    if (fail && p.basename(preferredPath).contains('_1_')) {
      throw FileSystemException('Fixture output volume is unavailable', preferredPath);
    }
    return super.saveResult(bytes, preferredPath, allowFallback: allowFallback);
  }
}
