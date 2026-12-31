import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/image_decomposition_task_data.dart';
import '../models/image_layer.dart';
import '../models/image_processing.dart';
import '../services/db/database_service.dart';
import '../services/media/character_analysis_service.dart';
import '../services/media/character_part_presets.dart';
import '../services/media/decomposition_export_service.dart';
import '../services/tasks/task_queue_service.dart';

class ImageProcessingDraft {
  ImageProcessingDraft({
    Iterable<String> names = const [],
    Iterable<ImageProcessingPin> pins = const [],
    this.marking = false,
    Iterable<ImageProcessingResult> results = const [],
    this.selected = 0,
    this.composite = false,
    this.characterPreset = CharacterPartPreset.detailed,
    this.imageSize = ImageProcessingSize.s2k,
    this.removeBgFirst = false,
    this.characterConcurrency = 2,
    this.includeTwinTails = true,
    this.includeExpressions = true,
    this.landmarks,
    this.landmarksDetected = false,
    this.hasLongBackHair = true,
    Iterable<CharacterPartDraft> characterParts = const [],
    Iterable<int> hiddenSlots = const [],
  }) : names = List.unmodifiable(names),
       pins = List.unmodifiable(pins),
       results = List.unmodifiable(results),
       characterParts = List.unmodifiable(characterParts),
       hiddenSlots = Set.unmodifiable(hiddenSlots);

  final List<String> names;
  final List<ImageProcessingPin> pins;
  final bool marking;
  final List<ImageProcessingResult> results;
  final int selected;
  final bool composite;
  final CharacterPartPreset characterPreset;
  final ImageProcessingSize imageSize;
  final bool removeBgFirst;
  final int characterConcurrency;
  final bool includeTwinTails;
  final bool includeExpressions;
  final CharacterLandmarks? landmarks;
  final bool landmarksDetected;
  final bool hasLongBackHair;
  final List<CharacterPartDraft> characterParts;
  final Set<int> hiddenSlots;

  int get enabledPartCount => characterParts.where((part) => part.enabled).length;
  bool get canEnablePart => enabledPartCount < maxEnabledCharacterParts;

  ImageProcessingDraft copyWith({
    List<String>? names,
    List<ImageProcessingPin>? pins,
    bool? marking,
    List<ImageProcessingResult>? results,
    int? selected,
    bool? composite,
    CharacterPartPreset? characterPreset,
    ImageProcessingSize? imageSize,
    bool? removeBgFirst,
    int? characterConcurrency,
    bool? includeTwinTails,
    bool? includeExpressions,
    CharacterLandmarks? landmarks,
    bool? landmarksDetected,
    bool? hasLongBackHair,
    List<CharacterPartDraft>? characterParts,
    Set<int>? hiddenSlots,
  }) => ImageProcessingDraft(
    names: names ?? this.names,
    pins: pins ?? this.pins,
    marking: marking ?? this.marking,
    results: results ?? this.results,
    selected: selected ?? this.selected,
    composite: composite ?? this.composite,
    characterPreset: characterPreset ?? this.characterPreset,
    imageSize: imageSize ?? this.imageSize,
    removeBgFirst: removeBgFirst ?? this.removeBgFirst,
    characterConcurrency: characterConcurrency ?? this.characterConcurrency,
    includeTwinTails: includeTwinTails ?? this.includeTwinTails,
    includeExpressions: includeExpressions ?? this.includeExpressions,
    landmarks: landmarks ?? this.landmarks,
    landmarksDetected: landmarksDetected ?? this.landmarksDetected,
    hasLongBackHair: hasLongBackHair ?? this.hasLongBackHair,
    characterParts: characterParts ?? this.characterParts,
    hiddenSlots: hiddenSlots ?? this.hiddenSlots,
  );
}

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
      _drafts[_key] ?? _newDraft(mode, sourceHasTransparency: source?.hasTransparency ?? false);
  static ImageProcessingDraft _newDraft(
    ImageProcessingMode mode, {
    bool sourceHasTransparency = false,
  }) => switch (mode) {
    ImageProcessingMode.characterParts => ImageProcessingDraft(
      characterPreset: CharacterPartPreset.detailed,
      imageSize: ImageProcessingSize.s2k,
      removeBgFirst: !sourceHasTransparency,
      characterConcurrency: 2,
      includeTwinTails: true,
      includeExpressions: true,
      characterParts: buildCharacterPartDrafts(
        CharacterPartPreset.detailed,
        hasTwinTails: true,
        includeExpressions: true,
      ),
    ),
    _ => ImageProcessingDraft(
      names: List.filled(switch (mode) {
        ImageProcessingMode.cutout => 1,
        ImageProcessingMode.segment => 2,
        ImageProcessingMode.layers => 3,
        ImageProcessingMode.characterParts => 0,
      }, ''),
    ),
  };

  Map<(String, int, int, int), ImageProcessingResult> _previewCache = {};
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
  bool get busy => _submitting || _isActive(task) || _isActive(_recoveryTask);

  bool _isActive(TaskItem? item) =>
      item != null &&
      (item.status == TaskStatus.pending ||
          item.status == TaskStatus.processing ||
          _queue.isDecompositionExecuting(item.id));

  bool get queued => _progressTask?.status == TaskStatus.pending;
  bool get submitting => _submitting;
  bool _submitting = false;
  bool _loading = false;
  bool get loading => _loading;
  bool _disposed = false;
  int _revision = 0;
  int _customPartSeq = 0;
  bool _restored = false;
  TaskItem? _missingOwner;
  bool get _outputMissing => _missingOwner != null;
  TaskItem? get _recoveryTask {
    final owner = _missingOwner;
    if (owner == null) return task;
    return _queue.queue.where((row) => row.id == owner.id).firstOrNull ?? owner;
  }

  TaskItem? get _progressTask => _isActive(_recoveryTask) ? _recoveryTask : task;
  String? get retryTaskId => _recoveryTask?.id;
  bool get canRetry =>
      task != null &&
      taskData?.disposition != DecompositionDisposition.discarded &&
      (task!.status == TaskStatus.cancelled || task!.status == TaskStatus.failed || _outputMissing);
  int get completed => _progressTask?.decomposition?.finished ?? 0;
  int get total => _progressTask?.decomposition?.steps.length ?? 0;
  ImageProcessingTarget? get currentTarget {
    final data = _progressTask?.decomposition;
    if (data == null) return null;
    final index = data.steps.indexWhere(
      (s) =>
          s.status != DecompositionStepStatus.saved && s.status != DecompositionStepStatus.skipped,
    );
    return index < 0 ? null : data.targets[index];
  }

  List<ImageProcessingTarget> get activeTargets {
    final data = _progressTask?.decomposition;
    if (data == null) return const [];
    final sending = [
      for (final (index, step) in data.steps.indexed)
        if (step.status == DecompositionStepStatus.sending) data.targets[index],
    ];
    if (sending.isNotEmpty) return List.unmodifiable(sending);
    final next = currentTarget;
    return next == null ? const [] : List.unmodifiable([next]);
  }

  Object? _error;
  Object? get error {
    if (_error != null) return _error;
    if (_outputMissing) {
      final recovery = _recoveryTask;
      if (_isActive(recovery)) return null;
      return switch (recovery?.error?['code']) {
        final String code when code == 'inputChanged' || code == 'inputUnavailable' =>
          DecompositionFailure(code),
        _ => const DecompositionFailure('outputMissing'),
      };
    }
    if (task?.status != TaskStatus.failed) return null;
    return DecompositionFailure(
      taskData?.steps
              .where((step) => step.status != DecompositionStepStatus.skipped && step.error != null)
              .firstOrNull
              ?.error ??
          task?.error?['code'] as String? ??
          'generationFailed',
    );
  }

  Future<void> _refreshing = Future.value();
  @visibleForTesting
  Future<void> get viewReady => _refreshing;
  Object? _seenTaskData;
  TaskStatus? _seenStatus;
  TaskItem? _seenTask;
  bool _seenExecuting = false;

  void _queueChanged() {
    if (_loading) return;
    final current = _recoveryTask;
    final data = current?.parameters[ImageDecompositionTaskData.key];
    final executing = current != null && _queue.isDecompositionExecuting(current.id);
    if (identical(_seenTask, current) &&
        identical(_seenTaskData, data) &&
        _seenStatus == current?.status &&
        _seenExecuting == executing) {
      return;
    }
    _seenTask = current;
    _seenTaskData = data;
    _seenStatus = current?.status;
    _seenExecuting = executing;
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
      final approved = ImageDecompositionQueue.approvedDecomposition(rows, key.$2);
      final pinnedId = _taskIds[key];
      final focused =
          rows.where((row) => row.id == pinnedId).firstOrNull ??
          rows.where((row) {
            final data = row.decomposition;
            return data?.mode == key.$2 &&
                data?.disposition == DecompositionDisposition.open &&
                data?.baseId == approved?.id;
          }).firstOrNull ??
          approved;
      final active = focused?.decomposition;
      final formal = active?.disposition == DecompositionDisposition.adopted ? focused : approved;
      final cache = <(String, int, int, int), ImageProcessingResult>{};
      TaskItem? missingOwner;
      Future<ImageProcessingResult?> load(TaskItem owner, int index, int version) async {
        final data = owner.readDecomposition();
        final step = data.steps[index];
        final key = (owner.id, step.slot, step.attempt, version);
        final cached = _previewCache[key];
        if (cached != null && await _queue.decompositionOutputAvailable(owner, step)) {
          return cache[key] = cached;
        }
        final bytes = cached == null ? await _queue.decompositionOutput(owner, step) : null;
        if (bytes == null) {
          missingOwner ??= owner;
          return null;
        }
        return cache[key] = ImageProcessingResult(
          target: data.targets[index],
          png: bytes,
          version: version,
          quality: step.quality,
        );
      }

      // Resolve the newest reference for each slot before reading any bytes.
      // History can contain many older revisions of the same image.
      final byId = {for (final row in rows) row.id: row};
      final lineage = <TaskItem>[];
      final visited = <String>{};
      for (
        var row = formal;
        row != null && visited.add(row.id);
        row = byId[row.decomposition?.baseId]
      ) {
        lineage.add(row);
      }
      var refs = <int, (TaskItem, int, int)>{};
      for (final row in lineage.reversed) {
        final data = row.readDecomposition();
        final next = data.single ? Map.of(refs) : <int, (TaskItem, int, int)>{};
        for (final (index, target) in data.targets.indexed) {
          if (target.isPreprocess) continue;
          if (data.steps[index].status == DecompositionStepStatus.skipped) continue;
          next[target.slot] = (row, index, (refs[target.slot]?.$3 ?? 0) + 1);
        }
        refs = next;
      }
      final results = <ImageProcessingResult>[];
      final resultFiles = <int, String>{};
      for (final (owner, index, version) in refs.values) {
        if (!current()) return;
        if (await load(owner, index, version) case final result?) {
          results.add(result);
          final step = owner.readDecomposition().steps[index];
          final filePath = await _queue.decompositionOutputPath(owner, step);
          if (filePath != null) resultFiles[result.target.slot] = filePath;
        }
      }
      if (key.$2 == ImageProcessingMode.characterParts) {
        results.sort(
          (a, b) => (a.target.zIndex ?? a.target.slot).compareTo(b.target.zIndex ?? b.target.slot),
        );
      }
      final previews = <ImageProcessingResult>[];
      if (focused != null && active?.disposition == DecompositionDisposition.open) {
        for (final (index, step) in active!.steps.indexed) {
          if (!current()) return;
          if (step.status != DecompositionStepStatus.saved || active.targets[index].isPreprocess) {
            continue;
          }
          if (await load(focused, index, (refs[step.slot]?.$3 ?? 0) + 1) case final result?) {
            previews.add(result);
          }
        }
        if (key.$2 == ImageProcessingMode.characterParts) {
          previews.sort(
            (a, b) =>
                (a.target.zIndex ?? a.target.slot).compareTo(b.target.zIndex ?? b.target.slot),
          );
        }
      }
      if (!current()) return;
      _task = focused;
      _approved = approved;
      if (focused != null) {
        _taskIds[key] = focused.id;
      } else {
        _taskIds.remove(key);
      }
      final previous =
          _drafts[key] ??
          _newDraft(key.$2, sourceHasTransparency: source?.hasTransparency ?? false);
      final prefill = !_drafts.containsKey(key) ? active : null;
      final fullPrefillData = prefill == null
          ? null
          : !prefill.single
          ? prefill
          : key.$2 == ImageProcessingMode.characterParts
          ? lineage.map((row) => row.decomposition).where((d) => d != null && !d.single).firstOrNull
          : null;
      final names =
          prefill == null || prefill.single || key.$2 == ImageProcessingMode.characterParts
          ? null
          : [
              for (final target in prefill.targets)
                if (!target.isBackground) target.subject,
            ];
      final characterParts = fullPrefillData != null && key.$2 == ImageProcessingMode.characterParts
          ? [
              for (final target in fullPrefillData.targets)
                if (!target.isPreprocess)
                  CharacterPartDraft(
                    id:
                        (target.role == 'custom' ||
                            characterPartSpecForRole(target.role ?? '') == null)
                        ? 'custom_${++_customPartSeq}'
                        : null,
                    role: target.role ?? 'custom',
                    name: target.subject,
                    zIndex: target.zIndex ?? (target.slot * 10),
                    partKind: target.partKind ?? CharacterPartKind.amodal,
                    optional: target.optional,
                    isCustom:
                        target.role == 'custom' ||
                        characterPartSpecForRole(target.role ?? '') == null,
                    depth: target.depth ?? 0,
                    followHead: target.followHead ?? 1,
                    physicsWeight: target.physicsWeight ?? 0,
                    meshCols: target.meshCols ?? 12,
                    meshRows: target.meshRows ?? 12,
                  ),
            ]
          : null;
      if (prefill != null && focused?.modelDbId != null) {
        _choices.putIfAbsent(key.$2, () => focused!.modelDbId!);
      }
      final resultSlots = {for (final r in results) r.target.slot};
      final hiddenSlots = {
        for (final slot in previous.hiddenSlots)
          if (resultSlots.contains(slot)) slot,
      };
      _drafts[key] = previous.copyWith(
        names: names,
        pins: prefill?.targets.first.pins,
        marking: prefill?.targets.first.pins.isNotEmpty,
        characterPreset: fullPrefillData?.characterPreset,
        imageSize: fullPrefillData?.imageSize,
        removeBgFirst: fullPrefillData != null && key.$2 == ImageProcessingMode.characterParts
            ? fullPrefillData.removeBgFirst
            : null,
        characterConcurrency:
            fullPrefillData != null && key.$2 == ImageProcessingMode.characterParts
            ? fullPrefillData.concurrency
            : null,
        includeTwinTails: characterParts?.any(
          (p) => p.role == 'twin_tail_l' || p.role == 'twin_tail_r',
        ),
        includeExpressions: characterParts?.any(
          (p) => p.partKind == CharacterPartKind.generatedDiff,
        ),
        landmarks: fullPrefillData?.landmarks,
        landmarksDetected: fullPrefillData?.landmarksDetected,
        characterParts: characterParts,
        hiddenSlots: hiddenSlots,
        results: results,
        selected: results.isEmpty ? 0 : previous.selected.clamp(0, results.length - 1),
      );
      _previewCache = cache;
      _resultFiles = Map.unmodifiable(resultFiles);
      _compositeCoverage = formal?.decomposition?.compositeCoverage;
      _candidates = active?.initial == false ? List.unmodifiable(previews) : const [];
      _partial = List.unmodifiable(previews);
      _missingOwner = missingOwner;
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
  bool get valid {
    if (!sourceAvailable) return false;
    if (mode == ImageProcessingMode.characterParts) {
      final enabled = draft.characterParts.where((p) => p.enabled).toList();
      return enabled.isNotEmpty &&
          enabled.length <= maxEnabledCharacterParts &&
          enabled.every((p) => p.name.trim().isNotEmpty);
    }
    return draft.names.every((name) => name.trim().isNotEmpty);
  }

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
    final previousTask = _recoveryTask;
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

  void setCount(int count) {
    if (_locked || count == draft.names.length) return;
    final allowed = switch (mode) {
      ImageProcessingMode.cutout || ImageProcessingMode.characterParts => false,
      ImageProcessingMode.segment => count >= 2 && count <= 8,
      ImageProcessingMode.layers => count >= 3 && count <= 6,
    };
    if (!allowed) return;
    final names = draft.names;
    _change(draft.copyWith(names: List.generate(count, (i) => i < names.length ? names[i] : '')));
  }

  List<CharacterPartDraft> _rebuildCharacterParts({
    required CharacterPartPreset preset,
    required bool includeTwinTails,
    required bool includeExpressions,
  }) {
    final existingByRole = {
      for (final p in draft.characterParts)
        if (!p.isCustom) p.role: p,
    };
    final built = buildCharacterPartDrafts(
      preset,
      hasTwinTails: includeTwinTails,
      includeExpressions: includeExpressions,
    );
    final merged = [
      for (final part in built)
        existingByRole[part.role] == null
            ? part
            : part.copyWith(
                enabled: existingByRole[part.role]!.enabled,
                customInstruction: existingByRole[part.role]!.customInstruction,
              ),
      for (final part in draft.characterParts)
        if (part.isCustom) part,
    ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    // Keep custom parts and retained choices. A larger preset can introduce
    // more defaults than there are available slots; leave those unchecked.
    var available =
        maxEnabledCharacterParts -
        merged.where((p) => p.enabled && (p.isCustom || existingByRole.containsKey(p.role))).length;
    for (final (index, part) in merged.indexed) {
      if (part.isCustom || existingByRole.containsKey(part.role) || !part.enabled) continue;
      if (available > 0) {
        available--;
      } else {
        merged[index] = part.copyWith(enabled: false);
      }
    }
    return merged;
  }

  void setCharacterPreset(CharacterPartPreset preset) {
    if (_locked || mode != ImageProcessingMode.characterParts || draft.characterPreset == preset) {
      return;
    }
    _change(
      draft.copyWith(
        characterPreset: preset,
        characterParts: _rebuildCharacterParts(
          preset: preset,
          includeTwinTails: draft.includeTwinTails,
          includeExpressions: draft.includeExpressions,
        ),
      ),
    );
  }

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

  void setIncludeTwinTails(bool value) {
    if (_locked || mode != ImageProcessingMode.characterParts || draft.includeTwinTails == value) {
      return;
    }
    _change(
      draft.copyWith(
        includeTwinTails: value,
        characterParts: _rebuildCharacterParts(
          preset: draft.characterPreset,
          includeTwinTails: value,
          includeExpressions: draft.includeExpressions,
        ),
      ),
    );
  }

  void setIncludeExpressions(bool value) {
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        draft.includeExpressions == value) {
      return;
    }
    _change(
      draft.copyWith(
        includeExpressions: value,
        characterParts: _rebuildCharacterParts(
          preset: draft.characterPreset,
          includeTwinTails: draft.includeTwinTails,
          includeExpressions: value,
        ),
      ),
    );
  }

  void toggleCharacterPart(int index) {
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        index < 0 ||
        index >= draft.characterParts.length) {
      return;
    }
    final next = [...draft.characterParts];
    if (!next[index].enabled && !draft.canEnablePart) return;
    next[index] = next[index].copyWith(enabled: !next[index].enabled);
    _change(draft.copyWith(characterParts: next));
  }

  void setCharacterPartName(int index, String value) {
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        index < 0 ||
        index >= draft.characterParts.length ||
        draft.characterParts[index].name == value) {
      return;
    }
    final next = [...draft.characterParts];
    next[index] = next[index].copyWith(name: value);
    _change(draft.copyWith(characterParts: next));
  }

  void setCharacterPartInstruction(int index, String value) {
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        index < 0 ||
        index >= draft.characterParts.length ||
        draft.characterParts[index].customInstruction == value) {
      return;
    }
    final next = [...draft.characterParts];
    next[index] = next[index].copyWith(customInstruction: value);
    _change(draft.copyWith(characterParts: next));
  }

  void addCustomCharacterPart(String defaultName) {
    if (_locked || mode != ImageProcessingMode.characterParts || !draft.canEnablePart) {
      return;
    }
    final next = [
      ...draft.characterParts,
      CharacterPartDraft(
        id: 'custom_${++_customPartSeq}',
        role: 'custom',
        name: defaultName,
        zIndex: 65,
        partKind: CharacterPartKind.amodal,
        isCustom: true,
      ),
    ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    _change(draft.copyWith(characterParts: next));
  }

  void removeCustomCharacterPart(int index) {
    if (_locked ||
        mode != ImageProcessingMode.characterParts ||
        index < 0 ||
        index >= draft.characterParts.length ||
        !draft.characterParts[index].isCustom) {
      return;
    }
    final next = [...draft.characterParts]..removeAt(index);
    _change(draft.copyWith(characterParts: next));
  }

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

  List<ImageProcessingTarget> _targets() {
    if (mode == ImageProcessingMode.characterParts) {
      final enabled = [
        for (final part in draft.characterParts)
          if (part.enabled) part,
      ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
      var slot = 0;
      return [
        if (draft.removeBgFirst)
          ImageProcessingTarget(
            slot: slot++,
            subject: 'clean_source',
            role: 'clean_source',
            zIndex: 0,
            partKind: CharacterPartKind.cleanSource,
            promptOverride: kRemoveBgPrompt,
            isPreprocess: true,
          ),
        for (final part in enabled)
          ImageProcessingTarget(
            slot: slot++,
            subject: part.name.trim(),
            role: part.role,
            zIndex: part.zIndex,
            partKind: part.partKind,
            promptOverride: buildCharacterPartPrompt(part, preset: draft.characterPreset),
            optional: part.optional,
            depth: part.depth,
            followHead: part.followHead,
            physicsWeight: part.physicsWeight,
            meshCols: part.meshCols,
            meshRows: part.meshRows,
          ),
      ];
    }
    final names = draft.names.map((name) => name.trim()).toList();
    return [
      if (mode == ImageProcessingMode.layers)
        ImageProcessingTarget(slot: 0, subject: '', isBackground: true, removeSubjects: names),
      for (final (index, name) in names.indexed)
        ImageProcessingTarget(
          slot: mode == ImageProcessingMode.layers ? index + 1 : index,
          subject: name,
          pins: draft.marking && mode == ImageProcessingMode.cutout ? draft.pins : const [],
        ),
    ];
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
    _reviewTargets = current == null ? _targets() : [current.target];
    _correction = initialCorrection?.trim() ?? '';
    _error = null;
    _notify();
    return true;
  }

  Future<void> run(int modelId, {String? correction, bool restart = false}) async {
    final original = source;
    final targets = _reviewTargets ?? _targets();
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
  Future<void> cancelRun() => _taskAction(_queue.cancelTask, targetId: _progressTask?.id);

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
      if (result.detected) {
        _change(
          draft.copyWith(
            landmarks: result.landmarks,
            landmarksDetected: true,
            hasLongBackHair: result.hasLongBackHair,
            includeTwinTails: result.hasTwinTails,
            characterParts: _rebuildCharacterParts(
              preset: draft.characterPreset,
              includeTwinTails: result.hasTwinTails,
              includeExpressions: draft.includeExpressions,
            ),
          ),
        );
      } else if (draft.landmarks == null) {
        _change(draft.copyWith(landmarks: result.landmarks, landmarksDetected: false));
      }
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
    final layers = <ImageLayer>[];
    for (var i = 0; i < results.length; i++) {
      final r = results[i];
      final path = _resultFiles[r.target.slot];
      if (path == null || !await File(path).exists()) continue;
      final isBase = mode == ImageProcessingMode.layers && r.target.isBackground;
      layers.add(
        ImageLayer(
          path: path,
          setId: 'workspace:$ownerId',
          zIndex: isBase
              ? 0
              : mode == ImageProcessingMode.characterParts
              ? math.max(1, r.target.zIndex ?? (i + 1))
              : r.target.slot + 1,
          name: r.target.subject,
          description: r.target.role,
        ),
      );
    }
    final set = ImageLayerSet('workspace:$ownerId', layers);
    return set.overlays.isEmpty ? null : set;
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
