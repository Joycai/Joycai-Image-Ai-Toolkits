import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../widgets/ui/app_action_target.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_section_label.dart';
import 'workflow_gallery_selection.dart';

Widget buildWorkflowGalleryRail(
  BuildContext context, {
  required AppLocalizations l10n,
  required ColorScheme scheme,
  required WorkflowGallerySource source,
  required String? folder,
  required void Function(WorkflowGallerySource, String?) select,
  required VoidCallback addSourceFolder,
  required int sourceCount,
  required int resultCount,
  required int workspaceCount,
  required List<String> sourceDirs,
  required Map<String, int> sourceFolderCounts,
  required Map<String, int> resultFolderCounts,
}) {
  final sourceFolders = <String>{...sourceDirs, ...sourceFolderCounts.keys}.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  final resultFolders = resultFolderCounts.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  return SizedBox(
    width: 204,
    child: ColoredBox(
      color: scheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.s10),
        children: [
          AppSectionLabel(l10n.sectionSources, padding: const EdgeInsets.only(bottom: 4)),
          _RailItem(
            icon: Icons.photo_library_outlined,
            label: l10n.allSources,
            count: sourceCount,
            selected: source == WorkflowGallerySource.sources && folder == null,
            onTap: () => select(WorkflowGallerySource.sources, null),
          ),
          for (final dir in sourceFolders)
            _RailItem(
              icon: Icons.folder_outlined,
              label: p.basename(dir),
              tooltip: dir,
              count: sourceFolderCounts[dir] ?? 0,
              indent: true,
              selected: source == WorkflowGallerySource.sources && folder == dir,
              onTap: () => select(WorkflowGallerySource.sources, dir),
            ),
          const SizedBox(height: AppSpace.s6),
          AppButton(
            label: l10n.addFolder,
            icon: Icons.create_new_folder_outlined,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.compact,
            accentLabel: true,
            fullWidth: true,
            onPressed: addSourceFolder,
          ),
          const SizedBox(height: AppSpace.s16),
          AppSectionLabel(l10n.sectionResults, padding: const EdgeInsets.only(bottom: 4)),
          _RailItem(
            icon: Icons.auto_awesome_motion_outlined,
            label: l10n.allResults,
            count: resultCount,
            selected: source == WorkflowGallerySource.results && folder == null,
            onTap: () => select(WorkflowGallerySource.results, null),
          ),
          for (final dir in resultFolders)
            _RailItem(
              icon: Icons.folder_outlined,
              label: p.basename(dir),
              tooltip: dir,
              count: resultFolderCounts[dir] ?? 0,
              indent: true,
              selected: source == WorkflowGallerySource.results && folder == dir,
              onTap: () => select(WorkflowGallerySource.results, dir),
            ),
          const SizedBox(height: AppSpace.s16),
          AppSectionLabel(l10n.sectionWorkspace, padding: const EdgeInsets.only(bottom: 4)),
          _RailItem(
            icon: Icons.inbox_outlined,
            label: l10n.tempWorkspace,
            count: workspaceCount,
            selected: source == WorkflowGallerySource.workspace,
            onTap: () => select(WorkflowGallerySource.workspace, null),
          ),
        ],
      ),
    ),
  );
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.indent = false,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final bool indent;
  final String? tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: AppActionTarget(
        label: label,
        selected: selected,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Container(
          height: AppSize.control,
          padding: EdgeInsets.fromLTRB(indent ? AppSpace.s22 : AppSpace.s10, 0, AppSpace.s10, 0),
          decoration: BoxDecoration(
            color: selected ? scheme.accentTint : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: AppSize.iconMd,
                color: selected ? scheme.onAccentTint : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? scheme.onAccentTint : scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s4),
              Text(
                '$count',
                style: textTheme.labelSmall?.mono.copyWith(
                  color: selected ? scheme.onAccentTint : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? row : Tooltip(message: tooltip!, child: row);
  }
}
