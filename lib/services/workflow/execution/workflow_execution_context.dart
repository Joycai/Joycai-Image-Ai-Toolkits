import 'dart:io';

import '../../../models/workflow/workflow_run.dart';
import '../workflow_node_runner.dart';

/// All queue-specific I/O is supplied by the caller. The DAG and batch
/// executors never access a live task or publish events directly.
class WorkflowExecutionContext {
  const WorkflowExecutionContext({
    required this.runner,
    required this.cancelled,
    required this.concurrencyLimit,
    required this.onImage,
    required this.onLog,
    required this.failure,
    required this.outputDir,
    required this.inputSnapshots,
    required this.inputFingerprints,
  });

  final WorkflowNodeRunner runner;
  final bool Function() cancelled;
  final int Function() concurrencyLimit;
  final void Function(File, bool notifyGallery) onImage;
  final void Function(String) onLog;
  final Map<String, dynamic> Function(Object) failure;
  final String? outputDir;
  final Map<String, String> inputSnapshots;
  final Map<String, String> inputFingerprints;
}

/// Persistence failures abort execution, including all remaining batch rows.
class WorkflowCheckpointFailure implements Exception {
  const WorkflowCheckpointFailure(this.error);
  final Object error;
  @override
  String toString() => error.toString();
}

typedef WorkflowCheckpoint = Future<void> Function(WorkflowRunDocument run, {String? log});
