import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_shortcuts.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../services/workflow/workflow_templates.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/glass/app_glass.dart';
import '../../../widgets/glass/app_glass_menu.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/ui/app_action_target.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_key_label.dart';
import '../../workflow/canvas/workflow_canvas_controller.dart';
import 'workflow_lifecycle_menus.dart';

String? _shortcutHint(String id) => AppKeyLabel.menuHint(AppShortcuts.byId(id));

String _tooltipWithShortcut(String label, String id) {
  final hint = _shortcutHint(id);
  return hint == null ? label : '$label ($hint)';
}

/// The unified glass toolbar for the Workflow screen.
///
/// Desktop & tablet: 44px full-width floating G2 glass bar (`inset: 10`,
/// `clearance: 64`) matching `WorkbenchGlassToolbar`.
/// Mobile (`phone: true`): 56px G1 bar docked above content with Switcher,
/// Pipeline/Canvas `GlassSegmented`, Run/Cancel CTA, and `⋯` actions menu.
class WorkflowGlassToolbar extends StatefulWidget {
  const WorkflowGlassToolbar({
    super.key,
    required this.workflowState,
    required this.onUndo,
    required this.onRedo,
    required this.onSave,
    required this.onRun,
    required this.onCancel,
    required this.onExportJson,
    required this.onImportJson,
    required this.onForceRerun,
    required this.onRenameInline,
    this.phone = false,
    this.mobileCanvasMode = false,
    this.onMobileCanvasModeChanged,
    this.leftPanelExpanded = true,
    this.leftInDrawer = false,
    this.rightPanelExpanded = true,
    this.rightInDrawer = false,
    this.onToggleLeft,
    this.onToggleRight,
    this.onValidationTap,
    this.onOpenBatch,
    this.onWorkflowSwitched,
  });

  final WorkflowState workflowState;
  final bool phone;
  final bool mobileCanvasMode;
  final ValueChanged<bool>? onMobileCanvasModeChanged;
  final bool leftPanelExpanded;
  final bool leftInDrawer;
  final bool rightPanelExpanded;
  final bool rightInDrawer;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onSave;
  final VoidCallback onRun;
  final VoidCallback onCancel;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;
  final VoidCallback onForceRerun;
  final Future<void> Function(String workflowId, String newName) onRenameInline;
  final VoidCallback? onToggleLeft;
  final VoidCallback? onToggleRight;
  final VoidCallback? onValidationTap;
  final VoidCallback? onOpenBatch;
  final VoidCallback? onWorkflowSwitched;

  static const double height = 44;
  static const double inset = AppSpace.s10;
  static const double clearance = inset + height + inset;
  static const double phoneHeight = 56;
  static const double _barPadding = 6;
  static const double _gap = 4;

  @override
  State<WorkflowGlassToolbar> createState() => _WorkflowGlassToolbarState();
}

class _WorkflowGlassToolbarState extends State<WorkflowGlassToolbar> {
  final _renameCtrl = TextEditingController();
  final _renameFocus = FocusNode();
  bool _editingName = false;
  String? _editingWorkflowId;
  bool _finishingRename = false;
  bool _switcherOpen = false;
  bool _switcherHovering = false;
  bool _newMenuOpen = false;
  bool _moreMenuOpen = false;

  WorkflowDocument? get _workflow => widget.workflowState.activeWorkflow;

  @override
  void initState() {
    super.initState();
    _renameFocus.addListener(_onRenameFocusChange);
  }

  @override
  void didUpdateWidget(WorkflowGlassToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_editingName && (_editingWorkflowId != _workflow?.id || widget.phone)) {
      _editingName = false;
      _editingWorkflowId = null;
    }
  }

  @override
  void dispose() {
    _renameFocus.removeListener(_onRenameFocusChange);
    _renameFocus.dispose();
    _renameCtrl.dispose();
    super.dispose();
  }

  void _onRenameFocusChange() {
    if (!mounted) return;
    if (!_renameFocus.hasFocus && _editingName && !_finishingRename) {
      _commitInlineRename();
    }
  }

  void _startInlineRename() {
    final doc = _workflow;
    if (doc == null) return;
    _finishingRename = false;
    _editingWorkflowId = doc.id;
    _renameCtrl
      ..text = doc.name
      ..selection = TextSelection(baseOffset: 0, extentOffset: doc.name.length);
    setState(() => _editingName = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingName) _renameFocus.requestFocus();
    });
  }

  void _cancelInlineRename() {
    if (!_editingName || _finishingRename) return;
    _finishingRename = true;
    _editingWorkflowId = null;
    setState(() => _editingName = false);
    _finishingRename = false;
  }

  void _commitInlineRename() {
    if (!_editingName || _finishingRename) return;
    _finishingRename = true;
    final targetId = _editingWorkflowId;
    final currentDoc = _workflow;
    final trimmed = _renameCtrl.text.trim();
    _editingWorkflowId = null;
    setState(() => _editingName = false);
    _finishingRename = false;
    if (targetId != null &&
        currentDoc != null &&
        currentDoc.id == targetId &&
        trimmed.isNotEmpty &&
        trimmed != currentDoc.name) {
      widget.onRenameInline(targetId, trimmed);
    }
  }

  Future<void> _openSwitcher(BuildContext anchor) async {
    if (_switcherOpen) return;
    setState(() => _switcherOpen = true);
    try {
      await showWorkflowSwitcherMenu(
        anchor,
        hostContext: context,
        workflowState: widget.workflowState,
        onImportJson: widget.onImportJson,
        onWorkflowSwitched: widget.onWorkflowSwitched,
        phone: widget.phone,
      );
    } finally {
      if (mounted) setState(() => _switcherOpen = false);
    }
  }

  Future<void> _openNewMenu(BuildContext anchor) async {
    if (_newMenuOpen) return;
    setState(() => _newMenuOpen = true);
    try {
      await showWorkflowNewMenu(
        anchor,
        hostContext: context,
        workflowState: widget.workflowState,
        onImportJson: widget.onImportJson,
        onWorkflowSwitched: widget.onWorkflowSwitched,
      );
    } finally {
      if (mounted) setState(() => _newMenuOpen = false);
    }
  }

  Future<void> _openMoreMenu(
    BuildContext anchor, {
    required bool foldedNew,
    required bool foldedUndoRedo,
    required bool foldedBatch,
    required int issueCount,
    bool foldedValidation = false,
  }) async {
    if (_moreMenuOpen) return;
    if (_editingName) {
      _commitInlineRename();
    }
    final l10n = AppLocalizations.of(context)!;
    final ws = widget.workflowState;
    final doc = ws.activeWorkflow;
    final isRunning = ws.isRunActive;
    final isPaused = ws.isPausedForReview;
    final batchRowCount = doc?.batchConfig.rows.length ?? 0;

    final hostCtx = context;
    final entries = <AppGlassMenuEntry>[
      if ((widget.phone || foldedValidation) &&
          issueCount > 0 &&
          widget.onValidationTap != null) ...[
        AppGlassMenuItem(
          icon: Icons.error_outline,
          label: l10n.workflowValidationCount(issueCount),
          danger: true,
          onSelected: widget.onValidationTap,
        ),
        const AppGlassMenuDivider(),
      ],
      if (widget.phone && widget.mobileCanvasMode) ...[
        if (widget.onToggleLeft != null)
          AppGlassMenuItem(
            icon: Icons.view_sidebar_outlined,
            label: l10n.workflowToggleLeftPanel,
            onSelected: widget.onToggleLeft,
          ),
        if (widget.onToggleRight != null)
          AppGlassMenuItem(
            icon: Icons.tune,
            label: l10n.workflowToggleRightPanel,
            onSelected: widget.onToggleRight,
          ),
        const AppGlassMenuDivider(),
      ],
      if (widget.phone) ...[
        AppGlassMenuItem(
          icon: ws.hasUnsavedChanges ? Icons.save_outlined : Icons.check_circle_outline,
          label: ws.hasUnsavedChanges ? l10n.workflowSave : l10n.workflowSavedState,
          trailing: _shortcutHint(AppShortcutIds.workflowSave),
          enabled: doc != null && ws.hasUnsavedChanges,
          onSelected: doc != null && ws.hasUnsavedChanges ? widget.onSave : null,
        ),
      ],
      if (foldedNew)
        AppGlassMenuItem(
          icon: Icons.add,
          label: l10n.workflowNewBlank,
          onSelected: () => performCreateFromTemplate(
            hostCtx,
            ws,
            WorkflowTemplateId.blank,
            onSwitched: widget.onWorkflowSwitched,
          ),
        ),
      if (foldedUndoRedo || widget.phone) ...[
        AppGlassMenuItem(
          icon: Icons.undo_rounded,
          label: l10n.workflowUndo,
          trailing: _shortcutHint(AppShortcutIds.workflowUndo),
          enabled: ws.canUndo,
          onSelected: ws.canUndo ? widget.onUndo : null,
        ),
        AppGlassMenuItem(
          icon: Icons.redo_rounded,
          label: l10n.workflowRedo,
          trailing: _shortcutHint(AppShortcutIds.workflowRedo),
          enabled: ws.canRedo,
          onSelected: ws.canRedo ? widget.onRedo : null,
        ),
      ],
      if ((foldedBatch || (widget.phone && widget.mobileCanvasMode)) && widget.onOpenBatch != null)
        AppGlassMenuItem(
          icon: Icons.playlist_play_rounded,
          label: l10n.workflowBatchTab,
          trailing: batchRowCount > 0 ? '$batchRowCount' : null,
          onSelected: widget.onOpenBatch,
        ),
      if (widget.phone || foldedNew || foldedUndoRedo || foldedBatch) const AppGlassMenuDivider(),
      AppGlassMenuItem(
        icon: Icons.replay_rounded,
        label: l10n.workflowForceRerun,
        enabled: doc != null && issueCount == 0 && !isRunning && !isPaused,
        onSelected: doc != null && issueCount == 0 && !isRunning && !isPaused
            ? widget.onForceRerun
            : null,
      ),
      if (doc != null) ...[
        const AppGlassMenuDivider(),
        AppGlassMenuItem(
          icon: Icons.edit_outlined,
          label: l10n.workflowRename,
          onSelected: () => performRenameWorkflowDialog(hostCtx, ws, doc),
        ),
        AppGlassMenuItem(
          icon: Icons.content_copy_outlined,
          label: l10n.workflowDuplicate,
          onSelected: () =>
              performDuplicateWorkflow(hostCtx, ws, doc, onSwitched: widget.onWorkflowSwitched),
        ),
        AppGlassMenuItem(
          icon: Icons.upload_outlined,
          label: l10n.workflowExportJson,
          onSelected: widget.onExportJson,
        ),
        AppGlassMenuItem(
          icon: Icons.download_outlined,
          label: l10n.workflowImportJson,
          onSelected: widget.onImportJson,
        ),
        const AppGlassMenuDivider(),
        AppGlassMenuItem(
          icon: Icons.delete_outline,
          label: l10n.workflowDeleteCurrent,
          danger: true,
          onSelected: () =>
              performDeleteWorkflow(hostCtx, ws, doc, onSwitched: widget.onWorkflowSwitched),
        ),
      ],
    ];

    setState(() => _moreMenuOpen = true);
    try {
      await showAppGlassMenuBelow(anchor, entries: entries, width: 244);
    } finally {
      if (mounted) setState(() => _moreMenuOpen = false);
    }
  }

  Widget _buildSwitcherPill(
    BuildContext context, {
    required String name,
    required double maxWidth,
    bool compact = false,
  }) {
    if (maxWidth < 24) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final glass = GlassInk.maybeOf(context);
    final ink = glass?.ink ?? scheme.onSurface;
    final ink2 = glass?.ink2 ?? scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(AppRadius.control);
    final showLeadingIcon = maxWidth >= 72;
    final showLabel = maxWidth >= 48;
    final hPad = maxWidth >= 60 ? AppSpace.s10 : (maxWidth >= 32 ? AppSpace.s6 : 0.0);

    return Builder(
      builder: (btnCtx) => AppActionTarget(
        label: '${l10n.workflowSwitchWorkflow}: $name',
        selected: _switcherOpen,
        borderRadius: radius,
        onTap: () => _openSwitcher(btnCtx),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _switcherHovering = true),
          onExit: (_) => setState(() => _switcherHovering = false),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: AnimatedContainer(
              duration: AppMotion.durationOf(context, AppMotion.hover),
              curve: AppMotion.quick,
              height: compact ? AppSize.touch : AppSize.control,
              padding: EdgeInsets.symmetric(horizontal: hPad),
              decoration: BoxDecoration(
                color: _switcherOpen
                    ? scheme.accentTint
                    : (_switcherHovering ? ink.withValues(alpha: 0.08) : Colors.transparent),
                borderRadius: radius,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showLeadingIcon) ...[
                    Icon(
                      Icons.account_tree_outlined,
                      size: AppSize.iconMd,
                      color: _switcherOpen ? scheme.onAccentTint : ink2,
                    ),
                    const SizedBox(width: AppSpace.s6),
                  ],
                  if (showLabel) ...[
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.metricsOnly.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _switcherOpen ? scheme.onAccentTint : ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Icon(
                    Icons.expand_more,
                    size: AppSize.iconMd,
                    color: _switcherOpen ? scheme.onAccentTint : ink2,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInlineRenameField(BuildContext context, double width) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final glass = GlassInk.maybeOf(context);
    final ink = glass?.ink ?? scheme.onSurface;
    return SizedBox(
      width: width,
      height: AppSize.compact + 2,
      child: Focus(
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape &&
              !_renameCtrl.value.composing.isValid) {
            _cancelInlineRename();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: TextField(
          controller: _renameCtrl,
          focusNode: _renameFocus,
          autofocus: true,
          maxLines: 1,
          style: Theme.of(context).textTheme.bodySmall?.metricsOnly
              .copyWith(fontWeight: FontWeight.w600, color: ink),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _commitInlineRename(),
          decoration: InputDecoration(
            isDense: true,
            hintText: l10n.workflowRenameHint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            filled: true,
            fillColor: scheme.surface.withValues(alpha: 0.92),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBarRow(List<Widget> children) => Row(
    children: [
      for (int i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(width: WorkflowGlassToolbar._gap),
        children[i],
      ],
    ],
  );

  double _sumWithGaps(List<double> widths) =>
      widths.fold<double>(0, (a, b) => a + b) +
      WorkflowGlassToolbar._gap * math.max(0, widths.length - 1);

  Widget _buildPhoneRow(BuildContext context, double availableWidth) {
    final l10n = AppLocalizations.of(context)!;
    final ws = widget.workflowState;
    final doc = _workflow;
    final issueCount = ws.validation?.issues.where((i) => i.isError).length ?? 0;
    final isRunning = ws.isRunActive;
    final isPaused = ws.isPausedForReview;
    final name = doc?.name ?? l10n.workflow;

    final labelledSegments = [
      GlassSegment<bool>(
        value: false,
        label: l10n.workflowPipelineView,
        tooltip: l10n.workflowPipelineView,
      ),
      GlassSegment<bool>(
        value: true,
        label: l10n.workflowCanvasView,
        tooltip: l10n.workflowCanvasView,
      ),
    ];
    final iconSegments = [
      GlassSegment<bool>(
        value: false,
        label: l10n.workflowPipelineView,
        icon: Icons.view_agenda_outlined,
        tooltip: l10n.workflowPipelineView,
      ),
      GlassSegment<bool>(
        value: true,
        label: l10n.workflowCanvasView,
        icon: Icons.account_tree_outlined,
        tooltip: l10n.workflowCanvasView,
      ),
    ];

    final ctaLabel = isRunning || isPaused ? l10n.workflowCancel : l10n.workflowRun;
    final ctaWidth =
        measureGlassText(context, ctaLabel, Theme.of(context).textTheme.labelMedium!.metricsOnly) +
        AppSize.iconSm +
        AppSpace.s6 +
        20;
    const moreWidth = AppSize.touch;
    const minSwitcherWidth = 88.0;

    var showSegLabels = true;
    final labelledSegWidth = GlassSegmented.widthFor(
      context,
      labelledSegments,
      showLabels: true,
      dense: true,
    );
    if (_sumWithGaps([minSwitcherWidth, labelledSegWidth, ctaWidth, moreWidth]) > availableWidth) {
      showSegLabels = false;
    }

    return _buildBarRow([
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _buildSwitcherPill(context, name: name, maxWidth: double.infinity, compact: true),
        ),
      ),
      GlassSegmented<bool>(
        segments: showSegLabels ? labelledSegments : iconSegments,
        value: widget.mobileCanvasMode,
        showLabels: showSegLabels,
        accent: true,
        dense: showSegLabels,
        segmentHeight: AppSize.touch,
        onChanged: (v) => widget.onMobileCanvasModeChanged?.call(v),
      ),
      if (isRunning || isPaused)
        AppButton(
          label: l10n.workflowCancel,
          icon: Icons.stop_rounded,
          variant: AppButtonVariant.destructiveOutline,
          size: AppButtonSize.compact,
          minimumHeight: AppSize.touch,
          onPressed: widget.onCancel,
        )
      else
        AppButton(
          label: l10n.workflowRun,
          icon: Icons.play_arrow_rounded,
          variant: AppButtonVariant.primary,
          size: AppButtonSize.compact,
          minimumHeight: AppSize.touch,
          onPressed: doc == null || issueCount > 0 ? null : widget.onRun,
        ),
      Builder(
        builder: (btnCtx) => GlassIconButton(
          icon: Icons.more_horiz,
          tooltip: l10n.more,
          active: _moreMenuOpen,
          size: AppSize.touch,
          onPressed: () => _openMoreMenu(
            btnCtx,
            foldedNew: true,
            foldedUndoRedo: false,
            foldedBatch: false,
            issueCount: issueCount,
          ),
        ),
      ),
    ]);
  }

  Widget _buildDesktopRow(BuildContext context, double availableWidth) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final ws = widget.workflowState;
    final doc = _workflow;
    final issueCount = ws.validation?.issues.where((i) => i.isError).length ?? 0;
    final isRunning = ws.isRunActive;
    final isPaused = ws.isPausedForReview;
    final dirty = ws.hasUnsavedChanges;
    final batchRowCount = doc?.batchConfig.rows.length ?? 0;
    final name = doc?.name ?? l10n.workflow;

    final saveLabel = dirty ? l10n.workflowSave : l10n.workflowSavedState;
    final runLabel = isRunning || isPaused ? l10n.workflowCancel : l10n.workflowRun;
    final ctaWidth =
        measureGlassText(context, runLabel, Theme.of(context).textTheme.labelMedium!.metricsOnly) +
        AppSize.iconSm +
        AppSpace.s6 +
        20;
    final batchWidth = batchRowCount > 0
        ? GlassIconButton.widthFor(context, label: '$batchRowCount', hasIcon: true)
        : AppSize.control;
    final validationText = l10n.workflowValidationCount(issueCount);
    final validationWidth = issueCount > 0
        ? measureGlassText(
                context,
                validationText,
                Theme.of(context).textTheme.labelSmall!.metricsOnly
                    .copyWith(fontWeight: FontWeight.w500),
              ) +
              14 +
              AppSpace.s4 +
              14
        : 0.0;

    final nameNatural =
        AppSpace.s10 * 2 +
        AppSize.iconMd +
        AppSpace.s6 +
        measureGlassText(
          context,
          name,
          Theme.of(context).textTheme.bodySmall!.metricsOnly.copyWith(fontWeight: FontWeight.w600),
        ) +
        2 +
        AppSize.iconMd;

    bool showSaveLabel = true;
    bool showBatch = widget.onOpenBatch != null;
    bool showUndoRedo = true;
    bool showInlineRenameBtn = true;
    bool showNewBtn = true;
    bool showValidationBadge = issueCount > 0;
    double switcherMax = 210;

    double othersWidth() => _sumWithGaps([
      AppSize.control, // left toggle
      GlassDivider.extent,
      if (showInlineRenameBtn && !_editingName) AppSize.control,
      if (showNewBtn) AppSize.control,
      GlassDivider.extent,
      GlassIconButton.widthFor(context, label: showSaveLabel ? saveLabel : null),
      0, // Expanded spacer slot accounted for in _buildBarRow gaps
      if (showValidationBadge) validationWidth,
      if (showUndoRedo) ...[AppSize.control, AppSize.control],
      if (showUndoRedo || showBatch) GlassDivider.extent,
      if (showBatch) batchWidth,
      ctaWidth,
      AppSize.control, // more
      AppSize.control, // right toggle
    ]);

    double measure() {
      final switcherW = _editingName ? 190.0 : math.min(nameNatural, switcherMax);
      return othersWidth() + WorkflowGlassToolbar._gap + switcherW;
    }

    if (measure() > availableWidth) {
      showSaveLabel = false;
      switcherMax = 150;
    }
    if (measure() > availableWidth) showBatch = false;
    if (measure() > availableWidth) showUndoRedo = false;
    if (measure() > availableWidth) showInlineRenameBtn = false;
    if (measure() > availableWidth) {
      showNewBtn = false;
      switcherMax = 110;
    }
    if (measure() > availableWidth && showValidationBadge) {
      showValidationBadge = false;
    }
    final effectiveSwitcherMax = math.max(
      0.0,
      math.min(switcherMax, availableWidth - othersWidth() - WorkflowGlassToolbar._gap),
    );
    if (_editingName && effectiveSwitcherMax < 64) {
      _finishingRename = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          _finishingRename = false;
          return;
        }
        if (_editingName) {
          setState(() {
            _editingName = false;
            _editingWorkflowId = null;
          });
        }
        _finishingRename = false;
      });
    }

    return _buildBarRow([
      GlassIconButton(
        icon: !widget.leftInDrawer && widget.leftPanelExpanded ? Icons.menu_open : Icons.menu,
        tooltip: l10n.workflowToggleLeftPanel,
        onPressed: widget.onToggleLeft,
      ),
      const GlassDivider(),
      if (_editingName && effectiveSwitcherMax >= 64)
        _buildInlineRenameField(context, math.min(190, effectiveSwitcherMax))
      else
        _buildSwitcherPill(context, name: name, maxWidth: effectiveSwitcherMax),
      if (showInlineRenameBtn && !_editingName)
        GlassIconButton(
          icon: Icons.edit_outlined,
          tooltip: l10n.workflowRename,
          onPressed: doc == null ? null : _startInlineRename,
        ),
      if (showNewBtn)
        Builder(
          builder: (btnCtx) => GlassIconButton(
            icon: Icons.add,
            tooltip: l10n.workflowNew,
            active: _newMenuOpen,
            onPressed: () => _openNewMenu(btnCtx),
          ),
        ),
      const GlassDivider(),
      GlassIconButton(
        icon: dirty ? Icons.save_outlined : Icons.check_circle_outline,
        label: showSaveLabel ? saveLabel : null,
        active: dirty,
        tooltip: dirty
            ? _tooltipWithShortcut(l10n.workflowSave, AppShortcutIds.workflowSave)
            : l10n.workflowSavedState,
        onPressed: doc == null || !dirty ? null : widget.onSave,
      ),
      const Expanded(child: SizedBox()),
      if (showValidationBadge)
        AppActionTarget(
          label: validationText,
          borderRadius: BorderRadius.circular(AppRadius.xs),
          onTap: widget.onValidationTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 3),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: AppSize.iconSm, color: scheme.onErrorContainer),
                const SizedBox(width: AppSpace.s4),
                Text(
                  validationText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.metricsOnly
                      .copyWith(color: scheme.onErrorContainer, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      if (showUndoRedo) ...[
        GlassIconButton(
          icon: Icons.undo_rounded,
          tooltip: _tooltipWithShortcut(l10n.workflowUndo, AppShortcutIds.workflowUndo),
          onPressed: ws.canUndo ? widget.onUndo : null,
        ),
        GlassIconButton(
          icon: Icons.redo_rounded,
          tooltip: _tooltipWithShortcut(l10n.workflowRedo, AppShortcutIds.workflowRedo),
          onPressed: ws.canRedo ? widget.onRedo : null,
        ),
      ],
      if (showUndoRedo || showBatch) const GlassDivider(),
      if (showBatch)
        GlassIconButton(
          icon: Icons.playlist_play_rounded,
          label: batchRowCount > 0 ? '$batchRowCount' : null,
          tooltip: batchRowCount > 0
              ? '${l10n.workflowBatchTab} ($batchRowCount)'
              : l10n.workflowBatchTab,
          onPressed: widget.onOpenBatch,
        ),
      if (isRunning || isPaused)
        AppButton(
          label: l10n.workflowCancel,
          icon: Icons.stop_rounded,
          variant: AppButtonVariant.destructiveOutline,
          size: AppButtonSize.compact,
          onPressed: widget.onCancel,
        )
      else
        AppButton(
          label: l10n.workflowRun,
          icon: Icons.play_arrow_rounded,
          variant: AppButtonVariant.primary,
          size: AppButtonSize.compact,
          onPressed: doc == null || issueCount > 0 ? null : widget.onRun,
        ),
      Builder(
        builder: (btnCtx) => GlassIconButton(
          icon: Icons.more_horiz,
          tooltip: l10n.more,
          active: _moreMenuOpen,
          onPressed: () => _openMoreMenu(
            btnCtx,
            foldedNew: !showNewBtn,
            foldedUndoRedo: !showUndoRedo,
            foldedBatch: !showBatch && widget.onOpenBatch != null,
            issueCount: issueCount,
            foldedValidation: issueCount > 0 && !showValidationBadge,
          ),
        ),
      ),
      GlassIconButton(
        icon: Icons.tune,
        tooltip: l10n.workflowToggleRightPanel,
        onPressed: widget.onToggleRight,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final row = LayoutBuilder(
      builder: (context, constraints) => widget.phone
          ? _buildPhoneRow(context, constraints.maxWidth)
          : _buildDesktopRow(context, constraints.maxWidth),
    );

    if (widget.phone) {
      return AppGlass(
        grade: GlassGrade.bar,
        edges: GlassEdges.bottom,
        shadow: false,
        child: SizedBox(
          height: WorkflowGlassToolbar.phoneHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: WorkflowGlassToolbar._barPadding),
            child: row,
          ),
        ),
      );
    }

    return SizedBox(
      height: WorkflowGlassToolbar.height,
      child: AppGlass(
        grade: GlassGrade.float,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        padding: const EdgeInsets.symmetric(horizontal: WorkflowGlassToolbar._barPadding),
        child: row,
      ),
    );
  }
}

/// Bottom floating glass zoom & layout bar (G2 glass layer #2).
class WorkflowZoomBar extends StatelessWidget {
  const WorkflowZoomBar({
    super.key,
    required this.controller,
    required this.onFitView,
    required this.onAutoLayout,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final WorkflowCanvasController controller;
  final VoidCallback onFitView;
  final VoidCallback onAutoLayout;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final glass = GlassInk.maybeOf(context);
    final ink = glass?.ink ?? Theme.of(context).colorScheme.onSurface;
    final textTheme = Theme.of(context).textTheme;

    return AppGlass(
      grade: GlassGrade.float,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassIconButton(icon: Icons.remove, tooltip: l10n.workflowZoomOut, onPressed: onZoomOut),
          ValueListenableBuilder<double>(
            valueListenable: controller.scale,
            builder: (context, scale, _) => SizedBox(
              width: 48,
              child: Text(
                '${(scale * 100).round()}%',
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.mono.copyWith(color: ink),
              ),
            ),
          ),
          GlassIconButton(icon: Icons.add, tooltip: l10n.workflowZoomIn, onPressed: onZoomIn),
          const GlassDivider(),
          GlassIconButton(
            icon: Icons.fit_screen_outlined,
            tooltip: _tooltipWithShortcut(l10n.workflowFitView, AppShortcutIds.workflowFitView),
            onPressed: onFitView,
          ),
          GlassIconButton(
            icon: Icons.auto_fix_high_outlined,
            tooltip: _tooltipWithShortcut(
              l10n.workflowAutoLayout,
              AppShortcutIds.workflowAutoLayout,
            ),
            onPressed: onAutoLayout,
          ),
          ValueListenableBuilder<bool>(
            valueListenable: controller.showMinimap,
            builder: (context, shown, _) => GlassIconButton(
              icon: shown ? Icons.map : Icons.map_outlined,
              active: shown,
              tooltip: l10n.workflowMinimap,
              onPressed: () => controller.showMinimap.value = !shown,
            ),
          ),
        ],
      ),
    );
  }
}
