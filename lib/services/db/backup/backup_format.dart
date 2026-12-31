import '../../privacy/ai_consent_store.dart';

/// Why a backup file was rejected before any data was touched.
enum BackupFormatError {
  /// A prompt-library export was passed to the full-backup restore.
  promptsOnly,

  /// The file carries none of the tables a full backup is made of.
  notABackup,

  /// Written by a newer app whose schema this build cannot read.
  newerSchema,
}

/// Thrown by `DatabaseService.restoreBackup` when a file cannot be restored.
///
/// Raised before the restore transaction opens, so the database is untouched.
class BackupFormatException implements Exception {
  BackupFormatException(this.error, {this.fileVersion, this.appVersion});

  final BackupFormatError error;
  final int? fileVersion;
  final int? appVersion;

  @override
  String toString() => 'BackupFormatException(${error.name})';
}

abstract final class BackupFormat {
  /// Settings holding absolute paths from the machine that made the backup.
  /// Excluded when the user opts out of directories.
  static const Set<String> directorySettingKeys = {
    'output_directory',
    'browser_source_directories',
    'browser_active_directories',
    'result_cache_directory',
    'legacy_result_cache_directory',
  };

  /// Credentials and machine-local MCP access grants. Blanked on export, like channel keys and
  /// cookies, and kept from the live database on restore when the file's copy
  /// is blank.
  static const Set<String> secretSettingKeys = {
    'proxy_password',
    AiConsentStore.settingKey,
    'mcp_token',
    'mcp_enabled',
    'mcp_roots',
    'mcp_port',
  };

  /// Table keys that only a full backup carries.
  static const Set<String> _backupTableKeys = {
    'settings',
    'llm_channels',
    'llm_models',
    'fee_groups',
    'downloader_cookies',
    'token_usage',
    'source_directories',
    'workflows',
  };

  /// Reject a file that cannot be restored, before the database is touched.
  static void validate(Map<String, dynamic> data, {required int dbVersion}) {
    if (data['export_type'] == 'prompts_only') {
      throw BackupFormatException(BackupFormatError.promptsOnly);
    }
    if (!_backupTableKeys.any(data.containsKey)) {
      throw BackupFormatException(BackupFormatError.notABackup);
    }
    final fileVersion = data['schema_version'];
    if (fileVersion is int && fileVersion > dbVersion) {
      throw BackupFormatException(
        BackupFormatError.newerSchema,
        fileVersion: fileVersion,
        appVersion: dbVersion,
      );
    }
  }
}
