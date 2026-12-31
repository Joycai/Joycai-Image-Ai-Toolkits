import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../widgets/ui/app_breathing_dot.dart';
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

/// Opaque warm-stone node card rendered on the Workflow Canvas.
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
    this.highlightedInputPortId,
    this.invalidInputPortId,
    this.onApprovePaused,
    this.onRetryNode,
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
  final String? highlightedInputPortId;
  final String? invalidInputPortId;
  final VoidCallback? onApprovePaused;
  final VoidCallback? onRetryNode;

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
    final borderWidth = selected || isPaused || hasError ? 1.8 : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WorkflowNodeMetrics.portHitPadding),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: WorkflowNodeMetrics.nodeWidth,
          height: WorkflowNodeMetrics.totalHeightFor(node.type),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: selected
                ? [BoxShadow(color: scheme.accentRing, blurRadius: 10, spreadRadius: 1)]
                : scheme.shadowResting,
          ),
          clipBehavior: Clip.none,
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
              if (node.inputPorts.isNotEmpty || node.outputPorts.isNotEmpty)
                _PortsStrip(
                  node: node,
                  highlightedInputPortId: highlightedInputPortId,
                  invalidInputPortId: invalidInputPortId,
                  onOutputPortPanStart: onOutputPortPanStart,
                  onOutputPortPanUpdate: onOutputPortPanUpdate,
                  onOutputPortPanEnd: onOutputPortPanEnd,
                  onOutputPortPanCancel: onOutputPortPanCancel,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s10,
                    AppSpace.s4,
                    AppSpace.s10,
                    AppSpace.s6,
                  ),
                  child: _NodeBody(
                    node: node,
                    runState: runState,
                    modelLabel: modelLabel,
                    l10n: l10n,
                    onApprovePaused: onApprovePaused,
                    onRetryNode: onRetryNode,
                  ),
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
    final semantic = context.semantic;
    final status = runState.status;

    Widget? badge;
    if (status == WorkflowNodeStatus.running) {
      badge = _StatusPill(
        label: l10n.workflowStatusRunning,
        bg: scheme.accentTint,
        fg: scheme.onAccentTint,
        dotColor: scheme.primary,
      );
    } else if (status == WorkflowNodeStatus.pausedForReview) {
      badge = _StatusPill(
        label: l10n.workflowStatusPausedForReview,
        bg: semantic.warningContainer,
        fg: semantic.onWarningContainer,
      );
    } else if (dirty && runState.succeeded) {
      badge = _StatusPill(
        label: l10n.workflowDirtyBadge,
        bg: semantic.warningContainer,
        fg: semantic.onWarningContainer,
      );
    } else if (status == WorkflowNodeStatus.cached) {
      badge = _StatusPill(
        label: l10n.workflowStatusCached,
        bg: semantic.successContainer,
        fg: semantic.onSuccessContainer,
      );
    } else if (status == WorkflowNodeStatus.completed) {
      badge = _StatusPill(
        label: l10n.workflowStatusCompleted,
        bg: semantic.successContainer,
        fg: semantic.onSuccessContainer,
      );
    } else if (status == WorkflowNodeStatus.failed) {
      badge = _StatusPill(
        label: l10n.workflowStatusFailed,
        bg: scheme.errorContainer,
        fg: scheme.onErrorContainer,
      );
    }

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
          color: scheme.surfaceContainerLow,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.control - 1)),
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          children: [
            Icon(workflowNodeIcon(node.type), size: AppSize.iconMd, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                node.title.isEmpty ? workflowNodeTypeLabel(l10n, node.type) : node.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (badge != null) ...[const SizedBox(width: AppSpace.s4), badge],
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.bg, required this.fg, this.dotColor});

  final String label;
  final Color bg;
  final Color fg;
  final Color? dotColor;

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
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
        ),
      ],
    ),
  );
}

class _PortsStrip extends StatelessWidget {
  const _PortsStrip({
    required this.node,
    required this.highlightedInputPortId,
    required this.invalidInputPortId,
    required this.onOutputPortPanStart,
    required this.onOutputPortPanUpdate,
    required this.onOutputPortPanEnd,
    this.onOutputPortPanCancel,
  });

  final WorkflowNode node;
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
      padding: const EdgeInsets.only(top: 6, bottom: 2),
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
                              highlighted: highlightedInputPortId == inputs[i].id,
                              invalid: invalidInputPortId == inputs[i].id,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              workflowPortLabel(l10n, inputs[i].type),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                            child: WorkflowPortAnchor(portType: outputs[i].type),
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
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final String? modelLabel;
  final AppLocalizations l10n;
  final VoidCallback? onApprovePaused;
  final VoidCallback? onRetryNode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;

    switch (node.type) {
      case WorkflowNodeType.imageInput:
        final path = node.imagePath;
        final hasFile = path.isNotEmpty && File(path).existsSync();
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: scheme.surfaceContainerHigh),
              if (hasFile)
                Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 320,
                  errorBuilder: (_, _, _) =>
                      Center(child: Icon(Icons.broken_image_outlined, color: scheme.outline)),
                )
              else
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, color: scheme.outline),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        l10n.workflowPickImage,
                        style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              if (node.roleLabel.isNotEmpty)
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
                      node.roleLabel,
                      style: textTheme.labelSmall?.copyWith(color: AppOverlay.onImagePlate),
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
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            node.text.isEmpty ? l10n.workflowIssueMissingText : node.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: node.text.isEmpty ? scheme.outline : scheme.onSurface,
            ),
          ),
        );

      case WorkflowNodeType.imageMux:
        final paths = runState.artifact?.imagePaths ?? const [];
        final roleCount = node.muxRoleNotes.values.where((v) => v.trim().isNotEmpty).length;
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ColoredBox(
            color: scheme.surfaceContainerHigh,
            child: paths.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo_library_outlined, color: scheme.outline),
                        const SizedBox(height: AppSpace.s4),
                        Text(
                          roleCount > 0
                              ? '${l10n.workflowMuxRoleNotes}: $roleCount'
                              : l10n.workflowMuxImagesCount(0),
                          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Row(
                        children: [
                          for (final p in paths.take(3))
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.xs),
                                  child: File(p).existsSync()
                                      ? Image.file(File(p), fit: BoxFit.cover, cacheWidth: 160)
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
          ),
        );

      case WorkflowNodeType.llmPrompt:
        final liveText =
            runState.pausedPromptDraft ?? runState.artifact?.text ?? runState.streamingText;
        final isPaused = runState.status == WorkflowNodeStatus.pausedForReview;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    modelLabel ??
                        (node.modelIdFallback.isNotEmpty
                            ? node.modelIdFallback
                            : l10n.workflowIssueMissingModel),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 1),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    node.llmMode == 'agent'
                        ? l10n.workflowLlmModeAgent
                        : l10n.workflowLlmModeDirect,
                    style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(AppSpace.s6),
                decoration: BoxDecoration(
                  color: isPaused ? semantic.warningContainer : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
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
                  ),
                ),
              ),
            ),
            if (isPaused && onApprovePaused != null) ...[
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                height: AppSize.compact,
                child: FilledButton(
                  onPressed: onApprovePaused,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
                    textStyle: textTheme.labelSmall,
                  ),
                  child: Text(l10n.workflowContinue, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ],
        );

      case WorkflowNodeType.imageGenerate:
        final imgPath = runState.artifact?.imagePaths.firstOrNull;
        final hasResult = imgPath != null && File(imgPath).existsSync();
        final isFailed = runState.status == WorkflowNodeStatus.failed;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              modelLabel ??
                  (node.modelIdFallback.isNotEmpty
                      ? node.modelIdFallback
                      : l10n.workflowIssueMissingModel),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpace.s4),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: isFailed ? scheme.errorContainer : scheme.surfaceContainerHigh,
                    ),
                    if (hasResult)
                      Image.file(File(imgPath), fit: BoxFit.cover, cacheWidth: 320)
                    else if (isFailed)
                      Center(
                        child: Text(
                          runState.errorMessage ?? l10n.workflowStatusFailed,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
                        ),
                      )
                    else
                      Center(child: Icon(Icons.image_outlined, color: scheme.outline)),
                  ],
                ),
              ),
            ),
            if (isFailed && onRetryNode != null) ...[
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                height: AppSize.compact,
                child: OutlinedButton(
                  onPressed: onRetryNode,
                  child: Text(l10n.workflowRetryNode, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ],
        );

      case WorkflowNodeType.imageProcess:
        final paths = runState.artifact?.imagePaths ?? const [];
        final isFailed = runState.status == WorkflowNodeStatus.failed;
        final opLabel = workflowProcessOpLabel(l10n, node.processOperation);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    modelLabel ??
                        (node.modelIdFallback.isNotEmpty
                            ? node.modelIdFallback
                            : l10n.workflowIssueMissingModel),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: AppSpace.s4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 1),
                  decoration: BoxDecoration(
                    color: scheme.accentTint,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    '$opLabel · ${node.processImageSize}',
                    style: textTheme.labelSmall?.copyWith(color: scheme.onAccentTint),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: ColoredBox(
                  color: isFailed ? scheme.errorContainer : scheme.surfaceContainerHigh,
                  child: paths.isNotEmpty
                      ? Row(
                          children: [
                            for (final p in paths.take(2))
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(AppRadius.xs),
                                    child: File(p).existsSync()
                                        ? Image.file(File(p), fit: BoxFit.cover, cacheWidth: 220)
                                        : Icon(Icons.broken_image_outlined, color: scheme.outline),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : isFailed
                      ? Center(
                          child: Text(
                            runState.errorMessage ?? l10n.workflowStatusFailed,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
                          ),
                        )
                      : Center(child: Icon(Icons.layers_outlined, color: scheme.outline)),
                ),
              ),
            ),
            if (isFailed && onRetryNode != null) ...[
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                height: AppSize.compact,
                child: OutlinedButton(
                  onPressed: onRetryNode,
                  child: Text(l10n.workflowRetryNode, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ],
        );

      case WorkflowNodeType.outputPreview:
        final paths = runState.artifact?.imagePaths ?? const [];
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ColoredBox(
            color: scheme.surfaceContainerHigh,
            child: paths.isEmpty
                ? Center(child: Icon(Icons.view_quilt_outlined, color: scheme.outline))
                : Row(
                    children: [
                      for (final p in paths.take(2))
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                              child: File(p).existsSync()
                                  ? Image.file(File(p), fit: BoxFit.cover, cacheWidth: 220)
                                  : Icon(Icons.broken_image_outlined, color: scheme.outline),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        );
    }
  }
}
