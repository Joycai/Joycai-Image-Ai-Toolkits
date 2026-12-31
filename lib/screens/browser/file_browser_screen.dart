import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_shortcuts.dart';
import '../../core/design_tokens.dart';
import '../../core/file_utils.dart';
import '../../core/folder_outline_spy.dart';
import '../../core/responsive.dart';
import '../../core/text_editing_focus.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_image.dart';
import '../../models/browser_file.dart';
import '../../services/files/file_permission_service.dart';
import '../../services/system/ui_prefs.dart';
import '../../state/app_state.dart';
import '../../state/file_browser_state.dart';
import '../../state/file_staging_state.dart';
import '../../state/workbench_ui_state.dart';
import '../../widgets/dialogs/file_rename_dialog.dart';
import '../../widgets/files/file_delete_dialog.dart';
import '../../widgets/media/media_preview_dialog.dart';
import '../../widgets/shell/app_window_frame.dart';
import '../../widgets/tasks/app_run_console.dart';
import '../../widgets/ui/focus_pane.dart';
import '../../widgets/ui/panel_resizer.dart';
import '../batch/task_queue_screen.dart';
import '../workbench/unified_sidebar.dart';
import 'ai_rename_dialog.dart';
import 'browser_grid_navigation.dart';
import 'staging_paste_flow.dart';
import 'widgets/browser_file_area.dart';
import 'widgets/browser_filter_bar.dart';
import 'widgets/browser_header.dart';
import 'widgets/browser_mobile_restriction.dart';
import 'widgets/browser_outline.dart';
import 'widgets/browser_selection_bar.dart';
import 'widgets/browser_staging_panel.dart';
import 'widgets/file_context_menu.dart';

/// The file browser — `B1a` (layout and selection) with `B1b`'s staging
/// column on the right.
///
/// Same skeleton as the workbench: the directory column on the left (its
/// width dragged and persisted), the file area in the middle, the optional
/// staging column on the right, the run console along the bottom. Below
/// 1000px the directory column becomes a 260px drawer behind the header's
/// hamburger and the staging column a right-hand slide-out.
///
/// The header and filter bar are opaque; the grid under them is transparent
/// over the window backdrop; list rows are opaque. The only glass here is the
/// floating selection bar, the context menu and the drag chip.
class FileBrowserScreen extends StatefulWidget {
  const FileBrowserScreen({super.key});

  @override
  State<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends State<FileBrowserScreen> {
  static const double _minSidebarWidth = 180;
  static const double _maxSidebarWidth = 420;

  /// `1c`: the drawer is the column at a fixed width, not Material's 304.
  static const double _drawerWidth = 260;

  /// The grid's gutter, both ways (`1a`).

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  /// The three focus regions (`00f` 帧 3). Whichever holds the keyboard is the
  /// one `Delete` / `F2` / `Enter` / `⌘A` act on — one question, one answer,
  /// which is what the old split (the tree claiming those keys per row, the
  /// grid claiming them at screen level) could not give.
  final FocusNode _treePane = FocusPane.newNode('browser-pane-tree', skipTraversal: false);
  final FocusNode _gridPane = FocusPane.newNode('browser-pane-grid', skipTraversal: false);
  final FocusNode _stagingPane = FocusPane.newNode('browser-pane-staging', skipTraversal: false);

  /// `1a`: 240 at rest; a width the user dragged to wins once loaded.
  double _sidebarWidth = 240;

  /// Whether the staging column is showing. It stays out of the way until it
  /// has something to hold — it costs 320px of grid — so it opens the first
  /// time anything is staged and is toggled from the header afterwards.
  bool _stagingOpen = false;
  bool _stagingAutoOpened = false;

  /// Whether the narrow-window slide-out is open, so the header button can
  /// show it.
  bool _stagingDrawerOpen = false;

  /// Whether a header search that collapsed to its icon has been opened.
  bool _searchOpen = false;

  /// Rescans this screen started and has not seen finish — what the scanning
  /// state over an empty file area keys on.
  int _pendingRefreshes = 0;

  /// The file area's scroll position and the folder outline that follows it
  /// (`A1b · 1d`). The area lays the spy's offset table; the bar under the
  /// filter row reads its one integer.
  final ScrollController _scroll = ScrollController();
  final FolderOutlineSpy _outline = FolderOutlineSpy();
  late final BrowserGridNavigation _navigation = BrowserGridNavigation(_gridPane, _scroll);

  /// Drag accumulator, allowed [_kDragSlack] past the limits so the handle
  /// re-engages where the pointer actually is after a drag past the end,
  /// instead of the instant the pointer reverses. Null when no drag is live.
  static const double _kDragSlack = 24;
  double? _dragSidebarWidth;

  @override
  void initState() {
    super.initState();
    _loadSidebarWidth();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    _outline.attach(_scroll);
  }

  Future<void> _jumpToSection(int index) =>
      _outline.scrollTo(index, duration: AppMotion.sceneOf(context), curve: AppMotion.emphasized);

  /// Opens the tree to [path] and pulses its row; on a narrow window the
  /// tree is the drawer, so that opens first.
  void _revealFolder(FileBrowserState browser, String path) {
    if (Responsive.isNarrow(context)) _scaffoldKey.currentState?.openDrawer();
    browser.flash(path, expand: true);
  }

  Future<void> _reAuthorizeFolder(FileBrowserState browser, String path) async {
    final String? newPath = await FilePermissionService().reAuthorize(
      path,
      title: 'Authorize Access to: $path',
    );
    if (newPath != null) {
      if (newPath != path && browser.sourceDirectories.contains(path)) {
        await browser.removeBaseDirectory(path);
        await browser.addBaseDirectory(newPath);
      }
      unawaited(browser.refresh());
    }
  }

  Future<void> _loadSidebarWidth() async {
    // Read before the await: the context must not be touched after it.
    final uiPrefs = context.read<AppState>().uiPrefs;
    final width = await uiPrefs.panelWidth(UiPanel.browserSidebar);
    if (width != null && mounted) {
      setState(() => _sidebarWidth = width.clamp(_minSidebarWidth, _maxSidebarWidth));
    }
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _navigation.dispose();
    _treePane.dispose();
    _gridPane.dispose();
    _stagingPane.dispose();
    _outline.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// A collapsed search closes again once it has lost focus with nothing in
  /// it.
  void _onSearchFocusChanged() {
    if (!_searchFocusNode.hasFocus && _searchOpen && _searchController.text.isEmpty) {
      setState(() => _searchOpen = false);
    }
  }

  /// Focuses the header search, opening it first if it had collapsed — the
  /// field only exists after the next frame in that case.
  void _focusSearch() {
    if (!_searchOpen) setState(() => _searchOpen = true);
    _searchFocusNode.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_searchFocusNode.hasFocus) _searchFocusNode.requestFocus();
    });
  }

  Future<void> _refresh(FileBrowserState state) async {
    setState(() => _pendingRefreshes++);
    try {
      await state.refresh();
    } finally {
      if (mounted) setState(() => _pendingRefreshes--);
    }
  }

  /// Screen-level shortcuts (L1). Implemented with [Focus.onKeyEvent] rather
  /// than [CallbackShortcuts] so keys can conditionally fall through: a key
  /// this screen does not claim must reach the widget under it unchanged,
  /// which requires returning [KeyEventResult.ignored].
  ///
  /// Nothing here acts on a selection. Selection keys belong to whichever
  /// focus region owns them ([_handleGridKeys] and the tree's rows), because
  /// a screen-level `Delete` has no way to know which of the three regions
  /// the user means.
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!AppShortcuts.registersShortcuts) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    // The gate comes first, with no exceptions above it. A key a text field
    // does not consume still travels up to every ancestor handler, and this
    // handler sits *under* `DefaultTextEditingShortcuts`, so claiming one
    // here means the field never gets it. `⌘F` and `F5` used to sit above
    // this line, which is why `⌘F` during an inline folder rename moved focus
    // to the search box and the editor committed the half-typed name on blur
    // (`folder_name_editor._onFocusChange` → `_submit(fromBlur: true)`).
    if (isTextEditingFocused()) {
      // The search field is the one text field this screen still answers for,
      // and only for Escape — leaving it is not a text-editing act.
      if (_searchFocusNode.hasFocus &&
          AppShortcuts.byId(AppShortcutIds.exitSearch).matches(event)) {
        final state = Provider.of<AppState>(context, listen: false).fileBrowserState;
        _searchController.clear();
        state.setSearchQuery('');
        _gridPane.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final state = Provider.of<AppState>(context, listen: false).fileBrowserState;
    bool bound(String id) => AppShortcuts.byId(id).matches(event);

    if (bound(AppShortcutIds.nextPane) || bound(AppShortcutIds.previousPane)) {
      final narrow = Responsive.isNarrow(context);
      final panes = <FocusNode>[
        if (!narrow && context.read<AppState>().isSidebarExpanded ||
            narrow && (_scaffoldKey.currentState?.isDrawerOpen ?? false))
          _treePane,
        _gridPane,
        if (!narrow && _stagingOpen ||
            narrow && (_scaffoldKey.currentState?.isEndDrawerOpen ?? false))
          _stagingPane,
      ];
      final index = panes.indexWhere((pane) => pane.hasFocus);
      final backwards = bound(AppShortcutIds.previousPane);
      final next =
          panes[index < 0
              ? (backwards ? panes.length - 1 : 0)
              : (index + (backwards ? -1 : 1)) % panes.length];
      if (narrow && next == _gridPane) {
        _scaffoldKey.currentState?.closeDrawer();
        _scaffoldKey.currentState?.closeEndDrawer();
      }
      next.requestFocus();
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.focusSearch)) {
      _focusSearch();
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.refresh)) {
      _refresh(state);
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.toggleLeftPanel)) {
      _toggleFolderPanel();
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.toggleStaging)) {
      _toggleStagingPanel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// `⌘\` — the folder column. On a narrow window it is the drawer, so the
  /// key opens and closes that instead.
  ///
  /// Both screens toggle the same `AppState.isSidebarExpanded`: it is one
  /// list of folders shown in two places, so hiding it is one preference and
  /// the key means one thing app-wide.
  void _toggleFolderPanel() {
    if (Responsive.isNarrow(context)) {
      final scaffold = _scaffoldKey.currentState;
      if (scaffold == null) return;
      // `closeDrawer`, not `Navigator.pop`: a drawer closes through the
      // local-history entry it registered on its route, and popping the
      // navigator only unwinds that entry while the drawer's route is on
      // top. Open the task-queue sheet over an open drawer and the pop takes
      // the sheet instead, leaving the drawer where it was.
      scaffold.isDrawerOpen ? scaffold.closeDrawer() : scaffold.openDrawer();
      return;
    }
    final appState = Provider.of<AppState>(context, listen: false);
    if (appState.isSidebarExpanded && _treePane.hasFocus) _gridPane.requestFocus();
    appState.setSidebarExpanded(!appState.isSidebarExpanded);
  }

  /// `⇧⌘\` — the staging column, the same toggle the header button drives.
  void _toggleStagingPanel() {
    if (Responsive.isNarrow(context)) {
      final scaffold = _scaffoldKey.currentState;
      if (scaffold == null) return;
      scaffold.isEndDrawerOpen ? scaffold.closeEndDrawer() : scaffold.openEndDrawer();
      return;
    }
    if (_stagingOpen && _stagingPane.hasFocus) _gridPane.requestFocus();
    setState(() => _stagingOpen = !_stagingOpen);
  }

  /// The file grid's keys (L2). They arrive here only while the grid is the
  /// active pane — click the folder tree and the tree answers instead, which
  /// is the point.
  KeyEventResult _handleGridKeys(FocusNode node, KeyEvent event) {
    if (!AppShortcuts.registersShortcuts) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (isTextEditingFocused()) return KeyEventResult.ignored;

    final state = Provider.of<AppState>(context, listen: false).fileBrowserState;
    bool bound(String id) => AppShortcuts.byId(id).matches(event);

    if (node.hasPrimaryFocus) {
      final extend = bound(AppShortcutIds.gridExtend);
      if (bound(AppShortcutIds.gridMove) || extend || bound(AppShortcutIds.gridFocus)) {
        final key = event.logicalKey;
        final path = _navigation.cursor.move(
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
        if (path != null && !bound(AppShortcutIds.gridFocus)) {
          state.selectPaths(extend ? _navigation.cursor.range : [path]);
        }
        _navigation.moved();
        return KeyEventResult.handled;
      }
      final active = state.filteredFiles
          .where((f) => f.path == _navigation.cursor.active)
          .firstOrNull;
      if (active != null && bound(AppShortcutIds.gridToggle)) {
        state.toggleSelection(active);
        return KeyEventResult.handled;
      }
      if (active != null && bound(AppShortcutIds.preview)) {
        _openWithPreview(context, active, state);
        return KeyEventResult.handled;
      }
    }
    if (bound(AppShortcutIds.selectAll)) {
      state.selectAll();
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.clearSelection) && state.selectedFiles.isNotEmpty) {
      state.clearSelection();
      return KeyEventResult.handled;
    }

    if (bound(AppShortcutIds.delete) && state.selectedFiles.isNotEmpty) {
      _deleteSelection(context, state);
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.rename) && state.selectedFiles.length == 1) {
      showFileRenameDialog(
        context: context,
        filePath: state.selectedFiles.first.path,
        onSuccess: state.refresh,
      );
      return KeyEventResult.handled;
    }
    // The three the context menu already offers. Each acts on the selection
    // the same way its menu row does, except where "the selection" would make
    // it hostile: revealing N folders at once is noise, and opening a dozen
    // files in their default apps is a trap, so those take the first and the
    // only one respectively.
    if (bound(AppShortcutIds.copyFileName) && state.selectedFiles.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: state.selectedFiles.map((f) => f.name).join('\n')));
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.revealInFileManager) && state.selectedFiles.isNotEmpty) {
      FileUtils.openFolder(state.selectedFiles.first.path);
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.openWithSystem) &&
        state.selectedFiles.length == 1 &&
        state.selectedFiles.first.category != FileCategory.other) {
      FileUtils.openPath(state.selectedFiles.first.path);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bool isMobile = Platform.isIOS || Platform.isAndroid;

    if (isMobile) {
      return const BrowserMobileRestriction();
    }

    return _buildDesktopLayout(l10n);
  }

  Widget _buildDesktopLayout(AppLocalizations l10n) {
    // Unlistened: the layout hands this down for its actions, and every piece
    // that *draws* something out of it — the header's counts, the filter
    // bar's chips, the selection bar, each tile — now subscribes to the slice
    // it draws. The layout itself has no reason to rebuild when a file is
    // picked, and rebuilding it took the whole browser with it.
    final browser = Provider.of<FileBrowserState>(context, listen: false);
    final staging = context.select<FileStagingState, _StagingInputs>(_stagingInputs);
    final scheme = Theme.of(context).colorScheme;
    final isNarrow = Responsive.isNarrow(context);
    // `⌘\` and the header's button drive the same app-level preference the
    // workbench's sidebar button does — one list of folders, one answer to
    // "is it showing".
    final showFolderColumn = context.select<AppState, bool>((s) => s.isSidebarExpanded);

    // The column earns its width the moment there is something in it, and
    // only the first time — reopening it after the user closed it would be
    // the app arguing with them. What opened on its own closes on its own:
    // once the list is emptied the column gives the grid its 320px back, and
    // the next staged file opens it again. A column the user opened by hand
    // (or kept open) while it was empty is theirs and stays.
    if (staging.count > 0 && !_stagingAutoOpened) {
      _stagingAutoOpened = true;
      _stagingOpen = true;
    } else if (staging.count == 0 && _stagingAutoOpened) {
      if (_stagingPane.hasFocus) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _gridPane.requestFocus();
        });
      }
      _stagingAutoOpened = false;
      _stagingOpen = false;
    }

    // Below 1000 the grid cannot spare the column, so staging slides out from
    // the right edge instead (`1c`).
    final showStagingColumn = _stagingOpen && !isNarrow;

    return Focus(
      // Not autofocused: the grid pane below takes the keyboard instead, so
      // the selection keys work on a freshly opened screen. This node stays
      // the L1 handler either way — events bubble up to it from whichever
      // pane holds focus.
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        key: _scaffoldKey,
        // Transparent over the window's backdrop, exactly as `A1` does it: the
        // columns and the header are opaque and paint over the mesh, and the
        // file grid between them does not. Falls back to the canvas colour
        // where there is no custom window frame to show through to.
        backgroundColor: usesCustomWindowChrome ? Colors.transparent : scheme.surfaceContainer,
        drawer: isNarrow
            ? Drawer(
                width: _drawerWidth,
                // No active-pane rule in a drawer: it is the only thing on
                // screen while it is open, so there is nothing to tell apart.
                child: FocusPane(
                  node: _treePane,
                  pane: ShortcutPane.tree,
                  showActiveEdge: false,
                  child: const UnifiedSidebar(useFileBrowserState: true),
                ),
              )
            : null,
        endDrawer: isNarrow
            ? Drawer(
                width: kStagingPanelWidth,
                child: FocusPane(
                  node: _stagingPane,
                  pane: ShortcutPane.staging,
                  showActiveEdge: false,
                  child: BrowserStagingPanel(
                    destination: staging.destination,
                    onPaste: (mode) {
                      _scaffoldKey.currentState?.closeEndDrawer();
                      runStagingPaste(context, mode: mode);
                    },
                  ),
                ),
              )
            : null,
        // Opened from the header only: an edge-swipe zone on a desktop window
        // would sit over the grid's scrollbar.
        endDrawerEnableOpenDragGesture: false,
        onDrawerChanged: (open) {
          if (!open) _gridPane.requestFocus();
        },
        onEndDrawerChanged: (open) {
          if (!open) _gridPane.requestFocus();
          if (open != _stagingDrawerOpen) setState(() => _stagingDrawerOpen = open);
        },
        bottomNavigationBar: const AppRunConsole(onExpand: showTaskQueueSheet),
        body: Padding(
          // The narrow desktop dock must not cover keyboard-reachable actions
          // or the active file. The shell supplies its clearance as padding.
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: Row(
            children: [
              if (!isNarrow && showFolderColumn) ...[
                PanelCard(
                  width: _sidebarWidth,
                  shape: PanelShape.column,
                  child: FocusPane(
                    node: _treePane,
                    pane: ShortcutPane.tree,
                    child: const UnifiedSidebar(useFileBrowserState: true),
                  ),
                ),
                PanelResizer(
                  shape: PanelShape.column,
                  onDrag: (dx) => setState(() {
                    _dragSidebarWidth = ((_dragSidebarWidth ?? _sidebarWidth) + dx).clamp(
                      _minSidebarWidth - _kDragSlack,
                      _maxSidebarWidth + _kDragSlack,
                    );
                    _sidebarWidth = _dragSidebarWidth!.clamp(_minSidebarWidth, _maxSidebarWidth);
                  }),
                  onDragEnd: () {
                    _dragSidebarWidth = null;
                    context.read<AppState>().uiPrefs.savePanelWidth(
                      UiPanel.browserSidebar,
                      _sidebarWidth,
                    );
                  },
                ),
              ],
              Expanded(
                child: PanelCard(
                  shape: PanelShape.column,
                  // The centre column paints nothing; its header and filter bar
                  // carry their own opaque grounds and the grid below them is
                  // bare.
                  ground: Colors.transparent,
                  child: Column(
                    children: [
                      BrowserHeader(
                        state: browser,
                        stagingCount: staging.count,
                        stagingOpen: isNarrow ? _stagingDrawerOpen : _stagingOpen,
                        onStagingPressed: () {
                          if (isNarrow) {
                            _scaffoldKey.currentState?.openEndDrawer();
                          } else {
                            _toggleStagingPanel();
                          }
                        },
                        searchController: _searchController,
                        searchFocusNode: _searchFocusNode,
                        searchOpen: _searchOpen,
                        onSearchOpen: _focusSearch,
                        onSearchChanged: browser.setSearchQuery,
                        onRefresh: () => _refresh(browser),
                        onOpenDrawer: isNarrow
                            ? () => _scaffoldKey.currentState?.openDrawer()
                            : null,
                        folderPanelOpen: showFolderColumn,
                        onToggleFolderPanel: isNarrow ? null : _toggleFolderPanel,
                      ),
                      BrowserFilterBar(state: browser),
                      BrowserOutline(
                        spy: _outline,
                        onJump: _jumpToSection,
                        onShowOnly: browser.setExclusiveDirectory,
                        onRemove: browser.toggleDirectory,
                        onReveal: (path) => _revealFolder(browser, path),
                        onReAuthorize: (path) => _reAuthorizeFolder(browser, path),
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: FocusPane(
                                node: _gridPane,
                                pane: ShortcutPane.grid,
                                autofocus: true,
                                onKeyEvent: _handleGridKeys,
                                child: BrowserFileArea(
                                  navigation: _navigation,
                                  pendingRefreshes: _pendingRefreshes,
                                  scrollController: _scroll,
                                  outline: _outline,
                                  onTap: (file) => _handleSelectionTap(browser, file),
                                  onDoubleTap: (file) {
                                    _navigation.point(file.path);
                                    _gridPane.requestFocus();
                                    _openWithPreview(context, file, browser);
                                  },
                                  onSecondaryTap: (file, pos) {
                                    _navigation.point(file.path);
                                    _gridPane.requestFocus();
                                    _showContextMenu(context, file, pos);
                                  },
                                ),
                              ),
                            ),
                            Positioned(
                              left: AppSpace.s16,
                              right: AppSpace.s16,
                              bottom: BrowserSelectionBar.bottomInset,
                              child: Center(
                                child: BrowserSelectionBar(
                                  onAiRename: () => _showAiRenameDialog(context),
                                  onAddToStaging: () => _addSelectionToStaging(
                                    browser,
                                    Provider.of<FileStagingState>(context, listen: false),
                                  ),
                                  onDelete: () => _deleteSelection(context, browser),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showStagingColumn)
                FocusPane(
                  node: _stagingPane,
                  pane: ShortcutPane.staging,
                  child: BrowserStagingPanel(
                    destination: staging.destination,
                    onPaste: (mode) => runStagingPaste(context, mode: mode),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _addSelectionToStaging(FileBrowserState state, FileStagingState staging) {
    staging.addAll(state.selectedFiles);
  }

  /// The floating bar's delete and the Delete key are the same act on the
  /// same set — `B1c · 1c`. The selection is copied here because the run
  /// refreshes the browser at the end, which rewrites it.
  void _deleteSelection(BuildContext context, FileBrowserState state) {
    final staging = Provider.of<FileStagingState>(context, listen: false);
    runFileDelete(
      context,
      state.selectedFiles.toList(),
      protectedRoots: state.sourceDirectories,
      // The staging marks on those paths are now genuinely missing — what
      // `revalidate` exists to report. The selection is not cleared here:
      // pruning it against what is still on disk is already `refresh`'s job,
      // and doing it twice would get a half-failed run wrong.
      onDeleted: () async {
        await staging.revalidate();
        await state.refresh();
      },
    );
  }

  /// Single click toggles one file; Shift+click extends the selection from the
  /// last plain click to this one (see [FileBrowserState.selectRangeTo]).
  void _handleSelectionTap(FileBrowserState state, BrowserFile file) {
    _navigation.point(file.path);
    _gridPane.requestFocus();
    if (HardwareKeyboard.instance.isShiftPressed) {
      state.selectRangeTo(file);
    } else {
      state.toggleSelection(file);
    }
  }

  void _openWithPreview(BuildContext context, BrowserFile file, FileBrowserState state) {
    if (file.category == FileCategory.image || file.category == FileCategory.video) {
      final mediaFiles = state.filteredFiles
          .where((f) => f.category == file.category)
          .map((f) => AppImage(path: f.path, name: f.name))
          .toList();
      final idx = mediaFiles.indexWhere((m) => m.path == file.path);
      // The scope is passed from the list view too: its rows carry no Hero, so
      // the tag simply finds no match there and the route's fade covers it.
      showMediaPreview(
        context,
        galleryImages: mediaFiles,
        initialIndex: idx >= 0 ? idx : 0,
        heroScope: kBrowserPreviewHeroScope,
      );
    } else {
      _handleOpenFile(file);
    }
  }

  Future<void> _handleOpenFile(BrowserFile file) async {
    await FileUtils.openPath(file.path);
  }

  void _showAiRenameDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AiRenameDialog(),
    );
  }

  void _showContextMenu(BuildContext context, BrowserFile file, Offset position) {
    final state = Provider.of<AppState>(context, listen: false).fileBrowserState;
    showFileContextMenu(
      context: context,
      file: file,
      position: position,
      workbenchUIState: Provider.of<WorkbenchUIState>(context, listen: false),
      onRefresh: state.refresh,
    );
  }
}

/// What the layout itself draws out of the staging area: whether the column
/// has earned its width, where a paste would land, and the count on the
/// header's button. Not `items` — the column reads those.
typedef _StagingInputs = ({int count, String? destination});

_StagingInputs _stagingInputs(FileStagingState s) => (count: s.count, destination: s.destination);
