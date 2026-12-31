import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/file_utils.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/app_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/shell/app_destinations.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_switch.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../workbench/widgets/generation_params/generation_param_panel.dart';
import '../../workbench/widgets/layers/layer_canvas_page.dart';
import '../../workbench/widgets/preview/media_preview_dialog.dart';
import '../nodes/workflow_node_card.dart';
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

/// Opaque right-hand inspector for either the selected node or the workflow overview.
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
      color: scheme.surface,
      child: workflow == null
          ? const SizedBox.shrink()
          : selectedNode != null
          ? _NodeInspector(
              key: ValueKey('inspector_${selectedNode.id}'),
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
  String? _lastSyncedDraft;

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
    final runState = widget.workflowState.activeRun?.stateOf(widget.node.id);
    final hasExplicitOverride = widget.node.config.containsKey('manualPromptOverride');
    final initialDraft = hasExplicitOverride
        ? widget.node.manualPromptOverride
        : (runState?.pausedPromptDraft ?? runState?.artifact?.text ?? '');
    _lastSyncedDraft = initialDraft;
    _reviewDraftCtrl = TextEditingController(text: initialDraft);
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
    final runState = widget.workflowState.activeRun?.stateOf(widget.node.id);
    final hasExplicitOverride = widget.node.config.containsKey('manualPromptOverride');
    final latestDraft = hasExplicitOverride
        ? widget.node.manualPromptOverride
        : (runState?.pausedPromptDraft ?? runState?.artifact?.text ?? '');
    if (latestDraft != _lastSyncedDraft) {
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    final node = widget.node;
    final runState = widget.workflowState.activeRun?.stateOf(node.id);

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s16),
      children: [
        Row(
          children: [
            Icon(workflowNodeIcon(node.type), size: AppSize.iconLg, color: scheme.primary),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                workflowNodeTypeLabel(l10n, node.type),
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: AppSize.iconMd),
              tooltip: l10n.close,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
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
        AppTextField(
          controller: _titleCtrl,
          label: l10n.workflowNodeTitleLabel,
          onChanged: (v) => widget.workflowState.updateNodeTitle(node.id, v),
        ),
        const SizedBox(height: AppSpace.s10),
        Wrap(
          spacing: AppSpace.s6,
          runSpacing: AppSpace.s6,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.play_arrow_outlined, size: AppSize.iconSm),
              label: Text(l10n.workflowRunNodeOnly),
              onPressed: () async {
                try {
                  await widget.workflowState.runNodeOnly(node.id);
                } catch (error) {
                  if (context.mounted) {
                    AppSnackBar.error(context, error.toString());
                  }
                }
              },
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.double_arrow_outlined, size: AppSize.iconSm),
              label: Text(l10n.workflowRunDownstream),
              onPressed: () async {
                try {
                  await widget.workflowState.runFromNodeDownstream(node.id);
                } catch (error) {
                  if (context.mounted) {
                    AppSnackBar.error(context, error.toString());
                  }
                }
              },
            ),
            TextButton.icon(
              icon: Icon(Icons.delete_outline, size: AppSize.iconSm, color: scheme.error),
              label: Text(l10n.workflowDeleteNode, style: TextStyle(color: scheme.error)),
              onPressed: widget.workflowState.deleteSelection,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),
        ..._buildTypeFields(context, l10n, scheme, semantic, textTheme, node, runState),
        if (node.inputPorts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          WorkflowPortBindingSection(
            workflow: widget.workflow,
            node: node,
            workflowState: widget.workflowState,
          ),
        ],
      ],
    );
  }

  List<Widget> _buildTypeFields(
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
          if (hasFile) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.file(File(node.imagePath), fit: BoxFit.cover, cacheWidth: 480),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              node.imagePath,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpace.s10),
          ],
          FilledButton.icon(
            icon: const Icon(Icons.folder_open_outlined, size: AppSize.iconMd),
            label: Text(l10n.workflowPickImage),
            onPressed: () async {
              final capturedWorkflowId = widget.workflow.id;
              final result = await FilePicker.pickFiles(type: FileType.image);
              final path = result.firstOrNull?.path;
              if (path != null &&
                  path.isNotEmpty &&
                  widget.workflowState.activeWorkflow?.id == capturedWorkflowId) {
                widget.workflowState.updateNodeConfig(node.id, {'imagePath': path});
              }
            },
          ),
          const SizedBox(height: AppSpace.s10),
          AppTextField(
            controller: _roleCtrl,
            label: l10n.workflowRoleLabel,
            hint: '${l10n.workflowRoleCharacter} / ${l10n.workflowRoleCostume}',
            onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'roleLabel': v}),
          ),
        ];

      case WorkflowNodeType.textInput:
        return [
          AppTextField(
            controller: _textCtrl,
            label: l10n.workflowInstruction,
            maxLines: 6,
            minLines: 4,
            onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'text': v}),
          ),
        ];

      case WorkflowNodeType.imageMux:
        final incoming = widget.workflow.incomingEdges(node.id, portId: 'images');
        final roleNotes = node.muxRoleNotes;
        return [
          AppSectionLabel(l10n.workflowMuxRoleNotes, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          if (incoming.isEmpty)
            Text(
              l10n.workflowMuxEmptyHint,
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            )
          else
            for (final (idx, edge) in incoming.indexed) ...[
              _MuxRoleRow(
                key: ValueKey('mux_role_${edge.id}'),
                index: idx,
                total: incoming.length,
                sourceTitle:
                    widget.workflow.nodeById(edge.sourceNodeId)?.title ?? edge.sourceNodeId,
                note: roleNotes[edge.id] ?? '',
                hint: l10n.workflowMuxRoleNoteHint,
                onMoveUp: idx == 0
                    ? null
                    : () =>
                          widget.workflowState.reorderIncomingEdge(node.id, 'images', idx, idx - 1),
                onMoveDown: idx == incoming.length - 1
                    ? null
                    : () =>
                          widget.workflowState.reorderIncomingEdge(node.id, 'images', idx, idx + 1),
                onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {
                  'roleNotes': {...roleNotes, edge.id: v},
                }),
              ),
              const SizedBox(height: AppSpace.s6),
            ],
        ];

      case WorkflowNodeType.llmPrompt:
        final chatModels = appState.chatModels;
        final isPaused = runState?.status == WorkflowNodeStatus.pausedForReview;
        return [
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
          AppSectionLabel(l10n.workflowLlmMode, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s4),
          AppSegmentedControl<String>(
            value: node.llmMode,
            compact: true,
            expand: true,
            segments: [
              AppSegment(value: 'direct', label: l10n.workflowLlmModeDirect),
              AppSegment(value: 'agent', label: l10n.workflowLlmModeAgent),
            ],
            onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'mode': v}),
          ),
          const SizedBox(height: AppSpace.s10),
          AppTextField(
            controller: _systemPromptCtrl,
            label: l10n.workflowSystemPrompt,
            maxLines: 4,
            minLines: 2,
            onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'systemPrompt': v}),
          ),
          const SizedBox(height: AppSpace.s10),
          Row(
            children: [
              Expanded(child: Text(l10n.workflowPauseForReview, style: textTheme.bodySmall)),
              AppSwitch(
                value: node.pauseForReview,
                onChanged: (v) =>
                    widget.workflowState.updateNodeConfig(node.id, {'pauseForReview': v}),
              ),
            ],
          ),
          if (node.llmMode == 'agent') ...[
            const SizedBox(height: AppSpace.s6),
            Row(
              children: [
                Expanded(child: Text(l10n.workflowUseKnowledgeBase, style: textTheme.bodySmall)),
                AppSwitch(
                  value: node.useKnowledgeBase,
                  onChanged: (v) =>
                      widget.workflowState.updateNodeConfig(node.id, {'useKnowledgeBase': v}),
                ),
              ],
            ),
          ],
          if (isPaused || (runState?.artifact?.text.isNotEmpty ?? false)) ...[
            const SizedBox(height: AppSpace.s16),
            if (isPaused)
              Container(
                padding: const EdgeInsets.all(AppSpace.s10),
                margin: const EdgeInsets.only(bottom: AppSpace.s6),
                decoration: BoxDecoration(
                  color: semantic.warningContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  l10n.workflowPauseBanner,
                  style: textTheme.labelSmall?.copyWith(color: semantic.onWarningContainer),
                ),
              ),
            AppTextField(
              controller: _reviewDraftCtrl,
              label: l10n.workflowGeneratedPrompt,
              maxLines: 6,
              minLines: 4,
              onChanged: (v) =>
                  widget.workflowState.updateNodeConfig(node.id, {'manualPromptOverride': v}),
            ),
            const SizedBox(height: AppSpace.s6),
            Row(
              children: [
                Expanded(child: Text(l10n.workflowLockOverride, style: textTheme.bodySmall)),
                AppSwitch(
                  value: node.lockOverride,
                  onChanged: (v) =>
                      widget.workflowState.updateNodeConfig(node.id, {'lockOverride': v}),
                ),
              ],
            ),
            if (isPaused) ...[
              const SizedBox(height: AppSpace.s10),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_outline, size: AppSize.iconMd),
                label: Text(l10n.workflowContinue),
                onPressed: () => widget.workflowState.resumePausedNode(
                  node.id,
                  overridePrompt: _reviewDraftCtrl.text,
                  lockOverride: node.lockOverride,
                ),
              ),
            ],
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
          _ModelDropdownField(
            label: l10n.workflowModel,
            models: imageModels,
            selectedDbId: node.modelDbId,
            l10n: l10n,
            onChanged: (m) => widget.workflowState.updateNodeConfig(node.id, {
              'modelDbId': m.id,
              'modelIdFallback': m.modelId,
            }),
            onGoToModels: () => appState.navigateToScreen(AppDestination.models.index),
          ),
          const SizedBox(height: AppSpace.s10),
          AppTextField(
            controller: _aliasCtrl,
            label: l10n.workflowAlias,
            onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'alias': v}),
          ),
          const SizedBox(height: AppSpace.s10),
          Row(
            children: [
              Expanded(child: Text(l10n.workflowStreaming, style: textTheme.bodySmall)),
              AppSwitch(
                value: node.useStream,
                onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'useStream': v}),
              ),
            ],
          ),
          if (schema != null && schema.params.isNotEmpty) ...[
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
            Container(
              padding: const EdgeInsets.all(AppSpace.s10),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                runState?.errorMessage ?? l10n.workflowStatusFailed,
                style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
              ),
            ),
          ],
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
          AppSectionLabel(l10n.workflowProcessOperation, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s4),
          AppSegmentedControl<WorkflowImageProcessOperation>(
            value: op,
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
                if (!nextSizes.contains(node.processImageSize)) 'imageSize': nextSizes.first,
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
          const SizedBox(height: AppSpace.s10),
          _ModelDropdownField(
            label: l10n.workflowModel,
            models: eligibleModels,
            selectedDbId: node.modelDbId,
            emptyHint: l10n.workflowNoProcessModelsHint,
            l10n: l10n,
            onChanged: (m) => widget.workflowState.updateNodeConfig(node.id, {
              'modelDbId': m.id,
              'modelIdFallback': m.modelId,
            }),
            onGoToModels: () => appState.navigateToScreen(AppDestination.models.index),
          ),
          const SizedBox(height: AppSpace.s10),
          AppSectionLabel(l10n.workflowProcessSize, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s4),
          AppSegmentedControl<String>(
            value: activeSize,
            compact: true,
            expand: true,
            segments: [for (final s in sizeOptions) AppSegment(value: s, label: s)],
            onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'imageSize': v}),
          ),
          if (op == WorkflowImageProcessOperation.cutout) ...[
            const SizedBox(height: AppSpace.s10),
            AppTextField(
              controller: _processSubjectCtrl,
              label: l10n.workflowProcessSubject,
              hint: l10n.workflowProcessSubjectHint,
              onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'subject': v}),
            ),
          ],
          if (op == WorkflowImageProcessOperation.segment ||
              (op == WorkflowImageProcessOperation.layers && usesNb3)) ...[
            const SizedBox(height: AppSpace.s10),
            AppTextField(
              controller: _processSubjectsCtrl,
              label: l10n.workflowProcessSubjects,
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
          ],
          if (op != WorkflowImageProcessOperation.upscale) ...[
            const SizedBox(height: AppSpace.s10),
            AppTextField(
              controller: _processCorrectionCtrl,
              label: l10n.workflowProcessCorrection,
              hint: l10n.workflowProcessCorrectionHint,
              maxLines: 3,
              minLines: 2,
              onChanged: (v) => widget.workflowState.updateNodeConfig(node.id, {'correction': v}),
            ),
          ],
          if (layerSetId != null && outPaths.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            OutlinedButton.icon(
              icon: const Icon(Icons.layers_outlined, size: AppSize.iconMd),
              label: Text(l10n.workflowOpenLayerCanvas),
              onPressed: () => openLayerCanvas(context, outPaths.first),
            ),
          ],
          if (runState?.status == WorkflowNodeStatus.failed) ...[
            const SizedBox(height: AppSpace.s10),
            Container(
              padding: const EdgeInsets.all(AppSpace.s10),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                runState?.errorMessage ?? l10n.workflowStatusFailed,
                style: textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ];

      case WorkflowNodeType.outputPreview:
        final items = runState?.artifact?.items ?? const [];
        final paths = runState?.artifact?.imagePaths ?? const [];
        return [
          Row(
            children: [
              Expanded(child: Text(l10n.workflowAutoSaveGallery, style: textTheme.bodySmall)),
              AppSwitch(
                value: node.autoSaveToGallery,
                onChanged: (v) =>
                    widget.workflowState.updateNodeConfig(node.id, {'autoSaveToGallery': v}),
              ),
            ],
          ),
          if (paths.length >= 2) ...[
            const SizedBox(height: AppSpace.s10),
            OutlinedButton.icon(
              icon: const Icon(Icons.compare_outlined, size: AppSize.iconMd),
              label: Text(l10n.workflowCompareSideBySide),
              onPressed: () {
                appState.workbenchUIState.sendToComparator(paths[0], isAfter: false);
                appState.workbenchUIState.sendToComparator(paths[1], isAfter: true);
                appState.setWorkbenchTab(1);
                appState.navigateToScreen(AppDestination.workbench.index);
              },
            ),
          ],
          if (paths.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            for (var i = 0; i < paths.length; i++) ...[
              _OutputItemCard(
                path: paths[i],
                modelLabel: i < items.length ? (items[i]['modelLabel']?.toString() ?? '') : '',
                durationMs: i < items.length ? (items[i]['durationMs'] as num?)?.toInt() : null,
                layerSetId: i < items.length ? items[i]['layerSetId']?.toString() : null,
                allPaths: paths,
                index: i,
                l10n: l10n,
              ),
              const SizedBox(height: AppSpace.s6),
            ],
          ],
        ];
    }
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
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '[${widget.index + 1}] ',
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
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
                  constraints: const BoxConstraints.tightFor(width: 22, height: 22),
                  padding: EdgeInsets.zero,
                  onPressed: widget.onMoveUp,
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_downward, size: AppSize.iconSm),
                  tooltip: l10n.moveDown,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(width: 22, height: 22),
                  padding: EdgeInsets.zero,
                  onPressed: widget.onMoveDown,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.s4),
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
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: SizedBox(
              width: 48,
              height: 48,
              child: File(path).existsSync()
                  ? Image.file(File(path), fit: BoxFit.cover, cacheWidth: 120)
                  : Icon(Icons.broken_image_outlined, color: scheme.outline),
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
              onPressed: () => openLayerCanvas(context, path),
            ),
          IconButton(
            icon: const Icon(Icons.fullscreen, size: AppSize.iconMd),
            tooltip: l10n.workflowPreviewResult,
            onPressed: () {
              final imgs = [for (final p in allPaths) AppImage.fromFile(File(p))];
              showMediaPreview(context, galleryImages: imgs, initialIndex: index);
            },
          ),
          IconButton(
            icon: const Icon(Icons.folder_open_outlined, size: AppSize.iconMd),
            tooltip: l10n.workflowOpenFolder,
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
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                emptyHint ?? l10n.workflowNoModelsHint,
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            TextButton(onPressed: onGoToModels, child: Text(l10n.workflowGoToModels)),
          ],
        ),
      );
    }

    final validValue = models.any((m) => m.id == selectedDbId) ? selectedDbId : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: AppSpace.s4),
        AppDropdown<int>(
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
            final match = models.cast<LLMModel?>().firstWhere(
              (m) => m?.id == id,
              orElse: () => null,
            );
            if (match != null) onChanged(match);
          },
        ),
      ],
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

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.workflow.name);
  }

  @override
  void didUpdateWidget(_WorkflowOverviewInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_nameCtrl.text.trim() != widget.workflow.name ||
        oldWidget.workflow.id != widget.workflow.id) {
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

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s16),
      children: [
        if (widget.onOverviewTabChanged != null) ...[
          AppSegmentedControl<int>(
            value: tab,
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
          const SizedBox(height: AppSpace.s16),
        ],
        if (tab == 1) ...[
          WorkflowBatchPanel(workflow: widget.workflow, workflowState: widget.workflowState),
        ] else ...[
          Text(
            l10n.workflowOverview,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpace.s10),
          AppTextField(
            controller: _nameCtrl,
            label: l10n.workflowNameLabel,
            onChanged: widget.workflowState.renameWorkflow,
          ),
          const SizedBox(height: AppSpace.s10),
          Row(
            children: [
              Text(
                l10n.workflowNodesCount(widget.workflow.nodes.length),
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(width: AppSpace.s10),
              Text(
                l10n.workflowEdgesCount(widget.workflow.edges.length),
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          AppSectionLabel(l10n.workflowValidation, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          if (issues.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpace.s10),
              decoration: BoxDecoration(
                color: semantic.successContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                l10n.workflowValidationOk,
                style: textTheme.labelSmall?.copyWith(color: semantic.onSuccessContainer),
              ),
            )
          else
            for (final issue in issues)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () {
                    if (issue.nodeId == null) return;
                    final node = widget.workflow.nodeById(issue.nodeId!);
                    if (node != null) {
                      widget.workflowState.selectNode(node.id);
                      widget.onFocusNode(node);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(AppSpace.s6),
                    decoration: BoxDecoration(
                      color: issue.isError ? scheme.errorContainer : semantic.warningContainer,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      _issueText(l10n, issue.code),
                      style: textTheme.labelSmall?.copyWith(
                        color: issue.isError
                            ? scheme.onErrorContainer
                            : semantic.onWarningContainer,
                      ),
                    ),
                  ),
                ),
              ),
          const SizedBox(height: AppSpace.s16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.upload_outlined, size: AppSize.iconSm),
                  label: Text(l10n.workflowExportJson),
                  onPressed: widget.onExportJson,
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.download_outlined, size: AppSize.iconSm),
                  label: Text(l10n.workflowImportJson),
                  onPressed: widget.onImportJson,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          AppSectionLabel(l10n.workflowRunHistory, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          if (widget.workflowState.runHistory.isEmpty)
            Text(
              l10n.workflowNoRunsYet,
              style: textTheme.bodySmall?.copyWith(color: scheme.outline),
            )
          else
            for (final run in widget.workflowState.runHistory.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s4),
                child: Container(
                  padding: const EdgeInsets.all(AppSpace.s6),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          workflowRunStatusLabel(l10n, run.status),
                          style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        l10n.workflowNodesProgress(run.completedCount, run.totalCount),
                        style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
