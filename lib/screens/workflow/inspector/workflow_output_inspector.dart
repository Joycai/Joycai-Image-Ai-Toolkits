import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/file_utils.dart';
import '../../../core/responsive.dart';
import '../../../core/workbench_tab.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../state/app_state.dart';
import '../../../widgets/media/media_preview_dialog.dart';
import '../../../widgets/shell/app_destinations.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../workbench/widgets/layers/layer_canvas_page.dart';
import 'workflow_inspector_fields.dart';

List<Widget> buildOutputPreviewInspector(BuildContext context, WorkflowInspection inspection) {
  final node = inspection.node;
  final l10n = AppLocalizations.of(context)!;
  final runState = inspection.workflowState.activeRun?.stateOf(node.id);
  final appState = context.read<AppState>();

  final items = runState?.artifact?.items ?? const [];
  final paths = runState?.artifact?.imagePaths ?? const [];
  return [
    WorkflowInspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionLabel(l10n.workflowInspectorNodeSettings, padding: EdgeInsets.zero),
          AppToggleRow(
            title: l10n.workflowAutoSaveGallery,
            value: node.autoSaveToGallery,
            onChanged: (v) =>
                inspection.workflowState.updateNodeConfig(node.id, {'autoSaveToGallery': v}),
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
                appState.setWorkbenchTab(WorkbenchTab.comparator);
                appState.navigateToScreen(AppDestination.workbench.index);
              },
            ),
          ],
        ],
      ),
    ),
    if (paths.isNotEmpty) ...[
      const SizedBox(height: AppSpace.s10),
      WorkflowInspectorCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionLabel(l10n.workflowInspectorOutputSection, padding: EdgeInsets.zero),
            const SizedBox(height: AppSpace.s6),
            for (var i = 0; i < paths.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpace.s6),
              _OutputItemCard(
                path: paths[i],
                modelLabel: i < items.length ? (items[i]['modelLabel']?.toString() ?? '') : '',
                durationMs: i < items.length ? (items[i]['durationMs'] as num?)?.toInt() : null,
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
