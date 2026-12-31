import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/llm_channel.dart';
import '../../../services/catalogue/route_switching.dart';
import '../../../services/llm/channel_probe_service.dart';
import '../../../services/llm/channel_routes.dart';
import '../../../services/llm/channel_upload_config.dart';
import '../../../services/llm/llm_types.dart';
import '../../../services/llm/model_routes.dart';
import '../../../services/llm/vendors/google_service_account_key.dart';
import '../../../services/llm/vendors/platforms.dart';
import '../../../services/llm/vendors/vendors.dart';
import '../../../state/app_state.dart';
import '../../../widgets/models/channel_form_sections.dart';
import '../../../widgets/models/channel_preset_picker.dart';
import '../../../widgets/models/channel_provider_presets.dart';
import '../../../widgets/models/route_labels.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_snackbar.dart';
import 'channel_edit_fields.dart';
import 'channel_probe_result_card.dart';
import 'channel_route_table.dart';
import 'vertex_credential_panel.dart';

/// Edit-channel dialog (design `D1b 1e`): the wizard's fields laid flat in
/// four sections — provider preset, basic info, configuration, tag and
/// appearance beside billing — in a 760 panel, with Delete at the
/// footer's left and Cancel / Save at its right.
///
/// The preset card is a shortcut, not the way in: the fields below stay
/// visible and editable, so a channel pointed at an international host or a
/// corporate gateway is edited by changing the address, not by hunting for a
/// preset that happens to be "right".
///
/// On a phone the same sections stack in a full-screen page.
class ChannelEditDialog extends StatefulWidget {
  final AppLocalizations l10n;
  final AppState appState;
  final LLMChannel? channel;

  const ChannelEditDialog({super.key, required this.l10n, required this.appState, this.channel});

  @override
  State<ChannelEditDialog> createState() => _ChannelEditDialogState();
}

class _ChannelEditDialogState extends State<ChannelEditDialog> {
  late TextEditingController nameCtrl;
  late TextEditingController epCtrl;
  late TextEditingController keyCtrl;
  late TextEditingController tagCtrl;
  late TextEditingController uploadEndpointCtrl;
  late TextEditingController uploadKeyCtrl;
  bool _tokenPlan = false;

  late String type;
  late bool discovery;
  late int tagColor;

  /// The channel's default fee group (`D1b · 1e` 计费), or null for none.
  int? defaultFeeGroupId;

  bool _probing = false;
  ChannelProbeResult? _probe;

  /// The routes being edited (`D1f · 4c`), and the ones the dialog opened
  /// with — which the models following the primary are pinned against when
  /// the primary changes.
  late ChannelRoutes _routes;
  late ChannelRoutes _openedRoutes;
  late TextEditingController hostCtrl;
  RouteKind? _probingRoute;
  final Map<RouteKind, ChannelProbeResult> _routeProbes = {};

  /// Bumped when the routes are replaced wholesale (a new preset), so the
  /// table's path fields start over rather than keep the old channel's text.
  int _routesGeneration = 0;

  /// Which catalogue preset this channel matches, or null for a type no
  /// preset covers. Presentation only — [type] remains the stored truth.
  String? _presetId;

  @override
  void initState() {
    super.initState();
    final channel = widget.channel;
    nameCtrl = TextEditingController(text: channel?.displayName ?? '');
    epCtrl = TextEditingController(text: channel?.endpoint ?? '');
    keyCtrl = TextEditingController(text: channel?.apiKey ?? '');
    tagCtrl = TextEditingController(text: channel?.tag ?? '');

    type = channel?.type ?? Vendors.googleRest;
    // The preset a stored channel came from. Null is a real answer, not a
    // failure: a channel created by an older build can carry a type no preset
    // offers. The endpoint goes along because the type alone is ambiguous —
    // the official supplier and the "compatible host of your own" preset
    // store the same one, and only the address separates them.
    _presetId = presetForChannelType(type, endpoint: epCtrl.text)?.id;
    _routes = channel != null
        ? RoutedChannel.routesOf(channel)
        : ChannelRoutes.resolve(type, epCtrl.text, null);
    _openedRoutes = _routes;
    _vertexLocation = vertexLocationOf(_routes.primaryAddress) ?? 'global';
    final upload = _routes.uploadConfig;
    _tokenPlan = upload?.tokenPlan ?? ChannelUploadConfig.isTokenPlan(channel?.endpoint ?? '');
    uploadEndpointCtrl = TextEditingController(
      text: upload?.endpoint ?? 'https://dashscope.aliyuncs.com/api/v1',
    );
    uploadKeyCtrl = TextEditingController(text: upload?.apiKey ?? '');
    hostCtrl = TextEditingController(text: _routes.host);
    discovery = channel?.enableDiscovery ?? true;
    tagColor = channel?.tagColor ?? AppConstants.tagColors.first.toARGB32();
    // A dropdown can only show a value it lists: a stored group that no
    // longer exists reads as no default.
    final storedGroup = channel?.defaultFeeGroupId;
    defaultFeeGroupId = widget.appState.allPricingGroups.any((g) => g.id == storedGroup)
        ? storedGroup
        : null;
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    epCtrl.dispose();
    keyCtrl.dispose();
    tagCtrl.dispose();
    uploadEndpointCtrl.dispose();
    uploadKeyCtrl.dispose();
    hostCtrl.dispose();
    super.dispose();
  }

  ChannelProviderPreset? get _preset => _presetId == null
      ? null
      // Null, not a throw, for an id the catalogue no longer carries — which
      // is what the nullable type is for.
      : kChannelProviderPresets.cast<ChannelProviderPreset?>().firstWhere(
          (p) => p?.id == _presetId,
          orElse: () => null,
        );

  /// The endpoint the current preset would supply, or null when it has none
  /// (a relay, whose host is the user's own).
  String? get _presetEndpoint {
    final preset = _preset;
    if (preset == null) return null;
    return variantForChannelType(preset, type, endpoint: epCtrl.text)?.defaultEndpoint ??
        preset.defaultEndpoint;
  }

  /// True when this channel points somewhere other than its preset's default
  /// — an international host, a corporate gateway, a relay fronting the same
  /// API. Worth saying out loud, because changing preset would overwrite it.
  bool get _endpointDivergesFromPreset {
    final presetEndpoint = _presetEndpoint;
    return presetEndpoint != null && epCtrl.text.trim() != presetEndpoint;
  }

  /// Whether this channel's vendor can be saved without a key — the local
  /// runtimes, which have no auth to give.
  bool get _keyOptional => Vendors.byId(type).keyOptional;

  int get _modelCount => widget.appState.getModelsForChannel(widget.channel?.id).length;

  /// Whether the configuration shows the route table: the channel has more
  /// than one route, or its platform offers another. A single-route channel
  /// on a single-route platform keeps the one address field it always had
  /// (`4c` 单线路渠道).
  bool get _routeMode => _routes.entries.length > 1 || _routes.platform.routes.length > 1;

  void _setRoutes(ChannelRoutes routes) => setState(() {
    _routes = routes;
    // The flat columns are the primary route: keep the preset card's
    // "address modified" check reading the same thing the save writes.
    type = routes.primaryVendorId;
    epCtrl.text = routes.primaryAddress;
  });

  /// The region the channel's Vertex addresses name (`global` by default).
  String _vertexLocation = 'global';

  /// The imported service account, or null when the key is not one.
  GoogleServiceAccountKey? get _serviceAccountKey => GoogleServiceAccountKey.tryParse(keyCtrl.text);

  /// Re-addresses every Google Cloud route (and its host) at [projectId] in
  /// [_vertexLocation], then rebuilds the route table so its path fields show it.
  void _addressVertex(String projectId) {
    if (projectId.isEmpty) return;
    _setRoutes(_routes.withVertexProject(projectId, location: _vertexLocation, overwrite: true));
    setState(() {
      hostCtrl.text = _routes.host;
      _routesGeneration++;
      _routeProbes.clear();
    });
  }

  /// Tests one route with the form's key and that route's own vendor and
  /// address.
  Future<void> _probeRoute(RouteKind kind) async {
    final vendor = _routes.vendorOf(kind);
    final address = _routes.addressOf(kind);
    if (vendor == null || address == null) return;
    setState(() {
      _probingRoute = kind;
      _routeProbes.remove(kind);
    });
    final result = await ChannelProbeService().probe(
      LLMModelConfig(
        modelId: ChannelProbeService.probeModelId,
        channelType: vendor,
        endpoint: address,
        apiKey: keyCtrl.text.trim(),
        wireProtocol: kind.face.id,
        faceBases: _routes.faceBases,
      ),
    );
    if (!mounted) return;
    setState(() {
      _probingRoute = null;
      _routeProbes[kind] = result;
    });
  }

  /// Opens the same catalogue the add-channel wizard uses and applies what
  /// the user picks. One list, two dialogs.
  Future<void> _changePreset(AppLocalizations l10n) async {
    final picked = await showChannelPresetPicker(context, l10n: l10n);
    if (picked == null || !mounted) return;
    setState(() {
      _presetId = picked.preset.id;
      type = picked.variant?.channelType ?? picked.preset.channelType;
      final endpoint = picked.variant?.defaultEndpoint ?? picked.preset.defaultEndpoint;
      // Key, name and tag are the user's, not the preset's, and survive.
      if (endpoint != null) epCtrl.text = endpoint;
      _probe = null;
      // A new preset is a new channel as far as routes go: the routes the
      // add-channel wizard would create for it — every route its platform
      // offers, only the one picked for a custom host — nothing carried from
      // the old platform. Models on a route that is gone move to the new
      // primary when saved (RouteSwitching.afterChannelEdit).
      _routes = plannedChannelRoutes(picked.preset, type, epCtrl.text);
      hostCtrl.text = _routes.host;
      _routeProbes.clear();
      _routesGeneration++;
    });
  }

  Future<void> _save() async {
    final routeMode = _routeMode;
    if (_isDashscope && _tokenPlan) {
      final uri = Uri.tryParse(uploadEndpointCtrl.text.trim());
      if (uploadKeyCtrl.text.trim().isEmpty ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment ||
          ChannelUploadConfig.isTokenPlan(uploadEndpointCtrl.text.trim())) {
        AppSnackBar.warning(context, widget.l10n.channelUploadRequired);
        return;
      }
    }
    final upload = _isDashscope
        ? ChannelUploadConfig(
            tokenPlan: _tokenPlan,
            endpoint: uploadEndpointCtrl.text.trim(),
            apiKey: uploadKeyCtrl.text.trim(),
          )
        : null;
    final savedRoutes =
        (routeMode
                ? _routes
                : ChannelRoutes.resolve(type, epCtrl.text.trim(), widget.channel?.routes))
            .withUploadConfig(upload);
    final data = LLMChannel(
      displayName: nameCtrl.text.trim(),
      endpoint: routeMode ? _routes.primaryAddress : epCtrl.text.trim(),
      apiKey: keyCtrl.text.trim(),
      type: routeMode ? _routes.primaryVendorId : type,
      // The single-address form carries no document: the stored one is kept
      // and its write mark folds the edited address back in.
      routes: savedRoutes.encode(),
      enableDiscovery: discovery,
      tag: tagCtrl.text.trim(),
      tagColor: tagColor,
      defaultFeeGroupId: defaultFeeGroupId,
    );

    if (widget.channel == null) {
      await widget.appState.addChannel(data);
    } else {
      final id = widget.channel!.id!;
      await widget.appState.updateChannel(id, data);
      final (:pinned, :moved) = await _settleModels(id);
      if (mounted && (pinned > 0 || moved > 0)) {
        final l10n = widget.l10n;
        AppSnackBar.info(
          context,
          moved > 0
              ? l10n.routeMovedSnack(moved, routeLabel(l10n, _savedPrimary(id)))
              : l10n.routePinnedSnack(pinned, routeLabel(l10n, _openedRoutes.primary.kind)),
        );
      }
    }

    if (mounted) Navigator.pop(context);
  }

  /// The routes channel [id] was saved with, as stored — which is what its
  /// models will be resolved against, route table or single-address form.
  ChannelRoutes? _savedRoutes(int id) {
    final saved = widget.appState.allChannels.cast<LLMChannel?>().firstWhere(
      (c) => c?.id == id,
      orElse: () => null,
    );
    return saved == null ? null : RoutedChannel.routesOf(saved);
  }

  RouteKind _savedPrimary(int id) => (_savedRoutes(id) ?? _routes).primary.kind;

  /// Once the routes are stored, the models they affect are written: the
  /// followers of a primary that changed pinned to it, so none quietly moves
  /// to another wire carrying parameters set for the old one (standard 06
  /// §1); the riders of a route the edit removed moved onto the primary
  /// (`RouteSwitching.afterChannelEdit`).
  Future<({int pinned, int moved})> _settleModels(int id) async {
    final after = _savedRoutes(id);
    if (after == null) return (pinned: 0, moved: 0);
    final (:pinned, :moved) = RouteSwitching.afterChannelEdit(
      widget.appState.getModelsForChannel(id),
      _openedRoutes,
      after,
    );
    for (final m in [...pinned, ...moved]) {
      await widget.appState.updateModel(m.id!, m);
    }
    return (pinned: pinned.length, moved: moved.length);
  }

  /// Delete, confirmed first. Cancel holds focus so Enter never deletes.
  Future<void> _confirmDelete(AppLocalizations l10n) async {
    final channel = widget.channel;
    if (channel?.id == null) return;
    final colorScheme = Theme.of(context).colorScheme;

    final confirmed = await AppDialog.show<bool>(
      context,
      icon: Icons.delete_outline,
      iconColor: colorScheme.error,
      title: l10n.deleteChannel,
      subtitle: channel!.displayName,
      maxWidth: 440,
      content: Text(l10n.deleteChannelConfirm(channel.displayName)),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.text,
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
        ),
        AppButton(
          label: l10n.deleteChannel,
          variant: AppButtonVariant.destructive,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    await widget.appState.deleteChannel(channel.id!);
    if (mounted) Navigator.pop(context);
  }

  /// Probes with the *form's current values* — the whole point is testing
  /// what the user is about to save, not what is already stored.
  Future<void> _runProbe() async {
    setState(() {
      _probing = true;
      _probe = null;
    });
    final result = await ChannelProbeService().probe(
      LLMModelConfig(
        modelId: ChannelProbeService.probeModelId,
        channelType: type,
        endpoint: epCtrl.text.trim(),
        apiKey: keyCtrl.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() {
      _probing = false;
      _probe = result;
    });
  }

  // --- Build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    if (Responsive.isMobile(context)) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(l10n.editChannel),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: l10n.close,
            onPressed: () => Navigator.pop(context),
          ),
          actions: [AppButton(label: l10n.save, variant: AppButtonVariant.text, onPressed: _save)],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._buildSections(l10n, stacked: true),
              if (widget.channel?.id != null) ...[
                const SizedBox(height: AppSpace.s22),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: l10n.deleteChannel,
                    icon: Icons.delete_outline,
                    variant: AppButtonVariant.destructiveText,
                    onPressed: () => _confirmDelete(l10n),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return AppDialog(
      titleWidget: _buildHeader(l10n),
      maxWidth: 760,
      dividedHeading: true,
      contentPadding: EdgeInsets.zero,
      content: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.s22, AppSpace.s16, AppSpace.s22, AppSpace.s22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _buildSections(l10n, stacked: false),
        ),
      ),
      actionsOverride: Row(
        children: [
          if (widget.channel?.id != null)
            AppButton(
              label: l10n.deleteChannel,
              icon: Icons.delete_outline,
              variant: AppButtonVariant.destructiveText,
              onPressed: () => _confirmDelete(l10n),
            ),
          const Spacer(),
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSpace.s6),
          AppButton(label: l10n.save, onPressed: _save),
        ],
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    final tag = tagCtrl.text.trim();
    final name = nameCtrl.text.trim();
    return ChannelDialogHeader(
      leading: ChannelIdentityAvatar(
        label: tag.isNotEmpty ? tag : name,
        color: Color(tagColor),
        size: AppSize.touch,
        radius: AppRadius.control,
      ),
      title: l10n.editChannel,
      // Which channel is being edited, under the heading: its stored name and
      // how many models hang off it — what a delete would also take.
      subtitle: widget.channel == null
          ? null
          : '${widget.channel!.displayName} · ${l10n.countModels(_modelCount)}',
      monoSubtitle: true,
      onClose: () => Navigator.pop(context),
    );
  }

  List<Widget> _buildSections(AppLocalizations l10n, {required bool stacked}) {
    return [
      ChannelPresetSummary(
        l10n: l10n,
        currentPreset: _preset,
        type: type,
        endpoint: epCtrl.text,
        modified: _endpointDivergesFromPreset,
        onChange: () => _changePreset(l10n),
      ),
      const SizedBox(height: AppSpace.s16),
      ChannelBasicFields(
        l10n: l10n,
        stacked: stacked,
        nameCtrl: nameCtrl,
        tagCtrl: tagCtrl,
        onChanged: () => setState(() {}),
      ),
      const SizedBox(height: AppSpace.s16),
      _buildConfigSection(l10n, stacked: stacked),
      if (_isDashscope) ...[
        const SizedBox(height: AppSpace.s16),
        ChannelUploadFields(
          l10n: l10n,
          stacked: stacked,
          uploadEndpointCtrl: uploadEndpointCtrl,
          uploadKeyCtrl: uploadKeyCtrl,
          tokenPlan: _tokenPlan,
          onChanged: (value) => setState(() => _tokenPlan = value),
        ),
      ],
      const SizedBox(height: AppSpace.s16),
      ChannelAppearanceAndBilling(
        l10n: l10n,
        stacked: stacked,
        tagColor: tagColor,
        onColorChanged: (c) => setState(() => tagColor = c),
        defaultFeeGroupId: defaultFeeGroupId,
        groups: widget.appState.allPricingGroups,
        onGroupChanged: (v) => setState(() => defaultFeeGroupId = v),
      ),
    ];
  }

  // --- Configuration ---------------------------------------------------------

  bool get _isDashscope => _routes.platform.id == Platforms.dashscope;

  Widget _buildConfigSection(AppLocalizations l10n, {required bool stacked}) {
    if (_routeMode) return _buildRouteConfigSection(l10n, stacked: stacked);

    // Reads the vendor registry rather than re-listing channel-type strings:
    // the literals here silently stopped covering new types every time one
    // was added, and an unlisted type fell through to the Gemini hint.
    final String endpointHint = switch (Vendors.byId(type).family) {
      ProtocolFamily.gemini => l10n.googleV1BetaHint,
      ProtocolFamily.anthropic => l10n.anthropicV1Hint,
      ProtocolFamily.dashscope => l10n.dashscopeApiV1Hint,
      ProtocolFamily.openai || ProtocolFamily.midjourney => l10n.openaiV1Hint,
    };

    final protocolField = ChannelProtocolField(
      l10n: l10n,
      type: type,
      onChanged: (v) => setState(() {
        type = v;
        // Choosing a wire format by hand means this channel is no longer
        // the supplier the preset named, unless the address still says so.
        _presetId = presetForChannelType(type, endpoint: epCtrl.text)?.id;
        _probe = null;
      }),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.configuration),
        ChannelLabelledField(
          label: l10n.endpointUrl,
          // Only offered once the address actually differs from the preset's
          // — a restore on a field already holding the value is noise.
          trailing: _endpointDivergesFromPreset
              ? AppButton(
                  label: l10n.restorePresetEndpoint,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.compact,
                  onPressed: () => setState(() {
                    epCtrl.text = _presetEndpoint!;
                    _probe = null;
                  }),
                )
              : null,
          // The preset's own address when there is one — what Restore would
          // put back — and the family's path convention otherwise.
          helper: _presetEndpoint != null
              ? l10n.endpointPresetValue(_presetEndpoint!)
              : endpointHint,
          child: ChannelField(
            controller: epCtrl,
            mono: true,
            onChanged: (_) => setState(() => _probe = null),
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        if (VertexCredentialPanel.appliesTo(type)) ...[
          // Express key or service account: a credential choice, not a field.
          VertexCredentialPanel(
            keyController: keyCtrl,
            onChanged: () => setState(() => _probe = null),
            onServiceAccountImported: (key) => setState(() {
              if (key.projectId.isNotEmpty && epCtrl.text.contains('PROJECT_ID')) {
                epCtrl.text = epCtrl.text.replaceAll('PROJECT_ID', key.projectId);
              }
              if (key.projectId.isNotEmpty) {
                epCtrl.text = vertexEndpointFor(epCtrl.text, key.projectId, _vertexLocation);
              }
              _probe = null;
            }),
            location: _vertexLocation,
            onLocationChanged: (loc) => setState(() {
              _vertexLocation = loc;
              final key = _serviceAccountKey;
              if (key != null && key.projectId.isNotEmpty) {
                epCtrl.text = vertexEndpointFor(epCtrl.text, key.projectId, loc);
              }
              _probe = null;
            }),
            onTest: _runProbe,
            testing: _probing,
          ),
          const SizedBox(height: AppSpace.s10),
          ChannelLabelledField(label: l10n.protocolField, child: protocolField),
        ] else
          channelFieldPair(
            ChannelLabelledField(
              label: _keyOptional ? '${l10n.apiKey} · ${l10n.apiKeyOptional}' : l10n.apiKey,
              // Where the key goes, said where it is typed (S1): the database
              // keeps it in plain text, private to the user's account.
              helper: _keyOptional ? null : l10n.apiKeyStorageNotice,
              child: ChannelField(
                controller: keyCtrl,
                mono: true,
                obscurable: true,
                hint: _keyOptional ? l10n.apiKeyLocalPlaceholder : null,
                onChanged: (_) => setState(() => _probe = null),
              ),
            ),
            ChannelLabelledField(label: l10n.protocolField, child: protocolField),
            stacked: stacked,
          ),
        const SizedBox(height: AppSpace.s10),
        ChannelToggleCard(
          title: l10n.enableDiscovery,
          description: l10n.discoveryOffEffect,
          value: discovery,
          onChanged: (v) => setState(() => discovery = v),
        ),
        const SizedBox(height: AppSpace.s10),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.probeChannel,
            icon: Icons.network_check,
            variant: AppButtonVariant.secondary,
            accentLabel: true,
            loading: _probing,
            onPressed: _runProbe,
          ),
        ),
        if (_probe != null) ...[
          const SizedBox(height: AppSpace.s10),
          ChannelProbeResultCard(l10n: l10n, result: _probe!, onRetry: _probing ? null : _runProbe),
        ],
      ],
    );
  }

  /// `D1f · 4c`: host and key once, then the route table. The protocol
  /// dropdown and the single address give way to it — each route is a
  /// protocol at an address.
  Widget _buildRouteConfigSection(AppLocalizations l10n, {required bool stacked}) {
    final models = widget.appState.getModelsForChannel(widget.channel?.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.configuration),
        if (VertexCredentialPanel.appliesTo(type)) ...[
          ChannelLabelledField(
            label: l10n.routeHost,
            helper: l10n.routeHostHint,
            child: ChannelField(
              controller: hostCtrl,
              mono: true,
              onChanged: (v) => _setRoutes(_routes.withHost(v)),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          VertexCredentialPanel(
            keyController: keyCtrl,
            keyHelper: '${l10n.routeKeyShared} · ${l10n.apiKeyStorageNotice}',
            onChanged: () => setState(_routeProbes.clear),
            // The project id and region live in each route's path (and the
            // region in the host): an imported key addresses every Google
            // Cloud route at its project; the selector moves them together.
            onServiceAccountImported: (key) => _addressVertex(key.projectId),
            location: _vertexLocation,
            onLocationChanged: (loc) {
              _vertexLocation = loc;
              _addressVertex(_serviceAccountKey?.projectId ?? '');
            },
          ),
        ] else
          channelFieldPair(
            ChannelLabelledField(
              label: l10n.routeHost,
              helper: l10n.routeHostHint,
              child: ChannelField(
                controller: hostCtrl,
                mono: true,
                onChanged: (v) => _setRoutes(_routes.withHost(v)),
              ),
            ),
            ChannelLabelledField(
              label: _keyOptional ? '${l10n.apiKey} · ${l10n.apiKeyOptional}' : l10n.apiKey,
              helper: _keyOptional ? null : l10n.routeKeyShared,
              child: ChannelField(
                controller: keyCtrl,
                mono: true,
                obscurable: true,
                hint: _keyOptional ? l10n.apiKeyLocalPlaceholder : null,
                onChanged: (_) => setState(_routeProbes.clear),
              ),
            ),
            stacked: stacked,
          ),
        const SizedBox(height: AppSpace.s16),
        ChannelRouteTable(
          key: ValueKey(_routesGeneration),
          routes: _routes,
          onChanged: _setRoutes,
          stacked: stacked,
          // Counted against the routes the dialog opened with: a follower of
          // the primary is pinned to it on save, so it keeps riding that route.
          modelsOnRoute: (kind) => RouteSwitching.modelsOnRoute(models, _openedRoutes, kind),
          onProbe: _probeRoute,
          probing: _probingRoute,
          probes: _routeProbes,
        ),
        const SizedBox(height: AppSpace.s10),
        ChannelToggleCard(
          title: l10n.enableDiscovery,
          description: l10n.discoveryOffEffect,
          value: discovery,
          onChanged: (v) => setState(() => discovery = v),
        ),
      ],
    );
  }
}
