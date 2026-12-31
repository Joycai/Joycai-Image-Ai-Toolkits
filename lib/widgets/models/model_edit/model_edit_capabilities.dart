part of '../model_edit_dialog.dart';

/// Behavior toggles, collapsible transport options and the reasoning ladder.
extension _CapabilitySections on _ModelEditDialogState {
  Widget _transportSection() => ModelTransportSection(
    l10n: widget.l10n,
    ignoredBy: _streamIgnoredBy,
    asyncPinned: _asyncImagePinned,
    supportsStream: supportsStream,
    supportsStandard: supportsStandard,
    expanded: _transportExpanded,
    onToggle: () => _rebuild(() => _transportExpanded = !_transportExpanded),
    onStreamChanged: (v) => _rebuild(() => supportsStream = v),
    onStandardChanged: (v) => _rebuild(() => supportsStandard = v),
  );

  Widget _reasoningSection() => ModelReasoningSection(
    l10n: widget.l10n,
    caption: _caption(widget.l10n.reasoningEffort, scope: _scope(route: true)),
    ladder: _reasoningLadder,
    reasoningEffort: reasoningEffort,
    onResponses: _onResponsesFace,
    onChanged: (v) => _rebuild(() => reasoningEffort = v),
  );

  // --- Behavior & Extensions ------------------------------------------------

  Widget _behaviorSection(BuildContext context) {
    final l10n = widget.l10n;
    final scheme = Theme.of(context).colorScheme;
    final showThinking = _isAnthropicChannel;
    final search = _webSearch;
    final showSearch = search != ServerWebSearch.unsupported || (_routeMode && _anyRouteSearches);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _caption(l10n.behaviorAndExtensions),
        const SizedBox(height: AppSpace.s6),
        ModelEditCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ModelEditToggleRow(
                title: l10n.supportsMultimodalInput,
                description: l10n.supportsMultimodalInputDesc,
                value: _isMultimodal,
                onChanged: _setMultimodal,
              ),
              AnimatedSize(
                duration: AppMotion.durationOf(context, AppMotion.reveal),
                curve: AppMotion.enter,
                alignment: Alignment.topCenter,
                child: !_isMultimodal
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpace.s4,
                          top: AppSpace.s10,
                        ),
                        child: Container(
                          padding: const EdgeInsetsDirectional.only(start: 10),
                          decoration: BoxDecoration(
                            border: BorderDirectional(
                              start: BorderSide(color: scheme.accentRule, width: 2),
                            ),
                          ),
                          child: ModelEditToggleRow(
                            title: l10n.forceViewAllImages,
                            description: l10n.forceViewAllImagesDesc,
                            value: forceViewAllImages,
                            onChanged: (v) => _rebuild(() => forceViewAllImages = v),
                          ),
                        ),
                      ),
              ),
              if (showThinking) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.s6),
                  child: Divider(height: 1),
                ),
                ModelEditToggleRow(
                  title: l10n.enableThinking,
                  description: l10n.enableThinkingDesc,
                  value: reasoningEffort != null && reasoningEffort != 'off',
                  dimmed: !_reasoningSupported,
                  onChanged: !_reasoningSupported
                      ? null
                      : (v) => _rebuild(
                          () => reasoningEffort = v
                              ? ((reasoningEffort != null && reasoningEffort != 'off')
                                    ? reasoningEffort
                                    : 'medium')
                              : null,
                        ),
                ),
              ],
              if (showSearch) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.s6),
                  child: Divider(height: 1),
                ),
                ModelEditToggleRow(
                  title: l10n.enableWebSearch,
                  // A traceless switch says so where it is turned on: the reply
                  // carries no sources, and nothing shows whether it searched.
                  description: search == ServerWebSearch.traceless
                      ? '${l10n.enableWebSearchDesc} ${l10n.enableWebSearchTracelessHint}'
                      : l10n.enableWebSearchDesc,
                  value: enableWebSearch,
                  onChanged: (v) => _rebuild(() => enableWebSearch = v),
                ),
                if (_routeMode) ...[const SizedBox(height: AppSpace.s6), _webSearchMatrix(context)],
              ],
              if (_onResponsesFace || _onInteractionsFace) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.s6),
                  child: Divider(height: 1),
                ),
                _sessionToggleRow(context),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// The server-side session switch — one row, two homes: the chat behavior
  /// card, and a card of its own for a media model on the Interactions image
  /// pin (the media column has no behavior card).
  Widget _sessionToggleRow(BuildContext context) {
    final l10n = widget.l10n;
    final onResponses = _onResponsesFace;
    final channel = _selectedChannel;
    final routed = onResponses ? _routed : null;
    final route = routed?.route.id;
    final currentGrant = channel == null ? null : routed?.responsesGrantFor(channel, _draftModel);
    return ModelEditToggleRow(
      title: l10n.serverSession,
      description: onResponses ? l10n.responsesServerSessionDesc : l10n.serverSessionDesc,
      value: onResponses
          ? currentGrant != null && _responsesSessionGrants[route] == currentGrant
          : serverSession,
      onChanged: (v) => _rebuild(() {
        if (onResponses) {
          if (route != null) {
            final grants = {..._responsesSessionGrants};
            if (v && currentGrant != null) {
              grants[route] = currentGrant;
            } else {
              grants.remove(route);
            }
            _responsesSessionGrants = grants;
          }
        } else {
          serverSession = v;
        }
      }),
    );
  }

  /// The media column's session card: the behavior section is chat-only, so
  /// an image model on the Interactions pin gets the switch on its own.
  Widget _sessionSwitchCard(BuildContext context) {
    final l10n = widget.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _caption(l10n.behaviorAndExtensions),
        const SizedBox(height: AppSpace.s6),
        ModelEditCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s6),
          child: _sessionToggleRow(context),
        ),
      ],
    );
  }

  /// Whether a reasoning level would reach the request: the channel's chat
  /// wire consumes it (the dispatcher's answer, not a copy), and the kind
  /// sends the model down that chat wire at all.
  bool get _reasoningSupported => _reasoningLadder.isNotEmpty;

  /// Whether the model's requests ride the Interactions wire — the
  /// dispatcher's resolution, not a copy of it.
  bool get _onInteractionsFace {
    final routed = _routed;
    if (routed == null) return false;
    return LLMDispatcher.usesGeminiInteractions(
      channelType: routed.channelType,
      modelId: idCtrl.text.trim(),
      tag: tag,
      wireProtocol: _dispatchPin,
    );
  }

  /// Whether the model's requests take the Responses face — the dispatcher's
  /// resolution, not a copy of it.
  bool get _onResponsesFace {
    final routed = _routed;
    if (routed == null) return false;
    return LLMDispatcher.resolvedChatFace(
          channelType: routed.channelType,
          modelId: idCtrl.text.trim(),
          tag: tag,
          wireProtocol: _dispatchPin,
        ) ==
        WireProtocol.openaiResponses;
  }

  /// The rungs that each send a different request on this channel for this
  /// id and kind: the dispatcher's answer, empty where none reaches the wire.
  List<ReasoningEffort?> get _reasoningLadder {
    final routed = _routed;
    if (routed == null) return const [];
    return LLMDispatcher.reasoningLadder(
      channelType: routed.channelType,
      modelId: idCtrl.text.trim(),
      tag: tag,
      // The face the model rides decides the spelling, and so the rungs: a
      // Bailian model on its ④ route has two, on ① three, never six.
      wireProtocol: _dispatchPin,
    );
  }
}
