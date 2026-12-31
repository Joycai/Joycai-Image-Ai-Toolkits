import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/llm/llm_model_config.dart';
import '../model_edit_controls.dart';

/// A rung's name. On a ladder with no intensity the one rung above Default
/// is simply on, whatever level it is stored as.
String reasoningRungLabel(
  AppLocalizations l10n,
  ReasoningEffort? rung, {
  required bool short,
  required bool onOff,
}) {
  return switch (rung) {
    null => short ? l10n.reasoningEffortDefaultShort : l10n.reasoningEffortDefault,
    ReasoningEffort.off => l10n.reasoningEffortOff,
    ReasoningEffort.low => l10n.reasoningEffortLow,
    ReasoningEffort.medium => onOff ? l10n.reasoningEffortOn : l10n.reasoningEffortMedium,
    ReasoningEffort.high => l10n.reasoningEffortHigh,
    ReasoningEffort.max => l10n.reasoningEffortMax,
  };
}

class ModelReasoningSection extends StatelessWidget {
  const ModelReasoningSection({
    super.key,
    required this.l10n,
    required this.caption,
    required this.ladder,
    required this.reasoningEffort,
    required this.onResponses,
    required this.onChanged,
  });

  final AppLocalizations l10n;
  final Widget caption;
  final List<ReasoningEffort?> ladder;
  final String? reasoningEffort;
  final bool onResponses;
  final ValueChanged<String?> onChanged;

  /// Where the stored level sits on [ladder]. A level this wire does not tell
  /// apart shows as the rung that sends the same request: Off where Off is
  /// withheld like Default, any intensity where thinking is only on or off.
  /// The stored value itself is left alone until the slider is moved.
  int _rungIndex() {
    final current = ReasoningEffort.tryParse(reasoningEffort);
    final exact = ladder.indexOf(current);
    if (exact >= 0) return exact;
    if (current == ReasoningEffort.off) return 0;
    final on = ladder.indexOf(ReasoningEffort.medium);
    return on >= 0 ? on : 0;
  }

  /// Reasoning effort slider when supported; collapses to a quiet 1-line row
  /// when the current model/protocol does not accept reasoning parameters.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final supported = ladder.isNotEmpty;

    if (!supported) {
      return ModelEditCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: 9),
        child: Row(
          children: [
            Text(
              l10n.reasoningEffort,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Text(
                l10n.reasoningEffortNotSupportedShort,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(color: scheme.outline),
              ),
            ),
          ],
        ),
      );
    }

    final onOff = !ladder.contains(ReasoningEffort.low);
    final index = _rungIndex();
    final current = reasoningRungLabel(l10n, ladder[index], short: false, onOff: onOff);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: caption),
            const SizedBox(width: AppSpace.s10),
            Text(
              current,
              style: theme.textTheme.labelSmall?.mono.copyWith(color: scheme.onSurface),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s6),
        ModelEditCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModelEditTrackSlider(
                stopCount: ladder.length,
                value: index.toDouble(),
                snap: true,
                highlight: index,
                labels: [
                  for (final rung in ladder)
                    reasoningRungLabel(l10n, rung, short: true, onOff: onOff),
                ],
                semanticLabel: l10n.reasoningEffort,
                semanticValueOf: (v) =>
                    reasoningRungLabel(l10n, ladder[v.round()], short: false, onOff: onOff),
                onChanged: (v) => onChanged(ladder[v.round()]?.name),
              ),
              const SizedBox(height: AppSpace.s6),
              ModelEditHelperText(l10n.reasoningEffortDesc),
              // The Responses ladder is not trimmed per model, so the one
              // known guaranteed 400 is said here instead (reasoning 03 §7.1).
              if (onResponses) ...[
                const SizedBox(height: AppSpace.s6),
                ModelEditHelperText(l10n.reasoningEffortResponsesHint),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
