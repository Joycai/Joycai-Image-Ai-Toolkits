import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/dashed_border.dart';
import 'workflow_node_labels.dart';

class WorkflowNodeBody extends StatelessWidget {
  const WorkflowNodeBody({
    super.key,
    required this.node,
    required this.runState,
    required this.modelLabel,
    required this.l10n,
    this.isInactive = false,
    this.dirty = false,
    this.connectedInputPortIds = const {},
    this.onApprovePaused,
    this.onRetryNode,
    this.onPickImage,
    this.pausedReviewDraft,
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final String? modelLabel;
  final AppLocalizations l10n;
  final bool isInactive;
  final bool dirty;
  final Set<String> connectedInputPortIds;
  final VoidCallback? onApprovePaused;
  final VoidCallback? onRetryNode;
  final VoidCallback? onPickImage;
  final String? pausedReviewDraft;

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
  Widget build(BuildContext context) => switch (node.type) {
    WorkflowNodeType.imageInput => _imageInput(context),
    WorkflowNodeType.textInput => _textInput(context),
    WorkflowNodeType.promptMerge => _promptMerge(context),
    WorkflowNodeType.imageMux => _imageMux(context),
    WorkflowNodeType.llmPrompt => _llmPrompt(context),
    WorkflowNodeType.imageGenerate => _imageGenerate(context),
    WorkflowNodeType.imageProcess => _imageProcess(context),
    WorkflowNodeType.outputPreview => _outputPreview(context),
  };

  Widget _imageInput(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
  }

  Widget _textInput(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
  }

  Widget _promptMerge(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final sepMode = node.promptMergeSeparatorMode;
    final baseSepLabel = workflowPromptMergeSeparatorLabel(l10n, sepMode);
    final sepLabel = sepMode == WorkflowPromptMergeSeparator.custom
        ? (node.promptMergeCustomSeparator.isNotEmpty
              ? '$baseSepLabel: "${node.promptMergeCustomSeparator}"'
              : '$baseSepLabel: ""')
        : baseSepLabel;
    final hasA = connectedInputPortIds.contains('promptA');
    final hasB = connectedInputPortIds.contains('promptB');
    final fallbackPreview = WorkflowNode.mergePromptTexts(
      hasA ? '' : node.inlinePromptA,
      hasB ? '' : node.inlinePromptB,
      node.promptMergeResolvedSeparator,
    );
    final artifactText = runState.artifact?.text ?? '';
    final previewText = (!hasA && !hasB && (dirty || artifactText.isEmpty))
        ? fallbackPreview
        : (artifactText.isNotEmpty ? artifactText : fallbackPreview);
    final emptyHint = (hasA || hasB) ? l10n.workflowStatusIdle : l10n.workflowPromptMergeHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Text(
              sepLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Text(
              previewText.isEmpty ? emptyHint : previewText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: previewText.isEmpty ? scheme.onSurfaceVariant : scheme.onSurface,
                height: AppType.tightHeight,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _imageMux(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
  }

  Widget _llmPrompt(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;

    final liveText =
        pausedReviewDraft ??
        runState.pausedPromptDraft ??
        runState.artifact?.text ??
        runState.streamingText;
    final isPaused = !isInactive && runState.status == WorkflowNodeStatus.pausedForReview;
    final modelText =
        modelLabel ??
        (node.modelIdFallback.isNotEmpty ? node.modelIdFallback : l10n.workflowIssueMissingModel);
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
                color: isPaused ? semantic.warning.withValues(alpha: 0.45) : scheme.outlineVariant,
              ),
            ),
            child: Text(
              liveText.isNotEmpty
                  ? liveText
                  : (node.pauseForReview ? l10n.workflowPauseForReview : l10n.workflowStatusIdle),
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
  }

  Widget _imageGenerate(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final imgPath = runState.artifact?.imagePaths.firstOrNull;
    final hasResult = imgPath != null && File(imgPath).existsSync();
    final isFailed = !isInactive && runState.status == WorkflowNodeStatus.failed;
    final modelText =
        modelLabel ??
        (node.modelIdFallback.isNotEmpty ? node.modelIdFallback : l10n.workflowIssueMissingModel);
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
              : _emptyFrame(context, icon: Icons.image_outlined, label: l10n.workflowStatusIdle),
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
  }

  Widget _imageProcess(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final paths = runState.artifact?.imagePaths ?? const [];
    final isFailed = !isInactive && runState.status == WorkflowNodeStatus.failed;
    final opLabel = workflowProcessOpLabel(l10n, node.processOperation);
    final modelText =
        modelLabel ??
        (node.modelIdFallback.isNotEmpty ? node.modelIdFallback : l10n.workflowIssueMissingModel);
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
                                      errorBuilder: (_, _, _) =>
                                          Icon(Icons.broken_image_outlined, color: scheme.outline),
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
  }

  Widget _outputPreview(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final paths = runState.artifact?.imagePaths ?? const [];
    if (paths.isEmpty) {
      return _emptyFrame(context, icon: Icons.view_quilt_outlined, label: l10n.workflowStatusIdle);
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
