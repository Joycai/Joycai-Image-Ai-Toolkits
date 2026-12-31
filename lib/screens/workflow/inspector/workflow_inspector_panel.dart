import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../../widgets/ui/scroll_edge_fade.dart';
import '../nodes/workflow_node_card.dart';
import 'workflow_image_inspector.dart';
import 'workflow_input_inspector.dart';
import 'workflow_inspector_fields.dart';
import 'workflow_llm_inspector.dart';
import 'workflow_output_inspector.dart';
import 'workflow_overview_inspector.dart';
import 'workflow_port_binding_section.dart';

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
          : WorkflowOverviewInspector(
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
  final _fields = WorkflowInspectorFields();

  @override
  void initState() {
    super.initState();
    _fields.sync(widget.node, widget.workflowState);
  }

  @override
  void didUpdateWidget(_NodeInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    _fields.sync(widget.node, widget.workflowState);
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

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
          WorkflowInspectorCard(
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
                    controller: _fields[InspectorField.title],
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
          ..._buildTypeCards(context, node),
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

  List<Widget> _buildTypeCards(BuildContext context, WorkflowNode node) {
    final inspection = WorkflowInspection(widget.workflow, node, widget.workflowState, _fields);
    return switch (node.type) {
      WorkflowNodeType.imageInput => buildImageInputInspector(context, inspection),
      WorkflowNodeType.textInput => buildTextInputInspector(context, inspection),
      WorkflowNodeType.promptMerge => buildPromptMergeInspector(context, inspection),
      WorkflowNodeType.imageMux => buildImageMuxInspector(context, inspection),
      WorkflowNodeType.llmPrompt => buildLlmPromptInspector(context, inspection),
      WorkflowNodeType.imageGenerate => buildImageGenerateInspector(context, inspection),
      WorkflowNodeType.imageProcess => buildImageProcessInspector(context, inspection),
      WorkflowNodeType.outputPreview => buildOutputPreviewInspector(context, inspection),
    };
  }
}
