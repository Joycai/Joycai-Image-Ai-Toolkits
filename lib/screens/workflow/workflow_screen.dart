import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_shortcuts.dart';
import '../../core/design_tokens.dart';
import '../../core/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../services/system/native_menu_service.dart';
import '../../services/system/ui_prefs.dart';
import '../../services/workflow/workflow_templates.dart';
import '../../state/app_state.dart';
import '../../state/workflow_state.dart';
import '../../widgets/ui/app_dialog.dart';
import '../../widgets/ui/app_segmented_control.dart';
import '../../widgets/ui/app_snackbar.dart';
import '../../widgets/ui/focus_pane.dart';
import '../../widgets/ui/panel_resizer.dart';
import 'canvas/workflow_canvas_controller.dart';
import 'canvas/workflow_canvas_view.dart';
import 'inspector/workflow_inspector_panel.dart';
import 'widgets/workflow_left_palette.dart';
import 'widgets/workflow_pipeline_view.dart';

/// Top-level node-based Workflow Canvas screen (`AppDestination.workflow`).
///
/// Responsive 3-tier layout:
/// - Desktop (≥1000px): Left palette + infinite canvas + right inspector.
/// - Tablet (600–999px): Full-bleed canvas + overlay drawers.
/// - Mobile (<600px): Vertical Pipeline Card View (default) + Canvas toggle.
class WorkflowScreen extends StatefulWidget {
  const WorkflowScreen({super.key});

  @override
  State<WorkflowScreen> createState() => _WorkflowScreenState();
}

class _WorkflowScreenState extends State<WorkflowScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _canvasFocusNode = FocusPane.newNode('workflow-canvas');
  final _canvasController = WorkflowCanvasController();

  double _leftWidth = 248;
  double _rightWidth = 316;
  bool _mobileCanvasMode = false;
  int _overviewTab = 0;

  @override
  void initState() {
    super.initState();
    _loadPanelWidths();
    NativeMenuService.setFallbackUndoHandler((
      canUndo: () =>
          mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          !_isTextEditingFocused() &&
          context.read<WorkflowState>().canUndo,
      canRedo: () =>
          mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          !_isTextEditingFocused() &&
          context.read<WorkflowState>().canRedo,
      undo: () {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true || _isTextEditingFocused()) {
          return;
        }
        context.read<WorkflowState>().undo();
      },
      redo: () {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true || _isTextEditingFocused()) {
          return;
        }
        context.read<WorkflowState>().redo();
      },
    ));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = context.read<AppState>();
      final workflowState = context.read<WorkflowState>();
      final l10n = AppLocalizations.of(context)!;
      final labels = WorkflowTemplateLabels(
        name: l10n.workflowTemplateCosplay,
        description: l10n.workflowTemplateCosplayDesc,
        imageInputCharacter: l10n.workflowRoleCharacter,
        imageInputCostume: l10n.workflowRoleCostume,
        textInputTask: l10n.workflowNodeTextInput,
        llmPromptTitle: l10n.workflowNodeLlmPrompt,
        imageGenATitle: '${l10n.workflowNodeImageGenerate} A',
        imageGenBTitle: '${l10n.workflowNodeImageGenerate} B',
        outputPreviewTitle: l10n.workflowNodeOutputPreview,
        defaultCosplayInstruction: l10n.workflowDefaultCosplayInstruction,
        defaultBenchmarkInstruction: l10n.workflowDefaultBenchmarkInstruction,
        imageMuxTitle: l10n.workflowNodeImageMux,
        imageProcessTitle: l10n.workflowNodeImageProcess,
      );
      final profiles = <int, String>{
        for (final m in appState.allModels)
          if (m.id != null && appState.generationProfileFor(m.id) != null)
            m.id!: appState.generationProfileFor(m.id)!,
      };
      if (!workflowState.loaded) {
        workflowState
            .load(
              models: appState.allModels,
              channels: appState.allChannels,
              generationProfiles: profiles,
              seedIfEmpty: false,
            )
            .then((_) {
              if (mounted) workflowState.ensureSeeded(defaultLabels: labels);
            });
      } else {
        workflowState.updateModelCatalog(
          models: appState.allModels,
          channels: appState.allChannels,
          generationProfiles: profiles,
        );
        if (workflowState.workflows.isEmpty) {
          workflowState.ensureSeeded(defaultLabels: labels);
        }
      }
    });
  }

  Future<void> _loadPanelWidths() async {
    final prefs = context.read<AppState>().uiPrefs;
    final left = await prefs.panelWidth(UiPanel.workflowLeftPanel);
    final right = await prefs.panelWidth(UiPanel.workflowRightPanel);
    if (!mounted) return;
    setState(() {
      if (left != null) _leftWidth = left.clamp(200.0, 360.0);
      if (right != null) _rightWidth = right.clamp(260.0, 440.0);
    });
  }

  @override
  void dispose() {
    NativeMenuService.setFallbackUndoHandler(null);
    _canvasFocusNode.dispose();
    _canvasController.dispose();
    super.dispose();
  }

  Size _canvasViewportSize(BuildContext context) {
    final vp = _canvasController.viewportSize;
    return vp.isEmpty ? MediaQuery.sizeOf(context) : vp;
  }

  bool _isTextEditingFocused() {
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText || ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _handleScreenKey(FocusNode node, KeyEvent event) {
    if (!AppShortcuts.registersShortcuts || _isTextEditingFocused()) {
      return KeyEventResult.ignored;
    }
    final workflowState = context.read<WorkflowState>();
    if (AppShortcuts.byId(AppShortcutIds.workflowRun).matches(event)) {
      if (!workflowState.isRunActive &&
          !workflowState.isPausedForReview &&
          (workflowState.validation?.isValid ?? false)) {
        _runWorkflow(workflowState);
      }
      return KeyEventResult.handled;
    }
    if (AppShortcuts.byId(AppShortcutIds.workflowSave).matches(event)) {
      _saveWorkflow(workflowState);
      return KeyEventResult.handled;
    }
    if (AppShortcuts.byId(AppShortcutIds.workflowUndo).matches(event)) {
      workflowState.undo();
      return KeyEventResult.handled;
    }
    if (AppShortcuts.byId(AppShortcutIds.workflowRedo).matches(event)) {
      workflowState.redo();
      return KeyEventResult.handled;
    }
    if (AppShortcuts.byId(AppShortcutIds.workflowAutoLayout).matches(event)) {
      workflowState.autoLayout();
      return KeyEventResult.handled;
    }
    if (AppShortcuts.byId(AppShortcutIds.workflowFitView).matches(event)) {
      final doc = workflowState.activeWorkflow;
      if (doc != null) {
        _canvasController.fitToView(_canvasViewportSize(context), doc.nodes);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleCanvasKey(FocusNode node, KeyEvent event) {
    if (!AppShortcuts.registersShortcuts || _isTextEditingFocused()) {
      return KeyEventResult.ignored;
    }
    final workflowState = context.read<WorkflowState>();
    if (AppShortcuts.byId(AppShortcutIds.workflowDeleteSelection).matches(event)) {
      workflowState.deleteSelection();
      return KeyEventResult.handled;
    }
    if (AppShortcuts.byId(AppShortcutIds.workflowClearSelection).matches(event)) {
      if (_canvasController.wireDraft.value != null) {
        _canvasController.wireDraft.value = null;
      } else {
        workflowState.clearSelection();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _saveWorkflow(WorkflowState workflowState) async {
    await workflowState.saveActiveWorkflow();
    if (!mounted) return;
    AppSnackBar.success(context, AppLocalizations.of(context)!.workflowSaved);
  }

  Future<void> _runWorkflow(WorkflowState workflowState, {bool forceFullRerun = false}) async {
    try {
      await workflowState.runWorkflow(forceFullRerun: forceFullRerun);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  Future<void> _exportJson(WorkflowState workflowState) async {
    final json = workflowState.exportActiveJson();
    if (json == null) return;
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    AppSnackBar.success(context, AppLocalizations.of(context)!.workflowExportedNotice);
  }

  Future<void> _importJson(WorkflowState workflowState) async {
    final l10n = AppLocalizations.of(context)!;
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AppDialog(
        title: l10n.workflowImportJson,
        content: TextField(
          controller: ctrl,
          maxLines: 8,
          decoration: const InputDecoration(hintText: '{ "nodes": [...], "edges": [...] }'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(l10n.confirm)),
        ],
      ),
    );
    ctrl.dispose();
    if (raw == null || raw.trim().isEmpty || !mounted) return;
    try {
      await workflowState.importJson(raw);
      if (!mounted) return;
      AppSnackBar.success(context, l10n.workflowImportedNotice);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, l10n.workflowImportFailed(error.toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final workflowState = context.watch<WorkflowState>();
    final isMobile = Responsive.isMobile(context);
    // Keep both side panels inline only on wide desktop windows (≥1200px) so
    // iPad landscape (1024px) gets a roomy canvas and overlay drawers.
    final isDesktop = MediaQuery.sizeOf(context).width >= 1200;
    final isTablet = !isMobile && !isDesktop;

    final canvas = FocusPane(
      node: _canvasFocusNode,
      pane: ShortcutPane.canvas,
      autofocus: !isMobile,
      showActiveEdge: false,
      onKeyEvent: _handleCanvasKey,
      child: WorkflowCanvasView(
        workflowState: workflowState,
        controller: _canvasController,
        onSave: () => _saveWorkflow(workflowState),
        onRun: () => _runWorkflow(workflowState),
        onForceRerun: () => _runWorkflow(workflowState, forceFullRerun: true),
        onCancel: workflowState.cancelActiveRun,
        onExportJson: () => _exportJson(workflowState),
        onImportJson: () => _importJson(workflowState),
        showLeftToggle: isTablet || (isMobile && _mobileCanvasMode),
        showRightToggle: isTablet || (isMobile && _mobileCanvasMode),
        onToggleLeft: () => _scaffoldKey.currentState?.openDrawer(),
        onToggleRight: () => _scaffoldKey.currentState?.openEndDrawer(),
        onValidationTap: () {
          workflowState.clearSelection();
          setState(() => _overviewTab = 0);
          if (isTablet || (isMobile && _mobileCanvasMode)) {
            _scaffoldKey.currentState?.openEndDrawer();
          }
        },
        onOpenBatch: () {
          workflowState.clearSelection();
          setState(() => _overviewTab = 1);
          if (isTablet || (isMobile && _mobileCanvasMode)) {
            _scaffoldKey.currentState?.openEndDrawer();
          }
        },
      ),
    );

    final inspector = WorkflowInspectorPanel(
      workflowState: workflowState,
      overviewTab: _overviewTab,
      onOverviewTabChanged: (tab) => setState(() => _overviewTab = tab),
      onFocusNode: (node) => _canvasController.centerOnNode(node, _canvasViewportSize(context)),
      onExportJson: () => _exportJson(workflowState),
      onImportJson: () => _importJson(workflowState),
    );

    final leftPalette = WorkflowLeftPalette(
      workflowState: workflowState,
      onWorkflowSwitched: () {
        if (!mounted) return;
        if (isTablet || (isMobile && _mobileCanvasMode)) {
          Navigator.of(context).maybePop();
        }
        final doc = workflowState.activeWorkflow;
        if (doc != null) {
          _canvasController.fitToView(_canvasViewportSize(context), doc.nodes);
        }
      },
    );

    void openMobileInspectorSheet({required int initialTab}) {
      var sheetTab = initialTab;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => FractionallySizedBox(
          heightFactor: 0.78,
          child: StatefulBuilder(
            builder: (sheetContext, setSheetState) => Consumer<WorkflowState>(
              builder: (sheetContext, ws, _) => WorkflowInspectorPanel(
                workflowState: ws,
                overviewTab: sheetTab,
                onOverviewTabChanged: (tab) {
                  setSheetState(() => sheetTab = tab);
                  if (mounted) setState(() => _overviewTab = tab);
                },
                onFocusNode: (node) {
                  Navigator.of(sheetContext).pop();
                  _canvasController.centerOnNode(node, _canvasViewportSize(context));
                },
                onExportJson: () => _exportJson(ws),
                onImportJson: () => _importJson(ws),
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
            ),
          ),
        ),
      );
    }

    if (isMobile) {
      final hasErrors = workflowState.validation?.issues.any((i) => i.isError) ?? false;
      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: scheme.surfaceContainer,
        drawer: _mobileCanvasMode ? Drawer(width: 268, child: leftPalette) : null,
        endDrawer: _mobileCanvasMode ? Drawer(width: 320, child: inspector) : null,
        body: Column(
          children: [
            Container(
              color: scheme.surfaceContainerLow,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s10),
              child: Row(
                children: [
                  Expanded(
                    child: AppSegmentedControl<bool>(
                      value: _mobileCanvasMode,
                      compact: true,
                      expand: true,
                      segments: [
                        AppSegment(value: false, label: l10n.workflowPipelineView),
                        AppSegment(value: true, label: l10n.workflowCanvasView),
                      ],
                      onChanged: (v) => setState(() => _mobileCanvasMode = v),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s10),
                  FilledButton(
                    onPressed:
                        hasErrors || workflowState.isRunActive || workflowState.isPausedForReview
                        ? null
                        : () => _runWorkflow(workflowState),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, AppSize.touch)),
                    child: Text(l10n.workflowRun),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            Expanded(
              child: _mobileCanvasMode
                  ? canvas
                  : WorkflowPipelineView(
                      workflowState: workflowState,
                      onSelectNode: (nodeId) {
                        workflowState.selectNode(nodeId);
                        openMobileInspectorSheet(initialTab: 0);
                      },
                      onOpenBatch: () {
                        workflowState.clearSelection();
                        setState(() => _overviewTab = 1);
                        openMobileInspectorSheet(initialTab: 1);
                      },
                    ),
            ),
          ],
        ),
      );
    }

    return FocusScope(
      onKeyEvent: _handleScreenKey,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: scheme.surfaceContainer,
        drawer: isTablet ? Drawer(width: 268, child: leftPalette) : null,
        endDrawer: isTablet ? Drawer(width: 320, child: inspector) : null,
        body: isDesktop
            ? Row(
                children: [
                  SizedBox(width: _leftWidth, child: leftPalette),
                  PanelResizer(
                    onDrag: (dx) {
                      setState(() => _leftWidth = (_leftWidth + dx).clamp(200.0, 360.0));
                    },
                    onDragEnd: () => context.read<AppState>().uiPrefs.savePanelWidth(
                      UiPanel.workflowLeftPanel,
                      _leftWidth,
                    ),
                  ),
                  Expanded(child: canvas),
                  PanelResizer(
                    onDrag: (dx) {
                      setState(() => _rightWidth = (_rightWidth - dx).clamp(260.0, 440.0));
                    },
                    onDragEnd: () => context.read<AppState>().uiPrefs.savePanelWidth(
                      UiPanel.workflowRightPanel,
                      _rightWidth,
                    ),
                  ),
                  SizedBox(width: _rightWidth, child: inspector),
                ],
              )
            : canvas,
      ),
    );
  }
}
