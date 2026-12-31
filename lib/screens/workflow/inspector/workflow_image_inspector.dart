import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_model_resolver.dart';
import '../../../services/workflow/workflow_process_policy.dart';
import '../../../state/app_state.dart';
import '../../../widgets/shell/app_destinations.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../workbench/widgets/generation_params/generation_param_panel.dart';
import '../../workbench/widgets/layers/layer_canvas_page.dart';
import 'workflow_inspector_fields.dart';

List<Widget> buildImageGenerateInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;
  final runState = inspection.workflowState.activeRun?.stateOf(node.id);
  final appState = context.read<AppState>();

  final imageModels = appState.imageModels;
  final selectedModel = resolveWorkflowModel(node, imageModels);
  final schema = selectedModel == null ? null : appState.generationSchemaForModel(selectedModel);
  final params = node.generationParams;
  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
          const SizedBox(height: AppSpace.s6),
          WorkflowModelDropdownField(
            label: l10n.workflowModel,
            models: imageModels,
            selectedDbId: selectedModel?.id ?? node.modelDbId,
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
            label: l10n.workflowAlias,
            child: AppTextField(
              controller: inspection.fields[InspectorField.alias],
              onChanged: (v) => inspection.workflowState.updateNodeConfig(node.id, {'alias': v}),
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          AppToggleRow(
            title: l10n.workflowStreaming,
            value: node.useStream,
            onChanged: (v) => inspection.workflowState.updateNodeConfig(node.id, {'useStream': v}),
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
                inspection.workflowState.updateNodeConfig(node.id, {
                  'params': {...params, key: value},
                });
              },
            ),
          ],
          if (runState?.status == WorkflowNodeStatus.failed) ...[
            const SizedBox(height: AppSpace.s10),
            WorkflowErrorBanner(message: runState?.errorMessage ?? l10n.workflowStatusFailed),
          ],
        ],
      ),
    ),
  ];
}

List<Widget> buildImageProcessInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final runState = inspection.workflowState.activeRun?.stateOf(node.id);
  final appState = context.read<AppState>();

  final op = node.processOperation;
  final channels = appState.allChannels;
  List<LLMModel> modelsFor(WorkflowImageProcessOperation operation) =>
      WorkflowProcessPolicy.eligibleModels(
        models: appState.imageModels,
        channels: channels,
        profileFor: appState.generationProfileFor,
        operation: operation,
      );
  final eligibleModels = modelsFor(op);
  final selectedModel = resolveWorkflowModel(node, eligibleModels);
  final selectedChannel = selectedModel == null
      ? null
      : channels.where((c) => c.id == selectedModel.channelId).firstOrNull;
  final usesNb3 =
      selectedModel != null &&
      selectedChannel != null &&
      WorkflowProcessPolicy.imageProcessUsesNb3Workspace(
        model: selectedModel,
        channel: selectedChannel,
        operation: op,
        generationProfile: appState.generationProfileFor(selectedModel.id),
      );
  final sizeOptions = op.sizes;
  final activeSize = node.processImageSize;
  final outPaths = runState?.artifact?.imagePaths ?? const [];
  final layerSetId = runState?.artifact?.layerSetId;
  return [
    WorkflowInspectorCard(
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
                final patch = WorkflowProcessPolicy.operationPatch(node, nextOp, modelsFor(nextOp));
                inspection.workflowState.updateNodeConfig(node.id, patch);
              },
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          WorkflowModelDropdownField(
            label: l10n.workflowModel,
            models: eligibleModels,
            selectedDbId: selectedModel?.id ?? node.modelDbId,
            emptyHint: l10n.workflowNoProcessModelsHint,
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
            label: l10n.workflowProcessSize,
            child: AppSegmentedControl<String>(
              value: activeSize,
              track: AppSegmentTrack.outlined,
              compact: true,
              expand: true,
              segments: [for (final s in sizeOptions) AppSegment(value: s, label: s)],
              onChanged: (v) =>
                  inspection.workflowState.updateNodeConfig(node.id, {'imageSize': v}),
            ),
          ),
          if (op == WorkflowImageProcessOperation.cutout) ...[
            const SizedBox(height: AppSpace.s10),
            AppLabelledField(
              size: AppFieldSize.regular,
              label: l10n.workflowProcessSubject,
              child: AppTextField(
                controller: inspection.fields[InspectorField.processSubject],
                hint: l10n.workflowProcessSubjectHint,
                onChanged: (v) =>
                    inspection.workflowState.updateNodeConfig(node.id, {'subject': v}),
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
                controller: inspection.fields[InspectorField.processSubjects],
                hint: l10n.workflowProcessSubjectsHint,
                maxLines: 5,
                minLines: 3,
                onChanged: (v) {
                  final list = WorkflowProcessPolicy.parseProcessSubjects(const [], v);
                  inspection.workflowState.updateNodeConfig(node.id, {'subjects': list});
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
                controller: inspection.fields[InspectorField.processCorrection],
                hint: l10n.workflowProcessCorrectionHint,
                maxLines: 3,
                minLines: 2,
                onChanged: (v) =>
                    inspection.workflowState.updateNodeConfig(node.id, {'correction': v}),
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
            WorkflowErrorBanner(message: runState?.errorMessage ?? l10n.workflowStatusFailed),
          ],
        ],
      ),
    ),
  ];
}
