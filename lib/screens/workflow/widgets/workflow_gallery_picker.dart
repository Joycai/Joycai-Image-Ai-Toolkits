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
import '../../../core/thumbnail_decode.dart';
import '../../../core/thumbnail_fit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../services/files/directory_access_service.dart';
import '../../../services/media/image_metadata_service.dart';
import '../../../state/app_state.dart';
import '../../../state/gallery_state.dart';
import '../../../widgets/files/file_visuals.dart';
import '../../../widgets/files/folder_group_header.dart';
import '../../../widgets/ui/app_action_target.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_empty_state.dart';
import '../../../widgets/ui/app_search_field.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/scroll_edge_fade.dart';
import '../../workbench/widgets/preview/media_preview_dialog.dart';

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

/// Which gallery collection the picker is currently browsing (kept local so
/// [GalleryState.viewMode] in the Workbench is never mutated).
enum _PickerSource { sources, results, workspace }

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
  late _PickerSource _source;
  String? _selectedFolder;
  final List<String> _selectedPaths = [];
  String? _lastTapPath;
  DateTime? _lastTapAt;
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
      _source = _PickerSource.results;
    } else if (firstInitial != null && workspace.any((img) => img.path == firstInitial)) {
      _source = _PickerSource.workspace;
    } else if (sources.isNotEmpty) {
      _source = _PickerSource.sources;
    } else if (results.isNotEmpty) {
      _source = _PickerSource.results;
    } else if (workspace.isNotEmpty) {
      _source = _PickerSource.workspace;
    } else {
      _source = _PickerSource.sources;
    }

    for (final path in widget.initialPaths) {
      if (path.isNotEmpty && !_selectedPaths.contains(path)) {
        _selectedPaths.add(path);
        if (!widget.multiSelect) break;
      }
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _setSource(_PickerSource next) {
    if (_source == next && _selectedFolder == null) return;
    setState(() {
      _source = next;
      _selectedFolder = null;
    });
  }

  void _toggleSelection(String path) {
    if (!widget.multiSelect) {
      final now = DateTime.now();
      final isQuickRepeat =
          _lastTapPath == path &&
          _lastTapAt != null &&
          now.difference(_lastTapAt!) < const Duration(milliseconds: 350) &&
          _selectedPaths.length == 1 &&
          _selectedPaths.first == path;
      _lastTapPath = path;
      _lastTapAt = now;
      if (isQuickRepeat) {
        _popWith([path]);
        return;
      }
    }
    setState(() {
      if (widget.multiSelect) {
        if (_selectedPaths.contains(path)) {
          _selectedPaths.remove(path);
        } else {
          _selectedPaths.add(path);
        }
      } else {
        _selectedPaths
          ..clear()
          ..add(path);
      }
    });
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

  List<AppImage> _itemsForSource(_PickerGalleryInputs inputs, _PickerSource src) => switch (src) {
    _PickerSource.sources => _imagesOnly(inputs.sources),
    _PickerSource.results => _imagesOnly(inputs.results),
    _PickerSource.workspace => _imagesOnly(inputs.workspace),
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

    final sourceImages = _itemsForSource(inputs, _PickerSource.sources);
    final resultImages = _itemsForSource(inputs, _PickerSource.results);
    final workspaceImages = _itemsForSource(inputs, _PickerSource.workspace);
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
        final activeFolderCounts = switch (_source) {
          _PickerSource.sources => sourceFolderCounts,
          _PickerSource.results => resultFolderCounts,
          _PickerSource.workspace => const <String, int>{},
        };
        final folderKeys = [
          ...activeFolderCounts.keys,
          if (_source == _PickerSource.sources)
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
                    AppSegmentedControl<_PickerSource>(
                      value: _source,
                      style: AppSegmentStyle.raised,
                      compact: true,
                      expand: true,
                      tightLabels: true,
                      segments: [
                        AppSegment(
                          value: _PickerSource.sources,
                          label: '${l10n.sectionSources} (${sourceImages.length})',
                        ),
                        AppSegment(
                          value: _PickerSource.results,
                          label: '${l10n.sectionResults} (${resultImages.length})',
                        ),
                        AppSegment(
                          value: _PickerSource.workspace,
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
                        _buildSideRail(
                          context,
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
                        Expanded(
                          child: _buildGrid(
                            context,
                            l10n: l10n,
                            scheme: scheme,
                            items: filtered,
                            isScanning: inputs.isScanning,
                            thumbFit: thumbFit,
                            wide: true,
                          ),
                        ),
                      ],
                    )
                  : _buildGrid(
                      context,
                      l10n: l10n,
                      scheme: scheme,
                      items: filtered,
                      isScanning: inputs.isScanning,
                      thumbFit: thumbFit,
                      wide: false,
                    ),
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

  Widget _buildSideRail(
    BuildContext context, {
    required AppLocalizations l10n,
    required ColorScheme scheme,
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
              selected: _source == _PickerSource.sources && _selectedFolder == null,
              onTap: () => _setSource(_PickerSource.sources),
            ),
            for (final dir in sourceFolders)
              _RailItem(
                icon: Icons.folder_outlined,
                label: p.basename(dir),
                tooltip: dir,
                count: sourceFolderCounts[dir] ?? 0,
                indent: true,
                selected: _source == _PickerSource.sources && _selectedFolder == dir,
                onTap: () => setState(() {
                  _source = _PickerSource.sources;
                  _selectedFolder = dir;
                }),
              ),
            const SizedBox(height: AppSpace.s6),
            AppButton(
              label: l10n.addFolder,
              icon: Icons.create_new_folder_outlined,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.compact,
              accentLabel: true,
              fullWidth: true,
              onPressed: _addSourceFolder,
            ),
            const SizedBox(height: AppSpace.s16),
            AppSectionLabel(l10n.sectionResults, padding: const EdgeInsets.only(bottom: 4)),
            _RailItem(
              icon: Icons.auto_awesome_motion_outlined,
              label: l10n.allResults,
              count: resultCount,
              selected: _source == _PickerSource.results && _selectedFolder == null,
              onTap: () => _setSource(_PickerSource.results),
            ),
            for (final dir in resultFolders)
              _RailItem(
                icon: Icons.folder_outlined,
                label: p.basename(dir),
                tooltip: dir,
                count: resultFolderCounts[dir] ?? 0,
                indent: true,
                selected: _source == _PickerSource.results && _selectedFolder == dir,
                onTap: () => setState(() {
                  _source = _PickerSource.results;
                  _selectedFolder = dir;
                }),
              ),
            const SizedBox(height: AppSpace.s16),
            AppSectionLabel(l10n.sectionWorkspace, padding: const EdgeInsets.only(bottom: 4)),
            _RailItem(
              icon: Icons.inbox_outlined,
              label: l10n.tempWorkspace,
              count: workspaceCount,
              selected: _source == _PickerSource.workspace,
              onTap: () => _setSource(_PickerSource.workspace),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(
    BuildContext context, {
    required AppLocalizations l10n,
    required ColorScheme scheme,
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
                  label: _source == _PickerSource.results ? l10n.noResultsYet : l10n.noImagesFound,
                  description: l10n.workflowGalleryEmptyHint,
                  action: AppButton(
                    label: l10n.workflowPickFromFiles,
                    icon: Icons.folder_open_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: _pickFromDisk,
                  ),
                ),
        ),
      );
    }

    final shouldGroup =
        _source != _PickerSource.workspace &&
        _selectedFolder == null &&
        _searchQuery.trim().isEmpty;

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
                    final selIdx = _selectedPaths.indexOf(image.path);
                    final isSelected = selIdx >= 0;
                    return _GalleryPickerTile(
                      key: ValueKey('picker_tile_${image.path}'),
                      image: image,
                      thumbFit: thumbFit,
                      selected: isSelected,
                      selectionOrdinal: widget.multiSelect && isSelected ? selIdx + 1 : null,
                      onTap: () => _toggleSelection(image.path),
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

class _GalleryPickerTile extends StatefulWidget {
  const _GalleryPickerTile({
    super.key,
    required this.image,
    required this.thumbFit,
    required this.selected,
    required this.onTap,
    required this.onPreview,
    this.selectionOrdinal,
  });

  final AppImage image;
  final ThumbnailFit thumbFit;
  final bool selected;
  final int? selectionOrdinal;
  final VoidCallback onTap;
  final VoidCallback onPreview;

  @override
  State<_GalleryPickerTile> createState() => _GalleryPickerTileState();
}

class _GalleryPickerTileState extends State<_GalleryPickerTile> {
  String _dimensions = '';
  bool _hovering = false;

  static String _compactDimensions(String raw) => raw.split('·').first.trim();

  @override
  void initState() {
    super.initState();
    final raw = ImageMetadataService().peek(widget.image.path)?.displayString ?? '';
    _dimensions = raw.isEmpty ? '' : _compactDimensions(raw);
    if (_dimensions.isEmpty) _loadDimensions();
  }

  @override
  void didUpdateWidget(_GalleryPickerTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image.path != widget.image.path ||
        oldWidget.image.version != widget.image.version) {
      final known = ImageMetadataService().peek(widget.image.path);
      _dimensions = known == null ? '' : _compactDimensions(known.displayString);
      if (known == null) _loadDimensions();
    }
  }

  Future<void> _loadDimensions() async {
    final image = widget.image;
    final meta = await ImageMetadataService().getMetadata(image.path);
    if (meta != null &&
        mounted &&
        widget.image.path == image.path &&
        widget.image.version == image.version) {
      setState(() => _dimensions = _compactDimensions(meta.displayString));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isMobile = Responsive.isMobile(context);
    final showPreview = _hovering || widget.selected;
    final previewDim = isMobile ? AppSize.touch : 24.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppActionTarget(
            label: widget.image.name,
            selected: widget.selected,
            borderRadius: BorderRadius.circular(AppRadius.control),
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: AppMotion.durationOf(context, AppMotion.hover),
              curve: AppMotion.quick,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.control),
                color: scheme.surfaceContainerHighest,
                boxShadow: widget.selected
                    ? [
                        BoxShadow(color: scheme.accentRing, spreadRadius: 4),
                        BoxShadow(color: scheme.primary, spreadRadius: 2),
                      ]
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                    image: ResizeImage(
                      widget.image.imageProvider,
                      width: thumbnailDecodeWidth(context, 160),
                    ),
                    fit: widget.thumbFit.boxFit,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: scheme.surfaceContainerHighest,
                      child: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
                    ),
                  ),
                  Positioned(
                    left: AppSpace.s6,
                    right: AppSpace.s6,
                    bottom: AppSpace.s6,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _PlateBadge(text: widget.image.name, mono: false),
                          if (_dimensions.isNotEmpty) ...[
                            const SizedBox(height: AppSpace.s4),
                            _PlateBadge(text: _dimensions, mono: true),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (widget.selected)
                    Positioned(
                      top: AppSpace.s6,
                      left: AppSpace.s6,
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                        child: widget.selectionOrdinal != null
                            ? Text(
                                '${widget.selectionOrdinal}',
                                style: textTheme.labelSmall?.mono.copyWith(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.w600,
                                  height: 1,
                                  letterSpacing: 0,
                                ),
                              )
                            : Icon(Icons.check, size: AppSize.iconSm, color: scheme.onPrimary),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showPreview)
            Positioned(
              top: AppSpace.s6,
              right: AppSpace.s6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppOverlay.imagePlate,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.fullscreen,
                    size: AppSize.iconMd,
                    color: AppOverlay.onImagePlate,
                  ),
                  tooltip: l10n.preview,
                  constraints: BoxConstraints.tightFor(width: previewDim, height: previewDim),
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: widget.onPreview,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlateBadge extends StatelessWidget {
  const _PlateBadge({required this.text, required this.mono});

  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.labelSmall;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppOverlay.imagePlate,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: (mono ? base?.mono : base)?.copyWith(
            color: AppOverlay.onImagePlate,
            height: AppType.tightHeight,
          ),
        ),
      ),
    );
  }
}
