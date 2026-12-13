import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/task_repository.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => HttpOverrides.global = null);

  for (final (limit, exiting) in [(1, false), (2, false), (1, true)]) {
    test(
      exiting
          ? 'disposal keeps the late video ticket for startup recovery'
          : 'resume waits for a video ticket accepted during cancellation at limit $limit',
      () async {
        final db = await openTestDatabase();
        addTearDown(() => closeTestDatabase(db));
        final observed = _ObserveAcceptedVideo(await db.database);
        final output = await Directory.systemTemp.createTemp('joycai-video-race-');
        addTearDown(() => output.delete(recursive: true));
        await db.saveSetting('output_directory', output.path);
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final entered = Completer<void>();
        final release = Completer<void>();
        addTearDown(() async {
          if (!release.isCompleted) release.complete();
          await server.close(force: true);
        });
        final requests = <String>[];
        var active = 0;
        var peak = 0;
        server.listen((request) async {
          requests.add('${request.method} ${request.uri.path}');
          active++;
          if (active > peak) peak = active;
          if (request.method == 'POST') {
            await request.drain<void>();
            entered.complete();
            await release.future;
          }
          final body = request.method == 'POST'
              ? {'id': 'video_accepted'}
              : {'status': 'completed', 'url': 'data:video/mp4;base64,AAAADGZ0eXBpc29t'};
          request.response
            ..headers.contentType = ContentType.json
            ..write(jsonEncode(body));
          active--;
          await request.response.close();
        });
        final channel = await db.addChannel(
          LLMChannel(
            displayName: 'Local video fixture',
            endpoint: 'http://127.0.0.1:${server.port}/v1',
            apiKey: 'test',
            type: Vendors.newApiOpenAI,
          ),
        );
        final model = await db.addModel(
          LLMModel(modelId: 'sora-2', modelName: 'Video', tag: 'video', channelId: channel),
        );
        final queue = TaskQueueService(database: observed, preserveTaskInputs: false)
          ..updateConcurrency(limit);
        var disposed = false;
        addTearDown(() {
          if (!disposed) queue.dispose();
        });
        const id = 'controlled-video';
        final finished = Completer<void>();
        final terminal = <TaskStatus>[];
        var results = 0;
        queue.onTaskCompleted = (_) => results++;
        queue.onTaskFinished = (task) {
          terminal.add(task.status);
          if (task.status == TaskStatus.completed) finished.complete();
        };

        await queue.addTask([], model, {'prompt': 'test'}, id: id, type: TaskType.videoGenerate);
        await entered.future;
        if (exiting) {
          queue.dispose();
          disposed = true;
          release.complete();
          await observed.finalSave.future;
          expect(terminal, isEmpty);
          expect(results, 0);
          expect(requests, ['POST /v1/videos']);
          expect(await db.getTokenUsage(), hasLength(1));
          final reopened = TaskQueueService(database: db, preserveTaskInputs: false);
          addTearDown(reopened.dispose);
          await reopened.ready;
          expect(queue.runningCount, 0);
          expect(reopened.queue.single.status, TaskStatus.pending);
          expect(reopened.queue.single.operationName, 'video_accepted');
          return;
        }
        final cancelled = queue.cancelTask(id);
        final resumed = queue.resumeVideoJob(id);
        await cancelled;
        expect(queue.queue.single.operationName, isNull);
        release.complete();
        await resumed;
        expect(queue.queue.single.status, anyOf(TaskStatus.processing, TaskStatus.completed));
        await finished.future;

        expect(peak, 1);
        expect(requests, ['POST /v1/videos', 'GET /v1/videos/video_accepted']);
        expect(results, 1);
        expect(terminal, [TaskStatus.cancelled, TaskStatus.completed]);
        final stored = await TaskRepository(db: db).getTask(id);
        expect(stored?.status, TaskStatus.completed);
        expect(stored?.operationName, 'video_accepted');
        expect(stored?.resultPaths, hasLength(1));
        expect(await db.getTokenUsage(), hasLength(1));
      },
    );
  }

  for (final limit in [1, 2]) {
    for (final remove in [false, true]) {
      test(
        '${remove ? 'remove' : 'double retry'} waits for cancelled download at limit $limit',
        () async {
          final db = await openTestDatabase();
          addTearDown(() => closeTestDatabase(db));
          final output = await Directory.systemTemp.createTemp('joycai-task-race-');
          addTearDown(() => output.delete(recursive: true));
          await db.saveSetting('output_directory', output.path);
          final entered = Completer<void>();
          final release = Completer<void>();
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() async {
            if (!release.isCompleted) release.complete();
            await server.close(force: true);
          });
          var requests = 0;
          var active = 0;
          var peak = 0;
          server.listen((request) async {
            active++;
            if (active > peak) peak = active;
            final first = ++requests == 1;
            if (first) {
              entered.complete();
              await release.future;
            }
            request.response
              ..statusCode = first && !remove ? 400 : 200
              ..write('result');
            active--;
            await request.response.close();
          });
          const id = 'controlled-download';
          final queue = TaskQueueService(database: db, preserveTaskInputs: false)
            ..updateConcurrency(limit);
          addTearDown(queue.dispose);
          final completed = Completer<void>();
          final unrelated = Completer<void>();
          final terminal = <TaskStatus>[];
          var results = 0;
          queue.onTaskCompleted = (_) => results++;
          queue.onTaskFinished = (task) {
            if (task.id == 'unrelated-download') {
              unrelated.complete();
              return;
            }
            terminal.add(task.status);
            if (task.status == TaskStatus.completed) completed.complete();
          };
          await queue.addTask(
            ['http://127.0.0.1:${server.port}/sample.png'],
            'download',
            {},
            id: id,
            type: TaskType.imageDownload,
          );
          await entered.future;
          final cancelled = queue.cancelTask(id);
          final action = remove
              ? queue.removeTask(id)
              : Future.wait([queue.retryTask(id), queue.retryTask(id)]);
          await cancelled;
          if (limit == 2 && remove) {
            await queue.addTask(
              [],
              'download',
              {},
              id: 'unrelated-download',
              type: TaskType.imageDownload,
            );
            await unrelated.future;
            expect(queue.runningCount, 1);
            await queue.removeTask('unrelated-download');
          }
          release.complete();
          await action;
          if (!remove) await completed.future;

          expect(peak, 1);
          expect(requests, remove ? 1 : 2);
          expect(results, remove ? 0 : 1);
          expect(terminal, [TaskStatus.cancelled, if (!remove) TaskStatus.completed]);
          expect(queue.queue.map((task) => task.status), [if (!remove) TaskStatus.completed]);
          final saved = await TaskRepository(db: db).getTask(id);
          expect(saved?.status, remove ? null : TaskStatus.completed);
          expect(saved?.resultPaths.length, remove ? null : 1);
        },
      );
    }
  }

  test('a rejected completion save releases the slot without announcing success', () async {
    final db = await openTestDatabase();
    addTearDown(() => closeTestDatabase(db));
    final output = await Directory.systemTemp.createTemp('joycai-failed-final-save-');
    addTearDown(() => output.delete(recursive: true));
    await db.saveSetting('output_directory', output.path);
    final sqlite = await db.database;
    await sqlite.execute('''
      CREATE TRIGGER reject_completion BEFORE INSERT ON tasks
      WHEN NEW.id = 'blocked-save' AND NEW.status = 'completed'
      BEGIN SELECT RAISE(ABORT, 'completion write failed'); END
    ''');
    final queue = TaskQueueService(database: db, preserveTaskInputs: false)..updateConcurrency(0);
    addTearDown(queue.dispose);
    final completions = <String>[];
    final nextFinished = Completer<void>();
    queue.onTaskFinished = (task) {
      completions.add(task.id);
      if (task.id == 'next-save') nextFinished.complete();
    };
    final saveRejected = queue
        .subscribeToTask('blocked-save')
        .firstWhere((event) => event.type == TaskEventType.error);
    for (final id in ['blocked-save', 'next-save']) {
      await queue.addTask([], 'download', {}, id: id, type: TaskType.imageDownload);
    }
    queue.updateConcurrency(1);
    expect((await saveRejected).data, contains('completion write failed'));
    await nextFinished.future;
    expect(queue.runningCount, 0);
    expect(completions, ['next-save']);
    expect(queue.queue.firstWhere((task) => task.id == 'blocked-save').status, TaskStatus.failed);
    final reopened = TaskQueueService(database: db, preserveTaskInputs: false);
    addTearDown(reopened.dispose);
    await reopened.ready;
    expect(
      reopened.queue.firstWhere((task) => task.id == 'blocked-save').status,
      TaskStatus.failed,
    );
  });
}

class _ObserveAcceptedVideo extends DatabaseService {
  _ObserveAcceptedVideo(super.database) : super.forDatabase();

  final finalSave = Completer<void>();
  var ticketWrites = 0;

  @override
  Future<void> saveTask(TaskItem task) async {
    final hasTicket = task.operationName != null;
    await super.saveTask(task);
    if (hasTicket && ++ticketWrites == 2) finalSave.complete();
  }
}
