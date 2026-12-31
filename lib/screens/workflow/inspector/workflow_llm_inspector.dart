import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_model_resolver.dart';
import '../../../state/app_state.dart';
import '../../../widgets/shell/app_destinations.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../../widgets/ui/app_text_field.dart';
import 'workflow_inspector_fields.dart';

List<Widget> buildLlmPromptInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;
  final semantic = context.semantic;
  final runState = inspection.workflowState.activeRun?.stateOf(node.id);
  final appState = context.read<AppState>();

  final chatModels = appState.chatModels;
  final isInactive = !node.enabled || inspection.workflowState.skippedNodeIds.contains(node.id);
  final isPaused = !isInactive && runState?.status == WorkflowNodeStatus.pausedForReview;
  final hasOutput = isPaused || (runState?.artifact?.text.isNotEmpty ?? false);
  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          WorkflowModelDropdownField(
            label: l10n.workflowModel,
            models: chatModels,
            selectedDbId: resolveWorkflowModel(node, chatModels)?.id,
            l10n: l10n,
            onChanged: (m) => inspection.workflowState.updateNodeConfig(node.id, {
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
              onChanged: (v) => inspection.workflowState.updateNodeConfig(node.id, {'mode': v}),
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          AppLabelledField(
            size: AppFieldSize.regular,
            label: l10n.workflowSystemPrompt,
            child: AppTextField(
              controller: inspection.fields[InspectorField.systemPrompt],
              maxLines: 4,
              minLines: 2,
              onChanged: (v) =>
                  inspection.workflowState.updateNodeConfig(node.id, {'systemPrompt': v}),
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          Divider(height: 1, color: scheme.outlineVariant),
          AppToggleRow(
            title: l10n.workflowPauseForReview,
            value: node.pauseForReview,
            onChanged: (v) =>
                inspection.workflowState.updateNodeConfig(node.id, {'pauseForReview': v}),
          ),
          if (node.llmMode == 'agent')
            AppToggleRow(
              title: l10n.workflowUseKnowledgeBase,
              value: node.useKnowledgeBase,
              onChanged: (v) =>
                  inspection.workflowState.updateNodeConfig(node.id, {'useKnowledgeBase': v}),
            ),
        ],
      ),
    ),
    if (hasOutput) ...[
      const SizedBox(height: AppSpace.s10),
      WorkflowInspectorCard(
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
                        style: textTheme.labelSmall?.copyWith(color: semantic.onWarningContainer),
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
                controller: inspection.fields[InspectorField.reviewDraft],
                enabled: isPaused || node.lockOverride,
                maxLines: 6,
                minLines: 4,
                onChanged: (v) {
                  if (node.lockOverride) {
                    inspection.workflowState.updateNodeConfig(node.id, {'manualPromptOverride': v});
                  } else if (isPaused) {
                    inspection.workflowState.setPausedReviewDraft(node.id, v);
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
                  inspection.workflowState.updateNodeConfig(node.id, {
                    'lockOverride': true,
                    'manualPromptOverride': inspection.fields[InspectorField.reviewDraft].text,
                  });
                } else {
                  if (isPaused) {
                    inspection.workflowState.setPausedReviewDraft(
                      node.id,
                      inspection.fields[InspectorField.reviewDraft].text,
                    );
                  }
                  inspection.workflowState.updateNodeConfig(node.id, {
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
                onPressed: () => inspection.workflowState.resumePausedNode(
                  node.id,
                  overridePrompt: inspection.fields[InspectorField.reviewDraft].text,
                  lockOverride: node.lockOverride,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  ];
}
