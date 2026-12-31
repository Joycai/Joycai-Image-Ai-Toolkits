import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../models/workflow/workflow_batch.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_action_target.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../../widgets/ui/dashed_border.dart';
import '../../workbench/widgets/preview/media_preview_dialog.dart';
import '../nodes/workflow_node_card.dart';
import '../widgets/workflow_gallery_picker.dart';
import 'workflow_inspector_panel.dart';

class _BatchCard extends StatelessWidget {
  const _BatchCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: Padding(padding: const EdgeInsets.all(AppSpace.s10), child: child),
      ),
    );
  }
}

/// Opaque warm-stone batch variable list editor inside the Workflow inspector.
class WorkflowBatchPanel extends StatelessWidget {
  const WorkflowBatchPanel({super.key, required this.workflow, required this.workflowState});

  final WorkflowDocument workflow;
  final WorkflowState workflowState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    final batch = workflow.batchConfig;
    final eligibleNodes = workflow.nodes
        .where((n) => n.type == WorkflowNodeType.imageInput || n.type == WorkflowNodeType.textInput)
        .toList();
    final activeVarNodes = eligibleNodes
        .where((n) => batch.variableNodeIds.contains(n.id))
        .toList();
    final firstImageVar =
        activeVarNodes
            .where((n) => n.type == WorkflowNodeType.imageInput && n.enabled)
            .firstOrNull ??
        activeVarNodes.where((n) => n.type == WorkflowNodeType.imageInput).firstOrNull ??
        eligibleNodes
            .where((n) => n.type == WorkflowNodeType.imageInput && n.enabled)
            .firstOrNull ??
        eligibleNodes.where((n) => n.type == WorkflowNodeType.imageInput).firstOrNull;
    final activeRun = workflowState.activeRun;
    final batchRunItems = (activeRun?.isBatchRun ?? false)
        ? activeRun!.batchItems
        : const <WorkflowBatchItemRun>[];
    final hasErrors = workflowState.validation?.issues.any((i) => i.isError) ?? false;
    final enabledCount = batch.enabledRows.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BatchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSectionLabel(l10n.workflowBatchVariables, padding: EdgeInsets.zero),
              const SizedBox(height: AppSpace.s6),
              if (eligibleNodes.isEmpty)
                Text(
                  l10n.workflowBatchNoVariableNodes,
                  style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                )
              else
                Wrap(
                  spacing: AppSpace.s6,
                  runSpacing: AppSpace.s6,
                  children: [
                    for (final node in eligibleNodes)
                      _VariableChip(
                        label: node.title.isEmpty
                            ? workflowNodeTypeLabel(l10n, node.type)
                            : node.title,
                        selected: batch.variableNodeIds.contains(node.id),
                        disabled: !node.enabled,
                        disabledLabel: l10n.workflowStatusDisabled,
                        onTap: () => workflowState.toggleBatchVariableNode(node.id),
                      ),
                  ],
                ),
              const SizedBox(height: AppSpace.s10),
              Divider(height: 1, color: scheme.outlineVariant),
              AppToggleRow(
                title: l10n.workflowBatchSkipPause,
                value: batch.skipPauseForReview,
                onChanged: workflowState.setBatchSkipPauseForReview,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        _BatchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSectionLabel(l10n.workflowBatchRowsSection, padding: EdgeInsets.zero),
              const SizedBox(height: AppSpace.s6),
              Wrap(
                spacing: AppSpace.s6,
                runSpacing: AppSpace.s6,
                children: [
                  AppButton(
                    icon: Icons.add,
                    label: l10n.workflowBatchAddRow,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.compact,
                    onPressed: eligibleNodes.isEmpty ? null : workflowState.addBatchRow,
                  ),
                  if (firstImageVar != null)
                    AppButton(
                      icon: Icons.photo_library_outlined,
                      label: l10n.workflowBatchAddImages,
                      variant: AppButtonVariant.tonal,
                      size: AppButtonSize.compact,
                      onPressed: () async {
                        final capturedWorkflowId = workflow.id;
                        final paths = await showWorkflowGalleryMultiImagePicker(context);
                        if (paths != null &&
                            paths.isNotEmpty &&
                            context.mounted &&
                            workflowState.activeWorkflow?.id == capturedWorkflowId) {
                          workflowState.addBatchImageRows(firstImageVar.id, paths);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s10),
              if (batch.rows.isEmpty)
                DashedBorder(
                  color: scheme.outlineVariant,
                  radius: AppRadius.control,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpace.s16),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    child: Text(
                      l10n.workflowBatchEmptyHint,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                )
              else
                for (var i = 0; i < batch.rows.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpace.s6),
                  _BatchRowCard(
                    key: ValueKey('batch_row_${batch.rows[i].id}'),
                    row: batch.rows[i],
                    variableNodes: activeVarNodes,
                    runItem: batchRunItems.where((b) => b.rowId == batch.rows[i].id).firstOrNull,
                    workflowState: workflowState,
                    l10n: l10n,
                    scheme: scheme,
                    semantic: semantic,
                    textTheme: textTheme,
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        AppButton(
          icon: Icons.play_arrow_rounded,
          label: l10n.workflowBatchRunCount(enabledCount),
          variant: AppButtonVariant.primary,
          size: AppButtonSize.large,
          fullWidth: true,
          onPressed:
              enabledCount == 0 ||
                  hasErrors ||
                  workflowState.isRunActive ||
                  workflowState.isPausedForReview
              ? null
              : () async {
                  try {
                    await workflowState.runBatch();
                  } catch (error) {
                    if (!context.mounted) return;
                    AppSnackBar.error(context, error.toString());
                  }
                },
        ),
        if (batchRunItems.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s10),
          _BatchCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionLabel(l10n.workflowBatchResults, padding: EdgeInsets.zero),
                const SizedBox(height: AppSpace.s6),
                for (var i = 0; i < batchRunItems.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpace.s6),
                  _BatchResultRow(
                    item: batchRunItems[i],
                    l10n: l10n,
                    scheme: scheme,
                    semantic: semantic,
                    textTheme: textTheme,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _VariableChip extends StatelessWidget {
  const _VariableChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.disabled = false,
    this.disabledLabel,
  });

  final String label;
  final bool selected;
  final bool disabled;
  final String? disabledLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final displayLabel = disabled && disabledLabel != null ? '$label ($disabledLabel)' : label;
    return AppActionTarget(
      label: displayLabel,
      selected: selected,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Container(
        height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
        decoration: BoxDecoration(
          color: selected ? scheme.accentTint : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(Icons.check, size: AppSize.iconSm, color: scheme.onAccentTint),
              const SizedBox(width: AppSpace.s4),
            ],
            Flexible(
              child: Text(
                displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: selected
                      ? scheme.onAccentTint
                      : (disabled ? scheme.onSurfaceVariant : scheme.onSurface),
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchRowCard extends StatefulWidget {
  const _BatchRowCard({
    super.key,
    required this.row,
    required this.variableNodes,
    required this.runItem,
    required this.workflowState,
    required this.l10n,
    required this.scheme,
    required this.semantic,
    required this.textTheme,
  });

  final WorkflowBatchRow row;
  final List<WorkflowNode> variableNodes;
  final WorkflowBatchItemRun? runItem;
  final WorkflowState workflowState;
  final AppLocalizations l10n;
  final ColorScheme scheme;
  final AppSemanticColors semantic;
  final TextTheme textTheme;

  @override
  State<_BatchRowCard> createState() => _BatchRowCardState();
}

class _BatchRowCardState extends State<_BatchRowCard> {
  late TextEditingController _labelCtrl;

  @override
  void initState() {
    super.initState();
    _labelCtrl = TextEditingController(text: widget.row.label);
  }

  @override
  void didUpdateWidget(_BatchRowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_labelCtrl.text != widget.row.label) {
      final sel = _labelCtrl.selection;
      final offset = sel.isValid
          ? sel.baseOffset.clamp(0, widget.row.label.length)
          : widget.row.label.length;
      _labelCtrl.value = TextEditingValue(
        text: widget.row.label,
        selection: TextSelection.collapsed(offset: offset),
      );
    }
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final scheme = widget.scheme;
    final textTheme = widget.textTheme;
    final l10n = widget.l10n;

    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: Responsive.isMobile(context) ? AppSize.touch : 24,
                height: Responsive.isMobile(context) ? AppSize.touch : 24,
                child: Checkbox(
                  value: row.enabled,
                  onChanged: (v) => widget.workflowState.updateBatchRow(row.id, enabled: v ?? true),
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: AppTextField(
                  controller: _labelCtrl,
                  hint: l10n.workflowBatchRowLabel,
                  onChanged: (v) => widget.workflowState.updateBatchRow(row.id, label: v),
                ),
              ),
              const SizedBox(width: AppSpace.s4),
              IconButton(
                icon: Icon(Icons.delete_outline, size: AppSize.iconMd, color: scheme.error),
                tooltip: l10n.delete,
                visualDensity: VisualDensity.compact,
                constraints: BoxConstraints.tightFor(
                  width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                  height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                ),
                padding: EdgeInsets.zero,
                onPressed: () => widget.workflowState.removeBatchRow(row.id),
              ),
            ],
          ),
          for (final varNode in widget.variableNodes) ...[
            const SizedBox(height: AppSpace.s6),
            if (varNode.type == WorkflowNodeType.imageInput)
              _BatchImageOverrideField(
                node: varNode,
                path: row.values[varNode.id] ?? '',
                l10n: l10n,
                scheme: scheme,
                textTheme: textTheme,
                workflowState: widget.workflowState,
                onPicked: (path) =>
                    widget.workflowState.updateBatchRow(row.id, valuesPatch: {varNode.id: path}),
              )
            else
              _BatchTextOverrideField(
                key: ValueKey('batch_txt_${row.id}_${varNode.id}'),
                node: varNode,
                value: row.values[varNode.id] ?? '',
                l10n: l10n,
                onChanged: (val) =>
                    widget.workflowState.updateBatchRow(row.id, valuesPatch: {varNode.id: val}),
              ),
          ],
          if (widget.runItem != null) ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              widget.runItem!.errorMessage ?? workflowRunStatusLabel(l10n, widget.runItem!.status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: widget.runItem!.status == WorkflowRunStatus.failed
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BatchImageOverrideField extends StatelessWidget {
  const _BatchImageOverrideField({
    required this.node,
    required this.path,
    required this.l10n,
    required this.scheme,
    required this.textTheme,
    required this.workflowState,
    required this.onPicked,
  });

  final WorkflowNode node;
  final String path;
  final AppLocalizations l10n;
  final ColorScheme scheme;
  final TextTheme textTheme;
  final WorkflowState workflowState;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    final hasFile = path.isNotEmpty && File(path).existsSync();
    final nodeLabel = node.title.isEmpty ? workflowNodeTypeLabel(l10n, node.type) : node.title;
    return AppLabelledField(
      size: AppFieldSize.regular,
      label: nodeLabel,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s6),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xs),
              child: SizedBox(
                width: 32,
                height: 32,
                child: ColoredBox(
                  color: scheme.surfaceContainerHigh,
                  child: hasFile
                      ? Image.file(
                          File(path),
                          fit: BoxFit.cover,
                          cacheWidth: 80,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.broken_image_outlined,
                            size: AppSize.iconSm,
                            color: scheme.outline,
                          ),
                        )
                      : Icon(Icons.image_outlined, size: AppSize.iconSm, color: scheme.outline),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                path.isNotEmpty ? p.basename(path) : l10n.workflowBatchUseDefault,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: path.isNotEmpty
                    ? textTheme.labelSmall?.mono.copyWith(color: scheme.onSurface)
                    : textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            if (path.isNotEmpty)
              IconButton(
                icon: Icon(Icons.close, size: AppSize.iconSm, color: scheme.onSurfaceVariant),
                tooltip: l10n.workflowClearImage,
                visualDensity: VisualDensity.compact,
                constraints: BoxConstraints.tightFor(
                  width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                  height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                ),
                padding: EdgeInsets.zero,
                onPressed: () => onPicked(''),
              ),
            IconButton(
              icon: Icon(
                Icons.photo_library_outlined,
                size: AppSize.iconMd,
                color: scheme.onSurfaceVariant,
              ),
              tooltip: l10n.workflowPickFromGallery,
              visualDensity: VisualDensity.compact,
              constraints: BoxConstraints.tightFor(
                width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
              ),
              padding: EdgeInsets.zero,
              onPressed: () async {
                final capturedWorkflowId = workflowState.activeWorkflow?.id;
                final picked = await showWorkflowGalleryImagePicker(
                  context,
                  initialPath: path.isEmpty ? null : path,
                );
                if (picked != null &&
                    picked.isNotEmpty &&
                    context.mounted &&
                    workflowState.activeWorkflow?.id == capturedWorkflowId) {
                  onPicked(picked);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchTextOverrideField extends StatefulWidget {
  const _BatchTextOverrideField({
    super.key,
    required this.node,
    required this.value,
    required this.l10n,
    required this.onChanged,
  });

  final WorkflowNode node;
  final String value;
  final AppLocalizations l10n;
  final ValueChanged<String> onChanged;

  @override
  State<_BatchTextOverrideField> createState() => _BatchTextOverrideFieldState();
}

class _BatchTextOverrideFieldState extends State<_BatchTextOverrideField> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(_BatchTextOverrideField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ctrl.text != widget.value) {
      final sel = _ctrl.selection;
      final offset = sel.isValid
          ? sel.baseOffset.clamp(0, widget.value.length)
          : widget.value.length;
      _ctrl.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: offset),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppLabelledField(
    size: AppFieldSize.regular,
    label: widget.node.title.isEmpty
        ? workflowNodeTypeLabel(widget.l10n, widget.node.type)
        : widget.node.title,
    child: AppTextField(
      controller: _ctrl,
      hint: widget.l10n.workflowBatchUseDefault,
      onChanged: widget.onChanged,
    ),
  );
}

class _BatchResultRow extends StatelessWidget {
  const _BatchResultRow({
    required this.item,
    required this.l10n,
    required this.scheme,
    required this.semantic,
    required this.textTheme,
  });

  final WorkflowBatchItemRun item;
  final AppLocalizations l10n;
  final ColorScheme scheme;
  final AppSemanticColors semantic;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final isFailed = item.status == WorkflowRunStatus.failed;
    final isDone =
        item.status == WorkflowRunStatus.completed ||
        item.status == WorkflowRunStatus.partialFailed;
    final badgeBg = isFailed
        ? scheme.errorContainer
        : isDone
        ? semantic.successContainer
        : scheme.surfaceContainerHighest;
    final badgeFg = isFailed
        ? scheme.onErrorContainer
        : isDone
        ? semantic.onSuccessContainer
        : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Text(
                  isFailed
                      ? l10n.workflowBatchRowFailed
                      : workflowRunStatusLabel(l10n, item.status),
                  style: textTheme.labelSmall?.copyWith(color: badgeFg),
                ),
              ),
            ],
          ),
          if (item.errorMessage != null && item.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              item.errorMessage!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(color: scheme.error),
            ),
          ],
          if (item.outputImagePaths.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s6),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: item.outputImagePaths.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s4),
                itemBuilder: (context, idx) {
                  final imgPath = item.outputImagePaths[idx];
                  return InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () {
                      final imgs = [
                        for (final p in item.outputImagePaths) AppImage.fromFile(File(p)),
                      ];
                      showMediaPreview(context, galleryImages: imgs, initialIndex: idx);
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: File(imgPath).existsSync()
                            ? Image.file(
                                File(imgPath),
                                fit: BoxFit.cover,
                                cacheWidth: 100,
                                errorBuilder: (_, _, _) => ColoredBox(
                                  color: scheme.surfaceContainerHigh,
                                  child: Icon(Icons.broken_image_outlined, color: scheme.outline),
                                ),
                              )
                            : ColoredBox(
                                color: scheme.surfaceContainerHigh,
                                child: Icon(Icons.broken_image_outlined, color: scheme.outline),
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
