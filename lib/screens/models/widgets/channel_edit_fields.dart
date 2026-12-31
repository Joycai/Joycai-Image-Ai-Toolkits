import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/pricing_group.dart';
import '../../../services/llm/vendors/vendors.dart';
import '../../../widgets/models/channel_form_sections.dart';
import '../../../widgets/models/channel_provider_presets.dart';
import '../../../widgets/models/channel_provider_row.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';

/// Two blocks side by side on the dialog, one over the other on a phone.
Widget channelFieldPair(
  Widget first,
  Widget second, {
  required bool stacked,
  double gap = AppSpace.s10,
}) {
  if (stacked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        first,
        SizedBox(height: gap),
        second,
      ],
    );
  }
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: first),
      SizedBox(width: gap),
      Expanded(child: second),
    ],
  );
}

class ChannelPresetSummary extends StatelessWidget {
  const ChannelPresetSummary({
    super.key,
    required this.l10n,
    required this.currentPreset,
    required this.type,
    required this.endpoint,
    required this.modified,
    required this.onChange,
  });

  final AppLocalizations l10n;
  final ChannelProviderPreset? currentPreset;
  final String type;
  final String endpoint;
  final bool modified;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final preset = currentPreset;
    final variant = preset == null ? null : variantForChannelType(preset, type, endpoint: endpoint);

    final String title = preset == null
        ? l10n.presetUnmatched
        : variant == null
        ? channelProviderTitle(l10n, preset.id)
        : '${channelProviderTitle(l10n, preset.id)}'
              ' · ${channelProviderVariantLabel(l10n, preset.id, variant.id)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.channelPresetLabel),
        Container(
          padding: const EdgeInsets.all(AppSpace.s10),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              if (preset == null)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    Icons.hexagon_outlined,
                    size: AppSize.iconMd,
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              else
                ChannelIdentityAvatar(
                  label: channelProviderTitle(l10n, preset.id),
                  color: channelPresetIdentityColor(preset),
                ),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpace.s6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: preset == null
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                          ),
                        ),
                        if (modified)
                          ChannelBadge(l10n.presetEndpointModified, tone: ChannelBadgeTone.warning),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset == null ? l10n.presetUnmatchedHint : l10n.presetShortHint,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s10),
              AppButton(
                label: l10n.changePreset,
                icon: Icons.swap_horiz,
                variant: AppButtonVariant.secondary,
                accentLabel: true,
                size: AppButtonSize.compact,
                onPressed: onChange,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        ChannelNoteStrip(l10n.changePresetOverlayHint, icon: Icons.warning_amber_rounded),
      ],
    );
  }
}

class ChannelBasicFields extends StatelessWidget {
  const ChannelBasicFields({
    super.key,
    required this.l10n,
    required this.stacked,
    required this.nameCtrl,
    required this.tagCtrl,
    required this.onChanged,
  });

  final AppLocalizations l10n;
  final bool stacked;
  final TextEditingController nameCtrl;
  final TextEditingController tagCtrl;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.basicInfo),
        channelFieldPair(
          ChannelLabelledField(
            label: l10n.displayName,
            child: ChannelField(
              controller: nameCtrl,
              hint: l10n.nameHint,
              onChanged: (_) => onChanged(),
            ),
          ),
          ChannelLabelledField(
            label: l10n.tag,
            child: ChannelField(
              controller: tagCtrl,
              mono: true,
              hint: l10n.tagHint,
              onChanged: (_) => onChanged(),
            ),
          ),
          stacked: stacked,
        ),
      ],
    );
  }
}

class ChannelUploadFields extends StatelessWidget {
  const ChannelUploadFields({
    super.key,
    required this.l10n,
    required this.stacked,
    required this.uploadEndpointCtrl,
    required this.uploadKeyCtrl,
    required this.tokenPlan,
    required this.onChanged,
  });

  final AppLocalizations l10n;
  final bool stacked;
  final TextEditingController uploadEndpointCtrl;
  final TextEditingController uploadKeyCtrl;
  final bool tokenPlan;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ChannelToggleCard(
        title: l10n.channelTokenPlan,
        description: l10n.channelTokenPlanHint,
        value: tokenPlan,
        onChanged: onChanged,
      ),
      if (tokenPlan) ...[
        const SizedBox(height: AppSpace.s10),
        Text(l10n.channelUploadAccountHint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSpace.s10),
        channelFieldPair(
          ChannelLabelledField(
            label: l10n.channelUploadEndpoint,
            child: ChannelField(controller: uploadEndpointCtrl, mono: true),
          ),
          ChannelLabelledField(
            label: l10n.channelUploadKey,
            helper: l10n.apiKeyStorageNotice,
            child: ChannelField(controller: uploadKeyCtrl, mono: true, obscurable: true),
          ),
          stacked: stacked,
        ),
      ],
    ],
  );
}

class ChannelProtocolField extends StatelessWidget {
  const ChannelProtocolField({
    super.key,
    required this.l10n,
    required this.type,
    required this.onChanged,
  });

  final AppLocalizations l10n;
  final String type;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Theme(
      // The dropdown takes the same column-coloured fill as the fields beside
      // it; its geometry is AppDropdown's own 32 size.
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: colorScheme.surfaceContainerLow,
        ),
      ),
      child: AppDropdown<String>(
        value: type,
        size: AppFieldSize.regular,
        // The protocol families, plus this channel's own stored type when it
        // is not one of them. The supplier lives in the preset card above;
        // this field names only the wire format.
        items: [
          for (final family in ProtocolFamily.values)
            AppDropdownItem(
              value: genericVendorForFamily(family),
              label: protocolFamilyLabel(l10n, family),
              description: _familyDescription(l10n, family),
            ),
          // A stored type that is a *specific* supplier — dashscope-api,
          // newapi-gemini, the deprecated official-google-genai-api — has to
          // be representable or the dropdown asserts and the channel cannot
          // be opened at all. It is listed as itself, last.
          if (!_typeIsGenericFamily)
            AppDropdownItem(
              value: type,
              // Named by family *and* supplier: the family alone would read
              // identically to the generic item above it.
              label: [
                protocolFamilyLabel(l10n, Vendors.byId(type).family),
                channelTypeLabel(l10n, type),
                if (isDeprecatedChannelType(type)) l10n.deprecatedLabel,
              ].join(' · '),
              muted: isDeprecatedChannelType(type),
            ),
        ],
        onChanged: (v) => onChanged(v!),
      ),
    );
  }

  String _familyDescription(AppLocalizations l10n, ProtocolFamily family) => switch (family) {
    ProtocolFamily.openai => l10n.protocolOpenAIDesc,
    ProtocolFamily.gemini => l10n.protocolGoogleDesc,
    ProtocolFamily.anthropic => l10n.protocolAnthropicDesc,
    ProtocolFamily.midjourney => l10n.protocolMidjourneyDesc,
    ProtocolFamily.dashscope => l10n.protocolDashScopeNativeDesc,
  };

  /// True when the stored type *is* one of the generic family profiles,
  /// so the protocol dropdown already lists it and needs no extra entry.
  bool get _typeIsGenericFamily =>
      ProtocolFamily.values.any((f) => genericVendorForFamily(f) == type);
}

class ChannelAppearanceAndBilling extends StatelessWidget {
  const ChannelAppearanceAndBilling({
    super.key,
    required this.l10n,
    required this.stacked,
    required this.tagColor,
    required this.onColorChanged,
    required this.defaultFeeGroupId,
    required this.groups,
    required this.onGroupChanged,
  });

  final AppLocalizations l10n;
  final bool stacked;
  final int tagColor;
  final ValueChanged<int> onColorChanged;
  final int? defaultFeeGroupId;
  final List<PricingGroup> groups;
  final ValueChanged<int?> onGroupChanged;

  @override
  Widget build(BuildContext context) => channelFieldPair(
    _buildAppearanceSection(l10n),
    _buildBillingSection(context, l10n),
    stacked: stacked,
    gap: AppSpace.s22,
  );
  // --- Tag & appearance, billing ---------------------------------------------

  Widget _buildAppearanceSection(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.tagAndAppearance),
        ChannelFieldLabel(l10n.tagColor),
        const SizedBox(height: AppSpace.s4),
        ChannelTagColorPicker(
          l10n: l10n,
          selectedColor: tagColor,
          inlineCount: 8,
          swatchSize: 24,
          onColorChanged: onColorChanged,
        ),
      ],
    );
  }

  /// `D1b · 1e` 计费: the fee group a model added to this channel starts in.
  Widget _buildBillingSection(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.billing),
        ChannelLabelledField(
          label: l10n.channelDefaultFeeGroup,
          helper: l10n.channelDefaultFeeGroupHint,
          child: Theme(
            // The column-coloured fill of the fields around it, as the
            // protocol dropdown takes.
            data: theme.copyWith(
              inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerLow,
              ),
            ),
            child: AppDropdown<int?>(
              value: defaultFeeGroupId,
              size: AppFieldSize.regular,
              prefixIcon: Icons.payments_outlined,
              items: [
                AppDropdownItem(value: null, label: l10n.noFeeGroup, muted: true),
                for (final g in groups) AppDropdownItem(value: g.id!, label: g.name),
              ],
              onChanged: onGroupChanged,
            ),
          ),
        ),
      ],
    );
  }
}
