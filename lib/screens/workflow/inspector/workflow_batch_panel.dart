import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../models/workflow/workflow_batch.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_switch.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../workbench/widgets/preview/media_preview_dialog.dart';
import 'workflow_inspector_panel.dart';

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
        activeVarNodes.where((n) => n.type == WorkflowNodeType.imageInput).firstOrNull ??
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
                FilterChip(
                  label: Text(node.title.isEmpty ? node.id : node.title),
                  selected: batch.variableNodeIds.contains(node.id),
                  onSelected: (_) => workflowState.toggleBatchVariableNode(node.id),
                ),
            ],
          ),
        const SizedBox(height: AppSpace.s10),
        Row(
          children: [
            Expanded(child: Text(l10n.workflowBatchSkipPause, style: textTheme.bodySmall)),
            AppSwitch(
              value: batch.skipPauseForReview,
              onChanged: workflowState.setBatchSkipPauseForReview,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s10),
        Wrap(
          spacing: AppSpace.s6,
          runSpacing: AppSpace.s6,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.add, size: AppSize.iconSm),
              label: Text(l10n.workflowBatchAddRow),
              onPressed: eligibleNodes.isEmpty ? null : workflowState.addBatchRow,
            ),
            if (firstImageVar != null)
              OutlinedButton.icon(
                icon: const Icon(Icons.add_photo_alternate_outlined, size: AppSize.iconSm),
                label: Text(l10n.workflowBatchAddImages),
                onPressed: () async {
                  final capturedWorkflowId = workflow.id;
                  final files = await FilePicker.pickFiles(type: FileType.image);
                  final paths = [
                    for (final file in files)
                      if (file.path != null && file.path!.isNotEmpty) file.path!,
                  ];
                  if (paths.isNotEmpty && workflowState.activeWorkflow?.id == capturedWorkflowId) {
                    workflowState.addBatchImageRows(firstImageVar.id, paths);
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s10),
        if (batch.rows.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpace.s10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Text(
              l10n.workflowBatchEmptyHint,
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          )
        else
          for (final row in batch.rows) ...[
            _BatchRowCard(
              key: ValueKey('batch_row_${row.id}'),
              row: row,
              variableNodes: activeVarNodes,
              runItem: batchRunItems.where((b) => b.rowId == row.id).firstOrNull,
              workflowState: workflowState,
              l10n: l10n,
              scheme: scheme,
              semantic: semantic,
              textTheme: textTheme,
            ),
            const SizedBox(height: AppSpace.s6),
          ],
        const SizedBox(height: AppSpace.s10),
        FilledButton.icon(
          icon: const Icon(Icons.play_arrow_rounded, size: AppSize.iconMd),
          label: Text(l10n.workflowBatchRunCount(enabledCount)),
          onPressed: enabledCount == 0 || hasErrors || workflowState.isRunActive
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
          const SizedBox(height: AppSpace.s16),
          AppSectionLabel(l10n.workflowBatchResults, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          for (final item in batchRunItems) ...[
            _BatchResultRow(
              item: item,
              l10n: l10n,
              scheme: scheme,
              semantic: semantic,
              textTheme: textTheme,
            ),
            const SizedBox(height: AppSpace.s6),
          ],
        ],
      ],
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
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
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
              IconButton(
                icon: Icon(Icons.delete_outline, size: AppSize.iconMd, color: scheme.error),
                tooltip: l10n.delete,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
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
                onPicked: (path) {
                  if (widget.workflowState.activeWorkflow?.id ==
                      widget.workflowState.workflows
                          .cast<WorkflowDocument?>()
                          .firstWhere(
                            (w) => w?.batchConfig.rows.any((r) => r.id == row.id) ?? false,
                            orElse: () => null,
                          )
                          ?.id) {
                    widget.workflowState.updateBatchRow(row.id, valuesPatch: {varNode.id: path});
                  }
                },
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
    required this.onPicked,
  });

  final WorkflowNode node;
  final String path;
  final AppLocalizations l10n;
  final ColorScheme scheme;
  final TextTheme textTheme;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    final hasFile = path.isNotEmpty && File(path).existsSync();
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xs),
          child: SizedBox(
            width: 32,
            height: 32,
            child: ColoredBox(
              color: scheme.surfaceContainerHighest,
              child: hasFile
                  ? Image.file(File(path), fit: BoxFit.cover, cacheWidth: 80)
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
            style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        TextButton(
          onPressed: () async {
            final result = await FilePicker.pickFiles(type: FileType.image);
            final picked = result.firstOrNull?.path;
            if (picked != null && picked.isNotEmpty) onPicked(picked);
          },
          child: Text(l10n.workflowPickImage),
        ),
      ],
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
  Widget build(BuildContext context) => AppTextField(
    controller: _ctrl,
    label: widget.node.title,
    hint: widget.l10n.workflowBatchUseDefault,
    onChanged: widget.onChanged,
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
      padding: const EdgeInsets.all(AppSpace.s6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.sm),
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
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    onTap: () {
                      final imgs = [
                        for (final p in item.outputImagePaths) AppImage.fromFile(File(p)),
                      ];
                      showMediaPreview(context, galleryImages: imgs, initialIndex: idx);
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: File(imgPath).existsSync()
                            ? Image.file(File(imgPath), fit: BoxFit.cover, cacheWidth: 100)
                            : Icon(Icons.broken_image_outlined, color: scheme.outline),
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
