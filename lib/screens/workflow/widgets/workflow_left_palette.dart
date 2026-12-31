import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../services/workflow/workflow_templates.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/app_state.dart';
import '../../../state/gallery_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../nodes/workflow_node_card.dart';

/// Opaque warm-stone left sidebar: Nodes / Gallery Assets / Templates & Saved Workflows.
class WorkflowLeftPalette extends StatefulWidget {
  const WorkflowLeftPalette({
    super.key,
    required this.workflowState,
    required this.onWorkflowSwitched,
  });

  final WorkflowState workflowState;
  final VoidCallback onWorkflowSwitched;

  @override
  State<WorkflowLeftPalette> createState() => _WorkflowLeftPaletteState();
}

class _WorkflowLeftPaletteState extends State<WorkflowLeftPalette> {
  int _tab = 0;

  WorkflowTemplateLabels _labelsFor(AppLocalizations l10n, WorkflowTemplateId id) {
    final name = switch (id) {
      WorkflowTemplateId.cosplayDualSynthesis => l10n.workflowTemplateCosplay,
      WorkflowTemplateId.cosplaySynthesisAndProcess => l10n.workflowTemplateCosplayProcess,
      WorkflowTemplateId.multiModelBenchmark => l10n.workflowTemplateBenchmark,
      WorkflowTemplateId.blank => l10n.workflowTemplateBlank,
    };
    final desc = switch (id) {
      WorkflowTemplateId.cosplayDualSynthesis => l10n.workflowTemplateCosplayDesc,
      WorkflowTemplateId.cosplaySynthesisAndProcess => l10n.workflowTemplateCosplayProcessDesc,
      WorkflowTemplateId.multiModelBenchmark => l10n.workflowTemplateBenchmarkDesc,
      WorkflowTemplateId.blank => l10n.workflowTemplateBlankDesc,
    };
    return WorkflowTemplateLabels(
      name: name,
      description: desc,
      imageInputCharacter: '${l10n.workflowNodeImageInput} 1 · ${l10n.workflowRoleCharacter}',
      imageInputCostume: '${l10n.workflowNodeImageInput} 2 · ${l10n.workflowRoleCostume}',
      textInputTask: l10n.workflowNodeTextInput,
      llmPromptTitle: l10n.workflowNodeLlmPrompt,
      imageGenATitle: '${l10n.workflowNodeImageGenerate} A',
      imageGenBTitle: '${l10n.workflowNodeImageGenerate} B',
      outputPreviewTitle: l10n.workflowNodeOutputPreview,
      defaultCosplayInstruction: l10n.workflowDefaultCosplayInstruction,
      defaultBenchmarkInstruction: l10n.workflowDefaultBenchmarkInstruction,
      imageMuxTitle: l10n.workflowNodeImageMux,
      imageProcessTitle: '${l10n.workflowNodeImageProcess} · ${l10n.workflowProcessOpCutout}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpace.s10),
            child: AppSegmentedControl<int>(
              value: _tab,
              compact: true,
              expand: true,
              tightLabels: true,
              segments: [
                AppSegment(value: 0, label: l10n.workflowTabNodes),
                AppSegment(value: 1, label: l10n.workflowTabAssets),
                AppSegment(value: 2, label: l10n.workflowTabTemplates),
              ],
              onChanged: (v) => setState(() => _tab = v),
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: switch (_tab) {
              0 => _NodesTab(workflowState: widget.workflowState, l10n: l10n),
              1 => _AssetsTab(workflowState: widget.workflowState, l10n: l10n),
              _ => _TemplatesTab(
                workflowState: widget.workflowState,
                l10n: l10n,
                labelsFor: (id) => _labelsFor(l10n, id),
                onWorkflowSwitched: widget.onWorkflowSwitched,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _NodesTab extends StatelessWidget {
  const _NodesTab({required this.workflowState, required this.l10n});

  final WorkflowState workflowState;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final appState = context.read<AppState>();

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s10),
      children: [
        for (final type in WorkflowNodeType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s6),
            child: Material(
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.control),
                onTap: () {
                  final config = <String, dynamic>{};
                  if (type == WorkflowNodeType.llmPrompt) {
                    config['pauseForReview'] = true;
                    config['mode'] = 'agent';
                    final chat = appState.chatModels.firstOrNull;
                    if (chat?.id != null) {
                      config['modelDbId'] = chat!.id;
                      config['modelIdFallback'] = chat.modelId;
                    }
                  } else if (type == WorkflowNodeType.imageGenerate) {
                    final img = appState.imageModels.firstOrNull;
                    if (img?.id != null) {
                      config['modelDbId'] = img!.id;
                      config['modelIdFallback'] = img.modelId;
                    }
                  } else if (type == WorkflowNodeType.imageProcess) {
                    config['operation'] = WorkflowImageProcessOperation.cutout.name;
                    config['imageSize'] = '2K';
                    for (final model in appState.imageModels) {
                      final ch = appState.allChannels
                          .where((c) => c.id == model.channelId)
                          .firstOrNull;
                      if (ch == null) continue;
                      if (WorkflowValidator.supportsImageProcessOperation(
                        model: model,
                        channel: ch,
                        operation: WorkflowImageProcessOperation.cutout,
                        generationProfile: appState.generationProfileFor(model.id),
                      )) {
                        config['modelDbId'] = model.id;
                        config['modelIdFallback'] = model.modelId;
                        break;
                      }
                    }
                  }
                  workflowState.addNode(
                    type,
                    title: workflowNodeTypeLabel(l10n, type),
                    config: config,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s10,
                    vertical: AppSpace.s10,
                  ),
                  child: Row(
                    children: [
                      Icon(workflowNodeIcon(type), size: AppSize.iconLg, color: scheme.primary),
                      const SizedBox(width: AppSpace.s10),
                      Expanded(
                        child: Text(
                          workflowNodeTypeLabel(l10n, type),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Icon(Icons.add, size: AppSize.iconMd, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AssetsTab extends StatelessWidget {
  const _AssetsTab({required this.workflowState, required this.l10n});

  final WorkflowState workflowState;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final images = context.select<GalleryState, List<dynamic>>((g) => g.galleryImages);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (images.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Text(
            l10n.workflowAssetsEmpty,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(AppSpace.s10),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpace.s6,
        mainAxisSpacing: AppSpace.s6,
      ),
      itemCount: images.length > 40 ? 40 : images.length,
      itemBuilder: (context, index) {
        final img = images[index];
        final String path = img.path as String;
        final String name = img.name as String;
        return InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: () {
            final selected = workflowState.selectedNode;
            if (selected != null && selected.type == WorkflowNodeType.imageInput) {
              workflowState.updateNodeConfig(selected.id, {'imagePath': path});
            } else {
              workflowState.addNode(
                WorkflowNodeType.imageInput,
                title: name,
                config: {'imagePath': path},
              );
            }
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: scheme.surfaceContainerHigh),
                if (File(path).existsSync())
                  Image.file(File(path), fit: BoxFit.cover, cacheWidth: 180)
                else
                  Icon(Icons.broken_image_outlined, color: scheme.outline),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    color: AppOverlay.imagePlate,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 2),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(color: AppOverlay.onImagePlate),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TemplatesTab extends StatelessWidget {
  const _TemplatesTab({
    required this.workflowState,
    required this.l10n,
    required this.labelsFor,
    required this.onWorkflowSwitched,
  });

  final WorkflowState workflowState;
  final AppLocalizations l10n;
  final WorkflowTemplateLabels Function(WorkflowTemplateId) labelsFor;
  final VoidCallback onWorkflowSwitched;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final appState = context.read<AppState>();
    final saved = workflowState.workflows;
    final activeId = workflowState.activeWorkflow?.id;

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s10),
      children: [
        AppSectionLabel(l10n.workflowSavedWorkflows, padding: EdgeInsets.zero),
        const SizedBox(height: AppSpace.s6),
        for (final doc in saved)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: Material(
              color: doc.id == activeId ? scheme.accentTint : scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                side: BorderSide(
                  color: doc.id == activeId ? scheme.primary : scheme.outlineVariant,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                onTap: () async {
                  await workflowState.selectWorkflow(doc.id);
                  if (!context.mounted) return;
                  onWorkflowSwitched();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s10,
                    vertical: AppSpace.s6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: doc.id == activeId ? scheme.onAccentTint : scheme.onSurface,
                              ),
                            ),
                            Text(
                              l10n.workflowNodesCount(doc.nodes.length),
                              style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      if (saved.length > 1)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: AppSize.iconMd),
                          tooltip: l10n.delete,
                          constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                          padding: EdgeInsets.zero,
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AppDialog(
                                title: l10n.workflowDeleteConfirmTitle,
                                content: Text(l10n.workflowDeleteConfirmBody),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text(l10n.cancel),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: Text(l10n.delete),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                            await workflowState.deleteWorkflow(doc.id);
                            if (!context.mounted) return;
                            onWorkflowSwitched();
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpace.s16),
        AppSectionLabel(l10n.workflowNewFromTemplate, padding: EdgeInsets.zero),
        const SizedBox(height: AppSpace.s6),
        for (final id in WorkflowTemplateId.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s6),
            child: Material(
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.control),
                onTap: () async {
                  final processModels = <LLMModel>[
                    for (final model in appState.imageModels)
                      if (appState.allChannels.any(
                        (ch) =>
                            ch.id == model.channelId &&
                            WorkflowValidator.supportsImageProcessOperation(
                              model: model,
                              channel: ch,
                              operation: WorkflowImageProcessOperation.cutout,
                              generationProfile: appState.generationProfileFor(model.id),
                            ),
                      ))
                        model,
                  ];
                  await workflowState.createFromTemplate(
                    id,
                    labels: labelsFor(id),
                    chatModels: appState.chatModels,
                    imageModels: appState.imageModels,
                    imageProcessModels: processModels,
                  );
                  if (!context.mounted) return;
                  onWorkflowSwitched();
                },
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        labelsFor(id).name,
                        style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        labelsFor(id).description,
                        style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
