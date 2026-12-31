import 'package:material_ui/material_ui.dart';

import '../../../../core/app_semantic_colors.dart';
import '../../../../core/app_theme.dart';
import '../../../../core/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/spec_rate.dart';
import '../../../../services/billing/spec_billing.dart';
import '../../../../services/llm/image_size_vocabulary.dart';
import '../../../../widgets/ui/app_button.dart';
import 'size_picker_parts.dart';

/// The displayed dimensions and rate always come from the same selection.
class SizePickerSummary extends StatelessWidget {
  const SizePickerSummary({
    super.key,
    required this.width,
    required this.height,
    required this.ratio,
    required this.followsReference,
    required this.modelDecides,
    required this.tierKind,
    required this.rates,
    required this.dimmed,
  });

  final int width;
  final int height;
  final String? ratio;
  final bool followsReference;
  final bool modelDecides;
  final SizeTierKind tierKind;
  final List<SpecRate>? rates;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final billing = _billing(l10n);
    final label = followsReference
        ? l10n.imageSizeFollowReferenceHint
        : modelDecides
        ? l10n.imageSizeHintGpt
        : '$width × $height · ${ratio ?? ratioLabel(width, height)} · ${megapixels(width * height)} MP';
    final mono = text.bodySmall?.mono.copyWith(color: scheme.onSurface);
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Row(
              children: [
                Icon(
                  dimmed ? Icons.edit : Icons.check,
                  size: AppSize.iconSm,
                  color: dimmed ? scheme.outline : context.semantic.success,
                ),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Text(
                    dimmed ? l10n.imageSizeTypingHint : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: dimmed ? text.labelSmall?.copyWith(color: scheme.outline) : mono,
                  ),
                ),
                if (billing != null && !dimmed)
                  SizeBillingTag(
                    label: l10n.imageSizeBillingTier(billing.tier),
                    crossed: billing.crossed != null,
                  ),
              ],
            ),
          ),
          if (billing?.crossed != null && !dimmed) ...[
            const SizedBox(height: AppSpace.s6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.sell_outlined, size: AppSize.iconSm, color: scheme.onSurfaceVariant),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Text(
                    billing!.crossed!,
                    style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// The tier the current size will be billed at, and — on an area-billed
  /// model past its smallest tier — the sentence saying why (`30c` 越线).
  /// Null without a spec-billed group that names tiers.
  ({String tier, String? crossed})? _billing(AppLocalizations l10n) {
    final rates = this.rates;
    if (rates == null || modelDecides) {
      return null;
    }
    final tier = specRateTierOf('${width}x$height', rates);
    if (tier == null) return null;
    String? crossed;
    if (tierKind == SizeTierKind.areaTier) {
      final tiers = [
        for (final r in rates)
          if (r.size != null && tierEdge(r.size!) != null) r.size!,
      ]..sort((a, b) => tierEdge(a)!.compareTo(tierEdge(b)!));
      final lowest = tiers.firstOrNull;
      if (lowest != null && lowest != tier) {
        final edge = tierEdge(lowest)!;
        crossed = l10n.imageSizeBillingCrossed(
          lowest,
          '$edge² = ${megapixels(edge * edge)} MP',
          tier,
        );
      }
    }
    return (tier: tier, crossed: crossed);
  }
}

class SizePickerWarning extends StatelessWidget {
  const SizePickerWarning({
    super.key,
    required this.message,
    required this.fix,
    required this.kept,
    required this.onFix,
  });

  final String message;
  final SizeFix fix;
  final String kept;
  final ValueChanged<SizeFix> onFix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s6),
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline, size: AppSize.iconSm, color: scheme.onErrorContainer),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: Text(
                  message,
                  style: text.labelSmall?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              AppButton(
                label: l10n.imageSizeFixTo(fix.label),
                size: AppButtonSize.compact,
                onPressed: () => onFix(fix),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Row(
          children: [
            Icon(Icons.block, size: AppSize.iconSm, color: scheme.outline),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                l10n.imageSizeNotWrittenBack(kept),
                style: text.labelSmall?.copyWith(color: scheme.outline),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
