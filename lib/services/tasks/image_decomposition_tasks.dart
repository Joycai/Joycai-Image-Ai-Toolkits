part of 'task_queue_service.dart';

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

  static TaskItem? approvedDecomposition(Iterable<TaskItem> rows, ImageProcessingMode mode) =>
      ImageDecompositionExecutor.approvedDecomposition(rows, mode);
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

  Future<ImageProcessingSource> decompositionSource(TaskItem task) => _decomposition.loadSource(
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
        await _decomposition.loadSource(GenerationRequest.fromTask(parameters)!, data);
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

  Future<Uint8List?> decompositionOutput(TaskItem task, DecompositionStep step) =>
      _decomposition.decompositionOutput(task, step);
  Future<bool> decompositionOutputAvailable(TaskItem task, DecompositionStep step) =>
      _decomposition.decompositionOutputAvailable(task, step);
  Future<String?> decompositionOutputPath(TaskItem task, DecompositionStep step) =>
      _decomposition.decompositionOutputPath(task, step);
  Future<Uint8List?> decompositionCleanSourceBytes(TaskItem task) =>
      _decomposition.decompositionCleanSourceBytes(task);
  Future<void> _retryDecomposition(String id, {required bool confirmResend}) async {
    if (_queuedTask(id) case final task? when !task.isTerminal) return;
    await _taskRuns[id]?.done.future;
    await _serializeDecomposition(() async {
      final task = await decompositionTask(id);
      if (_disposed || task == null || !task.isTerminal || _taskRuns.containsKey(id)) return;
      final original = task.decomposition;
      if (original == null || original.disposition == DecompositionDisposition.discarded) return;
      final data = await _decomposition.reconcile(task);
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
      _decomposition.checkBase(data, rows);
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
    final data = await _decomposition.reconcile(task);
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
    _decomposition.checkBase(data, rows);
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
    await _decomposition.saveCheckpoint(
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
