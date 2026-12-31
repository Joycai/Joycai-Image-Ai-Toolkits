import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../core/workflow_port_palette.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../widgets/ui/app_breathing_dot.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/dashed_border.dart';
import '../../workflow/canvas/workflow_canvas_controller.dart';
import 'workflow_port_badge.dart';

IconData workflowNodeIcon(WorkflowNodeType type) => switch (type) {
  WorkflowNodeType.imageInput => Icons.add_photo_alternate_outlined,
  WorkflowNodeType.textInput => Icons.short_text_rounded,
  WorkflowNodeType.imageMux => Icons.photo_library_outlined,
  WorkflowNodeType.llmPrompt => Icons.auto_awesome_outlined,
  WorkflowNodeType.imageGenerate => Icons.image_outlined,
  WorkflowNodeType.imageProcess => Icons.layers_outlined,
  WorkflowNodeType.outputPreview => Icons.view_quilt_outlined,
};

String workflowNodeTypeLabel(AppLocalizations l10n, WorkflowNodeType type) => switch (type) {
  WorkflowNodeType.imageInput => l10n.workflowNodeImageInput,
  WorkflowNodeType.textInput => l10n.workflowNodeTextInput,
  WorkflowNodeType.imageMux => l10n.workflowNodeImageMux,
  WorkflowNodeType.llmPrompt => l10n.workflowNodeLlmPrompt,
  WorkflowNodeType.imageGenerate => l10n.workflowNodeImageGenerate,
  WorkflowNodeType.imageProcess => l10n.workflowNodeImageProcess,
  WorkflowNodeType.outputPreview => l10n.workflowNodeOutputPreview,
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
  }) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;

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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.xs)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dotColor != null) ...[
          AppBreathingDot(color: dotColor!, size: 6),
          const SizedBox(width: AppSpace.s4),
        ],
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: fg, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
}

/// Opaque warm-stone node card rendered on the Workflow Canvas.
///
/// Borders are painted on a foreground overlay (zero layout shift on selection)
/// and port sockets sit above the inner [ClipRRect] so edge-straddling anchors
/// are never clipped.
class WorkflowNodeCard extends StatelessWidget {
  const WorkflowNodeCard({
    super.key,
    required this.node,
    required this.selected,
    required this.dirty,
    required this.runState,
    required this.issues,
    required this.modelLabel,
    required this.onTap,
    required this.onHeaderPanStart,
    required this.onHeaderPanUpdate,
    required this.onHeaderPanEnd,
    this.onHeaderPanCancel,
    required this.onOutputPortPanStart,
    required this.onOutputPortPanUpdate,
    required this.onOutputPortPanEnd,
    this.onOutputPortPanCancel,
    this.connectedInputPortIds = const {},
    this.connectedOutputPortIds = const {},
    this.highlightedInputPortId,
    this.invalidInputPortId,
    this.onApprovePaused,
    this.onRetryNode,
    this.onPickImage,
  });

  final WorkflowNode node;
  final bool selected;
  final bool dirty;
  final WorkflowNodeRunState runState;
  final List<WorkflowValidationIssue> issues;
  final String? modelLabel;
  final VoidCallback onTap;
  final GestureDragStartCallback onHeaderPanStart;
  final GestureDragUpdateCallback onHeaderPanUpdate;
  final GestureDragEndCallback onHeaderPanEnd;
  final VoidCallback? onHeaderPanCancel;
  final void Function(WorkflowPortSpec port, DragStartDetails details) onOutputPortPanStart;
  final void Function(WorkflowPortSpec port, DragUpdateDetails details) onOutputPortPanUpdate;
  final void Function(WorkflowPortSpec port, DragEndDetails details) onOutputPortPanEnd;
  final void Function(WorkflowPortSpec port)? onOutputPortPanCancel;
  final Set<String> connectedInputPortIds;
  final Set<String> connectedOutputPortIds;
  final String? highlightedInputPortId;
  final String? invalidInputPortId;
  final VoidCallback? onApprovePaused;
  final VoidCallback? onRetryNode;
  final VoidCallback? onPickImage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final hasError = issues.any((i) => i.isError) || runState.status == WorkflowNodeStatus.failed;
    final isPaused = runState.status == WorkflowNodeStatus.pausedForReview;

    final borderColor = selected
        ? scheme.primary
        : isPaused
        ? semantic.warning
        : hasError
        ? scheme.error
        : scheme.outlineVariant;
    final borderWidth = selected || isPaused || hasError ? 1.6 : 1.0;

    final shadows = selected
        ? [
            BoxShadow(color: scheme.accentRing, spreadRadius: 4, blurRadius: 8),
            BoxShadow(color: scheme.primary, spreadRadius: 1.5),
          ]
        : isPaused
        ? [
            BoxShadow(
              color: semantic.warning.withValues(alpha: 0.24),
              spreadRadius: 2,
              blurRadius: 8,
            ),
            ...scheme.shadowRaised,
          ]
        : hasError
        ? [
            BoxShadow(color: scheme.error.withValues(alpha: 0.22), spreadRadius: 2, blurRadius: 8),
            ...scheme.shadowRaised,
          ]
        : [
            ...scheme.shadowRaised,
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ];

    final portCount = node.inputPorts.length > node.outputPorts.length
        ? node.inputPorts.length
        : node.outputPorts.length;
    final portsReservedHeight = portCount == 0
        ? 0.0
        : portCount * WorkflowNodeMetrics.portRowHeight + 10.0;
    final radius = BorderRadius.circular(AppRadius.lg);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WorkflowNodeMetrics.portHitPadding),
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: WorkflowNodeMetrics.nodeWidth,
          height: WorkflowNodeMetrics.totalHeightFor(node.type),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Card ground & soft elevation.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: radius,
                    boxShadow: shadows,
                  ),
                ),
              ),
              // Clipped interior (header + reserved port space + body).
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: radius,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _NodeHeader(
                        node: node,
                        runState: runState,
                        dirty: dirty,
                        onPanStart: onHeaderPanStart,
                        onPanUpdate: onHeaderPanUpdate,
                        onPanEnd: onHeaderPanEnd,
                        onPanCancel: onHeaderPanCancel,
                      ),
                      if (portsReservedHeight > 0) SizedBox(height: portsReservedHeight),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.s10,
                            AppSpace.s4,
                            AppSpace.s10,
                            AppSpace.s10,
                          ),
                          child: _NodeBody(
                            node: node,
                            runState: runState,
                            modelLabel: modelLabel,
                            l10n: l10n,
                            onApprovePaused: onApprovePaused,
                            onRetryNode: onRetryNode,
                            onPickImage: onPickImage,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Overlay border so thickness changes never shift port positions.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: borderColor, width: borderWidth),
                    ),
                  ),
                ),
              ),
              // Unclipped ports strip straddling the left/right card edges.
              if (node.inputPorts.isNotEmpty || node.outputPorts.isNotEmpty)
                Positioned(
                  top: WorkflowNodeMetrics.headerHeight,
                  left: 0,
                  right: 0,
                  child: _PortsStrip(
                    node: node,
                    connectedInputPortIds: connectedInputPortIds,
                    connectedOutputPortIds: connectedOutputPortIds,
                    highlightedInputPortId: highlightedInputPortId,
                    invalidInputPortId: invalidInputPortId,
                    onOutputPortPanStart: onOutputPortPanStart,
                    onOutputPortPanUpdate: onOutputPortPanUpdate,
                    onOutputPortPanEnd: onOutputPortPanEnd,
                    onOutputPortPanCancel: onOutputPortPanCancel,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NodeHeader extends StatelessWidget {
  const _NodeHeader({
    required this.node,
    required this.runState,
    required this.dirty,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
    this.onPanCancel,
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final bool dirty;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final GestureDragEndCallback onPanEnd;
  final VoidCallback? onPanCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final roleColors = workflowNodeRoleColors(context, node.type);
    final badge = WorkflowStatusPill.forNodeStatus(
      context,
      status: runState.status,
      dirty: dirty,
      succeeded: runState.succeeded,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: onPanStart,
      onPanUpdate: onPanUpdate,
      onPanEnd: onPanEnd,
      onPanCancel: onPanCancel,
      child: Container(
        height: WorkflowNodeMetrics.headerHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow.withValues(alpha: 0.6),
          border: Border(bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.75))),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: roleColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(workflowNodeIcon(node.type), size: AppSize.iconSm, color: roleColors.fg),
            ),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                node.title.isEmpty ? workflowNodeTypeLabel(l10n, node.type) : node.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600, color: scheme.onSurface),
              ),
            ),
            if (badge != null) ...[const SizedBox(width: AppSpace.s6), badge],
          ],
        ),
      ),
    );
  }
}

class _PortsStrip extends StatelessWidget {
  const _PortsStrip({
    required this.node,
    required this.connectedInputPortIds,
    required this.connectedOutputPortIds,
    required this.highlightedInputPortId,
    required this.invalidInputPortId,
    required this.onOutputPortPanStart,
    required this.onOutputPortPanUpdate,
    required this.onOutputPortPanEnd,
    this.onOutputPortPanCancel,
  });

  final WorkflowNode node;
  final Set<String> connectedInputPortIds;
  final Set<String> connectedOutputPortIds;
  final String? highlightedInputPortId;
  final String? invalidInputPortId;
  final void Function(WorkflowPortSpec port, DragStartDetails details) onOutputPortPanStart;
  final void Function(WorkflowPortSpec port, DragUpdateDetails details) onOutputPortPanUpdate;
  final void Function(WorkflowPortSpec port, DragEndDetails details) onOutputPortPanEnd;
  final void Function(WorkflowPortSpec port)? onOutputPortPanCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final inputs = node.inputPorts;
    final outputs = node.outputPorts;
    final rows = inputs.length > outputs.length ? inputs.length : outputs.length;

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        children: [
          for (var i = 0; i < rows; i++)
            SizedBox(
              height: WorkflowNodeMetrics.portRowHeight,
              child: Row(
                children: [
                  if (i < inputs.length)
                    Expanded(
                      child: Row(
                        children: [
                          Transform.translate(
                            offset: const Offset(-9, 0),
                            child: WorkflowPortAnchor(
                              portType: inputs[i].type,
                              connected: connectedInputPortIds.contains(inputs[i].id),
                              highlighted: highlightedInputPortId == inputs[i].id,
                              invalid: invalidInputPortId == inputs[i].id,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              workflowPortLabel(l10n, inputs[i].type),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  if (i < outputs.length)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          workflowPortLabel(l10n, outputs[i].type),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(9, 0),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (d) => onOutputPortPanStart(outputs[i], d),
                            onPanUpdate: (d) => onOutputPortPanUpdate(outputs[i], d),
                            onPanEnd: (d) => onOutputPortPanEnd(outputs[i], d),
                            onPanCancel: onOutputPortPanCancel == null
                                ? null
                                : () => onOutputPortPanCancel!(outputs[i]),
                            child: WorkflowPortAnchor(
                              portType: outputs[i].type,
                              connected: connectedOutputPortIds.contains(outputs[i].id),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NodeBody extends StatelessWidget {
  const _NodeBody({
    required this.node,
    required this.runState,
    required this.modelLabel,
    required this.l10n,
    this.onApprovePaused,
    this.onRetryNode,
    this.onPickImage,
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final String? modelLabel;
  final AppLocalizations l10n;
  final VoidCallback? onApprovePaused;
  final VoidCallback? onRetryNode;
  final VoidCallback? onPickImage;

  Widget _emptyFrame(
    BuildContext context, {
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final frame = DashedBorder(
      color: onTap != null ? scheme.outline : scheme.outlineVariant,
      radius: AppRadius.control,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: AppSize.iconLg, color: scheme.onSurfaceVariant),
                const SizedBox(height: AppSpace.s4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (onTap == null) return frame;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: frame,
      ),
    );
  }

  Widget _modelMetaRow(
    BuildContext context, {
    required String modelText,
    String? badgeLabel,
    bool accentBadge = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.xs),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Text(
              modelText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
        if (badgeLabel != null) ...[
          const SizedBox(width: AppSpace.s4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
            decoration: BoxDecoration(
              color: accentBadge ? scheme.accentTint : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Text(
              badgeLabel,
              maxLines: 1,
              style: textTheme.labelSmall?.copyWith(
                color: accentBadge ? scheme.onAccentTint : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _framedPreview(BuildContext context, {required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.control), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;

    switch (node.type) {
      case WorkflowNodeType.imageInput:
        final path = node.imagePath;
        final hasFile = path.isNotEmpty && File(path).existsSync();
        if (!hasFile) {
          return _emptyFrame(
            context,
            icon: Icons.photo_library_outlined,
            label: l10n.workflowPickFromGallery,
            onTap: onPickImage,
          );
        }
        return _framedPreview(
          context,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: scheme.surfaceContainerHigh),
              Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: 320,
                errorBuilder: (_, _, _) =>
                    Center(child: Icon(Icons.broken_image_outlined, color: scheme.outline)),
              ),
              if (node.roleLabel.isNotEmpty)
                Positioned(
                  left: AppSpace.s6,
                  right: AppSpace.s6,
                  bottom: AppSpace.s6,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppOverlay.imagePlate,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: Text(
                        node.roleLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(color: AppOverlay.onImagePlate),
                      ),
                    ),
                  ),
                ),
              if (onPickImage != null)
                Positioned(
                  top: AppSpace.s6,
                  right: AppSpace.s6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppOverlay.imagePlate,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.photo_library_outlined,
                        size: AppSize.iconSm,
                        color: AppOverlay.onImagePlate,
                      ),
                      tooltip: l10n.workflowPickFromGallery,
                      constraints: BoxConstraints.tightFor(
                        width: Responsive.isMobile(context) ? AppSize.touch : 24,
                        height: Responsive.isMobile(context) ? AppSize.touch : 24,
                      ),
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onPickImage,
                    ),
                  ),
                ),
            ],
          ),
        );

      case WorkflowNodeType.textInput:
        return Container(
          padding: const EdgeInsets.all(AppSpace.s6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Text(
            node.text.isEmpty ? l10n.workflowIssueMissingText : node.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: node.text.isEmpty ? scheme.onSurfaceVariant : scheme.onSurface,
              height: AppType.tightHeight,
            ),
          ),
        );

      case WorkflowNodeType.imageMux:
        final paths = runState.artifact?.imagePaths ?? const [];
        final roleCount = node.muxRoleNotes.values.where((v) => v.trim().isNotEmpty).length;
        if (paths.isEmpty) {
          return _emptyFrame(
            context,
            icon: Icons.photo_library_outlined,
            label: roleCount > 0
                ? '${l10n.workflowMuxRoleNotes}: $roleCount'
                : l10n.workflowMuxImagesCount(0),
          );
        }
        return _framedPreview(
          context,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: scheme.surfaceContainerHigh),
              Row(
                children: [
                  for (final p in paths.take(3))
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: File(p).existsSync()
                              ? Image.file(
                                  File(p),
                                  fit: BoxFit.cover,
                                  cacheWidth: 160,
                                  errorBuilder: (_, _, _) =>
                                      Icon(Icons.broken_image_outlined, color: scheme.outline),
                                )
                              : Icon(Icons.broken_image_outlined, color: scheme.outline),
                        ),
                      ),
                    ),
                ],
              ),
              Positioned(
                left: AppSpace.s6,
                bottom: AppSpace.s6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppOverlay.imagePlate,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    l10n.workflowMuxImagesCount(paths.length),
                    style: textTheme.labelSmall?.copyWith(color: AppOverlay.onImagePlate),
                  ),
                ),
              ),
            ],
          ),
        );

      case WorkflowNodeType.llmPrompt:
        final liveText =
            runState.pausedPromptDraft ?? runState.artifact?.text ?? runState.streamingText;
        final isPaused = runState.status == WorkflowNodeStatus.pausedForReview;
        final modelText =
            modelLabel ??
            (node.modelIdFallback.isNotEmpty
                ? node.modelIdFallback
                : l10n.workflowIssueMissingModel);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _modelMetaRow(
              context,
              modelText: modelText,
              badgeLabel: node.llmMode == 'agent'
                  ? l10n.workflowLlmModeAgent
                  : l10n.workflowLlmModeDirect,
            ),
            const SizedBox(height: AppSpace.s6),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(AppSpace.s6),
                decoration: BoxDecoration(
                  color: isPaused ? semantic.warningContainer : scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: Border.all(
                    color: isPaused
                        ? semantic.warning.withValues(alpha: 0.45)
                        : scheme.outlineVariant,
                  ),
                ),
                child: Text(
                  liveText.isNotEmpty
                      ? liveText
                      : (node.pauseForReview
                            ? l10n.workflowPauseForReview
                            : l10n.workflowStatusIdle),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: isPaused ? semantic.onWarningContainer : scheme.onSurfaceVariant,
                    height: AppType.tightHeight,
                  ),
                ),
              ),
            ),
            if (isPaused && onApprovePaused != null) ...[
              const SizedBox(height: AppSpace.s6),
              AppButton(
                label: l10n.workflowContinue,
                variant: AppButtonVariant.tonal,
                size: AppButtonSize.compact,
                fullWidth: true,
                onPressed: onApprovePaused,
              ),
            ],
          ],
        );

      case WorkflowNodeType.imageGenerate:
        final imgPath = runState.artifact?.imagePaths.firstOrNull;
        final hasResult = imgPath != null && File(imgPath).existsSync();
        final isFailed = runState.status == WorkflowNodeStatus.failed;
        final modelText =
            modelLabel ??
            (node.modelIdFallback.isNotEmpty
                ? node.modelIdFallback
                : l10n.workflowIssueMissingModel);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _modelMetaRow(context, modelText: modelText),
            const SizedBox(height: AppSpace.s6),
            Expanded(
              child: hasResult
                  ? _framedPreview(
                      context,
                      child: Image.file(
                        File(imgPath),
                        fit: BoxFit.cover,
                        cacheWidth: 320,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: scheme.surfaceContainerHigh,
                          child: Icon(Icons.broken_image_outlined, color: scheme.outline),
                        ),
                      ),
                    )
                  : isFailed
                  ? Container(
                      padding: const EdgeInsets.all(AppSpace.s6),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Center(
                        child: Text(
                          runState.errorMessage ?? l10n.workflowStatusFailed,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
                        ),
                      ),
                    )
                  : _emptyFrame(
                      context,
                      icon: Icons.image_outlined,
                      label: l10n.workflowStatusIdle,
                    ),
            ),
            if (isFailed && onRetryNode != null) ...[
              const SizedBox(height: AppSpace.s6),
              AppButton(
                label: l10n.workflowRetryNode,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                fullWidth: true,
                onPressed: onRetryNode,
              ),
            ],
          ],
        );

      case WorkflowNodeType.imageProcess:
        final paths = runState.artifact?.imagePaths ?? const [];
        final isFailed = runState.status == WorkflowNodeStatus.failed;
        final opLabel = workflowProcessOpLabel(l10n, node.processOperation);
        final modelText =
            modelLabel ??
            (node.modelIdFallback.isNotEmpty
                ? node.modelIdFallback
                : l10n.workflowIssueMissingModel);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _modelMetaRow(
              context,
              modelText: modelText,
              badgeLabel: '$opLabel · ${node.processImageSize}',
              accentBadge: true,
            ),
            const SizedBox(height: AppSpace.s6),
            Expanded(
              child: paths.isNotEmpty
                  ? _framedPreview(
                      context,
                      child: Row(
                        children: [
                          for (final p in paths.take(2))
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                  child: File(p).existsSync()
                                      ? Image.file(
                                          File(p),
                                          fit: BoxFit.cover,
                                          cacheWidth: 220,
                                          errorBuilder: (_, _, _) => Icon(
                                            Icons.broken_image_outlined,
                                            color: scheme.outline,
                                          ),
                                        )
                                      : Icon(Icons.broken_image_outlined, color: scheme.outline),
                                ),
                              ),
                            ),
                        ],
                      ),
                    )
                  : isFailed
                  ? Container(
                      padding: const EdgeInsets.all(AppSpace.s6),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Center(
                        child: Text(
                          runState.errorMessage ?? l10n.workflowStatusFailed,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
                        ),
                      ),
                    )
                  : _emptyFrame(context, icon: Icons.layers_outlined, label: opLabel),
            ),
            if (isFailed && onRetryNode != null) ...[
              const SizedBox(height: AppSpace.s6),
              AppButton(
                label: l10n.workflowRetryNode,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                fullWidth: true,
                onPressed: onRetryNode,
              ),
            ],
          ],
        );

      case WorkflowNodeType.outputPreview:
        final paths = runState.artifact?.imagePaths ?? const [];
        if (paths.isEmpty) {
          return _emptyFrame(
            context,
            icon: Icons.view_quilt_outlined,
            label: l10n.workflowStatusIdle,
          );
        }
        return _framedPreview(
          context,
          child: Row(
            children: [
              for (final p in paths.take(2))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: File(p).existsSync()
                          ? Image.file(
                              File(p),
                              fit: BoxFit.cover,
                              cacheWidth: 220,
                              errorBuilder: (_, _, _) =>
                                  Icon(Icons.broken_image_outlined, color: scheme.outline),
                            )
                          : Icon(Icons.broken_image_outlined, color: scheme.outline),
                    ),
                  ),
                ),
            ],
          ),
        );
    }
  }
}
