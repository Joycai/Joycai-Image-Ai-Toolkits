import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/llm_channel.dart';
import '../../../../models/prompt.dart';
import '../../../../models/prompt_history_entry.dart';
import '../../../../models/tag.dart';
import '../../../../services/llm/generation/generation_schema.dart';
import '../../../../services/llm/model_capabilities.dart';
import '../../../../services/llm/protocols/dashscope_payload.dart';
import '../../../../services/llm/protocols/generation_contract.dart';
import '../../../../state/app_state.dart';
import '../../../../state/workbench_ui_state.dart';
import '../../../../widgets/ui/app_button.dart';
import '../../../../widgets/ui/app_icon_button.dart';
import '../../../../widgets/ui/app_segmented_control.dart';
import '../../../../widgets/ui/app_snackbar.dart';
import '../../../../widgets/ui/markdown_editor.dart';
import '../../../../widgets/ui/scroll_edge_fade.dart';
import '../config/config_action_bar.dart';
import '../config/generation_settings_dialog.dart';
import '../config/prompt_history_sheet.dart';
import '../config/prompt_library_sheet.dart';
import '../generation_params/generation_param_texts.dart';
import 'video_frame_slots.dart';
import 'video_model_section.dart';
import 'video_panel_chrome.dart';
import 'video_reference_files.dart';
import 'video_reference_images.dart';
import 'video_source_slot.dart';

part 'video_prompt_section.dart';

/// Space between two cards in the column, and the column's own inset
/// (`A2 · 1a`: `padding:10; gap:10`, the same column as `A1`).
const double _kCardGap = AppSpace.s10;

/// The prompt card's header row: its caption and the two 28px icon actions.
const double _kPromptHeaderRow = AppSize.compact;

/// Shortest the prompt editor — its markdown header included — is reported
/// as when the column decides between filling and scrolling. See the image
/// panel's `kMinPromptEditorHeight` for the reasoning; the video column's
/// head is taller, so its floor is lower.
const double _kMinPromptEditorHeight = 160;

/// Everything the prompt card spends around [_kMinPromptEditorHeight].
const double _kPromptCardChrome = videoCardPadding * 2 + _kPromptHeaderRow + videoCardInnerGap;

/// The least the head is worth pinning for; under it the column scrolls as
/// one.
const double _kMinHeadHeight = 120;

class VideoConfigPanel extends StatefulWidget {
  final ScrollController? scrollController;
  const VideoConfigPanel({super.key, this.scrollController});

  @override
  State<VideoConfigPanel> createState() => _VideoConfigPanelState();
}

class _VideoConfigPanelState extends State<VideoConfigPanel> {
  late MarkdownTextEditingController _promptController;
  bool _isModelSettingsExpanded = false;

  List<Prompt> _allUserPrompts = [];
  List<PromptTag> _tags = [];

  /// The head's natural height, as last laid out, and the key that carries it
  /// between the split and the single-scroll column without remounting it.
  /// Null until the first layout.
  double? _headExtent;
  final GlobalKey _headKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _promptController = MarkdownTextEditingController(text: appState.lastVideoPrompt);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPrompts());
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _loadPrompts() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final prompts = await appState.getPrompts();
    final tags = await appState.getPromptTags();
    if (mounted) {
      setState(() {
        _allUserPrompts = prompts;
        _tags = tags;
      });
    }
  }

  void _handleSubmit() {
    final appState = Provider.of<AppState>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;
    final model = appState.selectedVideoModel;
    if (model == null) {
      AppSnackBar.warning(context, l10n.noModelsConfigured);
      return;
    }
    final draft = appState.prepareVideoTask(model, _promptController.text);
    if (draft.diagnostic case final diagnostic?) {
      AppSnackBar.warning(context, GenerationParamTexts.diagnostic(l10n, diagnostic));
      return;
    }
    appState.submitVideoTask(model.id, draft.params, modelIdDisplay: model.modelName);

    AppSnackBar.info(context, l10n.taskSubmitted);
  }

  void _showPromptPickerMenu() {
    PromptLibrarySheet.show(
      context: context,
      allPrompts: _allUserPrompts,
      tags: _tags,
      initialContent: _promptController.text,
      onApply: (content, isAppend) {
        if (isAppend) {
          final existing = _promptController.text;
          _promptController.text = existing.isEmpty ? content : '$existing\n\n$content';
        } else {
          _promptController.text = content;
        }
        Provider.of<AppState>(
          context,
          listen: false,
        ).updateVideoConfig(prompt: _promptController.text);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final uiState = context.watch<WorkbenchUIState>();
    // Rebuild the parameter grid when a stored video param changes.
    context.select<AppState, int>((s) => s.videoParamsRevision);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final videoModels = appState.videoModels;

    final selectedModel = appState.selectedVideoModel;
    // Derived once per data load rather than filtered here; this was a nested
    // `any` over the model list, O(channels × models) every frame to answer a
    // question about a dozen rows. See `AppState._channelsServing`.
    final videoChannels = appState.videoChannels;
    final selectedChannel = videoChannels.cast<LLMChannel?>().firstWhere(
      (c) => c?.id == selectedModel?.channelId,
      orElse: () => null,
    );
    // A model whose channel is not the selected one is a stale pair; nothing
    // below may describe or edit it under the wrong channel.
    final modelInChannel = selectedModel?.channelId == selectedChannel?.id ? selectedModel : null;
    final schema = modelInChannel == null
        ? null
        : appState.generationSchemaForModel(modelInChannel);
    final caps = modelInChannel == null ? const ModelCapabilities() : schema!.capabilities;
    final operation = modelInChannel == null
        ? GenerationOperation.textVideo
        : appState.videoOperationFor(modelInChannel);
    final transforming =
        operation == GenerationOperation.editVideo || operation == GenerationOperation.extendVideo;
    final media = modelInChannel == null
        ? <GenerationMedia>[]
        : appState.videoMediaFor(modelInChannel);
    final sourceDiagnostics = modelInChannel == null
        ? <GenerationDiagnostic>[]
        : appState.videoSourceInputDiagnostics(modelInChannel);
    final modeSpec = caps.videoParams.where((p) => p.key == 'videoTask').firstOrNull;
    final diagnostics = modelInChannel == null
        ? <GenerationDiagnostic>[]
        : appState.generationInputDiagnostics(
            modelInChannel,
            appState.effectiveVideoParams(modelInChannel),
            media,
          );

    // The bottom sheet is this panel's phone form: the layout opens it below
    // the 600 breakpoint and nowhere else.
    final bool inSheet = widget.scrollController != null;

    // `A2 · 1a`: the 11/500 tracked caption in the deep ink that heads a card.
    final captionStyle = textTheme.labelSmall?.copyWith(
      letterSpacing: AppType.trackedLabelSpacing,
      color: colorScheme.onAccentTint,
    );

    final references = <Widget>[
      if (caps.supportsReferenceImages || uiState.videoReferenceImages.isNotEmpty) ...[
        const SizedBox(height: _kCardGap),
        VideoPanelCard(
          child: VideoReferenceImagesSection(
            images: uiState.videoReferenceImages,
            onDrop: uiState.addVideoReferenceImage,
            onRemove: uiState.removeVideoReferenceImage,
            maxImages: caps.maxReferenceImages,
            captionStyle: captionStyle,
          ),
        ),
      ],
      if (schema?.contract.referenceAudioVideo == true ||
          uiState.videoReferenceVideos.isNotEmpty ||
          uiState.videoReferenceAudios.isNotEmpty) ...[
        const SizedBox(height: _kCardGap),
        VideoPanelCard(
          child: VideoReferenceFilesSection(
            contract: schema?.contract ?? GenerationProtocolContract.standard,
            maxImages: caps.maxReferenceImages ?? 0,
            captionStyle: captionStyle,
          ),
        ),
      ],
    ];

    // Everything above the prompt. Fixed content — on the desktop column this
    // is the half that scrolls when the window is short.
    final Widget head = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        VideoPanelCard(
          child: VideoModelSection(
            expanded: _isModelSettingsExpanded,
            onToggle: () => setState(() => _isModelSettingsExpanded = !_isModelSettingsExpanded),
            videoModels: videoModels,
            videoChannels: videoChannels,
            selectedChannel: selectedChannel,
            selectedModel: selectedModel,
            modelInChannel: modelInChannel,
            caps: caps,
            appState: appState,
            captionStyle: captionStyle,
          ),
        ),
        const SizedBox(height: _kCardGap),
        if (modeSpec != null && modelInChannel != null) ...[
          AppSegmentedControl<String>(
            expand: true,
            tightLabels: true,
            value: appState.getVideoParam(modelInChannel, modeSpec),
            segments: [
              for (final option in modeSpec.options)
                AppSegment(
                  value: option.value,
                  label: GenerationParamTexts.option(l10n, 'videoTask', option.value),
                ),
            ],
            onChanged: (value) => appState.setVideoParam(modelInChannel, 'videoTask', value),
          ),
          const SizedBox(height: _kCardGap),
        ],
        if (transforming && modelInChannel != null)
          VideoPanelCard(
            child: SourceVideoSlot(
              model: modelInChannel,
              operation: operation,
              captionStyle: captionStyle,
            ),
          ),
        if (!transforming)
          // `A2 · 1a` 「帧」: two slots side by side at every width — the phone
          // sheet (`1d`) keeps the pair too, only taller.
          VideoPanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.frames,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: captionStyle,
                ),
                const SizedBox(height: videoCardInnerGap),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: VideoFrameDropTarget(
                        label: l10n.firstFrame,
                        image: uiState.videoFirstFrame,
                        onDrop: uiState.setVideoFirstFrame,
                        onClear: () => uiState.setVideoFirstFrame(null),
                        emptyIcon: Icons.first_page,
                        emptyTitle: l10n.dropFirstFrame,
                        confirmMessage: l10n.dropSetAsFirstFrame,
                      ),
                    ),
                    if (schema?.supportsLastFrame == true || uiState.videoLastFrame != null) ...[
                      const SizedBox(width: videoCardInnerGap),
                      Expanded(
                        child: VideoFrameDropTarget(
                          label: l10n.lastFrame,
                          image: uiState.videoLastFrame,
                          onDrop: uiState.setVideoLastFrame,
                          onClear: () => uiState.setVideoLastFrame(null),
                          emptyIcon: Icons.last_page,
                          emptyTitle: l10n.dropLastFrame,
                          confirmMessage: l10n.dropSetAsLastFrame,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        if (transforming)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: Text(l10n.videoAdditionalReferences, style: captionStyle),
            children: references,
          )
        else
          ...references,
        for (final diagnostic in [...diagnostics, ...sourceDiagnostics]) ...[
          const SizedBox(height: AppSpace.s4),
          Text(
            GenerationParamTexts.diagnostic(l10n, diagnostic),
            style: textTheme.labelSmall?.copyWith(color: colorScheme.error),
          ),
        ],
        const SizedBox(height: _kCardGap),
        // `1a` 「开关卡」: a tighter card around one 36px row.
        VideoPanelCard(
          padding: const EdgeInsets.symmetric(horizontal: videoCardPadding, vertical: AppSpace.s4),
          child: VideoToggleRow(
            title: l10n.compressReferenceImages,
            hint: l10n.compressReferenceImagesDesc,
            value: appState.compressReferenceImages,
            onChanged: (v) => appState.updateWorkbenchConfig(compressReferenceImages: v),
          ),
        ),
      ],
    );

    Widget buildPrompt({required bool fill}) => _buildVideoPrompt(
      fill: fill,
      appState: appState,
      schema: schema,
      operation: operation,
      media: media,
      transforming: transforming,
      captionStyle: captionStyle,
      extendDirection: modelInChannel == null || !transforming
          ? null
          : appState.effectiveVideoParams(modelInChannel)['extendDirection'] as String?,
    );

    final actionArea = _buildVideoActions(
      hasModels: videoModels.isNotEmpty,
      inSheet: inSheet,
      schema: schema,
      inputsValid: diagnostics.isEmpty && sourceDiagnostics.isEmpty,
      media: media,
      operation: operation,
    );

    return _layoutPanel(inSheet, head, buildPrompt, actionArea, transforming);
  }

  Widget _buildVideoActions({
    required bool hasModels,
    required bool inSheet,
    required GenerationSchema? schema,
    required bool inputsValid,
    required List<GenerationMedia> media,
    required GenerationOperation operation,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    // 40 in the column, the touch 44 in the phone sheet (`1d`).
    final double actionHeight = inSheet ? AppSize.touch : AppSize.large;

    // Enabled state hangs off the controller, not off a panel rebuild: typing
    // no longer notifies [AppState], so nothing else re-runs this.
    final generateButton = ValueListenableBuilder<TextEditingValue>(
      valueListenable: _promptController,
      builder: (context, promptValue, _) {
        final bool enabled =
            hasModels &&
            schema != null &&
            inputsValid &&
            (promptValue.text.trim().isNotEmpty ||
                schema.allowsEmptyPrompt(media, operation: operation));
        return DecoratedBox(
          // `1a` lifts the live button on a glow in its ring colour; the
          // disabled one (`1b`) sits flat on the track.
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.control),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: colorScheme.accentRing,
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: AppButton(
            onPressed: enabled ? _handleSubmit : null,
            fullWidth: true,
            minimumHeight: actionHeight,
            label: operation == GenerationOperation.editVideo
                ? l10n.editVideo
                : operation == GenerationOperation.extendVideo
                ? l10n.extendVideo
                : l10n.generateVideo,
          ),
        );
      },
    );

    // Queue settings (concurrency / retry / prefix / safety thresholds),
    // shared with the image workbench. `1a`: an outlined neutral square the
    // height of the button beside it.
    final gearButton = AppIconButton(
      onPressed: () => showGenerationSettingsDialog(context),
      icon: Icons.settings_outlined,
      tooltip: l10n.generationSettings,
      size: actionHeight,
      iconSize: AppSize.iconLg,
      color: colorScheme.onSurfaceVariant,
      backgroundColor: colorScheme.surface,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // `1b`: with nothing to run, say so beside the button that cannot.
        if (!hasModels) ...[
          VideoWarningNotice(message: l10n.noModelsConfigured),
          const SizedBox(height: videoCardInnerGap),
        ],
        Row(
          children: [
            Expanded(child: generateButton),
            const SizedBox(width: AppSpace.s6),
            gearButton,
          ],
        ),
      ],
    );
  }

  Widget _layoutPanel(
    bool inSheet,
    Widget head,
    Widget Function({required bool fill}) buildPrompt,
    Widget actionArea,
    bool transforming,
  ) {
    if (inSheet) {
      // Mobile bottom sheet: Generate pinned at the top (`1d`).
      return Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s16,
              AppSpace.s16,
              AppSpace.s16,
              AppSpace.s10,
            ),
            child: actionArea,
          ),
          Expanded(
            child: ScrollEdgeFade(
              child: SingleChildScrollView(
                controller: widget.scrollController,
                padding: const EdgeInsets.fromLTRB(AppSpace.s16, 0, AppSpace.s16, AppSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    head,
                    const SizedBox(height: _kCardGap),
                    buildPrompt(fill: false),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Desktop column (and the tablet end drawer): the head gets a cap and
    // scrolls under it, the prompt card takes the rest, Generate is docked.
    // The same explicit split as the image panel, for the same reasons.
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(_kCardGap),
            child: LayoutBuilder(
              builder: (context, box) {
                const double promptFloor = _kMinPromptEditorHeight + _kPromptCardChrome + _kCardGap;

                final Widget measuredHead = KeyedSubtree(
                  key: _headKey,
                  child: _ExtentReporter(
                    onExtent: (extent) {
                      if (!mounted || extent == _headExtent) return;
                      setState(() => _headExtent = extent);
                    },
                    child: head,
                  ),
                );
                final double headRoom = box.maxHeight - promptFloor;
                // Scroll as one when the head does not fit above the prompt
                // floor. Pinning a head taller than its room clipped it inside
                // its own scroll — at 1440×900 with the console open the
                // reference card showed one strip of thumbnails, and the
                // edge fade hid that there was more. The head lays out at its
                // natural height in both arrangements, so the measurement is
                // the same either side of the switch and cannot oscillate.
                if (transforming ||
                    headRoom < _kMinHeadHeight ||
                    (_headExtent != null && _headExtent! > headRoom)) {
                  return ScrollEdgeFade(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          measuredHead,
                          const SizedBox(height: _kCardGap),
                          buildPrompt(fill: false),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: headRoom),
                      child: ScrollEdgeFade(child: SingleChildScrollView(child: measuredHead)),
                    ),
                    const SizedBox(height: _kCardGap),
                    Expanded(child: buildPrompt(fill: true)),
                  ],
                );
              },
            ),
          ),
        ),
        ConfigActionBar(child: actionArea),
      ],
    );
  }
}

/// Reports its child's laid-out height after the frame, whenever it changes.
class _ExtentReporter extends SingleChildRenderObjectWidget {
  const _ExtentReporter({required this.onExtent, required super.child});

  final ValueChanged<double> onExtent;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderExtentReporter(onExtent);

  @override
  void updateRenderObject(BuildContext context, _RenderExtentReporter renderObject) {
    renderObject.onExtent = onExtent;
  }
}

class _RenderExtentReporter extends RenderProxyBox {
  _RenderExtentReporter(this.onExtent);

  ValueChanged<double> onExtent;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final double extent = size.height;
    if (extent == _reported) return;
    _reported = extent;
    WidgetsBinding.instance.addPostFrameCallback((_) => onExtent(extent));
  }
}
