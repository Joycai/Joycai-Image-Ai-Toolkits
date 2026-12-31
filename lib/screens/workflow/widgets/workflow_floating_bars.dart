import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../widgets/glass/app_glass.dart';
import '../../../widgets/ui/app_icon_button.dart';
import '../../workflow/canvas/workflow_canvas_controller.dart';

/// Top floating glass toolbar on the Workflow Canvas (G2 glass layer #1).
class WorkflowCanvasToolbar extends StatelessWidget {
  const WorkflowCanvasToolbar({
    super.key,
    required this.workflow,
    required this.hasUnsavedChanges,
    required this.validation,
    required this.canUndo,
    required this.canRedo,
    required this.isRunning,
    required this.isPaused,
    required this.onUndo,
    required this.onRedo,
    required this.onSave,
    required this.onRun,
    required this.onCancel,
    required this.onExportJson,
    required this.onImportJson,
    required this.onForceRerun,
    this.showLeftToggle = false,
    this.showRightToggle = false,
    this.onToggleLeft,
    this.onToggleRight,
    this.onValidationTap,
    this.onOpenBatch,
    this.batchRowCount = 0,
  });

  final WorkflowDocument? workflow;
  final bool hasUnsavedChanges;
  final WorkflowValidationResult? validation;
  final bool canUndo;
  final bool canRedo;
  final bool isRunning;
  final bool isPaused;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onSave;
  final VoidCallback onRun;
  final VoidCallback onCancel;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;
  final VoidCallback onForceRerun;
  final bool showLeftToggle;
  final bool showRightToggle;
  final VoidCallback? onToggleLeft;
  final VoidCallback? onToggleRight;
  final VoidCallback? onValidationTap;
  final VoidCallback? onOpenBatch;
  final int batchRowCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final issueCount = validation?.issues.where((i) => i.isError).length ?? 0;

    return AppGlass(
      grade: GlassGrade.float,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLeftToggle && onToggleLeft != null) ...[
              AppIconButton(
                icon: Icons.view_sidebar_outlined,
                tooltip: l10n.workflowTabNodes,
                onPressed: onToggleLeft,
              ),
              const SizedBox(width: AppSpace.s4),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(
                workflow?.name ?? l10n.workflow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (hasUnsavedChanges) ...[
              const SizedBox(width: AppSpace.s6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Text(
                  l10n.workflowUnsaved,
                  style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
            if (issueCount > 0) ...[
              const SizedBox(width: AppSpace.s6),
              InkWell(
                onTap: onValidationTap,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    l10n.workflowValidationCount(issueCount),
                    style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
                  ),
                ),
              ),
            ],
            const SizedBox(width: AppSpace.s10),
            AppIconButton(
              icon: Icons.undo_rounded,
              tooltip: l10n.workflowUndo,
              onPressed: canUndo ? onUndo : null,
            ),
            AppIconButton(
              icon: Icons.redo_rounded,
              tooltip: l10n.workflowRedo,
              onPressed: canRedo ? onRedo : null,
            ),
            AppIconButton(
              icon: Icons.save_outlined,
              tooltip: l10n.workflowSave,
              onPressed: workflow == null ? null : onSave,
            ),
            const SizedBox(width: AppSpace.s4),
            if (isRunning || isPaused)
              OutlinedButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.stop_rounded, size: AppSize.iconMd),
                label: Text(l10n.workflowCancel),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppSize.compact),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
                ),
              )
            else
              FilledButton.icon(
                onPressed: workflow == null || issueCount > 0 ? null : onRun,
                icon: const Icon(Icons.play_arrow_rounded, size: AppSize.iconMd),
                label: Text(l10n.workflowRun),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppSize.compact),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
                ),
              ),
            const SizedBox(width: AppSpace.s4),
            if (onOpenBatch != null)
              AppIconButton(
                icon: Icons.playlist_play_rounded,
                tooltip: batchRowCount > 0
                    ? '${l10n.workflowBatchTab} ($batchRowCount)'
                    : l10n.workflowBatchTab,
                onPressed: onOpenBatch,
              ),
            PopupMenuButton<String>(
              tooltip: l10n.more,
              icon: const Icon(Icons.more_horiz, size: AppSize.iconLg),
              onSelected: (value) {
                switch (value) {
                  case 'force':
                    onForceRerun();
                  case 'export':
                    onExportJson();
                  case 'import':
                    onImportJson();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'force',
                  enabled: workflow != null && issueCount == 0 && !isRunning && !isPaused,
                  child: Text(l10n.workflowForceRerun),
                ),
                PopupMenuItem(value: 'export', child: Text(l10n.workflowExportJson)),
                PopupMenuItem(value: 'import', child: Text(l10n.workflowImportJson)),
              ],
            ),
            if (showRightToggle && onToggleRight != null)
              AppIconButton(
                icon: Icons.tune_outlined,
                tooltip: l10n.workflowOverview,
                onPressed: onToggleRight,
              ),
          ],
        ),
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
    final textTheme = Theme.of(context).textTheme;
    return AppGlass(
      grade: GlassGrade.float,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(icon: Icons.remove, tooltip: l10n.workflowZoomOut, onPressed: onZoomOut),
          ValueListenableBuilder<double>(
            valueListenable: controller.scale,
            builder: (context, scale, _) => SizedBox(
              width: 48,
              child: Text(
                '${(scale * 100).round()}%',
                textAlign: TextAlign.center,
                style: textTheme.labelSmall,
              ),
            ),
          ),
          AppIconButton(icon: Icons.add, tooltip: l10n.workflowZoomIn, onPressed: onZoomIn),
          const SizedBox(width: AppSpace.s4),
          AppIconButton(
            icon: Icons.fit_screen_outlined,
            tooltip: l10n.workflowFitView,
            onPressed: onFitView,
          ),
          AppIconButton(
            icon: Icons.auto_fix_high_outlined,
            tooltip: l10n.workflowAutoLayout,
            onPressed: onAutoLayout,
          ),
          ValueListenableBuilder<bool>(
            valueListenable: controller.showMinimap,
            builder: (context, shown, _) => AppIconButton(
              icon: shown ? Icons.map : Icons.map_outlined,
              tooltip: l10n.workflowMinimap,
              onPressed: () => controller.showMinimap.value = !shown,
            ),
          ),
        ],
      ),
    );
  }
}
