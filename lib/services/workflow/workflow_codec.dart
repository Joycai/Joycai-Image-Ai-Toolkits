import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../models/llm_model.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';

/// Portable, sanitized JSON export/import for [WorkflowDocument].
///
/// Strips local absolute filesystem paths (`imagePath`) and any credential-like
/// keys so exported JSON files can be shared safely across machines.
class WorkflowCodec {
  const WorkflowCodec._();

  static const String exportType = 'joycai_workflow';
  static const _uuid = Uuid();
  static const Set<String> _secretKeyHints = {'apikey', 'api_key', 'token', 'secret', 'password'};

  static String exportSanitizedJson(WorkflowDocument doc) {
    final sanitizedNodes = <Map<String, dynamic>>[];
    for (final node in doc.nodes) {
      final config = _stripSecrets(node.config);
      if (node.type == WorkflowNodeType.imageInput) {
        final rawPath = config['imagePath']?.toString() ?? '';
        if (rawPath.isNotEmpty) {
          config['imageFilenameHint'] = p.basename(rawPath);
        }
        config['imagePath'] = '';
      }
      // Drop machine-local numeric DB primary keys on export; keep modelIdFallback.
      config.remove('modelDbId');
      sanitizedNodes.add({
        'id': node.id,
        'type': node.type.name,
        'title': node.title,
        'x': node.x,
        'y': node.y,
        'enabled': node.enabled,
        'config': config,
      });
    }
    final nonImageInputIds = <String>{
      for (final node in doc.nodes)
        if (node.type != WorkflowNodeType.imageInput) node.id,
    };
    final payload = {
      'exportType': exportType,
      'schemaVersion': WorkflowDocument.currentSchemaVersion,
      'name': doc.name,
      'description': doc.description,
      'nodes': sanitizedNodes,
      'edges': [for (final edge in doc.edges) edge.toJson()],
      'viewport': doc.viewport.toJson(),
      if (!doc.batchConfig.isEmpty)
        'batch': {
          'variableNodeIds': List<String>.of(doc.batchConfig.variableNodeIds),
          'skipPauseForReview': doc.batchConfig.skipPauseForReview,
          'rows': [
            for (final row in doc.batchConfig.rows)
              {
                'id': row.id,
                'label': row.label,
                'enabled': row.enabled,
                'values': _stripSecrets({
                  for (final entry in row.values.entries)
                    if (nonImageInputIds.contains(entry.key)) entry.key: entry.value,
                }),
              },
          ],
        },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static WorkflowDocument importSanitizedJson(String rawJson, {List<LLMModel> models = const []}) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('Workflow JSON must be an object.');
    }
    final map = Map<String, dynamic>.from(decoded);
    final rawVersion = map['schemaVersion'];
    if (rawVersion != null && rawVersion is! num) {
      throw const FormatException('Workflow "schemaVersion" must be a number.');
    }
    final version = rawVersion == null ? 1 : (rawVersion as num).toInt();
    if (version < 1) {
      throw FormatException('Workflow schema v$version is invalid.');
    }
    if (version > WorkflowDocument.currentSchemaVersion) {
      throw FormatException(
        'Workflow schema v$version is newer than supported v${WorkflowDocument.currentSchemaVersion}.',
      );
    }
    final rawNodes = map['nodes'];
    if (rawNodes is! List) {
      throw const FormatException('Workflow JSON is missing "nodes".');
    }
    final validTypes = {for (final t in WorkflowNodeType.values) t.name};
    final seenNodeIds = <String>{};
    final nonImageInputIds = <String>{};
    final sanitizedNodes = <Map<String, dynamic>>[];
    for (final item in rawNodes) {
      if (item is! Map) {
        throw const FormatException('Workflow node entry must be an object.');
      }
      final nodeId = item['id']?.toString().trim() ?? '';
      if (nodeId.isEmpty) {
        throw const FormatException('Workflow node is missing a valid "id".');
      }
      if (!seenNodeIds.add(nodeId)) {
        throw FormatException('Duplicate workflow node id "$nodeId".');
      }
      final typeName = item['type']?.toString() ?? '';
      if (!validTypes.contains(typeName)) {
        throw FormatException('Unknown workflow node type "$typeName".');
      }
      final x = item['x'];
      final y = item['y'];
      if ((x != null && x is! num) || (y != null && y is! num)) {
        throw FormatException('Workflow node "$nodeId" coordinates must be numbers.');
      }
      if (typeName != WorkflowNodeType.imageInput.name) {
        nonImageInputIds.add(nodeId);
      }
      sanitizedNodes.add({...Map<String, dynamic>.from(item), 'id': nodeId});
    }
    final rawEdges = map['edges'];
    final sanitizedEdges = <Map<String, dynamic>>[];
    if (rawEdges is List) {
      final seenEdgeIds = <String>{};
      for (final item in rawEdges) {
        if (item is! Map) {
          throw const FormatException('Workflow edge entry must be an object.');
        }
        final edgeId = item['id']?.toString().trim() ?? '';
        if (edgeId.isEmpty) {
          throw const FormatException('Workflow edge is missing a valid "id".');
        }
        if (!seenEdgeIds.add(edgeId)) {
          throw FormatException('Duplicate workflow edge id "$edgeId".');
        }
        final order = item['order'];
        if (order != null && order is! num) {
          throw FormatException('Workflow edge "$edgeId" order must be a number.');
        }
        final sourceNodeId = item['sourceNodeId']?.toString().trim();
        final targetNodeId = item['targetNodeId']?.toString().trim();
        sanitizedEdges.add({
          ...Map<String, dynamic>.from(item),
          'id': edgeId,
          'sourceNodeId': ?sourceNodeId,
          'targetNodeId': ?targetNodeId,
        });
      }
    }

    final sanitizedMap = <String, dynamic>{
      ...map,
      'nodes': sanitizedNodes,
      if (rawEdges is List) 'edges': sanitizedEdges,
    };
    if (map['batch'] is Map) {
      final rawBatch = Map<String, dynamic>.from(map['batch'] as Map);
      final rawVarIds = rawBatch['variableNodeIds'];
      if (rawVarIds is List) {
        rawBatch['variableNodeIds'] = [
          for (final id in rawVarIds)
            if (id != null && id.toString().trim().isNotEmpty) id.toString().trim(),
        ];
      }
      final rawRows = rawBatch['rows'];
      if (rawRows is List) {
        rawBatch['rows'] = [
          for (final item in rawRows)
            if (item is Map)
              {
                ...Map<String, dynamic>.from(item),
                'values': item['values'] is Map
                    ? _stripSecrets({
                        for (final entry in (item['values'] as Map).entries)
                          if (nonImageInputIds.contains(entry.key.toString().trim()))
                            entry.key.toString().trim(): entry.value,
                      })
                    : <String, dynamic>{},
              },
        ];
      }
      sanitizedMap['batch'] = rawBatch;
    }

    final doc = WorkflowDocument.fromJson({
      ...sanitizedMap,
      'id': _uuid.v4(),
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });

    final resolvedNodes = [for (final node in doc.nodes) _resolveImportedNode(node, models)];
    return doc.copyWith(nodes: resolvedNodes);
  }

  static WorkflowNode _resolveImportedNode(WorkflowNode node, List<LLMModel> models) {
    final cleaned = _stripSecrets(node.config);
    if (node.type == WorkflowNodeType.imageInput) {
      cleaned['imagePath'] = '';
    }
    if (node.type == WorkflowNodeType.llmPrompt ||
        node.type == WorkflowNodeType.imageGenerate ||
        node.type == WorkflowNodeType.imageProcess) {
      cleaned.remove('modelDbId');
      final fallback = node.modelIdFallback;
      if (fallback.isNotEmpty) {
        final match = models.cast<LLMModel?>().firstWhere(
          (m) => m?.modelId == fallback,
          orElse: () => null,
        );
        if (match?.id != null) {
          cleaned['modelDbId'] = match!.id;
        }
      }
    }
    return node.copyWith(config: cleaned);
  }

  static dynamic _stripSecretsValue(dynamic value) {
    if (value is Map) {
      return _stripSecrets({for (final sub in value.entries) sub.key.toString(): sub.value});
    }
    if (value is List) {
      return [for (final item in value) _stripSecretsValue(item)];
    }
    return value;
  }

  static Map<String, dynamic> _stripSecrets(Map<String, dynamic> source) {
    final out = <String, dynamic>{};
    for (final entry in source.entries) {
      final lower = entry.key.toLowerCase();
      if (_secretKeyHints.any(lower.contains)) continue;
      out[entry.key] = _stripSecretsValue(entry.value);
    }
    return out;
  }
}
