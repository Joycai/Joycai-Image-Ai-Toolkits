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
import '../../widgets/ui/app_button.dart';
import '../../widgets/ui/app_dialog.dart';
import '../../widgets/ui/app_snackbar.dart';
import '../../widgets/ui/focus_pane.dart';
import '../../widgets/ui/panel_resizer.dart';
import 'canvas/workflow_canvas_controller.dart';
import 'canvas/workflow_canvas_view.dart';
import 'inspector/workflow_inspector_panel.dart';
import 'widgets/workflow_floating_bars.dart';
import 'widgets/workflow_left_palette.dart';
import 'widgets/workflow_lifecycle_menus.dart';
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
  bool _leftPanelExpanded = true;
  bool _rightPanelExpanded = true;
  bool _mobileCanvasMode = false;
  bool _mobileSheetOpen = false;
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
      final labels = workflowTemplateLabelsFor(l10n, WorkflowTemplateId.cosplayDualSynthesis);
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
            .then((_) async {
              if (mounted) await workflowState.ensureSeeded(defaultLabels: labels);
            })
            .catchError((Object error) {
              if (mounted) AppSnackBar.error(context, error.toString());
            });
      } else {
        workflowState.updateModelCatalog(
          models: appState.allModels,
          channels: appState.allChannels,
          generationProfiles: profiles,
        );
        if (workflowState.workflows.isEmpty) {
          workflowState.ensureSeeded(defaultLabels: labels).catchError((Object error) {
            if (mounted) AppSnackBar.error(context, error.toString());
          });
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
    try {
      await workflowState.saveActiveWorkflow();
      if (!mounted) return;
      AppSnackBar.success(context, AppLocalizations.of(context)!.workflowSaved);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  Future<void> _handleInlineRename(
    WorkflowState workflowState,
    String workflowId,
    String newName,
  ) async {
    try {
      final ok = await workflowState.renameWorkflowById(workflowId, newName, persist: true);
      if (!ok || !mounted) return;
      AppSnackBar.success(context, AppLocalizations.of(context)!.workflowRenamed);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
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
    try {
      await Clipboard.setData(ClipboardData(text: json));
      if (!mounted) return;
      AppSnackBar.success(context, AppLocalizations.of(context)!.workflowExportedNotice);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  Future<void> _importJson(WorkflowState workflowState) async {
    final l10n = AppLocalizations.of(context)!;
    final ctrl = TextEditingController();
    final String? raw;
    try {
      raw = await showDialog<String>(
        context: context,
        animationStyle: appDialogAnimation(context),
        builder: (ctx) => AppDialog(
          title: l10n.workflowImportJson,
          content: TextField(
            controller: ctrl,
            maxLines: 8,
            decoration: const InputDecoration(hintText: '{ "nodes": [...], "edges": [...] }'),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.pop(ctx),
            ),
            AppButton(
              label: l10n.confirm,
              variant: AppButtonVariant.primary,
              onPressed: () => Navigator.pop(ctx, ctrl.text),
            ),
          ],
        ),
      );
    } finally {
      ctrl.dispose();
    }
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
    final scheme = Theme.of(context).colorScheme;
    final workflowState = context.watch<WorkflowState>();
    final isMobile = Responsive.isMobile(context);
    // Keep both side panels inline only on wide desktop windows (≥1200px) so
    // iPad landscape (1024px) gets a roomy canvas and overlay drawers.
    final isDesktop = MediaQuery.sizeOf(context).width >= 1200;
    final isTablet = !isMobile && !isDesktop;

    void fitActiveWorkflow() {
      final doc = workflowState.activeWorkflow;
      if (doc != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _canvasController.fitToView(_canvasViewportSize(context), doc.nodes);
        });
      }
    }

    void toggleLeftPanel() {
      if (isDesktop) {
        setState(() => _leftPanelExpanded = !_leftPanelExpanded);
      } else {
        _scaffoldKey.currentState?.openDrawer();
      }
    }

    void toggleRightPanel() {
      if (isDesktop) {
        setState(() => _rightPanelExpanded = !_rightPanelExpanded);
      } else {
        _scaffoldKey.currentState?.openEndDrawer();
      }
    }

    void openValidation() {
      workflowState.clearSelection();
      setState(() {
        _overviewTab = 0;
        if (isDesktop) _rightPanelExpanded = true;
      });
      if (!isDesktop) {
        _scaffoldKey.currentState?.openEndDrawer();
      }
    }

    void openBatch() {
      workflowState.clearSelection();
      setState(() {
        _overviewTab = 1;
        if (isDesktop) _rightPanelExpanded = true;
      });
      if (!isDesktop) {
        _scaffoldKey.currentState?.openEndDrawer();
      }
    }

    final canvas = FocusPane(
      node: _canvasFocusNode,
      pane: ShortcutPane.canvas,
      autofocus: !isMobile,
      showActiveEdge: false,
      onKeyEvent: _handleCanvasKey,
      child: WorkflowCanvasView(
        workflowState: workflowState,
        controller: _canvasController,
        topOverlayClearance: isMobile ? 0 : WorkflowGlassToolbar.clearance,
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
      onImportJson: () => _importJson(workflowState),
      onWorkflowSwitched: () {
        if (!mounted) return;
        if (isTablet || (isMobile && _mobileCanvasMode)) {
          if (_scaffoldKey.currentState?.isDrawerOpen == true) {
            _scaffoldKey.currentState!.closeDrawer();
          }
        }
        fitActiveWorkflow();
      },
    );

    void openMobileInspectorSheet({required int initialTab}) {
      if (_mobileSheetOpen) return;
      _mobileSheetOpen = true;
      var sheetTab = initialTab;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: scheme.scrim,
        elevation: 0,
        builder: (sheetContext) => FractionallySizedBox(
          heightFactor: 0.82,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
            child: Material(
              color: scheme.surfaceContainerLow,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s10, bottom: AppSpace.s4),
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  Expanded(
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
                            if (_mobileCanvasMode) {
                              Navigator.of(sheetContext).pop();
                              _canvasController.centerOnNode(node, _canvasViewportSize(context));
                            }
                          },
                          onExportJson: () => _exportJson(ws),
                          onImportJson: () => _importJson(ws),
                          onClose: () => Navigator.of(sheetContext).pop(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ).whenComplete(() {
        _mobileSheetOpen = false;
      });
    }

    final toolbar = WorkflowGlassToolbar(
      workflowState: workflowState,
      phone: isMobile,
      mobileCanvasMode: _mobileCanvasMode,
      onMobileCanvasModeChanged: (v) => setState(() => _mobileCanvasMode = v),
      leftPanelExpanded: _leftPanelExpanded,
      leftInDrawer: !isDesktop,
      rightPanelExpanded: _rightPanelExpanded,
      rightInDrawer: !isDesktop,
      onToggleLeft: toggleLeftPanel,
      onToggleRight: toggleRightPanel,
      onUndo: workflowState.undo,
      onRedo: workflowState.redo,
      onSave: () => _saveWorkflow(workflowState),
      onRun: () => _runWorkflow(workflowState),
      onForceRerun: () => _runWorkflow(workflowState, forceFullRerun: true),
      onCancel: () async {
        try {
          await workflowState.cancelActiveRun();
        } catch (_) {
          if (!context.mounted) return;
          AppSnackBar.error(context, AppLocalizations.of(context)!.taskCancellationSaveFailed);
        }
      },
      onExportJson: () => _exportJson(workflowState),
      onImportJson: () => _importJson(workflowState),
      onRenameInline: (workflowId, name) => _handleInlineRename(workflowState, workflowId, name),
      onValidationTap: isMobile
          ? () {
              workflowState.clearSelection();
              setState(() => _overviewTab = 0);
              openMobileInspectorSheet(initialTab: 0);
            }
          : openValidation,
      onOpenBatch: isMobile
          ? () {
              workflowState.clearSelection();
              setState(() => _overviewTab = 1);
              openMobileInspectorSheet(initialTab: 1);
            }
          : openBatch,
      onWorkflowSwitched: fitActiveWorkflow,
    );

    return FocusScope(
      autofocus: true,
      onKeyEvent: _handleScreenKey,
      child: isMobile
          ? Scaffold(
              key: _scaffoldKey,
              backgroundColor: scheme.surfaceContainer,
              drawer: _mobileCanvasMode ? Drawer(width: 268, child: leftPalette) : null,
              endDrawer: _mobileCanvasMode ? Drawer(width: 320, child: inspector) : null,
              body: Column(
                children: [
                  toolbar,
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
            )
          : Scaffold(
              key: _scaffoldKey,
              backgroundColor: scheme.surfaceContainer,
              drawer: isTablet ? Drawer(width: 268, child: leftPalette) : null,
              endDrawer: isTablet ? Drawer(width: 320, child: inspector) : null,
              body: Stack(
                children: [
                  Positioned.fill(
                    child: isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_leftPanelExpanded) ...[
                                PanelCard(
                                  width: _leftWidth,
                                  shape: PanelShape.column,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      top: WorkflowGlassToolbar.clearance,
                                    ),
                                    child: leftPalette,
                                  ),
                                ),
                                PanelResizer(
                                  shape: PanelShape.column,
                                  onDrag: (dx) {
                                    setState(
                                      () => _leftWidth = (_leftWidth + dx).clamp(200.0, 360.0),
                                    );
                                  },
                                  onDragEnd: () => context.read<AppState>().uiPrefs.savePanelWidth(
                                    UiPanel.workflowLeftPanel,
                                    _leftWidth,
                                  ),
                                ),
                              ],
                              Expanded(child: canvas),
                              if (_rightPanelExpanded) ...[
                                PanelResizer(
                                  shape: PanelShape.column,
                                  ruleSide: PanelRuleSide.leading,
                                  onDrag: (dx) {
                                    setState(
                                      () => _rightWidth = (_rightWidth - dx).clamp(260.0, 440.0),
                                    );
                                  },
                                  onDragEnd: () => context.read<AppState>().uiPrefs.savePanelWidth(
                                    UiPanel.workflowRightPanel,
                                    _rightWidth,
                                  ),
                                ),
                                PanelCard(
                                  width: _rightWidth,
                                  shape: PanelShape.column,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      top: WorkflowGlassToolbar.clearance,
                                    ),
                                    child: inspector,
                                  ),
                                ),
                              ],
                            ],
                          )
                        : canvas,
                  ),
                  Positioned(
                    left: WorkflowGlassToolbar.inset,
                    right: WorkflowGlassToolbar.inset,
                    top: WorkflowGlassToolbar.inset,
                    child: toolbar,
                  ),
                ],
              ),
            ),
    );
  }
}
