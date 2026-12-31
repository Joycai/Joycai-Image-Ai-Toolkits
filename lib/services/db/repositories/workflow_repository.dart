import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_run.dart';
import '../database_service.dart';

/// Persistence layer for saved workflow DAGs and their run checkpoints.
class WorkflowRepository {
  WorkflowRepository({DatabaseService? db}) : _dbService = db ?? DatabaseService();

  final DatabaseService _dbService;

  Future<Database> get _db async => _dbService.database;

  /// Strips `sort_order` on whole-row updates so saving an edited workflow
  /// cannot undo a concurrent reorder made via [updateWorkflowOrder].
  static Map<String, dynamic> _editedRow(Map<String, dynamic> row) => row..remove('sort_order');

  Future<List<WorkflowDocument>> getWorkflows() async {
    final db = await _db;
    final rows = await db.query('workflows', orderBy: 'sort_order ASC, updated_at DESC');
    return rows.map(WorkflowDocument.fromRow).toList();
  }

  Future<WorkflowDocument?> getWorkflow(String id) async {
    final db = await _db;
    final rows = await db.query('workflows', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : WorkflowDocument.fromRow(rows.single);
  }

  Future<void> saveWorkflow(WorkflowDocument doc) async {
    final db = await _db;
    await db.insert('workflows', doc.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Updates an existing workflow while preserving its dedicated `sort_order`.
  Future<void> updateWorkflow(WorkflowDocument doc) async {
    final db = await _db;
    final updated = await db.update(
      'workflows',
      _editedRow(doc.toRow()),
      where: 'id = ?',
      whereArgs: [doc.id],
    );
    if (updated == 0) {
      await db.insert('workflows', doc.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> updateWorkflowOrder(List<String> orderedIds) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var i = 0; i < orderedIds.length; i++) {
        await txn.update(
          'workflows',
          {'sort_order': i},
          where: 'id = ?',
          whereArgs: [orderedIds[i]],
        );
      }
    });
  }

  Future<void> deleteWorkflow(String id) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('workflow_runs', where: 'workflow_id = ?', whereArgs: [id]);
      await txn.delete('workflows', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> saveWorkflowRun(WorkflowRunDocument run) async {
    final db = await _db;
    await db.insert('workflow_runs', run.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<WorkflowRunDocument?> getWorkflowRun(String runId) async {
    final db = await _db;
    final rows = await db.query('workflow_runs', where: 'id = ?', whereArgs: [runId], limit: 1);
    return rows.isEmpty ? null : WorkflowRunDocument.fromRow(rows.single);
  }

  Future<List<WorkflowRunDocument>> getWorkflowRuns(String workflowId, {int limit = 20}) async {
    final db = await _db;
    final rows = await db.query(
      'workflow_runs',
      where: 'workflow_id = ?',
      whereArgs: [workflowId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(WorkflowRunDocument.fromRow).toList();
  }

  Future<WorkflowRunDocument?> getLatestWorkflowRun(String workflowId) async {
    final runs = await getWorkflowRuns(workflowId, limit: 1);
    return runs.isEmpty ? null : runs.first;
  }

  Future<void> deleteWorkflowRun(String runId) async {
    final db = await _db;
    await db.delete('workflow_runs', where: 'id = ?', whereArgs: [runId]);
  }
}
