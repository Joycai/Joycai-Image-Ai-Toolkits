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
        'config': config,
      });
    }
    final imageInputIds = <String>{
      for (final node in doc.nodes)
        if (node.type == WorkflowNodeType.imageInput) node.id,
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
                    entry.key: imageInputIds.contains(entry.key) ? '' : entry.value,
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
    final version = (map['schemaVersion'] as num?)?.toInt() ?? 1;
    if (version > WorkflowDocument.currentSchemaVersion) {
      throw FormatException(
        'Workflow schema v$version is newer than supported v${WorkflowDocument.currentSchemaVersion}.',
      );
    }
    final rawNodes = map['nodes'];
    if (rawNodes is! List) {
      throw const FormatException('Workflow JSON is missing "nodes".');
    }

    final doc = WorkflowDocument.fromJson({
      ...map,
      'id': _uuid.v4(),
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });

    final resolvedNodes = [for (final node in doc.nodes) _resolveImportedNode(node, models)];
    return doc.copyWith(nodes: resolvedNodes);
  }

  static WorkflowNode _resolveImportedNode(WorkflowNode node, List<LLMModel> models) {
    final cleaned = _stripSecrets(node.config);
    if (node.type == WorkflowNodeType.llmPrompt ||
        node.type == WorkflowNodeType.imageGenerate ||
        node.type == WorkflowNodeType.imageProcess) {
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

  static Map<String, dynamic> _stripSecrets(Map<String, dynamic> source) {
    final out = <String, dynamic>{};
    for (final entry in source.entries) {
      final lower = entry.key.toLowerCase();
      if (_secretKeyHints.any(lower.contains)) continue;
      final value = entry.value;
      if (value is Map) {
        out[entry.key] = _stripSecrets({
          for (final sub in value.entries) sub.key.toString(): sub.value,
        });
      } else if (value is List) {
        out[entry.key] = List<dynamic>.of(value);
      } else {
        out[entry.key] = value;
      }
    }
    return out;
  }
}
