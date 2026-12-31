import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../llm/channel_routes.dart';
import '../../llm/channel_upload_config.dart';
import '../../security/credential_protection.dart';

/// Rebuilds foreign keys in dependency order within the caller's transaction.
class CatalogueRestore {
  const CatalogueRestore(this.protectCredential);
  final Future<String> Function(String) protectCredential;

  Future<Map<int, int>> restore(
    DatabaseExecutor txn,
    Map<String, dynamic> data,
    Map<String, String> preservedKeys,
  ) async {
    // Fee groups before channels: a channel's default group is a group id,
    // renumbered on the way in like the models' own.
    final pricingGroupIdMap = await _importPricingGroups(txn, data['fee_groups']);
    final channelIdMap = await _importChannels(
      txn,
      data['llm_channels'],
      preservedKeys,
      pricingGroupIdMap,
    );
    return _importModels(txn, data['llm_models'], channelIdMap, pricingGroupIdMap);
  }

  /// Identity of a channel across a wipe, since primary keys are reassigned.
  ///
  /// NUL-separated, as an escape rather than a literal byte: the literal made
  /// every text tool treat this file as binary.
  ///
  /// The type and endpoint are read *normalized* — the primary route's vendor
  /// and address — so a row written before routes and the same channel
  /// written after (whose flat endpoint may have been canonicalized on save)
  /// still recognize each other.
  String _channelIdentity(Map<String, dynamic> row) {
    final routes = ChannelRoutes.resolve(
      row['type'] as String? ?? '',
      row['endpoint'] as String? ?? '',
      row['routes'] as String?,
    );
    return '${routes.primaryVendorId}\u0000${routes.primaryAddress}'
        '\u0000${row['display_name']}';
  }

  /// Snapshot the API keys currently in the database, keyed by channel identity.
  Future<Map<String, String>> collectChannelKeys(DatabaseExecutor txn) async {
    final rows = await txn.query(
      'llm_channels',
      columns: ['display_name', 'endpoint', 'type', 'api_key', 'routes'],
    );
    final Map<String, String> keys = {};
    for (final row in rows) {
      final apiKey = row['api_key'] as String? ?? '';
      final uploadKey = ChannelUploadConfig.documentKey(row['routes'] as String?);
      keys['${_channelIdentity(row)}\u0000mediaUpload'] = uploadKey;
      if (apiKey.isEmpty) continue;
      keys[_channelIdentity(row)] = apiKey;
    }
    return keys;
  }

  Future<Map<int, int>> _importChannels(
    DatabaseExecutor txn,
    List<dynamic>? rows,
    Map<String, String> preservedKeys,
    Map<int, int> pricingGroupIdMap,
  ) async {
    final Map<int, int> idMap = {};
    if (rows == null) return idMap;
    for (final c in rows) {
      final oldId = c['id'] as int;
      final Map<String, dynamic> row = Map.from(c)..remove('id');
      // Redacted export: fall back to the key this machine already had.
      if ((row['api_key'] as String? ?? '').isEmpty) {
        row['api_key'] = preservedKeys[_channelIdentity(row)] ?? '';
      } else {
        final value = row['api_key'] as String;
        if (CredentialProtection.isEnvelope(value)) {
          throw const CredentialProtectionException();
        }
        row['api_key'] = await protectCredential(value);
      }
      final uploadKey = ChannelUploadConfig.documentKey(row['routes'] as String?);
      if (CredentialProtection.isEnvelope(uploadKey)) throw const CredentialProtectionException();
      final protectedUpload = uploadKey.isEmpty
          ? (preservedKeys['${_channelIdentity(row)}\u0000mediaUpload'] ?? '')
          : await protectCredential(uploadKey);
      // Empty backup placeholders are restored only into an existing upload section.
      final rawRoutes = row['routes'] as String?;
      if (rawRoutes != null && protectedUpload.isNotEmpty) {
        final document = jsonDecode(rawRoutes);
        if (document is Map && document['mediaUpload'] is Map) {
          (document['mediaUpload'] as Map)['apiKey'] = protectedUpload;
          row['routes'] = jsonEncode(document);
        }
      }
      // A group the file does not carry is no default, not a dangling id.
      if (row['default_fee_group_id'] != null) {
        row['default_fee_group_id'] = pricingGroupIdMap[row['default_fee_group_id']];
      }
      final newId = await txn.insert('llm_channels', row);
      idMap[oldId] = newId;
    }
    return idMap;
  }

  Future<Map<int, int>> _importPricingGroups(DatabaseExecutor txn, List<dynamic>? rows) async {
    final Map<int, int> idMap = {};
    if (rows == null) return idMap;
    for (final g in rows) {
      final oldId = g['id'] as int;
      final Map<String, dynamic> row = Map.from(g)..remove('id');
      final newId = await txn.insert('fee_groups', row);
      idMap[oldId] = newId;
    }
    return idMap;
  }

  Future<Map<int, int>> _importModels(
    DatabaseExecutor txn,
    List<dynamic>? rows,
    Map<int, int> channelIdMap,
    Map<int, int> pricingGroupIdMap,
  ) async {
    final Map<int, int> idMap = {};
    if (rows == null) return idMap;
    for (final m in rows) {
      final oldId = m['id'] as int;
      final Map<String, dynamic> row = Map.from(m)..remove('id');
      // Pre-v32 backups carry the dropped llm_models.type column.
      row.remove('type');
      if (row['channel_id'] != null) row['channel_id'] = channelIdMap[row['channel_id']];
      if (row['fee_group_id'] != null) row['fee_group_id'] = pricingGroupIdMap[row['fee_group_id']];
      final newId = await txn.insert('llm_models', row);
      idMap[oldId] = newId;
    }
    return idMap;
  }
}
