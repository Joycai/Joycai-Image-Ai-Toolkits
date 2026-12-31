import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Shared by database startup and subsequent repository updates.
abstract final class ImageLayerIndex {
  static final paths = ValueNotifier(const <String, int>{});

  static Future<void> load(DatabaseExecutor db) async {
    final rows = await db.query('image_layers', columns: ['path', 'z_index']);
    paths.value = {for (final r in rows) r['path'] as String: r['z_index'] as int};
  }
}
