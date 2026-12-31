import 'package:material_ui/material_ui.dart';

import '../../../../core/app_semantic_colors.dart';
import '../../../../core/design_tokens.dart';
import '../../../../widgets/ui/app_switch.dart';

/// A card's inset (「右面板卡 r16 pad 10」).
const double videoCardPadding = AppSpace.s10;

/// Rhythm between the rows inside a card (`gap:8`).
const double videoCardInnerGap = 8;

/// A request toggle's row (`A2 · 1a`: `height:36`).
const double _kToggleRowHeight = 36;

/// A card in the right column (`A2 · 1a`): the panel's ground, a hairline,
/// r16, inset 10 — the image column's card, restated.
class VideoPanelCard extends StatelessWidget {
  const VideoPanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(videoCardPadding),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Material, not a decorated Container, so the ink of the buttons and
    // fields inside lands on it.
    return Material(
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// The prompt editor's frame (`1a`): the column's ground, r10, a hairline.
class VideoEditorWell extends StatelessWidget {
  const VideoEditorWell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// A request toggle (`A2 · 1a` 「开关卡」): the label, its hint inline in the
/// secondary ink, and the switch at the end of a 36px row.
class VideoToggleRow extends StatelessWidget {
  const VideoToggleRow({
    super.key,
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    // Merged so the switch is announced with the words that name it.
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _kToggleRowHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: title,
                        style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurface),
                      ),
                      const WidgetSpan(child: SizedBox(width: AppSpace.s6)),
                      TextSpan(
                        text: hint,
                        style: textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s10),
              AppSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// `1b` 「琥珀提示条」: 11px warning ink on the warning container, r6, with a
/// 14px warning glyph.
class VideoWarningNotice extends StatelessWidget {
  const VideoWarningNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semantic;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: AppSpace.s4),
      decoration: BoxDecoration(
        color: semantic.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.warning_amber_rounded, size: AppSize.iconSm, color: semantic.warning),
          ),
          const SizedBox(width: AppSpace.s4),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: semantic.onWarningContainer),
            ),
          ),
        ],
      ),
    );
  }
}
