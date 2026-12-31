import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../../widgets/ui/scroll_edge_fade.dart';
import 'workflow_batch_panel.dart';
import 'workflow_inspector_fields.dart';
import 'workflow_run_status.dart';

class WorkflowOverviewInspector extends StatefulWidget {
  const WorkflowOverviewInspector({
    super.key,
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
  State<WorkflowOverviewInspector> createState() => _WorkflowOverviewInspectorState();
}

class _WorkflowOverviewInspectorState extends State<WorkflowOverviewInspector> {
  late TextEditingController _nameCtrl;
  bool _nameHasFocus = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.workflow.name);
  }

  @override
  void didUpdateWidget(WorkflowOverviewInspector oldWidget) {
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
      syncWorkflowField(_nameCtrl, widget.workflow.name);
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
            WorkflowInspectorCard(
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
                          syncWorkflowField(_nameCtrl, widget.workflow.name);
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
            WorkflowInspectorCard(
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
            WorkflowInspectorCard(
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
