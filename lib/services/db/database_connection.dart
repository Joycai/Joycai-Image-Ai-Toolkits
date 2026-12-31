import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/app_paths.dart';
import '../llm/channel_upload_config.dart';
import '../security/credential_protection.dart';
import 'database_migrations.dart';
import 'image_layer_index.dart';
import 'settings_query.dart';
import 'task_cookie_storage.dart';

/// The complete storage surface available to repositories. The default shares
/// the application's connection even when a repository opens the database first.
abstract interface class RepositoryContext {
  factory RepositoryContext() => DatabaseConnection.shared;

  Future<Database> get database;
  Future<String?> get usageJournalDirectory;
  Future<String?> getSetting(String key);
  Future<void> saveSetting(String key, String value);
  Future<String> protectCredential(String value);
  Future<String> revealCredential(String value);
}

/// Owns connection lifetime, credential handling and startup housekeeping.
/// No repository or facade is needed to open or initialize a database.
final class DatabaseConnection implements RepositoryContext {
  static final shared = DatabaseConnection._();

  DatabaseConnection._();

  /// Wrap an already open handle without running startup or assuming ownership.
  DatabaseConnection.forDatabase(Database database, {this._credentialProtection})
    : _database = database;

  CredentialProtection? _credentialProtection;

  /// Configure before opening the production database; other distributions retain
  /// their existing storage. Tests inject a protector without invoking Keychain.
  void configureCredentialProtection(CredentialProtection protection) {
    if (_database != null || _databaseFuture != null) {
      throw StateError('Configure credential protection before opening the database.');
    }
    _credentialProtection = protection;
  }

  @override
  Future<String> protectCredential(String value) async {
    if (value.isEmpty) return value;
    if (CredentialProtection.isEnvelope(value)) throw const CredentialProtectionException();
    final protection = _credentialProtection;
    if (protection == null) return value;
    final sealed = await protection.seal(value);
    if (!CredentialProtection.isEnvelope(sealed) || await protection.open(sealed) != value) {
      throw const CredentialProtectionException();
    }
    return sealed;
  }

  @override
  Future<String> revealCredential(String value) async {
    if (!CredentialProtection.isEnvelope(value)) return value;
    final protection = _credentialProtection;
    if (protection == null) throw const CredentialProtectionException();
    return protection.open(value);
  }

  /// Called before publishing a newly opened database. Any failure rolls back all
  /// rows. Existing envelopes are verified, never treated as plaintext or erased.
  Future<void> migrateCredentials(Database db) async {
    if (_credentialProtection == null) {
      // An explicit import can contain credentials from a signed build.
      // Reject encrypted credentials before AppState/queues are constructed so
      // bootstrap can show recovery instead of failing after the first frame.
      final channels = await db.query('llm_channels', columns: ['api_key', 'routes']);
      final settings = await querySettings(db, CredentialProtection.settingKeys);
      if ([
        ...channels.map((row) => row['api_key']),
        ...channels.map((row) => ChannelUploadConfig.documentKey(row['routes'] as String?)),
        ...settings.map((row) => row['value']),
      ].whereType<String>().any(CredentialProtection.isEnvelope)) {
        throw const CredentialProtectionException();
      }
      return;
    }
    // Darwin's executeUpdate rejects SQLITE_ROW; this PRAGMA returns a row.
    await db.rawQuery('PRAGMA secure_delete = ON');
    await db.transaction((txn) async {
      final channels = await txn.query('llm_channels', columns: ['id', 'api_key', 'routes']);
      final settings = await querySettings(txn, CredentialProtection.settingKeys);
      final hasEncryptedValues = [
        ...channels.map((row) => row['api_key'] as String),
        ...channels.map((row) => ChannelUploadConfig.documentKey(row['routes'] as String?)),
        ...settings.map((row) => row['value'] as String? ?? ''),
      ].any(CredentialProtection.isEnvelope);
      await _credentialProtection!.prepare(allowCreate: !hasEncryptedValues);
      for (final row in channels) {
        final uploadKey = ChannelUploadConfig.documentKey(row['routes'] as String?);
        if (CredentialProtection.isEnvelope(uploadKey)) {
          await revealCredential(uploadKey);
        } else if (uploadKey.isNotEmpty) {
          final secret = await protectCredential(uploadKey);
          await txn.update(
            'llm_channels',
            {'routes': ChannelUploadConfig.mapDocumentKey(row['routes'] as String?, (_) => secret)},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
        final value = row['api_key'] as String;
        if (CredentialProtection.isEnvelope(value)) {
          await revealCredential(value);
        } else if (value.isNotEmpty) {
          await txn.update(
            'llm_channels',
            {'api_key': await protectCredential(value)},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
      for (final row in settings) {
        final value = row['value'] as String;
        if (CredentialProtection.isEnvelope(value)) {
          await revealCredential(value);
        } else if (value.isNotEmpty) {
          await txn.update(
            'settings',
            {'value': await protectCredential(value)},
            where: 'key = ?',
            whereArgs: [row['key']],
          );
        }
      }
      // Read back through SQLite before commit, not just through the cipher.
      for (final row in channels) {
        final saved =
            (await txn.query(
                  'llm_channels',
                  columns: ['api_key'],
                  where: 'id = ?',
                  whereArgs: [row['id']],
                )).single['api_key']
                as String;
        if (await revealCredential(saved) != await revealCredential(row['api_key'] as String)) {
          throw const CredentialProtectionException();
        }
      }
      for (final row in settings) {
        final saved =
            (await txn.query(
                  'settings',
                  columns: ['value'],
                  where: 'key = ?',
                  whereArgs: [row['key']],
                )).single['value']
                as String;
        if (await revealCredential(saved) != await revealCredential(row['value'] as String)) {
          throw const CredentialProtectionException();
        }
      }
    });
    // Remove SQLite's obsolete pages/WAL copies, not filesystem snapshots or SSD
    // remnants. User-created legacy copies remain outside this migration's scope.
    await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
  }

  /// Per-instance, not static: the default instance holds the app's one real
  /// database, while a [DatabaseConnection.forDatabase] holds only what it was
  /// handed. Static fields here would make that seam a no-op.
  Database? _database;
  Future<Database>? _databaseFuture;

  /// Schema version of this build. Also stamped into full backups so a file
  /// from a newer app can be rejected instead of failing mid-restore.
  static const int dbVersion = 58;

  /// A separate durable spool, alongside this database. Injected in-memory
  /// databases never touch the user's filesystem.
  @override
  Future<String?> get usageJournalDirectory async {
    final path = _database?.path;
    if (path != null && (path.contains(':memory:') || path.contains('mode=memory'))) return null;
    final root = path == null ? await AppPaths.getDataDirectory() : dirname(path);
    return join(root, 'usage-journal');
  }

  /// Called on every read of [database], before anything is opened or awaited.
  ///
  /// The test suite's seam for one rule
  /// (`test/support/fake_async_database_rule.dart`): no database call may
  /// start under `testWidgets`' fake clock. Such a call only
  /// moves when the test pumps, and one still in flight when the test ends
  /// never runs its continuation at all — sqflite's lock is never released,
  /// and the next test to touch the database waits on it forever. Null in the
  /// app.
  static void Function()? debugOnDatabaseAccess;

  @override
  Future<Database> get database async {
    debugOnDatabaseAccess?.call();
    if (_database != null) return _database!;
    _databaseFuture ??= () async {
      final db = await _initDatabase();
      try {
        await migrateCredentials(db);
        await _syncPresets(db);
        await scrubTaskCookies(db);
        await ImageLayerIndex.load(db);
      } catch (_) {
        await db.close();
        rethrow;
      }
      _database = db;
      return db;
    }();
    try {
      return await _databaseFuture!;
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<Database> _initDatabase() async {
    String dbPath;

    final dataDir = await AppPaths.getDataDirectory();
    final newPath = join(dataDir, 'joycai_workbench.db');

    // Packaged Windows must not move an unpackaged installation's database.
    // Explicit, source-preserving import needs installed MSIX discovery checks.
    // Unknown Windows identity is treated conservatively as packaged here too.
    if ((!Platform.isWindows || AppPaths.supportsPortableMode) &&
        !await AppPaths.isPortableMode()) {
      final docsDir = await getApplicationDocumentsDirectory();
      final oldPath = join(docsDir.path, 'joycai_workbench.db');

      if (await File(oldPath).exists() && !await File(newPath).exists()) {
        try {
          final dir = Directory(dataDir);
          if (!await dir.exists()) {
            await dir.create(recursive: true);
          }
          await File(oldPath).rename(newPath);
        } catch (_) {}
      }
    }

    dbPath = newPath;
    Database db;

    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: dbVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
          onDowngrade: DatabaseMigration.rejectDowngrade,
        ),
      );
    } else {
      // On macOS, iOS, and Android, use standard sqflite (non-FFI)
      // This avoids the 'native_assets' Null check operator bug on Flutter 3.38+ macOS Debug
      db = await openDatabase(
        dbPath,
        version: dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onDowngrade: DatabaseMigration.rejectDowngrade,
      );
    }
    await db.execute('PRAGMA foreign_keys = ON');
    await restrictToOwner(dbPath, directory: await AppPaths.isPortableMode() ? null : dataDir);
    return db;
  }

  /// Makes the database — and, outside portable mode, the data folder —
  /// readable and writable by the signed-in user only, on macOS and Linux.
  ///
  /// macOS store builds additionally encrypt API keys, proxy passwords and MCP
  /// tokens using a Keychain-backed key. Other distributions retain plaintext
  /// storage for portable/ad-hoc compatibility. File permissions protect all
  /// database content from other accounts on the machine. A default umask leaves both world-readable on Linux. SQLite
  /// creates its journal files with the database's own mode, so they follow.
  /// Windows profiles are already private to their user; mobile apps are
  /// sandboxed. A portable folder sits beside the executable and is the
  /// user's to arrange, so only the file is tightened there. Best effort: a
  /// failure is logged, never fatal.
  static Future<void> restrictToOwner(String? file, {String? directory}) async {
    if (!(Platform.isMacOS || Platform.isLinux)) return;
    try {
      // `Process.run` reports a failed chmod through its exit code, not by
      // throwing — a filesystem that ignores Unix modes, a file owned by
      // someone else.
      for (final (mode, path) in [
        if (directory != null) ('700', directory),
        if (file != null) ('600', file),
      ]) {
        final result = await Process.run('chmod', [mode, path]);
        if (result.exitCode != 0) {
          debugPrint('Could not restrict $path to $mode: ${result.stderr}');
        }
      }
    } catch (e) {
      debugPrint('Could not restrict data file permissions: $e');
    }
  }

  Future<String> getDatabasePath() async {
    return AppPaths.getDataDirectory();
  }

  Future<void> _onCreate(Database db, int version) async {
    await DatabaseMigration.onCreate(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await DatabaseMigration.migrate(db, oldVersion, newVersion);
  }

  /// Synchronize preset prompts from asset files into the database.
  /// This checks for missing presets and inserts them if they don't exist by title.
  Future<void> syncPresets() async => _syncPresets(await database);

  Future<void> _syncPresets(Database db) async {
    // 1. Sync System Prompts
    try {
      final String systemJsonString = await rootBundle.loadString(
        'assets/presets/prompts/system_prompts.json',
      );
      final List<dynamic> systemPresets = jsonDecode(systemJsonString);

      for (final preset in systemPresets) {
        final existing = await db.query(
          'system_prompts',
          where: 'title = ? AND type = ?',
          whereArgs: [preset['title'], preset['type']],
        );
        if (existing.isEmpty) {
          await db.insert('system_prompts', preset);
        }
      }
    } catch (e) {
      // ignore
    }

    // 2. Sync User Prompts
    try {
      final String userJsonString = await rootBundle.loadString(
        'assets/presets/prompts/user_prompts.json',
      );
      final List<dynamic> userPresets = jsonDecode(userJsonString);

      for (final preset in userPresets) {
        final existing = await db.query(
          'prompts',
          where: 'title = ?',
          whereArgs: [preset['title']],
        );
        if (existing.isEmpty) {
          await db.insert('prompts', preset);
        }
      }
    } catch (e) {
      // ignore
    }
  }

  // Settings Methods
  @override
  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {
      'key': key,
      'value': CredentialProtection.settingKeys.contains(key)
          ? await protectCredential(value)
          : value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<String?> getSetting(String key) async {
    final db = await database;
    final maps = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (maps.isEmpty) return null;
    return _revealSetting(key, maps.single['value'] as String);
  }

  Future<Map<String, String>> getSettings(Set<String> keys) async {
    if (keys.isEmpty) return {};
    final db = await database;
    final rows = await querySettings(db, keys);
    final values = <String, String>{};
    for (final row in rows) {
      final key = row['key'] as String;
      values[key] = await _revealSetting(key, row['value'] as String);
    }
    return values;
  }

  Future<String> _revealSetting(String key, String value) async =>
      CredentialProtection.settingKeys.contains(key) ? revealCredential(value) : value;
}
