import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/constants.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../core/thumbnail_fit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../services/files/directory_access_service.dart';
import '../../../state/app_state.dart';
import '../../../state/gallery_state.dart';
import '../../../widgets/ui/app_action_target.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_search_field.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_snackbar.dart';
import 'workflow_gallery_grid.dart';
import 'workflow_gallery_rail.dart';
import 'workflow_gallery_selection.dart';

/// Opens the Workbench-style Gallery Image Picker in single-select mode.
///
/// Reads live collections directly from [GalleryState] without mutating
/// [GalleryState.viewMode] or [GalleryState.selectedImages]. Returns the chosen
/// local file path, or `null` if cancelled.
Future<String?> showWorkflowGalleryImagePicker(BuildContext context, {String? initialPath}) async {
  final picked = await _showPicker(
    context,
    multiSelect: false,
    initialPaths: initialPath != null && initialPath.isNotEmpty ? [initialPath] : const [],
  );
  return picked?.firstOrNull;
}

/// Opens the Workbench-style Gallery Image Picker in multi-select mode.
///
/// Reads live collections directly from [GalleryState] without mutating
/// [GalleryState.viewMode] or [GalleryState.selectedImages]. Returns the chosen
/// file paths in selection order, or `null` if cancelled.
Future<List<String>?> showWorkflowGalleryMultiImagePicker(
  BuildContext context, {
  List<String> initialPaths = const [],
}) {
  return _showPicker(context, multiSelect: true, initialPaths: initialPaths);
}

Future<List<String>?> _showPicker(
  BuildContext context, {
  required bool multiSelect,
  required List<String> initialPaths,
}) {
  final isMobile = Responsive.isMobile(context);
  if (isMobile) {
    final scheme = Theme.of(context).colorScheme;
    return showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: scheme.scrim,
      elevation: 0,
      builder: (_) =>
          _WorkflowGalleryPickerSheet(multiSelect: multiSelect, initialPaths: initialPaths),
    );
  }

  return showDialog<List<String>>(
    context: context,
    animationStyle: appDialogAnimation(context),
    builder: (_) =>
        _WorkflowGalleryPickerDialog(multiSelect: multiSelect, initialPaths: initialPaths),
  );
}

typedef _PickerGalleryInputs = ({
  List<AppImage> sources,
  List<AppImage> results,
  List<AppImage> workspace,
  List<String> sourceDirectories,
  bool isScanning,
});

_PickerGalleryInputs _selectGalleryInputs(GalleryState g) => (
  sources: g.galleryImages,
  results: g.processedImages,
  workspace: g.droppedImages,
  sourceDirectories: g.sourceDirectories,
  isScanning: g.isScanning,
);

List<AppImage> _imagesOnly(List<AppImage> items) => [
  for (final img in items)
    if (!AppConstants.isVideoFile(img.path)) img,
];

class _WorkflowGalleryPickerDialog extends StatelessWidget {
  const _WorkflowGalleryPickerDialog({required this.multiSelect, required this.initialPaths});

  final bool multiSelect;
  final List<String> initialPaths;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      maxWidth: 920,
      maxHeight: 680,
      divided: false,
      contentPadding: EdgeInsets.zero,
      content: _WorkflowGalleryPickerContent(
        multiSelect: multiSelect,
        initialPaths: initialPaths,
        isSheet: false,
      ),
    );
  }
}

class _WorkflowGalleryPickerSheet extends StatelessWidget {
  const _WorkflowGalleryPickerSheet({required this.multiSelect, required this.initialPaths});

  final bool multiSelect;
  final List<String> initialPaths;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        child: Material(
          color: scheme.surface,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s10, bottom: AppSpace.s4),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              Expanded(
                child: _WorkflowGalleryPickerContent(
                  multiSelect: multiSelect,
                  initialPaths: initialPaths,
                  isSheet: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkflowGalleryPickerContent extends StatefulWidget {
  const _WorkflowGalleryPickerContent({
    required this.multiSelect,
    required this.initialPaths,
    required this.isSheet,
  });

  final bool multiSelect;
  final List<String> initialPaths;
  final bool isSheet;

  @override
  State<_WorkflowGalleryPickerContent> createState() => _WorkflowGalleryPickerContentState();
}

class _WorkflowGalleryPickerContentState extends State<_WorkflowGalleryPickerContent> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  late WorkflowGallerySource _source;
  String? _selectedFolder;
  late final WorkflowGallerySelection _selection;
  List<String> get _selectedPaths => _selection.paths;
  bool _didPop = false;

  void _popWith(List<String>? result) {
    if (_didPop || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _didPop = true;
    Navigator.pop(context, result);
  }

  @override
  void initState() {
    super.initState();
    final gallery = context.read<GalleryState>();
    final sources = _imagesOnly(gallery.galleryImages);
    final results = _imagesOnly(gallery.processedImages);
    final workspace = _imagesOnly(gallery.droppedImages);

    final firstInitial = widget.initialPaths.where((p) => p.isNotEmpty).firstOrNull;
    if (firstInitial != null && results.any((img) => img.path == firstInitial)) {
      _source = WorkflowGallerySource.results;
    } else if (firstInitial != null && workspace.any((img) => img.path == firstInitial)) {
      _source = WorkflowGallerySource.workspace;
    } else if (sources.isNotEmpty) {
      _source = WorkflowGallerySource.sources;
    } else if (results.isNotEmpty) {
      _source = WorkflowGallerySource.results;
    } else if (workspace.isNotEmpty) {
      _source = WorkflowGallerySource.workspace;
    } else {
      _source = WorkflowGallerySource.sources;
    }

    _selection = WorkflowGallerySelection(widget.multiSelect, widget.initialPaths);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _setSource(WorkflowGallerySource next, [String? folder]) {
    if (_source == next && _selectedFolder == folder) return;
    setState(() {
      _source = next;
      _selectedFolder = folder;
    });
  }

  void _toggleSelection(String path) {
    final confirm = _selection.toggle(path, DateTime.now());
    if (confirm) {
      _popWith([path]);
    } else {
      setState(() {});
    }
  }

  Future<void> _pickFromDisk() async {
    try {
      final List<String> paths;
      if (widget.multiSelect) {
        final files = await FilePicker.pickFiles(type: FileType.image);
        paths = [
          for (final file in files)
            if (file.path != null && file.path!.isNotEmpty) file.path!,
        ];
      } else {
        final file = await FilePicker.pickFile(type: FileType.image);
        paths = [if (file?.path != null && file!.path!.isNotEmpty) file.path!];
      }
      if (paths.isEmpty || !mounted) return;
      _popWith(widget.multiSelect ? paths : [paths.first]);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  Future<void> _addSourceFolder() async {
    final l10n = AppLocalizations.of(context)!;
    final appState = context.read<AppState>();
    try {
      final selected = await DirectoryAccessService.instance.pickDirectory(
        dialogTitle: l10n.selectSourceDirectory,
      );
      if (selected == null || !mounted) return;
      await appState.addBaseDirectory(selected);
    } catch (error) {
      if (!mounted) return;
      AppSnackBar.error(context, error.toString());
    }
  }

  List<AppImage> _itemsForSource(_PickerGalleryInputs inputs, WorkflowGallerySource src) =>
      switch (src) {
        WorkflowGallerySource.sources => _imagesOnly(inputs.sources),
        WorkflowGallerySource.results => _imagesOnly(inputs.results),
        WorkflowGallerySource.workspace => _imagesOnly(inputs.workspace),
      };

  List<AppImage> _filterItems(List<AppImage> items) {
    final q = _searchQuery.trim().toLowerCase();
    return [
      for (final img in items)
        if ((_selectedFolder == null || p.dirname(img.path) == _selectedFolder) &&
            (q.isEmpty ||
                img.name.toLowerCase().contains(q) ||
                p.dirname(img.path).toLowerCase().contains(q)))
          img,
    ];
  }

  Map<String, int> _folderCounts(List<AppImage> items) {
    final counts = <String, int>{};
    for (final img in items) {
      final dir = p.dirname(img.path);
      counts[dir] = (counts[dir] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final galleryState = context.read<GalleryState>();
    final inputs = context.select<GalleryState, _PickerGalleryInputs>(_selectGalleryInputs);
    final thumbFit = context.select<AppState, ThumbnailFit>((s) => s.thumbnailFit);

    final sourceImages = _itemsForSource(inputs, WorkflowGallerySource.sources);
    final resultImages = _itemsForSource(inputs, WorkflowGallerySource.results);
    final workspaceImages = _itemsForSource(inputs, WorkflowGallerySource.workspace);
    final activeBase = _itemsForSource(inputs, _source);
    final filtered = _filterItems(activeBase);
    final sourceFolderCounts = _folderCounts(sourceImages);
    final resultFolderCounts = _folderCounts(resultImages);

    final title = widget.multiSelect
        ? l10n.workflowGalleryPickerMultiTitle
        : l10n.workflowGalleryPickerTitle;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = !widget.isSheet && constraints.maxWidth >= 680;
        final grid = buildWorkflowGalleryGrid(
          context,
          l10n: l10n,
          scheme: scheme,
          items: filtered,
          isScanning: inputs.isScanning,
          thumbFit: thumbFit,
          wide: wide,
          source: _source,
          shouldGroup:
              _source != WorkflowGallerySource.workspace &&
              _selectedFolder == null &&
              _searchQuery.trim().isEmpty,
          selection: _selection,
          pickFromDisk: _pickFromDisk,
          toggleSelection: _toggleSelection,
        );
        final activeFolderCounts = switch (_source) {
          WorkflowGallerySource.sources => sourceFolderCounts,
          WorkflowGallerySource.results => resultFolderCounts,
          WorkflowGallerySource.workspace => const <String, int>{},
        };
        final folderKeys = [
          ...activeFolderCounts.keys,
          if (_source == WorkflowGallerySource.sources)
            for (final d in inputs.sourceDirectories)
              if (!activeFolderCounts.containsKey(d)) d,
        ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              context,
              l10n: l10n,
              scheme: scheme,
              title: title,
              visibleCount: filtered.length,
              isScanning: inputs.isScanning,
              wide: wide,
              onRefresh: () {
                unawaited(
                  galleryState.refreshImages().catchError((Object error) {
                    if (mounted) AppSnackBar.error(this.context, error.toString());
                  }),
                );
              },
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            if (!wide) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s16,
                  AppSpace.s10,
                  AppSpace.s16,
                  AppSpace.s6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSegmentedControl<WorkflowGallerySource>(
                      value: _source,
                      style: AppSegmentStyle.raised,
                      compact: true,
                      expand: true,
                      tightLabels: true,
                      segments: [
                        AppSegment(
                          value: WorkflowGallerySource.sources,
                          label: '${l10n.sectionSources} (${sourceImages.length})',
                        ),
                        AppSegment(
                          value: WorkflowGallerySource.results,
                          label: '${l10n.sectionResults} (${resultImages.length})',
                        ),
                        AppSegment(
                          value: WorkflowGallerySource.workspace,
                          label: '${l10n.sectionWorkspace} (${workspaceImages.length})',
                        ),
                      ],
                      onChanged: _setSource,
                    ),
                    const SizedBox(height: AppSpace.s6),
                    AppSearchField(
                      controller: _searchCtrl,
                      hint: l10n.workflowGallerySearchHint,
                      compact: true,
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ],
                ),
              ),
              if (folderKeys.length > 1)
                SizedBox(
                  height: Responsive.isMobile(context)
                      ? AppSize.touch + AppSpace.s6
                      : AppSize.control + AppSpace.s4,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpace.s16, 0, AppSpace.s16, AppSpace.s6),
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FolderFilterPill(
                        label: l10n.allSources,
                        selected: _selectedFolder == null,
                        onTap: () => setState(() => _selectedFolder = null),
                      ),
                      for (final dir in folderKeys) ...[
                        const SizedBox(width: AppSpace.s6),
                        _FolderFilterPill(
                          label: p.basename(dir),
                          count: activeFolderCounts[dir] ?? 0,
                          selected: _selectedFolder == dir,
                          onTap: () => setState(() => _selectedFolder = dir),
                        ),
                      ],
                    ],
                  ),
                ),
              Divider(height: 1, color: scheme.outlineVariant),
            ],
            Expanded(
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        buildWorkflowGalleryRail(
                          context,
                          source: _source,
                          folder: _selectedFolder,
                          select: _setSource,
                          addSourceFolder: _addSourceFolder,
                          l10n: l10n,
                          scheme: scheme,
                          sourceCount: sourceImages.length,
                          resultCount: resultImages.length,
                          workspaceCount: workspaceImages.length,
                          sourceDirs: inputs.sourceDirectories,
                          sourceFolderCounts: sourceFolderCounts,
                          resultFolderCounts: resultFolderCounts,
                        ),
                        VerticalDivider(width: 1, color: scheme.outlineVariant),
                        Expanded(child: grid),
                      ],
                    )
                  : grid,
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            _buildFooter(context, l10n: l10n, scheme: scheme, wide: wide),
          ],
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required AppLocalizations l10n,
    required ColorScheme scheme,
    required String title,
    required int visibleCount,
    required bool isScanning,
    required bool wide,
    required VoidCallback onRefresh,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        wide ? AppSpace.s22 : AppSpace.s16,
        wide ? AppSpace.s16 : AppSpace.s6,
        wide ? AppSpace.s16 : AppSpace.s10,
        wide ? AppSpace.s16 : AppSpace.s10,
      ),
      child: Row(
        children: [
          Container(
            width: wide ? 40 : 32,
            height: wide ? 40 : 32,
            decoration: BoxDecoration(
              color: scheme.accentTint,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Icon(
              Icons.photo_library_outlined,
              size: wide ? AppSize.iconLg : AppSize.iconMd,
              color: scheme.onAccentTint,
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: wide ? textTheme.titleLarge : textTheme.titleMedium,
                ),
                Text(
                  l10n.workflowMuxImagesCount(visibleCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (wide) ...[
            SizedBox(
              width: 240,
              child: AppSearchField(
                controller: _searchCtrl,
                hint: l10n.workflowGallerySearchHint,
                compact: true,
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
          ],
          IconButton(
            icon: isScanning
                ? SizedBox(
                    width: AppSize.iconMd,
                    height: AppSize.iconMd,
                    child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
                  )
                : const Icon(Icons.refresh, size: AppSize.iconLg),
            tooltip: l10n.refresh,
            onPressed: isScanning ? null : onRefresh,
          ),
          IconButton(
            icon: const Icon(Icons.close, size: AppSize.iconLg),
            tooltip: l10n.close,
            onPressed: () => _popWith(null),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context, {
    required AppLocalizations l10n,
    required ColorScheme scheme,
    required bool wide,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final hasSelection = _selectedPaths.isNotEmpty;
    final confirmLabel = widget.multiSelect
        ? l10n.workflowGalleryAddSelected(_selectedPaths.length)
        : l10n.workflowGalleryUseSelected;

    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? AppSpace.s22 : AppSpace.s16,
            vertical: AppSpace.s10,
          ),
          child: Row(
            children: [
              AppButton(
                label: l10n.workflowPickFromFiles,
                icon: Icons.folder_open_outlined,
                variant: AppButtonVariant.secondary,
                size: wide ? AppButtonSize.normal : AppButtonSize.compact,
                minimumHeight: widget.isSheet ? AppSize.touch : null,
                onPressed: _pickFromDisk,
              ),
              if (wide && hasSelection) ...[
                const SizedBox(width: AppSpace.s10),
                if (!widget.multiSelect) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Image.file(
                        File(_selectedPaths.first),
                        fit: BoxFit.cover,
                        cacheWidth: 64,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: scheme.surfaceContainerHigh,
                          child: Icon(
                            Icons.broken_image_outlined,
                            size: AppSize.iconSm,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s6),
                ],
                Flexible(
                  child: Text(
                    widget.multiSelect
                        ? l10n.workflowGallerySelectedCount(_selectedPaths.length)
                        : p.basename(_selectedPaths.first),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
              const Spacer(),
              if (wide) ...[
                AppButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.text,
                  onPressed: () => _popWith(null),
                ),
                const SizedBox(width: AppSpace.s6),
              ],
              AppButton(
                label: confirmLabel,
                variant: AppButtonVariant.primary,
                size: wide ? AppButtonSize.normal : AppButtonSize.compact,
                minimumHeight: widget.isSheet ? AppSize.touch : null,
                onPressed: hasSelection ? () => _popWith(List<String>.of(_selectedPaths)) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderFilterPill extends StatelessWidget {
  const _FolderFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return AppActionTarget(
      label: label,
      selected: selected,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Container(
        height: Responsive.isMobile(context) ? AppSize.touch : AppSize.compact,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
        decoration: BoxDecoration(
          color: selected ? scheme.accentTint : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? scheme.onAccentTint : scheme.onSurface,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: AppSpace.s4),
              Text(
                '$count',
                style: textTheme.labelSmall?.mono.copyWith(
                  color: selected ? scheme.onAccentTint : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
