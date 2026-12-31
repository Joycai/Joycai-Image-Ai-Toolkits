part of 'task_queue_service.dart';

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

extension ImageDecompositionQueue on TaskQueueService {
  bool isDecompositionExecuting(String id) =>
      _taskRuns.containsKey(id) && _queuedTask(id)?.type == TaskType.imageDecomposition;
  Future<T> _serializeDecomposition<T>(Future<T> Function() operation) {
    final next = _decompositionSerial.then((_) => operation());
    _decompositionSerial = next.then((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<TaskItem?> decompositionTask(String id) async {
    final task = queue.where((task) => task.id == id).firstOrNull ?? await _tasks.getTask(id);
    return task?.type == TaskType.imageDecomposition ? task : null;
  }

  Future<TaskItem?> _decompositionTaskForAction(String id) async {
    final live = queue.where((task) => task.id == id).firstOrNull;
    if (live != null) return live.type == TaskType.imageDecomposition ? live : null;
    return decompositionTask(id);
  }

  Future<List<TaskItem>> decompositionHistory({String? workspaceId}) async {
    await ready;
    return _tasks.getDecompositions(workspaceId: workspaceId);
  }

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

  Future<String> submitDecomposition({
    required ImageProcessingSource source,
    required ImageProcessingMode mode,
    required int modelId,
    required List<ImageProcessingTarget> targets,
    String correction = '',
    String? workspaceId,
    String? baseId,
    bool single = false,
    ImageProcessingSize imageSize = ImageProcessingSize.s2k,
    bool removeBgFirst = false,
    int concurrency = 1,
    CharacterPartPreset? characterPreset,
    CharacterLandmarks? landmarks,
    bool landmarksDetected = false,
  }) => _serializeDecomposition(() async {
    await ready;
    if (mode == ImageProcessingMode.characterParts &&
        targets.where((target) => !target.isPreprocess).length > maxEnabledCharacterParts) {
      throw const FormatException('Too many enabled character parts');
    }
    final workspace = workspaceId ?? decompositionWorkspaceId(source);
    final rows = await decompositionHistory(workspaceId: workspace);
    final existing = rows
        .where(
          (t) => (!t.isTerminal || isDecompositionExecuting(t.id)) && t.decomposition?.mode == mode,
        )
        .firstOrNull;
    if (existing != null) throw const DecompositionFailure('alreadyRunning');
    if (approvedDecomposition(rows, mode)?.id != baseId) {
      throw const DecompositionFailure('baseChanged');
    }
    if (baseId != null &&
        rows.where((t) => t.id == baseId).first.decomposition?.sourceDigest !=
            decompositionSourceDigest(source)) {
      throw const DecompositionFailure('inputChanged');
    }
    final (intent, route) = await _decompositionIntent(modelId, source, mode, imageSize: imageSize);
    final data = ImageDecompositionTaskData(
      workspaceId: workspace,
      sourceDigest: decompositionSourceDigest(source),
      sourceName: source.name,
      width: source.width,
      height: source.height,
      routeDigest: route,
      mode: mode,
      targets: targets,
      correction: correction.trim(),
      baseId: baseId,
      single: single,
      imageSize: imageSize,
      removeBgFirst: removeBgFirst,
      concurrency: concurrency,
      characterPreset: characterPreset,
      landmarks: landmarks,
      landmarksDetected: landmarksDetected,
    );
    final id = _uuid.v4();
    await addTask(
      [],
      modelId,
      {GenerationRequest.taskKey: intent.toJson(), ImageDecompositionTaskData.key: data.toJson()},
      type: TaskType.imageDecomposition,
      useStream: false,
      id: id,
    );
    return id;
  });

  Future<(GenerationRequest, String)> _decompositionIntent(
    int modelId,
    ImageProcessingSource source,
    ImageProcessingMode mode, {
    ImageProcessingSize imageSize = ImageProcessingSize.s2k,
  }) async {
    final model = (await _db.getModels()).where((model) => model.id == modelId).firstOrNull;
    final channelId = model?.channelId;
    final channel = channelId == null ? null : await _db.getChannel(channelId);
    if (model == null || channel == null) {
      throw const DecompositionFailure('configurationChanged');
    }
    final route = RoutedChannel.forModel(channel, model);
    final profile = await GenerationProfileStore.read(_db, modelId);
    final config = LLMModelConfig(
      modelId: model.modelId,
      id: modelId,
      channelId: channelId,
      channelType: route.channelType,
      endpoint: route.endpoint,
      apiKey: channel.apiKey,
      tag: model.tag,
      wireProtocol: route.wireProtocol,
      faceBases: route.faceBases,
      generationProfile: profile,
    );
    final dispatcher = LLMDispatcher();
    if (route.missing || !dispatcher.imageProcessingModes(config).contains(mode)) {
      throw const DecompositionFailure('configurationChanged');
    }
    final schema = LLMDispatcher.generationSchemaFor(
      channelType: route.channelType,
      modelId: model.modelId,
      tag: model.tag,
      wireProtocol: route.wireProtocol,
      profile: profile,
    );
    return (
      GenerationRequest(
        prompt: '',
        operation: GenerationOperation.editImage,
        values: {
          'outputFormat': const GenerationValue(GenerationValueKind.choice, 'png'),
          'imageSize': GenerationValue(GenerationValueKind.choice, imageSize.apiValue),
        },
        media: [GenerationMedia(GenerationMediaRole.source, source.path)],
        modelId: model.modelId,
        modelRowId: modelId,
        channelRowId: channelId,
        channelType: route.channelType,
        protocolId: schema.protocol?.id,
        profileId: schema.profileId,
      ),
      dispatcher.imageProcessingRouteDigest(config),
    );
  }

  Future<ImageProcessingSource> _loadDecompositionSource(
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

  Future<ImageProcessingSource> decompositionSource(TaskItem task) => _loadDecompositionSource(
    GenerationRequest.fromTask(task.parameters)!,
    task.readDecomposition(),
  );

  Future<ImageProcessingSource> loadDecompositionSource(String path) =>
      _imageProcessing.loadSource(path);

  Future<void> relinkDecomposition(String id, ImageProcessingSource source) =>
      _serializeDecomposition(() async {
        final task = await decompositionTask(id);
        if (task == null || !task.isTerminal || _taskRuns.containsKey(id)) return;
        final data = task.readDecomposition();
        if (data.sourceDigest != decompositionSourceDigest(source)) {
          throw const DecompositionFailure('inputChanged');
        }
        final old = GenerationRequest.fromTask(task.parameters)!;
        final json = old.toJson();
        json['media'] = [GenerationMedia(GenerationMediaRole.source, source.path).toJson()];
        var parameters = {...task.parameters, GenerationRequest.taskKey: json};
        if (_preserveTaskInputs) {
          parameters = (await snapshotTaskMedia(
            [],
            parameters,
            task.type,
            storage: _media,
          )).parameters;
        }
        await _loadDecompositionSource(GenerationRequest.fromTask(parameters)!, data);
        final previous = task.parameters[GenerationRequest.taskKey];
        task.parameters[GenerationRequest.taskKey] = parameters[GenerationRequest.taskKey];
        try {
          await _db.saveTask(task);
        } on Object {
          task.parameters[GenerationRequest.taskKey] = previous;
          rethrow;
        }
        _notify();
      });

  String _decompositionFilename(String id, DecompositionStep step) {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('Invalid image decomposition task ID');
    }
    return '${id}_${step.slot}_${step.attempt}.png';
  }

  Future<File> _decompositionFile(String name) async =>
      File(p.join((await _media.decompositionDirectory()).path, name));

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

  Future<void> _saveDecomposition(TaskItem task, ImageDecompositionTaskData data) async {
    final previous = task.parameters[ImageDecompositionTaskData.key];
    final encoded = data.toJson();
    task.parameters[ImageDecompositionTaskData.key] = encoded;
    // saveTask snapshots the row synchronously. Keep the previous checkpoint
    // visible to readers during the write.
    final Future<void> saved;
    try {
      saved = _db.saveTask(task);
    } finally {
      task.parameters[ImageDecompositionTaskData.key] = previous;
    }
    await saved;
    task.parameters[ImageDecompositionTaskData.key] = encoded;
    task.progress = data.finished / data.steps.length;
    _emit(task.id, TaskEventType.progress, task.progress);
    _notify();
  }

  Future<ImageDecompositionTaskData> _reconcileDecomposition(TaskItem task) async {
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
    await _saveDecomposition(task, updated);
    return updated;
  }

  Future<void> _retryDecomposition(String id, {required bool confirmResend}) async {
    if (_queuedTask(id) case final task? when !task.isTerminal) return;
    await _taskRuns[id]?.done.future;
    await _serializeDecomposition(() async {
      final task = await decompositionTask(id);
      if (_disposed || task == null || !task.isTerminal || _taskRuns.containsKey(id)) return;
      final original = task.decomposition;
      if (original == null || original.disposition == DecompositionDisposition.discarded) return;
      final data = await _reconcileDecomposition(task);
      if (task.status == TaskStatus.completed && data.allFinished) return;
      final rows = await decompositionHistory(workspaceId: data.workspaceId);
      if (rows.any(
        (row) =>
            row.id != id &&
            row.decomposition?.mode == data.mode &&
            (!row.isTerminal || isDecompositionExecuting(row.id)),
      )) {
        throw const DecompositionFailure('alreadyRunning');
      }
      _checkDecompositionBase(data, rows);
      if (data.needsConfirmation && !confirmResend) {
        throw const DecompositionFailure('confirmationRequired');
      }
      // Stage permission and the pending status in a single write. The live
      // task stays terminal until both are durable.
      final pending = TaskItem.fromMap(task.toMap());
      // Persisted permission covers this one resend. A subsequent interruption
      // leaves a new sending checkpoint and requires a fresh confirmation.
      if (data.needsConfirmation) {
        pending.parameters[ImageDecompositionTaskData.key] = data
            .update(
              steps: [
                for (final step in data.steps)
                  if (step.needsConfirmation)
                    DecompositionStep(step.slot, attempt: step.attempt)
                  else
                    step,
              ],
            )
            .toJson();
      }
      _prepareRequeue(pending);
      await _db.saveTask(pending);
      final index = queue.indexWhere((task) => task.id == id);
      _setQueue(
        index < 0 ? [...queue, pending] : [...queue]
          ..[index] = pending,
      );
      _notify();
      _attemptNextExecution();
    });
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

  Future<void> _runDecomposition(TaskItem task) async {
    var data = await _reconcileDecomposition(task);
    _checkDecompositionBase(data, await decompositionHistory(workspaceId: data.workspaceId));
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
    final cancelled = _cancellationProbe(task);
    final source = await _loadDecompositionSource(intent, data);
    var activeSource = source;
    if (data.single && data.mode == ImageProcessingMode.characterParts && data.baseId != null) {
      final clean = await _resolveCleanSource(task, data);
      if (clean != null) activeSource = clean;
    }
    var checkpointChain = Future<void>.value();
    final savedLayerBytes = <int, Uint8List>{};
    Future<void> checkpoint(int index, DecompositionStep step) {
      final op = checkpointChain.then((_) async {
        final next = data.update(steps: [...data.steps]..[index] = step);
        await _saveDecomposition(task, next);
        data = next;
      });
      checkpointChain = op.then((_) {}, onError: (Object _, StackTrace _) {});
      return op;
    }

    Object? fatalError;
    String? lastSkippedError;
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
        if (fatalError != null) return;
        final until = backoffUntil;
        if (until == null) return;
        final remaining = until.difference(DateTime.now());
        if (remaining <= Duration.zero) return;
        await cancellableSleep(remaining, () => cancelled() || fatalError != null);
      }
    }

    Future<void> runIndex(int index) async {
      final target = data.targets[index];
      var attempt = data.steps[index].attempt;
      for (var retry = 0; ; retry++) {
        if (cancelled()) throw const LLMCancelled();
        if (fatalError != null) return;
        await waitForCooldown();
        if (cancelled()) throw const LLMCancelled();
        if (fatalError != null) return;
        attempt++;
        final step = DecompositionStep(
          target.slot,
          status: DecompositionStepStatus.sending,
          attempt: attempt,
        );
        final name = _decompositionFilename(task.id, step);
        final file = await _decompositionFile(name);
        if (cancelled()) throw const LLMCancelled();
        if (fatalError != null) return;
        task.addLog('Image processing slot ${step.slot}, attempt ${step.attempt}.');
        await checkpoint(index, step);
        if (cancelled()) {
          await checkpoint(index, DecompositionStep(step.slot, attempt: step.attempt));
          throw const LLMCancelled();
        }
        if (fatalError != null) {
          await checkpoint(index, DecompositionStep(step.slot, attempt: step.attempt));
          return;
        }
        Uint8List result;
        try {
          result = await _imageProcessing.process(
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
          await checkpoint(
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
          final delay = safe && retry < 2 ? LLMService.retryDelayFor(error, retry + 1) : null;
          if (delay == null) {
            if (error is! LLMCancelled && !cancelled() && target.optional && !data.single) {
              lastSkippedError = code;
              await checkpoint(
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
          extendBackoff(delay);
          task.addLog('Slot ${step.slot} was rejected before acceptance. Retrying after backoff.');
          continue;
        }
        // A full response that beat cancellation or a sibling failure is still
        // safe to keep. No subsequent request can start once stopping.
        await _media.saveResult(result, file.path, allowFallback: false);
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
        await checkpoint(
          index,
          DecompositionStep(
            step.slot,
            status: DecompositionStepStatus.saved,
            attempt: step.attempt,
            output: name,
            quality: quality,
          ),
        );
        if (target.isPreprocess) {
          activeSource = ImageProcessingSource(
            path: '',
            name: data.sourceName,
            width: data.width,
            height: data.height,
            png: result,
            hasTransparency: true,
          );
        }
        return;
      }
    }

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
          final bytes = await decompositionOutput(task, existingStep);
          if (bytes == null) throw const DecompositionFailure('outputMissing');
          activeSource = ImageProcessingSource(
            path: '',
            name: data.sourceName,
            width: data.width,
            height: data.height,
            png: bytes,
            hasTransparency: true,
          );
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
      await runIndex(preprocessIndex);
    }
    if (pendingIndices.isNotEmpty) {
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
            await runIndex(index);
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
    if (fatalError != null) throw fatalError!;
    if (cancelled()) throw const LLMCancelled();
    if (data.savedNonPreprocessCount == 0) {
      throw DecompositionFailure(lastSkippedError ?? 'generationFailed');
    }
    if (data.mode == ImageProcessingMode.characterParts &&
        !data.single &&
        activeSource.hasTransparency) {
      final layerPngs = <Uint8List>[];
      for (final (index, target) in data.targets.indexed) {
        final step = data.steps[index];
        if (step.status != DecompositionStepStatus.saved ||
            target.isPreprocess ||
            target.partKind == CharacterPartKind.generatedDiff) {
          continue;
        }
        final bytes = savedLayerBytes[index] ?? await decompositionOutput(task, step);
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
            await _saveDecomposition(task, next);
            data = next;
          }
        } on Object catch (error) {
          debugPrint('Composite coverage QA failed for ${task.id}: $error');
        }
      }
    }
  }

  void _checkDecompositionBase(ImageDecompositionTaskData data, List<TaskItem> rows) {
    if (data.disposition == DecompositionDisposition.open &&
        approvedDecomposition(rows, data.mode)?.id != data.baseId) {
      throw const DecompositionFailure('baseChanged');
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

  void _completeDecomposition(TaskItem task) {
    final data = task.readDecomposition();
    if (data.initial && data.disposition == DecompositionDisposition.open) {
      _markAdopted(task, data);
    }
  }

  void _markAdopted(TaskItem task, ImageDecompositionTaskData data) {
    task.parameters[ImageDecompositionTaskData.key] = data
        .update(disposition: DecompositionDisposition.adopted)
        .toJson();
    task.parameters['decompositionAdoptedAt'] = DateTime.now().toIso8601String();
  }

  Future<void> adoptDecomposition(String id) => _serializeDecomposition(() async {
    final task = await decompositionTask(id);
    if (task == null || task.status != TaskStatus.completed || _taskRuns.containsKey(id)) {
      return;
    }
    final data = await _reconcileDecomposition(task);
    if (data.disposition != DecompositionDisposition.open) return;
    if (!data.allFinished ||
        !data.steps.indexed.any(
          (entry) =>
              entry.$2.status == DecompositionStepStatus.saved &&
              !data.targets[entry.$1].isPreprocess,
        )) {
      throw const DecompositionFailure('outputMissing');
    }
    final rows = await decompositionHistory(workspaceId: data.workspaceId);
    _checkDecompositionBase(data, rows);
    final before = Map<String, dynamic>.of(task.parameters);
    _markAdopted(task, data);
    try {
      await _db.saveTask(task);
    } on Object {
      task.parameters
        ..clear()
        ..addAll(before);
      rethrow;
    }
    _notify();
  });

  Future<void> discardDecomposition(String id) => _serializeDecomposition(() async {
    final task = await decompositionTask(id);
    final data = task?.decomposition;
    if (task == null ||
        data == null ||
        !task.isTerminal ||
        _taskRuns.containsKey(id) ||
        data.disposition != DecompositionDisposition.open) {
      return;
    }
    await _saveDecomposition(
      task,
      data.update(
        disposition: DecompositionDisposition.discarded,
        steps: [for (final step in data.steps) DecompositionStep(step.slot, attempt: step.attempt)],
      ),
    );
    await _deleteDecompositionFiles(task.id);
  });

  Future<void> _removeDecomposition(String id) => _serializeDecomposition(() async {
    final task = await decompositionTask(id);
    if (task == null || !task.canRemove || _taskRuns.containsKey(id)) return;
    final data = task.decomposition;
    if (data != null && data.disposition != DecompositionDisposition.discarded) {
      final rows = await decompositionHistory(workspaceId: data.workspaceId);
      final referenced = rows.any(
        (row) =>
            row.id != id &&
            row.decomposition?.baseId == id &&
            row.decomposition?.disposition != DecompositionDisposition.discarded,
      );
      final keep =
          referenced ||
          approvedDecomposition(rows, data.mode)?.id == id ||
          data.disposition == DecompositionDisposition.open;
      if (keep) {
        task.parameters['decompositionHistoryHidden'] = true;
        await _db.saveTask(task);
      } else {
        await _db.deleteTask(id);
        await _deleteDecompositionFiles(id);
      }
    } else {
      await _db.deleteTask(id);
      await _deleteDecompositionFiles(id);
    }
    _setQueue(queue.where((t) => t.id != id));
    _notify();
  });

  Future<void> _deleteDecompositionFiles(String id) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) return;
    try {
      final root = await _media.decompositionDirectory();
      await for (final file in root.list(followLinks: false)) {
        if (file is File && p.basename(file.path).startsWith('${id}_')) await file.delete();
      }
    } on FileSystemException catch (error) {
      debugPrint('Could not clean up image processing media: $error');
    }
  }

  Future<void> _cleanOrphanedDecompositionFiles() async {
    try {
      // Tests and in-memory stores may have no private media until first use.
      final root = await _media.existingDecompositionDirectory();
      if (root == null) return;
      final rows = {for (final task in await _tasks.getDecompositions()) task.id: task};
      final pattern = RegExp(
        r'^([a-f0-9-]{36})_([0-9]+)_([0-9]+)\.png(\.[a-f0-9-]{36}\.partial)?$',
      );
      await for (final file in root.list(followLinks: false)) {
        if (file is! File) continue;
        final match = pattern.firstMatch(p.basename(file.path));
        if (match == null) continue;
        final owner = rows[match[1]];
        final data = owner?.decomposition;
        // Keep files from a newer document version. Every understood row
        // may still recover the atomically renamed output for its last send.
        if (owner != null && data == null) continue;
        final slot = int.parse(match[2]!);
        final attempt = int.parse(match[3]!);
        if (match[4] == null &&
            data != null &&
            data.disposition != DecompositionDisposition.discarded &&
            data.steps.any((s) => s.slot == slot && s.attempt == attempt)) {
          continue;
        }
        await file.delete();
      }
    } on Object catch (error) {
      debugPrint('Image processing media cleanup deferred: $error');
    }
  }
}
