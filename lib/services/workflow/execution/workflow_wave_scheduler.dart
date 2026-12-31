import 'dart:math' as math;

import '../../../models/workflow/workflow_node.dart';
import '../../llm/llm_errors.dart';
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';
import 'workflow_execution_context.dart';

/// One scheduler per DAG. A rate limit applies across workers and waves,
/// while a review pause stops new work and lets claimed nodes settle.
class WorkflowWaveScheduler {
  WorkflowWaveScheduler(this._context, {required this.now, required this.sleep});

  static const _maxWaveWorkers = 4;
  final WorkflowExecutionContext _context;
  final DateTime Function() now;
  final Future<void> Function(Duration, bool Function()) sleep;
  DateTime? _backoffUntil;
  bool pausedForReview = false;

  void recordFailure(Object error) {
    if (error is! LLMApiException || error.statusCode != 429) return;
    final delay = LLMService.retryDelayFor(error, 1);
    if (delay == null) return;
    final target = now().add(delay);
    if (_backoffUntil == null || target.isAfter(_backoffUntil!)) {
      _backoffUntil = target;
    }
  }

  Future<void> waitForCooldown() async {
    while (true) {
      if (_context.cancelled()) throw const LLMCancelled();
      final until = _backoffUntil;
      if (until == null) return;
      final remaining = until.difference(now());
      if (remaining <= Duration.zero) return;
      await sleep(remaining, _context.cancelled);
    }
  }

  Future<void> runWave(
    List<WorkflowNode> runnable,
    Future<void> Function(WorkflowNode) execute,
  ) async {
    if (runnable.isEmpty) return;
    final workerCount = math.min(
      _context.concurrencyLimit().clamp(1, _maxWaveWorkers),
      runnable.length,
    );
    if (workerCount == 1) {
      for (final node in runnable) {
        if (pausedForReview) break;
        await execute(node);
      }
      return;
    }

    var cursor = 0;
    Future<void> worker() async {
      while (!_context.cancelled() && !pausedForReview && cursor < runnable.length) {
        await execute(runnable[cursor++]);
      }
    }

    await Future.wait(List.generate(workerCount, (_) => worker()));
  }
}
