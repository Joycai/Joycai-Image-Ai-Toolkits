import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../core/thumbnail_decode.dart';
import '../../../core/thumbnail_fit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/app_image.dart';
import '../../../services/media/image_metadata_service.dart';
import '../../../widgets/files/file_visuals.dart';
import '../../../widgets/ui/app_action_target.dart';

class WorkflowGalleryTile extends StatefulWidget {
  const WorkflowGalleryTile({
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
  State<WorkflowGalleryTile> createState() => _WorkflowGalleryTileState();
}

class _WorkflowGalleryTileState extends State<WorkflowGalleryTile> {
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
  void didUpdateWidget(WorkflowGalleryTile oldWidget) {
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
