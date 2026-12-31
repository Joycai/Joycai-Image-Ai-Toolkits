import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/llm_channel.dart';
import '../models/llm_model.dart';
import '../models/workflow/workflow_batch.dart';
import '../models/workflow/workflow_edge.dart';
import '../models/workflow/workflow_graph.dart';
import '../models/workflow/workflow_node.dart';
import '../models/workflow/workflow_port.dart';
import '../models/workflow/workflow_run.dart';
import '../services/db/database_service.dart';
import '../services/db/repositories/workflow_repository.dart';
import '../services/tasks/task_queue_service.dart';
import '../services/workflow/workflow_codec.dart';
import '../services/workflow/workflow_signature.dart';
import '../services/workflow/workflow_templates.dart';
import '../services/workflow/workflow_validator.dart';

/// Rejection reasons returned by [WorkflowState.connectPorts].
enum WorkflowConnectResult {
  connected,
  alreadyConnected,
  missingNodeOrPort,
  incompatibleType,
  wouldCreateCycle,
}

/// Manages saved workflows, active graph editing (with undo/redo), selection,
/// validation, dirty propagation, and live run state from [TaskQueueService].
class WorkflowState extends ChangeNotifier {
  WorkflowState(this._taskQueue, {DatabaseService? database})
    : _db = database ?? DatabaseService() {
    _eventSub = _taskQueue.eventStream.listen(_onTaskEvent);
  }

  final TaskQueueService _taskQueue;
  final DatabaseService _db;
  late final WorkflowRepository _repo = WorkflowRepository(db: _db);
  late final StreamSubscription<TaskEvent> _eventSub;
  static const _uuid = Uuid();
  static const int _maxUndoDepth = 50;

  // Immutable snapshots — always hand out a new list/document before notifying.
  List<WorkflowDocument> _workflows = const [];
  WorkflowDocument? _activeWorkflow;
  WorkflowRunDocument? _activeRun;
  List<WorkflowRunDocument> _runHistory = const [];
  WorkflowValidationResult? _validation;
  Set<String> _dirtyNodeIds = const {};
  bool _hasUnsavedChanges = false;
  bool _loaded = false;
  bool _submittingRun = false;
  int _switchToken = 0;
  Future<void>? _loadFuture;
  Future<void>? _seedFuture;

  String? _selectedNodeId;
  String? _selectedEdgeId;

  List<LLMModel> _cachedModels = const [];
  List<LLMChannel> _cachedChannels = const [];
  Map<int, String> _cachedGenerationProfiles = const {};

  final List<WorkflowDocument> _undoStack = [];
  final List<WorkflowDocument> _redoStack = [];
  final Map<String, String> _pausedReviewDrafts = {};
  final Set<String> _deletingWorkflowIds = {};
  final Set<String> _resumingDraftKeys = {};

  String _pausedDraftKey(String runId, int? activeBatchIndex, String nodeId, int attempt) =>
      '$runId:${activeBatchIndex ?? -1}:$nodeId:$attempt';

  /// Returns the in-memory draft edited by the user while [nodeId] is paused
  /// for review in the active run, or `null` if none has been edited.
  String? pausedReviewDraftFor(String nodeId) {
    final run = _activeRun;
    if (run == null) return null;
    final state = run.stateOf(nodeId);
    if (state.status != WorkflowNodeStatus.pausedForReview) return null;
    return _pausedReviewDrafts[_pausedDraftKey(
      run.runId,
      run.activeBatchIndex,
      nodeId,
      state.attempt,
    )];
  }

  /// Resolves the prompt text that will be submitted if the user approves a
  /// paused [node] (locked override > in-flight review draft > LLM draft).
  String? resolvedPausedPromptFor(WorkflowNode node, WorkflowNodeRunState runState) {
    if (node.lockOverride && node.config.containsKey('manualPromptOverride')) {
      return node.manualPromptOverride;
    }
    return pausedReviewDraftFor(node.id) ?? runState.pausedPromptDraft;
  }

  /// Stores an unlocked in-flight review edit for [nodeId] scoped to the active
  /// paused run/attempt so it survives rebuilds and reselection without
  /// polluting persistent `node.config['manualPromptOverride']`.
  void setPausedReviewDraft(String nodeId, String text) {
    final run = _activeRun;
    if (run == null) return;
    final state = run.stateOf(nodeId);
    if (state.status != WorkflowNodeStatus.pausedForReview) return;
    final key = _pausedDraftKey(run.runId, run.activeBatchIndex, nodeId, state.attempt);
    if (_pausedReviewDrafts[key] == text) return;
    _pausedReviewDrafts[key] = text;
    notifyListeners();
  }

  void _clearPausedDraftsForRun(String runId) {
    final prefix = '$runId:';
    _pausedReviewDrafts.removeWhere((key, _) => key.startsWith(prefix));
  }

  List<WorkflowDocument> get workflows => _workflows;
  WorkflowDocument? get activeWorkflow => _activeWorkflow;
  WorkflowRunDocument? get activeRun => _activeRun;
  List<WorkflowRunDocument> get runHistory => _runHistory;
  WorkflowValidationResult? get validation => _validation;
  Set<String> get skippedNodeIds => _validation?.skippedNodeIds ?? const {};
  Set<String> get dirtyNodeIds => _dirtyNodeIds;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  bool get loaded => _loaded;
  String? get selectedNodeId => _selectedNodeId;
  String? get selectedEdgeId => _selectedEdgeId;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  WorkflowNode? get selectedNode {
    final id = _selectedNodeId;
    if (id == null) return null;
    return _activeWorkflow?.nodeById(id);
  }

  WorkflowEdge? get selectedEdge {
    final id = _selectedEdgeId;
    if (id == null || _activeWorkflow == null) return null;
    for (final edge in _activeWorkflow!.edges) {
      if (edge.id == id) return edge;
    }
    return null;
  }

  bool get isRunActive {
    if (_submittingRun) return true;
    final status = _activeRun?.status;
    return status == WorkflowRunStatus.pending || status == WorkflowRunStatus.running;
  }

  bool get isPausedForReview => _activeRun?.status == WorkflowRunStatus.pausedForReview;

  void updateModelCatalog({
    List<LLMModel>? models,
    List<LLMChannel>? channels,
    Map<int, String>? generationProfiles,
  }) {
    if (models != null) _cachedModels = List.unmodifiable(models);
    if (channels != null) _cachedChannels = List.unmodifiable(channels);
    if (generationProfiles != null) {
      _cachedGenerationProfiles = Map.unmodifiable(generationProfiles);
    }
    _recomputeDerived();
    notifyListeners();
  }

  Future<void> load({
    List<LLMModel>? models,
    List<LLMChannel>? channels,
    Map<int, String>? generationProfiles,
    WorkflowTemplateLabels? defaultLabels,
    bool seedIfEmpty = true,
  }) async {
    if (models != null) _cachedModels = List.unmodifiable(models);
    if (channels != null) _cachedChannels = List.unmodifiable(channels);
    if (generationProfiles != null) {
      _cachedGenerationProfiles = Map.unmodifiable(generationProfiles);
    }

    if (_loadFuture != null) {
      await _loadFuture;
      if (seedIfEmpty && _workflows.isEmpty) {
        await ensureSeeded(defaultLabels: defaultLabels);
      } else {
        _recomputeDerived();
        notifyListeners();
      }
      return;
    }

    final future = _performLoad(defaultLabels: defaultLabels, seedIfEmpty: seedIfEmpty);
    _loadFuture = future;
    try {
      await future;
    } finally {
      _loadFuture = null;
    }
  }

  Future<void> _performLoad({
    WorkflowTemplateLabels? defaultLabels,
    required bool seedIfEmpty,
  }) async {
    var saved = await _repo.getWorkflows();
    if (saved.isEmpty && seedIfEmpty) {
      final starter = _buildStarterWorkflow(defaultLabels ?? WorkflowTemplateLabels.fallback);
      await _repo.saveWorkflow(starter);
      saved = [starter];
    }

    _workflows = List.unmodifiable(saved);
    _pausedReviewDrafts.clear();
    if (saved.isEmpty) {
      _activeWorkflow = null;
      _activeRun = null;
      _runHistory = const [];
      _selectedNodeId = null;
      _selectedEdgeId = null;
      _loaded = true;
      _recomputeDerived();
      notifyListeners();
      return;
    }
    final preferred = _activeWorkflow == null
        ? saved.first
        : saved.firstWhere((w) => w.id == _activeWorkflow!.id, orElse: () => saved.first);
    _activeWorkflow = preferred;
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    _selectedNodeId = preferred.nodes.isNotEmpty ? preferred.nodes.first.id : null;
    _selectedEdgeId = null;

    await _loadRunsFor(preferred.id);
    _loaded = true;
    _recomputeDerived();
    notifyListeners();
  }

  /// Lazily seeds the starter workflow using the active locale when the DB is empty.
  Future<void> ensureSeeded({WorkflowTemplateLabels? defaultLabels}) {
    final inFlight = _seedFuture;
    if (inFlight != null) return inFlight;
    final future = _performEnsureSeeded(defaultLabels: defaultLabels);
    _seedFuture = future;
    return future.whenComplete(() {
      if (identical(_seedFuture, future)) _seedFuture = null;
    });
  }

  Future<void> _performEnsureSeeded({WorkflowTemplateLabels? defaultLabels}) async {
    if (_loadFuture != null) {
      await _loadFuture;
    }
    if (_workflows.isNotEmpty) return;
    final existing = await _repo.getWorkflows();
    if (existing.isNotEmpty) {
      await load(defaultLabels: defaultLabels, seedIfEmpty: false);
      return;
    }
    final starter = _buildStarterWorkflow(defaultLabels ?? WorkflowTemplateLabels.fallback);
    await _repo.saveWorkflow(starter);
    if (_workflows.isNotEmpty) {
      await _repo.deleteWorkflow(starter.id);
      return;
    }
    _workflows = List.unmodifiable([starter]);
    _activeWorkflow = starter;
    _activeRun = null;
    _runHistory = const [];
    _pausedReviewDrafts.clear();
    _hasUnsavedChanges = false;
    _selectedNodeId = starter.nodes.isNotEmpty ? starter.nodes.first.id : null;
    _selectedEdgeId = null;
    _loaded = true;
    _recomputeDerived();
    notifyListeners();
  }

  WorkflowDocument _buildStarterWorkflow(WorkflowTemplateLabels labels) {
    final chatModels = _cachedModels
        .where((m) => m.tag == 'chat' || m.tag == 'multimodal')
        .toList();
    final imageModels = _cachedModels.where((m) => m.tag == 'image').toList();
    return WorkflowTemplates.build(
      WorkflowTemplateId.cosplayDualSynthesis,
      labels: labels,
      chatModels: chatModels,
      imageModels: imageModels,
    );
  }

  Future<void> _loadRunsFor(String workflowId, {int? expectedToken}) async {
    final history = await _repo.getWorkflowRuns(workflowId, limit: 20);
    if (_activeWorkflow?.id != workflowId) return;
    if (expectedToken != null && expectedToken != _switchToken) return;
    _runHistory = List.unmodifiable(history);
    _activeRun = history.isNotEmpty ? history.first : null;
  }

  Future<void> selectWorkflow(String workflowId) async {
    final doc = _workflows.cast<WorkflowDocument?>().firstWhere(
      (w) => w?.id == workflowId,
      orElse: () => null,
    );
    if (doc == null) return;
    if (_activeWorkflow?.id == doc.id) return;
    final token = ++_switchToken;
    await _selectWorkflowWithToken(workflowId, token: token);
  }

  Future<void> _selectWorkflowWithToken(String workflowId, {required int token}) async {
    if (_hasUnsavedChanges && _activeWorkflow != null) {
      await saveActiveWorkflow();
      if (token != _switchToken) return;
    }
    final target = _workflows.cast<WorkflowDocument?>().firstWhere(
      (w) => w?.id == workflowId,
      orElse: () => null,
    );
    if (target == null || token != _switchToken) return;
    _activeWorkflow = target;
    _activeRun = null;
    _runHistory = const [];
    _pausedReviewDrafts.clear();
    _hasUnsavedChanges = false;
    _undoStack.clear();
    _redoStack.clear();
    _selectedNodeId = target.nodes.isNotEmpty ? target.nodes.first.id : null;
    _selectedEdgeId = null;
    _recomputeDerived();
    notifyListeners();
    await _loadRunsFor(target.id, expectedToken: token);
    if (token != _switchToken) return;
    _recomputeDerived();
    notifyListeners();
  }

  Future<WorkflowDocument> createFromTemplate(
    WorkflowTemplateId templateId, {
    WorkflowTemplateLabels? labels,
    List<LLMModel>? chatModels,
    List<LLMModel>? imageModels,
    List<LLMModel>? imageProcessModels,
  }) async {
    final token = ++_switchToken;
    if (_hasUnsavedChanges && _activeWorkflow != null) {
      await saveActiveWorkflow();
    }
    final effectiveChat =
        chatModels ?? _cachedModels.where((m) => m.tag == 'chat' || m.tag == 'multimodal').toList();
    final effectiveImage = imageModels ?? _cachedModels.where((m) => m.tag == 'image').toList();
    final effectiveProcess =
        imageProcessModels ??
        [
          for (final model in effectiveImage)
            if (_cachedChannels.any(
              (ch) =>
                  ch.id == model.channelId &&
                  WorkflowValidator.supportsImageProcessOperation(
                    model: model,
                    channel: ch,
                    operation: WorkflowImageProcessOperation.cutout,
                    generationProfile: model.id != null
                        ? _cachedGenerationProfiles[model.id!]
                        : null,
                  ),
            ))
              model,
        ];
    final doc = WorkflowTemplates.build(
      templateId,
      labels: labels ?? WorkflowTemplateLabels.fallback,
      chatModels: effectiveChat,
      imageModels: effectiveImage,
      imageProcessModels: effectiveProcess,
      sortOrder: _workflows.length,
    );
    await _repo.saveWorkflow(doc);
    if (!_workflows.any((w) => w.id == doc.id)) {
      _workflows = List.unmodifiable([..._workflows, doc]);
    }
    if (token == _switchToken) {
      _activeWorkflow = doc;
      _activeRun = null;
      _runHistory = const [];
      _pausedReviewDrafts.clear();
      _hasUnsavedChanges = false;
      _undoStack.clear();
      _redoStack.clear();
      _selectedNodeId = doc.nodes.isNotEmpty ? doc.nodes.first.id : null;
      _selectedEdgeId = null;
      _recomputeDerived();
    }
    notifyListeners();
    return doc;
  }

  Future<void> saveActiveWorkflow() async {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final stamped = doc.copyWith(updatedAt: DateTime.now());
    await _repo.updateWorkflow(stamped);
    if (identical(_activeWorkflow, doc)) {
      _workflows = List.unmodifiable([for (final w in _workflows) identical(w, doc) ? stamped : w]);
      _activeWorkflow = stamped;
      _hasUnsavedChanges = false;
    } else {
      final hasExact = _workflows.any((w) => identical(w, doc));
      if (hasExact) {
        _workflows = List.unmodifiable([
          for (final w in _workflows) identical(w, doc) ? stamped : w,
        ]);
      }
    }
    notifyListeners();
  }

  Future<bool> renameWorkflowById(String workflowId, String rawName, {bool persist = true}) async {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return false;
    final active = _activeWorkflow;
    if (active != null && active.id == workflowId) {
      if (active.name == trimmed) return true;
      final now = DateTime.now();
      final renamed = active.copyWith(name: trimmed, updatedAt: now);
      if (persist) {
        await _repo.updateWorkflow(renamed);
      }
      final current = _activeWorkflow;
      if (current == null || current.id != workflowId) {
        _workflows = List.unmodifiable([
          for (final w in _workflows)
            w.id == workflowId ? w.copyWith(name: trimmed, updatedAt: now) : w,
        ]);
        notifyListeners();
        return true;
      }
      final unchangedDuringSave = identical(current, active);
      final merged = unchangedDuringSave
          ? renamed
          : current.copyWith(name: trimmed, updatedAt: now);
      _undoStack.add(current);
      if (_undoStack.length > _maxUndoDepth) _undoStack.removeAt(0);
      _redoStack.clear();
      _activeWorkflow = merged;
      _workflows = List.unmodifiable([for (final w in _workflows) w.id == merged.id ? merged : w]);
      _hasUnsavedChanges = !(persist && unchangedDuringSave);
      _recomputeDerived();
      notifyListeners();
      return true;
    }

    final target = _workflows.cast<WorkflowDocument?>().firstWhere(
      (w) => w?.id == workflowId,
      orElse: () => null,
    );
    if (target == null) return false;
    if (target.name == trimmed) return true;
    final now = DateTime.now();
    final renamed = target.copyWith(name: trimmed, updatedAt: now);
    if (persist) {
      await _repo.updateWorkflow(renamed);
    }
    final updatedActive = _activeWorkflow?.id == workflowId
        ? _activeWorkflow!.copyWith(name: trimmed, updatedAt: now)
        : null;
    if (updatedActive != null) {
      _activeWorkflow = updatedActive;
    }
    _workflows = List.unmodifiable([
      for (final w in _workflows)
        w.id == workflowId ? (updatedActive ?? w.copyWith(name: trimmed, updatedAt: now)) : w,
    ]);
    notifyListeners();
    return true;
  }

  Future<WorkflowDocument?> duplicateWorkflow(
    String workflowId, {
    required String Function(String originalName) copyNameBuilder,
  }) async {
    final exists = _activeWorkflow?.id == workflowId || _workflows.any((w) => w.id == workflowId);
    if (!exists) return null;
    final token = ++_switchToken;
    if (_hasUnsavedChanges && _activeWorkflow != null) {
      await saveActiveWorkflow();
    }
    final source = _activeWorkflow?.id == workflowId
        ? _activeWorkflow
        : _workflows.cast<WorkflowDocument?>().firstWhere(
            (w) => w?.id == workflowId,
            orElse: () => null,
          );
    if (source == null) return null;

    final now = DateTime.now();
    final cloned = WorkflowDocument.fromJson(source.toJson());
    final builtName = copyNameBuilder(source.name).trim();
    final copy = cloned.copyWith(
      id: _uuid.v4(),
      name: builtName.isEmpty ? source.name : builtName,
      createdAt: now,
      updatedAt: now,
      sortOrder: _workflows.length,
    );
    await _repo.saveWorkflow(copy);
    if (!_workflows.any((w) => w.id == copy.id)) {
      _workflows = List.unmodifiable([..._workflows, copy]);
    }
    if (token == _switchToken) {
      _activeWorkflow = copy;
      _activeRun = null;
      _runHistory = const [];
      _pausedReviewDrafts.clear();
      _hasUnsavedChanges = false;
      _undoStack.clear();
      _redoStack.clear();
      _selectedNodeId = copy.nodes.firstOrNull?.id;
      _selectedEdgeId = null;
      _recomputeDerived();
    }
    notifyListeners();
    return copy;
  }

  Future<bool> deleteWorkflow(String workflowId, {WorkflowTemplateLabels? blankLabels}) async {
    _deletingWorkflowIds.add(workflowId);
    try {
      // Cancel any active or paused tasks belonging to the deleted workflow.
      final tasksToCancel = [
        for (final task in _taskQueue.queue)
          if (task.workflowRun?.workflowId == workflowId && !task.isTerminal) task.id,
      ];
      for (final taskId in tasksToCancel) {
        await _taskQueue.cancelTask(taskId);
      }
      await _repo.deleteWorkflow(workflowId);
      var remaining = _workflows.where((w) => w.id != workflowId).toList();
      var resetToBlank = false;
      if (remaining.isEmpty) {
        final blank = WorkflowTemplates.build(
          WorkflowTemplateId.blank,
          labels: blankLabels ?? WorkflowTemplateLabels.blankFallback,
          sortOrder: 0,
        );
        await _repo.saveWorkflow(blank);
        // Re-check current list in case another workflow was created while awaiting.
        final fresh = _workflows.where((w) => w.id != workflowId).toList();
        if (fresh.isNotEmpty) {
          await _repo.deleteWorkflow(blank.id);
          final refreshed = _workflows.where((w) => w.id != workflowId).toList();
          if (refreshed.isNotEmpty) {
            remaining = refreshed;
          } else {
            await _repo.saveWorkflow(blank);
            remaining = [blank];
            resetToBlank = true;
          }
        } else {
          remaining = [blank];
          resetToBlank = true;
        }
      }
      _workflows = List.unmodifiable(remaining);
      if (_activeWorkflow?.id == workflowId || resetToBlank) {
        final token = ++_switchToken;
        _activeWorkflow = remaining.first;
        _activeRun = null;
        _runHistory = const [];
        _pausedReviewDrafts.clear();
        _hasUnsavedChanges = false;
        _undoStack.clear();
        _redoStack.clear();
        _selectedNodeId = _activeWorkflow?.nodes.firstOrNull?.id;
        _selectedEdgeId = null;
        _recomputeDerived();
        notifyListeners();
        if (!resetToBlank) {
          await _loadRunsFor(_activeWorkflow!.id, expectedToken: token);
          if (token != _switchToken) return resetToBlank;
          _recomputeDerived();
          notifyListeners();
        }
        return resetToBlank;
      }
      notifyListeners();
      return resetToBlank;
    } finally {
      _deletingWorkflowIds.remove(workflowId);
    }
  }

  String? exportActiveJson() {
    final doc = _activeWorkflow;
    if (doc == null) return null;
    return WorkflowCodec.exportSanitizedJson(doc);
  }

  Future<WorkflowDocument> importJson(String rawJson) async {
    final imported = WorkflowCodec.importSanitizedJson(rawJson, models: _cachedModels);
    final token = ++_switchToken;
    if (_hasUnsavedChanges && _activeWorkflow != null) {
      await saveActiveWorkflow();
    }
    final stamped = imported.copyWith(sortOrder: _workflows.length);
    await _repo.saveWorkflow(stamped);
    if (!_workflows.any((w) => w.id == stamped.id)) {
      _workflows = List.unmodifiable([..._workflows, stamped]);
    }
    if (token == _switchToken) {
      _activeWorkflow = stamped;
      _activeRun = null;
      _runHistory = const [];
      _pausedReviewDrafts.clear();
      _hasUnsavedChanges = false;
      _undoStack.clear();
      _redoStack.clear();
      _selectedNodeId = stamped.nodes.firstOrNull?.id;
      _selectedEdgeId = null;
      _recomputeDerived();
    }
    notifyListeners();
    return stamped;
  }

  void _applyEdit(WorkflowDocument next, {bool recordUndo = true}) {
    final prev = _activeWorkflow;
    if (prev == null) return;
    if (recordUndo) {
      _undoStack.add(prev);
      if (_undoStack.length > _maxUndoDepth) _undoStack.removeAt(0);
      _redoStack.clear();
    }
    _activeWorkflow = next.copyWith(updatedAt: DateTime.now());
    _workflows = List.unmodifiable([
      for (final w in _workflows) w.id == _activeWorkflow!.id ? _activeWorkflow! : w,
    ]);
    _hasUnsavedChanges = true;
    _recomputeDerived();
    notifyListeners();
  }

  void _pruneSelection() {
    final doc = _activeWorkflow;
    if (doc == null) {
      _selectedNodeId = null;
      _selectedEdgeId = null;
      return;
    }
    if (_selectedNodeId != null && doc.nodeById(_selectedNodeId!) == null) {
      _selectedNodeId = null;
    }
    if (_selectedEdgeId != null && !doc.edges.any((e) => e.id == _selectedEdgeId)) {
      _selectedEdgeId = null;
    }
  }

  void undo() {
    if (_undoStack.isEmpty || _activeWorkflow == null) return;
    _redoStack.add(_activeWorkflow!);
    final restored = _undoStack.removeLast();
    _activeWorkflow = restored;
    _workflows = List.unmodifiable([
      for (final w in _workflows) w.id == restored.id ? restored : w,
    ]);
    _pruneSelection();
    _hasUnsavedChanges = true;
    _recomputeDerived();
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty || _activeWorkflow == null) return;
    _undoStack.add(_activeWorkflow!);
    final restored = _redoStack.removeLast();
    _activeWorkflow = restored;
    _workflows = List.unmodifiable([
      for (final w in _workflows) w.id == restored.id ? restored : w,
    ]);
    _pruneSelection();
    _hasUnsavedChanges = true;
    _recomputeDerived();
    notifyListeners();
  }

  void selectNode(String? nodeId) {
    if (_selectedNodeId == nodeId && _selectedEdgeId == null) return;
    _selectedNodeId = nodeId;
    _selectedEdgeId = null;
    notifyListeners();
  }

  void selectEdge(String? edgeId) {
    if (_selectedEdgeId == edgeId && _selectedNodeId == null) return;
    _selectedEdgeId = edgeId;
    _selectedNodeId = null;
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedNodeId == null && _selectedEdgeId == null) return;
    _selectedNodeId = null;
    _selectedEdgeId = null;
    notifyListeners();
  }

  void renameWorkflow(String name) {
    final doc = _activeWorkflow;
    final trimmed = name.trim();
    if (doc == null || trimmed.isEmpty || trimmed == doc.name) return;
    _applyEdit(doc.copyWith(name: trimmed));
  }

  void updateViewport(WorkflowViewport viewport) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final updated = doc.copyWith(viewport: viewport);
    _activeWorkflow = updated;
    _workflows = List.unmodifiable([for (final w in _workflows) w.id == updated.id ? updated : w]);
  }

  WorkflowNode? addNode(
    WorkflowNodeType type, {
    required String title,
    double? x,
    double? y,
    Map<String, dynamic> config = const {},
  }) {
    final doc = _activeWorkflow;
    if (doc == null) return null;
    final defaultX = x ?? (120.0 + (doc.nodes.length % 4) * 60.0);
    final defaultY = y ?? (120.0 + (doc.nodes.length % 4) * 48.0);
    final node = WorkflowNode(
      id: 'n_${_uuid.v4().substring(0, 8)}',
      type: type,
      title: title,
      x: defaultX,
      y: defaultY,
      config: config,
    );
    _selectedNodeId = node.id;
    _selectedEdgeId = null;
    _applyEdit(doc.copyWith(nodes: [...doc.nodes, node]));
    return node;
  }

  void moveNode(String nodeId, double x, double y, {bool recordUndo = true}) {
    final doc = _activeWorkflow;
    if (doc == null || doc.nodeById(nodeId) == null) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.copyWith(x: x, y: y) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes), recordUndo: recordUndo);
  }

  void updateNodeTitle(String nodeId, String title) {
    final doc = _activeWorkflow;
    if (doc == null || doc.nodeById(nodeId) == null) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.copyWith(title: title) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes));
  }

  void updateNodeConfig(String nodeId, Map<String, dynamic> patch) {
    final doc = _activeWorkflow;
    if (doc == null || doc.nodeById(nodeId) == null) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.withConfigPatch(patch) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes));
  }

  void setNodeEnabled(String nodeId, bool enabled) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final target = doc.nodeById(nodeId);
    if (target == null || target.enabled == enabled) return;
    final nextNodes = [
      for (final node in doc.nodes) node.id == nodeId ? node.copyWith(enabled: enabled) : node,
    ];
    _applyEdit(doc.copyWith(nodes: nextNodes));
  }

  void toggleNodeEnabled(String nodeId) {
    final target = _activeWorkflow?.nodeById(nodeId);
    if (target == null) return;
    setNodeEnabled(nodeId, !target.enabled);
  }

  void deleteSelection() {
    final doc = _activeWorkflow;
    if (doc == null) return;
    if (_selectedNodeId != null) {
      final target = _selectedNodeId!;
      _selectedNodeId = null;
      final nextBatch = doc.batchConfig.copyWith(
        variableNodeIds: doc.batchConfig.variableNodeIds.where((id) => id != target).toList(),
        rows: [
          for (final row in doc.batchConfig.rows)
            row.copyWith(
              values: {
                for (final entry in row.values.entries)
                  if (entry.key != target) entry.key: entry.value,
              },
            ),
        ],
      );
      _applyEdit(
        doc.copyWith(
          nodes: doc.nodes.where((n) => n.id != target).toList(),
          edges: doc.edges
              .where((e) => e.sourceNodeId != target && e.targetNodeId != target)
              .toList(),
          batchConfig: nextBatch,
        ),
      );
    } else if (_selectedEdgeId != null) {
      disconnectEdge(_selectedEdgeId!);
    }
  }

  WorkflowConnectResult connectPorts({
    required String sourceNodeId,
    required String sourcePortId,
    required String targetNodeId,
    required String targetPortId,
  }) {
    final doc = _activeWorkflow;
    if (doc == null) return WorkflowConnectResult.missingNodeOrPort;
    final src = doc.nodeById(sourceNodeId);
    final dst = doc.nodeById(targetNodeId);
    if (src == null || dst == null) return WorkflowConnectResult.missingNodeOrPort;

    final srcPort = workflowPortById(src.type, sourcePortId, WorkflowPortDirection.output);
    final dstPort = workflowPortById(dst.type, targetPortId, WorkflowPortDirection.input);
    if (srcPort == null || dstPort == null) return WorkflowConnectResult.missingNodeOrPort;

    if (!isWorkflowPortCompatible(srcPort.type, dstPort.type)) {
      return WorkflowConnectResult.incompatibleType;
    }
    if (WorkflowValidator.wouldCreateCycle(doc, sourceNodeId, targetNodeId)) {
      return WorkflowConnectResult.wouldCreateCycle;
    }
    final already = doc.edges.any(
      (e) =>
          e.sourceNodeId == sourceNodeId &&
          e.sourcePortId == sourcePortId &&
          e.targetNodeId == targetNodeId &&
          e.targetPortId == targetPortId,
    );
    if (already) return WorkflowConnectResult.alreadyConnected;

    final nextEdges = List<WorkflowEdge>.of(doc.edges);
    if (!dstPort.multiInput) {
      nextEdges.removeWhere(
        (e) => e.targetNodeId == targetNodeId && e.targetPortId == targetPortId,
      );
    }
    final existingCount = nextEdges
        .where((e) => e.targetNodeId == targetNodeId && e.targetPortId == targetPortId)
        .length;
    nextEdges.add(
      WorkflowEdge(
        id: 'e_${_uuid.v4().substring(0, 8)}',
        sourceNodeId: sourceNodeId,
        sourcePortId: sourcePortId,
        targetNodeId: targetNodeId,
        targetPortId: targetPortId,
        order: existingCount,
      ),
    );
    _applyEdit(doc.copyWith(edges: nextEdges));
    return WorkflowConnectResult.connected;
  }

  void disconnectEdge(String edgeId) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final removed = doc.edges.cast<WorkflowEdge?>().firstWhere(
      (e) => e?.id == edgeId,
      orElse: () => null,
    );
    if (removed == null) return;
    if (_selectedEdgeId == edgeId) _selectedEdgeId = null;
    final remaining = doc.edges.where((e) => e.id != edgeId).toList();
    // Re-number sibling edges on the same target port cleanly.
    final siblings =
        remaining
            .where(
              (e) =>
                  e.targetNodeId == removed.targetNodeId && e.targetPortId == removed.targetPortId,
            )
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final orderMap = {for (var i = 0; i < siblings.length; i++) siblings[i].id: i};
    final renumbered = [
      for (final edge in remaining)
        if (orderMap[edge.id] case final ord?) edge.copyWith(order: ord) else edge,
    ];
    _applyEdit(doc.copyWith(edges: renumbered));
  }

  void reorderIncomingEdge(String targetNodeId, String targetPortId, int oldIndex, int newIndex) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final incoming = doc.incomingEdges(targetNodeId, portId: targetPortId);
    if (oldIndex < 0 || oldIndex >= incoming.length) return;
    final clampedNew = newIndex.clamp(0, incoming.length - 1);
    if (oldIndex == clampedNew) return;
    final moved = incoming.removeAt(oldIndex);
    incoming.insert(clampedNew, moved);
    final orderMap = {for (var i = 0; i < incoming.length; i++) incoming[i].id: i};
    final nextEdges = [
      for (final edge in doc.edges)
        if (orderMap[edge.id] case final ord?) edge.copyWith(order: ord) else edge,
    ];
    _applyEdit(doc.copyWith(edges: nextEdges));
  }

  void autoLayout() {
    final doc = _activeWorkflow;
    if (doc == null) return;
    _applyEdit(WorkflowValidator.autoLayoutWaves(doc));
  }

  // ── Batch variable list mutators ─────────────────────────────────────────

  void toggleBatchVariableNode(String nodeId) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final current = List<String>.of(doc.batchConfig.variableNodeIds);
    if (current.contains(nodeId)) {
      current.remove(nodeId);
    } else {
      current.add(nodeId);
    }
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(variableNodeIds: current)));
  }

  List<String> _ensureDefaultBatchVariables(WorkflowDocument doc) {
    if (doc.batchConfig.variableNodeIds.isNotEmpty) {
      return doc.batchConfig.variableNodeIds;
    }
    final images = doc.nodes.where((n) => n.type == WorkflowNodeType.imageInput).toList();
    final enabledImages = images.where((n) => n.enabled).toList();
    if (enabledImages.length >= 2) return [enabledImages[1].id];
    if (enabledImages.isNotEmpty) return [enabledImages.first.id];
    if (images.length >= 2) return [images[1].id];
    if (images.isNotEmpty) return [images.first.id];
    final texts = doc.nodes.where((n) => n.type == WorkflowNodeType.textInput).toList();
    final enabledTexts = texts.where((n) => n.enabled).toList();
    if (enabledTexts.isNotEmpty) return [enabledTexts.first.id];
    if (texts.isNotEmpty) return [texts.first.id];
    return const [];
  }

  void addBatchRow({String? label, Map<String, String> values = const {}}) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final vars = _ensureDefaultBatchVariables(doc);
    final nextIndex = doc.batchConfig.rows.length + 1;
    final row = WorkflowBatchRow(
      id: 'b_${_uuid.v4().substring(0, 8)}',
      label: (label != null && label.trim().isNotEmpty) ? label.trim() : '#$nextIndex',
      values: values,
    );
    _applyEdit(
      doc.copyWith(
        batchConfig: doc.batchConfig.copyWith(
          variableNodeIds: vars,
          rows: [...doc.batchConfig.rows, row],
        ),
      ),
    );
  }

  void addBatchImageRows(String imageNodeId, List<String> paths) {
    final doc = _activeWorkflow;
    if (doc == null || paths.isEmpty || doc.nodeById(imageNodeId) == null) return;
    final vars = List<String>.of(doc.batchConfig.variableNodeIds);
    if (!vars.contains(imageNodeId)) vars.add(imageNodeId);
    final added = [
      for (final path in paths)
        if (path.trim().isNotEmpty)
          WorkflowBatchRow(
            id: 'b_${_uuid.v4().substring(0, 8)}',
            label: p.basenameWithoutExtension(path),
            values: {imageNodeId: path.trim()},
          ),
    ];
    if (added.isEmpty) return;
    _applyEdit(
      doc.copyWith(
        batchConfig: doc.batchConfig.copyWith(
          variableNodeIds: vars,
          rows: [...doc.batchConfig.rows, ...added],
        ),
      ),
    );
  }

  void updateBatchRow(
    String rowId, {
    String? label,
    bool? enabled,
    Map<String, String>? valuesPatch,
  }) {
    final doc = _activeWorkflow;
    if (doc == null || !doc.batchConfig.rows.any((r) => r.id == rowId)) return;
    final nextRows = [
      for (final row in doc.batchConfig.rows)
        if (row.id == rowId)
          row.copyWith(
            label: label ?? row.label,
            enabled: enabled ?? row.enabled,
            values: valuesPatch == null ? row.values : {...row.values, ...valuesPatch},
          )
        else
          row,
    ];
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(rows: nextRows)));
  }

  void removeBatchRow(String rowId) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final nextRows = doc.batchConfig.rows.where((r) => r.id != rowId).toList();
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(rows: nextRows)));
  }

  void setBatchSkipPauseForReview(bool value) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    _applyEdit(doc.copyWith(batchConfig: doc.batchConfig.copyWith(skipPauseForReview: value)));
  }

  Future<String?> runBatch({bool? skipPauseForReview, String? outputDirectory}) async {
    final doc = _activeWorkflow;
    if (doc == null || _submittingRun || isRunActive || isPausedForReview) return null;
    final prevRun = _activeRun?.workflowId == doc.id ? _activeRun : null;
    _submittingRun = true;
    notifyListeners();
    try {
      await saveActiveWorkflow();
      if (_activeWorkflow?.id != doc.id) return null;
      _pausedReviewDrafts.clear();
      return await _taskQueue.submitWorkflowBatchRun(
        workflow: doc,
        previousRun: prevRun,
        skipPauseForReview: skipPauseForReview,
        outputDirectory: outputDirectory,
      );
    } finally {
      _submittingRun = false;
      notifyListeners();
    }
  }

  Future<String?> runWorkflow({bool forceFullRerun = false, String? outputDirectory}) async {
    final doc = _activeWorkflow;
    if (doc == null || _submittingRun || isRunActive || isPausedForReview) return null;
    final prevRun = (!forceFullRerun && _activeRun?.workflowId == doc.id) ? _activeRun : null;
    _submittingRun = true;
    notifyListeners();
    try {
      await saveActiveWorkflow();
      if (_activeWorkflow?.id != doc.id) return null;
      _pausedReviewDrafts.clear();
      return await _taskQueue.submitWorkflowRun(
        workflow: doc,
        previousRun: prevRun,
        forceRerunNodeIds: forceFullRerun ? {for (final n in doc.nodes) n.id} : const {},
        outputDirectory: outputDirectory,
      );
    } finally {
      _submittingRun = false;
      notifyListeners();
    }
  }

  Future<String?> runNodeOnly(String nodeId, {String? outputDirectory}) async {
    final doc = _activeWorkflow;
    if (doc == null || _submittingRun || isRunActive || isPausedForReview) return null;
    final prevRun = _activeRun?.workflowId == doc.id ? _activeRun : null;
    _submittingRun = true;
    notifyListeners();
    try {
      await saveActiveWorkflow();
      if (_activeWorkflow?.id != doc.id) return null;
      _pausedReviewDrafts.clear();
      return await _taskQueue.submitWorkflowRun(
        workflow: doc,
        previousRun: prevRun,
        targetNodeIds: {nodeId},
        forceRerunNodeIds: {nodeId},
        outputDirectory: outputDirectory,
      );
    } finally {
      _submittingRun = false;
      notifyListeners();
    }
  }

  Future<String?> runFromNodeDownstream(String nodeId, {String? outputDirectory}) async {
    final doc = _activeWorkflow;
    if (doc == null || _submittingRun || isRunActive || isPausedForReview) return null;
    if (skippedNodeIds.contains(nodeId)) {
      throw StateError('Target nodes are disabled.');
    }
    final prevRun = _activeRun?.workflowId == doc.id ? _activeRun : null;
    _submittingRun = true;
    notifyListeners();
    try {
      await saveActiveWorkflow();
      if (_activeWorkflow?.id != doc.id) return null;
      _pausedReviewDrafts.clear();
      final downstream = WorkflowValidator.reachableDownstream(doc, nodeId);
      return await _taskQueue.submitWorkflowRun(
        workflow: doc,
        previousRun: prevRun,
        targetNodeIds: downstream,
        forceRerunNodeIds: {nodeId},
        outputDirectory: outputDirectory,
      );
    } finally {
      _submittingRun = false;
      notifyListeners();
    }
  }

  Future<void> resumePausedNode(String nodeId, {String? overridePrompt, bool? lockOverride}) async {
    final run = _activeRun;
    final taskId = run?.taskId;
    if (run == null || taskId == null) return;
    final state = run.stateOf(nodeId);
    if (state.status != WorkflowNodeStatus.pausedForReview) return;
    final draftKey = _pausedDraftKey(run.runId, run.activeBatchIndex, nodeId, state.attempt);
    if (!_resumingDraftKeys.add(draftKey)) return;
    try {
      final doc = _activeWorkflow;
      final node = doc?.nodeById(nodeId);
      final effectiveLock = lockOverride ?? node?.lockOverride ?? false;
      final editedDraft = _pausedReviewDrafts[draftKey];
      final effectiveOverride =
          overridePrompt ??
          (effectiveLock
              ? ((node != null && node.config.containsKey('manualPromptOverride')
                        ? node.manualPromptOverride
                        : null) ??
                    editedDraft)
              : editedDraft);

      if (!effectiveLock &&
          doc != null &&
          node != null &&
          !node.lockOverride &&
          node.config.containsKey('manualPromptOverride')) {
        final wasUnsaved = _hasUnsavedChanges;
        final nextNodes = [
          for (final n in doc.nodes)
            n.id == nodeId ? n.withConfigPatch({'manualPromptOverride': null}) : n,
        ];
        final updated = doc.copyWith(nodes: nextNodes, updatedAt: DateTime.now());
        _activeWorkflow = updated;
        _workflows = List.unmodifiable([
          for (final w in _workflows) w.id == updated.id ? updated : w,
        ]);
        _recomputeDerived();
        notifyListeners();
        if (!wasUnsaved) {
          await _repo.updateWorkflow(updated);
        }
      }
      await _taskQueue.resumePausedWorkflowNode(
        taskId: taskId,
        nodeId: nodeId,
        overridePrompt: effectiveOverride,
        lockOverride: effectiveLock,
      );
      _pausedReviewDrafts.remove(draftKey);
    } finally {
      _resumingDraftKeys.remove(draftKey);
    }
  }

  Future<void> cancelActiveRun() async {
    final run = _activeRun;
    if (run == null) return;
    final taskId = run.taskId;
    final task = taskId == null
        ? null
        : _taskQueue.queue.cast<TaskItem?>().firstWhere((t) => t?.id == taskId, orElse: () => null);
    if (task == null || task.isTerminal) {
      final isRunNonTerminal =
          run.status == WorkflowRunStatus.pending ||
          run.status == WorkflowRunStatus.running ||
          run.status == WorkflowRunStatus.pausedForReview;
      if (!isRunNonTerminal) return;
      final now = DateTime.now();
      final terminalRunStatus = task?.status == TaskStatus.completed
          ? WorkflowRunStatus.completed
          : task?.status == TaskStatus.cancelled
          ? WorkflowRunStatus.cancelled
          : WorkflowRunStatus.failed;
      final terminalNodeStatus = terminalRunStatus == WorkflowRunStatus.cancelled
          ? WorkflowNodeStatus.cancelled
          : WorkflowNodeStatus.failed;

      Map<String, WorkflowNodeRunState> reconcileNodes(Map<String, WorkflowNodeRunState> nodes) => {
        for (final entry in nodes.entries)
          entry.key: (entry.value.isTerminal || entry.value.status == WorkflowNodeStatus.idle)
              ? entry.value
              : entry.value.copyWith(
                  status: terminalNodeStatus,
                  clearPausedDraft: true,
                  finishedAt: now,
                ),
      };

      final reconciled = run.copyWith(
        status: terminalRunStatus,
        clearActiveBatchIndex: true,
        finishedAt: now,
        nodes: reconcileNodes(run.nodes),
        batchItems: [
          for (final item in run.batchItems)
            item.isTerminal
                ? item
                : item.copyWith(
                    status: terminalRunStatus,
                    finishedAt: now,
                    nodes: reconcileNodes(item.nodes),
                  ),
        ],
      );
      _clearPausedDraftsForRun(run.runId);
      await _repo.saveWorkflowRun(reconciled);
      if (_activeWorkflow?.id == run.workflowId && _activeRun?.runId == run.runId) {
        _activeRun = reconciled;
        _runHistory = List.unmodifiable([
          for (final r in _runHistory) r.runId == reconciled.runId ? reconciled : r,
        ]);
        _recomputeDerived();
        notifyListeners();
      }
      return;
    }
    if (taskId == null) return;
    _clearPausedDraftsForRun(run.runId);
    await _taskQueue.cancelTask(taskId);
  }

  Future<bool> openWorkflowForTask(TaskItem task) async {
    final run = task.workflowRun;
    if (run == null) return false;
    if (_deletingWorkflowIds.contains(run.workflowId)) return false;
    final token = ++_switchToken;
    if (!_workflows.any((w) => w.id == run.workflowId)) {
      if (!_loaded) {
        await load(seedIfEmpty: false);
      } else {
        final fetched = await _repo.getWorkflow(run.workflowId);
        if (token != _switchToken || _deletingWorkflowIds.contains(run.workflowId)) return false;
        if (fetched == null) return false;
        if (!_workflows.any((w) => w.id == fetched.id)) {
          _workflows = List.unmodifiable([..._workflows, fetched]);
        }
      }
    }
    if (token != _switchToken || _deletingWorkflowIds.contains(run.workflowId)) return false;
    if (!_workflows.any((w) => w.id == run.workflowId)) {
      return false;
    }
    if (_activeWorkflow?.id != run.workflowId) {
      await _selectWorkflowWithToken(run.workflowId, token: token);
    }
    if (token != _switchToken || _activeWorkflow?.id != run.workflowId) return false;
    _activeRun = run;
    _recomputeDerived();
    notifyListeners();
    return true;
  }

  void _onTaskEvent(TaskEvent event) {
    if (event.type != TaskEventType.workflowNodeUpdated) return;
    final raw = event.data;
    if (raw is! Map) return;
    try {
      final updated = WorkflowRunDocument.fromJson(Map<String, dynamic>.from(raw));
      if (_activeWorkflow == null || updated.workflowId != _activeWorkflow!.id) return;
      final prevRun = _activeRun;
      if (prevRun != null && prevRun.runId != updated.runId) {
        _clearPausedDraftsForRun(prevRun.runId);
      }
      if (updated.status == WorkflowRunStatus.completed ||
          updated.status == WorkflowRunStatus.partialFailed ||
          updated.status == WorkflowRunStatus.failed ||
          updated.status == WorkflowRunStatus.cancelled) {
        _clearPausedDraftsForRun(updated.runId);
      }
      _activeRun = updated;
      _runHistory = List.unmodifiable([
        updated,
        for (final r in _runHistory)
          if (r.runId != updated.runId) r,
      ]);
      _recomputeDerived();
      notifyListeners();
    } catch (_) {}
  }

  void _recomputeDerived() {
    final doc = _activeWorkflow;
    if (doc == null) {
      _validation = null;
      _dirtyNodeIds = const {};
      return;
    }
    _validation = WorkflowValidator.validate(
      doc,
      models: _cachedModels.isEmpty ? null : _cachedModels,
      channels: _cachedChannels.isEmpty ? null : _cachedChannels,
      generationProfiles: _cachedGenerationProfiles,
    );
    _dirtyNodeIds = Set<String>.unmodifiable(
      WorkflowSignature.computeDirtyNodes(
        doc,
        _activeRun,
        modelFingerprints: WorkflowSignature.computeModelFingerprints(
          workflow: doc,
          models: _cachedModels,
          channels: _cachedChannels,
        ),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_eventSub.cancel());
    super.dispose();
  }
}
