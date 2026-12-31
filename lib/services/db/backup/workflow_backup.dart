import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Workflow graph JSON contains local paths and database-specific model IDs.
abstract final class WorkflowBackup {
  static Future<void> importRows(
    DatabaseExecutor txn,
    List<dynamic> rows,
    Map<int, int> modelIdMap, {
    required bool stripLocalPaths,
  }) async {
    const allowedColumns = {
      'id',
      'name',
      'description',
      'schema_version',
      'graph_json',
      'viewport_json',
      'sort_order',
      'created_at',
      'updated_at',
    };
    for (final raw in rows) {
      if (raw is! Map) continue;
      final transformed = transformRow(
        Map<String, Object?>.from(raw),
        modelIdMap: modelIdMap,
        stripLocalPaths: stripLocalPaths,
      );
      final filtered = <String, Object?>{
        for (final entry in transformed.entries)
          if (allowedColumns.contains(entry.key)) entry.key: entry.value,
      };
      await txn.insert('workflows', filtered, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  static Map<String, Object?> transformRow(
    Map<String, Object?> source, {
    Map<int, int>? modelIdMap,
    bool stripLocalPaths = false,
  }) {
    final row = Map<String, Object?>.from(source);
    final rawGraph = row['graph_json'];
    if (rawGraph is String && rawGraph.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawGraph);
        if (decoded is Map) {
          final graph = Map<String, dynamic>.from(decoded);
          final imageInputIds = <String>{};
          if (graph['nodes'] is List) {
            final nextNodes = <dynamic>[];
            for (final item in graph['nodes'] as List) {
              if (item is! Map) continue;
              final node = Map<String, dynamic>.from(item);
              final typeName = node['type']?.toString();
              final config = node['config'] is Map
                  ? Map<String, dynamic>.from(node['config'] as Map)
                  : <String, dynamic>{};
              if (typeName == 'imageInput') {
                final nodeId = node['id']?.toString();
                if (nodeId != null) imageInputIds.add(nodeId);
                if (stripLocalPaths) config['imagePath'] = '';
              } else if (modelIdMap != null && config.containsKey('modelDbId')) {
                final rawId = config['modelDbId'];
                final oldId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
                final newId = oldId == null ? null : modelIdMap[oldId];
                if (newId != null) {
                  config['modelDbId'] = newId;
                } else {
                  config.remove('modelDbId');
                }
              }
              node['config'] = config;
              nextNodes.add(node);
            }
            graph['nodes'] = nextNodes;
          }
          if (stripLocalPaths && graph['batch'] is Map) {
            final batch = Map<String, dynamic>.from(graph['batch'] as Map);
            if (batch['rows'] is List) {
              batch['rows'] = [
                for (final rawRow in batch['rows'] as List)
                  if (rawRow is Map)
                    {
                      ...Map<String, dynamic>.from(rawRow),
                      if (rawRow['values'] is Map)
                        'values': {
                          for (final entry in (rawRow['values'] as Map).entries)
                            entry.key.toString(): imageInputIds.contains(entry.key.toString())
                                ? ''
                                : entry.value,
                        },
                    },
              ];
            }
            graph['batch'] = batch;
          }
          row['graph_json'] = jsonEncode(graph);
        }
      } catch (_) {}
    }
    return row;
  }
}
