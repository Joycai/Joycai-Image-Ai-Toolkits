import 'dart:io';
import 'dart:math' as math;

import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../db/database_service.dart';
import '../../llm/job_poll.dart';
import '../../llm/llm_errors.dart';
import '../../llm/llm_service.dart';
import '../workflow_inputs.dart';
import '../workflow_signature.dart';
import '../workflow_validator.dart';
import 'workflow_execution_context.dart';
import 'workflow_node_handler.dart';
import 'workflow_run_reducer.dart';

/// Schedules dependency waves, preserves cache hits and serializes checkpoints.
class WorkflowDagExecutor {
  WorkflowDagExecutor(this.context, {DatabaseService? database})
    : _db = database ?? DatabaseService();

  static const _maxWaveWorkers = 4;
  final WorkflowExecutionContext context;
  final DatabaseService _db;

  Future<({WorkflowRunDocument run, bool paused})> execute({
    required WorkflowDocument workflow,
    required WorkflowRunDocument initialRun,
    required Future<void> Function(WorkflowRunDocument run) onRunProgress,
    required void Function(WorkflowRunDocument run) onStreamUpdate,
  }) async {
    final cancelled = context.cancelled;
    final inputSnapshots = context.inputSnapshots;
    final inputFingerprints = context.inputFingerprints;
    final validation = WorkflowValidator.validate(workflow);
    final skippedIds = validation.skippedNodeIds;
    final executionScope = WorkflowRunReducer.scope(workflow, initialRun.targetNodeIds);
    var run = initialRun.copyWith(status: WorkflowRunStatus.running, clearFinishedAt: true);
    await onRunProgress(run);

    // Track computed content hashes and resolved artifacts for downstream nodes.
    final resolvedHashes = <String, String>{};
    final models = await _db.getModels();
    final channels = await _db.getChannels();
    final modelFingerprints = WorkflowSignature.computeModelFingerprints(
      workflow: workflow,
      models: models,
      channels: channels,
    );

    WorkflowCheckpointFailure? checkpointFailure;
    var stateChain = Future<void>.value();
    Future<void> updateNode(WorkflowNodeRunState state) {
      final op = stateChain.then((_) async {
        if (checkpointFailure case final failure?) throw failure;
        var next = run.withNodeState(state);
        if (state.succeeded && next.forceRerunNodeIds.contains(state.nodeId)) {
          next = next.copyWith(
            forceRerunNodeIds: {
              for (final id in next.forceRerunNodeIds)
                if (id != state.nodeId) id,
            },
          );
        }
        run = next;
        try {
          await onRunProgress(run);
        } on WorkflowCheckpointFailure catch (failure) {
          checkpointFailure = failure;
          rethrow;
        }
      });
      stateChain = op.then((_) {}, onError: (Object _, StackTrace _) {});
      return op;
    }

    DateTime? backoffUntil;
    void extendBackoff(Duration delay) {
      final target = DateTime.now().add(delay);
      if (backoffUntil == null || target.isAfter(backoffUntil!)) {
        backoffUntil = target;
      }
    }

    Future<void> waitForCooldown() async {
      while (true) {
        if (cancelled()) throw const LLMCancelled();
        final until = backoffUntil;
        if (until == null) return;
        final remaining = until.difference(DateTime.now());
        if (remaining <= Duration.zero) return;
        await cancellableSleep(remaining, cancelled);
      }
    }

    var pausedForReview = false;
    var anyFailure = false;

    for (final wave in validation.waves) {
      if (cancelled()) throw const LLMCancelled();
      if (pausedForReview) break;

      final runnable = <String>[];
      for (final nodeId in wave) {
        final node = workflow.nodeById(nodeId);
        if (node == null) continue;
        final prev = run.stateOf(nodeId);
        if (skippedIds.contains(nodeId)) {
          resolvedHashes[nodeId] = 'skipped';
          if (prev.status != WorkflowNodeStatus.skipped || prev.artifact != null) {
            await updateNode(
              WorkflowNodeRunState(
                nodeId: nodeId,
                status: WorkflowNodeStatus.skipped,
                finishedAt: DateTime.now(),
              ),
            );
          }
          continue;
        }
        if (executionScope != null && !executionScope.contains(nodeId)) {
          if (prev.succeeded) {
            resolvedHashes[nodeId] = prev.artifact?.contentHash.isNotEmpty == true
                ? prev.artifact!.contentHash
                : prev.inputSignature;
          }
          continue;
        }
        final sig = WorkflowSignature.computeNodeSignature(
          workflow: workflow,
          node: node,
          upstreamHashesByNodeId: resolvedHashes,
          modelFingerprint: modelFingerprints[nodeId],
          fileFingerprints: inputFingerprints,
        );

        // If the user explicitly approved a paused node before resume, preserve
        // its completed artifact and hash without re-calling the LLM.
        if (prev.status == WorkflowNodeStatus.completed &&
            prev.artifact != null &&
            prev.manualOverrideLocked &&
            !run.forceRerunNodeIds.contains(nodeId)) {
          resolvedHashes[nodeId] = prev.artifact!.contentHash.isNotEmpty
              ? prev.artifact!.contentHash
              : sig;
          continue;
        }

        // Cache hit: same signature, previously succeeded, not forced, files exist.
        final filesOk =
            prev.artifact == null ||
            prev.artifact!.imagePaths.every((path) => path.isEmpty || File(path).existsSync());
        final forceRerun = run.forceRerunNodeIds.contains(nodeId);

        if (prev.succeeded &&
            prev.inputSignature.isNotEmpty &&
            prev.inputSignature == sig &&
            filesOk &&
            !forceRerun) {
          resolvedHashes[nodeId] = prev.artifact?.contentHash.isNotEmpty == true
              ? prev.artifact!.contentHash
              : sig;
          if (prev.status != WorkflowNodeStatus.cached) {
            await updateNode(
              prev.copyWith(status: WorkflowNodeStatus.cached, finishedAt: DateTime.now()),
            );
          }
          continue;
        }

        // Check if any required upstream node failed/cancelled.
        final incoming = workflow.incomingEdges(nodeId);
        final hasFailedRequiredUpstream = incoming.any((edge) {
          if (skippedIds.contains(edge.sourceNodeId)) return false;
          final upstreamState = run.stateOf(edge.sourceNodeId);
          if (node.type == WorkflowNodeType.outputPreview) return false;
          if (node.type == WorkflowNodeType.promptMerge) {
            return upstreamState.status == WorkflowNodeStatus.failed ||
                upstreamState.status == WorkflowNodeStatus.cancelled;
          }
          final port = workflowPortById(node.type, edge.targetPortId, WorkflowPortDirection.input);
          final isRequired = port?.required ?? false;
          return isRequired &&
              (upstreamState.status == WorkflowNodeStatus.failed ||
                  upstreamState.status == WorkflowNodeStatus.cancelled);
        });
        if (hasFailedRequiredUpstream) {
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.cancelled,
              inputSignature: sig,
              clearArtifact: true,
              errorCode: 'upstreamFailed',
              errorMessage: 'Upstream required node did not complete.',
              finishedAt: DateTime.now(),
            ),
          );
          continue;
        }

        // For outputPreview, proceed if at least one active upstream image exists;
        // if every active upstream failed/cancelled, mark cancelled.
        final activeIncoming = incoming.where((e) => !skippedIds.contains(e.sourceNodeId)).toList();
        if (node.type == WorkflowNodeType.outputPreview &&
            activeIncoming.isNotEmpty &&
            activeIncoming.every((e) => !run.stateOf(e.sourceNodeId).succeeded)) {
          await updateNode(
            prev.copyWith(
              status: WorkflowNodeStatus.cancelled,
              inputSignature: sig,
              clearArtifact: true,
              errorCode: 'upstreamFailed',
              errorMessage: 'No upstream image branch succeeded.',
              finishedAt: DateTime.now(),
            ),
          );
          continue;
        }

        runnable.add(nodeId);
      }

      if (runnable.isEmpty) continue;

      Future<void> executeSingleNode(String nodeId) async {
        final node = workflow.nodeById(nodeId)!;
        final prev = run.stateOf(nodeId);
        final attempt = prev.attempt + 1;
        final sig = WorkflowSignature.computeNodeSignature(
          workflow: workflow,
          node: node,
          upstreamHashesByNodeId: resolvedHashes,
          modelFingerprint: modelFingerprints[nodeId],
          fileFingerprints: inputFingerprints,
        );
        final startedAt = DateTime.now();

        try {
          if (cancelled()) throw const LLMCancelled();
          await waitForCooldown();
          if (cancelled()) throw const LLMCancelled();

          final inputs = WorkflowInputs(
            workflow,
            run,
            node,
            skippedIds: skippedIds,
            inputSnapshots: inputSnapshots,
          );
          final state = await WorkflowNodeHandler(
            context: context,
            inputs: inputs,
            prev: prev,
            sig: sig,
            startedAt: startedAt,
            updateNode: updateNode,
            streamText: (text) {
              final current = run.stateOf(nodeId);
              run = run.withNodeState(current.copyWith(streamingText: text));
              onStreamUpdate(run);
            },
          ).execute();
          if (state.status == WorkflowNodeStatus.pausedForReview) {
            pausedForReview = true;
          } else {
            resolvedHashes[nodeId] = state.artifact!.contentHash;
          }
          await updateNode(state);
        } on WorkflowCheckpointFailure {
          rethrow;
        } on LLMCancelled {
          await updateNode(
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
          if (error is LLMApiException && error.statusCode == 429) {
            final delay = LLMService.retryDelayFor(error, 1);
            if (delay != null) extendBackoff(delay);
          }
          final failure = context.failure(error);
          final message = error is StateError
              ? error.message
              : (failure['message']?.toString() ?? error.toString());
          context.onLog('Node "${node.title}" failed: $error');
          // Branch failure isolation: do NOT throw so sibling image branches
          // keep running and finish cleanly.
          await updateNode(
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

      // Run nodes in the same wave concurrently, bounded by concurrencyLimit.
      final workerCount = math.min(
        context.concurrencyLimit().clamp(1, _maxWaveWorkers),
        runnable.length,
      );
      if (workerCount <= 1) {
        for (final nodeId in runnable) {
          if (pausedForReview) break;
          await executeSingleNode(nodeId);
        }
      } else {
        var cursor = 0;
        Future<void> worker() async {
          while (true) {
            if (cancelled() || pausedForReview || cursor >= runnable.length) return;
            final nodeId = runnable[cursor++];
            await executeSingleNode(nodeId);
          }
        }

        await Future.wait(List.generate(workerCount, (_) => worker()));
      }
    }

    if (cancelled()) throw const LLMCancelled();

    if (pausedForReview) {
      return (run: run.copyWith(status: WorkflowRunStatus.pausedForReview), paused: true);
    }

    final anySucceeded = _hasSucceededDeliverableNode(workflow, run, skippedIds: skippedIds);
    final finalStatus = anyFailure
        ? (anySucceeded ? WorkflowRunStatus.partialFailed : WorkflowRunStatus.failed)
        : WorkflowRunStatus.completed;
    return (run: run.copyWith(status: finalStatus, finishedAt: DateTime.now()), paused: false);
  }

  bool _hasSucceededDeliverableNode(
    WorkflowDocument workflow,
    WorkflowRunDocument run, {
    Set<String> skippedIds = const {},
  }) {
    final scope = [
      for (final n in workflow.nodes)
        if (!skippedIds.contains(n.id) &&
            (run.targetNodeIds == null || run.targetNodeIds!.contains(n.id)))
          n,
    ];
    final mediaNodes = [
      for (final n in scope)
        if (n.type == WorkflowNodeType.imageGenerate || n.type == WorkflowNodeType.imageProcess) n,
    ];
    if (mediaNodes.isNotEmpty) {
      return mediaNodes.any((n) => run.stateOf(n.id).succeeded);
    }
    final llmNodes = [
      for (final n in scope)
        if (n.type == WorkflowNodeType.llmPrompt) n,
    ];
    if (llmNodes.isNotEmpty) {
      return llmNodes.any((n) => run.stateOf(n.id).succeeded);
    }
    return scope.any((n) => run.stateOf(n.id).succeeded);
  }
}
