part of 'task_queue_service.dart';

extension _ImageDecompositionExecutor on TaskQueueService {
  Future<void> _executeImageDecompositionTask(TaskItem task) => _runDecomposition(task);
}

/// Overall bound on a video job: every poll, and the download after it.
const Duration _videoJobDeadline = Duration(minutes: 30);
const _videoJobOriginKey = 'video_job_origin';
final _videoOriginFormat = RegExp(r'^v1:[a-f0-9]{64}$');

/// The least time a finished job's download gets, even at the very end of
/// [_videoJobDeadline] — the job is already billed in full.
const Duration _videoDownloadFloor = Duration(minutes: 2);

/// Poll pacing for video jobs: first poll at once, then a mild backoff from
/// 7 s to a 20 s ceiling (it was a flat, uninterruptible 10 s).
Duration _videoPollInterval(int pollsSoFar) => Duration(seconds: math.min(5 + pollsSoFar * 2, 20));

Map<String, dynamic> _compressReferenceInIsolate(Map<String, dynamic> input) {
  final result = ImageCompressor.compress(input['bytes'] as Uint8List, input['mimeType'] as String);
  return {'bytes': result.bytes, 'mimeType': result.mimeType};
}

/// Why an image task that ran to the end still failed, or null when at least
/// one image was saved.
///
/// Zero results is a failure, not an empty success: a chat-surface image
/// model that answers in prose (a refusal, "I can't draw that", a question
/// back) returns HTTP 200 with no image, and the queue used to mark that task
/// completed with nothing in the gallery. The model's own words are the only
/// explanation the user gets, so they travel in the message.
@visibleForTesting
String? imageTaskFailure({
  required int received,
  required int unrecognised,
  required String reply,
}) {
  if (received > 0 && unrecognised < received) return null;
  final trimmed = reply.trim();
  final said = trimmed.isEmpty
      ? ''
      : ' Model said: ${trimmed.length > 500 ? '${trimmed.substring(0, 500)}…' : trimmed}';
  if (received == 0) return 'The model returned no image.$said';
  return 'None of the $received returned result(s) is a '
      'recognisable image; nothing was saved.$said';
}

/// Per-task-type execution logic for [TaskQueueService].
///
/// Implemented as a `part of` extension so it can use the service's private
/// members (`_emit`, `_queue`, callbacks) while keeping the queue-management
/// core file focused on scheduling and lifecycle.
extension TaskExecutors on TaskQueueService {
  Future<bool> _shouldUseStream(TaskItem task) async {
    if (!task.useStream) return false;
    if (task.modelDbId == null) return true; // Fallback for legacy

    final models = await _db.getModels();
    final model = models.cast<LLMModel?>().firstWhere(
      (m) => m?.id == task.modelDbId,
      orElse: () => null,
    );

    if (model != null) {
      if (!model.supportsStream) {
        task.addLog('Model does not support streaming. Falling back to standard request.');
        return false;
      }
    }
    return true;
  }

  /// Builds a reference-image attachment, optionally pre-compressing it when
  /// the user opted in via the workbench "compress reference images" toggle
  /// (`task.parameters['compressReferenceImages']`). [referenceType] is
  /// preserved either way so Veo instance placement (first/last frame vs
  /// asset) keeps working on the compressed bytes.
  Future<LLMAttachment> _buildReferenceAttachment(
    TaskItem task,
    String path, {
    LLMReferenceType referenceType = LLMReferenceType.media,
  }) async {
    final mimeType = _getMimeType(path);
    if (task.parameters['compressReferenceImages'] != true || task.generationSourceNeedsAlpha) {
      return LLMAttachment.fromFile(File(path), mimeType, referenceType: referenceType);
    }
    final raw = await File(path).readAsBytes();
    if (raw.length <= ImageCompressor.maxBytes) {
      return LLMAttachment.fromFile(File(path), mimeType, referenceType: referenceType);
    }
    final compressed = await compute(_compressReferenceInIsolate, {
      'bytes': raw,
      'mimeType': mimeType,
    });
    return LLMAttachment.fromBytes(
      compressed['bytes'] as Uint8List,
      compressed['mimeType'] as String,
      referenceType: referenceType,
    );
  }

  Future<void> _executeImageProcessTask(TaskItem task) async {
    final run = _taskRuns[task.id]!;
    final cancelled = _cancellationProbe(task);
    task.addLog('Start processing with model: ${task.modelDbId ?? task.modelId}');

    final outputDir = await _getEffectiveOutputDir(task);

    final resumeJob = task.operationName == null
        ? null
        : ImageJob.fromJson(task.parameters[ImageJob.taskKey]);
    if (task.operationName != null &&
        (resumeJob == null ||
            resumeJob.id != task.operationName ||
            task.operationSurface != ImageJob.surface)) {
      throw LLMJobAbandoned(task.operationName!, 'Image task recovery data is missing.');
    }
    final attachments = resumeJob != null
        ? <LLMAttachment>[]
        : await Future.wait(
            task.generationImagePaths.map((path) => _buildReferenceAttachment(task, path)),
          );

    final messages = [
      LLMMessage(
        role: LLMRole.user,
        content: task.generationOptions['prompt'] ?? '',
        attachments: attachments,
      ),
    ];

    final actualUseStream = resumeJob == null && await _shouldUseStream(task);

    // A fresh map, not a mutation of task.parameters: the probe is a function
    // value and task.parameters is persisted as JSON. Only the async image
    // task loop reads it — a cancelled task stops polling within ~1 s instead
    // of riding the job out.
    final requestOptions = <String, dynamic>{
      ...task.generationOptions,
      ImageJob.resumeKey: ?resumeJob,
      ImageJob.callbackKey: (ImageJob job) async {
        if (!identical(_taskRuns[task.id], run) || run.finishing) return;
        task.operationName = job.id;
        task.operationSurface = ImageJob.surface;
        task.parameters[ImageJob.taskKey] = job.toJson();
        await _db.saveTask(task);
        _notify();
      },
      ...GenerationExecutionContext(isCancelled: cancelled).legacyOptions,
    };

    var received = 0;
    var unrecognised = 0;
    final reply = StringBuffer();
    final prefix = FileUtils.safeFilenamePrefix(
      '${task.parameters['imagePrefix'] ?? 'result'}',
      fallback: 'result',
    );
    // One decomposition per request: every layer this run saves shares it.
    final layerSetId = '${task.id}_${DateTime.now().millisecondsSinceEpoch}';
    Future<void> save(Uint8List bytes, [GeneratedImageLayer? layer]) async {
      final i = received++;
      // Refused rather than defaulted to `.png`: bytes no image format
      // recognises are an HTML error page or a truncated body, and writing
      // them out put an unopenable file in the gallery under a success.
      if (imageMimeFromBytes(bytes) == null) {
        unrecognised++;
        task.warnings.add('An invalid image returned by the provider was skipped.');
        task.addLog(
          'Warning: result ${i + 1} is not a recognisable image '
          '(${bytes.length} bytes) and was not saved.',
        );
        return;
      }
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      // Named by what the bytes are, not by what any header claimed. Relays
      // have returned JPEG under `mimeType: image/png`, and `b64_json`
      // carries no type at all — every result used to be written as `.png`
      // regardless.
      final suffix = task.parameters['origin'] == 'mcp' ? '_${_uuid.v4()}' : '';
      final fileName = '${prefix}_${timestamp}_$i$suffix${imageExtensionFromBytes(bytes)}';
      final preferredPath = p.join(outputDir, fileName);
      final saved = await _media.saveResult(
        bytes,
        preferredPath,
        allowFallback: Platform.isMacOS || Platform.isIOS,
      );
      if (saved.path != preferredPath) {
        task.warnings.add('Output became unavailable; the result was saved in app storage.');
      }
      final file = task.parameters['origin'] == 'mcp'
          ? File(await saved.resolveSymbolicLinks())
          : saved;
      final filePath = file.path;
      task.resultPaths.add(filePath);
      await saveGenerationResultText(task, filePath);
      if (layer != null) await _recordLayer(task, filePath, layerSetId, layer);
      // Persist every delivered image before exposing it outside the executor.
      await _db.saveTask(task);
      if (cancelled()) return;
      _emit(task.id, TaskEventType.imageResult, filePath);
      task.addLog('Saved result image to: $filePath');

      onTaskCompleted?.call(file);
    }

    if (actualUseStream) {
      final stream = _llm.requestStream(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        contextId: task.id,
        options: requestOptions,
      );

      await for (final chunk in stream) {
        if (cancelled()) break;

        if (chunk.textPart != null) {
          reply.write(chunk.textPart);
          _emit(task.id, TaskEventType.textChunk, chunk.textPart);
          task.addLog('AI: ${chunk.textPart}');
          refreshQueue();
        }

        if (chunk.imagePreview != null && imageMimeFromBytes(chunk.imagePreview!) != null) {
          task.imagePreview = chunk.imagePreview;
          _emit(task.id, TaskEventType.imagePreview);
          refreshQueue();
        }

        // Saved the moment it arrives, not when the stream ends: on a route
        // that streams images one by one (Seedream on Ark) the first of a
        // group lands minutes before the last, and one that fails late no
        // longer takes the finished — and billed — ones with it.
        if (chunk.imagePart != null) {
          task.imagePreview = null;
          task.addLog('Received image chunk.');
          await save(chunk.imagePart!, chunk.imageLayer);
          refreshQueue();
        }
      }
    } else {
      final response = await _llm.request(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        options: requestOptions,
        useStream: false,
      );

      if (cancelled()) return;
      if (response.text.isNotEmpty) {
        reply.write(response.text);
        _emit(task.id, TaskEventType.textChunk, response.text);
        task.addLog('AI: ${response.text}');
      }

      for (final (i, bytes) in response.generatedImages.indexed) {
        if (cancelled()) break;
        await save(bytes, i < response.imageLayers.length ? response.imageLayers[i] : null);
      }
    }

    task.addLog('LLM Task finished.');

    if (cancelled()) return;

    final failure = imageTaskFailure(
      received: received,
      unrecognised: unrecognised,
      reply: reply.toString(),
    );
    if (failure != null) throw ImageGenerationFailure(failure);
  }

  /// Records where a saved decomposition file belongs, so the layer canvas
  /// can stack it back. Before the result event, so a gallery refreshed by
  /// that event already sees the row. A failure costs the placement, never
  /// the image: it is logged and the task carries on.
  Future<void> _recordLayer(
    TaskItem task,
    String path,
    String setId,
    GeneratedImageLayer layer,
  ) async {
    try {
      await ImageLayerRepository(db: _db).save(
        ImageLayer(
          path: path,
          setId: setId,
          zIndex: layer.zIndex,
          name: layer.name,
          description: layer.description,
          box: layer.box,
        ),
      );
      task.addLog(
        layer.zIndex == 0
            ? 'Layer decomposition: saved the base.'
            : 'Layer decomposition: saved layer ${layer.zIndex}'
                  '${layer.name == null ? '' : ' (${layer.name})'} at ${layer.box}.',
      );
    } catch (e) {
      task.addLog(
        'Warning: could not record layer ${layer.zIndex} of '
        '$path — the image is saved, its placement is not ($e).',
      );
    }
  }

  /// Prompt refinement.
  ///
  /// Two modes:
  ///  * `parameters['sessionId']` present — one turn of the interactive
  ///    [PromptOptimizerAgent]; the conversation lives in the in-memory
  ///    session, images are attached on demand via tool calls.
  ///  * Otherwise — legacy one-shot refinement (kept for tasks restored from
  ///    the database).
  Future<void> _executePromptRefineTask(TaskItem task) async {
    final cancelled = _cancellationProbe(task);
    final sessionId = task.parameters['sessionId'] as String?;
    if (sessionId != null) {
      final session = PromptOptimizerAgent.sessions[sessionId];
      if (session == null) {
        throw Exception(
          'Optimizer session is no longer available '
          '(it does not survive an app restart). Start a new conversation.',
        );
      }

      task.addLog(
        'Start assistant agent turn (${task.imagePaths.length} reference images, mode: ${session.mode.name}).',
      );

      // Per-model agent settings, resolved in one lookup: force viewing every
      // reference image, and the context window that budgets the turn.
      bool forceViewAll = false;
      bool acceptsImageInput = true;
      int? contextWindow;
      if (task.modelDbId != null) {
        final models = await _db.getModels();
        final model = models.cast<LLMModel?>().firstWhere(
          (m) => m?.id == task.modelDbId,
          orElse: () => null,
        );
        forceViewAll = model?.forceViewAllImages ?? false;
        contextWindow = model?.contextWindow;
        if (model != null) {
          // Layer-3 read: text-only models must not be offered image tools.
          acceptsImageInput = ModelDescriptor.of(model.modelId).acceptsImageInput;
        }
      }

      final contextRatio =
          double.tryParse(
            await _db.getSetting(PromptOptimizerAgent.contextRatioSettingKey) ?? '',
          ) ??
          PromptOptimizerAgent.defaultContextRatio;

      // Knowledge sub-agent opt-in (Settings, default off). Read here and
      // passed down so the agent stays free of app-state coupling.
      var kbSubAgentEnabled =
          (await _db.getSetting(PromptOptimizerAgent.kbSubAgentSettingKey) ?? 'false') == 'true';

      // Dedicated sub-agent model binding: absent = follow the session's
      // model. "Enabled" is not "available" (the playbook's double-loss
      // trap): a binding pointing at a deleted model disables delegation for
      // this turn — with a log naming the fix — rather than silently running
      // the sub-agent on a model the user deliberately routed away from.
      dynamic kbSubAgentModel;
      int? kbSubAgentWindow;
      // Whether the *effective* sub-agent model can see images decides the
      // draft kind's availability — following the session means inheriting
      // the session model's answer.
      var kbSubAgentAcceptsImages = acceptsImageInput;
      if (kbSubAgentEnabled) {
        final boundRaw = await _db.getSetting(PromptOptimizerAgent.kbSubAgentModelSettingKey);
        final boundId = int.tryParse(boundRaw ?? '');
        if (boundId != null) {
          final all = await _db.getModels();
          final bound = all.cast<LLMModel?>().firstWhere(
            (m) => m?.id == boundId,
            orElse: () => null,
          );
          if (bound == null) {
            kbSubAgentEnabled = false;
            task.addLog(
              'Knowledge sub-agent model binding no longer exists — '
              'delegation disabled for this turn. Re-pick the model in '
              'Settings.',
            );
          } else {
            kbSubAgentModel = bound.id;
            kbSubAgentWindow = bound.contextWindow;
            kbSubAgentAcceptsImages = ModelDescriptor.of(bound.modelId).acceptsImageInput;
          }
        }
      }

      // Knowledge mode: resolve and validate the knowledge base, and pre-read
      // its entry file (the file map) for injection into the system prompt.
      String? knowledgeRoot;
      String? knowledgeEntry;
      if (session.usesKnowledgeBase) {
        final kb = KnowledgeBaseService(database: _db);
        knowledgeRoot = await kb.getRoot();
        final status = await kb.validate(knowledgeRoot);
        if (status != KbStatus.ok) {
          throw Exception(
            'Knowledge base unavailable ($status). '
            'Configure its folder in Settings before using knowledge mode.',
          );
        }
        knowledgeEntry = kb.readEntry(knowledgeRoot!);
        task.addLog('Knowledge base: $knowledgeRoot');
      }

      await PromptOptimizerAgent.runTurn(
        session: session,
        modelIdentifier: task.modelDbId ?? task.modelId,
        systemPrompt: task.parameters['systemPrompt'],
        outputKind: PresetOutputKind.parse(task.parameters['outputKind']),
        forceViewAllImages: forceViewAll,
        acceptsImageInput: acceptsImageInput,
        supportsHostedImages: await LLMService(database: _db)
            .supportsResponsesImageGeneration(task.modelDbId ?? task.modelId),
        knowledgeRoot: knowledgeRoot,
        knowledgeEntryContent: knowledgeEntry,
        referenceImages: task.imagePaths
            .map((path) => {'path': path, 'name': p.basename(path)})
            .toList(),
        contextId: task.id,
        contextWindow: contextWindow,
        contextRatio: contextRatio,
        kbSubAgentEnabled: kbSubAgentEnabled,
        kbSubAgentModelIdentifier: kbSubAgentModel,
        kbSubAgentContextWindow: kbSubAgentWindow,
        kbSubAgentAcceptsImages: kbSubAgentAcceptsImages,
        onLog: (msg) {
          if (cancelled()) return;
          task.addLog(msg);
          refreshQueue();
        },
        isCancelled: cancelled,
        database: _db,
      );

      if (cancelled()) return;
      if (session.refinedPrompt != null) {
        task.parameters['refinedPrompt'] = session.refinedPrompt;
      }
      task.addLog('Optimizer agent turn finished.');
      return;
    }

    task.addLog('Start prompt refinement.');

    final messages = <LLMMessage>[];
    if (task.parameters['systemPrompt'] != null) {
      messages.add(LLMMessage(role: LLMRole.system, content: task.parameters['systemPrompt']));
    }

    final attachments = task.imagePaths
        .map((path) => LLMAttachment.fromFile(File(path), _getMimeType(path)))
        .toList();

    messages.add(
      LLMMessage(
        role: LLMRole.user,
        content: task.parameters['roughPrompt'] ?? '',
        attachments: attachments,
      ),
    );

    String resultText = '';
    final actualUseStream = await _shouldUseStream(task);
    final requestOptions = <String, dynamic>{
      ...task.generationOptions,
      ...GenerationExecutionContext(isCancelled: cancelled).legacyOptions,
    };

    if (actualUseStream) {
      final stream = _llm.requestStream(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        contextId: task.id,
        options: requestOptions,
      );

      await for (final chunk in stream) {
        if (cancelled()) break;
        if (chunk.textPart != null) {
          resultText += chunk.textPart!;
          _emit(task.id, TaskEventType.textChunk, chunk.textPart);
          refreshQueue();
        }
      }
    } else {
      final response = await _llm.request(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        options: requestOptions,
        useStream: false,
        isCancelled: cancelled,
      );
      resultText = response.text;
      if (cancelled()) return;
      _emit(task.id, TaskEventType.textChunk, resultText);
    }

    if (cancelled()) return;

    task.parameters['refinedPrompt'] = resultText;
    task.addLog('Refinement complete.');
  }

  /// AI batch rename via a standard LLM tool-use agent loop.
  ///
  /// Two modes:
  ///  * `parameters['proposals']` present — the user already confirmed these
  ///    renames in the preview dialog; apply them directly without another
  ///    LLM round-trip.
  ///  * Otherwise — run [AiRenameAgent] (list_files / rename_file tools) to
  ///    collect proposals, then apply them.
  Future<void> _executeAiRenameTask(TaskItem task) async {
    final cancelled = _cancellationProbe(task);
    task.addLog('Start AI Batch Rename for ${task.imagePaths.length} files.');

    List<RenameProposal> proposals;

    final preConfirmed = task.parameters['proposals'];
    if (preConfirmed is List && preConfirmed.isNotEmpty) {
      proposals = preConfirmed
          .whereType<Map>()
          .map(
            (m) => RenameProposal(
              path: m['path']?.toString() ?? '',
              oldName: m['old_name']?.toString() ?? '',
              newName: m['new_name']?.toString() ?? '',
              // Only ever true because a person answered a conflict in the
              // review dialog; absent means the safe reading.
              overwrite: m['overwrite'] == true || m['overwrite'] == 'true',
            ),
          )
          .where((prop) => prop.path.isNotEmpty && prop.newName.isNotEmpty)
          .toList();
      task.addLog('Applying ${proposals.length} user-confirmed rename(s).');
    } else {
      final filesData = (task.parameters['filesData'] as List<dynamic>? ?? [])
          .map((e) => Map<String, String>.from(e as Map))
          .toList();

      proposals = await AiRenameAgent.collectProposals(
        llm: _llm,
        modelIdentifier: task.modelDbId ?? task.modelId,
        filesData: filesData,
        systemPrompt: task.parameters['system_prompt'],
        instructions: task.parameters['instructions'],
        contextId: task.id,
        onLog: (msg) {
          if (cancelled()) return;
          task.addLog(msg);
          _emit(task.id, TaskEventType.textChunk, msg);
          refreshQueue();
        },
        isCancelled: cancelled,
      );
      task.addLog('Agent staged ${proposals.length} rename proposal(s).');
    }

    if (cancelled()) return;

    final renamed = await AiRenameAgent.applyProposals(
      proposals,
      onLog: task.addLog,
      database: _db,
    );

    task.addLog('AI Rename complete. $renamed file(s) renamed.');
  }

  Future<void> _executeVideoGenerateTask(TaskItem task) async {
    final cancelled = _cancellationProbe(task);
    task.addLog('Start video generation with model: ${task.modelDbId ?? task.modelId}');

    final outputDir = await _getEffectiveOutputDir(task);

    // A job id persisted by an earlier run means the job was already accepted
    // — and billed. Resuming its poll is the only correct move; submitting
    // again would pay for the same video twice.
    final persistedOperation = task.operationName;
    final hasOrigin = task.parameters.containsKey(_videoJobOriginKey);
    final String operationName;
    if (persistedOperation != null && persistedOperation.isNotEmpty) {
      if (!hasOrigin) throw VideoJobOriginFailure.missing;
      operationName = persistedOperation;
      task.addLog(
        'Resuming upstream job $operationName submitted by an earlier run; '
        'no new job is submitted.',
      );
    } else {
      if (hasOrigin ||
          task.operationSurface != null ||
          task.parameters.containsKey('video_usage_row_id')) {
        throw VideoJobOriginFailure.invalid;
      }
      operationName = await _submitVideoJob(task);
    }
    if (_disposed) return;
    final origin = task.parameters[_videoJobOriginKey];
    if (origin is! String || !_videoOriginFormat.hasMatch(origin)) {
      throw VideoJobOriginFailure.invalid;
    }
    if (!cancelled()) _emit(task.id, TaskEventType.progress, 0.05);

    // Polling through the shared loop (standard 14 §3): a failed poll is
    // ridden out up to three times in a row — a single one used to kill a
    // paid job — the sleep between polls is sliced so cancel lands within
    // half a second, and the interval backs off gently. Giving up is
    // LLMJobAbandoned, which names the job id.
    final jobStart = DateTime.now();
    final Map<String, dynamic> done;
    late LLMModelConfig pollConfig;
    try {
      done = await pollJobUntilDone<Map<String, dynamic>>(
        job: 'Video job $operationName',
        jobId: operationName,
        deadline: _videoJobDeadline,
        interval: _videoPollInterval,
        sleepBeforeFirstPoll: false,
        isCancelled: cancelled,
        // A terminal job state is thrown by the poll with no status code and
        // is not retryable; only transport failures and 5xx/429 polls count
        // toward the tolerance.
        isTransient: LLMService.isRetryable,
        logger: (msg, {level = 'INFO'}) {
          task.addLog(level == 'INFO' ? msg : '$level: $msg');
          refreshQueue();
        },
        fetch: () async {
          final poll = await _llm.checkOperation(
            modelIdentifier: task.modelDbId ?? task.modelId,
            operationName: operationName,
            operationSurface: task.operationSurface,
            origin: origin,
            contextId: task.id,
            isCancelled: cancelled,
          );
          pollConfig = poll.config;
          return poll.status;
        },
        interpret: (opStatus) {
          if (opStatus['done'] == true) return opStatus;
          if (cancelled()) return null;
          task.addLog('Generation in progress...');
          _emit(task.id, TaskEventType.progress, 0.5); // Placeholder progress
          return null;
        },
      );
    } on LLMCancelled {
      if (_disposed) return;
      // The local task is over either way; this only decides whether the
      // upstream one goes with it. Most surfaces have no cancel and answer
      // null without a request — see LLMDispatcher.cancelOperation.
      final String? action;
      try {
        action = await _llm.cancelOperation(
          modelIdentifier: task.modelDbId ?? task.modelId,
          operationName: operationName,
          operationSurface: task.operationSurface,
          origin: origin,
          contextId: task.id,
        );
      } on VideoJobOriginFailure catch (error) {
        task.addLog(videoJobOriginMessage(error, taskLocale?.call()));
        return;
      }
      task.addLog(
        action == null
            ? 'Cancelled locally; the upstream job was left running.'
            : 'Cancelled locally; upstream reports "$action".',
      );
      // Cancelled upstream too: there is no job left to resume.
      if (action != null) await _forgetVideoJob(task);
      return;
    } on LLMApiException catch (e) {
      if (e.isJobEnded) await _forgetVideoJob(task);
      rethrow;
    }

    // What the terminal poll knows that the submit could only estimate: the
    // length rendered and, on xAI, the charge itself.
    {
      final settle = videoSettlementOf(done);
      await _llm.settleVideoUsage(
        modelIdentifier: task.modelDbId ?? task.modelId,
        operationName: operationName,
        usageRowId: LLMService.videoUsageRowId(operationName, scope: task.id),
        renderedSeconds: settle?.renderedSeconds,
        evidence: {
          if (done['input_video_seconds'] != null) ...{
            'input_seconds': done['input_video_seconds'],
            'input_seconds_source': 'reported',
          },
          'protocol': task.operationSurface,
          if (done['input_image_count'] != null) 'input_images': done['input_image_count'],
          if (done['output_size'] != null) 'output_size': done['output_size'],
        },
        reportedCost: settle?.reportedCost,
        options: task.generationOptions,
        contextId: task.id,
      );
    }

    final response = done['response'] as Map?;
    final generated = response?['generateVideoResponse'] as Map?;
    final samples = generated?['generatedSamples'] as List?;
    final Map? video = samples != null && samples.isNotEmpty
        ? ((samples.first as Map?)?['video'] as Map?)
        : null;
    final videoUri = video?['uri'] as String?;
    if (videoUri == null || videoUri.isEmpty) {
      await _forgetVideoJob(task);
      throw Exception('Operation $operationName finished without a video URL.');
    }
    // The protocol that produced the URL decided whether it may carry the
    // channel's key (signed storage links must not).
    final requiresAuth = video?[videoRequiresAuthKey] == true;

    if (cancelled()) return;

    // Download, bounded by what is left of the job deadline — with a floor,
    // because a job that finished at minute 29 was billed in full and is
    // still worth fetching.
    task.addLog(
      videoUri.startsWith('data:')
          ? 'Downloading video from: inline base64 payload (${videoUri.length} chars)'
          : 'Downloading generated video.',
    );
    _emit(task.id, TaskEventType.progress, 0.8);

    var budget = _videoJobDeadline - DateTime.now().difference(jobStart);
    if (budget < _videoDownloadFloor) budget = _videoDownloadFloor;
    final headers = requiresAuth ? _llm.videoDownloadHeaders(pollConfig) : const <String, String>{};
    final downloaded = File(
      await _downloadVideo(
        videoUri,
        task,
        outputDir,
        config: pollConfig,
        headers: headers,
        budget: budget,
      ),
    );
    final file = task.parameters['origin'] == 'mcp'
        ? File(await downloaded.resolveSymbolicLinks())
        : downloaded;
    final downloadPath = file.path;

    task.resultPaths.add(downloadPath);
    await saveGenerationResultText(task, downloadPath);
    if (cancelled()) return;
    _emit(task.id, TaskEventType.imageResult, downloadPath); // Reusing imageResult for video path
    task.addLog('Saved video to: $downloadPath');

    onTaskCompleted?.call(file);
  }

  /// Drops [task]'s upstream job id once the job is known to be over with
  /// nothing to fetch — failed, cancelled, expired, filtered, or finished
  /// without a video — so the task stops offering to resume it
  /// ([TaskQueueService.canResumeVideoJob]); a retry submits a new one. The
  /// id stays in the task log.
  Future<void> _forgetVideoJob(TaskItem task) async {
    if (task.operationName == null) return;
    task.addLog(
      'Upstream job ${task.operationName} is over and cannot be '
      'resumed.',
    );
    task.operationName = null;
    task.operationSurface = null;
    task.parameters.remove(_videoJobOriginKey);
    task.parameters.remove('video_usage_row_id');
    await _db.saveTask(task);
  }

  /// Builds the request, submits the job, and persists its id and surface
  /// before anything else can fail. Returns the operation id.
  Future<String> _submitVideoJob(TaskItem task) async {
    final cancelled = _cancellationProbe(task);
    // 1. Prepare messages and attachments
    final attachments = <LLMAttachment>[];

    if (task.generationOptions['sourceVideoPath'] case final String path) {
      attachments.add(
        LLMAttachment.fromFile(
          File(path),
          _getMimeType(path),
          referenceType: LLMReferenceType.sourceVideo,
        ),
      );
    }
    // First frame
    final firstFramePath = task.generationOptions['firstFramePath'] as String?;
    if (firstFramePath != null && firstFramePath.isNotEmpty) {
      attachments.add(
        await _buildReferenceAttachment(
          task,
          firstFramePath,
          referenceType: LLMReferenceType.firstFrame,
        ),
      );
      task.addLog('Added first frame: ${p.basename(firstFramePath)}');
    }

    // Last frame
    final lastFramePath = task.generationOptions['lastFramePath'] as String?;
    if (lastFramePath != null && lastFramePath.isNotEmpty) {
      attachments.add(
        await _buildReferenceAttachment(
          task,
          lastFramePath,
          referenceType: LLMReferenceType.lastFrame,
        ),
      );
      task.addLog('Added last frame: ${p.basename(lastFramePath)}');
    }

    // Reference images
    final referenceImagePaths = task.generationOptions['referenceImagePaths'] as List<dynamic>?;
    if (referenceImagePaths != null) {
      for (final path in referenceImagePaths) {
        final pathStr = path as String;
        attachments.add(
          await _buildReferenceAttachment(task, pathStr, referenceType: LLMReferenceType.asset),
        );
        task.addLog('Added reference image: ${p.basename(pathStr)}');
      }
    }

    for (final (key, role) in [
      ('referenceVideoPaths', LLMReferenceType.referenceVideo),
      ('referenceAudioPaths', LLMReferenceType.referenceAudio),
    ]) {
      for (final path in (task.generationOptions[key] as List?) ?? []) {
        // Audio/video never goes through image recompression.
        attachments.add(
          LLMAttachment.fromFile(File(path as String), _getMimeType(path), referenceType: role),
        );
      }
    }
    final messages = [
      LLMMessage(
        role: LLMRole.user,
        content: task.generationOptions['prompt'] ?? '',
        attachments: attachments,
      ),
    ];

    // 2. Start Long Running Operation
    final ticket = await _llm.startLongRunning(
      modelIdentifier: task.modelDbId ?? task.modelId,
      messages: messages,
      contextId: task.id,
      // A function cannot be persisted in task.parameters, so attach the
      // live cancellation probe only to this request copy. LLMService turns
      // it into an AbortableRequest trigger while the job is being submitted.
      options: {
        ...task.generationOptions,
        ...GenerationExecutionContext(isCancelled: cancelled).legacyOptions,
      },
    );

    // Keep the ticket, protocol, and target identity in the same durable write.
    task.operationName = ticket.name;
    task.operationSurface = ticket.surfaceId;
    task.parameters[_videoJobOriginKey] = ticket.origin;
    task.parameters['video_usage_row_id'] = LLMService.videoUsageRowId(ticket.name, scope: task.id);
    await _db.saveTask(task);

    task.addLog('LRO started: ${ticket.name}');
    return ticket.name;
  }

  String _videoStem(TaskItem task) {
    final prefix = FileUtils.safeFilenamePrefix(
      '${task.parameters['imagePrefix'] ?? 'video'}',
      fallback: 'video',
    );
    final suffix = task.parameters['origin'] == 'mcp' ? '_${_uuid.v4()}' : '';
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}$suffix';
  }

  /// Downloads a finished video: one retry, bounded by [budget], and only a
  /// real video container is kept (standard 14 §3.4). Inline `data:` payloads
  /// (such as Vertex AI Veo responses) are decoded directly without HTTP.
  Future<String> _downloadVideo(
    String url,
    TaskItem task,
    String outputDir, {
    required LLMModelConfig config,
    required Map<String, String> headers,
    required Duration budget,
  }) async {
    final cancelled = _cancellationProbe(task);
    if (cancelled()) throw const LLMCancelled();
    if (url.startsWith('data:')) {
      final Uint8List bytes;
      try {
        bytes = UriData.parse(url).contentAsBytes();
      } on FormatException {
        throw const FormatException('Invalid inline video payload.');
      }
      final head = Uint8List.sublistView(bytes, 0, math.min(bytes.length, videoMagicHeadLength));
      final extension = videoExtensionFromBytes(head);
      if (extension == null) {
        throw Exception('Inline video payload is not a video (${bytes.length} bytes).');
      }
      final path = p.join(outputDir, '${_videoStem(task)}$extension');
      await File(path).writeAsBytes(bytes, flush: true);
      return path;
    }

    final deadline = DateTime.now().add(budget);
    Object? lastError;
    for (var attempt = 1; attempt <= 2; attempt++) {
      if (cancelled()) throw const LLMCancelled();
      if (!DateTime.now().isBefore(deadline)) break;
      try {
        return await _downloadVideoOnce(url, task, outputDir, config, headers, deadline);
      } on AiConsentRequired {
        rethrow;
      } on LLMCancelled {
        rethrow;
      } catch (e) {
        // Client and parse failures may embed the URL, including its signature.
        lastError = e is http.ClientException || e is FormatException ? e.runtimeType : e;
        task.addLog('Video download attempt $attempt failed: $lastError');
        if (e is FileSystemException && (Platform.isMacOS || Platform.isIOS)) {
          outputDir = (await _media.resultsDirectory()).path;
          task.warnings.add('Video download will retry in persistent app storage.');
        }
        if (attempt == 1) {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
    }
    throw Exception(
      'Video download failed after one retry: '
      '${lastError ?? 'the job deadline passed'}. The job itself finished '
      'upstream and can be resumed.',
    );
  }

  /// One download attempt, written to a `.part` file that becomes the result
  /// only after its leading bytes prove a video container. A non-200, an HTML
  /// error page served as 200, a stalled body or a cancel deletes the partial
  /// file instead of leaving an unplayable `.mp4` in the output folder.
  Future<String> _downloadVideoOnce(
    String url,
    TaskItem task,
    String outputDir,
    LLMModelConfig config,
    Map<String, String> headers,
    DateTime deadline,
  ) async {
    final cancelled = _cancellationProbe(task);
    Duration left() {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('Video download ran past the job deadline.');
      }
      return remaining;
    }

    final client = config.createClient();
    File? part;
    try {
      final request = http.Request('GET', Uri.parse(url))..headers.addAll(headers);
      final response = await client.send(request).timeout(left());
      if (response.statusCode != 200) {
        throw Exception('Failed to download video: HTTP ${response.statusCode}');
      }

      final stem = _videoStem(task);
      part = File(p.join(outputDir, '$stem.part'));
      final sink = part.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream.timeout(const Duration(seconds: 60))) {
          if (cancelled()) throw const LLMCancelled();
          left();
          sink.add(chunk);
          received += chunk.length;
        }
      } finally {
        await sink.close();
      }

      final raf = await part.open();
      final Uint8List head;
      try {
        head = await raf.read(videoMagicHeadLength);
      } finally {
        await raf.close();
      }
      final extension = videoExtensionFromBytes(head);
      if (extension == null) {
        throw Exception(
          'Downloaded body is not a video ($received bytes, content-type '
          '${response.headers['content-type'] ?? 'none'}) — most likely an error '
          'page or an expired link.',
        );
      }

      final saved = await part.rename(p.join(outputDir, '$stem$extension'));
      part = null;
      return saved.path;
    } catch (_) {
      final leftover = part;
      if (leftover != null) {
        try {
          if (await leftover.exists()) await leftover.delete();
        } catch (_) {
          // Best effort: a partial file that cannot be removed is still
          // better reported than hidden behind a second error.
        }
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  Future<void> _executeDownloadTask(TaskItem task) async {
    final cancelled = _cancellationProbe(task);
    task.addLog('Start downloading ${task.imagePaths.length} images.');

    final outputDir = await _getEffectiveOutputDir(task);

    // A download restored after a restart has no cookies of its own — task
    // rows never store them — so it asks the history for the page's host.
    // An empty value is kept in the row and means "queued without cookies".
    var cookies = task.parameters['cookies'] as String?;
    if (cookies == null) {
      final host = Uri.tryParse('${task.parameters['url'] ?? ''}')?.host ?? '';
      cookies = await CookieRepository(db: _db).lookup(host);
    }
    final formattedCookies = WebScraperService().parseCookies(cookies ?? '');
    final prefix = FileUtils.safeFilenamePrefix(
      '${task.parameters['prefix'] ?? 'download'}',
      fallback: 'download',
    );

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);

    for (int i = 0; i < task.imagePaths.length; i++) {
      if (cancelled()) break;

      final url = task.imagePaths[i];
      task.addLog('Downloading: $url');
      refreshQueue();

      try {
        final request = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 30));
        if (formattedCookies.isNotEmpty) {
          request.headers.add(HttpHeaders.cookieHeader, formattedCookies);
        }

        final response = await request.close().timeout(const Duration(seconds: 30));
        if (cancelled()) break;
        if (response.statusCode != 200) {
          throw Exception('Failed to download image: ${response.statusCode}');
        }

        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final extension = _getExtensionFromUrl(url);
        final fileName = '${prefix}_${timestamp}_$i$extension';
        final filePath = p.join(outputDir, fileName);

        final file = File(filePath);
        final sink = file.openWrite();
        try {
          await response.timeout(const Duration(seconds: 60)).pipe(sink);
        } catch (e) {
          await sink.close();
          rethrow;
        }
        task.resultPaths.add(filePath);
        if (cancelled()) break;
        _emit(task.id, TaskEventType.imageResult, filePath);
        _emit(task.id, TaskEventType.progress, (i + 1) / task.imagePaths.length);
        task.addLog('Saved to: $filePath');

        onTaskCompleted?.call(file);
        refreshQueue();
      } catch (e) {
        task.addLog('Failed to download $url: $e');
        // We continue with other images even if one fails
      }
    }
    client.close(force: true);
  }

  String _getExtensionFromUrl(String url) {
    final path = Uri.parse(url).path;
    final ext = p.extension(path).toLowerCase();
    if (ext.isEmpty || !['.jpg', '.jpeg', '.png', '.webp', '.gif', '.bmp'].contains(ext)) {
      return '.png'; // Default
    }
    return ext;
  }

  String _getMimeType(String path) {
    final ext = p.extension(path).toLowerCase();
    if (ext == '.mp4') return 'video/mp4';
    if (ext == '.mov') return 'video/quicktime';
    if (ext == '.mp3') return 'audio/mpeg';
    if (ext == '.wav') return 'audio/wav';
    if (ext == '.heic') return 'image/heic';
    if (ext == '.heif') return 'image/heif';
    if (ext == '.png') return 'image/png';
    if (ext == '.webp') return 'image/webp';
    return 'image/jpeg';
  }

  /// Checks if primary output is writable, returns it or falls back to Result Cache.
  Future<String> _getEffectiveOutputDir(TaskItem task) async {
    String? primary =
        task.parameters['outputDirectory'] as String? ?? await _db.getSetting('output_directory');
    final legacy = await _db.getSetting('legacy_result_cache_directory');
    if (legacy != null && primary == legacy) primary = null;

    // Resolve durable fallback here too: task startup must not depend on a
    // gallery reload having initialized a database setting.
    Future<String?> fallback() async =>
        Platform.isIOS || Platform.isMacOS ? (await _media.resultsDirectory()).path : null;

    if (primary == null || primary.isEmpty) {
      final path = await fallback();
      if (path != null) return path;
      throw Exception('Output directory not set!');
    }

    try {
      if (await DirectoryAccessService.instance.restore(primary) !=
          DirectoryAccessStatus.available) {
        throw FileSystemException('Output directory requires authorization', primary);
      }
      final dir = Directory(primary);
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      // Test writability
      final testFile = File(p.join(primary, '.write_test_${task.id}'));
      await testFile.writeAsString('test');
      await testFile.delete();
      return primary;
    } catch (e) {
      task.warnings.add('The output folder is unavailable; using the result cache when available.');
      task.addLog(
        'Warning: Primary output directory is unwritable ($e). Falling back to Result Cache.',
      );
      final path = await fallback();
      if (path != null) return path;
      rethrow;
    }
  }
}

/// What a finished video job's envelope lets the submit row be settled by:
/// the seconds rendered ([videoRenderedSecondsKey]) and the cost the
/// provider reported ([reportedCostKey]), either alone or both. Null when
/// the envelope says neither — the row then stays as the submit priced it.
/// Pure, so the seam between the poll and [LLMService.settleVideoUsage] is
/// pinned on its own (`video_settlement_test.dart`).
({num? renderedSeconds, double? reportedCost})? videoSettlementOf(Map<String, dynamic> done) {
  final rendered = done[videoRenderedSecondsKey];
  final reported = reportedCostOf(done);
  if (rendered is! num && reported == null) return null;
  return (renderedSeconds: rendered is num ? rendered : null, reportedCost: reported);
}
