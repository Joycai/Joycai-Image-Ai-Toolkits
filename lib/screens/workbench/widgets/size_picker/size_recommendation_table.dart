import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/llm/image_size_rules.dart';
import '../../../../services/llm/image_size_vocabulary.dart';
import 'size_picker_parts.dart';

/// The panel owns the selection. The table only proposes a ratio and tier.
class SizeRecommendationTable extends StatelessWidget {
  const SizeRecommendationTable({
    super.key,
    required this.vocabulary,
    required this.rules,
    required this.selectedRatio,
    required this.currentTier,
    required this.onSelected,
  });

  final ImageSizeVocabulary vocabulary;
  final ImageSizeRules rules;
  final AspectRatioSpec selectedRatio;
  final String? currentTier;
  final void Function(AspectRatioSpec, String) onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final rows = <(String label, AspectRatioSpec ratio)>[
      ('1:1', const AspectRatioSpec(1, false)),
      for (final r in vocabulary.officialTable.values.first.keys)
        if (parseAspectRatio(r) case final spec?)
          (
            '$r / ${r.split(':').reversed.join(':')}',
            AspectRatioSpec(spec.longOverShort, selectedRatio.portrait),
          ),
    ];
    final mono = text.labelSmall?.mono.copyWith(fontSize: sizePickerDetailFontSize);

    Widget cell(String label, {required bool selected, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: selected ? scheme.accentTint : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            height: 30,
            child: Center(
              child: Text(
                label,
                style: mono?.copyWith(
                  color: selected ? scheme.accentText : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Table(
          columnWidths: const {0: FlexColumnWidth(1.3)},
          children: [
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpace.s4),
                  child: Text(
                    l10n.imageSizeRecommendCorner,
                    style: text.labelSmall?.copyWith(color: scheme.outline),
                  ),
                ),
                for (final t in vocabulary.tiers)
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: Text(
                      t,
                      textAlign: TextAlign.center,
                      style: mono?.copyWith(color: scheme.outline),
                    ),
                  ),
              ],
            ),
            for (final (label, ratio) in rows)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: Text(label, style: mono?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                  for (final t in vocabulary.tiers)
                    Builder(
                      builder: (context) {
                        final (w, h) = tierSize(ratio, t, rules, vocabulary);
                        final isSquare = (ratio.longOverShort - 1).abs() < 1e-9;
                        final selected =
                            currentTier == t &&
                            (ratio.longOverShort - selectedRatio.longOverShort).abs() < 1e-6;
                        return cell(
                          isSquare ? t : '$w×$h',
                          selected: selected,
                          onTap: () => onSelected(ratio, t),
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: AppSize.iconSm, color: scheme.outline),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                l10n.imageSizeRecommendHint,
                style: text.labelSmall?.copyWith(color: scheme.outline),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
