import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../services/media/image_metadata_service.dart';
import '../../../widgets/media/media_preview_dialog.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../../widgets/ui/dashed_border.dart';
import '../nodes/workflow_node_card.dart';
import '../widgets/workflow_gallery_picker.dart';
import 'workflow_inspector_fields.dart';

List<Widget> buildImageInputInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;
  Future<void> pickImageFromGallery() async {
    final capturedWorkflowId = inspection.workflow.id;
    final picked = await showWorkflowGalleryImagePicker(
      context,
      initialPath: node.imagePath.isEmpty ? null : node.imagePath,
    );
    if (picked != null &&
        picked.isNotEmpty &&
        context.mounted &&
        inspection.workflowState.activeWorkflow?.id == capturedWorkflowId) {
      inspection.workflowState.updateNodeConfig(node.id, {'imagePath': picked});
    }
  }

  Future<void> pickImageFromFiles() async {
    final capturedWorkflowId = inspection.workflow.id;
    try {
      final result = await FilePicker.pickFile(type: FileType.image);
      final path = result?.path;
      if (path != null &&
          path.isNotEmpty &&
          context.mounted &&
          inspection.workflowState.activeWorkflow?.id == capturedWorkflowId &&
          inspection.workflowState.activeWorkflow?.nodeById(node.id) != null) {
        inspection.workflowState.updateNodeConfig(node.id, {'imagePath': path});
      }
    } catch (error) {
      if (!context.mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  final hasFile = node.imagePath.isNotEmpty && File(node.imagePath).existsSync();
  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          if (hasFile) ...[
            _ImageInputPreview(
              path: node.imagePath,
              onPreview: () {
                final img = AppImage.fromFile(File(node.imagePath));
                showMediaPreview(context, galleryImages: [img], initialIndex: 0);
              },
              onClear: () => inspection.workflowState.updateNodeConfig(node.id, {'imagePath': ''}),
            ),
          ] else
            DashedBorder(
              color: scheme.outline,
              radius: AppRadius.control,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  onTap: pickImageFromGallery,
                  child: Container(
                    height: 120,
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
                            size: 24,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: AppSpace.s6),
                          Text(
                            l10n.workflowPickFromGallery,
                            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpace.s10),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  icon: Icons.photo_library_outlined,
                  label: l10n.workflowPickFromGallery,
                  variant: AppButtonVariant.tonal,
                  size: AppButtonSize.normal,
                  onPressed: pickImageFromGallery,
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              AppButton(
                icon: Icons.folder_open_outlined,
                label: l10n.workflowPickFromFiles,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.normal,
                onPressed: pickImageFromFiles,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppSpace.s10),
          AppLabelledField(
            size: AppFieldSize.regular,
            label: l10n.workflowRoleLabel,
            child: AppTextField(
              controller: inspection.fields[InspectorField.role],
              hint: '${l10n.workflowRoleCharacter} / ${l10n.workflowRoleCostume}',
              onChanged: (v) =>
                  inspection.workflowState.updateNodeConfig(node.id, {'roleLabel': v}),
            ),
          ),
        ],
      ),
    ),
  ];
}

List<Widget> buildTextInputInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;

  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          AppLabelledField(
            size: AppFieldSize.regular,
            label: l10n.workflowInstruction,
            child: AppTextField(
              controller: inspection.fields[InspectorField.text],
              hint: l10n.workflowIssueMissingText,
              maxLines: 6,
              minLines: 4,
              onChanged: (v) => inspection.workflowState.updateNodeConfig(node.id, {'text': v}),
            ),
          ),
        ],
      ),
    ),
  ];
}

List<Widget> buildPromptMergeInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;
  final runState = inspection.workflowState.activeRun?.stateOf(node.id);

  final hasEdgeA = inspection.workflow.incomingEdges(node.id, portId: 'promptA').isNotEmpty;
  final hasEdgeB = inspection.workflow.incomingEdges(node.id, portId: 'promptB').isNotEmpty;
  final isDirty = inspection.workflowState.dirtyNodeIds.contains(node.id);
  final inlineMerged = (!hasEdgeA && !hasEdgeB)
      ? WorkflowNode.mergePromptTexts(
          node.inlinePromptA,
          node.inlinePromptB,
          node.promptMergeResolvedSeparator,
        )
      : '';
  final artifactText = runState?.artifact?.text ?? '';
  final mergedOutput = (!hasEdgeA && !hasEdgeB && (isDirty || artifactText.isEmpty))
      ? inlineMerged
      : (artifactText.isNotEmpty ? artifactText : inlineMerged);
  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          AppLabelledField(
            size: AppFieldSize.regular,
            label: l10n.workflowPromptMergeSeparator,
            child: AppDropdown<WorkflowPromptMergeSeparator>(
              size: AppFieldSize.regular,
              value: node.promptMergeSeparatorMode,
              items: [
                for (final mode in WorkflowPromptMergeSeparator.values)
                  AppDropdownItem(
                    value: mode,
                    label: workflowPromptMergeSeparatorLabel(l10n, mode),
                  ),
              ],
              onChanged: (mode) {
                if (mode == null) return;
                inspection.workflowState.updateNodeConfig(node.id, {'separatorMode': mode.name});
              },
            ),
          ),
          if (node.promptMergeSeparatorMode == WorkflowPromptMergeSeparator.custom) ...[
            const SizedBox(height: AppSpace.s10),
            AppLabelledField(
              size: AppFieldSize.regular,
              label: l10n.workflowPromptMergeCustomSepLabel,
              child: AppTextField(
                controller: inspection.fields[InspectorField.customSep],
                hint: l10n.workflowPromptMergeCustomSepHint,
                onChanged: (v) =>
                    inspection.workflowState.updateNodeConfig(node.id, {'customSeparator': v}),
              ),
            ),
          ],
          if (!hasEdgeA) ...[
            const SizedBox(height: AppSpace.s10),
            AppLabelledField(
              size: AppFieldSize.regular,
              label: l10n.workflowPromptMergeFallbackA,
              child: AppTextField(
                controller: inspection.fields[InspectorField.inlinePromptA],
                maxLines: 4,
                minLines: 2,
                onChanged: (v) =>
                    inspection.workflowState.updateNodeConfig(node.id, {'inlinePromptA': v}),
              ),
            ),
          ],
          if (!hasEdgeB) ...[
            const SizedBox(height: AppSpace.s10),
            AppLabelledField(
              size: AppFieldSize.regular,
              label: l10n.workflowPromptMergeFallbackB,
              child: AppTextField(
                controller: inspection.fields[InspectorField.inlinePromptB],
                maxLines: 4,
                minLines: 2,
                onChanged: (v) =>
                    inspection.workflowState.updateNodeConfig(node.id, {'inlinePromptB': v}),
              ),
            ),
          ],
        ],
      ),
    ),
    if (mergedOutput.isNotEmpty) ...[
      const SizedBox(height: AppSpace.s10),
      WorkflowInspectorCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionLabel(l10n.workflowPromptMergePreview, padding: EdgeInsets.zero),
            const SizedBox(height: AppSpace.s6),
            Container(
              padding: const EdgeInsets.all(AppSpace.s10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: SelectableText(
                mergedOutput,
                style: textTheme.bodySmall?.copyWith(color: scheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    ],
  ];
}

List<Widget> buildImageMuxInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;

  final incoming = inspection.workflow.incomingEdges(node.id, portId: 'images');
  final roleNotes = node.muxRoleNotes;
  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowMuxRoleNotes, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          if (incoming.isEmpty)
            Text(
              l10n.workflowMuxEmptyHint,
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            )
          else
            for (var i = 0; i < incoming.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpace.s6),
              _MuxRoleRow(
                key: ValueKey('mux_role_${incoming[i].id}'),
                index: i,
                total: incoming.length,
                sourceTitle: () {
                  final srcNode = inspection.workflow.nodeById(incoming[i].sourceNodeId);
                  if (srcNode == null) return incoming[i].sourceNodeId;
                  return srcNode.title.isEmpty
                      ? workflowNodeTypeLabel(l10n, srcNode.type)
                      : srcNode.title;
                }(),
                note: roleNotes[incoming[i].id] ?? '',
                hint: l10n.workflowMuxRoleNoteHint,
                onMoveUp: i == 0
                    ? null
                    : () =>
                          inspection.workflowState.reorderIncomingEdge(node.id, 'images', i, i - 1),
                onMoveDown: i == incoming.length - 1
                    ? null
                    : () =>
                          inspection.workflowState.reorderIncomingEdge(node.id, 'images', i, i + 1),
                onChanged: (v) => inspection.workflowState.updateNodeConfig(node.id, {
                  'roleNotes': {...roleNotes, incoming[i].id: v},
                }),
              ),
            ],
        ],
      ),
    ),
  ];
}

class _ImageInputPreview extends StatefulWidget {
  const _ImageInputPreview({required this.path, required this.onPreview, required this.onClear});

  final String path;
  final VoidCallback onPreview;
  final VoidCallback onClear;

  @override
  State<_ImageInputPreview> createState() => _ImageInputPreviewState();
}

class _ImageInputPreviewState extends State<_ImageInputPreview> {
  String _meta = '';

  @override
  void initState() {
    super.initState();
    _meta = ImageMetadataService().peek(widget.path)?.displayString ?? '';
    if (_meta.isEmpty) _load();
  }

  @override
  void didUpdateWidget(_ImageInputPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      final known = ImageMetadataService().peek(widget.path);
      _meta = known?.displayString ?? '';
      if (known == null) _load();
    }
  }

  Future<void> _load() async {
    final path = widget.path;
    final info = await ImageMetadataService().getMetadata(path);
    if (info != null && mounted && widget.path == path) {
      setState(() => _meta = info.displayString);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fileName = p.basename(widget.path);
    final folderName = p.basename(p.dirname(widget.path));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: scheme.surfaceContainerHigh),
                Image.file(
                  File(widget.path),
                  fit: BoxFit.cover,
                  cacheWidth: 520,
                  errorBuilder: (_, _, _) =>
                      Center(child: Icon(Icons.broken_image_outlined, color: scheme.outline)),
                ),
                Positioned(
                  top: AppSpace.s6,
                  right: AppSpace.s6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppOverlay.imagePlate,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.fullscreen,
                            size: AppSize.iconMd,
                            color: AppOverlay.onImagePlate,
                          ),
                          tooltip: l10n.preview,
                          constraints: BoxConstraints.tightFor(
                            width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                            height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: widget.onPreview,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: AppSize.iconMd,
                            color: AppOverlay.onImagePlate,
                          ),
                          tooltip: l10n.workflowClearImage,
                          constraints: BoxConstraints.tightFor(
                            width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                            height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: widget.onClear,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Tooltip(
          message: widget.path,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (folderName.isNotEmpty) ...[
                const SizedBox(width: AppSpace.s6),
                Flexible(
                  flex: 2,
                  child: Text(
                    folderName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_meta.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            _meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _MuxRoleRow extends StatefulWidget {
  const _MuxRoleRow({
    super.key,
    required this.index,
    required this.total,
    required this.sourceTitle,
    required this.note,
    required this.hint,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onChanged,
  });

  final int index;
  final int total;
  final String sourceTitle;
  final String note;
  final String hint;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final ValueChanged<String> onChanged;

  @override
  State<_MuxRoleRow> createState() => _MuxRoleRowState();
}

class _MuxRoleRowState extends State<_MuxRoleRow> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.note);
  }

  @override
  void didUpdateWidget(_MuxRoleRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncWorkflowField(_ctrl, widget.note);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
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
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Text(
                  '${widget.index + 1}',
                  style: textTheme.labelSmall?.mono.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    height: 1,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: Text(
                  widget.sourceTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              if (widget.total > 1) ...[
                IconButton(
                  icon: const Icon(Icons.arrow_upward, size: AppSize.iconSm),
                  tooltip: l10n.moveUp,
                  visualDensity: VisualDensity.compact,
                  constraints: BoxConstraints.tightFor(
                    width: Responsive.isMobile(context) ? AppSize.touch : 24,
                    height: Responsive.isMobile(context) ? AppSize.touch : 24,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: widget.onMoveUp,
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_downward, size: AppSize.iconSm),
                  tooltip: l10n.moveDown,
                  visualDensity: VisualDensity.compact,
                  constraints: BoxConstraints.tightFor(
                    width: Responsive.isMobile(context) ? AppSize.touch : 24,
                    height: Responsive.isMobile(context) ? AppSize.touch : 24,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: widget.onMoveDown,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.s6),
          AppTextField(controller: _ctrl, hint: widget.hint, onChanged: widget.onChanged),
        ],
      ),
    );
  }
}
