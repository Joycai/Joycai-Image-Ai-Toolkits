import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../models/task_item.dart';
import '../../../models/workflow/workflow_run.dart';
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
    // Both snapshots must be taken before awaiting the database. The queue
    // publishes a workflow checkpoint only once this transaction commits.
    final run = task.workflowRun;
    if (run != null) return _insertCheckpoint(row, run.toRow());
    return _insertTask(row);
  }

  Future<void> _insertCheckpoint(Map<String, dynamic> row, Map<String, dynamic> run) async {
    await (await _db).transaction((txn) async {
      await txn.insert('workflow_runs', run, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('tasks', row, conflictAlgorithm: ConflictAlgorithm.replace);
    });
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
    await db.transaction((txn) async {
      await _recoverWorkflowRuns(txn);
      await txn.update(
        'tasks',
        {
          'status': 'failed',
          'task_error': '{"code":"interrupted","message":"Application stopped during generation. The provider may have charged for this request.","retrySafe":false}',
        },
        where: 'status = ?',
        whereArgs: ['processing'],
      );
    });
    await _failOrphanedWorkflowRuns(db);
  }

  static WorkflowRunDocument? _readCheckpoint(Map<String, Object?> row) {
    try {
      final json = jsonDecode(row['run_json'] as String);
      if (json is! Map<String, dynamic> || json['status'] != row['status']) return null;
      final run = WorkflowRunDocument.fromJson(json);
      if (run.runId == row['id'] && run.status.name == row['status']) return run;
    } on Object {
      // A corrupt legacy run may not make a queued task eligible to execute.
    }
    return null;
  }

  /// Older builds saved the run first, then the queue row. Never replay a
  /// pending task when the other copy already advanced (especially cancelled).
  Future<void> _recoverWorkflowRuns(Transaction db) async {
    const interruptedMsg = 'Application stopped during workflow execution.';
    final nowIso = DateTime.now().toIso8601String();
    final rows = await db.query(
      'tasks',
      columns: ['id', 'type', 'status', 'parameters'],
      where: "type = 'workflowRun' AND status IN ('processing', 'pending', 'awaitingRemote')",
    );
    for (final row in rows) {
      final task = TaskItem.fromMap(row);
      final run = task.workflowRun;
      final matches = run == null
          ? const <Map<String, Object?>>[]
          : await db.query(
              'workflow_runs',
              where: 'id = ? AND (task_id = ? OR task_id IS NULL)',
              whereArgs: [run.runId, task.id],
            );
      final saved = matches.isEmpty ? null : _readCheckpoint(matches.single);
      final expected = task.status == TaskStatus.pending
          ? WorkflowRunStatus.pending
          : WorkflowRunStatus.pausedForReview;
      if (task.status != TaskStatus.processing &&
          run?.status == expected &&
          saved?.status == expected) {
        continue;
      }
      // A committed terminal checkpoint takes precedence over an older task.
      final terminal = switch (saved?.status) {
        WorkflowRunStatus.completed || WorkflowRunStatus.partialFailed => TaskStatus.completed,
        WorkflowRunStatus.cancelled => TaskStatus.cancelled,
        WorkflowRunStatus.failed => TaskStatus.failed,
        _ => null,
      };
      final source = saved ?? run;
      if (source != null) {
        final recovered = terminal != null
            ? source.toJson()
            : _markRunMapFailed(source.toJson(), nowIso: nowIso, message: interruptedMsg);
        task.parameters[WorkflowRunDocument.taskKey] = recovered;
        if (terminal == null && matches.isNotEmpty) {
          await db.update(
            'workflow_runs',
            {'status': 'failed', 'run_json': jsonEncode(recovered), 'updated_at': nowIso},
            where: 'id = ?',
            whereArgs: [source.runId],
          );
        }
      }
      task.status = terminal ?? TaskStatus.failed;
      task.endTime = source?.finishedAt ?? DateTime.now();
      if (task.status == TaskStatus.failed) {
        task.error = {'code': 'interrupted', 'message': interruptedMsg, 'retrySafe': false};
      }
      final updated = {
        'status': task.status.name,
        'end_time': task.endTime!.toIso8601String(),
        'task_error': task.error == null ? null : jsonEncode(task.error),
        'parameters': CookieRepository.withoutCookies(jsonEncode(task.parameters)),
      };
      await db.update('tasks', updated, where: 'id = ?', whereArgs: [task.id]);
    }
  }

  Future<void> _failOrphanedWorkflowRuns(Database db) async {
    const interruptedMsg = 'Application stopped during workflow execution.';
    final nowIso = DateTime.now().toIso8601String();
    final rows = await db.query(
      'workflow_runs',
      columns: ['id', 'task_id', 'run_json'],
      where: "status IN ('pending', 'running')",
    );
    for (final row in rows) {
      final taskId = row['task_id']?.toString();
      var taskActive = false;
      if (taskId != null && taskId.isNotEmpty) {
        final matches = await db.query(
          'tasks',
          columns: ['status'],
          where: 'id = ?',
          whereArgs: [taskId],
          limit: 1,
        );
        if (matches.isNotEmpty) {
          final status = matches.first['status']?.toString();
          taskActive = status == 'pending' || status == 'processing' || status == 'awaitingRemote';
        }
      }
      if (taskActive) continue;
      final rawJson = row['run_json'];
      String nextJson = rawJson is String ? rawJson : '{}';
      try {
        final decoded = jsonDecode(nextJson);
        if (decoded is Map) {
          nextJson = jsonEncode(
            _markRunMapFailed(
              Map<String, dynamic>.from(decoded),
              nowIso: nowIso,
              message: interruptedMsg,
            ),
          );
        }
      } catch (_) {}
      await db.update(
        'workflow_runs',
        {'status': 'failed', 'run_json': nextJson, 'updated_at': nowIso},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  static Map<String, dynamic> _markRunMapFailed(
    Map<String, dynamic> run, {
    required String nowIso,
    required String message,
  }) {
    bool shouldPreserveNode(String? status) =>
        status == 'idle' ||
        status == 'completed' ||
        status == 'cached' ||
        status == 'failed' ||
        status == 'cancelled' ||
        status == 'skipped';
    bool isTerminalRun(String? status) =>
        status == 'completed' ||
        status == 'partialFailed' ||
        status == 'failed' ||
        status == 'cancelled';

    void markNodesMapFailed(Map<String, dynamic> nodes) {
      for (final key in nodes.keys.toList()) {
        if (nodes[key] is! Map) continue;
        final node = Map<String, dynamic>.from(nodes[key] as Map);
        if (!shouldPreserveNode(node['status']?.toString())) {
          node['status'] = 'failed';
          node['errorCode'] = 'interrupted';
          node['errorMessage'] = message;
          node['finishedAt'] = nowIso;
          node.remove('pausedPromptDraft');
          nodes[key] = node;
        }
      }
    }

    run['status'] = 'failed';
    run['finishedAt'] = nowIso;
    run.remove('activeBatchIndex');
    if (run['nodes'] is Map) {
      final nodes = Map<String, dynamic>.from(run['nodes'] as Map);
      markNodesMapFailed(nodes);
      run['nodes'] = nodes;
    }
    if (run['batchItems'] is List) {
      final items = <Map<String, dynamic>>[];
      for (final raw in run['batchItems'] as List) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        if (!isTerminalRun(item['status']?.toString())) {
          item['status'] = 'failed';
          item['errorMessage'] = message;
          item['finishedAt'] = nowIso;
          if (item['nodes'] is Map) {
            final itemNodes = Map<String, dynamic>.from(item['nodes'] as Map);
            markNodesMapFailed(itemNodes);
            item['nodes'] = itemNodes;
          }
        }
        items.add(item);
      }
      run['batchItems'] = items;
    }
    return run;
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
