import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/file_utils.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/media/image_metadata_service.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/app_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/shell/app_destinations.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../../widgets/ui/dashed_border.dart';
import '../../../widgets/ui/scroll_edge_fade.dart';
import '../../workbench/widgets/generation_params/generation_param_panel.dart';
import '../../workbench/widgets/layers/layer_canvas_page.dart';
import '../../workbench/widgets/preview/media_preview_dialog.dart';
import '../nodes/workflow_node_card.dart';
import '../widgets/workflow_gallery_picker.dart';
import 'workflow_batch_panel.dart';
import 'workflow_port_binding_section.dart';

/// Localized label for a [WorkflowRunStatus] value.
String workflowRunStatusLabel(AppLocalizations l10n, WorkflowRunStatus status) => switch (status) {
  WorkflowRunStatus.pending => l10n.workflowStatusQueued,
  WorkflowRunStatus.running => l10n.workflowStatusRunning,
  WorkflowRunStatus.pausedForReview => l10n.workflowStatusPausedForReview,
  WorkflowRunStatus.completed => l10n.workflowStatusCompleted,
  WorkflowRunStatus.partialFailed => l10n.workflowRunStatusPartialFailed,
  WorkflowRunStatus.failed => l10n.workflowStatusFailed,
  WorkflowRunStatus.cancelled => l10n.workflowStatusCancelled,
};

void _syncController(TextEditingController ctrl, String nextText) {
  if (ctrl.text == nextText) return;
  final sel = ctrl.selection;
  final offset = sel.isValid ? sel.baseOffset.clamp(0, nextText.length) : nextText.length;
  ctrl.value = TextEditingValue(
    text: nextText,
    selection: TextSelection.collapsed(offset: offset),
  );
}

/// Surface-on-column card matching `WorkbenchConfigPanel`'s right column cards.
class _InspectorCard extends StatelessWidget {
  const _InspectorCard({required this.child});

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

/// Warm-stone right-hand inspector for either the selected node or the workflow overview.
///
/// Uses Joycai's two-tier column hierarchy: `surfaceContainerLow` column ground
/// hosting opaque `AppRadius.lg` `surface` hairline cards.
class WorkflowInspectorPanel extends StatelessWidget {
  const WorkflowInspectorPanel({
    super.key,
    required this.workflowState,
    required this.onFocusNode,
    required this.onExportJson,
    required this.onImportJson,
    this.overviewTab = 0,
    this.onOverviewTabChanged,
    this.onClose,
  });

  final WorkflowState workflowState;
  final void Function(WorkflowNode node) onFocusNode;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;
  final int overviewTab;
  final ValueChanged<int>? onOverviewTabChanged;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final workflow = workflowState.activeWorkflow;
    final selectedNode = workflowState.selectedNode;

    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: workflow == null
          ? const SizedBox.shrink()
          : selectedNode != null
          ? _NodeInspector(
              key: ValueKey('inspector_${workflow.id}_${selectedNode.id}'),
              workflow: workflow,
              node: selectedNode,
              workflowState: workflowState,
              onClose: onClose,
            )
          : _WorkflowOverviewInspector(
              workflow: workflow,
              workflowState: workflowState,
              onFocusNode: onFocusNode,
              onExportJson: onExportJson,
              onImportJson: onImportJson,
              overviewTab: overviewTab,
              onOverviewTabChanged: onOverviewTabChanged,
            ),
    );
  }
}

class _NodeInspector extends StatefulWidget {
  const _NodeInspector({
    super.key,
    required this.workflow,
    required this.node,
    required this.workflowState,
    this.onClose,
  });

  final WorkflowDocument workflow;
  final WorkflowNode node;
  final WorkflowState workflowState;
  final VoidCallback? onClose;

  @override
  State<_NodeInspector> createState() => _NodeInspectorState();
}

class _NodeInspectorState extends State<_NodeInspector> {
  late TextEditingController _titleCtrl;
  late TextEditingController _textCtrl;
  late TextEditingController _systemPromptCtrl;
  late TextEditingController _roleCtrl;
  late TextEditingController _aliasCtrl;
  late TextEditingController _reviewDraftCtrl;
  late TextEditingController _processSubjectCtrl;
  late TextEditingController _processSubjectsCtrl;
  late TextEditingController _processCorrectionCtrl;
  late TextEditingController _customSepCtrl;
  late TextEditingController _inlinePromptACtrl;
  late TextEditingController _inlinePromptBCtrl;
  String? _lastSyncedDraft;
  String? _lastSyncedRunKey;

  String _runKeyFor(WorkflowNodeRunState? runState) {
    final run = widget.workflowState.activeRun;
    return '${run?.runId ?? ''}:${runState?.attempt ?? 0}:${runState?.status.name ?? ''}';
  }

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.node.title);
    _textCtrl = TextEditingController(text: widget.node.text);
    _systemPromptCtrl = TextEditingController(text: widget.node.systemPrompt);
    _roleCtrl = TextEditingController(text: widget.node.roleLabel);
    _aliasCtrl = TextEditingController(text: widget.node.alias);
    _processSubjectCtrl = TextEditingController(text: widget.node.processSubject);
    _processSubjectsCtrl = TextEditingController(text: widget.node.processSubjects.join('\n'));
    _processCorrectionCtrl = TextEditingController(text: widget.node.processCorrection);
    _customSepCtrl = TextEditingController(text: widget.node.promptMergeCustomSeparator);
    _inlinePromptACtrl = TextEditingController(text: widget.node.inlinePromptA);
    _inlinePromptBCtrl = TextEditingController(text: widget.node.inlinePromptB);
    final runState = widget.workflowState.activeRun?.stateOf(widget.node.id);
    final initialDraft = _resolveReviewDraft(widget.node, runState);
    _lastSyncedRunKey = _runKeyFor(runState);
    _lastSyncedDraft = initialDraft;
    _reviewDraftCtrl = TextEditingController(text: initialDraft);
  }

  String _resolveReviewDraft(WorkflowNode node, WorkflowNodeRunState? runState) {
    final isInactive = !node.enabled || widget.workflowState.skippedNodeIds.contains(node.id);
    final isPaused = !isInactive && runState?.status == WorkflowNodeStatus.pausedForReview;
    if (node.lockOverride && node.config.containsKey('manualPromptOverride')) {
      return node.manualPromptOverride;
    }
    if (isPaused) {
      final inFlight = widget.workflowState.pausedReviewDraftFor(node.id);
      if (inFlight != null) return inFlight;
      return runState?.pausedPromptDraft ?? '';
    }
    return runState?.artifact?.text ?? '';
  }

  @override
  void didUpdateWidget(_NodeInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncController(_titleCtrl, widget.node.title);
    _syncController(_textCtrl, widget.node.text);
    _syncController(_systemPromptCtrl, widget.node.systemPrompt);
    _syncController(_roleCtrl, widget.node.roleLabel);
    _syncController(_aliasCtrl, widget.node.alias);
    _syncController(_processSubjectCtrl, widget.node.processSubject);
    final currentParsedSubjects = WorkflowValidator.parseProcessSubjects(
      const [],
      _processSubjectsCtrl.text,
    );
    if (currentParsedSubjects.join('\n') != widget.node.processSubjects.join('\n')) {
      _syncController(_processSubjectsCtrl, widget.node.processSubjects.join('\n'));
    }
    _syncController(_processCorrectionCtrl, widget.node.processCorrection);
    _syncController(_customSepCtrl, widget.node.promptMergeCustomSeparator);
    _syncController(_inlinePromptACtrl, widget.node.inlinePromptA);
    _syncController(_inlinePromptBCtrl, widget.node.inlinePromptB);
    final runState = widget.workflowState.activeRun?.stateOf(widget.node.id);
    final nextRunKey = _runKeyFor(runState);
    final runChanged = nextRunKey != _lastSyncedRunKey;
    final latestDraft = _resolveReviewDraft(widget.node, runState);
    if (runChanged || latestDraft != _lastSyncedDraft) {
      _lastSyncedRunKey = nextRunKey;
      _lastSyncedDraft = latestDraft;
      _syncController(_reviewDraftCtrl, latestDraft);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _textCtrl.dispose();
    _systemPromptCtrl.dispose();
    _roleCtrl.dispose();
    _aliasCtrl.dispose();
    _reviewDraftCtrl.dispose();
    _processSubjectCtrl.dispose();
    _processSubjectsCtrl.dispose();
    _processCorrectionCtrl.dispose();
    _customSepCtrl.dispose();
    _inlinePromptACtrl.dispose();
    _inlinePromptBCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    final capturedWorkflowId = widget.workflow.id;
    final node = widget.node;
    final picked = await showWorkflowGalleryImagePicker(
      context,
      initialPath: node.imagePath.isEmpty ? null : node.imagePath,
    );
    if (picked != null &&
        picked.isNotEmpty &&
        mounted &&
        widget.workflowState.activeWorkflow?.id == capturedWorkflowId) {
      widget.workflowState.updateNodeConfig(node.id, {'imagePath': picked});
    }
  }

  Future<void> _pickImageFromFiles() async {
    final capturedWorkflowId = widget.workflow.id;
    final node = widget.node;
    try {
      final result = await FilePicker.pickFile(type: FileType.image);
      final path = result?.path;
      if (path != null &&
          path.isNotEmpty &&
          mounted &&
          widget.workflowState.activeWorkflow?.id == capturedWorkflowId &&
          widget.workflowState.activeWorkflow?.nodeById(node.id) != null) {
        widget.workflowState.updateNodeConfig(node.id, {'imagePath': path});
      }
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    final node = widget.node;
    final runState = widget.workflowState.activeRun?.stateOf(node.id);
    final skippedIds = widget.workflowState.skippedNodeIds;
    final downstreamSkipped = node.enabled && skippedIds.contains(node.id);
    final isInactive = !node.enabled || downstreamSkipped;
    final hasErrors = widget.workflowState.validation?.issues.any((i) => i.isError) ?? false;
    final canRun =
        !isInactive &&
        !hasErrors &&
        !widget.workflowState.isRunActive &&
        !widget.workflowState.isPausedForReview;
    final roleColors = workflowNodeRoleColors(context, node.type);
    final statusPill = WorkflowStatusPill.forNodeStatus(
      context,
      status: runState?.status ?? WorkflowNodeStatus.idle,
      dirty: widget.workflowState.dirtyNodeIds.contains(node.id),
      succeeded: runState?.succeeded ?? false,
      nodeEnabled: node.enabled,
      downstreamSkipped: downstreamSkipped,
    );

    return ScrollEdgeFade(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.s10),
        children: [
          _InspectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isInactive ? scheme.surfaceContainerHighest : roleColors.bg,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(
                        workflowNodeIcon(node.type),
                        size: AppSize.iconMd,
                        color: isInactive ? scheme.onSurfaceVariant : roleColors.fg,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            workflowNodeTypeLabel(l10n, node.type),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (statusPill != null) ...[const SizedBox(height: 2), statusPill],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, size: AppSize.iconMd, color: scheme.error),
                      tooltip: l10n.workflowDeleteNode,
                      constraints: BoxConstraints.tightFor(
                        width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                        height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: widget.workflowState.deleteSelection,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: AppSize.iconMd),
                      tooltip: l10n.close,
                      constraints: BoxConstraints.tightFor(
                        width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                        height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        if (widget.onClose != null) {
                          widget.onClose!();
                        } else {
                          widget.workflowState.clearSelection();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s10),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowNodeTitleLabel,
                  child: AppTextField(
                    controller: _titleCtrl,
                    hint: workflowNodeTypeLabel(l10n, node.type),
                    onChanged: (v) => widget.workflowState.updateNodeTitle(node.id, v),
                  ),
                ),
                const SizedBox(height: AppSpace.s10),
                Divider(height: 1, color: scheme.outlineVariant),
                AppToggleRow(
                  title: l10n.workflowNodeEnabled,
                  value: node.enabled,
                  onChanged: (v) => widget.workflowState.setNodeEnabled(node.id, v),
                ),
                if (isInactive) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpace.s10),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.power_settings_new_rounded,
                          size: AppSize.iconSm,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpace.s6),
                        Expanded(
                          child: Text(
                            node.enabled
                                ? l10n.workflowUpstreamDisabledHint
                                : l10n.workflowDisabledDownstreamHint,
                            style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.s10),
                ],
                Wrap(
                  spacing: AppSpace.s6,
                  runSpacing: AppSpace.s6,
                  children: [
                    AppButton(
                      icon: Icons.play_arrow_outlined,
                      label: l10n.workflowRunNodeOnly,
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.compact,
                      onPressed: canRun
                          ? () async {
                              try {
                                await widget.workflowState.runNodeOnly(node.id);
                              } catch (error) {
                                if (context.mounted) {
                                  AppSnackBar.error(context, error.toString());
                                }
                              }
                            }
                          : null,
                    ),
                    AppButton(
                      icon: Icons.double_arrow_outlined,
                      label: l10n.workflowRunDownstream,
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.compact,
                      onPressed: canRun
                          ? () async {
                              try {
                                await widget.workflowState.runFromNodeDownstream(node.id);
                              } catch (error) {
                                if (context.mounted) {
                                  AppSnackBar.error(context, error.toString());
                                }
                              }
                            }
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          ..._buildTypeCards(context, l10n, scheme, semantic, textTheme, node, runState),
          if (node.inputPorts.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            WorkflowPortBindingSection(
              workflow: widget.workflow,
              node: node,
              workflowState: widget.workflowState,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildTypeCards(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme scheme,
    AppSemanticColors semantic,
    TextTheme textTheme,
    WorkflowNode node,
    WorkflowNodeRunState? runState,
  ) {
    final appState = context.read<AppState>();

    switch (node.type) {
      case WorkflowNodeType.imageInput:
        final hasFile = node.imagePath.isNotEmpty && File(node.imagePath).existsSync();
        return [
          _InspectorCard(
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
                    onClear: () =>
                        widget.workflowState.updateNodeConfig(node.id, {'imagePath': ''}),
                  ),
                ] else
                  DashedBorder(
                    color: scheme.outline,
                    radius: AppRadius.control,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        onTap: _pickImageFromGallery,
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
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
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
                        onPressed: _pickImageFromGallery,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s6),
                    AppButton(
                      icon: Icons.folder_open_outlined,
                      label: l10n.workflowPickFromFiles,
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.normal,
                      onPressed: _pickImageFromFiles,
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
                    controller: _roleCtrl,
                    hint: '${l10n.workflowRoleCharacter} / ${l10n.workflowRoleCostume}',
                    onChanged: (v) =>
                        widget.workflowState.updateNodeConfig(node.id, {'roleLabel': v}),
                  ),
                ),
              ],
            ),
          ),
        ];

      case WorkflowNodeType.textInput:
        return [
          _InspectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
                const SizedBox(height: AppSpace.s6),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowInstruction,
                  child: AppTextField(
                    controller: _textCtrl,
                    hint: l10n.workflowIssueMissingText,
                    maxLines: 6,
                    minLines: 4,
                    onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'text': v}),
                  ),
                ),
              ],
            ),
          ),
        ];

      case WorkflowNodeType.promptMerge:
        final hasEdgeA = widget.workflow.incomingEdges(node.id, portId: 'promptA').isNotEmpty;
        final hasEdgeB = widget.workflow.incomingEdges(node.id, portId: 'promptB').isNotEmpty;
        final isDirty = widget.workflowState.dirtyNodeIds.contains(node.id);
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
          _InspectorCard(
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
                      widget.workflowState.updateNodeConfig(node.id, {'separatorMode': mode.name});
                    },
                  ),
                ),
                if (node.promptMergeSeparatorMode == WorkflowPromptMergeSeparator.custom) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowPromptMergeCustomSepLabel,
                    child: AppTextField(
                      controller: _customSepCtrl,
                      hint: l10n.workflowPromptMergeCustomSepHint,
                      onChanged: (v) =>
                          widget.workflowState.updateNodeConfig(node.id, {'customSeparator': v}),
                    ),
                  ),
                ],
                if (!hasEdgeA) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowPromptMergeFallbackA,
                    child: AppTextField(
                      controller: _inlinePromptACtrl,
                      maxLines: 4,
                      minLines: 2,
                      onChanged: (v) =>
                          widget.workflowState.updateNodeConfig(node.id, {'inlinePromptA': v}),
                    ),
                  ),
                ],
                if (!hasEdgeB) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowPromptMergeFallbackB,
                    child: AppTextField(
                      controller: _inlinePromptBCtrl,
                      maxLines: 4,
                      minLines: 2,
                      onChanged: (v) =>
                          widget.workflowState.updateNodeConfig(node.id, {'inlinePromptB': v}),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (mergedOutput.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            _InspectorCard(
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

      case WorkflowNodeType.imageMux:
        final incoming = widget.workflow.incomingEdges(node.id, portId: 'images');
        final roleNotes = node.muxRoleNotes;
        return [
          _InspectorCard(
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
                        final srcNode = widget.workflow.nodeById(incoming[i].sourceNodeId);
                        if (srcNode == null) return incoming[i].sourceNodeId;
                        return srcNode.title.isEmpty
                            ? workflowNodeTypeLabel(l10n, srcNode.type)
                            : srcNode.title;
                      }(),
                      note: roleNotes[incoming[i].id] ?? '',
                      hint: l10n.workflowMuxRoleNoteHint,
                      onMoveUp: i == 0
                          ? null
                          : () => widget.workflowState.reorderIncomingEdge(
                              node.id,
                              'images',
                              i,
                              i - 1,
                            ),
                      onMoveDown: i == incoming.length - 1
                          ? null
                          : () => widget.workflowState.reorderIncomingEdge(
                              node.id,
                              'images',
                              i,
                              i + 1,
                            ),
                      onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {
                        'roleNotes': {...roleNotes, incoming[i].id: v},
                      }),
                    ),
                  ],
              ],
            ),
          ),
        ];

      case WorkflowNodeType.llmPrompt:
        final chatModels = appState.chatModels;
        final isInactive = !node.enabled || widget.workflowState.skippedNodeIds.contains(node.id);
        final isPaused = !isInactive && runState?.status == WorkflowNodeStatus.pausedForReview;
        final hasOutput = isPaused || (runState?.artifact?.text.isNotEmpty ?? false);
        return [
          _InspectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
                const SizedBox(height: AppSpace.s6),
                _ModelDropdownField(
                  label: l10n.workflowModel,
                  models: chatModels,
                  selectedDbId: node.modelDbId,
                  l10n: l10n,
                  onChanged: (m) => widget.workflowState.updateNodeConfig(node.id, {
                    'modelDbId': m.id,
                    'modelIdFallback': m.modelId,
                  }),
                  onGoToModels: () => appState.navigateToScreen(AppDestination.models.index),
                ),
                const SizedBox(height: AppSpace.s10),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowLlmMode,
                  child: AppSegmentedControl<String>(
                    value: node.llmMode,
                    track: AppSegmentTrack.outlined,
                    compact: true,
                    expand: true,
                    segments: [
                      AppSegment(value: 'direct', label: l10n.workflowLlmModeDirect),
                      AppSegment(value: 'agent', label: l10n.workflowLlmModeAgent),
                    ],
                    onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'mode': v}),
                  ),
                ),
                const SizedBox(height: AppSpace.s10),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowSystemPrompt,
                  child: AppTextField(
                    controller: _systemPromptCtrl,
                    maxLines: 4,
                    minLines: 2,
                    onChanged: (v) =>
                        widget.workflowState.updateNodeConfig(node.id, {'systemPrompt': v}),
                  ),
                ),
                const SizedBox(height: AppSpace.s10),
                Divider(height: 1, color: scheme.outlineVariant),
                AppToggleRow(
                  title: l10n.workflowPauseForReview,
                  value: node.pauseForReview,
                  onChanged: (v) =>
                      widget.workflowState.updateNodeConfig(node.id, {'pauseForReview': v}),
                ),
                if (node.llmMode == 'agent')
                  AppToggleRow(
                    title: l10n.workflowUseKnowledgeBase,
                    value: node.useKnowledgeBase,
                    onChanged: (v) =>
                        widget.workflowState.updateNodeConfig(node.id, {'useKnowledgeBase': v}),
                  ),
              ],
            ),
          ),
          if (hasOutput) ...[
            const SizedBox(height: AppSpace.s10),
            _InspectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSectionLabel(l10n.workflowInspectorReviewSection, padding: EdgeInsets.zero),
                  const SizedBox(height: AppSpace.s6),
                  if (isPaused) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpace.s10),
                      decoration: BoxDecoration(
                        color: semantic.warningContainer,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.pause_circle_outline,
                            size: AppSize.iconMd,
                            color: semantic.onWarningContainer,
                          ),
                          const SizedBox(width: AppSpace.s6),
                          Expanded(
                            child: Text(
                              l10n.workflowPauseBanner,
                              style: textTheme.labelSmall?.copyWith(
                                color: semantic.onWarningContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s10),
                  ],
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowGeneratedPrompt,
                    child: AppTextField(
                      controller: _reviewDraftCtrl,
                      enabled: isPaused || node.lockOverride,
                      maxLines: 6,
                      minLines: 4,
                      onChanged: (v) {
                        if (node.lockOverride) {
                          widget.workflowState.updateNodeConfig(node.id, {
                            'manualPromptOverride': v,
                          });
                        } else if (isPaused) {
                          widget.workflowState.setPausedReviewDraft(node.id, v);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  AppToggleRow(
                    title: l10n.workflowLockOverride,
                    value: node.lockOverride,
                    onChanged: (v) {
                      if (v) {
                        widget.workflowState.updateNodeConfig(node.id, {
                          'lockOverride': true,
                          'manualPromptOverride': _reviewDraftCtrl.text,
                        });
                      } else {
                        if (isPaused) {
                          widget.workflowState.setPausedReviewDraft(node.id, _reviewDraftCtrl.text);
                        }
                        widget.workflowState.updateNodeConfig(node.id, {
                          'lockOverride': false,
                          'manualPromptOverride': null,
                        });
                      }
                    },
                  ),
                  if (isPaused) ...[
                    const SizedBox(height: AppSpace.s6),
                    AppButton(
                      icon: Icons.check_circle_outline,
                      label: l10n.workflowContinue,
                      variant: AppButtonVariant.primary,
                      size: AppButtonSize.large,
                      fullWidth: true,
                      onPressed: () => widget.workflowState.resumePausedNode(
                        node.id,
                        overridePrompt: _reviewDraftCtrl.text,
                        lockOverride: node.lockOverride,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ];

      case WorkflowNodeType.imageGenerate:
        final imageModels = appState.imageModels;
        final selectedModel = imageModels.cast<LLMModel?>().firstWhere(
          (m) =>
              node.modelDbId != null ? m?.id == node.modelDbId : m?.modelId == node.modelIdFallback,
          orElse: () => null,
        );
        final schema = selectedModel == null
            ? null
            : appState.generationSchemaForModel(selectedModel);
        final params = node.generationParams;
        return [
          _InspectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
                const SizedBox(height: AppSpace.s6),
                _ModelDropdownField(
                  label: l10n.workflowModel,
                  models: imageModels,
                  selectedDbId: selectedModel?.id ?? node.modelDbId,
                  l10n: l10n,
                  onChanged: (m) => widget.workflowState.updateNodeConfig(node.id, {
                    'modelDbId': m.id,
                    'modelIdFallback': m.modelId,
                  }),
                  onGoToModels: () => appState.navigateToScreen(AppDestination.models.index),
                ),
                const SizedBox(height: AppSpace.s10),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowAlias,
                  child: AppTextField(
                    controller: _aliasCtrl,
                    onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'alias': v}),
                  ),
                ),
                const SizedBox(height: AppSpace.s6),
                AppToggleRow(
                  title: l10n.workflowStreaming,
                  value: node.useStream,
                  onChanged: (v) =>
                      widget.workflowState.updateNodeConfig(node.id, {'useStream': v}),
                ),
                if (schema != null && schema.params.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s6),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: AppSpace.s10),
                  GenerationParamPanel(
                    specs: [for (final p in schema.params) p.legacy],
                    schema: schema,
                    modelName: selectedModel?.modelName ?? '',
                    valueOf: (spec) => params[spec.key] ?? spec.defaultValue,
                    onChanged: (key, value) {
                      widget.workflowState.updateNodeConfig(node.id, {
                        'params': {...params, key: value},
                      });
                    },
                  ),
                ],
                if (runState?.status == WorkflowNodeStatus.failed) ...[
                  const SizedBox(height: AppSpace.s10),
                  _ErrorBanner(message: runState?.errorMessage ?? l10n.workflowStatusFailed),
                ],
              ],
            ),
          ),
        ];

      case WorkflowNodeType.imageProcess:
        final op = node.processOperation;
        final channels = appState.allChannels;
        final eligibleModels = <LLMModel>[];
        for (final model in appState.imageModels) {
          final ch = channels.where((c) => c.id == model.channelId).firstOrNull;
          if (ch == null) continue;
          if (WorkflowValidator.supportsImageProcessOperation(
            model: model,
            channel: ch,
            operation: op,
            generationProfile: appState.generationProfileFor(model.id),
          )) {
            eligibleModels.add(model);
          }
        }
        final selectedModel = eligibleModels.cast<LLMModel?>().firstWhere(
          (m) =>
              node.modelDbId != null ? m?.id == node.modelDbId : m?.modelId == node.modelIdFallback,
          orElse: () => null,
        );
        final selectedChannel = selectedModel == null
            ? null
            : channels.where((c) => c.id == selectedModel.channelId).firstOrNull;
        final usesNb3 =
            selectedModel != null &&
            selectedChannel != null &&
            WorkflowValidator.imageProcessUsesNb3Workspace(
              model: selectedModel,
              channel: selectedChannel,
              operation: op,
              generationProfile: appState.generationProfileFor(selectedModel.id),
            );
        final sizeOptions = op == WorkflowImageProcessOperation.upscale
            ? const ['2K', '4K', '8K']
            : const ['1K', '2K'];
        final activeSize = sizeOptions.contains(node.processImageSize)
            ? node.processImageSize
            : sizeOptions.first;
        final outPaths = runState?.artifact?.imagePaths ?? const [];
        final layerSetId = runState?.artifact?.layerSetId;
        return [
          _InspectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
                const SizedBox(height: AppSpace.s6),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowProcessOperation,
                  child: AppSegmentedControl<WorkflowImageProcessOperation>(
                    value: op,
                    track: AppSegmentTrack.outlined,
                    compact: true,
                    expand: true,
                    tightLabels: true,
                    segments: [
                      AppSegment(
                        value: WorkflowImageProcessOperation.cutout,
                        label: l10n.workflowProcessOpCutout,
                      ),
                      AppSegment(
                        value: WorkflowImageProcessOperation.upscale,
                        label: l10n.workflowProcessOpUpscale,
                      ),
                      AppSegment(
                        value: WorkflowImageProcessOperation.segment,
                        label: l10n.workflowProcessOpSegment,
                      ),
                      AppSegment(
                        value: WorkflowImageProcessOperation.layers,
                        label: l10n.workflowProcessOpLayers,
                      ),
                    ],
                    onChanged: (nextOp) {
                      final nextSizes = nextOp == WorkflowImageProcessOperation.upscale
                          ? const ['2K', '4K', '8K']
                          : const ['1K', '2K'];
                      final patch = <String, dynamic>{
                        'operation': nextOp.name,
                        if (!nextSizes.contains(node.processImageSize))
                          'imageSize': nextSizes.first,
                      };
                      LLMModel? replacement;
                      for (final model in appState.imageModels) {
                        final ch = channels.where((c) => c.id == model.channelId).firstOrNull;
                        if (ch == null) continue;
                        if (WorkflowValidator.supportsImageProcessOperation(
                          model: model,
                          channel: ch,
                          operation: nextOp,
                          generationProfile: appState.generationProfileFor(model.id),
                        )) {
                          if (model.id == node.modelDbId) {
                            replacement = model;
                            break;
                          }
                          replacement ??= model;
                        }
                      }
                      if (replacement?.id != null) {
                        patch['modelDbId'] = replacement!.id;
                        patch['modelIdFallback'] = replacement.modelId;
                      } else {
                        patch['modelDbId'] = null;
                        patch['modelIdFallback'] = '';
                      }
                      widget.workflowState.updateNodeConfig(node.id, patch);
                    },
                  ),
                ),
                const SizedBox(height: AppSpace.s10),
                _ModelDropdownField(
                  label: l10n.workflowModel,
                  models: eligibleModels,
                  selectedDbId: selectedModel?.id ?? node.modelDbId,
                  emptyHint: l10n.workflowNoProcessModelsHint,
                  l10n: l10n,
                  onChanged: (m) => widget.workflowState.updateNodeConfig(node.id, {
                    'modelDbId': m.id,
                    'modelIdFallback': m.modelId,
                  }),
                  onGoToModels: () => appState.navigateToScreen(AppDestination.models.index),
                ),
                const SizedBox(height: AppSpace.s10),
                AppLabelledField(
                  size: AppFieldSize.regular,
                  label: l10n.workflowProcessSize,
                  child: AppSegmentedControl<String>(
                    value: activeSize,
                    track: AppSegmentTrack.outlined,
                    compact: true,
                    expand: true,
                    segments: [for (final s in sizeOptions) AppSegment(value: s, label: s)],
                    onChanged: (v) =>
                        widget.workflowState.updateNodeConfig(node.id, {'imageSize': v}),
                  ),
                ),
                if (op == WorkflowImageProcessOperation.cutout) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowProcessSubject,
                    child: AppTextField(
                      controller: _processSubjectCtrl,
                      hint: l10n.workflowProcessSubjectHint,
                      onChanged: (v) =>
                          widget.workflowState.updateNodeConfig(node.id, {'subject': v}),
                    ),
                  ),
                ],
                if (op == WorkflowImageProcessOperation.segment ||
                    (op == WorkflowImageProcessOperation.layers && usesNb3)) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowProcessSubjects,
                    child: AppTextField(
                      controller: _processSubjectsCtrl,
                      hint: l10n.workflowProcessSubjectsHint,
                      maxLines: 5,
                      minLines: 3,
                      onChanged: (v) {
                        final list = [
                          for (final line in v.split(RegExp(r'[\r\n,，、]+')))
                            if (line.trim().isNotEmpty) line.trim(),
                        ];
                        widget.workflowState.updateNodeConfig(node.id, {'subjects': list});
                      },
                    ),
                  ),
                ],
                if (op != WorkflowImageProcessOperation.upscale) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowProcessCorrection,
                    child: AppTextField(
                      controller: _processCorrectionCtrl,
                      hint: l10n.workflowProcessCorrectionHint,
                      maxLines: 3,
                      minLines: 2,
                      onChanged: (v) =>
                          widget.workflowState.updateNodeConfig(node.id, {'correction': v}),
                    ),
                  ),
                ],
                if (layerSetId != null && outPaths.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s10),
                  AppButton(
                    icon: Icons.layers_outlined,
                    label: l10n.workflowOpenLayerCanvas,
                    variant: AppButtonVariant.tonal,
                    fullWidth: true,
                    onPressed: () => openLayerCanvas(context, outPaths.first),
                  ),
                ],
                if (runState?.status == WorkflowNodeStatus.failed) ...[
                  const SizedBox(height: AppSpace.s10),
                  _ErrorBanner(message: runState?.errorMessage ?? l10n.workflowStatusFailed),
                ],
              ],
            ),
          ),
        ];

      case WorkflowNodeType.outputPreview:
        final items = runState?.artifact?.items ?? const [];
        final paths = runState?.artifact?.imagePaths ?? const [];
        return [
          _InspectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
                AppToggleRow(
                  title: l10n.workflowAutoSaveGallery,
                  value: node.autoSaveToGallery,
                  onChanged: (v) =>
                      widget.workflowState.updateNodeConfig(node.id, {'autoSaveToGallery': v}),
                ),
                if (paths.length >= 2) ...[
                  const SizedBox(height: AppSpace.s6),
                  AppButton(
                    icon: Icons.compare_outlined,
                    label: l10n.workflowCompareSideBySide,
                    variant: AppButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () {
                      appState.workbenchUIState.sendToComparator(paths[0], isAfter: false);
                      appState.workbenchUIState.sendToComparator(paths[1], isAfter: true);
                      appState.setWorkbenchTab(1);
                      appState.navigateToScreen(AppDestination.workbench.index);
                    },
                  ),
                ],
              ],
            ),
          ),
          if (paths.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            _InspectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSectionLabel(l10n.workflowInspectorOutputSection, padding: EdgeInsets.zero),
                  const SizedBox(height: AppSpace.s6),
                  for (var i = 0; i < paths.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpace.s6),
                    _OutputItemCard(
                      path: paths[i],
                      modelLabel: i < items.length
                          ? (items[i]['modelLabel']?.toString() ?? '')
                          : '',
                      durationMs: i < items.length
                          ? (items[i]['durationMs'] as num?)?.toInt()
                          : null,
                      layerSetId: i < items.length ? items[i]['layerSetId']?.toString() : null,
                      allPaths: paths,
                      index: i,
                      l10n: l10n,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ];
    }
  }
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: AppSize.iconMd, color: scheme.error),
          const SizedBox(width: AppSpace.s6),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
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
    _syncController(_ctrl, widget.note);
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

class _OutputItemCard extends StatelessWidget {
  const _OutputItemCard({
    required this.path,
    required this.modelLabel,
    required this.durationMs,
    this.layerSetId,
    required this.allPaths,
    required this.index,
    required this.l10n,
  });

  final String path;
  final String modelLabel;
  final int? durationMs;
  final String? layerSetId;
  final List<String> allPaths;
  final int index;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 48,
              height: 48,
              child: File(path).existsSync()
                  ? Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      cacheWidth: 120,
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
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  modelLabel.isNotEmpty ? modelLabel : p.basename(path),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                ),
                if (durationMs != null)
                  Text(
                    '${(durationMs! / 1000).toStringAsFixed(1)}s',
                    style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (layerSetId != null && layerSetId!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.layers_outlined, size: AppSize.iconMd),
              tooltip: l10n.workflowOpenLayerCanvas,
              constraints: BoxConstraints.tightFor(
                width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
              ),
              padding: EdgeInsets.zero,
              onPressed: () => openLayerCanvas(context, path),
            ),
          IconButton(
            icon: const Icon(Icons.fullscreen, size: AppSize.iconMd),
            tooltip: l10n.workflowPreviewResult,
            constraints: BoxConstraints.tightFor(
              width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
              height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
            ),
            padding: EdgeInsets.zero,
            onPressed: () {
              final imgs = [for (final p in allPaths) AppImage.fromFile(File(p))];
              showMediaPreview(context, galleryImages: imgs, initialIndex: index);
            },
          ),
          IconButton(
            icon: const Icon(Icons.folder_open_outlined, size: AppSize.iconMd),
            tooltip: l10n.workflowOpenFolder,
            constraints: BoxConstraints.tightFor(
              width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
              height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
            ),
            padding: EdgeInsets.zero,
            onPressed: () => FileUtils.openFolder(path),
          ),
        ],
      ),
    );
  }
}

class _ModelDropdownField extends StatelessWidget {
  const _ModelDropdownField({
    required this.label,
    required this.models,
    required this.selectedDbId,
    required this.l10n,
    required this.onChanged,
    required this.onGoToModels,
    this.emptyHint,
  });

  final String label;
  final List<LLMModel> models;
  final int? selectedDbId;
  final AppLocalizations l10n;
  final ValueChanged<LLMModel> onChanged;
  final VoidCallback onGoToModels;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    if (models.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpace.s10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                emptyHint ?? l10n.workflowNoModelsHint,
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            AppButton(
              label: l10n.workflowGoToModels,
              variant: AppButtonVariant.text,
              size: AppButtonSize.compact,
              onPressed: onGoToModels,
            ),
          ],
        ),
      );
    }

    final validValue = models.any((m) => m.id == selectedDbId) ? selectedDbId : null;
    return AppLabelledField(
      size: AppFieldSize.regular,
      label: label,
      child: AppDropdown<int>(
        size: AppFieldSize.regular,
        value: validValue,
        hint: label,
        items: [
          for (final m in models)
            if (m.id != null)
              AppDropdownItem(
                value: m.id!,
                label: m.modelName.isNotEmpty ? m.modelName : m.modelId,
              ),
        ],
        onChanged: (id) {
          if (id == null) return;
          final match = models.cast<LLMModel?>().firstWhere((m) => m?.id == id, orElse: () => null);
          if (match != null) onChanged(match);
        },
      ),
    );
  }
}

class _WorkflowOverviewInspector extends StatefulWidget {
  const _WorkflowOverviewInspector({
    required this.workflow,
    required this.workflowState,
    required this.onFocusNode,
    required this.onExportJson,
    required this.onImportJson,
    this.overviewTab = 0,
    this.onOverviewTabChanged,
  });

  final WorkflowDocument workflow;
  final WorkflowState workflowState;
  final void Function(WorkflowNode node) onFocusNode;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;
  final int overviewTab;
  final ValueChanged<int>? onOverviewTabChanged;

  @override
  State<_WorkflowOverviewInspector> createState() => _WorkflowOverviewInspectorState();
}

class _WorkflowOverviewInspectorState extends State<_WorkflowOverviewInspector> {
  late TextEditingController _nameCtrl;
  bool _nameHasFocus = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.workflow.name);
  }

  @override
  void didUpdateWidget(_WorkflowOverviewInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overviewTab != 0) {
      _nameHasFocus = false;
    }
    final workflowChanged = oldWidget.workflow.id != widget.workflow.id;
    final nameChangedExternally =
        oldWidget.workflow.name != widget.workflow.name &&
        _nameCtrl.text.trim() != widget.workflow.name;
    if (workflowChanged ||
        nameChangedExternally ||
        (!_nameHasFocus && _nameCtrl.text != widget.workflow.name)) {
      _syncController(_nameCtrl, widget.workflow.name);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _issueText(AppLocalizations l10n, WorkflowValidationCode code) => switch (code) {
    WorkflowValidationCode.emptyWorkflow => l10n.workflowIssueEmpty,
    WorkflowValidationCode.allNodesDisabled => l10n.workflowIssueAllNodesDisabled,
    WorkflowValidationCode.duplicateNodeId => l10n.workflowIssueDuplicateNodeId,
    WorkflowValidationCode.cycleDetected => l10n.workflowIssueCycle,
    WorkflowValidationCode.danglingEdge => l10n.workflowIssueDangling,
    WorkflowValidationCode.incompatiblePort => l10n.workflowIssueIncompatible,
    WorkflowValidationCode.missingRequiredPort => l10n.workflowIssueMissingPort,
    WorkflowValidationCode.missingImageInput => l10n.workflowIssueMissingImage,
    WorkflowValidationCode.missingTextInput => l10n.workflowIssueMissingText,
    WorkflowValidationCode.missingModel => l10n.workflowIssueMissingModel,
    WorkflowValidationCode.missingChannel => l10n.workflowIssueMissingChannel,
    WorkflowValidationCode.missingRoute => l10n.workflowIssueMissingRoute,
    WorkflowValidationCode.unsupportedOperation => l10n.workflowIssueUnsupportedOperation,
    WorkflowValidationCode.invalidProcessSubjects => l10n.workflowIssueInvalidProcessSubjects,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    final validation = widget.workflowState.validation;
    final issues = validation?.issues ?? const [];
    final rowCount = widget.workflow.batchConfig.rows.length;
    final tab = widget.overviewTab;

    return ScrollEdgeFade(
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.s10),
        children: [
          if (widget.onOverviewTabChanged != null) ...[
            AppSegmentedControl<int>(
              value: tab,
              style: AppSegmentStyle.raised,
              compact: true,
              expand: true,
              segments: [
                AppSegment(value: 0, label: l10n.workflowOverview),
                AppSegment(
                  value: 1,
                  label: rowCount > 0
                      ? '${l10n.workflowBatchTab} ($rowCount)'
                      : l10n.workflowBatchTab,
                ),
              ],
              onChanged: widget.onOverviewTabChanged!,
            ),
            const SizedBox(height: AppSpace.s10),
          ],
          if (tab == 1) ...[
            WorkflowBatchPanel(workflow: widget.workflow, workflowState: widget.workflowState),
          ] else ...[
            _InspectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSectionLabel(l10n.workflowOverview, padding: EdgeInsets.zero),
                  const SizedBox(height: AppSpace.s6),
                  AppLabelledField(
                    size: AppFieldSize.regular,
                    label: l10n.workflowNameLabel,
                    child: Focus(
                      canRequestFocus: false,
                      skipTraversal: true,
                      onFocusChange: (focused) {
                        _nameHasFocus = focused;
                        if (!focused && _nameCtrl.text != widget.workflow.name) {
                          _syncController(_nameCtrl, widget.workflow.name);
                        }
                      },
                      child: AppTextField(
                        controller: _nameCtrl,
                        onChanged: widget.workflowState.renameWorkflow,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Wrap(
                    spacing: AppSpace.s6,
                    runSpacing: AppSpace.s4,
                    children: [
                      _StatChip(label: l10n.workflowNodesCount(widget.workflow.nodes.length)),
                      _StatChip(label: l10n.workflowEdgesCount(widget.workflow.edges.length)),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: AppSpace.s10),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          icon: Icons.upload_outlined,
                          label: l10n.workflowExportJson,
                          variant: AppButtonVariant.secondary,
                          size: AppButtonSize.compact,
                          onPressed: widget.onExportJson,
                        ),
                      ),
                      const SizedBox(width: AppSpace.s6),
                      Expanded(
                        child: AppButton(
                          icon: Icons.download_outlined,
                          label: l10n.workflowImportJson,
                          variant: AppButtonVariant.secondary,
                          size: AppButtonSize.compact,
                          onPressed: widget.onImportJson,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s10),
            _InspectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSectionLabel(l10n.workflowValidation, padding: EdgeInsets.zero),
                  const SizedBox(height: AppSpace.s6),
                  if (issues.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(AppSpace.s10),
                      decoration: BoxDecoration(
                        color: semantic.successContainer,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: AppSize.iconMd,
                            color: semantic.onSuccessContainer,
                          ),
                          const SizedBox(width: AppSpace.s6),
                          Expanded(
                            child: Text(
                              l10n.workflowValidationOk,
                              style: textTheme.labelSmall?.copyWith(
                                color: semantic.onSuccessContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < issues.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpace.s4),
                      InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        onTap: () {
                          final issue = issues[i];
                          if (issue.nodeId == null) return;
                          final node = widget.workflow.nodeById(issue.nodeId!);
                          if (node != null) {
                            widget.workflowState.selectNode(node.id);
                            widget.onFocusNode(node);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s10,
                            vertical: AppSpace.s6,
                          ),
                          decoration: BoxDecoration(
                            color: issues[i].isError
                                ? scheme.errorContainer
                                : semantic.warningContainer,
                            borderRadius: BorderRadius.circular(AppRadius.control),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                issues[i].isError
                                    ? Icons.error_outline
                                    : Icons.warning_amber_rounded,
                                size: AppSize.iconSm,
                                color: issues[i].isError
                                    ? scheme.onErrorContainer
                                    : semantic.onWarningContainer,
                              ),
                              const SizedBox(width: AppSpace.s6),
                              Expanded(
                                child: Text(
                                  _issueText(l10n, issues[i].code),
                                  style: textTheme.labelSmall?.copyWith(
                                    color: issues[i].isError
                                        ? scheme.onErrorContainer
                                        : semantic.onWarningContainer,
                                  ),
                                ),
                              ),
                              if (issues[i].nodeId != null)
                                Icon(
                                  Icons.chevron_right,
                                  size: AppSize.iconSm,
                                  color: issues[i].isError
                                      ? scheme.onErrorContainer
                                      : semantic.onWarningContainer,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s10),
            _InspectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSectionLabel(l10n.workflowRunHistory, padding: EdgeInsets.zero),
                  const SizedBox(height: AppSpace.s6),
                  if (widget.workflowState.runHistory.isEmpty)
                    Text(
                      l10n.workflowNoRunsYet,
                      style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    )
                  else
                    for (final run in widget.workflowState.runHistory.take(8))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s10,
                            vertical: AppSpace.s6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: switch (run.status) {
                                    WorkflowRunStatus.completed => semantic.success,
                                    WorkflowRunStatus.failed ||
                                    WorkflowRunStatus.partialFailed => scheme.error,
                                    WorkflowRunStatus.pausedForReview => semantic.warning,
                                    WorkflowRunStatus.running => scheme.primary,
                                    _ => scheme.outline,
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpace.s6),
                              Expanded(
                                child: Text(
                                  workflowRunStatusLabel(l10n, run.status),
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(
                                l10n.workflowNodesProgress(run.completedCount, run.totalCount),
                                style: textTheme.labelSmall?.mono.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.mono
            .copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }
}
