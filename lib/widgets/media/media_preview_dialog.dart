import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/design_tokens.dart';
import '../../core/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_image.dart';
import '../../state/workbench_ui_state.dart';
import '../shell/shell_cover.dart';
import '../ui/app_action_target.dart';
import '../ui/app_control_label.dart';
import '../ui/app_snackbar.dart';
import 'preview_registry.dart';
import 'video_task_actions.dart';

/// Hero scope for thumbnails in the workbench gallery.
const String kWorkbenchPreviewHeroScope = 'workbench-gallery';

/// Hero scope for thumbnails in the file browser's grid.
const String kBrowserPreviewHeroScope = 'file-browser';

/// The tag shared by a grid thumbnail and the preview page it opens into.
///
/// [scope] namespaces the grid that owns the thumbnail: the workbench gallery
/// and the file browser can both be showing the same file, and during the
/// top-level navigation crossfade both grids are briefly in the tree at once —
/// un-namespaced, that is a duplicate-tag assertion waiting on unlucky timing.
String previewHeroTag(String scope, String path) => '$scope::$path';

/// Tracks the active preview route per [NavigatorState] so rapid double-clicks,
/// keyboard repeats, or clicks passing through an exiting preview cannot stack
/// overlapping routes or collide Hero flights.
final Expando<FullScreenCoverRoute<void>> _activePreviewRoutes =
    Expando<FullScreenCoverRoute<void>>('activeMediaPreviewRoute');

/// Queues the latest preview open request received while an earlier preview
/// route on the same [NavigatorState] is still animating out (`!isActive`), so
/// clicking another thumbnail mid-exit still opens it once the exit completes.
final Expando<_PendingMediaPreview> _pendingPreviewOpens = Expando<_PendingMediaPreview>(
  'pendingMediaPreviewOpen',
);

typedef PreviewVideoAction = Future<void> Function(BuildContext context, String path, String mode);

typedef _PendingMediaPreview = ({
  PreviewVideoAction onVideoAction,
  BuildContext context,
  ModalRoute<dynamic>? openerRoute,
  List<AppImage> images,
  int initialIndex,
  String? heroScope,
});

/// Full-screen, swipeable preview for a list of media files of any supported
/// type. The dialog itself is file-type agnostic: it owns the chrome (toolbar,
/// navigation, thumbnail strip, save/share) and delegates rendering of each
/// page and thumbnail to the [PreviewHandler] resolved for that file via
/// [PreviewRegistry]. New file types are added by implementing a handler — no
/// changes to this widget are required.
class MediaPreviewDialog extends StatefulWidget {
  /// Namespace of the grid whose thumbnail this preview flew out of, or null
  /// when the opener has no thumbnail to fly back to (list views).
  final String? heroScope;

  /// Snapshot of the media items shown by this preview route.
  final List<AppImage>? images;

  /// Initial page index within [images].
  final int? initialIndex;

  final PreviewVideoAction onVideoAction;
  const MediaPreviewDialog({
    super.key,
    this.heroScope,
    this.images,
    this.initialIndex,
    this.onVideoAction = openVideoTask,
  });

  @override
  State<MediaPreviewDialog> createState() => _MediaPreviewDialogState();
}

class _MediaPreviewDialogState extends State<MediaPreviewDialog> {
  late PageController _pageController;
  late final List<AppImage> _images;
  late int _activeIndex;
  bool _showControls = true;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    final workbenchUIState = Provider.of<WorkbenchUIState>(context, listen: false);
    final source = widget.images ?? workbenchUIState.previewImages;
    _images = List<AppImage>.unmodifiable(source);
    final rawIndex = widget.initialIndex ?? workbenchUIState.activePreviewIndex;
    _activeIndex = _images.isEmpty ? 0 : rawIndex.clamp(0, _images.length - 1);
    _pageController = PageController(initialPage: _activeIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get _isInteractive => !_closing && (ModalRoute.of(context)?.isCurrent ?? true);

  void _close() {
    if (_closing) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    _closing = true;
    Navigator.of(context).maybePop().then((didPop) {
      if (!didPop && mounted) _closing = false;
    });
  }

  void _toggleControls() {
    if (!_isInteractive) return;
    setState(() => _showControls = !_showControls);
  }

  void _openVideoAction(String path, String mode) {
    if (!_isInteractive) return;
    final action = widget.onVideoAction(context, path, mode);
    _close();
    action.ignore();
  }

  void _nextImage(int count) {
    if (!_isInteractive || !_pageController.hasClients) return;
    if (_activeIndex < count - 1) {
      _pageController.jumpToPage(_activeIndex + 1);
    }
  }

  void _prevImage() {
    if (!_isInteractive || !_pageController.hasClients) return;
    if (_activeIndex > 0) {
      _pageController.jumpToPage(_activeIndex - 1);
    }
  }

  void _jumpToPage(int index) {
    if (!_isInteractive || !_pageController.hasClients) return;
    if (_activeIndex == index) return;
    if ((_activeIndex - index).abs() == 1) {
      // `move`, not `enter`: both endpoints of a page slide are visible.
      _pageController.animateToPage(
        index,
        duration: AppMotion.durationOf(context, AppMotion.reveal),
        curve: AppMotion.move,
      );
    } else {
      _pageController.jumpToPage(index);
    }
  }

  Future<void> _saveFile(String path, String fileName, AppLocalizations l10n) async {
    try {
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        final bytes = await File(path).readAsBytes();
        final outputFile = await FilePicker.saveFile(
          dialogTitle: l10n.save,
          fileName: fileName,
          bytes: bytes,
        );

        if (outputFile != null) {
          if (mounted) {
            AppSnackBar.success(context, l10n.settingsExported);
          }
        }
      } else {
        if (AppConstants.isVideoFile(path)) {
          await Gal.putVideo(path);
        } else {
          await Gal.putImage(path);
        }
        if (mounted) {
          AppSnackBar.success(context, l10n.savedToPhotos);
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context, l10n.saveFailed(e.toString()));
      }
    }
  }

  Future<void> _shareFile(AppImage file, AppLocalizations l10n) async {
    try {
      final xFile = XFile(
        file.path,
        name: file.name,
        mimeType: AppConstants.getMimeType(file.path),
      );
      // ignore: deprecated_member_use
      await Share.shareXFiles([xFile], subject: file.name);
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context, l10n.shareFailed(e.toString()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final images = _images;
    final activeIndex = _activeIndex;

    if (images.isEmpty) return const SizedBox.shrink();

    final activeFile = images[activeIndex];

    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: CallbackShortcuts(
        bindings: {
          // Bound here because this is a PageRoute now: showDialog's barrier
          // used to translate Escape into a pop for free, a PageRoute doesn't.
          const SingleActivator(LogicalKeyboardKey.escape): _close,
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _prevImage,
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => _nextImage(images.length),
          const SingleActivator(LogicalKeyboardKey.home): () => _jumpToPage(0),
          const SingleActivator(LogicalKeyboardKey.end): () => _jumpToPage(images.length - 1),
          // Space reaches here only when the active page did not consume it —
          // the video handler binds Space to play/pause on its own focus node.
          const SingleActivator(LogicalKeyboardKey.space): _toggleControls,
        },
        child: Focus(
          autofocus: true,
          child: Semantics(
            container: true,
            child: Stack(
              children: [
                // PageView for Main Content
                GestureDetector(
                  onTap: _toggleControls,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (index) {
                      if (!_isInteractive) return;
                      setState(() => _activeIndex = index);
                      context.read<WorkbenchUIState>().setActivePreview(index);
                    },
                    itemBuilder: (context, index) {
                      final path = images[index].path;
                      final handler = PreviewRegistry.resolve(path);
                      final Widget content = Center(
                        child: handler.buildContent(
                          context,
                          path: path,
                          isActive: index == activeIndex,
                        ),
                      );
                      // Only the active page carries the Hero: on pop the
                      // flight has to leave from whichever page the user
                      // ended on, not the one they arrived at — and tagging
                      // every built page would make each one fly at once.
                      if (widget.heroScope == null || index != activeIndex) {
                        return content;
                      }
                      return Hero(
                        tag: previewHeroTag(widget.heroScope!, path),
                        flightShuttleBuilder: _gridThumbnailShuttle,
                        child: content,
                      );
                    },
                  ),
                ),

                // Custom Top Toolbar. Resident and opacity-driven, like the
                // video handler's overlay: toggling chrome used to add and
                // remove these subtrees between two frames, the one overlay
                // family in this screen that neither faded in nor out.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _controlsLayer(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withAlpha(180), Colors.transparent],
                        ),
                      ),
                      child: SafeArea(
                        child: Row(
                          children: [
                            AppControlLabel(
                              label: l10n.close,
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back, color: Colors.white),
                                onPressed: _close,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // `12h` sets both on one line: the name in mono,
                            // like every other filename in the app, and the
                            // position beside it rather than stacked under it.
                            // Stacked, the counter read as a subtitle *of* the
                            // file — a caption belonging to the picture rather
                            // than a place in the run.
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      activeFile.name,
                                      style: Theme.of(context).textTheme.bodyMedium?.mono
                                          .copyWith(color: Colors.white),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${activeIndex + 1} / ${images.length}',
                                    style: Theme.of(context).textTheme.labelMedium?.mono
                                        .copyWith(color: Colors.white54),
                                  ),
                                ],
                              ),
                            ),
                            if (AppConstants.isVideoFile(activeFile.path)) ...[
                              AppControlLabel(
                                label: l10n.menuEditVideo,
                                child: IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Colors.white),
                                  onPressed: () => _openVideoAction(activeFile.path, 'edit'),
                                ),
                              ),
                              AppControlLabel(
                                label: l10n.menuExtendVideo,
                                child: IconButton(
                                  icon: const Icon(Icons.more_time, color: Colors.white),
                                  onPressed: () => _openVideoAction(activeFile.path, 'extend'),
                                ),
                              ),
                            ],
                            AppControlLabel(
                              label: l10n.save,
                              child: IconButton(
                                icon: const Icon(Icons.save_alt, color: Colors.white),
                                onPressed: () => _saveFile(activeFile.path, activeFile.name, l10n),
                              ),
                            ),
                            AppControlLabel(
                              label: l10n.share,
                              child: IconButton(
                                icon: const Icon(Icons.share_outlined, color: Colors.white),
                                onPressed: () => _shareFile(activeFile, l10n),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Side Navigation Buttons (Desktop/Tablet Only). The index
                // conditions stay structural — a chevron with no page beyond
                // it is absent, not dimmed — while the chrome toggle fades.
                if (!Responsive.isMobile(context)) ...[
                  if (activeIndex > 0)
                    Positioned(
                      left: 16,
                      top: 0,
                      bottom: 0,
                      child: _controlsLayer(
                        Center(child: _buildNavButton(Icons.chevron_left, _prevImage)),
                      ),
                    ),
                  if (activeIndex < images.length - 1)
                    Positioned(
                      right: 16,
                      top: 0,
                      bottom: 0,
                      child: _controlsLayer(
                        Center(
                          child: _buildNavButton(
                            Icons.chevron_right,
                            () => _nextImage(images.length),
                          ),
                        ),
                      ),
                    ),
                ],

                // Bottom Thumbnail Strip
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _controlsLayer(
                    Container(
                      height: 110,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black.withAlpha(180), Colors.transparent],
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length,
                          separatorBuilder: (context, index) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final isSelected = index == activeIndex;
                            final path = images[index].path;
                            return AppActionTarget(
                              label: images[index].name,
                              selected: isSelected,
                              onTap: () => _jumpToPage(index),
                              child: Container(
                                width: 60,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected ? colorScheme.primary : Colors.white24,
                                    width: isSelected ? 3 : 1,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: PreviewRegistry.resolve(path)
                                    .buildThumbnail(context, path: path),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The chrome toggle's shared presentation: resident in the tree, faded by
  /// [_showControls], and inert the moment it starts leaving — an overlay
  /// mid-fade-out should not swallow the tap that was aimed at the picture.
  Widget _controlsLayer(Widget child) {
    final visible = _showControls || MediaQuery.accessibleNavigationOf(context);
    return Focus(
      skipTraversal: true,
      onFocusChange: (focused) {
        if (focused && !_showControls) setState(() => _showControls = true);
      },
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: AppMotion.durationOf(context, AppMotion.reveal),
          curve: AppMotion.enter,
          child: child,
        ),
      ),
    );
  }

  /// Flies the grid's own thumbnail in both directions.
  ///
  /// The default shuttle is the destination hero's child, which on push is
  /// this page's full content — a video player still initialising (black), or
  /// a full-resolution image still decoding. The thumbnail the user just
  /// clicked is the one thing guaranteed to be painted at flight start, so it
  /// is the material of the flight; the real content fades in with the route
  /// underneath it, the way a photos app promotes a tile.
  static Widget _gridThumbnailShuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection flightDirection,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final preferred = flightDirection == HeroFlightDirection.push ? fromHeroContext : toHeroContext;
    if (preferred.mounted && preferred.widget is Hero) {
      return (preferred.widget as Hero).child;
    }
    final fallback = flightDirection == HeroFlightDirection.push ? toHeroContext : fromHeroContext;
    if (fallback.mounted && fallback.widget is Hero) {
      return (fallback.widget as Hero).child;
    }
    return const SizedBox.shrink();
  }

  /// `12h`'s page chevrons: a 34px disc of white at 8%, not a 48px hole of
  /// black at 40%.
  ///
  /// The old pair were the heaviest thing on a screen whose whole job is to
  /// show one picture, and over a dark photograph a black plate is invisible
  /// while its 32px glyph floats unattached. A light wash reads as something
  /// laid *on* the image at either extreme of what is behind it.
  Widget _buildNavButton(IconData icon, VoidCallback onPressed) {
    return SizedBox(
      width: 34,
      height: 34,
      child: AppControlLabel(
        label: icon == Icons.chevron_left
            ? MaterialLocalizations.of(context).previousPageTooltip
            : MaterialLocalizations.of(context).nextPageTooltip,
        child: IconButton(
          icon: Icon(icon, color: Colors.white70, size: AppSize.iconSm),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            shape: const CircleBorder(),
            minimumSize: const Size.square(34),
          ),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// Opens the full-screen [MediaPreviewDialog] for [galleryImages], starting at
/// [initialIndex].
///
/// [heroScope] names the grid whose thumbnail the preview should fly out of
/// (and back into); pass one of the `k…PreviewHeroScope` constants from the
/// same screen that tagged its thumbnails, or nothing from a view with no
/// thumbnail to fly to. A tagged tile that has been scrolled out of view or
/// filtered away simply has no match, and the route's own fade covers it.
void showMediaPreview(
  BuildContext context, {
  required List<AppImage> galleryImages,
  required int initialIndex,
  String? heroScope,
  PreviewVideoAction onVideoAction = openVideoTask,
}) {
  if (galleryImages.isEmpty) return;

  final images = List<AppImage>.unmodifiable(galleryImages);
  final clampedIndex = initialIndex.clamp(0, images.length - 1);

  final navigator = Navigator.of(context);
  final active = _activePreviewRoutes[navigator];
  if (active != null && active.overlayEntries.isNotEmpty) {
    if (!active.isActive) {
      _pendingPreviewOpens[navigator] = (
        context: context,
        openerRoute: ModalRoute.of(context),
        onVideoAction: onVideoAction,
        images: images,
        initialIndex: clampedIndex,
        heroScope: heroScope,
      );
    }
    return;
  }

  final workbenchUIState = Provider.of<WorkbenchUIState>(context, listen: false);
  workbenchUIState.setPreviewList(images, clampedIndex);

  // A PageRoute, not showDialog: hero flights only trigger between PageRoutes,
  // and the lightbox is the one dialog in the app with a real spatial origin —
  // it is always opened from a specific thumbnail. Transparent, so the grid
  // stays visible under the black as it fades in; that is what the flight
  // flies over.
  //
  // [FullScreenCoverRoute] rather than a plain transparent route: the page is
  // a `Dialog.fullscreen` in solid black, so once the flight has landed there
  // is nothing to see below it, and the route says so. Without that the
  // gallery, its glass toolbar and the task capsule keep painting under the
  // black for as long as the preview is open — about 3ms of GPU time a frame
  // on an integrated GPU at 4K. See lib/widgets/shell/shell_cover.dart.
  final route = FullScreenCoverRoute<void>(
    fullscreenDialog: true,
    transitionDuration: AppMotion.durationOf(context, AppMotion.reveal),
    reverseTransitionDuration: AppMotion.durationOf(context, AppMotion.reveal),
    pageBuilder: (_, _, _) => MediaPreviewDialog(
      heroScope: heroScope,
      images: images,
      initialIndex: clampedIndex,
      onVideoAction: onVideoAction,
    ),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  _activePreviewRoutes[navigator] = route;
  _pendingPreviewOpens[navigator] = null;
  route.completed.whenComplete(() {
    if (!identical(_activePreviewRoutes[navigator], route)) return;
    _activePreviewRoutes[navigator] = null;
    final pending = _pendingPreviewOpens[navigator];
    _pendingPreviewOpens[navigator] = null;
    if (pending != null &&
        navigator.mounted &&
        pending.context.mounted &&
        (pending.openerRoute == null || pending.openerRoute!.isCurrent)) {
      showMediaPreview(
        pending.context,
        galleryImages: pending.images,
        initialIndex: pending.initialIndex,
        heroScope: pending.heroScope,
        onVideoAction: pending.onVideoAction,
      );
    }
  });
  navigator.push(route);
}
