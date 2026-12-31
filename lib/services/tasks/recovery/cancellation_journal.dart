import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../../models/task_item.dart';

/// A retry reuses both task and run IDs. The new attempt is committed in
/// tasks.parameters together with its pending checkpoint.
class CancellationIntent {
  static const attemptKey = 'workflowAttempt';
  final String taskId;
  final String runId;
  final String attempt;

  CancellationIntent.fromTask(TaskItem task)
    : taskId = task.id,
      runId = task.workflowRun!.runId,
      attempt = task.parameters[attemptKey]?.toString() ?? 'initial';

  String get fileName =>
      '${sha256.convert(utf8.encode(jsonEncode([taskId, runId, attempt])))}.json';

  Map<String, Object> toJson() => {
    'version': 1,
    'taskId': taskId,
    'runId': runId,
    'attempt': attempt,
    'createdAt': DateTime.now().toUtc().toIso8601String(),
  };

  bool matches(Object? value) =>
      value is Map &&
      value['version'] == 1 &&
      value['taskId'] == taskId &&
      value['runId'] == runId &&
      value['attempt'] == attempt;
}

/// One file per attempt, outside SQLite. A missing or unreadable marker is
/// never permission to automatically start a restored pending workflow.
class CancellationJournal {
  CancellationJournal(this._directory);

  factory CancellationJournal.alongsideDatabase(Future<String> Function() path) =>
      CancellationJournal(() async {
        final file = await path();
        if (file.contains(':memory:') || file.contains('mode=memory')) return null;
        return Directory(p.join(p.dirname(file), 'workflow-cancellations'));
      });

  final Future<Directory?> Function() _directory;

  Future<File?> _file(CancellationIntent intent) async {
    final directory = await _directory();
    return directory == null ? null : File(p.join(directory.path, intent.fileName));
  }

  Future<void> record(CancellationIntent intent) async {
    final file = await _file(intent);
    if (file == null) return;
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(intent.toJson()), flush: true);
    await temporary.rename(file.path);
  }

  Future<bool> contains(CancellationIntent intent) async {
    final file = await _file(intent);
    if (file == null || !await file.exists()) return false;
    if (!intent.matches(jsonDecode(await file.readAsString()))) {
      throw const FormatException('Invalid workflow cancellation marker');
    }
    return true;
  }

  Future<void> clear(CancellationIntent intent) async {
    final file = await _file(intent);
    if (file != null && await file.exists()) await file.delete();
  }
}
