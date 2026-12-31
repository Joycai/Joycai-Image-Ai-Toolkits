import '../../models/image_decomposition_task_data.dart';
import '../../models/image_processing.dart';
import '../../services/tasks/task_queue_service.dart';

/// Resolve a selected history row against the live queue. A missing output
/// can belong to an ancestor, so progress and retry can point to another task.
class ImageProcessingTaskBinding {
  ImageProcessingTaskBinding(this._queue, this._selectedTask, this._missingOutputOwner);
  final TaskQueueService _queue;
  final TaskItem? Function() _selectedTask;
  final TaskItem? Function() _missingOutputOwner;

  TaskItem? get task => _selectedTask();
  bool get busy => _isActive(task) || _isActive(recoveryTask);

  bool _isActive(TaskItem? item) =>
      item != null &&
      (item.status == TaskStatus.pending ||
          item.status == TaskStatus.processing ||
          _queue.isDecompositionExecuting(item.id));

  bool get queued => progressTask?.status == TaskStatus.pending;

  bool get _outputMissing => _missingOutputOwner() != null;
  TaskItem? get recoveryTask {
    final owner = _missingOutputOwner();
    if (owner == null) return task;
    return _queue.queue.where((row) => row.id == owner.id).firstOrNull ?? owner;
  }

  TaskItem? get progressTask => _isActive(recoveryTask) ? recoveryTask : task;
  String? get retryTaskId => recoveryTask?.id;
  bool get canRetry =>
      task != null &&
      task?.decomposition?.disposition != DecompositionDisposition.discarded &&
      (task!.status == TaskStatus.cancelled || task!.status == TaskStatus.failed || _outputMissing);
  int get completed => progressTask?.decomposition?.finished ?? 0;
  int get total => progressTask?.decomposition?.steps.length ?? 0;
  ImageProcessingTarget? get currentTarget {
    final data = progressTask?.decomposition;
    if (data == null) return null;
    final index = data.steps.indexWhere(
      (s) =>
          s.status != DecompositionStepStatus.saved && s.status != DecompositionStepStatus.skipped,
    );
    return index < 0 ? null : data.targets[index];
  }

  List<ImageProcessingTarget> get activeTargets {
    final data = progressTask?.decomposition;
    if (data == null) return const [];
    final sending = [
      for (final (index, step) in data.steps.indexed)
        if (step.status == DecompositionStepStatus.sending) data.targets[index],
    ];
    if (sending.isNotEmpty) return List.unmodifiable(sending);
    final next = currentTarget;
    return next == null ? const [] : List.unmodifiable([next]);
  }

  Object? get error {
    if (_outputMissing) {
      final recovery = recoveryTask;
      if (_isActive(recovery)) return null;
      return switch (recovery?.error?['code']) {
        final String code when code == 'inputChanged' || code == 'inputUnavailable' =>
          DecompositionFailure(code),
        _ => const DecompositionFailure('outputMissing'),
      };
    }
    if (task?.status != TaskStatus.failed) return null;
    return DecompositionFailure(
      task?.decomposition?.steps
              .where((step) => step.status != DecompositionStepStatus.skipped && step.error != null)
              .firstOrNull
              ?.error ??
          task?.error?['code'] as String? ??
          'generationFailed',
    );
  }

  Object? _seenTaskData;
  TaskStatus? _seenStatus;
  TaskItem? _seenTask;
  bool _seenExecuting = false;

  bool changed() {
    final current = recoveryTask;
    final data = current?.parameters[ImageDecompositionTaskData.key];
    final executing = current != null && _queue.isDecompositionExecuting(current.id);
    if (identical(_seenTask, current) &&
        identical(_seenTaskData, data) &&
        _seenStatus == current?.status &&
        _seenExecuting == executing) {
      return false;
    }
    _seenTask = current;
    _seenTaskData = data;
    _seenStatus = current?.status;
    _seenExecuting = executing;

    return true;
  }
}
