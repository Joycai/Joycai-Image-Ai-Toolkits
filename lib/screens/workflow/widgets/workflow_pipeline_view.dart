import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../nodes/workflow_node_card.dart';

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

    final waves = WorkflowValidator.validate(workflow).waves;
    final run = workflowState.activeRun;
    final bottomClearance = AppDock.clearanceOf(context) + AppSpace.s16;
    final batchRows = workflow.batchConfig.rows.length;

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s10, AppSpace.s16, bottomClearance),
      itemCount: waves.length + (onOpenBatch != null ? 1 : 0),
      itemBuilder: (context, rawIndex) {
        if (onOpenBatch != null && rawIndex == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s10),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(AppSize.touch)),
              icon: const Icon(Icons.playlist_play_rounded),
              label: Text(
                batchRows > 0 ? '${l10n.workflowBatchTab} ($batchRows)' : l10n.workflowBatchTab,
              ),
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
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s6),
                child: Text(
                  l10n.workflowWaveLabel(waveIndex + 1),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: AppType.trackedLabelSpacing,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              for (final nodeId in wave) ...[
                if (workflow.nodeById(nodeId) case final node?)
                  _PipelineNodeCard(
                    node: node,
                    runState: run?.stateOf(nodeId) ?? WorkflowNodeRunState(nodeId: nodeId),
                    workflowState: workflowState,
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
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final WorkflowState workflowState;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    final isPaused = runState.status == WorkflowNodeStatus.pausedForReview;
    final isFailed = runState.status == WorkflowNodeStatus.failed;

    final borderColor = isPaused
        ? semantic.warning
        : isFailed
        ? scheme.error
        : scheme.outlineVariant;

    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: borderColor, width: isPaused || isFailed ? 1.6 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(workflowNodeIcon(node.type), size: AppSize.iconLg, color: scheme.primary),
                  const SizedBox(width: AppSpace.s10),
                  Expanded(
                    child: Text(
                      node.title.isEmpty ? workflowNodeTypeLabel(l10n, node.type) : node.title,
                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    workflowNodeStatusLabel(l10n, runState.status),
                    style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
              if (node.type == WorkflowNodeType.imageInput) ...[
                const SizedBox(height: AppSpace.s10),
                if (node.imagePath.isNotEmpty && File(node.imagePath).existsSync())
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: SizedBox(
                      height: 120,
                      child: Image.file(File(node.imagePath), fit: BoxFit.cover, cacheWidth: 420),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSize.touch),
                    ),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(l10n.workflowPickImage),
                    onPressed: () async {
                      final capturedWorkflowId = workflowState.activeWorkflow?.id;
                      final result = await FilePicker.pickFiles(type: FileType.image);
                      final path = result.firstOrNull?.path;
                      if (path != null &&
                          path.isNotEmpty &&
                          workflowState.activeWorkflow?.id == capturedWorkflowId) {
                        workflowState.updateNodeConfig(node.id, {'imagePath': path});
                      }
                    },
                  ),
              ],
              if (node.type == WorkflowNodeType.textInput && node.text.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s6),
                Text(
                  node.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: SizedBox(
                      height: 120,
                      child: Image.file(File(outPath), fit: BoxFit.cover, cacheWidth: 420),
                    ),
                  ),
                ],
              ],
              if (isPaused) ...[
                const SizedBox(height: AppSpace.s10),
                Container(
                  padding: const EdgeInsets.all(AppSpace.s10),
                  decoration: BoxDecoration(
                    color: semantic.warningContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    runState.pausedPromptDraft ?? l10n.workflowPauseBanner,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: semantic.onWarningContainer),
                  ),
                ),
                const SizedBox(height: AppSpace.s10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSize.touch)),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(l10n.workflowContinue),
                  onPressed: () => workflowState.resumePausedNode(node.id),
                ),
              ],
              if (isFailed) ...[
                const SizedBox(height: AppSpace.s10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSize.touch),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.workflowRetryNode),
                  onPressed: () async {
                    try {
                      await workflowState.runNodeOnly(node.id);
                    } catch (error) {
                      if (context.mounted) {
                        AppSnackBar.error(context, error.toString());
                      }
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
