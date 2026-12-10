import 'dart:io';
import 'dart:math' as math;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/constants.dart';
import '../../../core/design_tokens.dart';
import '../../../core/thumbnail_fit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../services/files/persistent_media_service.dart';
import '../../../state/app_state.dart';
import '../../../state/gallery_state.dart';
import '../../../state/workbench_ui_state.dart';
import '../../../widgets/dialogs/thumbnail_size_dialog.dart';
import '../../../widgets/files/thumbnail_fit_toggle.dart';
import '../../../widgets/glass/app_glass.dart';
import '../../../widgets/glass/app_glass_menu.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/ui/app_action_target.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_menu_anchor.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../workbench_layout.dart';
import 'gallery/gallery_selection_bar.dart';

/// The workbench's tab indices, named.
abstract final class WorkbenchTab {
  static const int image = 0;
  static const int comparator = 1;
  static const int mask = 2;
  static const int crop = 3;
  static const int assistant = 4;
  static const int video = 5;
  static const int imageProcessing = AppConstants.workbenchImageProcessingTab;

  /// The two tabs that are the gallery: image and video generation.
  static bool isGallery(int index) => index == image || index == video;
  static bool isMode(int index) => isGallery(index) || index == imageProcessing;
}

/// Picks images from the system gallery into the temporary workspace.
Future<void> pickImagesIntoWorkspace(BuildContext context, GalleryState galleryState) async {
  try {
    final picked = await ImagePicker().pickMultiImage();
    for (final file in picked) {
      final path = await PersistentMediaService.instance.importFile(file.path);
      final image = await AppImage.fromPathAsync(path, name: file.name);
      galleryState.addDroppedFiles([image]);
      galleryState.setViewMode(GalleryViewMode.temp);
    }
  } catch (error) {
    if (context.mounted) {
      AppSnackBar.error(context, AppLocalizations.of(context)!.importFailed('$error'));
    }
  }
}

/// Takes a photo into durable app storage (touch platforms).
Future<void> takePhotoIntoWorkspace(BuildContext context, GalleryState galleryState) async {
  try {
    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return;
    final path = await PersistentMediaService.instance.importFile(photo.path);
    final image = await AppImage.fromPathAsync(path, name: photo.name);
    galleryState.addDroppedFiles([image]);
    galleryState.setViewMode(GalleryViewMode.temp);
  } catch (error) {
    if (context.mounted) {
      AppSnackBar.error(context, AppLocalizations.of(context)!.importFailed('$error'));
    }
  }
}

enum _View { sources, results, workspace }

/// Icon actions the gallery bar folds into its overflow menu, cheapest-meaning
/// first (`A1` spec: 导入 → 刷新 → 填充 → 尺寸 → 排序).
enum _Fold { import, refresh, fit, size, sort }

/// Which of the three gallery views [GalleryState] is currently showing.
_View _currentView(GalleryState s) {
  if (s.viewMode == GalleryViewMode.temp) return _View.workspace;
  final bool isResult =
      s.viewMode == GalleryViewMode.processed ||
      (s.viewMode == GalleryViewMode.folder && s.folderViewIsResult);
  return isResult ? _View.results : _View.sources;
}

/// The tab strip's gallery item. The gallery is two tabs (image and video);
/// this one item stands for both and returns to whichever was open last.
const int _kGalleryTab = -1;

/// The `tune` button's one action, shared by both rows of the bar.
///
/// Where the column is detached — a drawer on a tablet, a sheet on a phone —
/// it is *opened*. The `⇧⌘\` preference governs the inline column and
/// nothing else, so reaching for it first left the button dead wherever the
/// column was detached *and* the preference collapsed: the press expanded a
/// preference no one could see and opened nothing, and the panel arrived
/// only on the second press. Collapse the column on a desktop window, then
/// narrow it to a tablet, and that is the state you are in.
void _openRightPanel(BuildContext context, {required bool configCollapsed}) {
  final layout = context.read<WorkbenchLayoutState>();
  if (!layout.rightPanelDetached && configCollapsed) {
    context.read<AppState>().setConfigPanelExpanded(true);
    return;
  }
  layout.openRightPanel();
}

/// What a tool tab's controls are guaranteed before the tab strip folds into
/// a menu to make room for them: enough for their overflow button and a
/// primary action.
const double _kControlsFloor = 3 * AppSize.control;

class _ToolDef {
  const _ToolDef(this.index, this.icon, this.shortLabel, this.fullLabel);
  final int index;
  final IconData icon;
  final String shortLabel;
  final String fullLabel;
}

/// The tab strip's five items (`00e · 1b`): 画廊 / 对比器 / 蒙版 / 裁剪 / 助手.
List<_ToolDef> _tabs(AppLocalizations l10n) => [
  _ToolDef(_kGalleryTab, Icons.grid_view, l10n.wbToolGalleryShort, l10n.wbToolGalleryShort),
  _ToolDef(WorkbenchTab.comparator, Icons.compare, l10n.wbToolComparatorShort, l10n.comparator),
  _ToolDef(WorkbenchTab.mask, Icons.brush_outlined, l10n.wbToolMaskShort, l10n.maskEditor),
  _ToolDef(WorkbenchTab.crop, Icons.crop, l10n.wbToolCropShort, l10n.cropAndResize),
  _ToolDef(
    WorkbenchTab.assistant,
    Icons.auto_awesome_outlined,
    l10n.wbToolAssistantShort,
    l10n.promptOptimizer,
  ),
];

List<GlassSegment<int>> _tabSegments(List<_ToolDef> tabs) => [
  for (final t in tabs)
    GlassSegment(value: t.index, label: t.shortLabel, icon: t.icon, tooltip: t.fullLabel),
];

List<GlassSegment<int>> _modeSegments(AppLocalizations l10n) => [
  GlassSegment(value: WorkbenchTab.image, label: l10n.wbModeImage, icon: Icons.image_outlined),
  GlassSegment(
    value: WorkbenchTab.imageProcessing,
    label: l10n.wbImageProcessing,
    icon: Icons.layers_outlined,
  ),
  GlassSegment(value: WorkbenchTab.video, label: l10n.wbModeVideo, icon: Icons.movie_outlined),
];

/// The three views, always all three: a segment that appeared only while it
/// was the view could be left but never returned to, and it moved the bar's
/// width on the way in and out.
///
/// [iconOnly] is the switch's last step before it scrolls: the sidebar's
/// icons for the three views, their names kept as tooltips. The labelled form
/// carries no icons, as the spec draws it.
List<GlassSegment<_View>> _viewSegments(
  AppLocalizations l10n, {
  required bool phone,
  bool iconOnly = false,
}) => [
  GlassSegment(
    value: _View.sources,
    label: phone ? l10n.galleryViewSourcesShort : l10n.allSources,
    icon: iconOnly ? Icons.photo_library_outlined : null,
    tooltip: l10n.allSources,
  ),
  GlassSegment(
    value: _View.results,
    label: phone ? l10n.galleryViewResultsShort : l10n.allResults,
    icon: iconOnly ? Icons.auto_awesome_motion_outlined : null,
    tooltip: l10n.allResults,
  ),
  GlassSegment(
    value: _View.workspace,
    label: l10n.galleryViewWorkspace,
    icon: iconOnly ? Icons.inbox_outlined : null,
    tooltip: l10n.tempWorkspace,
  ),
];

/// The Tools menu button's width; [label] is what it shows — the active
/// tool's name on a tool tab, 「工具」 otherwise.
double _toolsMenuWidth(
  BuildContext context,
  AppLocalizations l10n, {
  required bool compact,
  String? label,
}) => compact
    ? 10 + AppSize.iconLg + 4 + AppSize.iconMd + 10
    : GlassIconButton.widthFor(context, label: label ?? l10n.wbTools, hasIcon: false) +
          4 +
          AppSize.iconMd;

double _tabStripWidth(BuildContext context, List<_ToolDef> tabs, {required bool labels}) =>
    GlassSegmented.widthFor(context, _tabSegments(tabs), showLabels: labels, dense: true);

/// A phone bar's bare icon actions and its Tools menu (`A1 · 1e`: 40 / 36).
const double _kPhoneIcon = AppSize.large;
const double _kPhoneMenuHeight = 36;

/// Whether the tab strip keeps its labels on a bar [width] wide.
///
/// One answer for all six tabs, because the strip must not change size when
/// only the tab changes (`00e · 1b` 降级 4: 六屏同时发生，仍不跳). It is the
/// width at which the gallery's bar fits whole — the busiest of the six — so
/// on the gallery the strip keeps its labels exactly while nothing else on
/// the bar has had to give way.
bool _tabLabelsFit(BuildContext context, double width) {
  final l10n = AppLocalizations.of(context)!;
  return _sumWithGaps([
        AppSize.control,
        _tabStripWidth(context, _tabs(l10n), labels: true),
        GlassDivider.extent,
        GlassSegmented.widthFor(context, _modeSegments(l10n), showLabels: true),
        GlassSegmented.widthFor(context, _viewSegments(l10n, phone: false), showLabels: true),
        GlassDivider.extent,
        ..._Fold.values.map((_) => AppSize.control),
        AppSize.control, // more
      ]) <=
      width;
}

/// The one toolbar of the workbench (`00e · 1b`, `00e · 2b`).
///
/// Desktop and tablet: a G2 glass bar, 44 tall at r16, floating 10px inside
/// the workbench across all three columns — the side panels and the gallery
/// start under it, so the tab strip holds its window position whichever panel
/// comes or goes. Phone: the screen's one full-width G1 bar at the top.
///
/// Every tab lays the bar out the same way:
/// `[sidebar toggle] [tab strip] | [this tab's own controls …] [actions]`.
/// The strip is the one fixed part — same place, same width, only the
/// selection moves. Its 画廊 item replaces the back button the tools had.
///
/// A phone has no room for the strip. The gallery bar is
/// `[menu] [image/video] [Tools ▾] … [sources/results] [⋮]` (`A1 · 1e`);
/// a tool's bar is `[back or menu] [<tool> ▾] [its controls]` (`A3a · 1d`,
/// `A4 · 1b`), where the menu names the active tool and leads anywhere else.
///
/// Degrades by measurement, never by breakpoint (four languages, scaled
/// text). Gallery: the image/video labels go; then import, refresh, fit,
/// size and sort fold into the overflow menu one at a time; then the strip
/// collapses into a Tools menu; the view switch never gives way and scrolls
/// if it must. The strip's own labels go by [_tabLabelsFit], at the same bar
/// width on every tab.
class WorkbenchGlassToolbar extends StatefulWidget {
  const WorkbenchGlassToolbar({
    super.key,
    required this.tabController,
    this.phone = false,
    this.galleryTarget = WorkbenchTab.image,
    this.toolControls,
    this.toolControlsWidth = 0,
  });

  final TabController tabController;

  /// The phone's full-width bar instead of the floating one.
  final bool phone;

  /// The gallery tab the strip's 画廊 item returns to — image or video,
  /// whichever was open last.
  ///
  /// Held by the screen rather than here, because `⌘⌥1` stands for this same
  /// item and has to land in the same place; two copies of "where was I"
  /// would be two answers to one question.
  final int galleryTarget;

  /// A tool tab's own controls, laid out in the rest of the bar after the
  /// tab strip (`A4-A6`: the tools share the header's place and height and
  /// only swap its contents). They fill the slot they are given and degrade
  /// inside it.
  final Widget? toolControls;

  /// The width [toolControls] would take with everything labelled. The strip
  /// folds into a menu before the controls get less than this or
  /// [_kControlsFloor], whichever is smaller.
  final double toolControlsWidth;

  static const double height = 44;
  static const double inset = AppSpace.s10;

  /// Space content under the floating bar leaves above itself.
  static const double clearance = inset + height + inset;

  /// The phone bar's own row height.
  static const double phoneHeight = 56;

  static const double _barPadding = 6;
  static const double _gap = 4;

  @override
  State<WorkbenchGlassToolbar> createState() => _WorkbenchGlassToolbarState();
}

class _WorkbenchGlassToolbarState extends State<WorkbenchGlassToolbar> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.tabController,
      builder: (context, _) {
        final active = widget.tabController.index;

        final row = LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return WorkbenchTab.isMode(active)
                ? _GalleryRow(
                    tabController: widget.tabController,
                    active: active,
                    width: width,
                    phone: widget.phone,
                  )
                : _ToolRow(
                    tabController: widget.tabController,
                    active: active,
                    width: width,
                    phone: widget.phone,
                    galleryTarget: widget.galleryTarget,
                    controls: widget.toolControls,
                    controlsWidth: widget.toolControlsWidth,
                  );
          },
        );

        if (widget.phone) {
          return AppGlass(
            grade: GlassGrade.bar,
            edges: GlassEdges.bottom,
            shadow: false,
            child: SizedBox(
              height: WorkbenchGlassToolbar.phoneHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: WorkbenchGlassToolbar._barPadding),
                child: row,
              ),
            ),
          );
        }
        return SizedBox(
          height: WorkbenchGlassToolbar.height,
          child: AppGlass(
            grade: GlassGrade.float,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            padding: const EdgeInsets.symmetric(horizontal: WorkbenchGlassToolbar._barPadding),
            child: row,
          ),
        );
      },
    );
  }
}

/// Lays [children] out with the bar's 4px gap.
Widget _barRow(List<Widget> children) => Row(
  children: [
    for (int i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(width: WorkbenchGlassToolbar._gap),
      children[i],
    ],
  ],
);

double _sumWithGaps(List<double> widths) =>
    widths.fold<double>(0, (a, b) => a + b) +
    WorkbenchGlassToolbar._gap * (widths.length - 1) +
    WorkbenchGlassToolbar._barPadding * 2;

/// The tab strip itself: the 画廊 item is selected on either gallery tab.
Widget _tabStrip({
  required List<_ToolDef> tabs,
  required int active,
  required bool labels,
  required bool phone,
  required ValueChanged<int> onSelect,
}) => GlassSegmented<int>(
  segments: _tabSegments(tabs),
  value: WorkbenchTab.isMode(active) ? _kGalleryTab : active,
  onChanged: onSelect,
  showLabels: labels,
  accent: true,
  dense: true,
  segmentHeight: phone ? AppSize.control : AppSize.compact,
);

/// The bar's first control on every tab, so the strip after it never moves.
/// A tab without a left panel keeps it, disabled.
class _SidebarToggle extends StatelessWidget {
  const _SidebarToggle({this.size = AppSize.control});

  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.watch<WorkbenchLayoutState>();
    final isSidebarExpanded = context.select<AppState, bool>((s) => s.isSidebarExpanded);

    if (!layout.hasLeftPanel) {
      return GlassIconButton(
        icon: Icons.menu,
        tooltip: l10n.workbench,
        size: size,
        onPressed: null,
      );
    }
    if (layout.leftInDrawer) {
      return GlassIconButton(
        icon: Icons.menu,
        tooltip: l10n.workbench,
        size: size,
        onPressed: layout.openLeftPanel,
      );
    }
    return GlassIconButton(
      icon: isSidebarExpanded ? Icons.menu_open : Icons.menu,
      tooltip: l10n.workbench,
      size: size,
      onPressed: () => context.read<AppState>().setSidebarExpanded(!isSidebarExpanded),
    );
  }
}

class _GalleryRow extends StatelessWidget {
  const _GalleryRow({
    required this.tabController,
    required this.active,
    required this.width,
    required this.phone,
  });

  final TabController tabController;
  final int active;
  final double width;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.watch<WorkbenchLayoutState>();
    final fit = context.select<AppState, ThumbnailFit>((s) => s.thumbnailFit);
    // The row shows which of the three views is current and nothing else out
    // of the gallery; a `watch` put the whole toolbar — segments, tool menu,
    // both glass shells — on the notifier's every tick, including each
    // selection change and each frame of a size drag.
    final view = context.select<GalleryState, _View>(_currentView);
    final gallery = Provider.of<GalleryState>(context, listen: false);
    final tabs = _tabs(l10n);

    final processing = active == WorkbenchTab.imageProcessing;
    final modeSegments = _modeSegments(l10n);
    final labelledViews = _viewSegments(l10n, phone: phone);
    final iconViews = _viewSegments(l10n, phone: phone, iconOnly: true);

    final tabLabels = !phone && _tabLabelsFit(context, width);
    bool labels = true;
    bool toolsInline = !phone;
    bool toolsMenuCompact = false;
    final folded = <_Fold>{if (phone || processing) ..._Fold.values};
    // The way back to the parameter column: when it is a drawer, and also
    // when `⇧⌘\` has collapsed it inline. A column you can only bring back
    // with a shortcut you already know about is a trap.
    //
    // `canShowRightPanel` is what keeps the offer honest: on a tab with no
    // parameter column the preference is still collapsed, and without this
    // the button would appear there and bring nothing back.
    final configCollapsed = !context.select<AppState, bool>((s) => s.isConfigPanelExpanded);
    final showTune =
        !phone && (layout.rightInDrawer || (configCollapsed && layout.canShowRightPanel));

    bool viewLabels = true;
    double viewNatural() => viewLabels
        ? GlassSegmented.widthFor(context, labelledViews, showLabels: true)
        : GlassSegmented.widthFor(context, iconViews, showLabels: false);
    final barIcon = phone ? _kPhoneIcon : AppSize.control;

    double measure() {
      final inlineIcons = _Fold.values.where((f) => !folded.contains(f)).length;
      final widths = <double>[
        barIcon, // sidebar
        if (toolsInline)
          _tabStripWidth(context, tabs, labels: tabLabels)
        else
          _toolsMenuWidth(context, l10n, compact: toolsMenuCompact),
        if (!phone) GlassDivider.extent,
        GlassSegmented.widthFor(context, modeSegments, showLabels: labels, dense: phone),
        if (!processing) viewNatural(),
        if (inlineIcons > 0) GlassDivider.extent,
        for (int i = 0; i < inlineIcons; i++) AppSize.control,
        if (!processing) barIcon, // more
        if (showTune) AppSize.control,
      ];
      return _sumWithGaps(widths);
    }

    if (measure() > width) labels = false;
    if (!phone) {
      for (final f in _Fold.values) {
        if (measure() <= width) break;
        folded.add(f);
      }
      if (measure() > width) toolsInline = false;
    }
    if (measure() > width) toolsMenuCompact = true;
    // The view switch gives way last: its labels go only once everything else
    // has, and past that it keeps what is left and scrolls inside it.
    if (measure() > width) viewLabels = false;
    final viewWidth = math.max(
      0.0,
      math.min(viewNatural(), width - (measure() - (processing ? 0 : viewNatural()))),
    );

    final appState = context.read<AppState>();
    void goTo(int index) => tabController.index = index;
    // On a gallery tab the strip's 画廊 item is where you already are.
    void select(int index) {
      if (index != _kGalleryTab) goTo(index);
    }

    // The gallery item is where you already are; the menu offers the tools.
    final toolsMenu = _ToolsMenuButton(
      tools: tabs.sublist(1),
      activeIndex: active,
      onSelect: select,
      includeCapture: phone,
      compact: toolsMenuCompact,
      height: phone ? _kPhoneMenuHeight : AppSize.control,
    );
    final modeSwitch = GlassSegmented<int>(
      segments: modeSegments,
      value: active,
      onChanged: goTo,
      showLabels: labels,
      accent: true,
      dense: phone,
      segmentHeight: phone ? AppSize.control : AppSize.compact,
    );

    final children = <Widget>[
      _SidebarToggle(size: barIcon),
      if (phone) ...[
        modeSwitch,
        toolsMenu,
      ] else ...[
        if (toolsInline)
          _tabStrip(tabs: tabs, active: active, labels: tabLabels, phone: phone, onSelect: select)
        else
          toolsMenu,
        const GlassDivider(),
        modeSwitch,
      ],
      const Expanded(child: SizedBox()),
      if (!processing)
        SizedBox(
          width: viewWidth,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: GlassSegmented<_View>(
              segments: viewLabels ? labelledViews : iconViews,
              value: view,
              showLabels: viewLabels,
              segmentHeight: phone ? AppSize.control : AppSize.compact,
              onChanged: (v) => gallery.setViewMode(switch (v) {
                _View.sources => GalleryViewMode.all,
                _View.results => GalleryViewMode.processed,
                _View.workspace => GalleryViewMode.temp,
              }),
            ),
          ),
        ),
      if (_Fold.values.any((f) => !folded.contains(f))) const GlassDivider(),
      if (!folded.contains(_Fold.sort)) const _GallerySortButton(),
      if (!folded.contains(_Fold.size)) const _ThumbnailSizeButton(),
      if (!folded.contains(_Fold.fit))
        GlassIconButton(
          icon: thumbnailFitIcon(fit),
          active: fit == ThumbnailFit.fill,
          tooltip: thumbnailFitLabel(l10n, fit),
          onPressed: () => appState.setThumbnailFit(
            fit == ThumbnailFit.fill ? ThumbnailFit.fit : ThumbnailFit.fill,
          ),
        ),
      if (!folded.contains(_Fold.refresh))
        GlassIconButton(
          icon: Icons.refresh,
          tooltip: l10n.refresh,
          onPressed: gallery.refreshImages,
        ),
      if (!folded.contains(_Fold.import))
        GlassIconButton(
          icon: Icons.add_photo_alternate_outlined,
          tooltip: l10n.importFromGallery,
          onPressed: () => pickImagesIntoWorkspace(context, gallery),
        ),
      if (!processing) _GalleryOverflowMenu(folded: folded, phone: phone, size: barIcon),
      if (showTune)
        GlassIconButton(
          icon: Icons.tune,
          tooltip: l10n.wbGenerationConfig,
          onPressed: () => _openRightPanel(context, configCollapsed: configCollapsed),
        ),
    ];

    return _barRow(children);
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({
    required this.tabController,
    required this.active,
    required this.width,
    required this.phone,
    required this.galleryTarget,
    required this.controls,
    required this.controlsWidth,
  });

  final TabController tabController;
  final int active;
  final double width;
  final bool phone;

  /// The gallery tab the strip's 画廊 item opens.
  final int galleryTarget;
  final Widget? controls;
  final double controlsWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final layout = context.watch<WorkbenchLayoutState>();
    final tabs = _tabs(l10n);
    // Same escape hatch as the gallery row's, and the same guard: the mask
    // and crop tools have no parameter column, and the comparator's appears
    // only with its metadata switch on, so `canShowRightPanel` is what stops
    // this offering a column that is not there.
    final configCollapsed = !context.select<AppState, bool>((s) => s.isConfigPanelExpanded);
    final showTune = layout.rightInDrawer || (configCollapsed && layout.canShowRightPanel);

    final tabLabels = !phone && _tabLabelsFit(context, width);
    final controlsFloor = controls == null ? 0.0 : math.min(controlsWidth, _kControlsFloor);
    final leading = phone ? _kPhoneIcon : AppSize.control;
    final activeLabel = tabs.where((t) => t.index == active).firstOrNull?.shortLabel;
    // A phone never gets the strip (`A3a · 1d`, `A4 · 1b`): the menu names the
    // active tool instead.
    bool inline = !phone;
    bool compact = false;
    double measure() => _sumWithGaps([
      leading,
      inline
          ? _tabStripWidth(context, tabs, labels: tabLabels)
          : _toolsMenuWidth(context, l10n, compact: compact, label: activeLabel),
      if (controls != null) ...[if (!phone) GlassDivider.extent, controlsFloor],
      if (showTune) AppSize.control,
    ]);
    if (measure() > width) inline = false;
    if (measure() > width) compact = true;

    void select(int index) => tabController.index = index == _kGalleryTab ? galleryTarget : index;

    return _barRow([
      // A phone tool with no panel to open leads with the way back instead
      // (`A4 · 1b`); everywhere else the toggle holds the strip's place.
      if (phone && !layout.hasLeftPanel)
        GlassIconButton(
          icon: Icons.arrow_back,
          tooltip: l10n.back,
          size: leading,
          onPressed: () => select(_kGalleryTab),
        )
      else
        _SidebarToggle(size: leading),
      if (inline)
        _tabStrip(tabs: tabs, active: active, labels: tabLabels, phone: phone, onSelect: select)
      else
        _ToolsMenuButton(
          tools: tabs,
          activeIndex: active,
          onSelect: select,
          includeCapture: false,
          compact: compact,
          height: phone ? _kPhoneMenuHeight : AppSize.control,
        ),
      if (controls != null) ...[
        if (!phone) const GlassDivider(),
        Expanded(child: controls!),
      ] else
        const Expanded(child: SizedBox()),
      if (showTune)
        GlassIconButton(
          icon: Icons.tune,
          tooltip: l10n.wbGenerationConfig,
          onPressed: () => _openRightPanel(context, configCollapsed: configCollapsed),
        ),
    ]);
  }
}

/// The tab strip collapsed into one menu (`A1 · 1e` 「工具」). On a phone it
/// also carries capture and import, which have no other home there.
class _ToolsMenuButton extends StatelessWidget {
  const _ToolsMenuButton({
    required this.tools,
    required this.activeIndex,
    required this.onSelect,
    required this.includeCapture,
    this.compact = false,
    this.height = AppSize.control,
  });

  final List<_ToolDef> tools;
  final int activeIndex;
  final ValueChanged<int> onSelect;
  final bool includeCapture;
  final double height;

  /// Glyph and chevron only — the last step before the bar scrolls.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final gallery = context.read<GalleryState>();
    final activeTool = tools.where((t) => t.index == activeIndex).firstOrNull;
    final isTouch = Platform.isAndroid || Platform.isIOS;

    return AppMenuAnchor(
      menuChildren: [
        for (final t in tools)
          MenuItemButton(
            leadingIcon: Icon(
              t.icon,
              size: AppSize.iconLg,
              color: t.index == activeIndex ? scheme.primary : null,
            ),
            onPressed: () => onSelect(t.index),
            child: Text(t.fullLabel),
          ),
        if (includeCapture) ...[
          const Divider(height: 9),
          if (isTouch)
            MenuItemButton(
              leadingIcon: const Icon(Icons.photo_camera_outlined, size: AppSize.iconLg),
              onPressed: () => takePhotoIntoWorkspace(context, gallery),
              child: Text(l10n.takePhoto),
            ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.add_photo_alternate_outlined, size: AppSize.iconLg),
            onPressed: () => pickImagesIntoWorkspace(context, gallery),
            child: Text(l10n.importFromGallery),
          ),
        ],
      ],
      builder: (context, controller, _) {
        final glass = GlassInk.maybeOf(context);
        final ink = glass?.ink ?? scheme.onSurface;
        final isActive = activeTool != null;
        return AppActionTarget(
          label: activeTool?.fullLabel ?? l10n.wbTools,
          onTap: () => controller.isOpen ? controller.close() : controller.open(),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isActive || controller.isOpen ? scheme.accentTint : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (compact)
                    Tooltip(
                      message: activeTool?.fullLabel ?? l10n.wbTools,
                      child: Icon(
                        activeTool?.icon ?? Icons.handyman_outlined,
                        size: AppSize.iconLg,
                        color: isActive ? scheme.primary : ink,
                      ),
                    )
                  else
                    Text(
                      activeTool?.shortLabel ?? l10n.wbTools,
                      style: GlassIconButton.labelStyle(context).copyWith(
                        fontWeight: FontWeight.w500,
                        color: isActive ? scheme.onAccentTint : ink,
                      ),
                    ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.expand_more,
                    size: AppSize.iconMd,
                    color: isActive ? scheme.onAccentTint : ink,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

String _gallerySortFieldLabel(GallerySortField field, AppLocalizations l10n) {
  switch (field) {
    case GallerySortField.name:
      return l10n.sortName;
    case GallerySortField.date:
      return l10n.sortDate;
    case GallerySortField.type:
      return l10n.sortType;
  }
}

WorkbenchUIState? _workbenchUIStateOf(BuildContext context) {
  try {
    return Provider.of<WorkbenchUIState>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

const double _kGallerySortMenuWidth = 220;
const double _kGallerySortMenuWidthPhone = 260;

/// Opens the gallery sort menu (`B1a · 1f` parity): field radios, direction
/// radios, and folder-grouping toggle in a G2 glass float under [anchorContext].
Future<void> _showGallerySortMenu(
  BuildContext context, {
  required BuildContext anchorContext,
  bool phone = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final gallery = context.read<GalleryState>();
  final workbenchUI = _workbenchUIStateOf(context);
  final field = gallery.sortField;
  final ascending = gallery.sortAscending;
  final groupByFolder = gallery.groupByFolder;

  workbenchUI?.setGalleryMenuOpen(true);
  try {
    await showAppGlassMenuBelow(
      anchorContext,
      width: phone ? _kGallerySortMenuWidthPhone : _kGallerySortMenuWidth,
      entries: [
        for (final option in GallerySortField.values)
          AppGlassMenuItem(
            label: _gallerySortFieldLabel(option, l10n),
            checked: field == option,
            radio: true,
            onSelected: () => gallery.setSortField(option),
          ),
        const AppGlassMenuDivider(),
        AppGlassMenuItem(
          label: l10n.sortAsc,
          checked: ascending,
          radio: true,
          onSelected: () => gallery.setSortAscending(true),
        ),
        AppGlassMenuItem(
          label: l10n.sortDesc,
          checked: !ascending,
          radio: true,
          onSelected: () => gallery.setSortAscending(false),
        ),
        const AppGlassMenuDivider(),
        AppGlassMenuItem(
          label: l10n.browserGroupByFolder,
          hint: l10n.browserGroupByFolderHint,
          checked: groupByFolder,
          onSelected: () => gallery.setGroupByFolder(!groupByFolder),
        ),
      ],
    );
  } finally {
    workbenchUI?.setGalleryMenuOpen(false);
  }
}

typedef _GallerySortSnapshot = ({GallerySortField field, bool ascending});

/// Sort trigger on the floating gallery toolbar: opens the glass sort menu
/// matching the file browser's sort control (`B1a · 1f`).
class _GallerySortButton extends StatefulWidget {
  const _GallerySortButton();

  @override
  State<_GallerySortButton> createState() => _GallerySortButtonState();
}

class _GallerySortButtonState extends State<_GallerySortButton> {
  bool _open = false;

  Future<void> _openMenu() async {
    if (_open) return;
    setState(() => _open = true);
    try {
      await _showGallerySortMenu(context, anchorContext: context);
    } finally {
      if (mounted) setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sort = context.select<GalleryState, _GallerySortSnapshot>(
      (s) => (field: s.sortField, ascending: s.sortAscending),
    );
    final tooltip = l10n.gallerySortTooltip(
      _gallerySortFieldLabel(sort.field, l10n),
      sort.ascending ? l10n.sortAsc : l10n.sortDesc,
    );
    return GlassIconButton(icon: Icons.sort, tooltip: tooltip, active: _open, onPressed: _openMenu);
  }
}

/// Thumbnail size as a popover slider (`A1 · 1a`: a G2 panel under the button,
/// 80–400 with mono end labels).
class _ThumbnailSizeButton extends StatelessWidget {
  const _ThumbnailSizeButton();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppMenuAnchor(
      menuChildren: [
        Consumer<GalleryState>(
          builder: (context, gallery, _) {
            final textTheme = Theme.of(context).textTheme;
            final scheme = Theme.of(context).colorScheme;
            final mono = textTheme.labelSmall!.mono.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w400,
            );
            return SizedBox(
              width: 220,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.thumbnailSize,
                            style: textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(gallery.thumbnailSize.round().toString(), style: mono),
                      ],
                    ),
                    Slider(
                      value: gallery.thumbnailSize.clamp(80, 400),
                      min: 80,
                      max: 400,
                      onChanged: gallery.setThumbnailSize,
                      onChangeEnd: (_) => gallery.persistThumbnailSize(),
                    ),
                    Row(
                      children: [
                        Text('80', style: mono),
                        const Spacer(),
                        Text('400', style: mono),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
      builder: (context, controller, _) => GlassIconButton(
        icon: Icons.photo_size_select_large,
        tooltip: l10n.thumbnailSize,
        active: controller.isOpen,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Everything that did not fit on the bar, plus the actions that only ever
/// live here (select all, clearing the workspace, capture on touch, the
/// concurrency limit on a phone).
class _GalleryOverflowMenu extends StatefulWidget {
  const _GalleryOverflowMenu({
    required this.folded,
    required this.phone,
    this.size = AppSize.control,
  });

  final Set<_Fold> folded;
  final bool phone;
  final double size;

  @override
  State<_GalleryOverflowMenu> createState() => _GalleryOverflowMenuState();
}

class _GalleryOverflowMenuState extends State<_GalleryOverflowMenu> {
  final GlobalKey _anchorKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final gallery = context.read<GalleryState>();
    final appState = context.read<AppState>();
    final fit = context.select<AppState, ThumbnailFit>((s) => s.thumbnailFit);
    final sort = context.select<GalleryState, _GallerySortSnapshot>(
      (s) => (field: s.sortField, ascending: s.sortAscending),
    );
    final isTouch = Platform.isAndroid || Platform.isIOS;
    // The one gallery fact the closed button's menu turns on. Everything else
    // it reads — the size to open the slider at, the actions — is one-shot.
    final canClearWorkspace = context.select<GalleryState, bool>(
      (s) => s.viewMode == GalleryViewMode.temp && s.droppedImages.isNotEmpty,
    );

    return AppMenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.select_all, size: AppSize.iconLg),
          onPressed: gallery.selectAllImages,
          child: Text(l10n.selectAll),
        ),
        if (widget.folded.contains(_Fold.sort))
          MenuItemButton(
            leadingIcon: const Icon(Icons.sort, size: AppSize.iconLg),
            trailingIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _gallerySortFieldLabel(sort.field, l10n),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(width: AppSpace.s4),
                Icon(
                  sort.ascending ? Icons.arrow_upward : Icons.arrow_downward,
                  size: AppSize.iconSm,
                  color: scheme.onSurfaceVariant,
                  semanticLabel: sort.ascending ? l10n.sortAsc : l10n.sortDesc,
                ),
              ],
            ),
            onPressed: () {
              final anchor = _anchorKey.currentContext ?? context;
              _showGallerySortMenu(context, anchorContext: anchor, phone: widget.phone);
            },
            child: Text(l10n.sortBy),
          ),
        if (widget.folded.contains(_Fold.size))
          MenuItemButton(
            leadingIcon: const Icon(Icons.photo_size_select_large, size: AppSize.iconLg),
            onPressed: () => showThumbnailSizeDialog(
              context,
              initialSize: gallery.thumbnailSize,
              onChanged: gallery.setThumbnailSize,
              onChangeEnd: gallery.persistThumbnailSize,
            ),
            child: Text(l10n.thumbnailSize),
          ),
        if (widget.folded.contains(_Fold.fit))
          for (final option in ThumbnailFit.values)
            MenuItemButton(
              leadingIcon: Icon(
                option == fit ? Icons.check : thumbnailFitIcon(option),
                size: AppSize.iconLg,
                color: option == fit ? scheme.primary : null,
              ),
              onPressed: () => appState.setThumbnailFit(option),
              child: Text(thumbnailFitLabel(l10n, option)),
            ),
        if (widget.folded.contains(_Fold.refresh))
          MenuItemButton(
            leadingIcon: const Icon(Icons.refresh, size: AppSize.iconLg),
            onPressed: gallery.refreshImages,
            child: Text(l10n.refresh),
          ),
        if (widget.folded.contains(_Fold.import) && !widget.phone)
          MenuItemButton(
            leadingIcon: const Icon(Icons.add_photo_alternate_outlined, size: AppSize.iconLg),
            onPressed: () => pickImagesIntoWorkspace(context, gallery),
            child: Text(l10n.importFromGallery),
          ),
        if (isTouch && !widget.phone)
          MenuItemButton(
            leadingIcon: const Icon(Icons.photo_camera_outlined, size: AppSize.iconLg),
            onPressed: () => takePhotoIntoWorkspace(context, gallery),
            child: Text(l10n.takePhoto),
          ),
        if (widget.phone)
          MenuItemButton(
            leadingIcon: const Icon(Icons.sync_alt, size: AppSize.iconLg),
            onPressed: () => _showConcurrencyDialog(context, l10n),
            child: Text(l10n.concurrencyLimit(appState.concurrencyLimit)),
          ),
        if (canClearWorkspace) ...[
          const Divider(height: 9),
          MenuItemButton(
            leadingIcon: Icon(
              Icons.delete_sweep_outlined,
              size: AppSize.iconLg,
              color: scheme.error,
            ),
            onPressed: () => confirmClearTempWorkspace(context, gallery, l10n),
            child: Text(l10n.clearTempWorkspace, style: TextStyle(color: scheme.error)),
          ),
        ],
      ],
      builder: (context, controller, _) => GlassIconButton(
        key: _anchorKey,
        icon: Icons.more_vert,
        tooltip: l10n.more,
        size: widget.size,
        active: controller.isOpen,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }

  void _showConcurrencyDialog(BuildContext context, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final appState = Provider.of<AppState>(dialogContext);
          return AppDialog(
            title: l10n.concurrencyLimit(appState.concurrencyLimit),
            content: Slider(
              value: appState.concurrencyLimit.toDouble(),
              min: 1,
              max: AppConstants.maxConcurrency.toDouble(),
              divisions: AppConstants.maxConcurrency - 1,
              onChanged: (v) {
                appState.setConcurrency(v.round());
                setDialogState(() {});
              },
            ),
            actions: [
              AppButton(
                label: l10n.close,
                variant: AppButtonVariant.text,
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ],
          );
        },
      ),
    );
  }
}
