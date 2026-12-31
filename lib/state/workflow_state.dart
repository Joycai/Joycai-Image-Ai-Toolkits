import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../models/llm_channel.dart';
import '../models/llm_model.dart';
import '../models/workflow/workflow_graph.dart';
import '../models/workflow/workflow_node.dart';
import '../models/workflow/workflow_run.dart';
import '../services/db/database_service.dart';
import '../services/db/repositories/workflow_repository.dart';
import '../services/tasks/task_queue_service.dart';
import '../services/workflow/workflow_codec.dart';
import '../services/workflow/workflow_process_policy.dart';
import '../services/workflow/workflow_signature.dart';
import '../services/workflow/workflow_templates.dart';
import '../services/workflow/workflow_validator.dart';

import 'workflow_editor.dart';
import 'workflow_review_drafts.dart';
import 'workflow_run_controller.dart';

export 'workflow_editor.dart' show WorkflowConnectResult;

/// Manages saved workflows, active graph editing (with undo/redo), selection,
/// validation, dirty propagation, and live run state from [TaskQueueService].
class WorkflowState extends ChangeNotifier with WorkflowEditor {
  WorkflowState(this._taskQueue, {DatabaseService? database})
    : _db = database ?? DatabaseService() {
    _eventSub = _taskQueue.eventStream.listen(_onTaskEvent);
  }

  final TaskQueueService _taskQueue;
  final DatabaseService _db;
  late final WorkflowRepository _repo = WorkflowRepository(db: _db);
  late final StreamSubscription<TaskEvent> _eventSub;
  static const _uuid = Uuid();

  // Immutable snapshots — always hand out a new list/document before notifying.
  List<WorkflowDocument> _workflows = const [];
  WorkflowDocument? _activeWorkflow;
  WorkflowRunDocument? _activeRun;
  List<WorkflowRunDocument> _runHistory = const [];
  WorkflowValidationResult? _validation;
  Set<String> _dirtyNodeIds = const {};
  bool _hasUnsavedChanges = false;
  bool _loaded = false;
  late final _runs = WorkflowRunController(
    _taskQueue,
    currentDocument: () => _activeWorkflow,
    currentRun: () => _activeRun,
    save: saveActiveWorkflow,
    clearDrafts: _pausedReviewDrafts.clear,
    onChanged: notifyListeners,
  );
  int _switchToken = 0;
  Future<void>? _loadFuture;
  Future<void>? _seedFuture;

  List<LLMModel> _cachedModels = const [];
  List<LLMChannel> _cachedChannels = const [];
  Map<int, String> _cachedGenerationProfiles = const {};

  final _pausedReviewDrafts = WorkflowReviewDrafts();
  final Set<String> _deletingWorkflowIds = {};

  String? pausedReviewDraftFor(String nodeId) => _pausedReviewDrafts.read(_activeRun, nodeId);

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
    if (_pausedReviewDrafts.write(_activeRun, nodeId, text)) notifyListeners();
  }

  List<WorkflowDocument> get workflows => _workflows;
  @override
  WorkflowDocument? get activeWorkflow => _activeWorkflow;
  WorkflowRunDocument? get activeRun => _activeRun;
  List<WorkflowRunDocument> get runHistory => _runHistory;
  WorkflowValidationResult? get validation => _validation;
  Set<String> get skippedNodeIds => _validation?.skippedNodeIds ?? const {};
  Set<String> get dirtyNodeIds => _dirtyNodeIds;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  bool get loaded => _loaded;
  bool get isRunActive => _runs.active;
  bool get isPausedForReview => _runs.paused;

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
    if (saved.isEmpty) {
      _activate(null);
      _loaded = true;
      _recomputeDerived();
      notifyListeners();
      return;
    }
    final preferred = _activeWorkflow == null
        ? saved.first
        : saved.firstWhere((w) => w.id == _activeWorkflow!.id, orElse: () => saved.first);
    _activate(preferred);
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
    _activate(starter);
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

  void _activate(WorkflowDocument? document) {
    _activeWorkflow = document;
    _activeRun = null;
    _runHistory = const [];
    _pausedReviewDrafts.clear();
    _hasUnsavedChanges = false;
    resetEditor(document);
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
    _activate(target);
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
        WorkflowProcessPolicy.eligibleModels(
          models: effectiveImage,
          channels: _cachedChannels,
          profileFor: (id) => _cachedGenerationProfiles[id],
        );
    final doc = WorkflowTemplates.build(
      templateId,
      labels: labels ?? WorkflowTemplateLabels.fallback,
      chatModels: effectiveChat,
      imageModels: effectiveImage,
      imageProcessModels: effectiveProcess,
      sortOrder: _workflows.length,
    );
    await _insertAndActivate(doc, token);
    return doc;
  }

  Future<void> _insertAndActivate(WorkflowDocument doc, int token) async {
    await _repo.saveWorkflow(doc);
    if (!_workflows.any((w) => w.id == doc.id)) {
      _workflows = List.unmodifiable([..._workflows, doc]);
    }
    if (token == _switchToken) {
      _activate(doc);
      _recomputeDerived();
    }
    notifyListeners();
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
      recordUndo(current);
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
    await _insertAndActivate(copy, token);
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
        _activate(remaining.first);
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
    await _insertAndActivate(stamped, token);
    return stamped;
  }

  @override
  @protected
  void publishEdit(WorkflowDocument document) {
    _activeWorkflow = document;
    _workflows = List.unmodifiable([
      for (final w in _workflows) w.id == document.id ? document : w,
    ]);
    _hasUnsavedChanges = true;
    _recomputeDerived();
    notifyListeners();
  }

  void updateViewport(WorkflowViewport viewport) {
    final doc = _activeWorkflow;
    if (doc == null) return;
    final updated = doc.copyWith(viewport: viewport);
    _activeWorkflow = updated;
    _workflows = List.unmodifiable([for (final w in _workflows) w.id == updated.id ? updated : w]);
  }

  Future<String?> runBatch({bool? skipPauseForReview, String? outputDirectory}) => _runs.submit(
    batch: true,
    skipPauseForReview: skipPauseForReview,
    outputDirectory: outputDirectory,
  );

  Future<String?> runWorkflow({bool forceFullRerun = false, String? outputDirectory}) =>
      _runs.submit(forceFullRerun: forceFullRerun, outputDirectory: outputDirectory);

  Future<String?> runNodeOnly(String nodeId, {String? outputDirectory}) =>
      _runs.submit(nodeId: nodeId, outputDirectory: outputDirectory);

  Future<String?> runFromNodeDownstream(String nodeId, {String? outputDirectory}) =>
      _runs.submit(nodeId: nodeId, downstream: true, outputDirectory: outputDirectory);

  Future<void> resumePausedNode(String nodeId, {String? overridePrompt, bool? lockOverride}) async {
    final run = _activeRun;
    final taskId = run?.taskId;
    if (run == null || taskId == null) return;
    final state = run.stateOf(nodeId);
    if (state.status != WorkflowNodeStatus.pausedForReview) return;
    await _pausedReviewDrafts.approve(run, nodeId, (editedDraft) async {
      final doc = _activeWorkflow;
      final node = doc?.nodeById(nodeId);
      final effectiveLock = lockOverride ?? node?.lockOverride ?? false;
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
    });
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
      _pausedReviewDrafts.clearRun(run.runId);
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
    _pausedReviewDrafts.clearRun(run.runId);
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
        _pausedReviewDrafts.clearRun(prevRun.runId);
      }
      if (updated.status == WorkflowRunStatus.completed ||
          updated.status == WorkflowRunStatus.partialFailed ||
          updated.status == WorkflowRunStatus.failed ||
          updated.status == WorkflowRunStatus.cancelled) {
        _pausedReviewDrafts.clearRun(updated.runId);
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
