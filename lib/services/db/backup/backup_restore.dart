import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../privacy/ai_consent_store.dart';
import '../../security/credential_protection.dart';
import '../settings_query.dart';
import 'backup_format.dart';
import 'catalogue_restore.dart';
import 'prompt_restore.dart';
import 'workflow_backup.dart';

/// Restores into an existing transaction without opening another connection.
class BackupRestore {
  const BackupRestore(this.protectCredential);
  final Future<String> Function(String) protectCredential;

  static Future<void> clearAllData(
    DatabaseExecutor txn, {
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
    bool includeWorkflows = true,
  }) async {
    await txn.delete('settings');

    // llm_models references both llm_channels and fee_groups without a cascade,
    // so children must go first or `PRAGMA foreign_keys = ON` aborts the delete.
    await txn.delete('llm_models');
    await txn.delete('llm_channels');
    await txn.delete('fee_groups');
    if (includeWorkflows) {
      await txn.delete('workflows');
    }

    // `tasks` and `downloader_cookies` are deliberately kept. Both are local
    // data no backup carries -- task history is never exported, and cookies are
    // redacted on export -- so clearing them destroys what no restore replaces.

    if (includeUsage) {
      await txn.delete('token_usage');
      await txn.delete('usage_checkpoints');
    }

    if (includeDirectories) {
      await txn.delete('source_directories');
    }

    if (includePrompts) {
      await txn.delete('prompts');
      await txn.delete('system_prompts');
      await txn.delete('prompt_tag_refs');
      await txn.delete('system_prompt_tag_refs');
      await txn.delete('prompt_tags');
    }
  }

  Future<void> restoreBackupInto(
    DatabaseExecutor txn,
    Map<String, dynamic> data, {
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
  }) async {
    // API keys are redacted on export, so carry the live ones across the wipe
    // rather than overwriting working keys with the blanks from the file.
    final catalogue = CatalogueRestore(protectCredential);
    final preservedKeys = await catalogue.collectChannelKeys(txn);
    final preservedSecrets = {
      for (final row in await querySettings(txn, BackupFormat.secretSettingKeys))
        if ((row['value'] as String? ?? '').isNotEmpty)
          row['key'] as String: row['value'] as String,
    };
    // Leaving directories out means the file's paths are not applied, so the
    // ones this machine has must survive the wipe: `clearAllData` empties the
    // whole settings table, and the file's rows are filtered below. The
    // `source_directories` table already gets this treatment by being cleared
    // only when directories are included.
    final preservedDirectories = includeDirectories
        ? const <Map<String, Object?>>[]
        : await querySettings(txn, BackupFormat.directorySettingKeys);

    await clearAllData(
      txn,
      includePrompts: includePrompts,
      includeUsage: includeUsage,
      includeDirectories: includeDirectories,
      includeWorkflows: data['workflows'] is List,
    );

    final modelIdMap = await catalogue.restore(txn, data, preservedKeys);

    if (data['downloader_cookies'] != null) {
      await _importCookies(txn, data['downloader_cookies']);
    }

    if (includeUsage && data['token_usage'] != null) {
      await _importTokenUsage(txn, data['token_usage'], modelIdMap);
    }

    if (includeUsage && data['usage_checkpoints'] != null) {
      final checkpoints = (data['usage_checkpoints'] as List<dynamic>).map((row) {
        return Map<String, dynamic>.from(row)..remove('id');
      }).toList();
      await _importSimpleTable(txn, 'usage_checkpoints', checkpoints);
    }

    if (includePrompts) {
      await PromptRestore.restore(txn, data);
    }

    if (data['settings'] != null) {
      final List<dynamic> settingsRows = data['settings'];
      var filteredSettings = settingsRows
          .where(
            (row) => !{
              'mcp_token',
              'mcp_enabled',
              'mcp_roots',
              'mcp_port',
              AiConsentStore.settingKey,
            }.contains(row['key']),
          )
          .toList();
      if (!includeDirectories) {
        filteredSettings = filteredSettings
            .where((row) => !BackupFormat.directorySettingKeys.contains(row['key']))
            .toList();
      }
      final protectedSettings = <Map<String, dynamic>>[];
      for (final source in filteredSettings) {
        final row = Map<String, dynamic>.from(source);
        if (CredentialProtection.settingKeys.contains(row['key'])) {
          final value = row['value'] as String? ?? '';
          // Envelopes are device-local, never an interchange format.
          if (CredentialProtection.isEnvelope(value)) {
            throw const CredentialProtectionException();
          }
          row['value'] = await protectCredential(value);
        }
        protectedSettings.add(row);
      }
      await _importSimpleTable(txn, 'settings', protectedSettings);
    }
    // A redacted credential in the file does not blank the one this machine
    // has — the same rule as the channel keys above.
    for (final entry in preservedSecrets.entries) {
      final current = await txn.query('settings', where: 'key = ?', whereArgs: [entry.key]);
      if (current.isNotEmpty && (current.first['value'] as String? ?? '').isNotEmpty) continue;
      await txn.insert('settings', {
        'key': entry.key,
        'value': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final row in preservedDirectories) {
      await txn.insert('settings', {
        'key': row['key'],
        'value': row['value'],
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    if (includeDirectories && data['source_directories'] != null) {
      await _importSimpleTable(txn, 'source_directories', data['source_directories']);
    }

    if (data['workflows'] is List) {
      await WorkflowBackup.importRows(
        txn,
        data['workflows'] as List,
        modelIdMap,
        stripLocalPaths: !includeDirectories,
      );
    }
  }

  Future<void> _importTokenUsage(
    DatabaseExecutor txn,
    List<dynamic>? rows,
    Map<int, int> modelIdMap,
  ) async {
    if (rows == null || rows.isEmpty) return;
    final batch = txn.batch();
    for (final row in rows) {
      final Map<String, dynamic> map = Map.from(row)..remove('id');
      if (map['model_pk'] != null) {
        map['model_pk'] = modelIdMap[map['model_pk']];
      }
      batch.insert('token_usage', map);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _importSimpleTable(DatabaseExecutor txn, String table, List<dynamic>? rows) async {
    if (rows == null || rows.isEmpty) return;
    final batch = txn.batch();
    for (final row in rows) {
      batch.insert(table, row as Map<String, dynamic>);
    }
    await batch.commit(noResult: true);
  }

  /// Merge cookies from a backup, keeping existing ones where the file is
  /// redacted. `host` is a natural key, so rows are upserted rather than wiped.
  Future<void> _importCookies(DatabaseExecutor txn, List<dynamic>? rows) async {
    if (rows == null || rows.isEmpty) return;
    final batch = txn.batch();
    for (final r in rows) {
      final Map<String, dynamic> row = Map<String, dynamic>.from(r as Map);
      if ((row['cookies'] as String? ?? '').isEmpty) continue;
      batch.insert('downloader_cookies', row, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
