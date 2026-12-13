import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/pricing_group.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/task_repository.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();
  setUpAll(() => HttpOverrides.global = null);

  test('an in-flight video ticket never polls an edited channel endpoint', () async {
    final db = await openTestDatabase();
    addTearDown(() => closeTestDatabase(db));
    final output = await Directory.systemTemp.createTemp('joycai-video-origin-');
    addTearDown(() => output.delete(recursive: true));
    await db.saveSetting('output_directory', output.path);
    final entered = Completer<void>();
    final release = Completer<void>();
    final requests = <String>[];
    Future<HttpServer> endpoint(String name) async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        requests.add('$name ${request.method} ${request.uri.path}');
        await request.drain<void>();
        if (name == 'A' && request.method == 'POST') {
          entered.complete();
          await release.future;
        }
        request.response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode(
              request.method == 'POST'
                  ? {'id': 'video_original'}
                  : {'status': 'completed', 'url': 'data:video/mp4;base64,AAAADGZ0eXBpc29t'},
            ),
          );
        await request.response.close();
      });
      return server;
    }

    final a = await endpoint('A');
    final b = await endpoint('B');
    addTearDown(() {
      if (!release.isCompleted) release.complete();
    });
    LLMChannel channel(HttpServer server, String base) => LLMChannel(
      displayName: 'Video',
      endpoint: 'http://127.0.0.1:${server.port}/$base',
      apiKey: 'test',
      type: Vendors.newApiOpenAI,
    );
    final channelId = await db.addChannel(channel(a, 'a/v1'));
    final modelId = await db.addModel(
      LLMModel(modelId: 'sora-2', modelName: 'Video', tag: 'video', channelId: channelId),
    );
    final queue = TaskQueueService(database: db, preserveTaskInputs: false)..updateConcurrency(1);
    addTearDown(queue.dispose);
    final finished = Completer<TaskItem>();
    queue.onTaskFinished = finished.complete;
    await queue.addTask([], modelId, {'prompt': 'test'}, type: TaskType.videoGenerate);
    await entered.future;
    await db.updateChannel(channelId, channel(b, 'b/v1'));
    release.complete();
    final task = await finished.future;

    expect(requests, ['A POST /a/v1/videos']);
    expect(task.status, TaskStatus.failed);
    expect(task.operationName, 'video_original');
    expect(await db.getTokenUsage(), hasLength(1));
  });

  for (final change in [
    'path',
    'channel',
    'project',
    'region',
    'deleted',
    'key',
    'legacy',
    'damaged',
    'usage-row',
    'no-id',
    'surface',
    'cancel',
    'late-edit',
    'signed',
  ]) {
    test('restart verifies video origin after $change change', () async {
      final db = await openTestDatabase();
      addTearDown(() => closeTestDatabase(db));
      final output = await Directory.systemTemp.createTemp('joycai-video-restart-');
      addTearDown(() => output.delete(recursive: true));
      await db.saveSetting('output_directory', output.path);
      final entered = Completer<void>();
      final release = Completer<void>();
      final requests = <(String, String, String, String?)>[];
      final vertex = change == 'project' || change == 'region';
      final cancellable = change == 'cancel';
      var publicUrl = '';
      Future<void> Function()? beforePollResponse;
      const originalPath = '/v1/projects/project-a/locations/us/publishers/google';
      Future<HttpServer> endpoint(String name) async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((request) async {
          final path = request.uri.path;
          requests.add((name, request.method, path, request.headers.value('authorization')));
          await request.drain<void>();
          final submitting = vertex
              ? path.endsWith(':predictLongRunning')
              : request.method == 'POST';
          if (submitting && name == 'A') {
            entered.complete();
            await release.future;
          }
          if (path == '/v1/videos/video_a') await beforePollResponse?.call();
          if (path.endsWith('/content') || path.endsWith('/signed.mp4')) {
            request.response.add(base64Decode('AAAADGZ0eXBpc29t'));
          } else {
            request.response
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode(
                  submitting
                      ? vertex
                            ? {'name': 'operations/provider-job'}
                            : cancellable
                            ? {'task_id': 'minimax-job'}
                            : {'id': 'video_${name.toLowerCase()}'}
                      : cancellable
                      ? {
                          'task': {'status': 'queued'},
                        }
                      : {'status': 'completed', if (publicUrl.isNotEmpty) 'url': publicUrl},
                ),
              );
          }
          await request.response.close();
        });
        return server;
      }

      final a = await endpoint('A');
      final b = await endpoint('B');
      if (change == 'signed') publicUrl = 'http://127.0.0.1:${b.port}/signed.mp4?sig=secret';
      addTearDown(() {
        if (!release.isCompleted) release.complete();
      });
      LLMChannel channel(HttpServer server, String path, {String key = 'old-secret'}) => LLMChannel(
        displayName: 'Video',
        endpoint: 'http://127.0.0.1:${server.port}$path',
        apiKey: key,
        type: vertex
            ? Vendors.googleCloudVertex
            : cancellable
            ? Vendors.minimaxAnthropic
            : Vendors.newApiOpenAI,
      );
      final aChannel = await db.addChannel(channel(a, vertex ? originalPath : '/v1'));
      final bChannel = await db.addChannel(channel(b, '/v1'));
      PricingGroup price(double amount) =>
          PricingGroup(name: 'Video generation', billingMode: 'request', requestPrice: amount);
      final groupId = await db.addPricingGroup(price(2.5));
      LLMModel model(int channelId) => LLMModel(
        modelId: vertex
            ? 'veo-3.1-generate-001'
            : cancellable
            ? 'MiniMax-Hailuo-2.3'
            : 'sora-2',
        modelName: 'Video',
        tag: 'video',
        channelId: channelId,
        feeGroupId: groupId,
      );
      final modelId = await db.addModel(model(aChannel));
      final first = TaskQueueService(database: db, preserveTaskInputs: false)..updateConcurrency(1);
      final cancelled = Completer<TaskItem>();
      first.onTaskFinished = cancelled.complete;
      const id = 'recover-video';
      await first.addTask([], modelId, {'prompt': 'test'}, id: id, type: TaskType.videoGenerate);
      await entered.future;
      if (cancellable) await db.updateChannel(aChannel, channel(b, '/v1'));
      await first.cancelTask(id);
      release.complete();
      final saved = await cancelled.future;
      first.dispose();
      expect(saved.status, TaskStatus.cancelled);
      expect(
        saved.operationName,
        vertex
            ? 'operations/provider-job'
            : cancellable
            ? 'minimax-job'
            : 'video_a',
      );
      expect(jsonEncode(saved.parameters), isNot(contains('old-secret')));
      expect(requests, hasLength(1));
      if (cancellable) {
        expect(requests.single.$1, 'A');
        expect(saved.logs.join('\n'), contains('Restore the original configuration'));
      }
      await db.updatePricingGroup(groupId, price(9));

      switch (change) {
        case 'path':
          await db.updateChannel(aChannel, channel(a, '/other/v1'));
        case 'channel':
          await db.updateModel(modelId, model(bChannel));
        case 'project':
          await db.updateChannel(
            aChannel,
            channel(a, originalPath.replaceFirst('project-a', 'project-b')),
          );
        case 'region':
          await db.updateChannel(aChannel, channel(a, originalPath.replaceFirst('/us/', '/eu/')));
        case 'deleted':
          await db.deleteModel(modelId);
        case 'key':
          await db.updateChannel(aChannel, channel(a, '/v1', key: 'rotated-secret'));
        case 'legacy':
          saved.parameters.remove('video_job_origin');
        case 'damaged':
          saved.parameters['video_job_origin'] = null;
        case 'usage-row':
          saved.parameters['video_usage_row_id'] = 'video:another-task:video_a';
        case 'no-id':
          saved.operationName = null;
        case 'surface':
          saved.operationSurface = 'future-protocol';
        case 'late-edit':
          beforePollResponse = () =>
              db.updateChannel(aChannel, channel(b, '/v1', key: 'other-secret'));
      }
      // A queued row with a partial ticket must also fail without submitting.
      saved.status = change == 'no-id' ? TaskStatus.pending : TaskStatus.processing;
      await db.saveTask(saved);
      final reopened = TaskQueueService(database: db, preserveTaskInputs: false)
        ..updateConcurrency(1);
      addTearDown(reopened.dispose);
      final recovered = Completer<TaskItem>();
      reopened.onTaskFinished = recovered.complete;
      await reopened.resumePendingTasks();
      final task = await recovered.future;
      final persisted = await TaskRepository(db: db).getTask(id);
      expect(task.operationName, saved.operationName);
      expect(persisted?.operationName, saved.operationName);
      expect(task.error?['code'], switch (change) {
        'key' || 'late-edit' || 'signed' || 'usage-row' => null,
        'legacy' => 'videoJobOriginMissing',
        'damaged' || 'no-id' => 'videoJobOriginInvalid',
        _ => 'videoJobOriginChanged',
      });
      final usage = await db.getTokenUsage();
      expect(usage, hasLength(1));
      expect(usage.single.cost, 2.5);
      if (task.error == null) {
        expect(task.status, TaskStatus.completed);
        expect(task.resultPaths, hasLength(1));
        expect(usage.single.accounting?.revision, 1);
        final key = change == 'key' ? 'rotated-secret' : 'old-secret';
        expect(requests.skip(1), [
          ('A', 'GET', '/v1/videos/video_a', 'Bearer $key'),
          if (change == 'signed')
            ('B', 'GET', '/signed.mp4', null)
          else
            ('A', 'GET', '/v1/videos/video_a/content', 'Bearer $key'),
        ]);
        expect(jsonEncode(persisted?.toMap()), isNot(contains('sig=secret')));
      } else {
        expect(task.status, TaskStatus.failed);
        expect(usage.single.accounting?.status, 'pending');
        expect(requests, hasLength(1));
      }
      if (change == 'path') {
        await db.updateChannel(aChannel, channel(b, '/v1'));
        final retried = Completer<TaskItem>();
        reopened.onTaskFinished = retried.complete;
        await reopened.retryTask(id);
        final retriedTask = await retried.future;
        expect(retriedTask.status, TaskStatus.completed, reason: '${retriedTask.logs}\n$requests');
        expect(retriedTask.operationName, 'video_b');
        expect(requests.skip(1), [
          ('B', 'POST', '/v1/videos', 'Bearer old-secret'),
          ('B', 'GET', '/v1/videos/video_b', 'Bearer old-secret'),
          ('B', 'GET', '/v1/videos/video_b/content', 'Bearer old-secret'),
        ]);
        expect((await db.getTokenUsage()).map((row) => row.cost), unorderedEquals([2.5, 9.0]));
      }
    });
  }
}
