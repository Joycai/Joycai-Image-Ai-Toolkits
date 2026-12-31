part of 'video_config_panel.dart';

/// Source and reference videos share the same one-based token sequence.
Iterable<String> _referenceTokens(AppLocalizations l10n, List<GenerationMedia> media) sync* {
  final images = media.where((m) => m.role == GenerationMediaRole.reference).length;
  final videos = media
      .where(
        (m) =>
            m.role == GenerationMediaRole.sourceVideo ||
            m.role == GenerationMediaRole.referenceVideo,
      )
      .length;
  final audios = media.where((m) => m.role == GenerationMediaRole.referenceAudio).length;
  for (var i = 1; i <= images; i++) {
    yield l10n.imageReferenceToken(i);
  }
  for (var i = 1; i <= videos; i++) {
    yield l10n.videoReferenceToken(i);
  }
  for (var i = 1; i <= audios; i++) {
    yield l10n.audioReferenceToken(i);
  }
}

extension _VideoPromptSection on _VideoConfigPanelState {
  Widget _buildVideoPrompt({
    required bool fill,
    required AppState appState,
    required GenerationSchema? schema,
    required GenerationOperation operation,
    required List<GenerationMedia> media,
    required bool transforming,
    required TextStyle? captionStyle,
    required String? extendDirection,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // The prompt card. `fill: true` lets it take whatever height the column
    // leaves; only the desktop column passes it — the bottom sheet is scrolled
    // from above, where a flex child throws.
    return VideoPanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        children: [
          // Pinned to its height: [PromptHistoryButton] brings a 32px
          // target, which the row clamps to 28 instead of growing.
          SizedBox(
            height: _kPromptHeaderRow,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.prompt,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: captionStyle,
                  ),
                ),
                PromptHistoryButton(
                  size: AppSize.compact,
                  color: colorScheme.onAccentTint,
                  entries: appState.videoPromptHistory,
                  type: PromptHistoryType.video,
                  onApply: (content) {
                    _promptController.text = content;
                    appState.updateVideoConfig(prompt: content);
                  },
                ),
                AppIconButton(
                  icon: Icons.library_books_outlined,
                  tooltip: l10n.library,
                  outlined: false,
                  size: AppSize.compact,
                  iconSize: AppSize.iconMd,
                  color: colorScheme.onAccentTint,
                  onPressed: _allUserPrompts.isEmpty ? null : _showPromptPickerMenu,
                ),
              ],
            ),
          ),
          const SizedBox(height: videoCardInnerGap),
          if (transforming &&
              schema != null &&
              ((operation == GenerationOperation.editVideo
                      ? schema.contract.videoEdit?.promptRouted
                      : schema.contract.videoExtend?.promptRouted) ==
                  true))
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _promptController,
              builder: (context, value, _) {
                final direction = extendDirection;
                final composed = composeDashScopeIntentPrompt(
                  prompt: value.text,
                  operation: operation,
                  extendDirection: direction,
                );
                final prefix = composed.endsWith(value.text)
                    ? composed.substring(0, composed.length - value.text.length)
                    : '';
                final conflict =
                    operation == GenerationOperation.extendVideo &&
                    ((direction == 'forward' &&
                            RegExp(
                              r'向后|backward|append',
                              caseSensitive: false,
                            ).hasMatch(value.text)) ||
                        (direction == 'backward' &&
                            RegExp(
                              r'向前|forward|prepend',
                              caseSensitive: false,
                            ).hasMatch(value.text)));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (prefix.isNotEmpty) ...[
                      Text(l10n.videoIntentPrefixHint(prefix), style: textTheme.labelSmall),
                      AppButton(
                        label: l10n.insertIntentPrefix,
                        variant: AppButtonVariant.text,
                        onPressed: () {
                          _promptController.text = composed;
                          appState.setVideoPromptDraft(composed);
                        },
                      ),
                    ],
                    if (conflict) Text(l10n.videoIntentConflict, style: textTheme.labelSmall),
                  ],
                );
              },
            ),
          if (transforming && media.isNotEmpty)
            Wrap(
              spacing: AppSpace.s4,
              runSpacing: AppSpace.s4,
              children: [
                for (final token in _referenceTokens(l10n, media))
                  ActionChip(
                    label: Text(token),
                    onPressed: () {
                      final value = _promptController.value;
                      final selection = value.selection;
                      final start = selection.isValid ? selection.start : value.text.length;
                      final end = selection.isValid ? selection.end : value.text.length;
                      final text = value.text.replaceRange(start, end, token);
                      _promptController.value = TextEditingValue(
                        text: text,
                        selection: TextSelection.collapsed(offset: start + token.length),
                      );
                      appState.setVideoPromptDraft(text);
                    },
                  ),
              ],
            ),
          _fillable(
            fill: fill,
            child: ConstrainedBox(
              // A floor for the bottom sheet; under the desktop
              // [Expanded] the height is already tight.
              constraints: const BoxConstraints(minHeight: _kMinPromptEditorHeight),
              child: VideoEditorWell(
                child: MarkdownEditor(
                  controller: _promptController,
                  label: l10n.prompt,
                  isMarkdown: appState.isMarkdownWorkbench,
                  onMarkdownChanged: appState.setIsMarkdownWorkbench,
                  maxLines: 8,
                  hint:
                      operation == GenerationOperation.extendVideo &&
                          extendDirection == 'bidirectional'
                      ? l10n.videoBidirectionalHint
                      : l10n.promptHint,
                  // Silent draft path — typing here must not notify the whole app.
                  // See AppStateWorkbench.setVideoPromptDraft.
                  onChanged: appState.setVideoPromptDraft,
                  expand: fill,
                  probeAvailableHeight: !fill,
                  // The well is the frame; the editor draws its markdown
                  // row inside it over a hairline.
                  bordered: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [Expanded] when the column may stretch, the child untouched when it may
  /// not.
  static Widget _fillable({required bool fill, required Widget child}) =>
      fill ? Expanded(child: child) : child;
}
