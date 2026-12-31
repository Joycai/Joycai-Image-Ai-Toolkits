import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The `settings` rows whose key is in [keys].
Future<List<Map<String, Object?>>> querySettings(DatabaseExecutor txn, Set<String> keys) {
  return txn.query(
    'settings',
    where: 'key IN (${List.filled(keys.length, '?').join(', ')})',
    whereArgs: keys.toList(),
  );
}
