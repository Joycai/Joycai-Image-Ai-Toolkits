import 'dart:io';

import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../db/database_service.dart';
import '../../llm/job_poll.dart';
import '../../llm/llm_types.dart';
import '../workflow_inputs.dart';
import '../workflow_signature.dart';
import '../workflow_validator.dart';
import 'workflow_execution_checkpoint.dart';
import 'workflow_execution_context.dart';
import 'workflow_node_handler.dart';
import 'workflow_run_reducer.dart';
import 'workflow_wave_scheduler.dart';

/// Reusable across batch rows. Each invocation owns its checkpoints, node
/// hashes and wave scheduler. The injected clock only controls rate limits.
class WorkflowDagExecutor {
  WorkflowDagExecutor(
    this.context, {
    DatabaseService? database,
    this._now = DateTime.now,
    this._sleep = cancellableSleep,
  }) : _db = database ?? DatabaseService();

  final WorkflowExecutionContext context;
  final DatabaseService _db;
  final DateTime Function() _now;
  final Future<void> Function(Duration, bool Function()) _sleep;

  Future<({WorkflowRunDocument run, bool paused})> execute({
    required WorkflowDocument workflow,
    required WorkflowRunDocument initialRun,
    required Future<void> Function(WorkflowRunDocument run) onRunProgress,
    required void Function(WorkflowRunDocument run) onStreamUpdate,
  }) async {
    final validation = WorkflowValidator.validate(workflow);
    final scope = WorkflowRunReducer.scope(workflow, initialRun.targetNodeIds);
    final run = initialRun.copyWith(status: WorkflowRunStatus.running, clearFinishedAt: true);
    await onRunProgress(run);

    final modelFingerprints = WorkflowSignature.computeModelFingerprints(
      workflow: workflow,
      models: await _db.getModels(),
      channels: await _db.getChannels(),
    );
    return _DagExecution(
      workflow: workflow,
      context: context,
      checkpoint: WorkflowExecutionCheckpoint(run, onRunProgress, onStreamUpdate),
      scheduler: WorkflowWaveScheduler(context, now: _now, sleep: _sleep),
      skippedIds: validation.skippedNodeIds,
      scope: scope,
      modelFingerprints: modelFingerprints,
    ).execute(validation.waves);
  }
}

class _DagExecution {
  _DagExecution({
    required this.workflow,
    required this.context,
    required this.checkpoint,
    required this.scheduler,
    required this.skippedIds,
    required this.scope,
    required this.modelFingerprints,
  });

  final WorkflowDocument workflow;
  final WorkflowExecutionContext context;
  final WorkflowExecutionCheckpoint checkpoint;
  final WorkflowWaveScheduler scheduler;
  final Set<String> skippedIds;
  final Set<String>? scope;
  final Map<String, String> modelFingerprints;
  final resolvedHashes = <String, String>{};
  bool anyFailure = false;

  WorkflowRunDocument get run => checkpoint.run;

  Future<({WorkflowRunDocument run, bool paused})> execute(List<List<String>> waves) async {
    for (final wave in waves) {
      if (context.cancelled()) throw const LLMCancelled();
      if (scheduler.pausedForReview) break;
      final runnable = await _prepareWave(wave);
      await scheduler.runWave(runnable, _executeNode);
    }

    if (context.cancelled()) throw const LLMCancelled();
    if (scheduler.pausedForReview) {
      return (run: run.copyWith(status: WorkflowRunStatus.pausedForReview), paused: true);
    }

    final finalStatus = anyFailure
        ? (_hasSucceededDeliverableNode()
              ? WorkflowRunStatus.partialFailed
              : WorkflowRunStatus.failed)
        : WorkflowRunStatus.completed;
    return (run: run.copyWith(status: finalStatus, finishedAt: DateTime.now()), paused: false);
  }

  String _signature(WorkflowNode node) => WorkflowSignature.computeNodeSignature(
    workflow: workflow,
    node: node,
    upstreamHashesByNodeId: resolvedHashes,
    modelFingerprint: modelFingerprints[node.id],
    fileFingerprints: context.inputFingerprints,
  );

  Future<List<WorkflowNode>> _prepareWave(List<String> wave) async {
    final runnable = <WorkflowNode>[];
    for (final nodeId in wave) {
      final node = workflow.nodeById(nodeId);
      if (node == null) continue;
      final prev = run.stateOf(nodeId);
      if (skippedIds.contains(nodeId)) {
        resolvedHashes[nodeId] = 'skipped';
        if (prev.status != WorkflowNodeStatus.skipped || prev.artifact != null) {
          await checkpoint.updateNode(
            WorkflowNodeRunState(
              nodeId: nodeId,
              status: WorkflowNodeStatus.skipped,
              finishedAt: DateTime.now(),
            ),
          );
        }
        continue;
      }
      final hash = prev.artifact?.contentHash;
      if (scope?.contains(nodeId) == false) {
        if (prev.succeeded) {
          resolvedHashes[nodeId] = hash != null && hash.isNotEmpty ? hash : prev.inputSignature;
        }
        continue;
      }

      final sig = _signature(node);
      final forced = run.forceRerunNodeIds.contains(nodeId);
      // Preserve an explicitly approved result on resume even when its
      // signature changed. Only a forced rerun overrides the lock.
      final locked =
          prev.status == WorkflowNodeStatus.completed &&
          prev.artifact != null &&
          prev.manualOverrideLocked;
      if (!forced && (locked || _canReuse(prev, sig))) {
        resolvedHashes[nodeId] = hash != null && hash.isNotEmpty ? hash : sig;
        if (!locked && prev.status != WorkflowNodeStatus.cached) {
          await checkpoint.updateNode(
            prev.copyWith(status: WorkflowNodeStatus.cached, finishedAt: DateTime.now()),
          );
        }
        continue;
      }

      final reason = _upstreamFailure(node);
      if (reason != null) {
        await checkpoint.updateNode(
          prev.copyWith(
            status: WorkflowNodeStatus.cancelled,
            inputSignature: sig,
            clearArtifact: true,
            errorCode: 'upstreamFailed',
            errorMessage: reason,
            finishedAt: DateTime.now(),
          ),
        );
        continue;
      }
      runnable.add(node);
    }
    return runnable;
  }

  bool _canReuse(WorkflowNodeRunState prev, String sig) =>
      prev.succeeded &&
      prev.inputSignature.isNotEmpty &&
      prev.inputSignature == sig &&
      (prev.artifact?.imagePaths.every((path) => path.isEmpty || File(path).existsSync()) ?? true);

  String? _upstreamFailure(WorkflowNode node) {
    final active = workflow
        .incomingEdges(node.id)
        .where((e) => !skippedIds.contains(e.sourceNodeId));
    if (node.type == WorkflowNodeType.outputPreview) {
      return active.isNotEmpty && active.every((e) => !run.stateOf(e.sourceNodeId).succeeded)
          ? 'No upstream image branch succeeded.'
          : null;
    }

    for (final edge in active) {
      final status = run.stateOf(edge.sourceNodeId).status;
      if (status != WorkflowNodeStatus.failed && status != WorkflowNodeStatus.cancelled) continue;
      if (node.type == WorkflowNodeType.promptMerge ||
          workflowPortById(node.type, edge.targetPortId, WorkflowPortDirection.input)?.required ==
              true) {
        return 'Upstream required node did not complete.';
      }
    }
    return null;
  }

  Future<void> _executeNode(WorkflowNode node) async {
    final nodeId = node.id;
    final prev = run.stateOf(nodeId);
    final attempt = prev.attempt + 1;
    final sig = _signature(node);
    final startedAt = DateTime.now();

    try {
      if (context.cancelled()) throw const LLMCancelled();
      await scheduler.waitForCooldown();
      if (context.cancelled()) throw const LLMCancelled();

      final inputs = WorkflowInputs(
        workflow,
        run,
        node,
        skippedIds: skippedIds,
        inputSnapshots: context.inputSnapshots,
      );
      final state = await WorkflowNodeHandler(
        context: context,
        inputs: inputs,
        prev: prev,
        sig: sig,
        startedAt: startedAt,
        updateNode: checkpoint.updateNode,
        streamText: (text) => checkpoint.streamText(nodeId, text),
      ).execute();
      if (state.status == WorkflowNodeStatus.pausedForReview) {
        scheduler.pausedForReview = true;
      } else {
        resolvedHashes[nodeId] = state.artifact!.contentHash;
      }
      await checkpoint.updateNode(state);
    } on WorkflowCheckpointFailure {
      rethrow;
    } on LLMCancelled {
      await checkpoint.updateNode(
        prev.copyWith(
          status: WorkflowNodeStatus.cancelled,
          attempt: attempt,
          inputSignature: sig,
          clearArtifact: true,
          startedAt: startedAt,
          finishedAt: DateTime.now(),
        ),
      );
      rethrow;
    } on Object catch (error) {
      anyFailure = true;
      scheduler.recordFailure(error);
      final failure = context.failure(error);
      final message = error is StateError
          ? error.message
          : (failure['message']?.toString() ?? error.toString());
      context.onLog('Node "${node.title}" failed: $error');
      // Branch failure isolation: do NOT throw so sibling image branches
      // keep running and finish cleanly.
      await checkpoint.updateNode(
        prev.copyWith(
          status: WorkflowNodeStatus.failed,
          attempt: attempt,
          inputSignature: sig,
          clearArtifact: true,
          errorCode: failure['code']?.toString(),
          errorMessage: message,
          startedAt: startedAt,
          finishedAt: DateTime.now(),
        ),
      );
    }
  }

  bool _hasSucceededDeliverableNode() {
    final targets = [
      for (final n in workflow.nodes)
        if (!skippedIds.contains(n.id) &&
            (run.targetNodeIds == null || run.targetNodeIds!.contains(n.id)))
          n,
    ];
    final mediaNodes = [
      for (final n in targets)
        if (n.type == WorkflowNodeType.imageGenerate || n.type == WorkflowNodeType.imageProcess) n,
    ];
    if (mediaNodes.isNotEmpty) {
      return mediaNodes.any((n) => run.stateOf(n.id).succeeded);
    }
    final llmNodes = [
      for (final n in targets)
        if (n.type == WorkflowNodeType.llmPrompt) n,
    ];
    if (llmNodes.isNotEmpty) {
      return llmNodes.any((n) => run.stateOf(n.id).succeeded);
    }
    return targets.any((n) => run.stateOf(n.id).succeeded);
  }
}
