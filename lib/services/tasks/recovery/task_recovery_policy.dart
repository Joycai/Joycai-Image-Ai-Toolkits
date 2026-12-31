import 'package:flutter/foundation.dart';

import '../../../models/task_item.dart';
import 'cancellation_journal.dart';

/// Startup holds are process-local. Absence of a marker is ambiguous: both
/// SQLite and the journal could have been unwritable at cancellation time.
class TaskRecoveryPolicy {
  TaskRecoveryPolicy(this._journal);

  final CancellationJournal _journal;
  final _held = <String>{};
  final _unresolved = <String>{};

  bool held(String id) => _held.contains(id) || _unresolved.contains(id);
  bool cancellationPending(String id) => _unresolved.contains(id);

  Future<void> record(TaskItem task) async {
    try {
      await _journal.record(CancellationIntent.fromTask(task));
    } catch (_) {
      // A failed journal must not prevent the authoritative SQLite commit.
      debugPrint('Workflow cancellation marker unavailable. Saving checkpoint.');
    }
  }

  Future<void> clear(CancellationIntent intent) async {
    try {
      await _journal.clear(intent);
    } catch (_) {
      // Terminal checkpoints win. Fresh attempts use a different file name.
      debugPrint('Workflow cancellation marker cleanup deferred.');
    }
  }

  void release(String id) {
    _held.remove(id);
    _unresolved.remove(id);
  }

  void holdPending(TaskItem task) {
    if (task.type == TaskType.workflowRun && task.status == TaskStatus.pending) {
      _held.add(task.id);
    }
  }

  Future<void> restore(TaskItem task, Future<void> Function(TaskItem) cancel) async {
    if (task.type != TaskType.workflowRun) return;
    holdPending(task);
    if (task.workflowRun == null) return;
    final intent = CancellationIntent.fromTask(task);
    if (task.isTerminal) {
      await clear(intent);
      return;
    }
    try {
      if (!await _journal.contains(intent)) return;
    } catch (_) {
      debugPrint('Workflow cancellation marker unreadable. No automatic execution.');
      return;
    }
    try {
      await cancel(task);
      await clear(intent);
      release(task.id);
    } catch (_) {
      // The DB may still be read-only. Reject approval as well as scheduling
      // until the user retries cancellation or a later launch reconciles it.
      _unresolved.add(task.id);
    }
  }
}
