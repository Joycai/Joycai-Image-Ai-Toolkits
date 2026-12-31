import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../services/workflow/workflow_templates.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/app_state.dart';
import '../../../state/gallery_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/glass/app_glass_menu.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../nodes/workflow_node_card.dart';
import 'workflow_gallery_picker.dart';
import 'workflow_lifecycle_menus.dart';

/// Opaque warm-stone left sidebar: Nodes / Gallery Assets / Templates & Saved Workflows.
class WorkflowLeftPalette extends StatefulWidget {
  const WorkflowLeftPalette({
    super.key,
    required this.workflowState,
    required this.onWorkflowSwitched,
    this.onImportJson,
  });

  final WorkflowState workflowState;
  final VoidCallback onWorkflowSwitched;
  final VoidCallback? onImportJson;

  @override
  State<WorkflowLeftPalette> createState() => _WorkflowLeftPaletteState();
}

class _WorkflowLeftPaletteState extends State<WorkflowLeftPalette> {
  int _tab = 0;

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
              compact: !Responsive.isMobile(context),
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
                onImportJson: widget.onImportJson,
                onWorkflowSwitched: widget.onWorkflowSwitched,
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Categories used to group nodes in the left palette's Nodes tab.
enum WorkflowNodeCategory { input, prompt, image, output }

/// Canonical grouping of every [WorkflowNodeType] in the left palette.
const Map<WorkflowNodeCategory, List<WorkflowNodeType>> workflowNodePaletteGroups = {
  WorkflowNodeCategory.input: [WorkflowNodeType.imageInput, WorkflowNodeType.textInput],
  WorkflowNodeCategory.prompt: [WorkflowNodeType.promptMerge, WorkflowNodeType.llmPrompt],
  WorkflowNodeCategory.image: [
    WorkflowNodeType.imageMux,
    WorkflowNodeType.imageGenerate,
    WorkflowNodeType.imageProcess,
  ],
  WorkflowNodeCategory.output: [WorkflowNodeType.outputPreview],
};

String _nodeCategoryLabel(AppLocalizations l10n, WorkflowNodeCategory category) =>
    switch (category) {
      WorkflowNodeCategory.input => l10n.workflowNodeGroupInput,
      WorkflowNodeCategory.prompt => l10n.workflowNodeGroupPrompt,
      WorkflowNodeCategory.image => l10n.workflowNodeGroupImage,
      WorkflowNodeCategory.output => l10n.workflowNodeGroupOutput,
    };

class _NodesTab extends StatelessWidget {
  const _NodesTab({required this.workflowState, required this.l10n});

  final WorkflowState workflowState;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final appState = context.read<AppState>();
    final isMobile = Responsive.isMobile(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s10),
      children: [
        for (final (groupIndex, category) in WorkflowNodeCategory.values.indexed) ...[
          if (groupIndex > 0) const SizedBox(height: AppSpace.s10),
          AppSectionLabel(
            _nodeCategoryLabel(l10n, category),
            padding: const EdgeInsets.only(bottom: AppSpace.s6),
          ),
          for (final type in workflowNodePaletteGroups[category] ?? const <WorkflowNodeType>[])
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
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: isMobile ? AppSize.touch : 0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s10,
                        vertical: AppSpace.s10,
                      ),
                      child: Row(
                        children: [
                          Builder(
                            builder: (context) {
                              final roleColors = workflowNodeRoleColors(context, type);
                              return Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: roleColors.bg,
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                ),
                                child: Icon(
                                  workflowNodeIcon(type),
                                  size: AppSize.iconMd,
                                  color: roleColors.fg,
                                ),
                              );
                            },
                          ),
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
            ),
        ],
      ],
    );
  }
}

class _AssetsTab extends StatefulWidget {
  const _AssetsTab({required this.workflowState, required this.l10n});

  final WorkflowState workflowState;
  final AppLocalizations l10n;

  @override
  State<_AssetsTab> createState() => _AssetsTabState();
}

class _AssetsTabState extends State<_AssetsTab> {
  int _sourceTab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final workflowState = widget.workflowState;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final list = context.select<GalleryState, List<AppImage>>(
      (g) => switch (_sourceTab) {
        1 => g.processedImages,
        2 => g.droppedImages,
        _ => g.galleryImages,
      },
    );
    final images = [
      for (final img in list)
        if (!AppConstants.isVideoFile(img.path)) img,
    ];

    void applyPath(String path, {String? title}) {
      final selected = workflowState.selectedNode;
      if (selected != null && selected.type == WorkflowNodeType.imageInput) {
        workflowState.updateNodeConfig(selected.id, {'imagePath': path});
      } else {
        workflowState.addNode(
          WorkflowNodeType.imageInput,
          title: title ?? path,
          config: {'imagePath': path},
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s10, AppSpace.s10, AppSpace.s10, AppSpace.s6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSegmentedControl<int>(
                value: _sourceTab,
                style: AppSegmentStyle.raised,
                compact: !Responsive.isMobile(context),
                expand: true,
                tightLabels: true,
                segments: [
                  AppSegment(value: 0, label: l10n.sectionSources),
                  AppSegment(value: 1, label: l10n.sectionResults),
                  AppSegment(value: 2, label: l10n.sectionWorkspace),
                ],
                onChanged: (v) => setState(() => _sourceTab = v),
              ),
              const SizedBox(height: AppSpace.s6),
              AppButton(
                icon: Icons.photo_library_outlined,
                label: l10n.workflowPickFromGallery,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                minimumHeight: Responsive.isMobile(context) ? AppSize.touch : null,
                fullWidth: true,
                onPressed: () async {
                  final capturedWorkflowId = workflowState.activeWorkflow?.id;
                  final picked = await showWorkflowGalleryImagePicker(context);
                  if (picked != null &&
                      picked.isNotEmpty &&
                      mounted &&
                      workflowState.activeWorkflow?.id == capturedWorkflowId) {
                    applyPath(picked, title: p.basename(picked));
                  }
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: images.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s16),
                    child: Text(
                      l10n.workflowAssetsEmpty,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s10,
                    AppSpace.s4,
                    AppSpace.s10,
                    AppSpace.s10,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpace.s6,
                    mainAxisSpacing: AppSpace.s6,
                  ),
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    final img = images[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      onTap: () => applyPath(img.path, title: img.name),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.control),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: scheme.surfaceContainerHigh),
                            if (File(img.path).existsSync())
                              Image.file(
                                File(img.path),
                                fit: BoxFit.cover,
                                cacheWidth: 180,
                                errorBuilder: (_, _, _) =>
                                    Icon(Icons.broken_image_outlined, color: scheme.outline),
                              )
                            else
                              Icon(Icons.broken_image_outlined, color: scheme.outline),
                            Positioned(
                              left: AppSpace.s4,
                              right: AppSpace.s4,
                              bottom: AppSpace.s4,
                              child: Align(
                                alignment: Alignment.bottomLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppOverlay.imagePlate,
                                    borderRadius: BorderRadius.circular(AppRadius.xs),
                                  ),
                                  child: Text(
                                    img.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppOverlay.onImagePlate,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _TemplatesTab extends StatelessWidget {
  const _TemplatesTab({
    required this.workflowState,
    required this.l10n,
    required this.onWorkflowSwitched,
    this.onImportJson,
  });

  final WorkflowState workflowState;
  final AppLocalizations l10n;
  final VoidCallback onWorkflowSwitched;
  final VoidCallback? onImportJson;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final saved = workflowState.workflows;
    final activeId = workflowState.activeWorkflow?.id;

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s10),
      children: [
        Row(
          children: [
            Expanded(child: AppSectionLabel(l10n.workflowSavedWorkflows, padding: EdgeInsets.zero)),
            Builder(
              builder: (btnCtx) => AppButton(
                label: l10n.workflowNew,
                icon: Icons.add,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                minimumHeight: Responsive.isMobile(context) ? AppSize.touch : null,
                onPressed: () => showWorkflowNewMenu(
                  btnCtx,
                  workflowState: workflowState,
                  onImportJson: onImportJson,
                  onWorkflowSwitched: onWorkflowSwitched,
                  alignEnd: true,
                ),
              ),
            ),
          ],
        ),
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
                      Builder(
                        builder: (menuAnchor) => IconButton(
                          icon: const Icon(Icons.more_horiz, size: AppSize.iconMd),
                          tooltip: l10n.more,
                          constraints: BoxConstraints.tightFor(
                            width: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                            height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => showAppGlassMenuBelow(
                            menuAnchor,
                            width: 210,
                            entries: [
                              AppGlassMenuItem(
                                icon: Icons.edit_outlined,
                                label: l10n.workflowRename,
                                onSelected: () =>
                                    performRenameWorkflowDialog(context, workflowState, doc),
                              ),
                              AppGlassMenuItem(
                                icon: Icons.content_copy_outlined,
                                label: l10n.workflowDuplicate,
                                onSelected: () => performDuplicateWorkflow(
                                  context,
                                  workflowState,
                                  doc,
                                  onSwitched: onWorkflowSwitched,
                                ),
                              ),
                              AppGlassMenuItem(
                                icon: Icons.upload_outlined,
                                label: l10n.workflowExportJson,
                                onSelected: () => performExportWorkflowDoc(context, doc),
                              ),
                              const AppGlassMenuDivider(),
                              AppGlassMenuItem(
                                icon: Icons.delete_outline,
                                label: l10n.workflowDeleteCurrent,
                                danger: true,
                                onSelected: () => performDeleteWorkflow(
                                  context,
                                  workflowState,
                                  doc,
                                  onSwitched: onWorkflowSwitched,
                                ),
                              ),
                            ],
                          ),
                        ),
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
                onTap: () => performCreateFromTemplate(
                  context,
                  workflowState,
                  id,
                  onSwitched: onWorkflowSwitched,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workflowTemplateLabelsFor(l10n, id).name,
                        style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        workflowTemplateLabelsFor(l10n, id).description,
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
