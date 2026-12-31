import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Imports prompt-only libraries and full backups with their distinct tag rules.
abstract final class PromptRestore {
  static Future<void> restore(DatabaseExecutor txn, Map<String, dynamic> data) async {
    final tagIdMap = await _importPromptTags(txn, data['prompt_tags'] ?? data['tags']);
    await _importPrompts(txn, data['prompts'] ?? data['user_prompts'], tagIdMap);
    await _importSystemPrompts(txn, data['system_prompts'], tagIdMap);
  }

  /// Body of `DatabaseService.importPromptData`, split out so it can run against any executor.
  ///
  /// Every row is filtered to the columns this database has before it is
  /// inserted. A prompt-library file carries no `schema_version` — unlike a
  /// full backup, which `BackupFormat.validate` turns away when it is from a later
  /// build — so a file written after a column was added arrives here with a key
  /// this build has never heard of. `insert` names its columns, so that one key
  /// fails the statement, and the failure is inside this transaction: the tags
  /// and the prompts that came with it go down with it. Dropping the key gets
  /// the rest of the library in. What the key said is lost, which is the honest
  /// outcome when there is nowhere here to put it.
  static Future<void> importPromptDataInto(
    DatabaseExecutor txn,
    Map<String, dynamic> data, {
    bool replace = false,
  }) async {
    final tagColumns = await _columnsOf(txn, 'prompt_tags');
    final promptColumns = await _columnsOf(txn, 'prompts');
    final systemPromptColumns = await _columnsOf(txn, 'system_prompts');

    if (replace) {
      // `prompts.tag_id` references `prompt_tags`, so prompts must go first.
      await txn.delete('prompts');
      await txn.delete('prompt_tag_refs');
      await txn.delete('system_prompts');
      await txn.delete('prompt_tags');
    }

    // Import Tags first to get new IDs
    final Map<int, int> tagIdMap = {};
    if (data['tags'] != null) {
      for (final t in data['tags']) {
        final oldId = t['id'] as int;
        final Map<String, dynamic> row = Map.from(t)..remove('id');
        // Check if tag exists by name
        final existing = await txn.query(
          'prompt_tags',
          where: 'name = ?',
          whereArgs: [row['name']],
        );
        if (existing.isNotEmpty) {
          tagIdMap[oldId] = existing.first['id'] as int;
        } else {
          final newId = await txn.insert('prompt_tags', _knownColumnsOnly(row, tagColumns));
          tagIdMap[oldId] = newId;
        }
      }
    }

    // Import User Prompts
    if (data['user_prompts'] != null) {
      for (final p in data['user_prompts']) {
        final Map<String, dynamic> row = Map.from(p)..remove('id');
        final List<dynamic>? tags = row['tags'];
        final originalTagId = row['tag_id'] as int?;
        row.remove('tags');
        row.remove('tag_name');
        row.remove('tag_color');
        row.remove('tag_is_system');
        // Legacy column with a live foreign key: remap onto this database's
        // tags, dropping the link when the tag did not come across.
        row['tag_id'] = originalTagId == null ? null : tagIdMap[originalTagId];

        final newPromptId = await txn.insert('prompts', _knownColumnsOnly(row, promptColumns));
        if (tags != null) {
          for (final t in tags) {
            final oldTagId = t['id'] as int;
            final newTagId = tagIdMap[oldTagId];
            if (newTagId != null) {
              await txn.insert('prompt_tag_refs', {'prompt_id': newPromptId, 'tag_id': newTagId});
            }
          }
        }
      }
    }

    // Import System Prompts
    if (data['system_prompts'] != null) {
      for (final p in data['system_prompts']) {
        final Map<String, dynamic> row = _systemPromptRow(p);
        final List<dynamic>? tags = row['tags'];
        row.remove('tags');

        final existing = await txn.query(
          'system_prompts',
          where: 'title = ? AND type = ?',
          whereArgs: [row['title'], row['type']],
        );
        if (existing.isNotEmpty) {
          if (!replace) continue;
          // Delete existing prompt and its tag refs when replacing
          final existingId = existing.first['id'] as int;
          await txn.delete(
            'system_prompt_tag_refs',
            where: 'prompt_id = ?',
            whereArgs: [existingId],
          );
          await txn.delete('system_prompts', where: 'id = ?', whereArgs: [existingId]);
        }

        final newPromptId = await txn.insert(
          'system_prompts',
          _knownColumnsOnly(row, systemPromptColumns),
        );
        if (tags != null) {
          for (final t in tags) {
            final oldTagId = t['id'] as int;
            final newTagId = tagIdMap[oldTagId];
            if (newTagId != null) {
              await txn.insert('system_prompt_tag_refs', {
                'prompt_id': newPromptId,
                'tag_id': newTagId,
              });
            }
          }
        }
      }
    }
  }

  static Future<Map<int, int>> _importPromptTags(DatabaseExecutor txn, List<dynamic>? rows) async {
    final Map<int, int> idMap = {};
    if (rows == null) return idMap;
    for (final t in rows) {
      final oldId = t['id'] as int;
      final Map<String, dynamic> row = Map.from(t)..remove('id');
      try {
        final newId = await txn.insert('prompt_tags', row);
        idMap[oldId] = newId;
      } catch (e) {
        final existing = await txn.query(
          'prompt_tags',
          where: 'name = ?',
          whereArgs: [row['name']],
        );
        if (existing.isNotEmpty) {
          idMap[oldId] = existing.first['id'] as int;
        }
      }
    }
    return idMap;
  }

  static Future<void> _importPrompts(
    DatabaseExecutor txn,
    List<dynamic>? rows,
    Map<int, int> tagIdMap,
  ) async {
    if (rows == null) return;
    for (final p in rows) {
      final Map<String, dynamic> row = Map.from(p)..remove('id');
      final originalTagId = row['tag_id'] as int?;

      final List<dynamic>? tagsFromData = row['tags'];
      row.remove('tags');
      row.remove('tag_name');
      row.remove('tag_color');
      row.remove('tag_is_system');

      // `tag_id` is a legacy column with a live foreign key. The exporter's tag
      // ids are meaningless here, so remap them; an unknown tag becomes null
      // rather than a dangling reference that would abort the restore.
      if (originalTagId != null) {
        row['tag_id'] = tagIdMap[originalTagId];
      }

      final newPromptId = await txn.insert('prompts', row);

      if (tagsFromData != null) {
        for (final t in tagsFromData) {
          final oldTagId = t['id'] as int;
          final newTagId = tagIdMap[oldTagId];
          if (newTagId != null) {
            await txn.insert('prompt_tag_refs', {'prompt_id': newPromptId, 'tag_id': newTagId});
          }
        }
      } else if (originalTagId != null) {
        final newTagId = tagIdMap[originalTagId];
        if (newTagId != null) {
          await txn.insert('prompt_tag_refs', {'prompt_id': newPromptId, 'tag_id': newTagId});
        }
      }
    }
  }

  /// The columns [table] actually has in this database.
  static Future<Set<String>> _columnsOf(DatabaseExecutor txn, String table) async {
    final info = await txn.rawQuery('PRAGMA table_info($table)');
    return {for (final column in info) column['name'] as String};
  }

  /// [row] reduced to the keys [columns] names — see [importPromptDataInto].
  static Map<String, dynamic> _knownColumnsOnly(Map<String, dynamic> row, Set<String> columns) {
    return {
      for (final entry in row.entries)
        if (columns.contains(entry.key)) entry.key: entry.value,
    };
  }

  /// A `system_prompts` row out of an import file, ready to insert. A null
  /// `output_kind` is dropped so the column's default stands in for it: the
  /// column is NOT NULL, and one such row would roll the whole import back.
  static Map<String, dynamic> _systemPromptRow(dynamic source) {
    final Map<String, dynamic> row = Map.from(source as Map)..remove('id');
    if (row['output_kind'] == null) row.remove('output_kind');
    return row;
  }

  static Future<void> _importSystemPrompts(
    DatabaseExecutor txn,
    List<dynamic>? rows,
    Map<int, int> tagIdMap,
  ) async {
    if (rows == null) return;
    for (final p in rows) {
      final Map<String, dynamic> row = _systemPromptRow(p);
      final List<dynamic>? tagsFromData = row['tags'];
      row.remove('tags');

      final newPromptId = await txn.insert('system_prompts', row);

      if (tagsFromData != null) {
        for (final t in tagsFromData) {
          final oldTagId = t['id'] as int;
          final newTagId = tagIdMap[oldTagId];
          if (newTagId != null) {
            await txn.insert('system_prompt_tag_refs', {
              'prompt_id': newPromptId,
              'tag_id': newTagId,
            });
          }
        }
      }
    }
  }
}
