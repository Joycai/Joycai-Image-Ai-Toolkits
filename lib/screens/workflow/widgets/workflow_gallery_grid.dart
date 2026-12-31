import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/design_tokens.dart';
import '../../../core/thumbnail_fit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../widgets/files/folder_group_header.dart';
import '../../../widgets/media/media_preview_dialog.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_empty_state.dart';
import '../../../widgets/ui/scroll_edge_fade.dart';
import 'workflow_gallery_selection.dart';
import 'workflow_gallery_tile.dart';

Widget buildWorkflowGalleryGrid(
  BuildContext context, {
  required AppLocalizations l10n,
  required ColorScheme scheme,
  required WorkflowGallerySource source,
  required bool shouldGroup,
  required WorkflowGallerySelection selection,
  required VoidCallback pickFromDisk,
  required ValueChanged<String> toggleSelection,
  required List<AppImage> items,
  required bool isScanning,
  required ThumbnailFit thumbFit,
  required bool wide,
}) {
  if (items.isEmpty) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s22),
        child: isScanning
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 3, color: scheme.primary),
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    l10n.galleryScanning,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              )
            : AppEmptyState(
                icon: Icons.photo_library_outlined,
                label: source == WorkflowGallerySource.results
                    ? l10n.noResultsYet
                    : l10n.noImagesFound,
                description: l10n.workflowGalleryEmptyHint,
                action: AppButton(
                  label: l10n.workflowPickFromFiles,
                  icon: Icons.folder_open_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: pickFromDisk,
                ),
              ),
      ),
    );
  }

  final grouped = <String, List<AppImage>>{};
  if (shouldGroup) {
    for (final img in items) {
      grouped.putIfAbsent(p.dirname(img.path), () => []).add(img);
    }
  }
  final showHeaders = shouldGroup && grouped.length > 1;
  final sortedFolders = showHeaders
      ? (grouped.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())))
      : const <String>[''];
  final globalIndex = {for (var i = 0; i < items.length; i++) items[i].path: i};

  return ScrollEdgeFade(
    child: CustomScrollView(
      slivers: [
        for (final folder in sortedFolders) ...[
          if (showHeaders)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.s10),
                child: FolderGroupHeader(path: folder, count: grouped[folder]!.length),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.all(wide ? AppSpace.s16 : AppSpace.s10),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: wide ? 152 : 124,
                crossAxisSpacing: AppSpace.s10,
                mainAxisSpacing: AppSpace.s10,
                childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final groupItems = showHeaders ? grouped[folder]! : items;
                  final image = groupItems[index];
                  final selIdx = selection.paths.indexOf(image.path);
                  final isSelected = selIdx >= 0;
                  return WorkflowGalleryTile(
                    key: ValueKey('picker_tile_${image.path}'),
                    image: image,
                    thumbFit: thumbFit,
                    selected: isSelected,
                    selectionOrdinal: selection.multiSelect && isSelected ? selIdx + 1 : null,
                    onTap: () => toggleSelection(image.path),
                    onPreview: () => showMediaPreview(
                      context,
                      galleryImages: items,
                      initialIndex: globalIndex[image.path] ?? 0,
                    ),
                  );
                },
                childCount: showHeaders ? grouped[folder]!.length : items.length,
                addAutomaticKeepAlives: false,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
