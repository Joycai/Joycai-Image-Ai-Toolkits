import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/image_processing.dart';
import '../../../state/image_processing_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_icon_button.dart';
import '../../../widgets/ui/app_setting_row.dart';

import 'image_processing_controls.dart';

class ProcessingConfiguration extends StatelessWidget {
  const ProcessingConfiguration({
    super.key,
    required this.state,
    required this.models,
    required this.modelId,
    required this.visionModels,
    required this.visionModelId,
    required this.locked,
    required this.onAnalyze,
    required this.onGenerate,
    required this.onMark,
    required this.onRelink,
    required this.onReview,
    required this.onRestart,
  });

  final ImageProcessingState state;
  final List<ImageProcessingModel> models;
  final int? modelId;
  final List<CharacterVisionModel> visionModels;
  final int? visionModelId;
  final bool locked;
  final VoidCallback? onAnalyze;
  final VoidCallback? onGenerate;
  final VoidCallback onMark;
  final VoidCallback onRelink;
  final VoidCallback onReview;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final draft = state.draft;
    return ProcessingPanel(
      title: l10n.ipConfig,
      children: [
        AppDropdown<int>(
          label: l10n.model,
          hint: models.isEmpty ? l10n.ipNoModel : l10n.ipChooseModel,
          value: modelId,
          enabled: !locked && models.isNotEmpty,
          items: [
            for (final m in models)
              AppDropdownItem(value: m.id, label: '${m.model} · ${m.channel}'),
          ],
          onChanged: (id) {
            if (id != null) state.chooseModel(id);
          },
        ),

        if (state.mode == ImageProcessingMode.characterParts)
          ..._characterOptions(context, l10n)
        else
          ..._targetOptions(l10n),
        ProcessingMessage(l10n.ipCostHint),
        if (state.viewingHistorical)
          AppButton(
            label: l10n.ipCurrent,
            variant: AppButtonVariant.secondary,
            onPressed: state.showCurrentVersion,
          ),
        if (state.error case final error?)
          ProcessingMessage(processingErrorLabel(l10n, error), error: true)
        else if (state.busy && !state.reviewing)
          ProcessingProgress(state: state)
        else if (!state.valid)
          ProcessingMessage(state.source == null ? l10n.ipEmptySource : l10n.ipMissingTargets),
        if (state.needsRelink && !state.busy)
          AppButton(label: l10n.ipRelink, onPressed: onRelink, variant: AppButtonVariant.secondary),
        if (state.hasCandidate)
          AppButton(label: l10n.ipOpenCandidate, onPressed: state.reviewing ? null : onReview),
        if (state.busy && !state.reviewing)
          AppButton(
            label: l10n.cancel,
            onPressed: state.cancelRun,
            variant: AppButtonVariant.secondary,
          )
        else if (state.canRetry && !state.hasCandidate) ...[
          AppButton(
            label: l10n.ipRetryRemaining,
            fullWidth: true,
            onPressed: state.sourceAvailable || state.completed == state.total
                ? () => retryProcessing(context, state)
                : null,
          ),
          AppButton(
            label: l10n.ipRestart,
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            onPressed: onRestart,
          ),
        ] else if (!state.hasCandidate)
          AppButton(
            label: draft.results.isEmpty ? l10n.ipRun : l10n.ipRerunAll,
            icon: draft.results.isEmpty ? Icons.auto_awesome_outlined : Icons.refresh,
            fullWidth: true,
            size: AppButtonSize.large,
            onPressed: onGenerate,
          ),
      ],
    );
  }

  List<Widget> _characterOptions(BuildContext context, AppLocalizations l10n) {
    final draft = state.draft;
    final requestCount = (draft.removeBgFirst ? 1 : 0) + draft.enabledPartCount;
    return [
      AppDropdown<int>(
        label: l10n.ipVisionModel,
        hint: visionModels.isEmpty ? l10n.ipNoVisionModel : l10n.ipChooseModel,
        value: visionModelId,
        enabled: !locked && visionModels.isNotEmpty,
        items: [
          for (final m in visionModels)
            AppDropdownItem(value: m.id, label: '${m.model} · ${m.channel}'),
        ],
        onChanged: (id) {
          if (id != null) state.chooseVisionModel(id);
        },
      ),
      AppButton(
        label: state.analyzing ? l10n.ipAnalyzingCharacter : l10n.ipAnalyzeCharacter,
        variant: AppButtonVariant.secondary,
        icon: Icons.face_retouching_natural_outlined,
        fullWidth: true,
        onPressed: onAnalyze,
      ),
      if (draft.landmarksDetected)
        Text(
          l10n.ipLandmarksDetected,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.semantic.success),
        ),
      AppDropdown<CharacterPartPreset>(
        label: l10n.ipPreset,
        value: draft.characterPreset,
        enabled: !locked,
        items: [
          AppDropdownItem(value: CharacterPartPreset.detailed, label: l10n.ipPresetDetailed),
          AppDropdownItem(value: CharacterPartPreset.light, label: l10n.ipPresetLight),
        ],
        onChanged: (preset) {
          if (preset != null) state.setCharacterPreset(preset);
        },
      ),
      AppDropdown<ImageProcessingSize>(
        label: l10n.ipImageSize,
        value: draft.imageSize,
        enabled: !locked,
        items: [
          for (final size in ImageProcessingSize.values)
            AppDropdownItem(value: size, label: size.apiValue),
        ],
        onChanged: (size) {
          if (size != null) state.setImageSize(size);
        },
      ),
      AppDropdown<int>(
        label: l10n.ipConcurrency,
        value: draft.characterConcurrency,
        enabled: !locked,
        items: [
          for (final n in const [1, 2, 3]) AppDropdownItem(value: n, label: '$n'),
        ],
        onChanged: (value) {
          if (value != null) state.setCharacterConcurrency(value);
        },
      ),
      AppToggleRow(
        title: l10n.ipRemoveBgFirst,
        description: state.source?.hasTransparency == true ? l10n.ipTransparentDetected : null,
        value: draft.removeBgFirst,
        onChanged: locked ? null : state.setRemoveBgFirst,
      ),
      if (draft.characterPreset == CharacterPartPreset.detailed)
        AppToggleRow(
          title: l10n.ipIncludeTwinTails,
          value: draft.includeTwinTails,
          onChanged: locked ? null : state.setIncludeTwinTails,
        ),
      AppToggleRow(
        title: l10n.ipIncludeExpressions,
        value: draft.includeExpressions,
        onChanged: locked ? null : state.setIncludeExpressions,
      ),
      Text(l10n.ipPartsList, style: Theme.of(context).textTheme.labelLarge),
      for (final (index, part) in draft.characterParts.indexed)
        _CharacterPartRow(
          key: ValueKey(part.id ?? part.role),
          part: part,
          label: characterPartRoleLabel(l10n, part.role, fallback: part.name),
          enabled: !locked,
          onToggle: part.enabled || draft.canEnablePart
              ? () => state.toggleCharacterPart(index)
              : null,
          onNameChanged: part.isCustom ? (v) => state.setCharacterPartName(index, v) : null,
          onRemove: part.isCustom ? () => state.removeCustomCharacterPart(index) : null,
        ),
      if (draft.canEnablePart)
        AppButton(
          label: l10n.ipAddCustomPart,
          variant: AppButtonVariant.secondary,
          icon: Icons.add,
          fullWidth: true,
          onPressed: locked ? null : () => state.addCustomCharacterPart(l10n.ipCustomPartDefault),
        ),
      ProcessingMessage(
        draft.characterConcurrency > 1
            ? l10n.ipRequestCountConcurrentHint(requestCount, draft.characterConcurrency)
            : l10n.ipRequestCountHint(requestCount),
      ),
    ];
  }

  List<Widget> _targetOptions(AppLocalizations l10n) {
    final draft = state.draft;
    final mode = state.mode;
    final cutout = mode == ImageProcessingMode.cutout;
    final layers = mode == ImageProcessingMode.layers;

    return [
      if (!cutout)
        AppDropdown<int>(
          label: layers ? l10n.ipLayerCount : l10n.ipTargetCount,
          value: draft.names.length,
          enabled: !locked,
          items: [
            for (var n = layers ? 3 : 2; n <= (layers ? 6 : 8); n++)
              AppDropdownItem(value: n, label: '$n'),
          ],
          onChanged: (n) {
            if (n != null) state.setCount(n);
          },
        ),
      if (layers) ProcessingMessage(l10n.ipBottomToTop),
      for (final (index, name) in draft.names.indexed)
        ProcessingField(
          key: ValueKey(index),
          value: name,
          label: cutout
              ? l10n.ipSubject
              : layers
              ? l10n.ipLayerNumber(index + 1)
              : l10n.ipTargetNumber(index + 1),
          hint: cutout ? l10n.ipSubjectHint : null,
          lines: cutout ? 3 : 1,
          enabled: !locked,
          onChanged: (value) => state.setName(index, value),
        ),
      if (cutout) ...[
        Wrap(
          spacing: AppSpace.s6,
          runSpacing: AppSpace.s6,
          children: [
            AppButton(
              label: l10n.ipMark,
              variant: AppButtonVariant.secondary,
              icon: draft.marking ? Icons.check : Icons.location_on_outlined,
              onPressed: locked || state.source == null ? null : onMark,
            ),
            if (draft.marking && draft.pins.isNotEmpty)
              AppButton(
                label: l10n.clear,
                variant: AppButtonVariant.secondary,
                onPressed: locked ? null : state.clearPins,
              ),
          ],
        ),
        if (draft.marking) ProcessingMessage(l10n.ipMarkHint),
      ],
    ];
  }
}

class _CharacterPartRow extends StatelessWidget {
  const _CharacterPartRow({
    super.key,
    required this.part,
    required this.label,
    required this.enabled,
    required this.onToggle,
    this.onNameChanged,
    this.onRemove,
  });

  final CharacterPartDraft part;
  final String label;
  final bool enabled;
  final VoidCallback? onToggle;
  final ValueChanged<String>? onNameChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final checkbox = Checkbox(
      value: part.enabled,
      onChanged: enabled && onToggle != null ? (_) => onToggle!() : null,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    if (onNameChanged != null) {
      return Row(
        children: [
          checkbox,
          const SizedBox(width: AppSpace.s4),
          Expanded(
            child: ProcessingField(
              value: part.name,
              hint: l10n.ipCustomPartDefault,
              enabled: enabled,
              onChanged: onNameChanged!,
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: AppSpace.s4),
            AppIconButton(
              icon: Icons.close,
              tooltip: l10n.delete,
              outlined: false,
              size: AppSize.control,
              onPressed: enabled ? onRemove : null,
            ),
          ],
        ],
      );
    }
    return InkWell(
      onTap: enabled ? onToggle : null,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              checkbox,
              const SizedBox(width: AppSpace.s4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: part.enabled ? colors.onSurface : colors.onSurfaceVariant,
                  ),
                ),
              ),
              if (part.optional) ...[
                const SizedBox(width: AppSpace.s4),
                Text(
                  l10n.ipPartOptionalTag,
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
              const SizedBox(width: AppSpace.s6),
              Text(
                'z${part.zIndex}',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
