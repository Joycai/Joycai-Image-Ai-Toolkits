import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import '../../models/workflow/workflow_graph.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../../models/workflow/workflow_run.dart';
import '../llm/model_routes.dart';
import 'workflow_validator.dart';

/// Deterministic SHA-256 input signatures for cache reuse and dirty propagation.
class WorkflowSignature {
  const WorkflowSignature._();

  /// Computes a stable content fingerprint for a local image file without
  /// holding the whole image in memory.
  static String fileFingerprint(String path) {
    if (path.isEmpty) return '';
    try {
      final file = File(path);
      if (!file.existsSync()) return 'missing:$path';
      final stat = file.statSync();
      return sha256
          .convert(utf8.encode('$path|${stat.size}|${stat.modified.millisecondsSinceEpoch}'))
          .toString();
    } on FileSystemException {
      return 'missing:$path';
    }
  }

  /// Canonical JSON encoding with sorted map keys so map insertion order never
  /// invalidates a cached node.
  static String _canonicalJson(dynamic value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return '{${keys.map((k) => '${jsonEncode(k)}:${_canonicalJson(value[k])}').join(',')}}';
    }
    if (value is List) {
      return '[${value.map(_canonicalJson).join(',')}]';
    }
    return jsonEncode(value);
  }

  /// Computes the deterministic `inputSignature` for [node].
  ///
  /// Excludes purely visual metadata (`x`, `y`, `title`).
  static String computeNodeSignature({
    required WorkflowDocument workflow,
    required WorkflowNode node,
    required Map<String, String> upstreamHashesByNodeId,
    String? modelFingerprint,
    Map<String, String> fileFingerprints = const {},
  }) {
    final incoming = workflow.incomingEdges(node.id)
      ..sort((a, b) {
        final byPort = a.targetPortId.compareTo(b.targetPortId);
        if (byPort != 0) return byPort;
        return a.order.compareTo(b.order);
      });

    final sanitizedConfig = Map<String, dynamic>.of(node.config);
    // Unlocked `manualPromptOverride` is ignored at execution time; omit it so
    // it never causes spurious dirty flags or cache misses.
    if (node.type == WorkflowNodeType.llmPrompt && !node.lockOverride) {
      sanitizedConfig.remove('manualPromptOverride');
    }
    final imagePath = node.imagePath.trim();
    if (node.type == WorkflowNodeType.imageInput && imagePath.isNotEmpty) {
      sanitizedConfig['_fileFingerprint'] =
          fileFingerprints[imagePath] ?? fileFingerprint(imagePath);
    }

    final payload = {
      'schemaVersion': WorkflowDocument.currentSchemaVersion,
      'type': node.type.name,
      'enabled': node.enabled,
      'config': sanitizedConfig,
      'model': ?modelFingerprint,
      'inputs': [
        for (final edge in incoming)
          {
            'targetPort': edge.targetPortId,
            'order': edge.order,
            'sourceNode': edge.sourceNodeId,
            'sourcePort': edge.sourcePortId,
            'hash': upstreamHashesByNodeId[edge.sourceNodeId] ?? '',
          },
      ],
    };
    return sha256.convert(utf8.encode(_canonicalJson(payload))).toString();
  }

  /// Computes deterministic model/channel/protocol fingerprints for every
  /// model-backed node in [workflow] using the same `modelDbId` →
  /// `modelIdFallback` resolution as validation and execution.
  static Map<String, String> computeModelFingerprints({
    required WorkflowDocument workflow,
    required List<LLMModel> models,
    required List<LLMChannel> channels,
  }) {
    final fingerprints = <String, String>{};
    for (final node in workflow.nodes) {
      if (node.type != WorkflowNodeType.llmPrompt &&
          node.type != WorkflowNodeType.imageGenerate &&
          node.type != WorkflowNodeType.imageProcess) {
        continue;
      }
      final model = _resolveModel(node, models);
      if (model == null) continue;
      final channel = channels.cast<LLMChannel?>().firstWhere(
        (c) => c?.id == model.channelId,
        orElse: () => null,
      );
      final routed = channel == null ? null : RoutedChannel.forModel(channel, model);
      fingerprints[node.id] = '${model.id}:${model.modelId}:${channel?.id}:${routed?.wireProtocol}';
    }
    return fingerprints;
  }

  static LLMModel? _resolveModel(WorkflowNode node, List<LLMModel> models) {
    if (node.modelDbId != null) {
      for (final m in models) {
        if (m.id == node.modelDbId) return m;
      }
    }
    if (node.modelIdFallback.isNotEmpty) {
      for (final m in models) {
        if (m.modelId == node.modelIdFallback) return m;
      }
    }
    return null;
  }

  /// Identifies every node whose cached output in [lastRun] is stale due to
  /// parameter changes, upstream changes, or missing output files.
  static Set<String> computeDirtyNodes(
    WorkflowDocument workflow,
    WorkflowRunDocument? lastRun, {
    Map<String, String> modelFingerprints = const {},
  }) {
    final validation = WorkflowValidator.validate(workflow);
    final skippedIds = validation.skippedNodeIds;
    if (lastRun == null) {
      return {
        for (final n in workflow.nodes)
          if (!skippedIds.contains(n.id)) n.id,
      };
    }
    final dirty = <String>{};
    final effectiveHashes = <String, String>{};

    for (final nodeId in validation.topologicalOrder) {
      final node = workflow.nodeById(nodeId);
      if (node == null) continue;
      if (skippedIds.contains(nodeId)) {
        effectiveHashes[nodeId] = 'skipped';
        continue;
      }
      final prev = lastRun.nodes[nodeId];
      final incomingDirty = workflow
          .incomingEdges(nodeId)
          .any(
            (edge) => !skippedIds.contains(edge.sourceNodeId) && dirty.contains(edge.sourceNodeId),
          );
      final sig = computeNodeSignature(
        workflow: workflow,
        node: node,
        upstreamHashesByNodeId: effectiveHashes,
        modelFingerprint: modelFingerprints[nodeId],
      );
      final filesExist =
          prev?.artifact == null ||
          prev!.artifact!.imagePaths.every((path) => path.isEmpty || File(path).existsSync());
      final cacheHit =
          !incomingDirty &&
          prev != null &&
          prev.succeeded &&
          prev.inputSignature.isNotEmpty &&
          prev.inputSignature == sig &&
          filesExist;
      if (!cacheHit) {
        dirty.add(nodeId);
        effectiveHashes[nodeId] = 'dirty:$sig';
      } else {
        effectiveHashes[nodeId] = prev.artifact?.contentHash.isNotEmpty == true
            ? prev.artifact!.contentHash
            : sig;
      }
    }
    return dirty;
  }
}
