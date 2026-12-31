part of 'app_state.dart';

const String _imageOutputsSettingKey = 'workbench_image_outputs';

typedef OutputSubmitFailure = ({
  ImageOutputConfig config,
  LLMModel? model,
  GenerationDiagnostic? diagnostic,
  bool modelMissing,
});

/// Workbench, video and scoped generation-parameter configuration, plus task
/// submission. Split out of [AppState] as a `part of` extension; notifications
/// route through [AppState.notify] since `notifyListeners` is protected.
extension AppStateWorkbench on AppState {
  Future<void> setIsMarkdownWorkbench(bool value) async {
    isMarkdownWorkbench = value;
    await _db.saveSetting('is_markdown_workbench', value.toString());
    notify();
  }

  /// Moves the workbench's configuration and persists it.
  ///
  /// The fields move and [AppState.notify] fires **before** anything is
  /// written, which is the whole shape of this method. Awaiting each
  /// `saveSetting` first put a SQLite round trip between the user's click on a
  /// model and the panel showing it — on Windows the write is a real
  /// transaction on a file the virus scanner is watching, so the control
  /// visibly lagged the pointer. Nothing here reads back from the database, so
  /// the write has no business being on that path.
  ///
  /// Still returns the writes' future, so a caller that needs the value on
  /// disk — a test, or a shutdown path — can wait for it. No caller does
  /// today, which is why the failure path is logged here rather than left to
  /// them: an unobserved rejection is a silent divergence between what the
  /// panel is showing and what survives a restart.
  Future<void> updateWorkbenchConfig({
    String? modelId,
    String? prompt,
    bool? useStream,
    bool? compressReferenceImages,
  }) {
    final writes = <Future<void>>[];

    if (modelId != null) {
      lastSelectedModelId = modelId;
      final selected = imageModels
          .where((m) => m.id.toString() == modelId || m.modelId == modelId)
          .firstOrNull;
      if (!supportsImageBatch(selected)) useImageBatch = false;
      writes.add(_db.saveSetting('last_model_id', modelId));
    }
    if (prompt != null) {
      lastPrompt = prompt;
      writes.add(_db.saveSetting('last_prompt', prompt));
    }
    if (useStream != null) {
      this.useStream = useStream;
      writes.add(_db.saveSetting('workbench_use_stream', useStream.toString()));
    }
    if (compressReferenceImages != null) {
      this.compressReferenceImages = compressReferenceImages;
      writes.add(
        _db.saveSetting('workbench_compress_reference_images', compressReferenceImages.toString()),
      );
    }

    notify();
    // Logged rather than left to the caller: [notify] has already run, so the
    // panel is showing a value the disk may not have. Without this the two
    // diverge in silence and the next launch quietly reverts the user's
    // choice. `Future.wait` keeps only the first failure of the set — it
    // attaches a handler to each write, so nothing escapes to the zone — which
    // is enough here, since one message naming the failure is the whole
    // remedy.
    return Future.wait(writes).then((_) {}).catchError((Object e) {
      addLog('Failed to persist workbench config: $e', level: 'ERROR');
    });
  }

  /// Records the workbench prompt as the user types.
  ///
  /// Deliberately silent, and deliberately not [updateWorkbenchConfig]: nothing
  /// in the app rebuilds off [AppState.lastPrompt] except the editor that owns
  /// the text, and that editor already has it in its own controller. Notifying
  /// per keystroke meant every character rebuilt the navigation rail, the
  /// gallery grid, the log console and the sidebar — this is what made typing
  /// drop frames. The one writer that *does* need the rebuild is
  /// `_handleOptimizerApply`, which drops a finished prompt in from the
  /// assistant tab; that keeps going through [updateWorkbenchConfig] so the
  /// editor picks it up.
  ///
  /// The field moves synchronously so it is never stale — only the SQLite write
  /// is deferred, and it is deferred on [AppState], which outlives the panel,
  /// so closing the workbench mid-sentence still persists the draft.
  void setPromptDraft(String prompt) {
    lastPrompt = prompt;
    _promptSaveTimer?.cancel();
    _promptSaveTimer = Timer(const Duration(milliseconds: 500), () {
      _db.saveSetting('last_prompt', lastPrompt);
    });
  }

  /// The video panel's counterpart to [setPromptDraft]; same reasoning.
  void setVideoPromptDraft(String prompt) {
    lastVideoPrompt = prompt;
    _videoPromptSaveTimer?.cancel();
    _videoPromptSaveTimer = Timer(const Duration(milliseconds: 500), () {
      _db.saveSetting('last_video_prompt', lastVideoPrompt);
    });
  }

  // --- Scoped image generation parameters ------------------------------

  Future<void> loadImageParams() async {
    final raw = await _db.getSetting('workbench_image_params');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _imageParamStore = decoded.map((k, v) => MapEntry(k, v.toString()));
        return;
      } catch (_) {
        /* fall through to legacy migration */
      }
    }
    // Migrate the old single-set params into the nanoBanana namespace.
    final legacyAr = await _db.getSetting('last_aspect_ratio');
    final legacyRes = await _db.getSetting('last_resolution');
    final ns = ModelFamily.geminiImage.name;
    if (legacyAr != null) _imageParamStore['$ns.aspectRatio'] = legacyAr;
    if (legacyRes != null) _imageParamStore['$ns.imageSize'] = legacyRes;
  }

  /// The legacy seed namespace: the family as its channel served it. New
  /// writes use the stored model, effective wire and operation instead.
  String _familyKey(LLMModel model) => descriptorForModel(model).family.name;

  String _paramBase(LLMModel model) => GenerationPreferences.base(
    model: model.id ?? model.modelId,
    channel: model.channelId,
    protocol: generationSchemaForModel(model).protocol?.id,
  );

  String _paramKey(LLMModel model, String key, {bool video = false}) {
    final base = _paramBase(model);
    // The mode selector belongs to the model/route, while settings within a
    // mode stay parked when the user switches to another one.
    if (key == 'imageTask' || key == 'videoTask') return '$base.mode';
    if (video) return GenerationPreferences.key(base, videoOperationFor(model), key);
    final schema = generationSchemaForModel(model);
    final modeSpec = schema.capabilities.imageParams.where((s) => s.key == 'imageTask').firstOrNull;
    final mode = modeSpec?.normalize(
      _imageParamStore['$base.mode'] ?? _imageParamStore['${_familyKey(model)}.imageTask'],
    );
    final media = video
        ? workbenchUIState.videoGenerationMedia
        : [
            for (final image in galleryState.selectedImages)
              GenerationMedia(GenerationMediaRole.reference, image.path),
          ];
    final operation = schema.operation(schema.readLegacy({'imageTask': ?mode}), media);
    return GenerationPreferences.key(base, operation, key);
  }

  /// Current value for [spec] under [model], validated against the spec's
  /// options (falls back to the spec default).
  String getImageParam(LLMModel model, ParamSpec spec) {
    final stored = storedImageParam(model, spec.key);
    return spec.normalize(stored);
  }

  /// What is stored for [paramKey] under [model], unvalidated — null when
  /// nothing is. The size field compares it with [getImageParam] to say when a
  /// stale value (including a legacy family seed) needs a visible default
  /// fallback. The raw draft stays stored for a compatible schema.
  String? storedImageParam(LLMModel model, String paramKey) => GenerationPreferences.read(
    _imageParamStore,
    _paramKey(model, paramKey),
    '${_familyKey(model)}.$paramKey',
  );

  /// The rate table [model]'s fee group prices output by, or null when the
  /// model has no group or its group is not billed by output spec. The size
  /// picker names the tier a size will be billed at from this — and shows
  /// nothing at all without it.
  List<SpecRate>? specRatesFor(LLMModel model) {
    final groupId = model.feeGroupId;
    if (groupId == null) return null;
    for (final g in allPricingGroups) {
      if (g.id == groupId) return g.isSpecBilled ? g.outputRates : null;
    }
    return null;
  }

  Future<void> setImageParam(LLMModel model, String paramKey, String value) async {
    _imageParamStore = {..._imageParamStore, _paramKey(model, paramKey): value};
    imageParamsRevision++;
    await _db.saveSetting('workbench_image_params', jsonEncode(_imageParamStore));
    notify();
  }

  /// Validated parameter map to send with a generation task for [model].
  Map<String, dynamic> effectiveImageParams(LLMModel model) {
    final schema = generationSchemaForModel(model);
    final caps = schema.capabilities;
    final result = <String, dynamic>{};
    for (final spec in caps.imageParams) {
      result[spec.key] = getImageParam(model, spec);
    }
    final draft = schema.readLegacy(result);
    return schema.legacyOptions(schema.effective(draft, schema.operation(draft, const [])));
  }

  // --- Multi-output image configurations ------------------------------

  String nextImageOutputConfigId() =>
      'out_${DateTime.now().microsecondsSinceEpoch}_${++_outputConfigSeq}';

  Future<void> loadImageOutputConfigs() async {
    final raw = await _db.getSetting(_imageOutputsSettingKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _hasPersistedImageOutputs = true;
          _imageOutputConfigs = List.unmodifiable([
            for (final item in decoded)
              if (item is Map<String, dynamic>)
                ImageOutputConfig.fromJson(item)
              else if (item is Map)
                ImageOutputConfig.fromJson(item.map((k, v) => MapEntry(k.toString(), v))),
          ]);
          return;
        }
      } catch (_) {
        /* fall through to seed default */
      }
    }
    _hasPersistedImageOutputs = false;
    _seedDefaultImageOutputConfig();
  }

  void _seedDefaultImageOutputConfig() {
    if (imageModels.isEmpty) {
      _imageOutputConfigs = const [];
      return;
    }
    final savedDbId = int.tryParse(lastSelectedModelId ?? '');
    LLMModel? match;
    for (final m in imageModels) {
      if (m.id == savedDbId || m.modelId == lastSelectedModelId) {
        match = m;
        break;
      }
    }
    final resolved = match ?? imageModels.first;
    _imageOutputConfigs = List.unmodifiable([
      ImageOutputConfig(
        id: nextImageOutputConfigId(),
        modelDbId: resolved.id,
        modelIdFallback: resolved.modelId,
        enabled: true,
        params: defaultOutputParamsForModel(resolved),
        useBatch: useImageBatch && supportsImageBatch(resolved),
      ),
    ]);
  }

  LLMModel? resolveOutputModel(ImageOutputConfig config) {
    for (final m in imageModels) {
      if (config.modelDbId != null && m.id == config.modelDbId) return m;
    }
    final fallback = config.modelIdFallback;
    if (fallback != null && fallback.isNotEmpty) {
      for (final m in imageModels) {
        if (m.modelId == fallback || m.id?.toString() == fallback) return m;
      }
    }
    return null;
  }

  String getOutputParam(LLMModel model, ParamSpec spec, Map<String, String> params) {
    final raw = params[spec.key];
    if (raw != null && spec.isValid(raw)) return raw;
    final schema = generationSchemaForModel(model);
    final modeSpec = schema.capabilities.imageParams.where((s) => s.key == 'imageTask').firstOrNull;
    final mode = modeSpec?.normalize(params['imageTask']);
    final media = [
      for (final image in galleryState.selectedImages)
        GenerationMedia(GenerationMediaRole.reference, image.path),
    ];
    final operation = schema.operation(schema.readLegacy({'imageTask': ?mode}), media);
    return schema.defaultStringFor(spec, operation);
  }

  Map<String, String> defaultOutputParamsForModel(LLMModel model) {
    final schema = generationSchemaForModel(model);
    return {
      for (final spec in schema.capabilities.imageParams) spec.key: getImageParam(model, spec),
    };
  }

  Map<String, dynamic> effectiveParamsForOutput(
    LLMModel model,
    Map<String, String> rawParams, {
    List<GenerationMedia> media = const [],
  }) {
    final schema = generationSchemaForModel(model);
    final result = <String, dynamic>{};
    for (final spec in schema.capabilities.imageParams) {
      result[spec.key] = getOutputParam(model, spec, rawParams);
    }
    final draft = schema.readLegacy(result);
    return schema.legacyOptions(schema.effective(draft, schema.operation(draft, media)));
  }

  Future<void> _persistImageOutputConfigs(List<ImageOutputConfig> next) {
    _hasPersistedImageOutputs = true;
    _imageOutputConfigs = List.unmodifiable(next);
    notify();
    return _db
        .saveSetting(_imageOutputsSettingKey, jsonEncode([for (final c in next) c.toJson()]))
        .catchError((Object e) {
          addLog('Failed to persist output configs: $e', level: 'ERROR');
        });
  }

  Future<void> setImageOutputConfigs(List<ImageOutputConfig> configs) =>
      _persistImageOutputConfigs(configs);

  Future<void> addImageOutputConfig(ImageOutputConfig config) {
    final normalized = config.id.isEmpty ? config.copyWith(id: nextImageOutputConfigId()) : config;
    if (normalized.modelDbId != null) {
      lastSelectedModelId = normalized.modelDbId.toString();
      _db.saveSetting('last_model_id', lastSelectedModelId!).catchError((_) {});
    }
    return _persistImageOutputConfigs([..._imageOutputConfigs, normalized]);
  }

  Future<void> updateImageOutputConfig(ImageOutputConfig config) {
    final next = [
      for (final existing in _imageOutputConfigs) existing.id == config.id ? config : existing,
    ];
    return _persistImageOutputConfigs(next);
  }

  Future<void> toggleImageOutputConfig(String id, bool enabled) {
    final next = [
      for (final existing in _imageOutputConfigs)
        existing.id == id ? existing.copyWith(enabled: enabled) : existing,
    ];
    return _persistImageOutputConfigs(next);
  }

  Future<void> duplicateImageOutputConfig(String id, {String copySuffix = ''}) {
    final idx = _imageOutputConfigs.indexWhere((c) => c.id == id);
    if (idx == -1) return Future.value();
    final source = _imageOutputConfigs[idx];
    final baseAlias = source.alias.trim();
    final nextAlias = baseAlias.isEmpty
        ? copySuffix.trim()
        : (copySuffix.trim().isEmpty ? baseAlias : '$baseAlias (${copySuffix.trim()})');
    final clone = source.copyWith(id: nextImageOutputConfigId(), enabled: true, alias: nextAlias);
    final next = [..._imageOutputConfigs]..insert(idx + 1, clone);
    return _persistImageOutputConfigs(next);
  }

  Future<void> deleteImageOutputConfig(String id) {
    final next = [
      for (final existing in _imageOutputConfigs)
        if (existing.id != id) existing,
    ];
    return _persistImageOutputConfigs(next);
  }

  @visibleForTesting
  void setImageOutputConfigsForTest(List<ImageOutputConfig> configs) {
    _hasPersistedImageOutputs = true;
    _imageOutputConfigs = List.unmodifiable(configs);
    notify();
  }

  // --- Scoped video generation parameters ------------------------------

  Future<void> loadVideoParams() async {
    final raw = await _db.getSetting('workbench_video_params');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _videoParamStore = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {
        /* ignore malformed */
      }
    }
    _videoParamStore = {
      ..._videoParamStore,
      ...await legacyVeoVideoParams(_videoParamStore, _db.getSetting),
    };
  }

  String getVideoParam(LLMModel model, ParamSpec spec) {
    final stored = storedVideoParam(model, spec.key);
    return stored != null && spec.isValid(stored)
        ? stored
        : generationSchemaForModel(model).defaultStringFor(spec, videoOperationFor(model));
  }

  GenerationOperation videoOperationFor(LLMModel model) {
    final schema = generationSchemaForModel(model);
    final spec = schema.capabilities.videoParams.where((s) => s.key == 'videoTask').firstOrNull;
    final mode = spec?.normalize(_videoParamStore['${_paramBase(model)}.mode']) ?? 'generate';
    return schema.operation(
      schema.readLegacy({'videoTask': mode}),
      workbenchUIState.videoGenerationMedia,
    );
  }

  List<GenerationMedia> videoMediaFor(LLMModel model) => workbenchUIState.videoGenerationMediaFor(
    videoOperationFor(model),
    contract: generationSchemaForModel(model).contract,
  );

  String? storedVideoParam(LLMModel model, String key) {
    final operation = videoOperationFor(model);
    final stored = _videoParamStore[_paramKey(model, key, video: true)];
    if (operation == GenerationOperation.editVideo ||
        operation == GenerationOperation.extendVideo) {
      return stored;
    }
    return stored ?? _videoParamStore['${_familyKey(model)}.$key'];
  }

  List<GenerationDiagnostic> videoSourceInputDiagnostics(LLMModel model) {
    final operation = videoOperationFor(model);
    if (operation != GenerationOperation.editVideo &&
        operation != GenerationOperation.extendVideo) {
      return const [];
    }
    final schema = generationSchemaForModel(model);
    final routed = RoutedChannel.forModel(
      allChannels.firstWhere((c) => c.id == model.channelId),
      model,
    );
    final media = videoMediaFor(model);
    return videoSourceDiagnostics(
      schema: schema,
      operation: videoOperationFor(model),
      options: effectiveVideoParams(model),
      uploadSupported:
          !schema.contract.referenceUpload || dashscopeSupportsTemporaryUpload(routed.endpoint),
      probes: [
        for (final m in media)
          if (m.role == GenerationMediaRole.sourceVideo)
            workbenchUIState.videoSourceProbe
          else if (m.role == GenerationMediaRole.referenceVideo)
            workbenchUIState.videoReferenceProbes[m.path],
      ],
    );
  }

  /// Rendering, opening a result and submitting must resolve the same model.
  /// A persisted database ID wins over a legacy provider ID with the same text.
  LLMModel? get selectedVideoModel {
    final saved = lastVideoModelId;
    final id = int.tryParse(saved ?? '');
    if (id != null) {
      final match = videoModels.where((model) => model.id == id).firstOrNull;
      if (match != null) return match;
    }
    return videoModels.where((model) => model.modelId == saved).firstOrNull ??
        videoModels.firstOrNull;
  }

  /// Snapshot the active operation's inputs and validate them together.
  /// Switching to an edit must never submit parked first or last frames.
  ({Map<String, dynamic> params, GenerationDiagnostic? diagnostic}) prepareVideoTask(
    LLMModel selectedModel,
    String prompt,
  ) {
    final operation = videoOperationFor(selectedModel);
    final media = videoMediaFor(selectedModel);
    final transforming =
        operation == GenerationOperation.editVideo || operation == GenerationOperation.extendVideo;
    final params = <String, dynamic>{
      'prompt': prompt,
      'referenceImagePaths': [
        for (final m in media)
          if (m.role == GenerationMediaRole.reference) m.path,
      ],
      'referenceVideoPaths': [
        for (final m in media)
          if (m.role == GenerationMediaRole.referenceVideo) m.path,
      ],
      'referenceAudioPaths': [
        for (final m in media)
          if (m.role == GenerationMediaRole.referenceAudio) m.path,
      ],
      if (transforming) 'sourceVideoPath': workbenchUIState.videoSourceVideoPath,
      if (!transforming) 'firstFramePath': workbenchUIState.videoFirstFrame?.path,
      if (!transforming) 'lastFramePath': workbenchUIState.videoLastFrame?.path,
      // Every video control is declared per family (resolution, ratio,
      // seconds, quality…); only what the model declares is sent.
      ...effectiveVideoParams(selectedModel),
    };

    final schema = generationSchemaForModel(selectedModel);
    final diagnostic =
        schema.validatePrompt(prompt, media, operation).firstOrNull ??
        generationInputDiagnostics(selectedModel, params, media).firstOrNull ??
        videoSourceInputDiagnostics(selectedModel).firstOrNull;
    return (params: params, diagnostic: diagnostic);
  }

  /// Import once, keep the selected paid route, and return whether it supports
  /// the requested operation. The caller owns the localized explanation.
  Future<bool> openVideoInTaskMode({required String path, required String mode}) async {
    final imported = await PersistentMediaService.instance.importFile(path);
    final probe = workbenchUIState.setVideoSourceVideo(imported);
    final model = selectedVideoModel;
    final schema = model == null ? null : generationSchemaForModel(model);
    final supported =
        (mode == 'edit'
            ? schema?.contract.videoEdit != null
            : schema?.contract.videoExtend != null) &&
        schema!.capabilities.videoParams.any(
          (p) => p.key == 'videoTask' && p.options.any((o) => o.value == mode),
        );
    if (supported) await setVideoParam(model!, 'videoTask', mode);
    navigateToScreen(0);
    setWorkbenchTab(WorkbenchTab.video);
    await setConfigPanelExpanded(true);
    workbenchUIState.requestVideoPanel();
    await probe;
    return supported;
  }

  Future<void> setVideoParam(LLMModel model, String paramKey, String value) async {
    _videoParamStore = {..._videoParamStore, _paramKey(model, paramKey, video: true): value};
    videoParamsRevision++;
    await _db.saveSetting('workbench_video_params', jsonEncode(_videoParamStore));
    notify();
  }

  /// Validated parameter map of video-only extras (seconds, quality, …) for
  /// the model. Resolution and ratio use the same declarations as extras;
  /// there are no panel-owned video parameter defaults.
  Map<String, dynamic> effectiveVideoParams(LLMModel model) {
    final schema = generationSchemaForModel(model);
    final caps = schema.capabilities;
    final result = <String, dynamic>{};
    for (final spec in caps.videoParams) {
      result[spec.key] = getVideoParam(model, spec);
    }
    final draft = schema.readLegacy(result);
    return schema.legacyOptions(schema.effective(draft, videoOperationFor(model)));
  }

  Future<void> updateVideoConfig({String? modelId, String? prompt}) async {
    if (modelId != null) {
      lastVideoModelId = modelId;
      await _db.saveSetting('last_video_model_id', modelId);
    }
    if (prompt != null) {
      lastVideoPrompt = prompt;
      await _db.saveSetting('last_video_prompt', prompt);
    }
    notify();
  }

  List<GenerationDiagnostic> generationInputDiagnostics(
    LLMModel model,
    Map<String, dynamic> options,
    List<GenerationMedia> media,
  ) {
    final schema = generationSchemaForModel(model);
    final draft = schema.readLegacy(options);
    return schema.validate(schema.effective(draft, schema.operation(draft, media)), media);
  }

  Future<void> submitTask(
    dynamic modelIdentifier,
    Map<String, dynamic> params, {
    String? modelIdDisplay,
    bool recordHistory = true,
  }) async {
    final prompt = params['prompt'] as String? ?? '';
    final isVideoTask = params['taskType'] == TaskType.videoGenerate.name;

    List<String> imagePaths = [];
    if (isVideoTask) {
      // For video generation, collect all image inputs
      final first = params['firstFramePath'] as String?;
      final last = params['lastFramePath'] as String?;
      final refs = params['referenceImagePaths'] as List<dynamic>?;

      if (first != null) imagePaths.add(first);
      if (last != null) imagePaths.add(last);
      if (refs != null) imagePaths.addAll(refs.cast<String>());
    } else {
      imagePaths = galleryState.selectedImages.map((f) => f.path).toList();
    }

    final hasReferenceFiles =
        isVideoTask &&
        [
          'referenceVideoPaths',
          'referenceAudioPaths',
        ].any((key) => (params[key] as List?)?.isNotEmpty == true);
    if (prompt.isEmpty &&
        imagePaths.isEmpty &&
        !hasReferenceFiles &&
        params['sourceVideoPath'] == null) {
      return;
    }

    if (isVideoTask && !isVideoCompatibleModel(modelIdentifier is int ? modelIdentifier : null)) {
      addLog('Error: Selected model is not compatible with video generation.', level: 'ERROR');
      return;
    }

    params['saveGenerationText'] = saveGenerationText;
    params['imagePrefix'] = galleryState.imagePrefix;
    params['retryCount'] = retryCount;
    params['compressReferenceImages'] = compressReferenceImages;
    // Generation→prompt-version provenance: only while the outgoing prompt is
    // byte-for-byte (trimmed) the text the assistant staged — an edited
    // prompt is the user's own and gets no version tag. The tagged
    // parameters persist with the task, which is what lets the gallery badge
    // and the feedback dialog derive provenance after a restart.
    final provenanceParams = appliedAssistantPrompt?.taskParamsFor(prompt);
    if (provenanceParams != null) params.addAll(provenanceParams);
    // Gemini safety thresholds travel with the task so payload builders can
    // apply them per request (Map<String,String>, JSON-safe for persistence).
    params[SafetySettings.paramKey] = Map<String, String>.from(safetyThresholds);

    await taskQueue.addTask(
      imagePaths,
      modelIdentifier,
      params,
      modelIdDisplay: modelIdDisplay,
      useStream: params['useStream'] ?? useStream,
      type: params['taskType'] != null
          ? TaskType.values.firstWhere((e) => e.name == params['taskType'])
          : TaskType.imageProcess,
    );

    // Recorded only once the task is actually queued, so a rejected submit
    // doesn't leave a prompt in the history. Empty prompts are dropped by the
    // repository, which keeps image-only submissions out of the list.
    final historyType = _promptHistoryTypeFor(params['taskType'] as String?);
    if (recordHistory && historyType != null) {
      await recordPromptHistory(historyType, prompt);
    }

    addLog('Task submitted with ${imagePaths.length} input images.');
  }

  Future<({int submitted, OutputSubmitFailure? failure})> submitImageOutputs({
    required String prompt,
  }) async {
    final enabled = _imageOutputConfigs.where((c) => c.enabled).toList(growable: false);
    if (enabled.isEmpty) {
      return (submitted: 0, failure: null);
    }

    final media = [
      for (final image in galleryState.selectedImages)
        GenerationMedia(GenerationMediaRole.reference, image.path),
    ];

    final prepared = <({LLMModel model, Map<String, dynamic> params, String displayLabel})>[];
    for (final config in enabled) {
      final model = resolveOutputModel(config);
      if (model == null || model.id == null) {
        return (
          submitted: 0,
          failure: (config: config, model: model, diagnostic: null, modelMissing: true),
        );
      }
      final batchEnabled = config.useBatch && supportsImageBatch(model);
      final effective = effectiveParamsForOutput(model, config.params, media: media);
      final params = <String, dynamic>{
        // Upscale sends the source alone; a parked prompt never rides along.
        'prompt': effective['imageTask'] == 'upscale' ? '' : prompt,
        'executionMode': batchEnabled ? 'batch' : 'immediate',
        ...effective,
      };
      final diagnostics = generationInputDiagnostics(model, params, media);
      if (diagnostics.isNotEmpty) {
        return (
          submitted: 0,
          failure: (
            config: config,
            model: model,
            diagnostic: diagnostics.first,
            modelMissing: false,
          ),
        );
      }
      final alias = config.alias.trim();
      final displayLabel = alias.isEmpty ? model.modelName : '${model.modelName} · $alias';
      prepared.add((model: model, params: params, displayLabel: displayLabel));
    }

    for (final item in prepared) {
      await submitTask(
        item.model.id!,
        item.params,
        modelIdDisplay: item.displayLabel,
        recordHistory: false,
      );
    }

    // A prompt no submitted task used is not history.
    if (prepared.any((item) => (item.params['prompt'] as String? ?? '').isNotEmpty)) {
      await recordPromptHistory(PromptHistoryType.image, prompt);
    }
    return (submitted: prepared.length, failure: null);
  }

  /// The history bucket a task's prompt belongs in, or null for task types with
  /// no prompt field of their own (rename, refine, download).
  PromptHistoryType? _promptHistoryTypeFor(String? taskType) {
    if (taskType == null || taskType == TaskType.imageProcess.name) {
      return PromptHistoryType.image;
    }
    if (taskType == TaskType.videoGenerate.name) return PromptHistoryType.video;
    return null;
  }

  Future<void> submitVideoTask(
    dynamic modelIdentifier,
    Map<String, dynamic> params, {
    String? modelIdDisplay,
  }) async {
    if (!isVideoCompatibleModel(modelIdentifier is int ? modelIdentifier : null)) {
      addLog('Error: Selected model is not compatible with video generation.', level: 'ERROR');
      return;
    }

    params['taskType'] = TaskType.videoGenerate.name;
    await submitTask(modelIdentifier, params, modelIdDisplay: modelIdDisplay);
  }
}

/// The resolution and ratio a user picked in the panel's old fixed Veo
/// controls (settings `last_video_resolution` / `last_video_aspect_ratio`),
/// as entries of the per-family video parameter store — for the two families
/// that read them, Veo and Sora, and only where the store has no value of
/// its own yet. So the switch to declared parameters keeps the choice.
@visibleForTesting
Future<Map<String, String>> legacyVeoVideoParams(
  Map<String, String> store,
  Future<String?> Function(String key) setting,
) async {
  final seeded = <String, String>{};
  for (final (param, key) in const [
    ('resolution', 'last_video_resolution'),
    ('aspectRatio', 'last_video_aspect_ratio'),
  ]) {
    final value = await setting(key);
    if (value == null || value.isEmpty) continue;
    for (final family in const [ModelFamily.geminiVideo, ModelFamily.openaiVideo]) {
      final storeKey = '${family.name}.$param';
      if (!store.containsKey(storeKey)) seeded[storeKey] = value;
    }
  }
  return seeded;
}
