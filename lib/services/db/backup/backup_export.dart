import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../llm/channel_upload_config.dart';
import 'backup_format.dart';
import 'workflow_backup.dart';

/// Exports only portable data. Credentials are redacted before serialization.
Future<Map<String, dynamic>> exportBackup(
  DatabaseExecutor db, {
  required int dbVersion,
  required Future<Map<String, dynamic>> Function() getPromptDataRaw,
  bool includePrompts = true,
  bool includeUsage = true,
  bool includeDirectories = true,
}) async {
  // Filter settings if directories are excluded
  final settingsRows = await db.query('settings');
  var filteredSettings = [
    for (final row in settingsRows)
      BackupFormat.secretSettingKeys.contains(row['key'])
          ? (Map<String, Object?>.from(row)..['value'] = '') // Redact on export
          : row,
  ];
  if (!includeDirectories) {
    filteredSettings = filteredSettings
        .where((row) => !BackupFormat.directorySettingKeys.contains(row['key']))
        .toList();
  }

  final channels = await db.query('llm_channels');
  final sanitizedChannels = channels.map((row) {
    final map = Map<String, dynamic>.from(row);
    if (map.containsKey('api_key')) {
      map['api_key'] = ''; // Redact key on backup export
      map['routes'] = ChannelUploadConfig.mapDocumentKey(map['routes'] as String?, (_) => '');
    }
    return map;
  }).toList();

  final cookies = await db.query('downloader_cookies');
  final sanitizedCookies = cookies.map((row) {
    final map = Map<String, dynamic>.from(row);
    if (map.containsKey('cookies')) {
      map['cookies'] = ''; // Redact cookies on backup export
    }
    return map;
  }).toList();

  final workflows = await db.query('workflows', orderBy: 'sort_order ASC, updated_at DESC');
  final sanitizedWorkflows = includeDirectories
      ? workflows
      : [for (final row in workflows) WorkflowBackup.transformRow(row, stripLocalPaths: true)];

  final Map<String, dynamic> data = {
    'export_type': 'full_backup',
    'schema_version': dbVersion,
    'settings': filteredSettings,
    'llm_channels': sanitizedChannels,
    'llm_models': await db.query('llm_models'),
    'fee_groups': await db.query('fee_groups'),
    'downloader_cookies': sanitizedCookies,
    'workflows': sanitizedWorkflows,
  };

  if (includeUsage) {
    data['token_usage'] = await db.query('token_usage');
    data['usage_checkpoints'] = await db.query('usage_checkpoints');
  }

  if (includeDirectories) {
    data['source_directories'] = await db.query('source_directories');
  }

  if (includePrompts) {
    data.addAll(await getPromptDataRaw());
  }

  return data;
}
