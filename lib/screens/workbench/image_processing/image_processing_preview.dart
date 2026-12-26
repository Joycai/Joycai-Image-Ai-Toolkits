part of 'image_processing_workspace.dart';

enum _PreviewMode { both, original, result }

class _ProcessingPreview extends StatelessWidget {
  const _ProcessingPreview({
    required this.view,
    required this.source,
    required this.draft,
    this.onMark,
  });

  final _PreviewMode view;
  final ImageProcessingSource? source;
  final ImageProcessingDraft draft;
  final ValueChanged<ImageProcessingPin>? onMark;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (view != _PreviewMode.result)
          Expanded(
            child: _ProcessingFrame(
              label: l10n.ipOriginal,
              emptyLabel: l10n.ipEmptySource,
              source: source,
              images: [if (source case final image? when image.png.isNotEmpty) image.png],
              pins: draft.marking ? draft.pins : const [],
              onMark: onMark,
            ),
          ),
        if (view == _PreviewMode.both) const SizedBox(width: AppSpace.s10),
        if (view != _PreviewMode.original)
          Expanded(
            child: _ProcessingFrame(
              label: draft.composite ? l10n.ipComposite : l10n.ipResult,
              emptyLabel: l10n.ipEmptyResult,
              source: source,
              images: draft.composite
                  ? [
                      for (final r in draft.results)
                        if (!draft.hiddenSlots.contains(r.target.slot)) r.png,
                    ]
                  : [if (draft.results.isNotEmpty) draft.results[draft.selected].png],
              checkerboard: true,
            ),
          ),
      ],
    );
  }
}

class _ProcessingFrame extends StatelessWidget {
  const _ProcessingFrame({
    super.key,
    required this.label,
    required this.emptyLabel,
    required this.source,
    required this.images,
    this.pins = const [],
    this.onMark,
    this.checkerboard = false,
    this.zoomable = false,
  });

  final String label;
  final String emptyLabel;
  final ImageProcessingSource? source;
  final List<Uint8List> images;
  final List<ImageProcessingPin> pins;
  final ValueChanged<ImageProcessingPin>? onMark;
  final bool checkerboard;
  final bool zoomable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final imageSource = source;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpace.s6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 116, maxHeight: 300),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: ColoredBox(
                color: colors.surfaceContainer,
                child: images.isEmpty || imageSource == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.s10),
                          child: Text(
                            emptyLabel,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final ratio = imageSource.width / imageSource.height;
                          final size = applyBoxFit(
                            BoxFit.contain,
                            Size(ratio, 1),
                            constraints.biggest,
                          ).destination;
                          final dpr = MediaQuery.devicePixelRatioOf(context);
                          final zoom = zoomable ? 2 : 1;
                          final cacheEdge = (size.longestSide * dpr * zoom).round().clamp(1, 2048);
                          Widget image = SizedBox.fromSize(
                            size: size,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (checkerboard)
                                  CustomPaint(
                                    painter: CheckerboardPainter(
                                      light: colors.surfaceContainerLowest,
                                      dark: colors.surfaceContainerHighest,
                                    ),
                                  ),
                                for (final bytes in images)
                                  Image.memory(
                                    bytes,
                                    fit: BoxFit.fill,
                                    excludeFromSemantics: true,
                                    cacheWidth: ratio >= 1 ? cacheEdge : null,
                                    cacheHeight: ratio < 1 ? cacheEdge : null,
                                  ),
                                for (final pin in pins)
                                  Positioned(
                                    left: size.width * pin.x - AppSize.iconSm / 2,
                                    top: size.height * pin.y - AppSize.iconSm / 2,
                                    child: IgnorePointer(
                                      child: Container(
                                        height: AppSize.iconSm,
                                        width: AppSize.iconSm,
                                        decoration: BoxDecoration(
                                          color: colors.primary,
                                          border: Border.all(color: colors.onPrimary, width: 2),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                          if (onMark case final mark?) {
                            image = MouseRegion(
                              cursor: SystemMouseCursors.precise,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapUp: (event) => mark((
                                  x: (event.localPosition.dx / size.width).clamp(0.0, 1.0),
                                  y: (event.localPosition.dy / size.height).clamp(0.0, 1.0),
                                )),
                                child: image,
                              ),
                            );
                          }
                          final centered = Center(child: image);
                          return Semantics(
                            label: label,
                            image: true,
                            child: zoomable
                                ? InteractiveViewer(maxScale: 4, child: centered)
                                : centered,
                          );
                        },
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProcessingTile extends StatelessWidget {
  const _ProcessingTile({
    required this.png,
    required this.label,
    required this.selected,
    this.version,
    this.quality,
    this.visible,
    this.onToggleVisibility,
    this.onTap,
  });

  final Uint8List png;
  final String label;
  final bool selected;
  final int? version;
  final LayerQualityReport? quality;
  final bool? visible;
  final VoidCallback? onToggleVisibility;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: AppCard(
        outlined: !selected,
        padding: const EdgeInsets.all(AppSpace.s6),
        onTap: onTap,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xs),
              child: ColoredBox(
                color: colors.surface,
                child: png.isEmpty
                    ? const SizedBox(
                        width: AppSize.large,
                        height: AppSize.control,
                        child: Icon(Icons.image_not_supported_outlined),
                      )
                    : Image.memory(
                        png,
                        width: AppSize.large,
                        height: AppSize.control,
                        cacheWidth: 96,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            Expanded(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis)),
            if (quality case final q? when q.hasWarnings) ...[
              const SizedBox(width: AppSpace.s4),
              Tooltip(
                message: _qualityMessages(l10n, q).join(' '),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: context.semantic.warningContainer,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: AppSize.iconSm,
                    color: context.semantic.onWarningContainer,
                  ),
                ),
              ),
            ],
            if (version != null) ...[
              const SizedBox(width: AppSpace.s4),
              Text('v$version', style: Theme.of(context).textTheme.labelSmall),
            ],
            if (onToggleVisibility != null) ...[
              const SizedBox(width: AppSpace.s4),
              AppIconButton(
                icon: (visible ?? true) ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                tooltip: l10n.ipToggleLayerVisibility,
                outlined: false,
                size: AppSize.control,
                color: (visible ?? true) ? null : colors.outline,
                onPressed: onToggleVisibility,
              ),
            ],
            if (selected) ...[
              const SizedBox(width: AppSpace.s4),
              Icon(Icons.check, size: AppSize.iconMd, color: colors.primary),
            ],
          ],
        ),
      ),
    );
  }
}
