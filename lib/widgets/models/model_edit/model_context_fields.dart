import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/catalogue/context_window_scale.dart';
import '../../../services/llm/context_budget.dart';
import '../context_window_slider.dart';
import '../model_edit_controls.dart';
import 'model_token_draft.dart';

/// The model owns its context window across route changes. The parent
/// retains the draft, focus node and validation of the paired output cap.
class ModelContextFields extends StatelessWidget {
  const ModelContextFields({
    super.key,
    required this.l10n,
    required this.draft,
    required this.scope,
    required this.onChanged,
  });

  final AppLocalizations l10n;
  final ModelTokenDraft draft;
  final InlineSpan? scope;
  final StateSetter onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = draft.contextTokens;
    final specified = draft.contextMode == ContextWindowMode.specified;
    final hasValue = tokens != null && tokens > 0;
    final invalid = draft.contextTouched && !draft.contextValid;

    final description = switch (draft.contextMode) {
      ContextWindowMode.unset => l10n.contextUnsetDesc,
      ContextWindowMode.specified => l10n.contextWindowHint,
      ContextWindowMode.unlimited => l10n.contextUnlimitedDesc,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                  children: [
                    TextSpan(text: l10n.contextWindow),
                    if (scope case final label?) ...[const TextSpan(text: '  '), label],
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (specified && hasValue) ...[
              const SizedBox(width: AppSpace.s10),
              Text(
                _contextStatus(tokens),
                style: theme.textTheme.labelSmall?.mono.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.s6),
        ModelEditChoiceGrid<ContextWindowMode>(
          choices: [
            ModelEditChoice(value: ContextWindowMode.unset, label: l10n.contextUnset),
            ModelEditChoice(value: ContextWindowMode.specified, label: l10n.contextSpecify),
            ModelEditChoice(value: ContextWindowMode.unlimited, label: l10n.contextUnlimited),
          ],
          value: draft.contextMode,
          onChanged: (v) => onChanged(() => draft.contextMode = v),
        ),
        AnimatedSize(
          duration: AppMotion.durationOf(context, AppMotion.reveal),
          curve: AppMotion.enter,
          alignment: Alignment.topCenter,
          child: !specified
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _contextField(context, invalid: invalid),
                      const SizedBox(height: AppSpace.s6),
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s6),
                        child: ContextWindowSlider(
                          value: hasValue ? ContextWindowScale.positionOf(tokens) : 0,
                          semanticLabel: l10n.contextMax,
                          // The typed figure where the thumb rests on it; the
                          // track's own value anywhere else.
                          semanticValueOf: (p) => l10n.contextTokens(
                            formatGroupedTokens(
                              hasValue && p == ContextWindowScale.positionOf(tokens)
                                  ? tokens
                                  : ContextWindowScale.tokensAt(p),
                            ),
                          ),
                          onChanged: (position) =>
                              _setContextTokens(ContextWindowScale.tokensAt(position)),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      ModelEditHelperText(l10n.contextSliderHint),
                      // Shown whenever Specify holds nothing savable — the
                      // user chose Specify, and this is why Save is off. The
                      // stroke waits for typing.
                      if (!draft.contextValid)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpace.s6),
                          child: ModelEditValidationNote(title: l10n.contextSpecifyInvalid),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: AppSpace.s6),
        ModelEditHelperText(description),
      ],
    );
  }

  /// The Specify field: mono, `tokens` after the figure, the 「档位」 preset
  /// menu at its end. Takes `128k` / `1m` as well as digits, and normalises
  /// what it holds to digits when focus leaves. ↑↓ walk the presets, ⇧↑↓
  /// only the major ones (`1a` path ③).
  Widget _contextField(BuildContext context, {required bool invalid}) {
    final tokens = draft.contextTokens;
    final metrics = ModelEditMetrics.of(context);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _stepContext(1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _stepContext(-1),
        const SingleActivator(LogicalKeyboardKey.arrowUp, shift: true): () =>
            _stepContext(1, majorOnly: true),
        const SingleActivator(LogicalKeyboardKey.arrowDown, shift: true): () =>
            _stepContext(-1, majorOnly: true),
      },
      child: ModelEditTextField(
        controller: draft.contextCtrl,
        focusNode: draft.contextFocus,
        mono: true,
        hint: '${ContextBudget.defaultWindowTokens}',
        keyboardType: TextInputType.text,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9kKmM ,.]'))],
        suffixText: l10n.contextTokensUnit,
        suffix: ContextWindowPresetMenu(
          label: l10n.contextPresets,
          selected: tokens == null ? null : ContextWindowScale.stopIndexOf(tokens),
          onSelected: (i) => _setContextTokens(ContextWindowScale.stops[i]),
          height: metrics.fieldHeight,
        ),
        error: invalid,
        onChanged: (_) => onChanged(() => draft.contextTouched = true),
      ),
    );
  }

  /// Where the figure sits on the scale, for the caption's row.
  String _contextStatus(int tokens) {
    const stops = ContextWindowScale.stops;
    final exact = ContextWindowScale.stopIndexOf(tokens);
    if (exact != null) return l10n.contextStatusPreset(ContextWindowScale.label(stops[exact]));
    if (tokens < stops.first) return l10n.contextStatusBelow(ContextWindowScale.label(stops.first));
    if (tokens > stops.last) return l10n.contextStatusAbove(ContextWindowScale.label(stops.last));
    final lo = ContextWindowScale.positionOf(tokens).floor();
    return l10n.contextStatusBetween(
      ContextWindowScale.label(stops[lo]),
      ContextWindowScale.label(stops[lo + 1]),
    );
  }

  void _setContextTokens(int tokens) {
    if (tokens == draft.contextTokens && draft.contextCtrl.text == '$tokens') return;
    onChanged(() {
      draft.contextCtrl.value = TextEditingValue(
        text: '$tokens',
        selection: TextSelection.collapsed(offset: '$tokens'.length),
      );
      draft.contextTouched = true;
    });
  }

  /// An arrow in the field: the next preset in [direction]; from an empty
  /// field, the first one.
  void _stepContext(int direction, {bool majorOnly = false}) {
    final current = draft.contextTokens;
    final next = current == null || current <= 0
        ? ContextWindowScale.stops.first
        : ContextWindowScale.stepFrom(current, direction, majorOnly: majorOnly);
    if (next != null) _setContextTokens(next);
  }
}
