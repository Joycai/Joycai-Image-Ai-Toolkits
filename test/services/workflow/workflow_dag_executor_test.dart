import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_graph.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_errors.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/execution/workflow_dag_executor.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/execution/workflow_execution_context.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_node_runner.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

/// A and B occupy both workers. C and D must wait for a free slot.
class _Runner extends WorkflowNodeRunner {
  _Runner({required super.database});

  final starts = <String>[];
  final bothStarted = Completer<void>();
  final a = Completer<WorkflowLlmResult>();
  final b = Completer<WorkflowLlmResult>();

  @override
  Future<WorkflowLlmResult> runLlmPromptNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String instruction,
    required List<String> imagePaths,
    required bool Function() isCancelled,
    required void Function(String chunk) onTextChunk,
    required void Function(String message) onLog,
  }) {
    starts.add(node.id);
    if (starts.length == 2) bothStarted.complete();
    return switch (node.id) {
      'a' => a.future,
      'b' => b.future,
      _ => Future.value(WorkflowLlmResult(text: node.id)),
    };
  }
}

const _retryAfter = Duration(seconds: 7);
const _failure = WorkflowCheckpointFailure('write failed');

void main() {
  sqfliteFfiInit();
  late DatabaseService db;
  late _Runner runner;
  late Completer<void> wake;
  late Completer<void> sleeping;
  late Completer<void> bothSleeping;
  late List<Duration> waits;
  late bool cancelled;
  late DateTime now;

  setUp(() async {
    db = await openTestDatabase();
    runner = _Runner(database: db);
    wake = Completer();
    sleeping = Completer();
    bothSleeping = Completer();
    waits = [];
    cancelled = false;
    now = DateTime.utc(2026);
  });
  tearDown(() => closeTestDatabase(db));

  Future<({WorkflowRunDocument run, bool paused})> execute({
    bool review = false,
    Future<void> Function(WorkflowRunDocument)? checkpoint,
  }) {
    final workflow = WorkflowDocument(
      id: 'parallel',
      name: 'Parallel prompts',
      nodes: [
        for (final id in ['a', 'b', 'c', 'd'])
          WorkflowNode(
            id: id,
            type: WorkflowNodeType.llmPrompt,
            title: id,
            x: 0,
            y: 0,
            config: {'inlineInstruction': id, 'pauseForReview': review && id == 'a'},
          ),
      ],
    );
    final context = WorkflowExecutionContext(
      runner: runner,
      cancelled: () => cancelled,
      concurrencyLimit: () => 2,
      onImage: (_, _) {},
      onLog: (_) {},
      failure: (error) => {'message': error.toString()},
      outputDir: null,
      inputSnapshots: const {},
      inputFingerprints: const {},
    );
    return WorkflowDagExecutor(
      context,
      database: db,
      now: () => now,
      sleep: (delay, _) {
        waits.add(delay);
        if (waits.length == 2) bothSleeping.complete();
        if (!sleeping.isCompleted) sleeping.complete();
        return wake.future;
      },
    ).execute(
      workflow: workflow,
      initialRun: WorkflowRunDocument(
        runId: 'run',
        workflowId: workflow.id,
        workflowName: workflow.name,
      ),
      onRunProgress: checkpoint ?? (_) async {},
      onStreamUpdate: (_) {},
    );
  }

  Future<void> rateLimitFirstWorker() async {
    await runner.bothStarted.future;
    runner.a.completeError(LLMApiException('busy', statusCode: 429, retryAfter: _retryAfter));
    await sleeping.future;
  }

  test('429 holds both workers until Retry-After, then independent prompts finish', () async {
    final result = execute();
    await rateLimitFirstWorker();
    runner.b.complete(const WorkflowLlmResult(text: 'done'));
    await bothSleeping.future;
    expect(waits, [_retryAfter, _retryAfter]);
    expect(runner.starts, ['a', 'b']);
    now = now.add(_retryAfter);
    wake.complete();
    final run = (await result).run;
    expect(run.status, WorkflowRunStatus.partialFailed);
    expect(run.failedNodeIds, ['a']);
    expect(run.completedCount, 3);
    expect(runner.starts, ['a', 'b', 'c', 'd']);
  });

  test('a failed start checkpoint blocks the queued sibling before either paid call', () async {
    final writing = Completer<void>();
    final release = Completer<void>();
    final saves = <WorkflowRunDocument>[];
    final result = execute(
      checkpoint: (run) async {
        saves.add(run);
        if (run.stateOf('a').status == WorkflowNodeStatus.running) {
          writing.complete();
          await release.future;
          throw _failure;
        }
      },
    );
    await writing.future;
    expect(runner.starts, isEmpty);
    release.complete();
    await expectLater(result, throwsA(same(_failure)));
    expect(saves, hasLength(2)); // Initial run and A's start only.
    expect(runner.starts, isEmpty);
  });

  test('review lets the active sibling settle without taking more work', () async {
    final reviewSaved = Completer<void>();
    final result = execute(
      review: true,
      checkpoint: (run) async {
        if (run.pausedNodeIds.contains('a') && !reviewSaved.isCompleted) reviewSaved.complete();
      },
    );
    await runner.bothStarted.future;
    runner.a.complete(const WorkflowLlmResult(text: 'draft'));
    await reviewSaved.future;
    runner.b.complete(const WorkflowLlmResult(text: 'done'));
    final (:run, :paused) = await result;
    expect(paused, isTrue);
    expect(run.status, WorkflowRunStatus.pausedForReview);
    expect(run.stateOf('a').pausedPromptDraft, 'draft');
    expect(run.stateOf('b').artifact?.text, 'done');
    expect(runner.starts, ['a', 'b']);
  });

  for (final failSave in [false, true]) {
    test('cancel during cooldown with cancellation save failure=$failSave', () async {
      final saves = <WorkflowRunDocument>[];
      final result = execute(
        checkpoint: (run) async {
          saves.add(run);
          if (failSave && run.stateOf('c').status == WorkflowNodeStatus.cancelled) throw _failure;
        },
      );
      await rateLimitFirstWorker();
      cancelled = true;
      wake.complete();
      runner.b.complete(const WorkflowLlmResult(text: 'done'));
      await expectLater(result, throwsA(failSave ? same(_failure) : isA<LLMCancelled>()));
      expect(saves.last.stateOf('c').status, WorkflowNodeStatus.cancelled);
      expect(runner.starts, ['a', 'b']);
    });
  }
}
