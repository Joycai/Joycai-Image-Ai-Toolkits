import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/image_decomposition_task_data.dart';
import '../models/image_layer.dart';
import '../models/image_processing.dart';
import '../services/db/database_service.dart';
import '../services/media/character_analysis_service.dart';
import '../services/media/decomposition_export_service.dart';
import '../services/tasks/task_queue_service.dart';
import 'image_processing/image_processing_draft.dart';
import 'image_processing/image_processing_task_binding.dart';
import 'image_processing/image_processing_view_loader.dart';

export 'image_processing/image_processing_draft.dart';

typedef _WorkspaceKey = (String?, ImageProcessingMode);

/// Projects durable tasks into the selected workspace. Unmounting its view
/// leaves both the queue and the draft alive.
class ImageProcessingState extends ChangeNotifier {
  ImageProcessingState(
    this._queue, {
    DatabaseService? database,
    CharacterAnalysisService? characterAnalysis,
    DecompositionExportService? exportService,
  }) : _characterAnalysis = characterAnalysis ?? CharacterAnalysisService(database: database),
       _exportService = exportService ?? DecompositionExportService(database: database) {
    _queue.addListener(_queueChanged);
  }

  final TaskQueueService _queue;
  final CharacterAnalysisService _characterAnalysis;
  final DecompositionExportService _exportService;
  int? _visionModelId;
  int? get chosenVisionModel => _visionModelId;
  bool _analyzing = false;
  bool get analyzing => _analyzing;
  bool _exporting = false;
  bool get exporting => _exporting;
  Map<int, String> _resultFiles = const {};
  List<ImageProcessingSource> _sources = const [];
  List<ImageProcessingSource> get sources => _sources;
  final _workspaces = <ImageProcessingSource, String>{};
  ImageProcessingSource? _source;
  ImageProcessingSource? get source => _source;
  bool get sourceAvailable => source?.png.isNotEmpty ?? false;
  bool get needsRelink =>
      source != null && !sourceAvailable ||
      switch (error) {
        DecompositionFailure(code: 'inputChanged' || 'inputUnavailable') => true,
        _ => false,
      };
  ImageProcessingMode _mode = ImageProcessingMode.cutout;
  ImageProcessingMode get mode => _mode;
  final _choices = <ImageProcessingMode, int>{};
  int? get chosenModel => _choices[mode];
  final _drafts = <_WorkspaceKey, ImageProcessingDraft>{};
  final _taskIds = <_WorkspaceKey, String>{};
  _WorkspaceKey get _key => (_workspaces[source], mode);
  ImageProcessingDraft get draft =>
      _drafts[_key] ??
      ImageProcessingDraft.initial(mode, sourceHasTransparency: source?.hasTransparency ?? false);

  PreviewCache _previewCache = {};
  List<ImageProcessingResult> _candidates = const [];
  List<ImageProcessingResult> get candidates => _candidates;
  List<ImageProcessingResult> _partial = const [];
  List<ImageProcessingResult> get partial => _partial;
  double? _compositeCoverage;
  double? get compositeCoverage => _compositeCoverage;
  bool get hasLowCoverage =>
      _compositeCoverage != null && _compositeCoverage! < kLayerLowCoverageThreshold;
  TaskItem? _task;
  TaskItem? _approved;
  String? get taskId => _taskIds[_key];
  TaskItem? get task => _queue.queue.where((task) => task.id == taskId).firstOrNull ?? _task;
  ImageDecompositionTaskData? get taskData => task?.decomposition;
  bool get hasCandidate =>
      taskData?.initial == false && taskData?.disposition == DecompositionDisposition.open;
  bool get viewingHistorical =>
      taskData?.disposition == DecompositionDisposition.adopted &&
      _approved != null &&
      _approved!.id != taskId;
  bool get canAdopt =>
      hasCandidate &&
      !busy &&
      task?.status == TaskStatus.completed &&
      (taskData?.allFinished ?? false) &&
      candidates.length == (taskData?.savedNonPreprocessCount ?? -1);
  bool get reviewing => _reviewing;
  bool _reviewing = false;
  int? _reviewSlot;
  int? get reviewSlot => _reviewSlot;
  List<ImageProcessingTarget>? _reviewTargets;
  String _correction = '';
  String get correction => _correction;
  void setCorrection(String value) => _correction = value;

  late final _binding = ImageProcessingTaskBinding(_queue, () => task, () => _missingOwner);

  bool get busy => _submitting || _binding.busy;
  bool get queued => _binding.queued;
  bool get submitting => _submitting;
  bool _submitting = false;
  bool _loading = false;
  bool get loading => _loading;
  bool _disposed = false;
  int _revision = 0;
  int _customPartSeq = 0;
  bool _restored = false;
  TaskItem? _missingOwner;

  String? get retryTaskId => _binding.retryTaskId;
  bool get canRetry => _binding.canRetry;
  int get completed => _binding.completed;
  int get total => _binding.total;
  ImageProcessingTarget? get currentTarget => _binding.currentTarget;
  List<ImageProcessingTarget> get activeTargets => _binding.activeTargets;

  Object? _error;
  Object? get error => _error ?? _binding.error;

  Future<void> _refreshing = Future.value();
  @visibleForTesting
  Future<void> get viewReady => _refreshing;

  void _queueChanged() {
    if (_loading || !_binding.changed()) return;
    _scheduleRefresh();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _scheduleRefresh() {
    if (_disposed || _key.$1 == null) return;
    final revision = ++_revision;
    final key = _key;
    _refreshing = _refresh(key, revision);
  }

  Future<void> _refresh(_WorkspaceKey key, int revision) async {
    bool current() => !_disposed && _revision == revision && key == _key;
    try {
      final rows = await _queue.decompositionHistory(workspaceId: key.$1);
      if (!current()) return;

      final view = await loadProcessingView(
        queue: _queue,
        rows: rows,
        mode: key.$2,
        pinnedId: _taskIds[key],
        previewCache: _previewCache,
        current: current,
      );
      if (view == null || !current()) return;
      final focused = view.focused;
      final prefill = !_drafts.containsKey(key) ? view.active : null;
      // Read the latest draft after all file I/O. User edits made while loading
      // belong to this workspace and must survive the refresh.
      final next = draft.withResults(
        mode: key.$2,
        results: view.results,
        prefill: prefill,
        fullAncestor: view.fullAncestor,
        newId: _newCustomPartId,
      );
      _task = focused;
      _approved = view.approved;
      if (focused != null) {
        _taskIds[key] = focused.id;
      } else {
        _taskIds.remove(key);
      }
      if (prefill != null && focused?.modelDbId != null) {
        _choices.putIfAbsent(key.$2, () => focused!.modelDbId!);
      }

      _drafts[key] = next;
      _previewCache = view.cache;
      _resultFiles = view.resultFiles;
      _compositeCoverage = view.compositeCoverage;
      _candidates = view.active?.initial == false ? view.previews : const [];
      _partial = view.previews;
      _missingOwner = view.missingOwner;
      _notify();
    } on Object catch (error) {
      if (current()) {
        _error = error;
        _notify();
      }
    }
  }

  int? activeModel(List<ImageProcessingModel> options) {
    final chosen = chosenModel;
    if (chosen == null) return options.firstOrNull?.id;
    return options.any((option) => option.id == chosen) ? chosen : null;
  }

  void chooseModel(int modelId) {
    if (_locked) return;
    _choices[mode] = modelId;
    _notify();
  }

  int? activeVisionModel(List<CharacterVisionModel> options) {
    final chosen = _visionModelId;
    if (chosen == null) return options.firstOrNull?.id;
    return options.any((option) => option.id == chosen) ? chosen : null;
  }

  void chooseVisionModel(int modelId) {
    if (_locked) return;
    _visionModelId = modelId;
    _notify();
  }

  bool get navigationLocked => submitting || loading || reviewing || analyzing || exporting;
  bool get _locked => busy || navigationLocked;

  bool get valid => sourceAvailable && draft.validFor(mode);

  Future<void> restore() async {
    if (_restored || source != null || navigationLocked) return;
    _restored = true;
    final modeAtEntry = mode;
    final history = await _queue.decompositionHistory();
    if (_disposed || source != null || navigationLocked || mode != modeAtEntry) return;
    final latest = history
        .where(
          (row) =>
              row.decomposition != null &&
              row.decomposition?.disposition != DecompositionDisposition.discarded,
        )
        .firstOrNull;
    if (latest != null) await showTask(latest.id);
  }

  Future<void> showTask(String id) async {
    if (submitting || reviewing || analyzing || exporting) return;
    await _queue.ready;
    final task = await _queue.decompositionTask(id);
    final data = task?.decomposition;
    if (_disposed ||
        submitting ||
        reviewing ||
        analyzing ||
        exporting ||
        task == null ||
        data == null) {
      return;
    }
    final revision = ++_revision;
    _loading = true;
    _notify();
    ImageProcessingSource loaded;
    try {
      loaded = await _queue.decompositionSource(task);
    } on Object {
      loaded = ImageProcessingSource(
        path: '',
        name: data.sourceName,
        width: data.width,
        height: data.height,
        png: Uint8List(0),
      );
    }
    if (_disposed || revision != _revision) return;
    final existing = sources.where((image) => _workspaces[image] == data.workspaceId).firstOrNull;
    _source = existing != null && existing.png.isNotEmpty ? existing : loaded;
    _rememberSource(source!, data.workspaceId, replacing: existing);
    _mode = data.mode;
    _taskIds[_key] = task.id;
    _clearView();
    _task = task;
    _loading = false;
    _scheduleRefresh();
    _notify();
    await viewReady;
  }

  Future<void> addSource(String path, {bool relink = false}) async {
    if (navigationLocked) return;
    final previousTask = _binding.recoveryTask;
    _revision++;
    _loading = true;
    _error = null;
    _notify();
    try {
      final loaded = await _queue.loadDecompositionSource(path);
      if (_disposed) return;
      if (relink && previousTask != null) {
        await _queue.relinkDecomposition(previousTask.id, loaded);
      }
      if (_disposed) return;
      final workspace = relink && previousTask?.decomposition != null
          ? previousTask!.decomposition!.workspaceId
          : decompositionWorkspaceId(loaded);
      final existing = sources.where((s) => _workspaces[s] == workspace).firstOrNull;
      _source = loaded;
      _rememberSource(loaded, workspace, replacing: existing);
      _clearView();
    } on Object catch (error) {
      _error = error is DecompositionFailure ? error : ImageProcessingFailure.invalidSource;
    } finally {
      _loading = false;
      _scheduleRefresh();
      _notify();
    }
    await viewReady;
  }

  void _rememberSource(
    ImageProcessingSource value,
    String workspace, {
    ImageProcessingSource? replacing,
  }) {
    _workspaces[value] = workspace;
    if (identical(value, replacing)) return;
    _workspaces.remove(replacing);
    _sources = List.unmodifiable([
      for (final image in _sources)
        if (!identical(image, replacing)) image,
      value,
    ]);
  }

  void _clearView() {
    _task = null;
    _approved = null;
    _partial = const [];
    _candidates = const [];
    _resultFiles = const {};
    _compositeCoverage = null;
    _missingOwner = null;
    _error = null;
    _reviewing = false;
    _reviewTargets = null;
    _reviewSlot = null;
    _correction = '';
  }

  void selectSource(ImageProcessingSource value) {
    if (navigationLocked || identical(source, value) || !sources.contains(value)) return;
    _source = value;
    _clearView();
    _scheduleRefresh();
    _notify();
  }

  void selectMode(ImageProcessingMode value) {
    if (navigationLocked || value == mode) return;
    _mode = value;
    _clearView();
    _scheduleRefresh();
    _notify();
  }

  void showCurrentVersion() {
    if (!viewingHistorical || navigationLocked) return;
    _taskIds.remove(_key);
    _clearView();
    _scheduleRefresh();
    _notify();
  }

  void _change(ImageProcessingDraft next) {
    _drafts[_key] = next;
    _notify();
  }

  void setName(int index, String value) {
    if (_locked || draft.names[index] == value) return;
    _change(draft.copyWith(names: [...draft.names]..[index] = value));
  }

  void _edit(ImageProcessingDraft Function(ImageProcessingDraft) edit) {
    if (_locked) return;
    final previous = draft;
    final next = edit(previous);
    if (!identical(previous, next)) _change(next);
  }

  String _newCustomPartId() => 'custom_${++_customPartSeq}';

  void setCount(int count) => _edit((value) => value.resize(mode, count));

  void _editCharacter(ImageProcessingDraft Function(ImageProcessingDraft) edit) {
    if (mode == ImageProcessingMode.characterParts) _edit(edit);
  }

  void setCharacterPreset(CharacterPartPreset preset) =>
      _editCharacter((d) => d.configureCharacter(preset: preset));

  void setImageSize(ImageProcessingSize size) {
    if (_locked || mode != ImageProcessingMode.characterParts || draft.imageSize == size) return;
    _change(draft.copyWith(imageSize: size));
  }

  void setRemoveBgFirst(bool value) {
    if (_locked || mode != ImageProcessingMode.characterParts || draft.removeBgFirst == value) {
      return;
    }
    _change(draft.copyWith(removeBgFirst: value));
  }

  void setCharacterConcurrency(int value) {
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        value < 1 ||
        value > 3 ||
        draft.characterConcurrency == value) {
      return;
    }
    _change(draft.copyWith(characterConcurrency: value));
  }

  void setIncludeTwinTails(bool value) =>
      _editCharacter((d) => d.configureCharacter(twinTails: value));

  void setIncludeExpressions(bool value) =>
      _editCharacter((d) => d.configureCharacter(expressions: value));

  void toggleCharacterPart(int index) =>
      _editCharacter((d) => d.updatePart(index, (part) => part.copyWith(enabled: !part.enabled)));

  void setCharacterPartName(int index, String value) => _editCharacter(
    (d) => d.updatePart(index, (part) => part.name == value ? part : part.copyWith(name: value)),
  );

  void setCharacterPartInstruction(int index, String value) => _editCharacter(
    (d) => d.updatePart(
      index,
      (part) => part.customInstruction == value ? part : part.copyWith(customInstruction: value),
    ),
  );

  void addCustomCharacterPart(String defaultName) =>
      _editCharacter((d) => d.addCustomPart(defaultName, _newCustomPartId));

  void removeCustomCharacterPart(int index) => _editCharacter((d) => d.removeCustomPart(index));

  void toggleResultVisibility(int slot) {
    if (draft.results.isEmpty) return;
    final next = {...draft.hiddenSlots};
    if (!next.remove(slot)) next.add(slot);
    _change(draft.copyWith(hiddenSlots: next));
  }

  void toggleMarking() {
    if (_locked || !sourceAvailable || mode != ImageProcessingMode.cutout) return;
    _change(draft.copyWith(marking: !draft.marking));
  }

  void addPin(ImageProcessingPin point) {
    if (_locked || !draft.marking || draft.pins.length >= 8) return;
    _change(draft.copyWith(pins: [...draft.pins, point]));
  }

  void clearPins() {
    if (!_locked) _change(draft.copyWith(pins: []));
  }

  void selectResult(int index) {
    if (index < 0 || index >= draft.results.length) return;
    _change(draft.copyWith(selected: index, composite: false));
  }

  void showComposite() {
    if ((mode == ImageProcessingMode.layers || mode == ImageProcessingMode.characterParts) &&
        draft.results.isNotEmpty) {
      _change(draft.copyWith(composite: !draft.composite));
    }
  }

  bool openReview({int? slot, String? initialCorrection}) {
    if (navigationLocked) return false;
    final candidate = taskData;
    if (hasCandidate && candidate != null) {
      _reviewing = true;
      _reviewSlot = candidate.single ? candidate.targets.single.slot : null;
      _reviewTargets = candidate.targets;
      _correction = candidate.correction;
      _notify();
      return true;
    }
    if (viewingHistorical ||
        busy ||
        !sourceAvailable ||
        draft.results.isEmpty ||
        (slot == null && !valid)) {
      return false;
    }
    final current = slot == null
        ? null
        : draft.results.where((r) => r.target.slot == slot).firstOrNull;
    if (slot != null && current == null) return false;
    _reviewing = true;
    _reviewSlot = slot;
    _reviewTargets = current == null ? draft.targets(mode) : [current.target];
    _correction = initialCorrection?.trim() ?? '';
    _error = null;
    _notify();
    return true;
  }

  Future<void> run(int modelId, {String? correction, bool restart = false}) async {
    final original = source;
    final targets = _reviewTargets ?? draft.targets(mode);
    final prior = task;
    if (viewingHistorical ||
        busy ||
        loading ||
        analyzing ||
        exporting ||
        !sourceAvailable ||
        original == null ||
        !valid && !reviewing ||
        !restart && (canRetry || reviewing && hasCandidate)) {
      return;
    }
    final key = _key;
    _choices[mode] = modelId;
    _submitting = true;
    _error = null;
    _notify();
    final isSingle = reviewing && reviewSlot != null;
    try {
      final id = await _queue.submitDecomposition(
        source: original,
        mode: key.$2,
        modelId: modelId,
        targets: targets,
        workspaceId: key.$1,
        baseId: _approved?.id,
        single: isSingle,
        correction: correction ?? _correction,
        imageSize: key.$2 == ImageProcessingMode.characterParts
            ? draft.imageSize
            : ImageProcessingSize.s2k,
        removeBgFirst:
            !isSingle && key.$2 == ImageProcessingMode.characterParts && draft.removeBgFirst,
        concurrency: !isSingle && key.$2 == ImageProcessingMode.characterParts
            ? draft.characterConcurrency
            : 1,
        characterPreset: key.$2 == ImageProcessingMode.characterParts
            ? draft.characterPreset
            : null,
        landmarks: key.$2 == ImageProcessingMode.characterParts
            ? (draft.landmarks ?? CharacterLandmarks.defaults())
            : null,
        landmarksDetected: key.$2 == ImageProcessingMode.characterParts && draft.landmarksDetected,
      );
      _taskIds[key] = id;
      _task = null;
      if (restart && prior?.decomposition?.disposition == DecompositionDisposition.open) {
        await _queue.discardDecomposition(prior!.id);
      }
    } on Object catch (error) {
      _error = error;
    } finally {
      _submitting = false;
      _scheduleRefresh();
      _notify();
    }
  }

  Future<void> _taskAction(Future<void> Function(String id) action, {String? targetId}) async {
    final id = targetId ?? taskId;
    if (id == null || submitting) return;
    final key = _key;
    _error = null;
    try {
      await action(id);
    } on Object catch (error) {
      if (_key == key) _error = error;
    }
    _scheduleRefresh();
    _notify();
    await viewReady;
  }

  Future<void> retry({bool confirmResend = false}) => _taskAction(
    (id) => _queue.retryTask(id, confirmDecompositionResend: confirmResend),
    targetId: retryTaskId,
  );
  Future<void> cancelRun() => _taskAction(_queue.cancelTask, targetId: _binding.progressTask?.id);

  Future<void> adopt() async {
    if (!canAdopt) return;
    await _taskAction(_queue.adoptDecomposition);
    if (_error == null) closeReview();
  }

  Future<void> discard() async {
    if (busy) return;
    await _taskAction(_queue.discardDecomposition);
    if (_error == null) {
      _taskIds.remove(_key);
      _task = null;
      _reviewSlot = null;
      _reviewTargets = null;
      _correction = '';
      closeReview();
      _scheduleRefresh();
    }
  }

  void closeReview() {
    if (!reviewing) return;
    _reviewing = false;
    _reviewSlot = null;
    _reviewTargets = null;
    _correction = '';
    _notify();
  }

  Future<CharacterAnalysisResult?> analyzeCharacter(int modelId) async {
    final original = source;
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        !sourceAvailable ||
        original == null) {
      return null;
    }
    final key = _key;
    _visionModelId = modelId;
    _analyzing = true;
    _error = null;
    _notify();
    try {
      final result = await _characterAnalysis.analyze(source: original, modelId: modelId);
      if (_disposed || _key != key) return null;

      final previous = draft;
      final next = previous.withAnalysis(result);
      if (!identical(previous, next)) _change(next);
      return result;
    } finally {
      _analyzing = false;
      _notify();
    }
  }

  Future<ImageLayerSet?> buildLayerSetForCanvas() async {
    final results = draft.results;
    if (results.isEmpty) return null;
    final owner = viewingHistorical ? task : (_approved ?? task);
    final ownerId = owner?.id ?? taskId ?? 'preview';

    return processingLayers(
      results: results,
      resultFiles: _resultFiles,
      ownerId: ownerId,
      mode: mode,
    );
  }

  Future<CharacterBundleExportResult?> exportCharacterBundle(String targetDirectory) async {
    final original = source;
    final results = draft.results;
    if (_exporting ||
        mode != ImageProcessingMode.characterParts ||
        original == null ||
        results.isEmpty) {
      return null;
    }
    _exporting = true;
    _notify();
    try {
      final owner = viewingHistorical ? task : (_approved ?? task);
      final cleanBytes = owner == null ? null : await _queue.decompositionCleanSourceBytes(owner);
      final landmarks =
          (viewingHistorical ? owner?.decomposition?.landmarks : null) ??
          draft.landmarks ??
          owner?.decomposition?.landmarks ??
          CharacterLandmarks.defaults();
      return await _exportService.exportCharacterBundle(
        targetDirectory: targetDirectory,
        bundleName: original.name,
        taskId: owner?.id ?? 'bundle',
        source: original,
        results: results,
        landmarks: landmarks,
        hiddenSlots: draft.hiddenSlots,
        cleanSourcePng: cleanBytes,
      );
    } finally {
      _exporting = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _queue.removeListener(_queueChanged);
    super.dispose();
  }
}
