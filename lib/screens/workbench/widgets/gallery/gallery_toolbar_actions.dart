import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/constants.dart';
import '../../../../core/design_tokens.dart';
import '../../../../core/thumbnail_fit.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/app_image.dart';
import '../../../../services/files/persistent_media_service.dart';
import '../../../../state/app_state.dart';
import '../../../../state/gallery_state.dart';
import '../../../../state/workbench_ui_state.dart';
import '../../../../widgets/dialogs/thumbnail_size_dialog.dart';
import '../../../../widgets/files/thumbnail_fit_toggle.dart';
import '../../../../widgets/glass/app_glass_menu.dart';
import '../../../../widgets/glass/glass_controls.dart';
import '../../../../widgets/ui/app_button.dart';
import '../../../../widgets/ui/app_dialog.dart';
import '../../../../widgets/ui/app_menu_anchor.dart';
import '../../../../widgets/ui/app_snackbar.dart';
import 'gallery_selection_bar.dart';

/// Both entry points keep each successful import if a later file fails.
Future<void> _addToWorkspace(GalleryState gallery, XFile file) async {
  final path = await PersistentMediaService.instance.importFile(file.path);
  final image = await AppImage.fromPathAsync(path, name: file.name);
  gallery.addDroppedFiles([image]);
  gallery.setViewMode(GalleryViewMode.temp);
}

/// Picks images from the system gallery into the temporary workspace.
Future<void> pickImagesIntoWorkspace(BuildContext context, GalleryState galleryState) async {
  try {
    final picked = await ImagePicker().pickMultiImage();
    for (final file in picked) {
      await _addToWorkspace(galleryState, file);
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
    await _addToWorkspace(galleryState, photo);
  } catch (error) {
    if (context.mounted) {
      AppSnackBar.error(context, AppLocalizations.of(context)!.importFailed('$error'));
    }
  }
}

/// Icon actions the gallery bar folds into its overflow menu, cheapest-meaning
/// first (`A1` spec: 导入 → 刷新 → 填充 → 尺寸 → 排序).
enum GalleryToolbarAction { import, refresh, fit, size, sort }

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
class GallerySortButton extends StatefulWidget {
  const GallerySortButton({super.key});

  @override
  State<GallerySortButton> createState() => _GallerySortButtonState();
}

class _GallerySortButtonState extends State<GallerySortButton> {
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
class GalleryThumbnailSizeButton extends StatelessWidget {
  const GalleryThumbnailSizeButton({super.key});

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
                      value: gallery.thumbnailSize.clamp(kMinThumbnailSize, kMaxThumbnailSize),
                      min: kMinThumbnailSize,
                      max: kMaxThumbnailSize,
                      onChanged: gallery.setThumbnailSize,
                      onChangeEnd: (_) => gallery.persistThumbnailSize(),
                    ),
                    Row(
                      children: [
                        Text(kMinThumbnailSize.round().toString(), style: mono),
                        const Spacer(),
                        Text(kMaxThumbnailSize.round().toString(), style: mono),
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
class GalleryOverflowMenu extends StatefulWidget {
  const GalleryOverflowMenu({
    super.key,
    required this.folded,
    required this.phone,
    this.size = AppSize.control,
  });

  final Set<GalleryToolbarAction> folded;
  final bool phone;
  final double size;

  @override
  State<GalleryOverflowMenu> createState() => _GalleryOverflowMenuState();
}

class _GalleryOverflowMenuState extends State<GalleryOverflowMenu> {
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
        if (widget.folded.contains(GalleryToolbarAction.sort))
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
        if (widget.folded.contains(GalleryToolbarAction.size))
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
        if (widget.folded.contains(GalleryToolbarAction.fit))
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
        if (widget.folded.contains(GalleryToolbarAction.refresh))
          MenuItemButton(
            leadingIcon: const Icon(Icons.refresh, size: AppSize.iconLg),
            onPressed: gallery.refreshImages,
            child: Text(l10n.refresh),
          ),
        if (widget.folded.contains(GalleryToolbarAction.import) && !widget.phone)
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
