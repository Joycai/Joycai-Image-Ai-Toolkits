import 'dart:async';
import 'dart:ui' as ui;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_shortcuts.dart';
import '../../core/constants.dart';
import '../../core/design_tokens.dart';
import '../../core/file_utils.dart';
import '../../core/folder_outline_geometry.dart';
import '../../core/folder_outline_labels.dart';
import '../../core/folder_outline_spy.dart';
import '../../core/grid_cursor.dart';
import '../../core/text_editing_focus.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_image.dart';
import '../../services/files/file_permission_service.dart';
import '../../services/files/persistent_media_service.dart';
import '../../state/gallery_state.dart';
import '../../widgets/dialogs/file_rename_dialog.dart';
import '../../widgets/drag/app_drop_zone.dart';
import '../../widgets/files/folder_group_header.dart';
import '../../widgets/files/folder_outline_bar.dart';
import '../../widgets/media/media_preview_dialog.dart';
import '../../widgets/ui/app_snackbar.dart';
import '../../widgets/ui/focus_pane.dart';
import '../../widgets/ui/listenable_selector.dart';
import 'widgets/gallery/gallery_file_actions.dart';
import 'widgets/gallery/image_card.dart';
import 'widgets/gallery/permission_placeholder.dart';
import 'widgets/workbench_glass_toolbar.dart';
import 'workbench_layout.dart';

/// Everything the grid reads out of [GalleryState], gathered so the selector
/// in `build` can compare it in one go.
///
/// Pointedly missing: the selection. It is read per cell by the `Selector`
/// inside the sliver delegate; putting it here would rebuild every visible
/// card for a change that concerns one of them.
///
/// [images] compares by identity, which [GalleryState] guarantees — it always
/// assigns a fresh list before notifying.
typedef _GridInputs = ({
  GalleryViewMode mode,
  List<AppImage> images,
  bool isResult,
  bool isTemp,
  bool groupByFolder,
  String? permissionPath,
  bool isUnreachable,
  bool isScanning,
  double thumbnailSize,
});

_GridInputs _gridInputs(GalleryState s) {
  final isResult =
      s.viewMode == GalleryViewMode.processed ||
      (s.viewMode == GalleryViewMode.folder && s.folderViewIsResult);
  final isTemp = s.viewMode == GalleryViewMode.temp;
  final permissionPath = isResult
      ? s.outputDirectory
      : (s.viewMode == GalleryViewMode.folder ? s.viewSourcePath : null);
  return (
    mode: s.viewMode,
    images: s.currentViewImages,
    isResult: isResult,
    isTemp: isTemp,
    groupByFolder: s.groupByFolder,
    permissionPath: permissionPath,
    isUnreachable: !isTemp && permissionPath != null && s.isPathUnreachable(permissionPath),
    isScanning: s.isScanning,
    thumbnailSize: s.thumbnailSize,
  );
}

/// The workbench gallery (`A1 · 1a`): cards straight on the window's aurora,
/// scrolling under the floating toolbar and above the selection bar.
class Gallery extends StatefulWidget {
  const Gallery({super.key, this.extraBottomInset = 0});

  /// Space below the grid that something other than the layout's chrome
  /// covers — the video tab's player panel (`A2 · 1a`).
  final double extraBottomInset;

  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  bool _isDragging = false;

  /// Paths the last drop from the operating system added, and the token that
  /// rings their cards (`00d` 确认 「画廊新卡 --ok 环」).
  Set<String> _confirmedPaths = const {};
  Object? _confirmToken;
  Timer? _confirmTimer;

  /// How long the added paths stay marked: past the ring's own 600ms + M1
  /// (1.2s with less motion), so clearing them never cuts a ring short.
  static const Duration _confirmWindow = Duration(milliseconds: 1500);

  /// Grid gutter and inset (`A1` spec: 卡 gap 10).
  static const double _gap = AppSpace.s10;

  /// The grid's scroll position and the folder outline that follows it
  /// (`A1b`). The spy owns the section offset table; the bar reads its one
  /// integer. Nothing in the grid subscribes to either.
  final ScrollController _scroll = ScrollController();
  final FolderOutlineSpy _outline = FolderOutlineSpy();

  /// Whether the last build showed a placeholder instead of the grid, and how
  /// many times the grid has replaced one. A scan used to swap its spinner for
  /// a screenful of tiles in one frame; the grid now fades in (M2) whenever it
  /// takes over from a placeholder, and only then — a grid that stays up while
  /// its images change keeps its key, so nothing re-fades or remounts. Starts
  /// `false` so returning to a gallery that is already full does not fade.
  bool _lastBuiltEmpty = false;
  int _reveal = 0;

  /// Above the group header row, so the header extent the spy is told is
  /// the row plus this.
  static const double _headerTopPad = AppSpace.s10;
  static const double _headerExtent = _headerTopPad + FolderGroupHeader.height28;

  /// The outline bar plus the gap under it — what the grid's top inset grows
  /// by while the bar is up (`A1b`: 网格顶部留白同步 +46).
  static const double _outlineClearance = FolderOutlineBar.height + AppSpace.s6;

  /// The gallery is a focus region (`00f` 帧 3): while it holds the keyboard,
  /// `Delete` / `F2` / `Enter` / `⌘A` act on *its* selection. Click the folder
  /// tree and the tree's row takes the keyboard, so those keys stop pointing
  /// here — the same guarantee the file browser gained.
  final FocusNode _pane = FocusPane.newNode('workbench-pane-grid', skipTraversal: false);
  final GridCursor _cursor = GridCursor();
  final ValueNotifier<String?> _activePath = ValueNotifier(null);
  final Map<String, double> _tileOffsets = {};
  double _tileExtent = 0;
  EdgeInsets _visibleInsets = EdgeInsets.zero;
  List<AppImage>? _laidOutImages;
  int _laidOutColumns = 0;

  void _onPaneFocus() {
    if (!_pane.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pane.hasFocus) _revealActive();
    });
  }

  void _revealActive() {
    final top = _tileOffsets[_cursor.active];
    if (top == null || !_scroll.hasClients) return;
    final position = _scroll.position;
    final visibleTop = position.pixels + _visibleInsets.top;
    final visibleBottom = position.pixels + position.viewportDimension - _visibleInsets.bottom;
    final target = top < visibleTop
        ? top - _visibleInsets.top
        : top + _tileExtent > visibleBottom
        ? top + _tileExtent - position.viewportDimension + _visibleInsets.bottom
        : position.pixels;
    _scroll.jumpTo(target.clamp(position.minScrollExtent, position.maxScrollExtent));
  }

  void _point(String path) {
    _cursor.point(path);
    _activePath.value = _cursor.active;
  }

  @override
  void initState() {
    super.initState();
    _outline.attach(_scroll);
    _pane.addListener(_onPaneFocus);
  }

  /// The gallery's keys (L2), read off the one registry so this screen and the
  /// file browser cannot drift apart on what `Delete` means.
  KeyEventResult _handleKeys(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    // See `WorkbenchScreen._handleKeys`: the workbench is the one screen a
    // phone or tablet also shows, and a platform that registers no shortcuts
    // must not answer them here either — least of all `Delete`.
    if (!AppShortcuts.registersShortcuts) return KeyEventResult.ignored;
    if (isTextEditingFocused()) return KeyEventResult.ignored;

    final state = context.read<GalleryState>();
    final selected = state.selectedImages;
    bool bound(String id) => AppShortcuts.byId(id).matches(event);

    final extend = bound(AppShortcutIds.gridExtend);
    final preserve = bound(AppShortcutIds.gridFocus);
    if (node.hasPrimaryFocus && (bound(AppShortcutIds.gridMove) || extend || preserve)) {
      final key = event.logicalKey;
      final path = _cursor.move(
        horizontal: key == LogicalKeyboardKey.arrowLeft
            ? -1
            : key == LogicalKeyboardKey.arrowRight
            ? 1
            : 0,
        vertical: key == LogicalKeyboardKey.arrowUp
            ? -1
            : key == LogicalKeyboardKey.arrowDown
            ? 1
            : 0,
        extend: extend,
      );
      _activePath.value = path;
      if (path != null && !preserve) state.selectImagePaths(extend ? _cursor.range : [path]);
      _revealActive();
      return KeyEventResult.handled;
    }
    if (node.hasPrimaryFocus && bound(AppShortcutIds.gridToggle)) {
      final image = state.currentViewImages.where((i) => i.path == _cursor.active).firstOrNull;
      if (image != null) state.toggleImageSelection(image);
      return KeyEventResult.handled;
    }

    if (bound(AppShortcutIds.selectAll)) {
      state.selectAllImages();
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.clearSelection) && selected.isNotEmpty) {
      state.clearImageSelection();
      return KeyEventResult.handled;
    }
    if (node.hasPrimaryFocus && bound(AppShortcutIds.preview) && _cursor.active != null) {
      // The view the grid is showing — see `GalleryState.currentViewImages`.
      final images = state.currentViewImages;
      final index = images.indexWhere((i) => i.path == _cursor.active);
      if (index >= 0) {
        showMediaPreview(
          context,
          galleryImages: images,
          initialIndex: index,
          heroScope: kWorkbenchPreviewHeroScope,
        );
      }
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.delete) && selected.isNotEmpty) {
      // The one key in this round with two meanings, and it is deliberate
      // (plan D2). The temporary workspace is a basket: Delete takes things
      // out of it, which costs nothing and can be undone by dragging them
      // back in. Every other view lists files on disk, where Delete is what
      // it says. The context menu spells out which one is in force.
      if (state.viewMode == GalleryViewMode.temp) {
        state.removeDroppedImages(selected.map((i) => i.path).toList());
      } else {
        confirmAndDeleteImageFiles(context, List<AppImage>.of(selected));
      }
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.rename) && selected.length == 1) {
      showFileRenameDialog(
        context: context,
        filePath: selected.first.path,
        onSuccess: state.refreshImages,
      );
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.copyFileName) && selected.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: selected.map((i) => i.name).join('\n')));
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.revealInFileManager) && selected.isNotEmpty) {
      FileUtils.openFolder(selected.first.path);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Single click picks one picture; Shift+click extends from the last plain
  /// click to this one — the browser's rule, now the gallery's too.
  void _handleSelectionTap(GalleryState state, AppImage image) {
    _point(image.path);
    if (HardwareKeyboard.instance.isShiftPressed) {
      state.selectImageRangeTo(image);
    } else {
      state.toggleImageSelection(image);
    }
  }

  @override
  void dispose() {
    _pane.dispose();
    _activePath.dispose();
    _confirmTimer?.cancel();
    _outline.dispose();
    _scroll.dispose();
    super.dispose();
  }

  WorkbenchLayoutState? _layoutOf(BuildContext context) {
    try {
      return Provider.of<WorkbenchLayoutState>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Where the outline bar's top edge sits: under the floating toolbar with
  /// 6 between them on a window, 10 under the phone's top bar.
  double _outlineTop(bool phone) => phone
      ? WorkbenchToolbarMetrics.phoneHeight + AppSpace.s10
      : WorkbenchToolbarMetrics.inset + WorkbenchToolbarMetrics.height + AppSpace.s6;

  Future<void> _jumpTo(int index) =>
      _outline.scrollTo(index, duration: AppMotion.sceneOf(context), curve: AppMotion.emphasized);

  void _revealInTree(String path) {
    final layout = _layoutOf(context);
    if (layout != null && layout.hasLeftPanel && layout.leftInDrawer) {
      layout.openLeftPanel();
    }
    context.read<GalleryState>().flash(path, expand: true);
  }

  Future<void> _handleDrop(DropDoneDetails details, GalleryState galleryState) async {
    setState(() => _isDragging = false);
    final List<AppImage> newFiles = [];
    try {
      for (final file in details.files) {
        if (AppConstants.isSupportedFile(file.path)) {
          final path = await PersistentMediaService.instance.importFile(
            file.path,
            appleBookmark: file.extraAppleBookmark,
          );
          newFiles.add(await AppImage.fromPathAsync(path, name: file.name));
        }
      }
    } catch (error) {
      if (mounted) {
        AppSnackBar.error(context, AppLocalizations.of(context)!.importFailed('$error'));
      }
    }
    if (!mounted) return;

    if (newFiles.isEmpty) return;

    final existing = {for (final image in galleryState.droppedImages) image.path};
    galleryState.addDroppedFiles(newFiles);
    galleryState.setViewMode(GalleryViewMode.temp);
    _ringNewCards({
      for (final file in newFiles)
        if (!existing.contains(file.path)) file.path,
    });
  }

  /// Rings the cards of [paths] once they are on screen.
  ///
  /// A ring fires on a *change* of its trigger, and a card mounted by this
  /// drop has nothing to change from — so this frame mounts the new cards
  /// with no trigger, and the next hands them the token.
  void _ringNewCards(Set<String> paths) {
    if (paths.isEmpty) return;
    _confirmTimer?.cancel();
    setState(() {
      _confirmedPaths = paths;
      _confirmToken = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _confirmToken = Object());
      _confirmTimer = Timer(_confirmWindow, () {
        if (!mounted) return;
        setState(() {
          _confirmedPaths = const {};
          _confirmToken = null;
        });
      });
    });
  }

  /// How much of the column the floating chrome covers, from the layout that
  /// hosts this gallery. Zero outside a workbench layout (tests, previews).
  EdgeInsets _chromeInsets(BuildContext context) {
    try {
      final layout = Provider.of<WorkbenchLayoutState>(context);
      return EdgeInsets.only(top: layout.topClearance, bottom: layout.bottomClearance);
    } on ProviderNotFoundException {
      return EdgeInsets.zero;
    }
  }

  @override
  Widget build(BuildContext context) {
    final galleryState = context.read<GalleryState>();
    final grid = context.select<GalleryState, _GridInputs>(_gridInputs);
    final chrome = _chromeInsets(context);
    final layout = _layoutOf(context);
    final phone = layout?.isMobile ?? false;

    // The outline is up when the view is grouped and has more than one folder
    // to index — the same condition under which the grid draws its group headers.
    final groupedMode = !grid.isTemp && grid.groupByFolder;
    final sortedPaths = groupedMode ? galleryState.getSortedPaths(grid.images) : const <String>[];
    final showOutline = groupedMode && sortedPaths.length > 1;
    final outlineTop = _outlineTop(phone);
    final insets = chrome.copyWith(
      top: showOutline ? outlineTop + _outlineClearance : chrome.top,
      bottom: chrome.bottom + widget.extraBottomInset,
    );

    final l10n = AppLocalizations.of(context)!;

    return FocusPane(
      node: _pane,
      pane: ShortcutPane.grid,
      autofocus: true,
      onKeyEvent: _handleKeys,
      // The gallery fills the centre column under a floating toolbar, so its
      // top edge is behind that glass. The active mark rides the selection
      // instead (`00f` 帧 3), which is the half that matters here.
      showActiveEdge: grid.images.isEmpty,
      child: DropTarget(
        onDragDone: (details) => _handleDrop(details, galleryState),
        onDragEntered: (details) => setState(() => _isDragging = true),
        onDragExited: (details) => setState(() => _isDragging = false),
        child: Stack(
          children: [
            Positioned.fill(
              child: _buildImageGrid(
                context,
                galleryState,
                grid,
                insets,
                outlineLine: showOutline ? outlineTop + FolderOutlineBar.height : 0,
              ),
            ),
            // `A1b · 1a/1c`: the folder outline, a second glass under the
            // toolbar (a small float on a phone). Always mounted while the
            // view is grouped; it fades rather than pops (M2).
            Positioned(
              left: WorkbenchToolbarMetrics.inset,
              right: phone ? null : WorkbenchToolbarMetrics.inset,
              top: outlineTop,
              child: IgnorePointer(
                ignoring: !showOutline,
                child: AnimatedOpacity(
                  opacity: showOutline ? 1 : 0,
                  duration: AppMotion.durationOf(context, AppMotion.state),
                  curve: AppMotion.enter,
                  child: showOutline
                      ? _buildOutline(context, galleryState, grid, sortedPaths, phone: phone)
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            // `00d · 1c` 整面投放: `--scrim` with no blur, between the floating
            // toolbar and the bar below — as the frame draws it, so the
            // chrome's glass never blurs a scrim.
            if (_isDragging)
              Positioned(
                left: 0,
                right: 0,
                top: insets.top,
                bottom: insets.bottom,
                child: IgnorePointer(
                  child: AppDropSurfaceOverlay(
                    title: l10n.galleryDropTitle,
                    subtitle: l10n.galleryDropSystemHint,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _reAuthorize(
    BuildContext context,
    GalleryState state,
    String path,
    bool isResult,
  ) async {
    final String? newPath = await FilePermissionService().reAuthorize(
      path,
      title: isResult ? 'Authorize Output Directory' : 'Authorize Folder: $path',
    );

    if (newPath != null) {
      if (isResult) {
        await state.updateOutputDirectory(newPath);
      } else {
        if (newPath != path && state.sourceDirectories.contains(path)) {
          await state.removeBaseDirectory(path);
          await state.addBaseDirectory(newPath);
        }
        state.setViewFolder(newPath);
        unawaited(state.refreshImages());
      }
    }
  }

  Widget _buildOutline(
    BuildContext context,
    GalleryState state,
    _GridInputs grid,
    List<String> sortedPaths, {
    required bool phone,
  }) {
    final grouped = state.getGrouped(grid.images);
    final labels = folderOutlineLabels(sortedPaths);
    final entries = [
      for (var i = 0; i < sortedPaths.length; i++)
        FolderOutlineEntry(
          path: sortedPaths[i],
          label: labels[i],
          count: grouped[sortedPaths[i]]!.length,
          unreachable: state.isPathUnreachable(sortedPaths[i]),
        ),
    ];
    final isResult = grid.isResult;
    final aggregate = grid.mode == GalleryViewMode.all;
    return FolderOutlineBar(
      entries: entries,
      currentIndex: _outline.currentIndex,
      onJump: _jumpTo,
      host: phone ? FolderOutlineHost.glassFloat : FolderOutlineHost.glassBar,
      forceCollapsed: phone,
      onShowOnly: (path) => state.setViewFolder(path, isResult: isResult),
      // Only the source aggregate has a checkbox to clear; a result folder
      // is in the view because the output directory is.
      onRemove: aggregate ? state.toggleDirectory : null,
      onReveal: isResult ? null : _revealInTree,
      onReAuthorize: (path) => _reAuthorize(context, state, path, isResult),
    );
  }

  Widget _buildImageGrid(
    BuildContext context,
    GalleryState state,
    _GridInputs grid,
    EdgeInsets insets, {
    required double outlineLine,
  }) {
    final images = grid.images;
    final isResult = grid.isResult;
    final isTemp = grid.isTemp;

    if (images.isEmpty) {
      _cursor.layout(const [], 1);
      _tileOffsets.clear();
      final Widget empty;
      if (grid.isUnreachable) {
        // macOS permission trouble, as of the last scan.
        empty = PermissionPlaceholder(
          onReAuthorize: () => _reAuthorize(context, state, grid.permissionPath!, isResult),
        );
      } else if (grid.isScanning) {
        empty = const _ScanningState();
      } else if (isTemp) {
        empty = _WorkspaceEmptyState(gallery: state);
      } else {
        empty = _NothingHereState(isResult: isResult);
      }
      _lastBuiltEmpty = true;
      return Padding(
        padding: insets,
        // scaleDown so a short host shrinks the placeholder instead of
        // overflowing it.
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: empty),
        ),
      );
    }
    final bool revealing = _lastBuiltEmpty;
    if (revealing) _reveal++;
    _lastBuiltEmpty = false;

    // Grouping applies when 2+ folders are present; a single folder in
    // `all` keeps its path header regardless of the toggle (matching the
    // menu hint "Applies with 2 or more folders checked").
    final Map<String, List<AppImage>> byFolder = isTemp
        ? const <String, List<AppImage>>{}
        : state.getGrouped(images);
    final bool groupedMode = !isTemp && (grid.groupByFolder || byFolder.length <= 1);
    final Map<String, List<AppImage>> grouped;
    final Map<String, int> globalIndexByPath;
    final List<String> sortedPaths;
    if (groupedMode) {
      grouped = byFolder;
      globalIndexByPath = state.getGlobalIndex(images);
      sortedPaths = state.getSortedPaths(images);
    } else {
      grouped = {'': images};
      globalIndexByPath = {for (var i = 0; i < images.length; i++) images[i].path: i};
      sortedPaths = const [''];
    }

    final Widget gridView = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0) return const SizedBox.shrink();

        final bool showHeaders =
            groupedMode && (grouped.length > 1 || grid.mode == GalleryViewMode.all);

        // The spy's offset table, from the same numbers the delegate below
        // lays out with. After the frame: a table change can move the
        // current index, and its listeners must not be poked mid-build.
        final columns = FolderOutlineGeometry.columnsFor(
          crossAxisExtent: constraints.maxWidth - _gap * 2,
          maxCrossAxisExtent: grid.thumbnailSize,
          spacing: _gap,
        );
        final cell = FolderOutlineGeometry.cellExtentFor(
          crossAxisExtent: constraints.maxWidth - _gap * 2,
          columns: columns,
          spacing: _gap,
        );
        final counts = [for (final path in sortedPaths) grouped[path]!.length];
        final relayout = !identical(_laidOutImages, images) || _laidOutColumns != columns;
        _laidOutImages = images;
        _laidOutColumns = columns;
        _cursor.layout([
          for (final path in sortedPaths) [for (final image in grouped[path]!) image.path],
        ], columns);
        _tileExtent = cell;
        _visibleInsets = insets;
        final offsets = FolderOutlineGeometry.sectionOffsets(
          counts: counts,
          columns: columns,
          cellExtent: cell,
          headerExtent: showHeaders ? _headerExtent : 0,
          spacing: _gap,
          topInset: insets.top,
        );
        _tileOffsets.clear();
        for (var group = 0; group < sortedPaths.length; group++) {
          final members = grouped[sortedPaths[group]]!;
          for (var i = 0; i < members.length; i++) {
            _tileOffsets[members[i].path] =
                offsets[group] +
                (showHeaders ? _headerExtent : 0) +
                _gap +
                (i ~/ columns) * (cell + _gap);
          }
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _activePath.value = _cursor.active;
          if (relayout && _pane.hasFocus) _revealActive();
          _outline.layout(
            counts: counts,
            columns: columns,
            cellExtent: cell,
            headerExtent: showHeaders ? _headerExtent : 0,
            spacing: _gap,
            topInset: insets.top,
            line: outlineLine,
          );
        });

        return Semantics(
          container: true,
          label: AppLocalizations.of(context)!.shortcutsPaneGallery,
          child: CustomScrollView(
            controller: _scroll,
            primary: false,
            semanticChildCount: images.length,
            slivers: [
              SliverToBoxAdapter(
                child: AnimatedContainer(
                  duration: AppMotion.durationOf(context, AppMotion.state),
                  curve: AppMotion.enter,
                  height: insets.top,
                ),
              ),
              for (final path in sortedPaths) ...[
                if (showHeaders)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: _headerTopPad),
                      child: FolderGroupHeader(path: path, count: grouped[path]!.length),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.all(_gap),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: grid.thumbnailSize,
                      mainAxisSpacing: _gap,
                      crossAxisSpacing: _gap,
                      childAspectRatio: 1,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final imageGroup = grouped[path]!;
                        final imageFile = imageGroup[index];
                        final globalIndex = globalIndexByPath[imageFile.path] ?? 0;

                        // `00d` 确认: a card an OS drop just added rings once.
                        // Always wrapped, so the ring sees its trigger change
                        // rather than being mounted with it.
                        return IndexedSemantics(
                          index: _cursor.items.indexOf(imageFile.path),
                          child: AppDropConfirmRing(
                            trigger: _confirmedPaths.contains(imageFile.path)
                                ? _confirmToken
                                : null,
                            child: SizedBox.expand(
                              // The ordinal, not a bool: a card also has to
                              // repaint when its *place* in the selection shifts.
                              child: Selector<GalleryState, int>(
                                selector: (_, state) => state.selectionNumberOf(imageFile.path),
                                builder: (context, selectionNumber, _) {
                                  final isVideo = AppConstants.isVideoFile(imageFile.path);
                                  final card = ImageCard(
                                    imageFile: imageFile,
                                    selectionNumber: selectionNumber,
                                    thumbnailSize: grid.thumbnailSize,
                                    heroScope: kWorkbenchPreviewHeroScope,
                                    onTap: () {
                                      _point(imageFile.path);
                                      if (isVideo) {
                                        showMediaPreview(
                                          context,
                                          galleryImages: images,
                                          initialIndex: globalIndex,
                                          heroScope: kWorkbenchPreviewHeroScope,
                                        );
                                      } else {
                                        _handleSelectionTap(state, imageFile);
                                      }
                                    },
                                    onDoubleTap: isVideo
                                        ? null
                                        : () {
                                            _point(imageFile.path);
                                            showMediaPreview(
                                              context,
                                              galleryImages: images,
                                              initialIndex: globalIndex,
                                              heroScope: kWorkbenchPreviewHeroScope,
                                            );
                                          },
                                  );
                                  return ListenableSelector<bool>(
                                    listenable: Listenable.merge([_activePath, _pane]),
                                    selector: () =>
                                        _pane.hasFocus && _cursor.active == imageFile.path,
                                    builder: (context) {
                                      final focused =
                                          _pane.hasFocus && _cursor.active == imageFile.path;
                                      return Semantics(
                                        container: true,
                                        label: imageFile.name,
                                        button: true,
                                        selected: selectionNumber > 0,
                                        focusable: true,
                                        focused: focused,
                                        onTap: () {
                                          _pane.requestFocus();
                                          _point(imageFile.path);
                                          showMediaPreview(
                                            context,
                                            galleryImages: images,
                                            initialIndex: globalIndex,
                                            heroScope: kWorkbenchPreviewHeroScope,
                                          );
                                        },
                                        child: ExcludeFocus(
                                          child: DecoratedBox(
                                            position: DecorationPosition.foreground,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(
                                                AppRadius.control,
                                              ),
                                              border: focused
                                                  ? Border.all(
                                                      color: Theme.of(context).colorScheme.primary,
                                                      width: 2,
                                                    )
                                                  : null,
                                            ),
                                            child: card,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: grouped[path]!.length,
                      // Nothing in a tile asks to be kept alive — no
                      // AutomaticKeepAliveClientMixin, no focus, no player —
                      // so the three widgets the default wraps every cell in
                      // (AutomaticKeepAlive, KeepAlive and its notification
                      // listener) are built and thrown away once per cell per
                      // rebuild. The repaint boundaries stay: those are what
                      // keep one card's hover out of its neighbours.
                      addAutomaticKeepAlives: false,
                      // Indices restart in each folder; the named item owns its semantics.
                      addSemanticIndexes: false,
                    ),
                  ),
                ),
              ],
              SliverToBoxAdapter(child: SizedBox(height: insets.bottom + _gap)),
            ],
          ),
        );
      },
    );

    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(_reveal),
      tween: Tween<double>(begin: revealing ? 0 : 1, end: 1),
      duration: AppMotion.durationOf(context, AppMotion.reveal),
      curve: AppMotion.enter,
      builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
      child: gridView,
    );
  }
}

/// `A1 · 1f` 扫描中.
class _ScanningState extends StatelessWidget {
  const _ScanningState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
        const SizedBox(height: AppSpace.s10),
        Text(
          AppLocalizations.of(context)!.galleryScanning,
          style: Theme.of(context).textTheme.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// `A1 · 1f` 工作区空: a dashed drop target that also offers the gallery
/// import, so the empty workspace is itself the way to fill it.
class _WorkspaceEmptyState extends StatelessWidget {
  const _WorkspaceEmptyState({required this.gallery});

  final GalleryState gallery;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return CustomPaint(
      foregroundPainter: _DashedRectPainter(
        color: scheme.outlineVariant,
        strokeWidth: 1,
        radius: AppRadius.lg,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: AppSpace.s22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.download, size: 28, color: scheme.outline),
            const SizedBox(height: AppSpace.s6),
            Text(
              l10n.galleryEmptyWorkspaceTitle,
              style: textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.galleryEmptyWorkspaceDesc,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpace.s4),
            TextButton(
              onPressed: () => pickImagesIntoWorkspace(context, gallery),
              child: Text(l10n.importFromGallery),
            ),
          ],
        ),
      ),
    );
  }
}

/// `A1 · 1f` 来源 / 结果空.
class _NothingHereState extends StatelessWidget {
  const _NothingHereState({required this.isResult});

  final bool isResult;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_search, size: 28, color: scheme.outline),
          const SizedBox(height: AppSpace.s6),
          Text(
            isResult ? l10n.noResultsYet : l10n.noImagesFound,
            style: textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600),
          ),
          if (!isResult) ...[
            const SizedBox(height: 2),
            Text(
              l10n.galleryEmptySourceDesc,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

/// A dashed rounded-rectangle edge.
class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({required this.color, required this.strokeWidth, required this.radius});

  final Color color;
  final double strokeWidth;
  final double radius;

  static const double _dash = 6;
  static const double _space = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final inset = strokeWidth / 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(inset, inset, size.width - strokeWidth, size.height - strokeWidth),
          Radius.circular(radius),
        ),
      );
    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _space;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth || old.radius != radius;
}
