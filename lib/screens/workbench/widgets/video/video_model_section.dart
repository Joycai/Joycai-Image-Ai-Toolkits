import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/llm_channel.dart';
import '../../../../models/llm_model.dart';
import '../../../../services/llm/model_capabilities.dart';
import '../../../../state/app_state.dart';
import '../../../../widgets/models/model_picker_options.dart';
import '../../../../widgets/ui/app_field_size.dart';
import '../../../../widgets/ui/searchable_picker.dart';
import '../generation_params/generation_param_panel.dart';
import 'video_panel_chrome.dart';

/// The model card: the picker and, expanded, the model's declared settings.
class VideoModelSection extends StatelessWidget {
  const VideoModelSection({
    super.key,
    required this.expanded,
    required this.onToggle,
    required this.videoModels,
    required this.videoChannels,
    required this.selectedChannel,
    required this.selectedModel,
    required this.modelInChannel,
    required this.caps,
    required this.appState,
    required this.captionStyle,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final List<LLMModel> videoModels;
  final List<LLMChannel> videoChannels;
  final LLMChannel? selectedChannel;
  final LLMModel? selectedModel;
  final LLMModel? modelInChannel;
  final ModelCapabilities caps;
  final AppState appState;
  final TextStyle? captionStyle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selectedChannel = this.selectedChannel;
    final modelInChannel = this.modelInChannel;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final selectedChannelId = selectedChannel?.id;
    final collapsedModelName = expanded ? null : selectedModel?.modelName;

    // `A2 · 1a`: the 11/500 caption and the chevron that folds the card.
    // Collapsed, the header still names the model.
    final header = Semantics(
      expanded: expanded,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: SizedBox(
          height: AppSize.iconLg,
          child: Row(
            children: [
              Text(l10n.modelSelection, style: captionStyle),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: collapsedModelName == null
                    ? const SizedBox.shrink()
                    : Text(
                        collapsedModelName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: textTheme.labelSmall?.mono.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpace.s4),
              Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                size: AppSize.iconMd,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );

    final body = Theme(
      // A field inside a card takes the column's ground as its fill, under
      // the theme's own hairline (颜色角色 「输入填充 = col」).
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: colorScheme.surfaceContainerLow,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Stacked full width and uncaptioned, as `1a` draws them: the
          // channel's dot and the model's name say which is which. The caption
          // is kept for screen readers.
          MergeSemantics(
            child: Semantics(
              label: l10n.channel,
              child: SearchablePickerField<int>(
                size: AppFieldSize.regular,
                selected: selectedChannel == null ? null : channelPickerOption(selectedChannel),
                optionsBuilder: () => videoChannels.map(channelPickerOption).toList(),
                onChanged: (val) {
                  final firstVideoInChannel = videoModels
                      .where((m) => m.channelId == val)
                      .firstOrNull;
                  if (firstVideoInChannel != null) {
                    appState.updateVideoConfig(modelId: firstVideoInChannel.id.toString());
                  }
                },
                hint: l10n.selectAChannel,
                searchHint: l10n.searchChannels,
                dialogIcon: Icons.hub_outlined,
                enabled: videoChannels.isNotEmpty,
                badgeStyle: PickerBadge.dot,
              ),
            ),
          ),
          const SizedBox(height: videoCardInnerGap),
          MergeSemantics(
            child: Semantics(
              label: l10n.model,
              child: SearchablePickerField<int>(
                size: AppFieldSize.regular,
                selected: modelInChannel == null ? null : modelPickerOption(modelInChannel),
                // Built on open, not on build: a relay's worth of video models
                // used to be mounted on every frame to render one line.
                optionsBuilder: () => [
                  for (final m in videoModels)
                    if (m.channelId == selectedChannelId && m.id != null) modelPickerOption(m),
                ],
                onChanged: (val) => appState.updateVideoConfig(modelId: val.toString()),
                hint: l10n.selectAModel,
                searchHint: l10n.searchModels,
                dialogIcon: Icons.memory_outlined,
                enabled: videoModels.any((m) => m.channelId == selectedChannelId),
              ),
            ),
          ),
          if (modelInChannel != null && caps.videoParams.isNotEmpty) ...[
            const SizedBox(height: videoCardInnerGap),
            GenerationParamPanel(
              specs: caps.videoParams,
              video: true,
              hiddenKeys: const {'videoTask', 'extendDirection'},
              media: appState.videoMediaFor(modelInChannel),
              storedValueOf: (key) => appState.storedVideoParam(modelInChannel, key),
              modelName: modelInChannel.modelName,
              valueOf: (spec) => appState.getVideoParam(modelInChannel, spec),
              onChanged: (key, value) => appState.setVideoParam(modelInChannel, key, value),
              schema: appState.generationSchemaForModel(modelInChannel),
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        AnimatedSize(
          duration: AppMotion.durationOf(context, AppMotion.reveal),
          curve: AppMotion.enter,
          alignment: AlignmentDirectional.topStart,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: videoCardInnerGap),
                  child: body,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
