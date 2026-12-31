import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../models/task_item.dart';
import '../database_service.dart';
import 'cookie_repository.dart';

class TaskRepository {
  TaskRepository({DatabaseService? db}) : _dbService = db ?? DatabaseService();

  final DatabaseService _dbService;

  Future<Database> get _db async => _dbService.database;

  // Imported rows can contain malformed JSON. Keep them readable through
  // TaskItem's forgiving decoder and out of workspace matching.
  static const _validParameters = "CASE WHEN json_valid(parameters) THEN parameters ELSE '{}' END";

  /// Stores [task] — never with the cookies a download was queued with
  /// (S3): those are session credentials, and task rows outlive every
  /// retention setting and survive a data reset.
  ///
  /// The row is taken synchronously, on purpose — this is not an `async`
  /// function. A [TaskItem] is mutable and the queue saves without waiting: a
  /// snapshot taken after the database resolved would store whatever the task
  /// had become by then, and two saves in flight would both write the later
  /// state. It also keeps a task that cannot be encoded throwing at the call,
  /// where it always has, rather than into a future nobody awaits.
  Future<void> saveTask(TaskItem task) {
    final row = task.toMap();
    row['parameters'] = CookieRepository.withoutCookies(row['parameters'] as String);
    return _insertTask(row);
  }

  Future<void> _insertTask(Map<String, dynamic> row) async {
    final db = await _db;
    await db.insert('tasks', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Strips cookies from task rows written before [saveTask] stopped storing
  /// them. The LIKE is a cheap prefilter; [CookieRepository.withoutCookies]
  /// decides. Runs once per launch and finds nothing after the first.
  Future<void> scrubStoredCookies() async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      columns: ['id', 'parameters'],
      where: 'parameters LIKE ?',
      whereArgs: ['%"cookies"%'],
    );
    for (final row in rows) {
      final params = row['parameters'];
      if (params is! String) continue;
      final cleaned = CookieRepository.withoutCookies(params);
      if (cleaned == params) continue;
      await db.update('tasks', {'parameters': cleaned}, where: 'id = ?', whereArgs: [row['id']]);
    }
  }

  Future<TaskItem?> getTask(String id) async {
    final rows = await (await _db).query('tasks', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : TaskItem.fromMap(rows.single);
  }

  /// The newest [limit] tasks by creation time.
  ///
  /// Ordered by `created_at`, not `start_time`: a pending task has no start
  /// time, and under `start_time DESC` SQLite sorted those NULLs *last* — so
  /// the tasks still waiting were the first ones the cap dropped. The
  /// COALESCE covers rows a restored pre-v39 backup lands without the column
  /// filled, the same fallback `TaskItem.fromMap` applies.
  Future<List<TaskItem>> getRecentTasks(int limit) async {
    final db = await _db;
    final recent = await db.query(
      'tasks',
      where:
          "type IS NOT 'imageDecomposition' OR "
          "COALESCE(json_extract($_validParameters, '\$.decompositionHistoryHidden'), 0) != 1",
      orderBy: 'COALESCE(created_at, start_time, end_time) DESC',
      limit: limit,
    );
    // Pending work is operational state, not history. Always include it even
    // when newer completed tasks have filled the history window, otherwise a
    // restart can silently abandon queued work.
    final pending = await db.query(
      'tasks',
      where:
          "status = 'pending' OR (type = 'workflowRun' AND status = 'awaitingRemote') OR "
          "(execution_mode = 'batch' AND (status NOT IN ('completed', 'failed', 'cancelled') OR COALESCE(json_extract(batch_state, '\$.settled'), 0) != 1))",
      orderBy: 'COALESCE(created_at, start_time, end_time) DESC',
    );
    final byId = <String, Map<String, dynamic>>{
      for (final row in [...recent, ...pending]) row['id'] as String: row,
    };
    final merged = byId.values.toList()
      ..sort((a, b) {
        String stamp(Map<String, dynamic> row) =>
            (row['created_at'] ?? row['start_time'] ?? row['end_time'] ?? '') as String;
        return stamp(b).compareTo(stamp(a));
      });
    return merged.map(TaskItem.fromMap).toList();
  }

  /// Workspace versions can outlive their task's presence in the task list.
  Future<List<TaskItem>> getDecompositions({String? workspaceId}) async {
    final rows = await (await _db).query(
      'tasks',
      where: workspaceId == null
          ? "type = 'imageDecomposition'"
          : "type = 'imageDecomposition' AND "
                "json_extract($_validParameters, '\$.imageDecomposition.workspaceId') = ?",
      whereArgs: workspaceId == null ? null : [workspaceId],
      orderBy: 'COALESCE(created_at, start_time, end_time) DESC, rowid DESC',
    );
    return rows.map(TaskItem.fromMap).toList();
  }

  /// Tasks whose parameters carry the given assistant session id — the
  /// stored side of generation→prompt-version provenance.
  ///
  /// The LIKE over the parameters JSON is only a prefilter (it can match the
  /// id embedded in some other string); callers re-check the decoded
  /// parameters via `PromptProvenance.resultVersionsFromTasks`.
  ///
  /// Queried DESC and returned reversed to ascending: SQLite applies LIMIT
  /// after ORDER BY, so `ASC LIMIT` kept the *oldest* [limit] rows and dropped
  /// the most recent generations — exactly the ones on screen — once a
  /// long-lived session passed the cap. DESC keeps the newest within the cap;
  /// the reversal restores the ascending order the caller relies on, so later
  /// tasks still win map collisions in `resultVersionsFromTasks`.
  Future<List<TaskItem>> getTasksForAssistantSession(String sessionId, {int limit = 500}) async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      where: 'parameters LIKE ?',
      whereArgs: ['%"assistantSessionId":"$sessionId"%'],
      orderBy: 'start_time DESC',
      limit: limit,
    );
    return rows.reversed.map(TaskItem.fromMap).toList();
  }

  Future<void> deleteTask(String id) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query('tasks', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty || !TaskItem.fromMap(rows.single).canRemove) return;
      await txn.delete('tasks', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Settles tasks a previous run left `processing`.
  ///
  /// A video task that already has an upstream job id goes back to
  /// `pending`: its job was accepted and billed, and may well have finished
  /// while the app was closed. The executor verifies the saved submission
  /// origin before polling. Unverifiable tickets remain on the failed task.
  /// Everything else interrupted mid-run is marked failed, as before.
  Future<void> cleanupStuckTasks() async {
    final db = await _db;
    await db.update('tasks', {
      'status': 'awaitingRemote',
    }, where: "execution_mode = 'batch' AND status = 'processing'");
    await db.update(
      'tasks',
      {'status': 'pending'},
      where:
          "status = ? AND (type = ? OR (type = 'imageProcess' AND "
          "operation_surface = 'dashscope-images-async')) AND operation_name IS NOT NULL "
          "AND operation_name != ''",
      whereArgs: ['processing', 'videoGenerate'],
    );
    // Its executor first reconciles checkpoints and recovered files. A step
    // still marked sending without a file cannot be submitted by this pass.
    await db.update('tasks', {
      'status': 'pending',
    }, where: "type = 'imageDecomposition' AND status = 'processing'");
    await db.update(
      'tasks',
      {
        'status': 'failed',
        'task_error': '{"code":"interrupted","message":"Application stopped during generation. The provider may have charged for this request.","retrySafe":false}',
      },
      where: 'status = ?',
      whereArgs: ['processing'],
    );
  }

  Future<List<double>> getTaskDurations(int modelDbId, int limit) async {
    final db = await _db;
    final results = await db.query(
      'tasks',
      columns: ['start_time', 'end_time'],
      where:
          "COALESCE(execution_mode, 'immediate') != 'batch' AND "
                  "type NOT IN ('imageDecomposition', 'workflowRun') AND "
                  'model_pk = ? AND status = "completed" AND start_time IS NOT NULL AND end_time IS NOT NULL'
              .replaceAll('"', "'"),
      whereArgs: [modelDbId],
      orderBy: 'end_time DESC',
      limit: limit,
    );

    return results.map((r) {
      final start = DateTime.parse(r['start_time'] as String);
      final end = DateTime.parse(r['end_time'] as String);
      return end.difference(start).inMilliseconds.toDouble();
    }).toList();
  }
}
