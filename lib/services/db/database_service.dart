import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/app_paths.dart';
import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import '../../models/pricing_group.dart';
import '../../models/prompt.dart';
import '../../models/prompt_history_entry.dart';
import '../../models/tag.dart';
import '../../models/task_item.dart';
import '../../models/token_usage.dart';
import '../../models/usage_checkpoint.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_run.dart';
import '../llm/channel_upload_config.dart';
import '../privacy/ai_consent_store.dart';
import '../security/credential_protection.dart';
import 'backup/backup_export.dart';
import 'backup/backup_format.dart';
import 'backup/backup_restore.dart';
import 'backup/prompt_restore.dart';
import 'database_migrations.dart';
import 'repositories/cookie_repository.dart';
import 'repositories/image_layer_repository.dart';
import 'repositories/model_repository.dart';
import 'repositories/prompt_repository.dart';
import 'repositories/task_repository.dart';
import 'repositories/usage_repository.dart';
import 'repositories/workflow_repository.dart';
import 'settings_query.dart';

export 'backup/backup_format.dart' show BackupFormatError, BackupFormatException;

class DatabaseService implements AiConsentStore {
  static final DatabaseService _instance = DatabaseService._internal();

  CredentialProtection? _credentialProtection;

  /// Configure before opening the production database; other distributions retain
  /// their existing storage. Tests inject a protector without invoking Keychain.
  void configureCredentialProtection(CredentialProtection protection) {
    if (_database != null || _databaseFuture != null) {
      throw StateError('Configure credential protection before opening the database.');
    }
    _credentialProtection = protection;
  }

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
  /// database, while a [DatabaseService.forDatabase] holds only what it was
  /// handed. Static fields here would make that seam a no-op.
  Database? _database;
  Future<Database>? _databaseFuture;

  /// Schema version of this build. Also stamped into full backups so a file
  /// from a newer app can be rejected instead of failing mid-restore.
  static const int dbVersion = 58;

  /// A separate durable spool, alongside this database. Injected in-memory
  /// databases never touch the user's filesystem.
  Future<String?> get usageJournalDirectory async {
    final path = _database?.path;
    if (path != null && (path.contains(':memory:') || path.contains('mode=memory'))) return null;
    final root = path == null ? await AppPaths.getDataDirectory() : dirname(path);
    return join(root, 'usage-journal');
  }

  static const secretSettingKeys = BackupFormat.secretSettingKeys;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  /// A service over a database the caller already opened — the seam every
  /// injectable state class, service and repository ultimately reaches.
  ///
  /// The default instance is process-wide *and* sits on one real file, so two
  /// test files running at once (`flutter test` gives each its own isolate,
  /// all sharing the filesystem) contend for the same write lock; that race is
  /// why `test/support/private_data_dir.dart` exists. A test that builds its
  /// own database and hands it here touches no file at all:
  ///
  /// ```dart
  /// final db = await openTestDatabase();  // test/support/in_memory_database.dart
  /// final state = TaskListState(database: db);
  /// ```
  ///
  /// [database] is returned as-is and never opened, migrated or closed by this
  /// object — the caller owns its lifetime.
  @visibleForTesting
  DatabaseService.forDatabase(Database database, {this._credentialProtection})
    : _database = database;

  // Each repository is built over *this* service, not over the default one.
  // A facade that built a `ModelRepository()` per call would send every
  // delegated query to the app's real file however this service was built,
  // which is exactly the seam [DatabaseService.forDatabase] exists to open.
  // Lazy, so constructing a service opens nothing.
  late final ModelRepository _models = ModelRepository(db: this);
  late final PromptRepository _prompts = PromptRepository(db: this);
  late final TaskRepository _tasks = TaskRepository(db: this);
  late final UsageRepository _usage = UsageRepository(db: this);
  late final CookieRepository _cookies = CookieRepository(db: this);
  late final ImageLayerRepository _layers = ImageLayerRepository(db: this);
  late final WorkflowRepository _workflows = WorkflowRepository(db: this);

  /// Called on every read of [database], before anything is opened or awaited.
  ///
  /// The test suite's seam for one rule
  /// (`test/support/fake_async_database_rule.dart`): no database call may
  /// start under `testWidgets`' fake clock. Such a call only
  /// moves when the test pumps, and one still in flight when the test ends
  /// never runs its continuation at all — sqflite's lock is never released,
  /// and the next test to touch the database waits on it forever. Null in the
  /// app.
  @visibleForTesting
  static void Function()? debugOnDatabaseAccess;

  Future<Database> get database async {
    debugOnDatabaseAccess?.call();
    if (_database != null) return _database!;
    _databaseFuture ??= () async {
      final db = await _initDatabase();
      try {
        await migrateCredentials(db);
      } catch (_) {
        await db.close();
        rethrow;
      }
      _database = db;
      await syncPresets();
      await _tasks.scrubStoredCookies();
      await _layers.loadPaths();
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
  Future<void> syncPresets() async {
    final db = await database;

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

  // Task History Methods
  Future<void> saveTask(TaskItem task) => _tasks.saveTask(task);
  Future<List<TaskItem>> getRecentTasks(int limit) => _tasks.getRecentTasks(limit);
  Future<void> deleteTask(String id) => _tasks.deleteTask(id);
  Future<void> cleanupStuckTasks() => _tasks.cleanupStuckTasks();
  Future<List<double>> getTaskDurations(int modelDbId, int limit) =>
      _tasks.getTaskDurations(modelDbId, limit);

  // Workflow Methods
  Future<List<WorkflowDocument>> getWorkflows() => _workflows.getWorkflows();
  Future<WorkflowDocument?> getWorkflow(String id) => _workflows.getWorkflow(id);
  Future<void> saveWorkflow(WorkflowDocument doc) => _workflows.saveWorkflow(doc);
  Future<void> updateWorkflow(WorkflowDocument doc) => _workflows.updateWorkflow(doc);
  Future<void> updateWorkflowOrder(List<String> orderedIds) =>
      _workflows.updateWorkflowOrder(orderedIds);
  Future<void> deleteWorkflow(String id) => _workflows.deleteWorkflow(id);
  Future<void> saveWorkflowRun(WorkflowRunDocument run) => _workflows.saveWorkflowRun(run);
  Future<WorkflowRunDocument?> getWorkflowRun(String runId) => _workflows.getWorkflowRun(runId);
  Future<List<WorkflowRunDocument>> getWorkflowRuns(String workflowId, {int limit = 20}) =>
      _workflows.getWorkflowRuns(workflowId, limit: limit);
  Future<WorkflowRunDocument?> getLatestWorkflowRun(String workflowId) =>
      _workflows.getLatestWorkflowRun(workflowId);
  Future<void> deleteWorkflowRun(String runId) => _workflows.deleteWorkflowRun(runId);

  // Token Usage Methods
  Future<void> recordTokenUsage(TokenUsage usage) => _usage.recordTokenUsage(usage);
  Future<int> updateSpecBilling(String taskId, UsageSpecBilling billing) =>
      _usage.updateSpecBilling(taskId, billing);
  Future<int> updateReportedCost(String taskId, double cost) =>
      _usage.updateReportedCost(taskId, cost);
  Future<void> clearTokenUsage({String? modelId}) => _usage.clearTokenUsage(modelId: modelId);
  Future<List<TokenUsage>> getTokenUsage({
    List<String>? modelIds,
    DateTime? start,
    DateTime? end,
    int? limit,
    int? offset,
  }) => _usage.getTokenUsage(
    modelIds: modelIds,
    start: start,
    end: end,
    limit: limit,
    offset: offset,
  );

  Future<void> saveUsageCheckpoint(UsageCheckpoint checkpoint) =>
      _usage.saveUsageCheckpoint(checkpoint);
  Future<UsageCheckpoint?> getLatestUsageCheckpoint() => _usage.getLatestUsageCheckpoint();

  // --- MODEL BASED METHODS ---

  // Prompts Methods
  Future<int> addPrompt(Prompt prompt, {List<int>? tagIds}) =>
      _prompts.addPrompt(prompt, tagIds: tagIds);

  /// Writes [prompt] over row [id] — except its place in the list, which
  /// belongs to [updatePromptOrder].
  Future<void> updatePrompt(int id, Prompt prompt, {List<int>? tagIds}) =>
      _prompts.updatePrompt(id, prompt, tagIds: tagIds);
  Future<void> deletePrompt(int id) => _prompts.deletePrompt(id);
  Future<void> deletePrompts(List<int> ids) => _prompts.deletePrompts(ids);
  Future<void> updatePromptsTags(List<int> promptIds, List<int> tagIds) =>
      _prompts.updatePromptsTags(promptIds, tagIds);
  Future<List<Prompt>> getPrompts() => _prompts.getPrompts();
  Future<void> updatePromptOrder(List<int> ids) => _prompts.updatePromptOrder(ids);

  // Prompt History Methods
  Future<List<PromptHistoryEntry>> getPromptHistory(PromptHistoryType type) =>
      _prompts.getPromptHistory(type);
  Future<void> addPromptHistory(PromptHistoryType type, String content) =>
      _prompts.addPromptHistory(type, content);
  Future<void> clearPromptHistory(PromptHistoryType type) => _prompts.clearPromptHistory(type);

  // LLM Models Methods
  Future<int> addModel(LLMModel model) => _models.addModel(model);

  /// Writes [model] over row [id] — except its place in the list and its ETA
  /// estimate, which belong to [updateModelOrder] and [updateModelEstimation].
  Future<void> updateModel(int id, LLMModel model) => _models.updateModel(id, model);
  Future<void> updateModelOrder(List<int> ids) => _models.updateModelOrder(ids);
  Future<void> deleteModel(int id) => _models.deleteModel(id);
  Future<List<LLMModel>> getModels() => _models.getModels();
  Future<LLMModel?> getModel(int id) => _models.getModel(id);
  Future<LLMModel?> getModelByLegacyId(String modelId) => _models.getModelByLegacyId(modelId);
  Future<void> updateModelEstimation(int modelDbId, double mean, double sd, int tasksSinceUpdate) =>
      _models.updateModelEstimation(modelDbId, mean, sd, tasksSinceUpdate);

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

  Future<void> resetAllSettings() async {
    final db = await database;
    await db.transaction((txn) async {
      await clearAllData(txn, includePrompts: true);
    });
  }

  // Downloader Cookies History — see [CookieRepository] for retention.
  Future<void> saveDownloaderCookie(String host, String cookies) => _cookies.save(host, cookies);
  Future<List<Map<String, dynamic>>> getDownloaderCookies() => _cookies.list();

  // Source Directories Methods
  Future<void> addSourceDirectory(String path) async {
    final db = await database;
    await db.insert('source_directories', {
      'path': path,
      'is_selected': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeSourceDirectory(String path) async {
    final db = await database;
    await db.delete('source_directories', where: 'path = ?', whereArgs: [path]);
  }

  /// Re-keys a registered source directory after the folder itself was
  /// renamed or moved. Keeps its selection flag.
  Future<void> renameSourceDirectory(String from, String to) async {
    final db = await database;
    await db.update('source_directories', {'path': to}, where: 'path = ?', whereArgs: [from]);
  }

  Future<void> updateDirectorySelection(String path, bool isSelected) async {
    final db = await database;
    await db.update(
      'source_directories',
      {'is_selected': isSelected ? 1 : 0},
      where: 'path = ?',
      whereArgs: [path],
    );
  }

  Future<List<Map<String, dynamic>>> getSourceDirectories() async {
    final db = await database;
    return db.query('source_directories');
  }

  // Pricing Groups Methods
  Future<int> addPricingGroup(PricingGroup group) => _models.addPricingGroup(group);
  Future<void> updatePricingGroup(int id, PricingGroup group) =>
      _models.updatePricingGroup(id, group);
  Future<void> deletePricingGroup(int id) => _models.deletePricingGroup(id);
  Future<List<PricingGroup>> getPricingGroups() => _models.getPricingGroups();
  Future<PricingGroup?> getPricingGroup(int id) => _models.getPricingGroup(id);
  Future<void> updatePricingGroupOrder(List<int> orderedIds) =>
      _models.updatePricingGroupOrder(orderedIds);

  // LLM Channels Methods
  Future<int> addChannel(LLMChannel channel) => _models.addChannel(channel);
  Future<void> updateChannel(int id, LLMChannel channel) => _models.updateChannel(id, channel);
  Future<void> deleteChannel(int id) => _models.deleteChannel(id);
  Future<List<LLMChannel>> getChannels() => _models.getChannels();
  Future<LLMChannel?> getChannel(int id) => _models.getChannel(id);
  Future<void> updateChannelOrder(List<int> orderedIds) => _models.updateChannelOrder(orderedIds);

  // Prompt Tags Methods
  Future<int> addPromptTag(PromptTag tag) => _prompts.addPromptTag(tag);

  /// Writes [tag] over row [id] — except its place in the list, which
  /// belongs to [updateTagOrder].
  Future<void> updatePromptTag(int id, PromptTag tag) => _prompts.updatePromptTag(id, tag);
  Future<void> deletePromptTag(int id) => _prompts.deletePromptTag(id);
  Future<List<PromptTag>> getPromptTags() => _prompts.getPromptTags();
  Future<void> updateTagOrder(List<int> ids) => _prompts.updateTagOrder(ids);

  // System Prompts Methods
  Future<int> addSystemPrompt(SystemPrompt prompt, {List<int>? tagIds}) =>
      _prompts.addSystemPrompt(prompt, tagIds: tagIds);

  /// Writes [prompt] over row [id] — except its place in the list, which
  /// belongs to [updateSystemPromptOrder].
  Future<void> updateSystemPrompt(int id, SystemPrompt prompt, {List<int>? tagIds}) =>
      _prompts.updateSystemPrompt(id, prompt, tagIds: tagIds);
  Future<void> deleteSystemPrompt(int id) => _prompts.deleteSystemPrompt(id);
  Future<void> deleteSystemPrompts(List<int> ids) => _prompts.deleteSystemPrompts(ids);
  Future<void> updateSystemPromptsTags(List<int> promptIds, List<int> tagIds) =>
      _prompts.updateSystemPromptsTags(promptIds, tagIds);
  Future<List<SystemPrompt>> getSystemPrompts({String? type}) =>
      _prompts.getSystemPrompts(type: type);
  Future<void> updateSystemPromptOrder(List<int> ids) => _prompts.updateSystemPromptOrder(ids);

  // Standalone Prompt Data
  Future<Map<String, dynamic>> getPromptDataRaw() async => promptLibraryExport(
    tags: await getPromptTags(),
    userPrompts: await getPrompts(),
    systemPrompts: await getSystemPrompts(),
  );

  Future<Map<String, dynamic>> getAllDataRaw({
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
  }) async => exportBackup(
    await database,
    dbVersion: dbVersion,
    getPromptDataRaw: getPromptDataRaw,
    includePrompts: includePrompts,
    includeUsage: includeUsage,
    includeDirectories: includeDirectories,
  );

  Future<void> clearAllData(
    DatabaseExecutor txn, {
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
    bool includeWorkflows = true,
  }) => BackupRestore.clearAllData(
    txn,
    includePrompts: includePrompts,
    includeUsage: includeUsage,
    includeDirectories: includeDirectories,
    includeWorkflows: includeWorkflows,
  );

  /// Restore a full backup produced by [getAllDataRaw].
  ///
  /// Throws [BackupFormatException] if [data] is not a full backup this build
  /// can read; the database is left untouched in that case.
  Future<void> restoreBackup(
    Map<String, dynamic> data, {
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
  }) async {
    BackupFormat.validate(data, dbVersion: dbVersion);

    final db = await database;

    await db.transaction((txn) async {
      await restoreBackupInto(
        txn,
        data,
        includePrompts: includePrompts,
        includeUsage: includeUsage,
        includeDirectories: includeDirectories,
      );
    });
  }

  /// Body of [restoreBackup], split out so it can run against any executor.
  ///
  /// Callers are responsible for the surrounding transaction and for validating
  /// [data] first; [restoreBackup] does both.
  @visibleForTesting
  Future<void> restoreBackupInto(
    DatabaseExecutor txn,
    Map<String, dynamic> data, {
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
  }) => BackupRestore(protectCredential).restoreBackupInto(
    txn,
    data,
    includePrompts: includePrompts,
    includeUsage: includeUsage,
    includeDirectories: includeDirectories,
  );

  Future<void> importPromptData(Map<String, dynamic> data, {bool replace = false}) async {
    final db = await database;
    await db.transaction((txn) async {
      await importPromptDataInto(txn, data, replace: replace);
    });
  }

  @visibleForTesting
  Future<void> importPromptDataInto(
    DatabaseExecutor txn,
    Map<String, dynamic> data, {
    bool replace = false,
  }) => PromptRestore.importPromptDataInto(txn, data, replace: replace);
}
