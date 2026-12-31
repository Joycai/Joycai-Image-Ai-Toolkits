import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/dashed_border.dart';
import '../nodes/workflow_node_card.dart';
import 'workflow_gallery_picker.dart';

/// Mobile (`<600px`) default vertical wave-by-wave Pipeline Card View.
///
/// Enforces ≥44px touch targets and clears the floating [PhoneDock] via
/// [AppDock.clearanceOf].
class WorkflowPipelineView extends StatelessWidget {
  const WorkflowPipelineView({
    super.key,
    required this.workflowState,
    required this.onSelectNode,
    this.onOpenBatch,
  });

  final WorkflowState workflowState;
  final ValueChanged<String> onSelectNode;
  final VoidCallback? onOpenBatch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final workflow = workflowState.activeWorkflow;
    if (workflow == null || workflow.nodes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s22),
          child: Text(
            l10n.workflowEmptyDesc,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }

    final rawWaves = workflowState.validation?.waves ?? WorkflowValidator.validate(workflow).waves;
    final placed = <String>{for (final w in rawWaves) ...w};
    final unplaced = [
      for (final node in workflow.nodes)
        if (!placed.contains(node.id)) node.id,
    ];
    final waves = unplaced.isEmpty ? rawWaves : [...rawWaves, unplaced];
    final skippedIds = workflowState.skippedNodeIds;
    final run = workflowState.activeRun;
    final bottomClearance = AppDock.clearanceOf(context) + AppSpace.s22;
    final batchRows = workflow.batchConfig.rows.length;

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s10, AppSpace.s16, bottomClearance),
      itemCount: waves.length + (onOpenBatch != null ? 1 : 0),
      itemBuilder: (context, rawIndex) {
        if (onOpenBatch != null && rawIndex == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s10),
            child: AppButton(
              icon: Icons.playlist_play_rounded,
              label: batchRows > 0
                  ? '${l10n.workflowBatchTab} ($batchRows)'
                  : l10n.workflowBatchTab,
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              minimumHeight: AppSize.touch,
              onPressed: onOpenBatch,
            ),
          );
        }
        final waveIndex = onOpenBatch != null ? rawIndex - 1 : rawIndex;
        final wave = waves[waveIndex];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSectionLabel(
                l10n.workflowWaveLabel(waveIndex + 1),
                padding: const EdgeInsets.only(bottom: AppSpace.s6),
              ),
              for (final nodeId in wave) ...[
                if (workflow.nodeById(nodeId) case final node?)
                  _PipelineNodeCard(
                    node: node,
                    runState: run?.stateOf(nodeId) ?? WorkflowNodeRunState(nodeId: nodeId),
                    workflowState: workflowState,
                    downstreamSkipped: node.enabled && skippedIds.contains(nodeId),
                    onTap: () => onSelectNode(nodeId),
                  ),
                const SizedBox(height: AppSpace.s6),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PipelineNodeCard extends StatelessWidget {
  const _PipelineNodeCard({
    required this.node,
    required this.runState,
    required this.workflowState,
    required this.onTap,
    this.downstreamSkipped = false,
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final WorkflowState workflowState;
  final VoidCallback onTap;
  final bool downstreamSkipped;

  Future<void> _pickFromGallery(BuildContext context) async {
    final capturedWorkflowId = workflowState.activeWorkflow?.id;
    final picked = await showWorkflowGalleryImagePicker(
      context,
      initialPath: node.imagePath.isEmpty ? null : node.imagePath,
    );
    if (picked != null &&
        picked.isNotEmpty &&
        context.mounted &&
        workflowState.activeWorkflow?.id == capturedWorkflowId) {
      workflowState.updateNodeConfig(node.id, {'imagePath': picked});
    }
  }

  bool get _inactive => !node.enabled || downstreamSkipped;
  bool get _paused => !_inactive && runState.status == WorkflowNodeStatus.pausedForReview;
  bool get _failed => !_inactive && runState.status == WorkflowNodeStatus.failed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final borderColor = _paused
        ? semantic.warning
        : _failed
        ? scheme.error
        : scheme.outlineVariant;

    return Material(
      color: _inactive ? scheme.surfaceContainerLow : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: borderColor, width: _paused || _failed ? 1.6 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              if (node.type == WorkflowNodeType.imageInput ||
                  node.type == WorkflowNodeType.textInput ||
                  node.type == WorkflowNodeType.promptMerge ||
                  node.type == WorkflowNodeType.imageMux ||
                  node.type == WorkflowNodeType.imageProcess ||
                  _paused ||
                  _failed)
                ExcludeFocus(
                  excluding: _inactive,
                  child: IgnorePointer(
                    ignoring: _inactive,
                    child: Opacity(opacity: _inactive ? 0.55 : 1.0, child: _details(context)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final roleColors = workflowNodeRoleColors(context, node.type);
    final statusPill = WorkflowStatusPill.forNodeStatus(
      context,
      status: runState.status,
      dirty: workflowState.dirtyNodeIds.contains(node.id),
      succeeded: runState.succeeded,
      nodeEnabled: node.enabled,
      downstreamSkipped: downstreamSkipped,
    );
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _inactive ? scheme.surfaceContainerHighest : roleColors.bg,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(
            workflowNodeIcon(node.type),
            size: AppSize.iconMd,
            color: _inactive ? scheme.onSurfaceVariant : roleColors.fg,
          ),
        ),
        const SizedBox(width: AppSpace.s10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                node.title.isEmpty ? workflowNodeTypeLabel(l10n, node.type) : node.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _inactive ? scheme.onSurfaceVariant : scheme.onSurface,
                ),
              ),
              if (node.title.isNotEmpty)
                Text(
                  workflowNodeTypeLabel(l10n, node.type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        if (statusPill != null) ...[const SizedBox(width: AppSpace.s6), statusPill],
        const SizedBox(width: AppSpace.s4),
        _toggle(scheme, l10n),
      ],
    );
  }

  Widget _toggle(ColorScheme scheme, AppLocalizations l10n) => Semantics(
    toggled: node.enabled,
    child: Material(
      color: node.enabled ? Colors.transparent : scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: node.enabled ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
      ),
      child: IconButton(
        icon: Icon(
          Icons.power_settings_new_rounded,
          size: AppSize.iconMd,
          color: scheme.onSurfaceVariant,
        ),
        tooltip: node.enabled ? l10n.workflowDisableNode : l10n.workflowEnableNode,
        constraints: const BoxConstraints.tightFor(width: AppSize.touch, height: AppSize.touch),
        padding: EdgeInsets.zero,
        onPressed: () => workflowState.setNodeEnabled(node.id, !node.enabled),
      ),
    ),
  );

  Widget _details(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (node.type == WorkflowNodeType.imageInput) ...[
          const SizedBox(height: AppSpace.s10),
          _imageInput(context),
        ],
        if (node.type == WorkflowNodeType.textInput && node.text.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s10),
          _textPreview(context, node.text, maxLines: 3),
        ],
        if (node.type == WorkflowNodeType.promptMerge) ...[
          const SizedBox(height: AppSpace.s6),
          Text(
            '${l10n.workflowPromptMergeSeparator}: ${workflowPromptMergeSeparatorLabel(l10n, node.promptMergeSeparatorMode)}',
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (runState.artifact?.text.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpace.s6),
            _textPreview(context, runState.artifact!.text, maxLines: 2),
          ],
        ],
        if (node.type == WorkflowNodeType.imageMux) ...[
          const SizedBox(height: AppSpace.s6),
          Text(
            l10n.workflowMuxImagesCount(runState.artifact?.imagePaths.length ?? 0),
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        if (node.type == WorkflowNodeType.imageProcess) ...[
          const SizedBox(height: AppSpace.s6),
          Text(
            '${workflowProcessOpLabel(l10n, node.processOperation)} · ${node.processImageSize}',
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (runState.artifact?.imagePaths.firstOrNull case final outPath?
              when File(outPath).existsSync()) ...[
            const SizedBox(height: AppSpace.s6),
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: _image(outPath, scheme),
            ),
          ],
        ],
        if (_paused) ..._reviewActions(context),
        if (_failed) ...[const SizedBox(height: AppSpace.s10), _retry(context)],
      ],
    );
  }

  Widget _textPreview(BuildContext context, String text, {required int maxLines}) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        text,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }

  Widget _image(String path, ColorScheme scheme) => Image.file(
    File(path),
    fit: BoxFit.cover,
    cacheWidth: 420,
    errorBuilder: (_, _, _) => ColoredBox(
      color: scheme.surfaceContainerHigh,
      child: Icon(Icons.broken_image_outlined, color: scheme.outline),
    ),
  );

  Widget _imageInput(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pick = _inactive ? null : () => _pickFromGallery(context);
    if (node.imagePath.isNotEmpty && File(node.imagePath).existsSync()) {
      return Container(
        height: 132,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _image(node.imagePath, scheme),
            Positioned(
              top: AppSpace.s6,
              right: AppSpace.s6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppOverlay.imagePlate,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.photo_library_outlined,
                    size: AppSize.iconMd,
                    color: AppOverlay.onImagePlate,
                  ),
                  tooltip: l10n.workflowPickFromGallery,
                  constraints: const BoxConstraints.tightFor(
                    width: AppSize.touch,
                    height: AppSize.touch,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: pick,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashedBorder(
          color: scheme.outline,
          radius: AppRadius.control,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.control),
            onTap: pick,
            child: Container(
              height: 84,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: AppSize.iconLg,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      l10n.workflowPickFromGallery,
                      style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        AppButton(
          icon: Icons.photo_library_outlined,
          label: l10n.workflowPickFromGallery,
          variant: AppButtonVariant.tonal,
          fullWidth: true,
          minimumHeight: AppSize.touch,
          onPressed: pick,
        ),
      ],
    );
  }

  List<Widget> _reviewActions(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: AppSpace.s10),
      Container(
        padding: const EdgeInsets.all(AppSpace.s10),
        decoration: BoxDecoration(
          color: semantic.warningContainer,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Text(
          workflowState.resolvedPausedPromptFor(node, runState) ?? l10n.workflowPauseBanner,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(color: semantic.onWarningContainer),
        ),
      ),
      const SizedBox(height: AppSpace.s10),
      AppButton(
        icon: Icons.check_circle_outline,
        label: l10n.workflowContinue,
        variant: AppButtonVariant.primary,
        fullWidth: true,
        minimumHeight: AppSize.touch,
        onPressed: () => workflowState.resumePausedNode(node.id),
      ),
    ];
  }

  Widget _retry(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppButton(
      icon: Icons.refresh,
      label: l10n.workflowRetryNode,
      variant: AppButtonVariant.secondary,
      fullWidth: true,
      minimumHeight: AppSize.touch,
      onPressed: workflowState.isRunActive || workflowState.isPausedForReview
          ? null
          : () async {
              try {
                await workflowState.runNodeOnly(node.id);
              } catch (error) {
                if (context.mounted) {
                  AppSnackBar.error(context, error.toString());
                }
              }
            },
    );
  }
}
