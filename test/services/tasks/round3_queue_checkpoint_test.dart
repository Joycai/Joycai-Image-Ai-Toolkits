import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/task_repository.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();

  test('a rejected processing checkpoint blocks dispatch and releases the queue slot', () async {
    final db = await openTestDatabase();
    addTearDown(() => closeTestDatabase(db));
    final output = await Directory.systemTemp.createTemp('joycai-checkpoint-');
    addTearDown(() => output.delete(recursive: true));
    await db.saveSetting('output_directory', output.path);
    final sqlite = await db.database;
    await sqlite.execute('''
      CREATE TRIGGER reject_start BEFORE INSERT ON tasks
      WHEN NEW.id = 'blocked' AND NEW.status = 'processing'
      BEGIN SELECT RAISE(ABORT, 'processing write failed'); END
    ''');
    final queue = TaskQueueService(database: db, preserveTaskInputs: false)..updateConcurrency(0);
    addTearDown(queue.dispose);
    final finished = <String, TaskStatus>{};
    final done = Completer<void>();
    queue.onTaskFinished = (task) {
      finished[task.id] = task.status;
      if (finished.length == 2) done.complete();
    };
    final downloads = <String>[];
    final previous = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previous);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      downloads.add(request.uri.path);
      request.response.write('sample');
      await request.response.close();
    });
    for (final id in ['blocked', 'cancelled', 'next']) {
      await queue.addTask(
        ['http://127.0.0.1:${server.port}/$id.png'],
        'download',
        {},
        id: id,
        type: TaskType.imageDownload,
      );
    }
    await queue.cancelTask('cancelled');
    queue.updateConcurrency(1);
    await done.future;
    expect(downloads, ['/next.png']);
    expect(queue.runningCount, 0);
    expect(finished, {'blocked': TaskStatus.failed, 'next': TaskStatus.completed});
    final repository = TaskRepository(db: db);
    expect((await repository.getTask('blocked'))?.status, TaskStatus.failed);
    expect((await repository.getTask('cancelled'))?.status, TaskStatus.cancelled);
    expect((await repository.getTask('next'))?.status, TaskStatus.completed);
  });
}
