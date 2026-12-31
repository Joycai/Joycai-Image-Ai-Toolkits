import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../core/workflow_port_palette.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../widgets/ui/app_breathing_dot.dart';

IconData workflowNodeIcon(WorkflowNodeType type) => switch (type) {
  WorkflowNodeType.imageInput => Icons.add_photo_alternate_outlined,
  WorkflowNodeType.textInput => Icons.short_text_rounded,
  WorkflowNodeType.promptMerge => Icons.merge_type_rounded,
  WorkflowNodeType.imageMux => Icons.photo_library_outlined,
  WorkflowNodeType.llmPrompt => Icons.auto_awesome_outlined,
  WorkflowNodeType.imageGenerate => Icons.image_outlined,
  WorkflowNodeType.imageProcess => Icons.layers_outlined,
  WorkflowNodeType.outputPreview => Icons.view_quilt_outlined,
};

String workflowNodeTypeLabel(AppLocalizations l10n, WorkflowNodeType type) => switch (type) {
  WorkflowNodeType.imageInput => l10n.workflowNodeImageInput,
  WorkflowNodeType.textInput => l10n.workflowNodeTextInput,
  WorkflowNodeType.promptMerge => l10n.workflowNodePromptMerge,
  WorkflowNodeType.imageMux => l10n.workflowNodeImageMux,
  WorkflowNodeType.llmPrompt => l10n.workflowNodeLlmPrompt,
  WorkflowNodeType.imageGenerate => l10n.workflowNodeImageGenerate,
  WorkflowNodeType.imageProcess => l10n.workflowNodeImageProcess,
  WorkflowNodeType.outputPreview => l10n.workflowNodeOutputPreview,
};

String workflowPromptMergeSeparatorLabel(
  AppLocalizations l10n,
  WorkflowPromptMergeSeparator mode,
) => switch (mode) {
  WorkflowPromptMergeSeparator.doubleNewline => l10n.workflowPromptMergeSepDoubleNewline,
  WorkflowPromptMergeSeparator.newline => l10n.workflowPromptMergeSepNewline,
  WorkflowPromptMergeSeparator.comma => l10n.workflowPromptMergeSepComma,
  WorkflowPromptMergeSeparator.space => l10n.workflowPromptMergeSepSpace,
  WorkflowPromptMergeSeparator.custom => l10n.workflowPromptMergeSepCustom,
};

String workflowProcessOpLabel(AppLocalizations l10n, WorkflowImageProcessOperation op) =>
    switch (op) {
      WorkflowImageProcessOperation.cutout => l10n.workflowProcessOpCutout,
      WorkflowImageProcessOperation.upscale => l10n.workflowProcessOpUpscale,
      WorkflowImageProcessOperation.segment => l10n.workflowProcessOpSegment,
      WorkflowImageProcessOperation.layers => l10n.workflowProcessOpLayers,
    };

String workflowNodeStatusLabel(AppLocalizations l10n, WorkflowNodeStatus status) =>
    switch (status) {
      WorkflowNodeStatus.idle => l10n.workflowStatusIdle,
      WorkflowNodeStatus.queued => l10n.workflowStatusQueued,
      WorkflowNodeStatus.running => l10n.workflowStatusRunning,
      WorkflowNodeStatus.pausedForReview => l10n.workflowStatusPausedForReview,
      WorkflowNodeStatus.cached => l10n.workflowStatusCached,
      WorkflowNodeStatus.completed => l10n.workflowStatusCompleted,
      WorkflowNodeStatus.failed => l10n.workflowStatusFailed,
      WorkflowNodeStatus.cancelled => l10n.workflowStatusCancelled,
      WorkflowNodeStatus.skipped => l10n.workflowStatusSkipped,
    };

/// Identity colours for a node's icon plate, kept independent of the user's
/// theme accent so nodes remain distinguishable under Orange / Blue / Green.
({Color bg, Color fg}) workflowNodeRoleColors(BuildContext context, WorkflowNodeType type) {
  final scheme = Theme.of(context).colorScheme;
  final semantic = context.semantic;
  final palette = WorkflowPortPalette.of(context);
  return switch (type) {
    WorkflowNodeType.imageInput => (bg: palette.image.container, fg: palette.image.onContainer),
    WorkflowNodeType.textInput => (bg: palette.text.container, fg: palette.text.onContainer),
    WorkflowNodeType.promptMerge => (bg: palette.text.container, fg: palette.text.onContainer),
    WorkflowNodeType.imageMux => (
      bg: palette.imageList.container,
      fg: palette.imageList.onContainer,
    ),
    WorkflowNodeType.llmPrompt => (bg: semantic.infoContainer, fg: semantic.onInfoContainer),
    WorkflowNodeType.imageGenerate => (bg: palette.image.container, fg: palette.image.onContainer),
    WorkflowNodeType.imageProcess => (bg: palette.audio.container, fg: palette.audio.onContainer),
    WorkflowNodeType.outputPreview => (
      bg: scheme.surfaceContainerHigh,
      fg: scheme.onSurfaceVariant,
    ),
  };
}

/// Shared compact status pill reused on node cards, inspector header, and
/// mobile pipeline cards.
class WorkflowStatusPill extends StatelessWidget {
  const WorkflowStatusPill({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
    this.dotColor,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color? dotColor;

  /// Builds a status pill for [status], returning `null` when idle and clean.
  static Widget? forNodeStatus(
    BuildContext context, {
    required WorkflowNodeStatus status,
    required bool dirty,
    required bool succeeded,
    bool nodeEnabled = true,
    bool downstreamSkipped = false,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;

    if (!nodeEnabled) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusDisabled,
        bg: scheme.surfaceContainerHighest,
        fg: scheme.onSurfaceVariant,
      );
    }
    if (downstreamSkipped || status == WorkflowNodeStatus.skipped) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusSkipped,
        bg: scheme.surfaceContainerHighest,
        fg: scheme.onSurfaceVariant,
      );
    }
    if (status == WorkflowNodeStatus.running) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusRunning,
        bg: scheme.accentTint,
        fg: scheme.onAccentTint,
        dotColor: scheme.primary,
      );
    }
    if (status == WorkflowNodeStatus.pausedForReview) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusPausedForReview,
        bg: semantic.warningContainer,
        fg: semantic.onWarningContainer,
      );
    }
    if (dirty && succeeded) {
      return WorkflowStatusPill(
        label: l10n.workflowDirtyBadge,
        bg: semantic.warningContainer,
        fg: semantic.onWarningContainer,
      );
    }
    if (status == WorkflowNodeStatus.cached) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusCached,
        bg: semantic.successContainer,
        fg: semantic.onSuccessContainer,
      );
    }
    if (status == WorkflowNodeStatus.completed) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusCompleted,
        bg: semantic.successContainer,
        fg: semantic.onSuccessContainer,
      );
    }
    if (status == WorkflowNodeStatus.failed) {
      return WorkflowStatusPill(
        label: l10n.workflowStatusFailed,
        bg: scheme.errorContainer,
        fg: scheme.onErrorContainer,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.xs)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            AppBreathingDot(color: dotColor!, size: 6),
            const SizedBox(width: AppSpace.s4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: fg, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
