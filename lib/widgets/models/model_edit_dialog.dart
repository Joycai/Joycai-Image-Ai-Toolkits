import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/design_tokens.dart';
import '../../core/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import '../../models/pricing_group.dart';
import '../../services/catalogue/builtin_model_specs.dart';
import '../../services/catalogue/context_window_scale.dart';
import '../../services/catalogue/model_id_uniqueness.dart';
import '../../services/catalogue/output_cap_scale.dart';
import '../../services/catalogue/route_switching.dart';
import '../../services/llm/channel_routes.dart';
import '../../services/llm/context_budget.dart';
import '../../services/llm/generation/generation_profiles.dart';
import '../../services/llm/llm_dispatcher.dart';
import '../../services/llm/llm_types.dart';
import '../../services/llm/model_routes.dart';
import '../../services/llm/protocols/anthropic_wire.dart'
    show anthropicDefaultMaxTokens, anthropicMinThinkingBudget;
import '../../services/llm/vendors/platforms.dart';
import '../../services/llm/vendors/vendors.dart';
import '../../state/app_state.dart';
import '../glass/app_glass.dart';
import '../ui/app_action_target.dart';
import '../ui/app_button.dart';
import '../ui/app_dialog.dart';
import '../ui/app_dropdown.dart';
import '../ui/app_field_size.dart';
import '../ui/app_labelled_field.dart';
import '../ui/app_section_label.dart';
import '../ui/app_segmented_control.dart';
import '../ui/model_tag_chip.dart' show ModelKindBadge, ModelKindPlate, modelKindIcon;
import '../ui/searchable_picker.dart';
import 'app_route_badge.dart';
import 'context_window_slider.dart';
import 'fee_group_summary.dart';
import 'model_edit/model_reasoning_section.dart';
import 'model_edit/model_token_draft.dart';
import 'model_edit/model_transport_section.dart';
import 'model_edit_controls.dart';
import 'model_picker_options.dart';
import 'model_protocol_section.dart';
import 'protocol_section_form.dart';
import 'route_labels.dart';
import 'wire_protocol_labels.dart';

part 'model_edit/model_edit_capabilities.dart';
part 'model_edit/model_edit_context.dart';
part 'model_edit/model_edit_identity.dart';
part 'model_edit/model_edit_layouts.dart';
part 'model_edit/model_edit_output_cap.dart';
part 'model_edit/model_edit_protocol.dart';
part 'model_edit/model_edit_routes.dart';

/// Edits a model, or adds one (design D1c).
///
/// Three forms from one state:
///
/// - **Edit, dialog** (`1a`): 840 wide, two columns — identity and billing on
///   the left, kind-driven request & behavior sections on the right (protocol /
///   routes, token budget, reasoning, multimodal & search behavior, and
///   collapsible transport compatibility) beneath a live header summary and a
///   3-way kind switcher. Folds to one column when the dialog is too narrow.
/// - **Edit, phone** (`1e`): a full-screen page under a glass bar with a
///   tinted-glass Save.
/// - **Add** (`1e` right): 520 wide, 3-way kind switcher, ID / name / channel
///   and (for chat models) the multimodal toggle — everything else stays on
///   Auto or its default until the model has run once.
class ModelEditDialog extends StatefulWidget {
  final AppLocalizations l10n;
  final AppState appState;
  final LLMModel? model;
  final int? preChannelId;

  const ModelEditDialog({
    super.key,
    required this.l10n,
    required this.appState,
    this.model,
    this.preChannelId,
  });

  @override
  State<ModelEditDialog> createState() => _ModelEditDialogState();
}

class _ModelEditDialogState extends State<ModelEditDialog> {
  late TextEditingController idCtrl;
  late TextEditingController nameCtrl;

  late final ModelTokenDraft _tokens;

  int? channelId;
  late String tag;
  int? feeGroupId;
  late bool supportsStream;
  late bool supportsStandard;
  late bool forceViewAllImages;
  String? reasoningEffort;
  late bool enableWebSearch;

  /// The Interactions server-side session switch — a per-route parameter,
  /// shown only on that wire and parked with the rest on a route switch.
  late bool serverSession;
  Map<String, String> _responsesSessionGrants = const {};

  /// Stored wire-protocol selection (`WireProtocol.id` string), null = auto.
  /// Kept verbatim while editing — a stale value is *shown* as stale but not
  /// touched until the user saves, at which point it is silently cleared
  /// (never mutate what the user hasn't opened).
  String? wireProtocol;
  String? generationProfile;

  /// The route a chat model rides (`llm_models.active_route`), null to
  /// follow the channel's primary, and the parameters parked under its other
  /// routes (`D1f · 4d`). Switched in the form; written on save.
  String? activeRoute;
  Map<RouteKind, RouteParams> _parked = const {};

  /// A route tapped in the strip that was never set up: its switch preview
  /// is open until confirmed or cancelled.
  RouteKind? _switchTarget;

  /// The selection each protocol surface had when the kind moved off it, for
  /// this opening of the dialog only. See [_selectKind].
  final Map<Surface, String?> _pinBySurface = {};

  /// Whether a field has been typed into, so an empty new form does not open
  /// covered in error strokes.
  bool _idTouched = false;

  /// Stable id of the built-in model preset the user explicitly applied in
  /// this opening of the dialog, if any.
  String? _appliedPresetId;

  /// Whether the fee group was picked by hand. Until it is, a new model's
  /// group follows its channel's default as the channel changes.
  bool _feeGroupTouched = false;

  /// Remembers whether a chat-surface model was marked multimodal while
  /// switching away to `image` or `video` and back.
  late bool _rememberedMultimodal;

  /// Low-frequency streaming/standard compatibility switches start collapsed.
  bool _transportExpanded = false;

  static const double _dialogWidth = 840;
  static const double _addDialogWidth = 520;
  static const double _columnGap = 24;
  static const double _sectionGap = 14;
  static const double _fieldGap = AppSpace.s10;
  static const double _phoneBarHeight = 56;

  /// The narrowest a column may be before the dialog folds to one. A layout
  /// form decision, measured against the width the dialog actually got.
  static const double _minColumnWidth = 320;

  /// [setState] for the builders in the parts. They are extensions on this
  /// class, and an extension may not call a protected member itself.
  void _rebuild(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    // A chat model whose route is gone opens on the primary with the
    // primary's own values, its chosen route's values parked under that
    // route (`RouteSwitching.recoverMissingRoute`) — never the gone route's
    // values shown, and then saved, as the primary's.
    final stored = widget.model;
    final storedChannel = stored == null
        ? null
        : widget.appState.allChannels.cast<LLMChannel?>().firstWhere(
            (c) => c?.id == stored.channelId,
            orElse: () => null,
          );
    final model = stored == null || storedChannel == null
        ? stored
        : RouteSwitching.recoverMissingRoute(stored, RoutedChannel.routesOf(storedChannel));
    idCtrl = TextEditingController(text: model?.modelId ?? '');
    nameCtrl = TextEditingController(text: model?.modelName ?? '');

    channelId =
        model?.channelId ??
        widget.preChannelId ??
        (widget.appState.allChannels.isNotEmpty ? widget.appState.allChannels.first.id : null);
    tag = model?.tag ?? 'chat';
    _rememberedMultimodal = tag == 'multimodal';
    // A new model starts in its channel's default group (`D1b · 1e`); an
    // existing one keeps what it has.
    feeGroupId = model == null ? widget.appState.defaultFeeGroupFor(channelId) : model.feeGroupId;
    supportsStream = model?.supportsStream ?? true;
    supportsStandard = model?.supportsStandard ?? true;
    forceViewAllImages = model?.forceViewAllImages ?? false;
    // Legacy rows carry only the boolean; show its effort equivalent so what
    // the chips display is what the request layer will actually do.
    reasoningEffort =
        model?.reasoningEffort ?? ((model?.enableThinking ?? false) ? 'medium' : null);
    enableWebSearch = model?.enableWebSearch ?? false;
    serverSession = model?.serverSession ?? false;
    _responsesSessionGrants = model?.responsesSessionGrants ?? const {};
    wireProtocol = model?.wireProtocol;
    generationProfile = widget.appState.generationProfileFor(model?.id);
    activeRoute = model?.activeRoute;
    _parked = model == null ? const {} : ModelRoutes.parked(model);

    _tokens = ModelTokenDraft(
      contextWindow: model?.contextWindow,
      outputCap: model?.maxOutputTokens,
      onNormalized: () => setState(() {}),
    );
  }

  @override
  void dispose() {
    idCtrl.dispose();
    nameCtrl.dispose();
    _tokens.dispose();
    super.dispose();
  }

  /// Whether the model belongs to the conversation family (`chat` or `multimodal`).
  bool get _isChatGroup => tag != 'image' && tag != 'video';

  /// Whether multimodal input (`tag == 'multimodal'`) is enabled.
  bool get _isMultimodal => tag == 'multimodal';

  /// Top-level kind shown in the 3-way segmented control (`chat`, `image`, `video`).
  String get _primaryKind => _isChatGroup ? 'chat' : tag;

  /// The model as it would be saved right now, for route/protocol queries.
  LLMModel get _draftModel => _buildModel(id: widget.model?.id);

  // Preview retains the row ID and raw pin. Persistence takes the ID separately
  // and clears stale pins and route state on non-routed models.
  LLMModel _buildModel({int? id, bool clearRoute = false}) {
    final modelId = idCtrl.text.trim();
    final name = nameCtrl.text.trim();
    return LLMModel(
      id: id,
      modelId: modelId,
      modelName: name.isEmpty ? modelId : name,
      tag: tag,
      supportsStream: supportsStream,
      supportsStandard: supportsStandard,
      channelId: channelId,
      feeGroupId: feeGroupId,
      contextWindow: _isChatGroup ? _tokens.storedContext : widget.model?.contextWindow,
      maxOutputTokens: _isChatGroup ? _tokens.storedOutputCap : null,
      forceViewAllImages: forceViewAllImages,
      enableThinking: reasoningEffort != null && reasoningEffort != 'off',
      reasoningEffort: reasoningEffort,
      enableWebSearch: enableWebSearch,
      serverSession: serverSession,
      responsesSessionGrants: _responsesSessionGrants,
      wireProtocol: clearRoute ? _activePin?.id : wireProtocol,
      activeRoute: clearRoute ? null : activeRoute,
      routeParams: clearRoute ? null : ModelRoutes.encodeParked(_parked),
    );
  }

  /// The ID is the only required field — a blank name saves as the ID.
  bool get _canSave =>
      channelId != null &&
      idCtrl.text.trim().isNotEmpty &&
      !_idTaken &&
      (!_isChatGroup || (_tokens.contextValid && _tokens.outputCapValid));

  /// The ID is already on the selected channel, under another model.
  bool get _idTaken => isModelIdTaken(
    widget.appState.allModels,
    channelId: channelId,
    modelId: idCtrl.text,
    exceptId: widget.model?.id,
  );

  @override
  Widget build(BuildContext context) {
    final phone = Responsive.isMobile(context);
    if (widget.model == null) return _buildAddDialog(context, phone: phone);
    return phone ? _buildPhonePage(context) : _buildEditDialog(context);
  }

  // --- The three forms ----------------------------------------------------

  /// The channel the form currently points at, or null when none is picked.
  LLMChannel? get _selectedChannel => widget.appState.allChannels.cast<LLMChannel?>().firstWhere(
    (c) => c?.id == channelId,
    orElse: () => null,
  );

  /// The pricing group currently picked, or null when none is picked.
  PricingGroup? get _selectedFeeGroup => widget.appState.allPricingGroups
      .cast<PricingGroup?>()
      .firstWhere((g) => g?.id == feeGroupId, orElse: () => null);

  /// The protocol family of the vendor serving the model — through its route
  /// for a chat model — or null when no channel is picked. Read-only Layer 2
  /// consumption.
  ProtocolFamily? get _channelFamily {
    final routed = _routed;
    return routed == null ? null : Vendors.byId(routed.channelType).family;
  }

  /// Host web search and extended thinking only exist on the ④ wire.
  bool get _isAnthropicChannel => _channelFamily == ProtocolFamily.anthropic;

  // --- Persistence ----------------------------------------------------------

  Future<void> _confirmDelete() async {
    final model = widget.model;
    if (model?.id == null) return;
    final l10n = widget.l10n;

    final confirmed = await AppDialog.show<bool>(
      context,
      icon: Icons.delete_outline,
      iconColor: Theme.of(context).colorScheme.error,
      title: l10n.deleteModelConfirmTitle,
      content: Text(l10n.deleteModelConfirmMessage(model!.modelName)),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context, false),
        ),
        AppButton(
          label: l10n.delete,
          variant: AppButtonVariant.destructive,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;

    await widget.appState.deleteModel(model.id!);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final routes = _routes;
    final routed = routes != null && _usesRoutes;
    final draft = _buildModel(clearRoute: !routed);
    final data = routed ? RouteSwitching.normalizedForSave(draft, routes) : draft;

    final int savedId;
    if (widget.model == null) {
      savedId = await widget.appState.addModel(data);
    } else {
      savedId = widget.model!.id!;
      await widget.appState.updateModel(savedId, data);
    }
    await widget.appState.setGenerationProfile(savedId, generationProfile);

    if (mounted) Navigator.pop(context);
  }
}
