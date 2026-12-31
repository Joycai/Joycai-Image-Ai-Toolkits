import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/image_magic.dart';
import '../../../models/image_decomposition_task_data.dart';
import '../../../models/image_processing.dart';
import '../../../models/task_item.dart';
import '../../llm/generation/generation_request.dart';
import '../../llm/generation/generation_schema.dart';
import '../../llm/job_poll.dart';
import '../../llm/llm_config_resolver.dart' show LLMConfigException;
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';
import '../../media/image_processing_workspace_service.dart';
import '../../media/layer_quality_validator.dart';
import '../../privacy/ai_consent_service.dart';
import '../task_failure.dart';
import 'task_execution_context.dart';

class DecompositionFailure implements Exception {
  const DecompositionFailure(this.code);
  final String code;
  @override
  String toString() => 'Image processing failed ($code).';
}

/// Stable identity for a particular version of the source file. The content
/// hash also protects non-preserved inputs from replacement at the same path.
String decompositionSourceDigest(ImageProcessingSource source) =>
    sha256.convert(source.png).toString();

String decompositionWorkspaceId(ImageProcessingSource source) => sha256
    .convert(utf8.encode('${p.normalize(source.path)}\n${decompositionSourceDigest(source)}'))
    .toString();

/// Reconciles persisted steps and writes new checkpoints. Queue actions
/// (adoption, removal and retry) remain serialized by the queue.
class ImageDecompositionExecutor {
  const ImageDecompositionExecutor(this.context, this._imageProcessing, this.decompositionHistory);
  final TaskExecutionContext context;
  final ImageProcessingService _imageProcessing;
  final Future<List<TaskItem>> Function({String? workspaceId}) decompositionHistory;
  static TaskItem? approvedDecomposition(Iterable<TaskItem> rows, ImageProcessingMode mode) {
    final adopted = rows
        .where(
          (task) => switch (task.decomposition) {
            ImageDecompositionTaskData(
              mode: final taskMode,
              disposition: DecompositionDisposition.adopted,
            ) =>
              taskMode == mode,
            _ => false,
          },
        )
        .toList();
    adopted.sort((a, b) => _adoptionDate(b).compareTo(_adoptionDate(a)));
    return adopted.firstOrNull;
  }

  static String _adoptionDate(TaskItem task) =>
      task.parameters['decompositionAdoptedAt'] as String? ?? task.createdAt.toIso8601String();

  Future<ImageProcessingSource> loadSource(
    GenerationRequest intent,
    ImageDecompositionTaskData data,
  ) async {
    try {
      final media = intent.media.single;
      if (media.role != GenerationMediaRole.source) throw const FormatException('Source media');
      final loaded = await _imageProcessing.loadSource(media.path);
      if (loaded.width != data.width ||
          loaded.height != data.height ||
          decompositionSourceDigest(loaded) != data.sourceDigest) {
        throw const DecompositionFailure('inputChanged');
      }
      return ImageProcessingSource(
        path: loaded.path,
        name: data.sourceName,
        width: loaded.width,
        height: loaded.height,
        png: loaded.png,
        hasTransparency: loaded.hasTransparency,
      );
    } on DecompositionFailure {
      rethrow;
    } on Object {
      throw const DecompositionFailure('inputUnavailable');
    }
  }

  String _decompositionFilename(String id, DecompositionStep step) {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('Invalid image decomposition task ID');
    }
    return '${id}_${step.slot}_${step.attempt}.png';
  }

  Future<File> _decompositionFile(String name) async =>
      File(p.join((await context.media.decompositionDirectory()).path, name));

  Future<Uint8List?> decompositionOutput(TaskItem task, DecompositionStep step) async {
    final name = _decompositionFilename(task.id, step);
    if (!await decompositionOutputAvailable(task, step)) return null;
    try {
      return await (await _decompositionFile(name)).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  Future<bool> decompositionOutputAvailable(TaskItem task, DecompositionStep step) async {
    final name = _decompositionFilename(task.id, step);
    return step.output == name && await _decompositionFileReady(name, task.readDecomposition());
  }

  Future<String?> decompositionOutputPath(TaskItem task, DecompositionStep step) async {
    if (!await decompositionOutputAvailable(task, step)) return null;
    final name = _decompositionFilename(task.id, step);
    return (await _decompositionFile(name)).path;
  }

  Future<Uint8List?> decompositionCleanSourceBytes(TaskItem task) async {
    try {
      final data = task.readDecomposition();
      for (final (i, target) in data.targets.indexed) {
        if (target.isPreprocess && data.steps[i].status == DecompositionStepStatus.saved) {
          return await decompositionOutput(task, data.steps[i]);
        }
      }
      if (data.single && data.baseId != null) {
        final clean = await _resolveCleanSource(task, data);
        if (clean != null) return clean.png;
      }
    } on Object {
      return null;
    }
    return null;
  }

  Future<bool> _decompositionFileReady(String name, ImageDecompositionTaskData data) async {
    try {
      final file = await (await _decompositionFile(name)).open();
      try {
        final header = await file.read(24);
        if (header.length != 24 || imageMimeFromBytes(header) != 'image/png') return false;
        final dimensions = ByteData.sublistView(header);
        if (dimensions.getUint32(16) != data.width || dimensions.getUint32(20) != data.height) {
          return false;
        }
        final size = await file.length();
        if (size < 45) return false;
        await file.setPosition(size - 8);
        return listEquals(await file.read(8), const [73, 69, 78, 68, 174, 66, 96, 130]);
      } finally {
        await file.close();
      }
    } on FileSystemException {
      return false;
    }
  }

  Future<void> saveCheckpoint(TaskItem task, ImageDecompositionTaskData data) async {
    final previous = task.parameters[ImageDecompositionTaskData.key];
    final encoded = data.toJson();
    task.parameters[ImageDecompositionTaskData.key] = encoded;
    // saveTask snapshots the row synchronously. Keep the previous checkpoint
    // visible to readers during the write.
    final Future<void> saved;
    try {
      saved = context.database.saveTask(task);
    } finally {
      task.parameters[ImageDecompositionTaskData.key] = previous;
    }
    await saved;
    task.parameters[ImageDecompositionTaskData.key] = encoded;
    task.progress = data.finished / data.steps.length;
    context.emit(task.id, TaskEventType.progress, task.progress);
    context.notify();
  }

  Future<ImageDecompositionTaskData> reconcile(TaskItem task) async {
    final data = task.readDecomposition();
    final steps = [...data.steps];
    var changed = false;
    for (final (i, step) in data.steps.indexed) {
      if (step.attempt == 0 ||
          !const {
            DecompositionStepStatus.saved,
            DecompositionStepStatus.sending,
            DecompositionStepStatus.unknown,
            DecompositionStepStatus.missing,
          }.contains(step.status)) {
        continue;
      }
      final name = _decompositionFilename(task.id, step);
      final found = await _decompositionFileReady(name, data);
      final status = found
          ? DecompositionStepStatus.saved
          : step.output != null || step.status == DecompositionStepStatus.missing
          ? DecompositionStepStatus.missing
          : DecompositionStepStatus.unknown;
      if (step.status == status &&
          (status != DecompositionStepStatus.saved || step.output == name)) {
        continue;
      }
      changed = true;
      steps[i] = DecompositionStep(
        step.slot,
        status: status,
        attempt: step.attempt,
        output: found ? name : step.output,
        error: found
            ? null
            : status == DecompositionStepStatus.missing
            ? 'outputMissing'
            : 'outcomeUnknown',
      );
    }
    if (!changed) return data;
    final updated = data.update(steps: steps);
    await saveCheckpoint(task, updated);
    return updated;
  }

  Future<ImageProcessingSource?> _resolveCleanSource(
    TaskItem task,
    ImageDecompositionTaskData data,
  ) async {
    final rows = await decompositionHistory(workspaceId: data.workspaceId);
    final byId = {for (final row in rows) row.id: row};
    final visited = <String>{task.id};
    for (
      var id = data.baseId;
      id != null && visited.add(id);
      id = byId[id]?.decomposition?.baseId
    ) {
      final ancestor = byId[id];
      final ancestorData = ancestor?.decomposition;
      if (ancestor == null || ancestorData == null) continue;
      if (ancestorData.single) continue;
      for (final (i, target) in ancestorData.targets.indexed) {
        if (!target.isPreprocess) continue;
        final step = ancestorData.steps[i];
        if (step.status != DecompositionStepStatus.saved) {
          throw const DecompositionFailure('outputMissing');
        }
        final bytes = await decompositionOutput(ancestor, step);
        if (bytes == null) throw const DecompositionFailure('outputMissing');
        return ImageProcessingSource(
          path: '',
          name: data.sourceName,
          width: data.width,
          height: data.height,
          png: bytes,
          hasTransparency: true,
        );
      }
      return null;
    }
    return null;
  }

  Future<void> execute(TaskItem task, bool Function() cancelled) async {
    final data = await reconcile(task);
    checkBase(data, await decompositionHistory(workspaceId: data.workspaceId));
    if (data.allFinished) return;
    if (data.needsConfirmation) {
      throw DecompositionFailure(
        data.steps.firstWhere((s) => s.needsConfirmation).error ?? 'outcomeUnknown',
      );
    }
    final intent = GenerationRequest.fromTask(task.parameters);
    if (intent == null || intent.modelRowId == null || intent.modelRowId != task.modelDbId) {
      throw const DecompositionFailure('configurationChanged');
    }
    final source = await loadSource(intent, data);
    final run = _DecompositionRun(
      executor: this,
      task: task,
      data: data,
      intent: intent,
      source: source,
      cancelled: cancelled,
    );
    if (data.single && data.mode == ImageProcessingMode.characterParts && data.baseId != null) {
      run.activeSource = await _resolveCleanSource(task, data) ?? source;
    }
    await run.execute();
  }

  void checkBase(ImageDecompositionTaskData data, List<TaskItem> rows) {
    if (data.disposition == DecompositionDisposition.open &&
        approvedDecomposition(rows, data.mode)?.id != data.baseId) {
      throw const DecompositionFailure('baseChanged');
    }
  }
}

/// Shared by the workers of one execution only. A retry gets fresh cancellation,
/// cooldown and checkpoint state even when the queue reuses the executor.
class _DecompositionRun {
  _DecompositionRun({
    required this.executor,
    required this.task,
    required this.data,
    required this.intent,
    required this.source,
    required this.cancelled,
  }) : activeSource = source;

  static const _maxRetriesBeforeAcceptance = 2;

  final ImageDecompositionExecutor executor;
  final TaskItem task;
  final GenerationRequest intent;
  final ImageProcessingSource source;
  final bool Function() cancelled;
  ImageProcessingSource activeSource;
  ImageDecompositionTaskData data;
  final savedLayerBytes = <int, Uint8List>{};
  Future<void> checkpointChain = Future<void>.value();
  Object? fatalError;
  String? lastSkippedError;
  DateTime? backoffUntil;

  // Apply each delta to the last *committed* version, not the snapshot that
  // happened to be current when this worker finished its request.
  Future<void> _checkpoint(int index, DecompositionStep step) {
    final op = checkpointChain.then((_) async {
      final next = data.update(steps: [...data.steps]..[index] = step);
      await executor.saveCheckpoint(task, next);
      data = next;
    });
    checkpointChain = op.then((_) {}, onError: (Object _, StackTrace _) {});
    return op;
  }

  void _extendBackoff(Duration delay) {
    final target = DateTime.now().add(delay);
    if (backoffUntil == null || target.isAfter(backoffUntil!)) {
      backoffUntil = target;
    }
  }

  Future<void> _waitForCooldown() async {
    while (true) {
      if (cancelled()) throw const LLMCancelled();
      if (fatalError != null) return;
      final until = backoffUntil;
      if (until == null) return;
      final remaining = until.difference(DateTime.now());
      if (remaining <= Duration.zero) return;
      await cancellableSleep(remaining, () => cancelled() || fatalError != null);
    }
  }

  Future<void> _runIndex(int index) async {
    final target = data.targets[index];
    var attempt = data.steps[index].attempt;
    for (var retry = 0; ; retry++) {
      if (cancelled()) throw const LLMCancelled();
      if (fatalError != null) return;
      await _waitForCooldown();
      if (cancelled()) throw const LLMCancelled();
      if (fatalError != null) return;
      attempt++;
      final step = DecompositionStep(
        target.slot,
        status: DecompositionStepStatus.sending,
        attempt: attempt,
      );
      final name = executor._decompositionFilename(task.id, step);
      final file = await executor._decompositionFile(name);
      if (cancelled()) throw const LLMCancelled();
      if (fatalError != null) return;
      task.addLog('Image processing slot ${step.slot}, attempt ${step.attempt}.');
      await _checkpoint(index, step);
      if (cancelled()) {
        await _checkpoint(index, DecompositionStep(step.slot, attempt: step.attempt));
        throw const LLMCancelled();
      }
      if (fatalError != null) {
        await _checkpoint(index, DecompositionStep(step.slot, attempt: step.attempt));
        return;
      }
      Uint8List result;
      try {
        result = await executor._imageProcessing.process(
          source: target.isPreprocess ? source : activeSource,
          target: target,
          modelId: intent.modelRowId!,
          cancelled: cancelled,
          correction: target.isPreprocess ? '' : data.correction,
          imageSize: data.imageSize,
          execution: (
            intent: intent,
            routeDigest: data.routeDigest,
            taskId: task.id,
            usageRowId: 'decomposition:${task.id}:${step.slot}:${step.attempt}',
          ),
        );
      } on Object catch (error) {
        final safe = LLMService.isRetryableBeforeAcceptance(error);
        final code = _decompositionError(error, safe);
        await _checkpoint(
          index,
          DecompositionStep(
            step.slot,
            attempt: step.attempt,
            status: code == 'outcomeUnknown'
                ? DecompositionStepStatus.unknown
                : DecompositionStepStatus.failed,
            error: code,
          ),
        );
        final delay = safe && retry < _maxRetriesBeforeAcceptance
            ? LLMService.retryDelayFor(error, retry + 1)
            : null;
        if (delay == null) {
          if (error is! LLMCancelled && !cancelled() && target.optional && !data.single) {
            lastSkippedError = code;
            await _checkpoint(
              index,
              DecompositionStep(
                step.slot,
                attempt: step.attempt,
                status: DecompositionStepStatus.skipped,
                error: code,
              ),
            );
            task.addLog('Optional slot ${step.slot} skipped ($code).');
            return;
          }
          throw DecompositionFailure(code);
        }
        if (cancelled()) throw const LLMCancelled();
        if (fatalError != null) return;
        _extendBackoff(delay);
        task.addLog('Slot ${step.slot} was rejected before acceptance. Retrying after backoff.');
        continue;
      }

      // A response that beat cancellation or a sibling failure is safe to keep.
      await executor.context.media.saveResult(result, file.path, allowFallback: false);
      await _checkpointLayer(index, step, name, result);
      return;
    }
  }

  Future<void> _checkpointLayer(
    int index,
    DecompositionStep step,
    String name,
    Uint8List result,
  ) async {
    final target = data.targets[index];
    LayerQualityReport? quality;
    if (data.mode == ImageProcessingMode.characterParts &&
        !target.isPreprocess &&
        target.partKind != null) {
      try {
        quality = await LayerQualityValidator.validatePart(
          sourcePng: activeSource.png,
          layerPng: result,
          partKind: target.partKind!,
          role: target.role,
          detectedLandmarks: data.landmarksDetected ? data.landmarks : null,
        );
      } on Object catch (error) {
        debugPrint('Layer QA failed for slot ${step.slot}: $error');
      }
      if (target.partKind != CharacterPartKind.generatedDiff) {
        savedLayerBytes[index] = result;
      }
    }
    await _checkpoint(
      index,
      DecompositionStep(
        step.slot,
        status: DecompositionStepStatus.saved,
        attempt: step.attempt,
        output: name,
        quality: quality,
      ),
    );

    if (target.isPreprocess) activeSource = _cleanSource(result);
  }

  ImageProcessingSource _cleanSource(Uint8List bytes) => ImageProcessingSource(
    path: '',
    name: data.sourceName,
    width: data.width,
    height: data.height,
    png: bytes,
    hasTransparency: true,
  );

  Future<void> execute() async {
    int? preprocessIndex;
    final pendingIndices = <int>[];
    for (final (index, target) in data.targets.indexed) {
      final existingStep = data.steps[index];
      if (existingStep.status == DecompositionStepStatus.skipped) {
        lastSkippedError ??= existingStep.error;
        continue;
      }
      if (existingStep.status == DecompositionStepStatus.saved) {
        if (target.isPreprocess) {
          final bytes = await executor.decompositionOutput(task, existingStep);
          if (bytes == null) throw const DecompositionFailure('outputMissing');
          activeSource = _cleanSource(bytes);
        }
        continue;
      }
      if (target.isPreprocess) {
        preprocessIndex = index;
      } else {
        pendingIndices.add(index);
      }
    }

    if (preprocessIndex != null) {
      await _runIndex(preprocessIndex);
    }
    if (pendingIndices.isNotEmpty) {
      await _runWorkers(pendingIndices);
    }
    if (fatalError != null) throw fatalError!;
    if (cancelled()) throw const LLMCancelled();
    if (data.savedNonPreprocessCount == 0) {
      throw DecompositionFailure(lastSkippedError ?? 'generationFailed');
    }
    if (data.mode == ImageProcessingMode.characterParts &&
        !data.single &&
        activeSource.hasTransparency) {
      await _validateCoverage();
    }
  }

  Future<void> _runWorkers(List<int> pendingIndices) async {
    final workerCount = data.concurrency.clamp(1, pendingIndices.length);
    var cursor = 0;
    Future<void> worker() async {
      while (true) {
        if (cancelled()) {
          fatalError ??= const LLMCancelled();
          return;
        }
        if (fatalError != null || cursor >= pendingIndices.length) return;
        final index = pendingIndices[cursor++];
        try {
          await _runIndex(index);
        } on Object catch (error) {
          fatalError ??= error;
          return;
        }
      }
    }

    if (workerCount == 1) {
      await worker();
    } else {
      await Future.wait(List.generate(workerCount, (_) => worker()));
    }
  }

  Future<void> _validateCoverage() async {
    final layerPngs = <Uint8List>[];
    for (final (index, target) in data.targets.indexed) {
      final step = data.steps[index];
      if (step.status != DecompositionStepStatus.saved ||
          target.isPreprocess ||
          target.partKind == CharacterPartKind.generatedDiff) {
        continue;
      }
      final bytes = savedLayerBytes[index] ?? await executor.decompositionOutput(task, step);
      if (bytes != null) layerPngs.add(bytes);
    }
    if (layerPngs.isNotEmpty) {
      try {
        final coverage = await LayerQualityValidator.validateCompositeCoverage(
          sourcePng: activeSource.png,
          sourceHasTransparency: activeSource.hasTransparency,
          layerPngs: layerPngs,
        );
        if (coverage != null) {
          await checkpointChain;
          final next = data.update(compositeCoverage: coverage);
          await executor.saveCheckpoint(task, next);
          data = next;
        }
      } on Object catch (error) {
        debugPrint('Composite coverage QA failed for ${task.id}: $error');
      }
    }
  }

  String _decompositionError(Object error, bool safe) => switch (error) {
    ImageProcessingFailure() => error.name,
    LLMConfigException() || LLMApiException(statusCode: 409) => 'configurationChanged',
    AiConsentRequired() => 'consentRequired',
    LLMApiException(isContentBlocked: true) => 'contentBlocked',
    LLMApiException(statusCode: 400 || 401 || 402 || 403 || 404 || 413 || 422 || 429) =>
      taskFailure(error)['code'] as String,
    _ => safe ? 'connectionFailed' : 'outcomeUnknown',
  };
}
