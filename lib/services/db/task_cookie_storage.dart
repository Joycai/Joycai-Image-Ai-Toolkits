import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// [parametersJson] as a task row may store them: without the `cookies` a
/// download was queued with. The running task keeps its copy in memory;
/// a download restored after a restart asks the cookie store for its host instead.
///
/// An *empty* value stays: it records that the user queued the download
/// without cookies, and a restored task must not fill them in from the
/// history.
String withoutTaskCookies(String parametersJson) {
  try {
    final decoded = jsonDecode(parametersJson);
    if (decoded is! Map) return parametersJson;
    final cookies = decoded['cookies'];
    if (cookies == null || (cookies is String && cookies.isEmpty)) return parametersJson;
    return jsonEncode(Map<String, dynamic>.from(decoded)..remove('cookies'));
  } on FormatException {
    return parametersJson;
  }
}

/// Cleans legacy task rows at startup. LIKE only prefilters candidates.
/// [withoutTaskCookies] decides which rows actually need to be rewritten.
Future<void> scrubTaskCookies(DatabaseExecutor db) async {
  final rows = await db.query(
    'tasks',
    columns: ['id', 'parameters'],
    where: 'parameters LIKE ?',
    whereArgs: ['%"cookies"%'],
  );
  for (final row in rows) {
    final params = row['parameters'];
    if (params is! String) continue;
    final cleaned = withoutTaskCookies(params);
    if (cleaned == params) continue;
    await db.update('tasks', {'parameters': cleaned}, where: 'id = ?', whereArgs: [row['id']]);
  }
}
