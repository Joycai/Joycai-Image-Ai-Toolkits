import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../core/folder_outline_geometry.dart';
import '../../../core/folder_outline_spy.dart';
import '../../../models/browser_file.dart';
import '../../../state/file_browser_state.dart';
import '../../../state/file_staging_state.dart';
import '../../../widgets/files/folder_group_header.dart';
import '../../../widgets/media/media_preview_dialog.dart';
import '../../../widgets/ui/listenable_selector.dart';
import '../browser_grid_navigation.dart';
import 'browser_file_area_states.dart';
import 'browser_file_list_row.dart';
import 'browser_selection_bar.dart';
import 'file_card.dart';

/// What the file area draws out of [FileBrowserState] — and pointedly not the
/// selection.
///
/// The selection is read per tile, by the [Selector2] inside the builders
/// below. Putting it here would rebuild every visible card for a change that
/// concerns one of them, which is what the area did when it was a method on
/// the screen and the screen watched the whole notifier: picking one file
/// rebuilt the header, the filter bar, the folder tree and all ~130 tiles.
///
/// [files] compares by identity, which [FileBrowserState] guarantees — the
/// filter pass assigns a fresh list before notifying.
typedef _AreaInputs = ({
  List<BrowserFile> files,
  List<FolderSection> sections,
  BrowserViewMode viewMode,
  double thumbnailSize,
  bool isScanning,
  bool hasFolders,
});

_AreaInputs _areaInputs(FileBrowserState s) => (
  files: s.filteredFiles,
  sections: s.folderSections,
  viewMode: s.viewMode,
  thumbnailSize: s.thumbnailSize,
  isScanning: s.isScanning,
  hasFolders: s.sourceDirectories.isNotEmpty,
);

/// What one tile reads. [payloadCount] is what its drag chip would say — the
/// whole selection when the tile is in it, one otherwise — so an *unselected*
/// tile's value never moves, whatever the selection does around it.
typedef _TileFlags = ({bool selected, bool staged, int payloadCount});

/// The grid or the list of files (`B1a · 1a`).
class BrowserFileArea extends StatelessWidget {
  const BrowserFileArea({
    super.key,
    required this.navigation,
    required this.pendingRefreshes,
    required this.scrollController,
    required this.outline,
    required this.onTap,
    required this.onDoubleTap,
    required this.onSecondaryTap,
  });

  final BrowserGridNavigation navigation;
  final int pendingRefreshes;
  final ScrollController scrollController;
  final FolderOutlineSpy outline;
  final void Function(BrowserFile) onTap;
  final void Function(BrowserFile) onDoubleTap;
  final void Function(BrowserFile, Offset) onSecondaryTap;

  /// The grid's gutter, both ways (`1a`).
  static const double _gap = 12;

  /// Above a group header in the grid; the header's extent to the spy is
  /// the row plus this. In the list the header is a 32 row with no gap.
  static const double _headerTopPad = AppSpace.s10;
  static const double _gridHeaderExtent = _headerTopPad + FolderGroupHeader.height28;

  /// Hands the spy this frame's section geometry, after the frame — a table
  /// change can move the current index, whose listeners must not be poked
  /// mid-build. Empty counts clear it, so an ungrouped listing lights no chip.
  void _layoutOutline({
    required List<FolderSection> sections,
    required int columns,
    required double cellExtent,
    required double headerExtent,
    required double spacing,
  }) {
    final counts = [for (final s in sections) s.count];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      outline.layout(
        counts: counts,
        columns: columns,
        cellExtent: cellExtent,
        headerExtent: headerExtent,
        spacing: spacing,
        leading: spacing,
        trailing: spacing,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final _AreaInputs area = context.select<FileBrowserState, _AreaInputs>(_areaInputs);

    if (area.files.isEmpty) {
      navigation.layout(
        area.files,
        area.sections,
        columns: 1,
        extent: 0,
        header: 0,
        gap: 0,
        viewport: 0,
      );
      if (pendingRefreshes > 0 || area.isScanning) {
        return BrowserScanningState(
          progress: Provider.of<FileBrowserState>(context, listen: false).scanProgress,
        );
      }
      return BrowserFilesEmptyState(noFolders: !area.hasFolders);
    }
    return area.viewMode == BrowserViewMode.grid
        ? _buildGrid(context, area)
        : LayoutBuilder(
            builder: (context, constraints) {
              navigation.layout(
                area.files,
                area.sections,
                columns: 1,
                extent: BrowserFileListRow.height,
                header: FolderGroupHeader.height32,
                gap: 0,
                viewport: constraints.maxHeight,
              );
              return _buildList(context, area);
            },
          );
  }

  /// Wraps one tile in the subscription that is allowed to rebuild it.
  ///
  /// Two notifiers because the two flags are orthogonal and live apart: what
  /// is selected is the browser's, what is staged is the staging area's, and
  /// a card draws both.
  Widget _tile(
    BrowserFile file,
    Widget Function(BuildContext, _TileFlags, List<BrowserFile>) build,
  ) {
    return Selector2<FileBrowserState, FileStagingState, _TileFlags>(
      selector: (_, browser, staging) {
        final bool selected = browser.selectedFiles.contains(file);
        return (
          selected: selected,
          staged: staging.contains(file.path),
          payloadCount: selected ? browser.selectedFiles.length : 1,
        );
      },
      builder: (context, flags, _) {
        // Resolved here rather than passed down: every selected tile carries
        // the same list instance (see [FileBrowserState.selectionPayload]),
        // so this allocates nothing.
        final List<BrowserFile> payload = flags.selected
            ? Provider.of<FileBrowserState>(context, listen: false).selectionPayload
            : <BrowserFile>[file];
        final child = ExcludeFocus(child: build(context, flags, payload));
        return ListenableSelector<bool>(
          listenable: navigation,
          selector: () => navigation.node.hasPrimaryFocus && navigation.cursor.active == file.path,
          builder: (context) {
            final focused =
                navigation.node.hasPrimaryFocus && navigation.cursor.active == file.path;
            return Semantics(
              container: true,
              excludeSemantics: true,
              label: file.name,
              button: true,
              selected: flags.selected,
              focusable: true,
              focused: focused,
              onTap: () => onDoubleTap(file),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: focused
                      ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2)
                      : null,
                ),
                child: child,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGrid(BuildContext context, _AreaInputs area) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0) return const SizedBox.shrink();

        // The width each card actually gets, computed the way the delegate
        // below will, so its height can follow it.
        final double usable = math.max(0, constraints.maxWidth - AppSpace.s16 * 2);
        final int columns = FolderOutlineGeometry.columnsFor(
          crossAxisExtent: usable,
          maxCrossAxisExtent: area.thumbnailSize,
          spacing: _gap,
        );
        final double cardWidth = math.max(
          1,
          FolderOutlineGeometry.cellExtentFor(
            crossAxisExtent: usable,
            columns: columns,
            spacing: _gap,
          ),
        );
        final double cardHeight = FileCard.mainAxisExtentFor(context, cardWidth);
        navigation.layout(
          area.files,
          area.sections,
          columns: columns,
          extent: cardHeight,
          header: _gridHeaderExtent,
          gap: _gap,
          viewport: constraints.maxHeight,
        );
        final gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: area.thumbnailSize,
          mainAxisSpacing: _gap,
          crossAxisSpacing: _gap,
          mainAxisExtent: cardHeight,
        );

        Widget card(BrowserFile file) => _tile(
          file,
          (context, flags, payload) => FileCard(
            file: file,
            isSelected: flags.selected,
            isStaged: flags.staged,
            // Dragging a card inside the selection drags the whole
            // selection; dragging one outside it drags only that file.
            // Same rule the context menu uses, so the count in the drag
            // chip and the count in the menu never disagree.
            dragPayload: payload,
            thumbnailSize: area.thumbnailSize,
            heroScope: kBrowserPreviewHeroScope,
            onTap: () => onTap(file),
            onDoubleTap: () => onDoubleTap(file),
            onSecondaryTap: (pos) => onSecondaryTap(file, pos),
          ),
        );

        _layoutOutline(
          sections: area.sections,
          columns: columns,
          cellExtent: cardHeight,
          headerExtent: _gridHeaderExtent,
          spacing: _gap,
        );

        if (area.sections.isEmpty) {
          return GridView.builder(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s16,
              _gap,
              AppSpace.s16,
              _gap + BrowserSelectionBar.clearance,
            ),
            gridDelegate: gridDelegate,
            itemCount: area.files.length,
            itemBuilder: (context, index) => card(area.files[index]),
          );
        }

        // `A1b · 1d`: folder by folder — a header row, then that folder's
        // run of the same grid. The geometry is what the spy was told above.
        return CustomScrollView(
          controller: scrollController,
          semanticChildCount: area.files.length,
          slivers: [
            for (final section in area.sections) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: _headerTopPad),
                  child: FolderGroupHeader(path: section.path, count: section.count),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s16, _gap, AppSpace.s16, _gap),
                sliver: SliverGrid(
                  gridDelegate: gridDelegate,
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => card(area.files[section.start + index]),
                    childCount: section.count,
                    semanticIndexOffset: section.start,
                    addAutomaticKeepAlives: false,
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: BrowserSelectionBar.clearance)),
          ],
        );
      },
    );
  }

  Widget _buildList(BuildContext context, _AreaInputs area) {
    Widget row(BrowserFile file) => _tile(
      file,
      (context, flags, payload) => BrowserFileListRow(
        key: ValueKey(file.path),
        file: file,
        isSelected: flags.selected,
        isStaged: flags.staged,
        dragPayload: payload,
        onTap: () => onTap(file),
        onDoubleTap: () => onDoubleTap(file),
        onSecondaryTap: (pos) => onSecondaryTap(file, pos),
      ),
    );

    _layoutOutline(
      sections: area.sections,
      columns: 1,
      cellExtent: BrowserFileListRow.height,
      headerExtent: FolderGroupHeader.height32,
      spacing: 0,
    );

    if (area.sections.isEmpty) {
      return ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.only(bottom: BrowserSelectionBar.clearance),
        itemExtent: BrowserFileListRow.height,
        itemCount: area.files.length,
        itemBuilder: (context, index) => row(area.files[index]),
      );
    }

    // `A1b · 1e`: the header as a 32 row between the file rows, its glyph
    // on the rows' icon column (left 20).
    return CustomScrollView(
      controller: scrollController,
      semanticChildCount: area.files.length,
      slivers: [
        for (final section in area.sections) ...[
          SliverToBoxAdapter(
            child: FolderGroupHeader(
              path: section.path,
              count: section.count,
              height: FolderGroupHeader.height32,
              padding: const EdgeInsets.only(left: 20, right: AppSpace.s16),
            ),
          ),
          SliverFixedExtentList(
            itemExtent: BrowserFileListRow.height,
            delegate: SliverChildBuilderDelegate(
              (context, index) => row(area.files[section.start + index]),
              childCount: section.count,
              semanticIndexOffset: section.start,
              addAutomaticKeepAlives: false,
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: BrowserSelectionBar.clearance)),
      ],
    );
  }
}
