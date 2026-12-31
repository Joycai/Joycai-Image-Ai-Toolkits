import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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
import '../privacy/ai_consent_store.dart';
import '../security/credential_protection.dart';
import 'backup/backup_export.dart';
import 'backup/backup_format.dart';
import 'backup/backup_restore.dart';
import 'backup/prompt_restore.dart';
import 'database_connection.dart';
import 'repositories/cookie_repository.dart';
import 'repositories/model_repository.dart';
import 'repositories/prompt_repository.dart';
import 'repositories/task_repository.dart';
import 'repositories/usage_repository.dart';
import 'repositories/workflow_repository.dart';

export 'backup/backup_format.dart' show BackupFormatError, BackupFormatException;

class DatabaseService implements AiConsentStore, RepositoryContext {
  static final DatabaseService _instance = DatabaseService._internal();
  static const int dbVersion = DatabaseConnection.dbVersion;
  static const secretSettingKeys = BackupFormat.secretSettingKeys;

  final DatabaseConnection _connection;

  factory DatabaseService() => _instance;
  DatabaseService._internal() : _connection = DatabaseConnection.shared;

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
  DatabaseService.forDatabase(Database database, {CredentialProtection? credentialProtection})
    : _connection = DatabaseConnection.forDatabase(
        database,
        credentialProtection: credentialProtection,
      );

  @visibleForTesting
  static set debugOnDatabaseAccess(void Function()? callback) =>
      DatabaseConnection.debugOnDatabaseAccess = callback;

  @visibleForTesting
  static void Function()? get debugOnDatabaseAccess => DatabaseConnection.debugOnDatabaseAccess;

  @override
  Future<Database> get database => _connection.database;
  @override
  Future<String?> get usageJournalDirectory => _connection.usageJournalDirectory;
  @override
  Future<String> protectCredential(String value) => _connection.protectCredential(value);
  @override
  Future<String> revealCredential(String value) => _connection.revealCredential(value);

  void configureCredentialProtection(CredentialProtection protection) =>
      _connection.configureCredentialProtection(protection);
  Future<void> migrateCredentials(Database db) => _connection.migrateCredentials(db);
  Future<String> getDatabasePath() => _connection.getDatabasePath();
  Future<void> syncPresets() => _connection.syncPresets();
  static Future<void> restrictToOwner(String? file, {String? directory}) =>
      DatabaseConnection.restrictToOwner(file, directory: directory);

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
  late final WorkflowRepository _workflows = WorkflowRepository(db: this);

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

  @override
  Future<void> saveSetting(String key, String value) => _connection.saveSetting(key, value);
  @override
  Future<String?> getSetting(String key) => _connection.getSetting(key);
  Future<Map<String, String>> getSettings(Set<String> keys) => _connection.getSettings(keys);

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
