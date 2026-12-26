import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/constants.dart' show ModelTag;
import '../../models/image_processing.dart';
import 'generation/generation_profiles.dart';
import 'generation/generation_request.dart';
import 'generation/generation_schema.dart';
import 'generation/generation_validator.dart';
import 'google_service_account_auth.dart';
import 'gpt_image_timeout.dart';
import 'image_job.dart';
import 'llm_types.dart';
import 'model_capabilities.dart';
import 'model_descriptor.dart';
import 'model_family.dart';
import 'protocols/anthropic_chat_protocol.dart';
import 'protocols/anthropic_thinking.dart';
import 'protocols/anthropic_wire.dart';
import 'protocols/ark_images_protocol.dart';
import 'protocols/dashscope_chat_protocol.dart';
import 'protocols/dashscope_images_async_protocol.dart';
import 'protocols/dashscope_images_protocol.dart';
import 'protocols/dashscope_payload.dart' show dashscopeNativeBase;
import 'protocols/dashscope_video_protocol.dart';
import 'protocols/gemini_chat_protocol.dart';
import 'protocols/gemini_imagen_protocol.dart';
import 'protocols/gemini_interactions_payload.dart';
import 'protocols/gemini_interactions_protocol.dart';
import 'protocols/gemini_veo_protocol.dart';
import 'protocols/midjourney_protocol.dart';
import 'protocols/minimax_h3_base_video_protocol.dart';
import 'protocols/minimax_images_protocol.dart';
import 'protocols/minimax_payload.dart' show minimaxV2Base;
import 'protocols/minimax_video_protocol.dart';
import 'protocols/openai_chat_protocol.dart';
import 'protocols/openai_image_batch_protocol.dart';
import 'protocols/openai_images_protocol.dart';
import 'protocols/openai_responses_protocol.dart';
import 'protocols/openai_videos_protocol.dart';
import 'protocols/protocol.dart';
import 'protocols/xai_images_protocol.dart';
import 'protocols/xai_videos_protocol.dart';
import 'vendors/vendors.dart';

/// Composes the three layers into one request path:
///
/// 1. **Vendor** (layer 2) — resolved from the channel's stored type
///    ([LLMModelConfig.channelType]) via [Vendors.byId]. Supplies auth and
///    the protocol family.
/// 2. **Model** (layer 3) — resolved from the model id via
///    [ModelDescriptor.of]. Supplies capabilities and family classification.
/// 3. **Protocol** (layer 1) — chosen here, from vendor family + model
///    family, and handed a fully-resolved [LLMTarget].
///
/// Every routing rule that used to live as scattered `if`s inside the old
/// provider classes is written out below, once. Protocols themselves contain
/// no routing.
/// Options key: how much output the caller expects, for sizing the
/// non-streaming deadline **only**.
///
/// Deliberately not `maxTokens`. That one is sent on the wire, and raising it
/// to inform the deadline would change what the request asks for — on ① and
/// ③, which send no cap today, it would newly impose one and 400 against any
/// model whose ceiling is lower. This key changes no payload; it only stops
/// [LLMDispatcher.generateTimeout] guessing when the caller already knows.
const String expectedOutputTokensKey = 'expectedOutputTokens';

/// What [LLMDispatcher.startLongRunning] hands back: the upstream operation id
/// together with the wire surface that issued it.
///
/// Persist [origin] and [surfaceId] beside the operation id. The surface alone
/// cannot establish which service issued the id.
class LLMOperationTicket {
  final String name;
  final WireProtocol? surface;
  final String origin;

  /// Reference images the submit put in its body
  /// ([VideoSubmission.inputImages]); zero for the simulated path.
  final int inputImages;

  /// The stable string form ([WireProtocol.id]) for persistence.
  String? get surfaceId => surface?.id;

  final num? inputVideoSeconds;
  const LLMOperationTicket(
    this.name,
    this.surface, {
    required this.origin,
    this.inputImages = 0,
    this.inputVideoSeconds = 0,
  });
}

class LLMDispatcher {
  static bool supportsImageBatch({
    required String channelType,
    required String modelId,
    required String endpoint,
    String? tag,
    String? wireProtocol,
  }) {
    final schema = generationSchemaFor(
      channelType: channelType,
      modelId: modelId,
      tag: tag,
      wireProtocol: wireProtocol,
    );
    return Vendors.byId(channelType).supportsImageBatchAt(endpoint) &&
        ModelDescriptor.of(modelId).supportsImageBatch &&
        schema.protocol == WireProtocol.openaiImages;
  }

  LLMTarget imageBatchTarget(LLMModelConfig config) {
    final target = _faceTarget(resolveTarget(config), WireProtocol.openaiImages);
    if (!supportsImageBatch(
      channelType: config.channelType,
      modelId: config.modelId,
      endpoint: target.config.endpoint,
      tag: config.tag,
      wireProtocol: config.wireProtocol,
    )) {
      throw LLMApiException('This model and route do not support image Batch.');
    }
    return target;
  }

  Future<Map<String, dynamic>> imageBatchPayload(
    LLMModelConfig config,
    List<LLMMessage> messages,
    Map<String, dynamic> options,
  ) async => OpenAIImageBatchProtocol().payload(
    imageBatchTarget(config),
    messages,
    await _generationOptions(config, messages, options),
  );

  // Layer-1 protocol implementations (stateless).
  static final _openaiChat = OpenAIChatProtocol();
  static final _openaiResponses = OpenAIResponsesProtocol();
  static final _openaiImages = OpenAIImagesProtocol();
  static final _openaiVideos = OpenAIVideosProtocol();
  static final _xaiImages = XaiImagesProtocol();
  static final _dashscopeChat = DashScopeChatProtocol();
  static final _dashscopeImages = DashScopeImagesProtocol();
  static final _dashscopeImagesAsync = DashScopeImagesAsyncProtocol();
  static final _dashscopeVideo = DashScopeVideoProtocol();
  static final _minimaxImages = MiniMaxImagesProtocol();
  static final _arkImages = ArkImagesProtocol();
  static final _minimaxVideo = MiniMaxVideoProtocol();
  static final _minimaxH3BaseVideo = MiniMaxH3BaseVideoProtocol();
  static final _xaiVideos = XaiVideosProtocol();
  static final _geminiChat = GeminiChatProtocol();
  static final _geminiInteractions = GeminiInteractionsProtocol();
  static final _imagen = GeminiImagenProtocol();
  static final _veo = GeminiVeoProtocol();
  static final _midjourney = MidjourneyProtocol();
  static final _anthropicChat = AnthropicChatProtocol();

  static final _openaiDiscovery = OpenAIDiscoveryProtocol();
  static final _geminiDiscovery = GeminiDiscoveryProtocol();
  static final _midjourneyDiscovery = MidjourneyDiscoveryProtocol();
  static final _anthropicDiscovery = AnthropicDiscoveryProtocol();

  /// Resolve the (vendor, model) pair for a request.
  ///
  /// The descriptor is the model *as the resolved route serves it*. For the
  /// overwhelming majority of rows that is the model as its id classifies —
  /// [_servedBy] answers null whenever the route is the one the id alone
  /// takes — so every family branch below reads exactly what it read before
  /// the model's kind and protocol selection were consulted. Only a selection
  /// (or a kind) that moves the route re-describes the model, and the
  /// branches then follow it without a line of their own.
  LLMTarget resolveTarget(LLMModelConfig config) {
    final target = LLMTarget(
      config: config,
      vendor: Vendors.byId(config.channelType),
      model:
          descriptorFor(
            channelType: config.channelType,
            modelId: config.modelId,
            tag: config.tag,
            wireProtocol: config.wireProtocol,
          ).withCapabilities(
            generationSchemaFor(
              channelType: config.channelType,
              modelId: config.modelId,
              tag: config.tag,
              wireProtocol: config.wireProtocol,
              profile: config.generationProfile,
            ).capabilities,
          ),
    );
    if (_pinnedProtocol(target, Surface.imageGen) != WireProtocol.geminiImage) return target;
    // The image protocol uses the configured Gemini route, including custom
    // hosts/paths, with the native auth policy. Keep the original config's
    // channel identity so menu validation still sees the user's saved choice.
    final endpoint =
        config.faceBases[WireProtocol.geminiChat] ??
        (target.vendor.family == ProtocolFamily.gemini
            ? config.endpoint
            : geminiImageBase(config.endpoint));
    return LLMTarget(
      config: config.withEndpoint(endpoint),
      vendor: target.vendor.family == ProtocolFamily.gemini
          ? target.vendor
          : Vendors.byId(
              target.vendor.id == Vendors.newApiOpenAI ||
                      target.vendor.id == Vendors.newApiOpenAIResponses
                  ? Vendors.newApiGemini
                  : Vendors.googleRest,
            ),
      model: target.model,
    );
  }

  /// The layer-3 facts for a stored model as its channel serves it: the
  /// family, and the capability table the workbench must render.
  ///
  /// The one door for UI and state. `ModelDescriptor.of(modelId)` on a stored
  /// model answers for the id alone, which is wrong for exactly the models
  /// this exists for — a relay's `nano-banana-pro` pinned to the Images API
  /// has the Images API's parameters, not the empty table its id implies.
  static ModelDescriptor descriptorFor({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
  }) => ModelDescriptor.of(
    modelId,
    servedBy: _servedBy(channelType, modelId, tag: tag, stored: wireProtocol),
  );

  /// Resolve once; schema composition never owns a second routing table.
  static GenerationSchema generationSchemaFor({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
    String? profile,
  }) {
    final menu = protocolMenu(channelType, modelId, tag: tag);
    final protocol = _validPin(menu, wireProtocol) ?? menu.auto;
    var caps = descriptorFor(
      channelType: channelType,
      modelId: modelId,
      tag: tag,
      wireProtocol: wireProtocol,
    ).capabilities;
    // Native video protocol declarations replace the shared family contract,
    // including auto routes (which deliberately keep the id descriptor).
    if (protocol?.surface == Surface.videoJob && !caps.supportsVideoProtocol(protocol!)) {
      caps = ModelCapabilities.forProtocol(protocol);
    }
    try {
      caps = GenerationProfiles.resolve(profile, protocol) ?? caps;
    } on ArgumentError {
      return GenerationSchema(
        protocol: protocol,
        capabilities: caps,
        profileId: caps.profileId,
        configurationDiagnostics: const [GenerationDiagnostic('incompatibleProfile')],
      );
    }
    return GenerationSchema(protocol: protocol, capabilities: caps, profileId: caps.profileId);
  }

  Future<Map<String, dynamic>?> _generationOptions(
    LLMModelConfig config,
    List<LLMMessage> history,
    Map<String, dynamic>? options,
  ) async {
    final schema = generationSchemaFor(
      channelType: config.channelType,
      modelId: config.modelId,
      tag: config.tag,
      wireProtocol: config.wireProtocol,
      profile: config.generationProfile,
    );
    final GenerationRequest? request;
    try {
      request = GenerationRequest.fromTask(options ?? const {});
    } on FormatException catch (error) {
      throw LLMApiException(
        'Invalid queued generation request: ${error.message}. Nothing was sent.',
      );
    }
    if (request != null &&
        (!request.matches(model: config.modelId, vendor: config.channelType, schema: schema) ||
            request.modelRowId != null && request.modelRowId != config.id ||
            request.channelRowId != null && request.channelRowId != config.channelId)) {
      throw LLMApiException(
        'The model, protocol or generation profile changed after this task was queued. Nothing was sent.',
      );
    }
    return validateGeneration(
      schema,
      history,
      options == null ? null : generationTaskOptions(options),
    );
  }

  // ---------------------------------------------------------------------------
  // Protocol menus and the per-model selection (`llm_models.wire_protocol`)
  // ---------------------------------------------------------------------------
  //
  // Resolution order, all of it here:
  //
  //   surface   = the model's kind (`llm_models.tag`), else its id's family
  //   menu      = [protocolMenu] for that surface: options + auto
  //   effective = the stored selection when it is on the menu, else auto
  //   servedBy  = effective, unless it is the route the id alone takes
  //
  // "Auto" is today's route by construction — [_familyRoute] is the family
  // switch the generate / startLongRunning branches implement — so a row
  // whose kind agrees with its id and carries no selection resolves exactly
  // as it did before either column was read. Kinds are written by `inferTag`
  // at discovery, which reads the same two predicates as [_surfaceOfFamily],
  // so agreement is the default rather than a hope.

  /// The address a chat request on [face] is sent to from route base
  /// [base] — computed by the protocol's own spelling, never re-typed, so the
  /// channel editor's `POST …` line is the request (`D1f · 4c`). [modelId]
  /// fills Gemini's path; the preview passes a `{id}` placeholder. Streaming
  /// variants differ only in their suffix and are not previewed.
  static String chatRequestUrl(WireProtocol face, String base, {String modelId = '{id}'}) =>
      switch (face) {
        WireProtocol.openaiResponses => openaiResponsesUrl(base),
        WireProtocol.anthropicChat => anthropicMessagesUrl(base),
        WireProtocol.geminiChat => geminiGenerateUrl(trimBaseUrl(base), modelId),
        WireProtocol.geminiInteractions => geminiInteractionsUrl(base),
        WireProtocol.dashscopeChat => dashscopeChatUrl(base, false),
        WireProtocol.midjourney => midjourneyImagineUrl(base),
        _ => openaiChatUrl(base),
      };

  /// The surface a model's requests belong to: the kind the user declared,
  /// or — for callers without a model row — the one its id classifies into.
  static Surface surfaceForModel(String modelId, {String? tag}) =>
      _surfaceOfTag(tag) ?? _surfaceOfFamily(ModelDescriptor.of(modelId).family);

  static Surface? _surfaceOfTag(String? tag) {
    if (tag == null || tag.isEmpty) return null;
    return switch (ModelTag.fromString(tag)) {
      ModelTag.image => Surface.imageGen,
      ModelTag.video => Surface.videoJob,
      ModelTag.chat || ModelTag.multimodal || ModelTag.refiner => Surface.chat,
    };
  }

  static Surface _surfaceOfFamily(ModelFamily family) {
    if (ModelFamilyClassifier.isVideo(family)) return Surface.videoJob;
    if (ModelFamilyClassifier.isImageGeneration(family)) {
      return Surface.imageGen;
    }
    return Surface.chat;
  }

  /// The protocol menu for this (channel, model, kind): what the model editor
  /// offers and what "auto" resolves to. The single source for the editor's
  /// selector, the model card's stale chip, and routing below.
  ///
  /// * **Chat** — the vendor's chat menu, unchanged.
  /// * **Image / video** — the vendor's declared native surfaces, plus its
  ///   family's generic ones where the vendor serves them
  ///   ([VendorProfile.offersFamilyMediaSurfaces]), plus auto if neither list
  ///   names it. A declared image menu is no longer intersected with the id's
  ///   family: that intersection decides *auto* (a `qwen-image` on a MiniMax
  ///   channel still routes through chat), but a user who pins MiniMax's
  ///   image surface for it has made a statement the id cannot overrule.
  /// * **Midjourney** — [ProtocolMenu.fixed].
  ///
  /// A kind the id does not corroborate — a relay's `nano-banana-pro` tagged
  /// image — resolves as an *unrecognized* model of that kind: auto is then
  /// the channel's default for the kind, never a route the id's own family
  /// would pick.
  static ProtocolMenu protocolMenu(String channelType, String modelId, {String? tag}) {
    final vendor = Vendors.byId(channelType);
    final model = ModelDescriptor.of(modelId);
    final idSurface = _surfaceOfFamily(model.family);
    final surface = _surfaceOfTag(tag) ?? idSurface;
    final recognized = surface == idSurface;
    final family = recognized ? model.family : ModelFamily.other;

    if (surface == Surface.chat) {
      final options = vendor.menuFor(Surface.chat);
      return ProtocolMenu(
        surface: surface,
        options: options,
        auto: options.first,
        recognized: recognized,
      );
    }
    if (vendor.family == ProtocolFamily.midjourney) {
      return ProtocolMenu.fixed(surface);
    }

    final options = <WireProtocol>{
      if (surface == Surface.imageGen)
        ..._declaredImageMenu(vendor, family, model.capabilities)
      else if (vendor.videoProtocol != null)
        vendor.videoProtocol!,
      // Generic video only where the vendor declares none: a declared video
      // surface *replaces* the family default (xAI serves no Sora-shaped
      // `/videos`), exactly as startLongRunning treats it.
      if (vendor.offersFamilyMediaSurfaces &&
          (surface == Surface.imageGen || vendor.videoProtocol == null))
        ..._familyMediaSurfaces(vendor.family, surface, family),
    }.toList();
    // Video alone falls back to the menu. An image model always has chat to
    // ride, so its auto is never null; a video model the family rules do not
    // recognize used to be refused outright, and the menu's first entry is
    // the channel's own answer for "a video model". An empty menu means the
    // channel has no video surface at all.
    final auto =
        _familyRoute(vendor, surface, family, model.capabilities) ??
        (surface == Surface.videoJob ? options.firstOrNull : null);
    if (auto != null && !options.contains(auto)) options.add(auto);
    return ProtocolMenu(
      surface: surface,
      options: List.unmodifiable(options),
      auto: auto,
      recognized: recognized,
    );
  }

  /// The vendor's declared image menu, less the async task for a DashScope
  /// model known not to have one (`qwen-image*` documents only the
  /// synchronous route). An id that does not classify as DashScope's keeps
  /// both: nothing is known about it either way.
  static List<WireProtocol> _declaredImageMenu(
    VendorProfile vendor,
    ModelFamily family,
    ModelCapabilities caps,
  ) {
    final dropAsync =
        _imageProtocolsFor(family).contains(WireProtocol.dashscopeImagesAsync) &&
        !caps.supportsAsyncImageTask;
    return [
      for (final p in vendor.imageMenu)
        if (!(dropAsync && p == WireProtocol.dashscopeImagesAsync)) p,
    ];
  }

  /// The vendor-native image face serving [family] by default, or null when
  /// the vendor declares none that serves it.
  static WireProtocol? _nativeImageFace(
    VendorProfile vendor,
    ModelFamily family,
    ModelCapabilities caps,
  ) {
    final serving = _imageProtocolsFor(family);
    return _declaredImageMenu(vendor, family, caps).where(serving.contains).firstOrNull;
  }

  /// A protocol family's generic media surfaces — the ones a relay or a
  /// generic host of that family can be expected to serve. Images through
  /// chat is listed last: it is the fallback, not the headline.
  ///
  /// A Seedream id leads with Ark's body on the ① family: it lives at the
  /// Images API's own path (`{base}/images/generations`), so a relay that
  /// passes the body through serves it there — the one vendor-native image
  /// face whose path means something on a relay host.
  static List<WireProtocol> _familyMediaSurfaces(
    ProtocolFamily family,
    Surface surface,
    ModelFamily modelFamily,
  ) {
    final image = surface == Surface.imageGen;
    switch (family) {
      case ProtocolFamily.openai:
        if (!image) return const [WireProtocol.openaiVideos];
        return [
          if (modelFamily == ModelFamily.seedreamImage) WireProtocol.arkImages,
          WireProtocol.openaiImages,
          if (modelFamily == ModelFamily.geminiImage || modelFamily == ModelFamily.other)
            WireProtocol.geminiImage,
          WireProtocol.chatImage,
        ];
      case ProtocolFamily.gemini:
        return image
            ? const [WireProtocol.geminiImagen, WireProtocol.geminiImage, WireProtocol.chatImage]
            : const [WireProtocol.geminiVeo];
      case ProtocolFamily.anthropic:
      case ProtocolFamily.dashscope:
      case ProtocolFamily.midjourney:
        return const [];
    }
  }

  /// The route the family rules take for [family] on [surface] — what the
  /// generate / startLongRunning branches below do with no selection in play.
  /// Null where those branches refuse (a video model a family has no surface
  /// for) or where the route is not a nameable protocol (Midjourney).
  ///
  /// Written as a mirror of the branches, not derived from them, and pinned
  /// by the routing tests: auto must be today's route, or every model without
  /// a selection silently moves.
  static WireProtocol? _familyRoute(
    VendorProfile vendor,
    Surface surface,
    ModelFamily family,
    ModelCapabilities caps,
  ) {
    switch (surface) {
      case Surface.chat:
        return vendor.menuFor(Surface.chat).first;
      case Surface.imageGen:
        switch (vendor.family) {
          case ProtocolFamily.midjourney:
            return null;
          case ProtocolFamily.gemini:
            return family == ModelFamily.geminiImagen
                ? WireProtocol.geminiImagen
                : WireProtocol.chatImage;
          case ProtocolFamily.openai:
            if (family == ModelFamily.openaiImage) {
              return WireProtocol.openaiImages;
            }
            final native = _nativeImageFace(vendor, family, caps);
            if (native != null) return native;
            if (family == ModelFamily.xaiImage) {
              return vendor.imageMenu.contains(WireProtocol.xaiImages)
                  ? WireProtocol.xaiImages
                  : WireProtocol.openaiImages;
            }
            // Seedream off Ark: the same body at the relay's Images path.
            if (family == ModelFamily.seedreamImage) {
              return WireProtocol.arkImages;
            }
            return WireProtocol.chatImage;
          case ProtocolFamily.anthropic:
          case ProtocolFamily.dashscope:
            return _nativeImageFace(vendor, family, caps) ?? WireProtocol.chatImage;
        }
      case Surface.videoJob:
        switch (vendor.family) {
          case ProtocolFamily.midjourney:
            return null;
          case ProtocolFamily.gemini:
            return WireProtocol.geminiVeo;
          case ProtocolFamily.openai:
            return family == ModelFamily.openaiVideo
                ? (vendor.videoProtocol ?? WireProtocol.openaiVideos)
                : null;
          case ProtocolFamily.dashscope:
            return family == ModelFamily.openaiVideo &&
                    vendor.videoProtocol == WireProtocol.dashscopeVideo
                ? WireProtocol.dashscopeVideo
                : null;
          case ProtocolFamily.anthropic:
            return family == ModelFamily.openaiVideo ? vendor.videoProtocol : null;
        }
    }
  }

  /// The protocol to describe the model by ([ModelDescriptor.of]'s
  /// `servedBy`), or null when the route is the one the id alone takes.
  ///
  /// Comparing against the id's own route rather than against "no selection"
  /// is what keeps a pin that names today's route inert: choosing "images
  /// through chat" for a relay's `qwen-image`, which rides chat already, must
  /// not strip the DashScope parameter table it has always shown.
  static WireProtocol? _servedBy(
    String channelType,
    String modelId, {
    String? tag,
    String? stored,
  }) {
    final menu = protocolMenu(channelType, modelId, tag: tag);
    final effective = _validPin(menu, stored) ?? menu.auto;
    if (effective == null) return null;
    final model = ModelDescriptor.of(modelId);
    final byId = _familyRoute(
      Vendors.byId(channelType),
      _surfaceOfFamily(model.family),
      model.family,
      model.capabilities,
    );
    return effective == byId ? null : effective;
  }

  /// [stored] when it names one of [menu]'s options, else null.
  static WireProtocol? _validPin(ProtocolMenu menu, String? stored) {
    final pinned = WireProtocol.tryParse(stored);
    return pinned != null && menu.options.contains(pinned) ? pinned : null;
  }

  /// The native image protocols that can serve [family] — the intersection
  /// term that keeps a vendor's image menu from claiming another vendor's
  /// model.
  ///
  /// Empty for every family with no native image surface of its own
  /// (`gpt-image-*`, nanoBanana, Midjourney): those ride a fixed route the
  /// menus never describe.
  static List<WireProtocol> _imageProtocolsFor(ModelFamily family) {
    switch (family) {
      case ModelFamily.dashscopeImage:
        return const [WireProtocol.dashscopeImagesSync, WireProtocol.dashscopeImagesAsync];
      case ModelFamily.minimaxImage:
        return const [WireProtocol.minimaxImages];
      case ModelFamily.seedreamImage:
        return const [WireProtocol.arkImages];
      default:
        return const [];
    }
  }

  /// Whether this target's model is an image family the *resolved vendor*
  /// actually serves natively — the guard every image-routing branch below
  /// shares.
  ///
  /// A relay listing `qwen-image` or `image-01` declares no such menu and so
  /// keeps falling through to chat, which is where those relays really serve
  /// them (they answer with images in the chat response). Routing on the
  /// model family alone would break channels that work today.
  bool _hasNativeImageRoute(LLMTarget target) =>
      target.vendor.imageMenu.any((p) => _imageProtocolsFor(target.model.family).contains(p));

  /// What "auto" resolves to for this (channel, model, kind). Null when the
  /// channel has no route for the surface, and for a fixed route.
  static WireProtocol? autoProtocolFor(String channelType, String modelId, {String? tag}) =>
      protocolMenu(channelType, modelId, tag: tag).auto;

  /// Whether a stored selection is stale: non-empty but not on the current
  /// menu — an unknown id, the channel having changed suppliers, or the
  /// model's kind having changed so that the selection names another
  /// surface. Stale values are silently ignored by routing and surfaced, not
  /// blocked, by the UI.
  static bool isStaleProtocolSelection(
    String channelType,
    String modelId,
    String? stored, {
    String? tag,
  }) {
    if (stored == null || stored.isEmpty) return false;
    return _validPin(protocolMenu(channelType, modelId, tag: tag), stored) == null;
  }

  /// The model's explicit, still-valid protocol selection for [surface], or
  /// null for auto. Invalid values (unknown, another surface, off the menu)
  /// degrade to auto here — routing never fails on a stale preference.
  WireProtocol? _pinnedProtocol(LLMTarget target, Surface surface) {
    final menu = protocolMenu(
      target.config.channelType,
      target.config.modelId,
      tag: target.config.tag,
    );
    if (menu.surface != surface) return null;
    return _validPin(menu, target.config.wireProtocol);
  }

  /// [target] with its endpoint rewritten for [protocol]: the channel's own
  /// route for that face when it has one (`LLMModelConfig.faceBases` — a path
  /// the user set is honored), else the vendor's derivation from the stored
  /// endpoint for a generic protocol on an alternate face
  /// (`VendorProfile.protocolBases`). Identity for everything else.
  LLMTarget _faceTarget(LLMTarget target, WireProtocol protocol) {
    final base = protocolBase(
      protocol,
      target.config.endpoint,
      target.config.faceBases,
      target.vendor,
    );
    if (base == target.config.endpoint) return target;
    return LLMTarget(
      config: target.config.withEndpoint(base),
      vendor: target.vendor,
      model: target.model,
    );
  }

  /// The exact base used by an explicit or automatically selected wire.
  static String protocolBase(
    WireProtocol protocol,
    String endpoint,
    Map<WireProtocol, String> faceBases,
    VendorProfile vendor,
  ) => faceBases[protocol] ?? vendor.protocolBases[protocol]?.call(endpoint) ?? endpoint;

  /// The chat wire serving this target: the model's pinned choice, else the
  /// vendor's chat default (its menu's first entry).
  ///
  /// Only the multi-face families ask — ③ and ④ vendors have a single-entry
  /// menu, so the answer is their family default and the branch never runs.
  WireProtocol _chatFace(LLMTarget target) =>
      resolvedChatFace(
        channelType: target.config.channelType,
        modelId: target.config.modelId,
        tag: target.config.tag,
        wireProtocol: target.config.wireProtocol,
      ) ??
      target.vendor.menuFor(Surface.chat).first;

  bool _usesGeminiInteractions(LLMTarget target) => usesGeminiInteractions(
    channelType: target.config.channelType,
    modelId: target.config.modelId,
    tag: target.config.tag,
    wireProtocol: target.config.wireProtocol,
  );

  LLMTarget _interactionsFaceTarget(LLMTarget target) =>
      _faceTarget(target, WireProtocol.geminiInteractions);

  LLMTarget _interactionsTarget(LLMTarget target) {
    final routed = _interactionsFaceTarget(target);
    if (target.vendor.id == Vendors.googleCloudVertex) {
      final path = Uri.tryParse(routed.config.endpoint)?.path ?? '';
      if (!RegExp(r'^/v1(?:beta1)?/projects/[^/]+/locations/(global|us|eu)/?$').hasMatch(path)) {
        throw LLMApiException(
          'Gemini Interactions requires a Vertex project endpoint in global, us, or eu '
          '(/v1beta1/projects/{project}/locations/{location}).',
        );
      }
    }
    return routed;
  }

  /// The implementation behind a chat wire. Every value that can reach here
  /// is one a multi-face vendor declared on its chat menu.
  ///
  /// Exhaustive on purpose. It used to end in `_ => _openaiChat`: a chat
  /// face with no arm of its own — ③ on a vendor's menu, or a new wire
  /// added to the enum — went out as a ① body to a host that speaks
  /// something else, and the 400 (or the silently misread reply) said
  /// nothing about routing. A new [WireProtocol] now has to be placed here.
  ChatProtocol _chatProtocolFor(WireProtocol face) => switch (face) {
    WireProtocol.openaiChat => _openaiChat,
    // Same base and auth as ①, so no `protocolBases` entry: the stored
    // endpoint is already the Responses base.
    WireProtocol.openaiResponses => _openaiResponses,
    WireProtocol.anthropicChat => _anthropicChat,
    WireProtocol.geminiChat => _geminiChat,
    WireProtocol.geminiInteractions => _geminiInteractions,
    WireProtocol.dashscopeChat => _dashscopeChat,
    WireProtocol.midjourney ||
    WireProtocol.openaiImages ||
    WireProtocol.chatImage ||
    WireProtocol.xaiImages ||
    WireProtocol.geminiImagen ||
    WireProtocol.geminiImage ||
    WireProtocol.geminiInteractionsImage ||
    WireProtocol.dashscopeImagesSync ||
    WireProtocol.dashscopeImagesAsync ||
    WireProtocol.minimaxImages ||
    WireProtocol.arkImages ||
    WireProtocol.openaiVideos ||
    WireProtocol.xaiVideos ||
    WireProtocol.geminiVeo ||
    WireProtocol.dashscopeVideo ||
    WireProtocol.minimaxVideo ||
    WireProtocol.minimaxH3BaseVideo => throw StateError(
      '${face.id} is not a chat wire; a vendor chat menu declared it.',
    ),
  };

  /// The chat face a request for this (channel, model, kind, pin) takes —
  /// the pin when it is still on the menu, else auto; null when the model's
  /// kind does not go down chat. The same resolution [reasoningLadder] and
  /// routing use, for UI that must say something about the face itself (the
  /// editor's Responses reasoning hint).
  static WireProtocol? resolvedChatFace({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
  }) {
    final menu = protocolMenu(channelType, modelId, tag: tag);
    if (menu.surface != Surface.chat) return null;
    return _validPin(menu, wireProtocol) ?? menu.auto;
  }

  /// Whether a request for this (channel, model, kind, pin) rides the
  /// Interactions wire — the chat route, or the image-protocol pin. The same
  /// resolution [_usesGeminiInteractions] applies at send time, for UI that
  /// must say something about the wire itself (such as the editor's
  /// server-side session switch).
  static bool usesGeminiInteractions({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
  }) {
    final menu = protocolMenu(channelType, modelId, tag: tag);
    final pinned = _validPin(menu, wireProtocol);
    if (menu.surface == Surface.chat) {
      return (pinned ?? menu.auto) == WireProtocol.geminiInteractions;
    }
    return pinned == WireProtocol.geminiInteractionsImage;
  }

  /// Prompt-driven image processing needs a native route with both reference
  /// images and alpha PNG output. Do not infer this from the editable profile
  /// alone or from an OpenAI-compatible relay's claimed model ID.
  bool canProcessImage(LLMModelConfig config) {
    if (!ModelFamilyClassifier.isNanoBanana3(config.modelId)) return false;
    if (config.tag != ModelTag.image.value || config.apiKey.trim().isEmpty) return false;
    if (!_isImageProcessingVendor(config.channelType)) return false;
    final target = resolveTarget(config);
    final profile = target.model.capabilities.profileId;
    // Invalid saved overrides fall back to the built-in capabilities for
    // display, but the generation schema still rejects them on send.
    if (profile != 'geminiImageV3' ||
        (config.generationProfile != null && config.generationProfile != profile)) {
      return false;
    }
    final interactions = _usesGeminiInteractions(target);
    final endpoint = _imageProcessingEndpoint(target, interactions: interactions);
    return _isImageProcessingEndpoint(
      endpoint,
      vertex: config.channelType == Vendors.googleCloudVertex,
      interactions: interactions,
    );
  }

  static bool _isImageProcessingVendor(String channelType) =>
      channelType == Vendors.googleRest ||
      channelType == Vendors.officialGoogle ||
      channelType == Vendors.googleCloudVertex;

  String _imageProcessingEndpoint(LLMTarget target, {required bool interactions}) =>
      (interactions ? _interactionsFaceTarget(target) : target).config.endpoint;

  static bool _isImageProcessingEndpoint(
    String endpoint, {
    required bool vertex,
    required bool interactions,
  }) {
    final uri = Uri.tryParse(endpoint);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty) {
      return false;
    }
    if (vertex) {
      return uri.host == 'aiplatform.googleapis.com' &&
          _isGlobalVertexImageProcessingPath(uri.path, interactions: interactions);
    }
    return uri.host == 'generativelanguage.googleapis.com' &&
        RegExp(r'^/v1beta/?$').hasMatch(uri.path);
  }

  // NB3 processing requires global even though ordinary Interactions also
  // accepts the Vertex us and eu multi-regions.
  static bool _isGlobalVertexImageProcessingPath(String path, {required bool interactions}) {
    final pattern = interactions
        ? r'^/v1(?:beta1)?/projects/[^/]+/locations/global/?$'
        : r'^/v1(?:beta1)?/projects/[^/]+/locations/global/publishers/google/?$';
    return RegExp(pattern).hasMatch(path);
  }

  Set<ImageProcessingMode> imageProcessingModes(LLMModelConfig config) => canProcessImage(config)
      ? const {
          ImageProcessingMode.cutout,
          ImageProcessingMode.segment,
          ImageProcessingMode.layers,
          ImageProcessingMode.characterParts,
        }
      : const {};

  /// The address actually used by the workspace, including a selected face.
  String imageProcessingRouteDigest(LLMModelConfig config) {
    final target = resolveTarget(config);
    final address = _imageProcessingEndpoint(target, interactions: _usesGeminiInteractions(target));
    return sha256.convert(utf8.encode(address)).toString();
  }

  void validateImageProcessingRoute(
    LLMModelConfig config, {
    GenerationRequest? intent,
    String? routeDigest,
  }) {
    final schema = generationSchemaFor(
      channelType: config.channelType,
      modelId: config.modelId,
      tag: config.tag,
      wireProtocol: config.wireProtocol,
      profile: config.generationProfile,
    );
    if (!canProcessImage(config) ||
        schema.configurationDiagnostics.isNotEmpty ||
        routeDigest != null && routeDigest != imageProcessingRouteDigest(config) ||
        intent != null &&
            (intent.modelRowId != config.id ||
                intent.channelRowId != config.channelId ||
                !intent.matches(
                  model: config.modelId,
                  vendor: config.channelType,
                  schema: schema,
                ))) {
      throw LLMApiException(
        'The selected route changed or no longer supports image processing.',
        statusCode: 409,
      );
    }
  }

  /// The native image protocol serving this target — the model's pinned
  /// choice, else what auto resolves to (the vendor's first entry serving
  /// that model's family).
  ///
  /// Only ever called behind [_hasNativeImageRoute], so the fallback is
  /// unreachable in practice; it stays because "no native route" and "the
  /// wrong native route" must not be the same bug.
  ImageGenProtocol _nativeImageProtocol(LLMTarget target) {
    final pinned = _pinnedProtocol(target, Surface.imageGen);
    final face =
        pinned ??
        protocolMenu(target.config.channelType, target.config.modelId, tag: target.config.tag).auto;
    switch (face) {
      case WireProtocol.dashscopeImagesAsync:
        return _dashscopeImagesAsync;
      case WireProtocol.minimaxImages:
        return _minimaxImages;
      case WireProtocol.arkImages:
        return _arkImages;
      default:
        return _dashscopeImages;
    }
  }

  /// Whether [discoverModels] actually reaches the network for this channel —
  /// i.e. whether its outcome says anything about connectivity. Midjourney's
  /// discovery returns a built-in catalog without a request, so a probe that
  /// trusted it would report success against any URL.
  bool discoveryUsesNetwork(LLMModelConfig config) =>
      resolveTarget(config).vendor.family != ProtocolFamily.midjourney;

  /// Assumed floor on how fast a model emits output tokens, for sizing the
  /// non-streaming deadline.
  ///
  /// Deliberately pessimistic. Waiting out a slow endpoint costs patience;
  /// giving up early throws away a generation that has already been billed
  /// and cannot be un-run.
  static const int _assumedOutputTokensPerSecond = 25;

  /// Allowance for everything in a non-streaming request that is not
  /// generation: upload, queueing at a relay, and prefill of a full context
  /// window.
  static const Duration _nonGenerationAllowance = Duration(seconds: 60);

  /// Ceiling, so a misconfigured output cap cannot produce an hour-long wait.
  static const Duration _maxChatDeadline = Duration(minutes: 10);

  /// Gemini 4's synchronous floor and ceiling. Google's model pages say the
  /// thinking pass "can take several minutes … set HTTP client timeouts to at
  /// least 15 minutes", so the floor is raised to 15 min for these models on
  /// either wire ([ModelDescriptor.isGemini4] is a model property). The
  /// output-cap scaling still applies above it, up to a generous ceiling.
  static const Duration _gemini4Deadline = Duration(minutes: 15);
  static const Duration _gemini4MaxDeadline = Duration(minutes: 20);

  /// How long a synchronous [generate] may run before the caller times it
  /// out.
  ///
  /// **Scales with the output cap**, because on this path nothing arrives
  /// until the last token: the deadline has to outlive the entire
  /// generation, and "how long is the entire generation" is a function of
  /// how much output was asked for. The flat 120 s this used to return was
  /// unreachable for any answer worth having — a Prompt Assistant
  /// `submit_prompt` runs 6–7 K tokens, which no endpoint finishes in two
  /// minutes, so *every* delivery timed out while the model was still
  /// writing it (docs/plans/2026-08-assistant-timeout.md).
  ///
  /// The floor stays at the historical 120 s so short calls are unaffected.
  ///
  /// The streaming path normally does not use this at all — its guard is per
  /// chunk, and progress resets it — which is why this mostly mattered for
  /// `useStream: false`, and why teaching a protocol to stream tool calls is
  /// the real fix rather than a bigger number here. The exception is a route
  /// [streamIsSingleShot] answers `true` for, where "streaming" is this very
  /// call re-emitted afterwards: there the first-chunk guard borrows this
  /// deadline, because there is nothing else for it to measure.
  ///
  /// Midjourney is the outlier that predates all of it: its generate()
  /// *contains* the whole submit → poll → download cycle (up to 10 minutes,
  /// see [MidjourneyProtocol]), so any guard sized for a chat completion
  /// would fail every non-streaming Midjourney call.
  Duration generateTimeout(LLMModelConfig config, {Map<String, dynamic>? options}) =>
      _generateTimeout(resolveTarget(config), options);

  Duration _generateTimeout(LLMTarget target, Map<String, dynamic>? options) {
    if (target.vendor.family == ProtocolFamily.midjourney) {
      return const Duration(minutes: 11);
    }
    if (_keepsLateImageResults(target)) return GptImageTimeout.fromOptions(options);
    if (_responsesImageTool(target, options)) return GptImageTimeout.fromOptions(options);
    // Routes whose single request runs the generation to completion upstream
    // (DashScope's synchronous image surface). Declared per model in layer 3
    // rather than derived from the family, because the same family also
    // serves chat models that must keep the short guard.
    //
    // Kept separate from the Midjourney rule above rather than folded into
    // it: Midjourney's exemption belongs to the *protocol* — its generate()
    // contains the poll loop whatever model id the channel names — and
    // routing it through a model capability would quietly drop the exemption
    // for a Midjourney channel whose model id classifies as something else.
    if (target.model.capabilities.longRunning) {
      // The async-task alternate runs submit + the whole poll loop inside one
      // generateImage() call, so this guard must outlive the loop's own
      // 9-minute overall deadline — otherwise the outer timeout fires first
      // and reports "timed out" for a task that is still (billed and)
      // running.
      if (_pinnedProtocol(target, Surface.imageGen) == WireProtocol.dashscopeImagesAsync) {
        return const Duration(minutes: 10);
      }
      // A group is still one synchronous request that returns once every
      // image exists — Seedream's `maxImages` ceiling, or 5.0 pro's layer
      // decomposition (base + up to 16 layers). One 1K image measured 43 s,
      // so the single-image guard is widened per image the request may
      // draw.
      final images = _requestedImageCount(options);
      if (images > 1) {
        final scaled =
            const Duration(minutes: 5) + Duration(seconds: _perExtraImage.inSeconds * (images - 1));
        return scaled > _maxGroupDeadline ? _maxGroupDeadline : scaled;
      }
      return const Duration(minutes: 5);
    }

    final deadline =
        _nonGenerationAllowance +
        Duration(seconds: _outputCap(target, options) ~/ _assumedOutputTokensPerSecond);
    if (target.model.isGemini4) {
      if (deadline < _gemini4Deadline) return _gemini4Deadline;
      if (deadline > _gemini4MaxDeadline) return _gemini4MaxDeadline;
      return deadline;
    }
    if (deadline < const Duration(seconds: 120)) return const Duration(seconds: 120);
    if (deadline > _maxChatDeadline) return _maxChatDeadline;
    return deadline;
  }

  /// Deadline added per image beyond the first in a group request.
  static const Duration _perExtraImage = Duration(seconds: 40);

  /// Ceiling for a group request's deadline.
  static const Duration _maxGroupDeadline = Duration(minutes: 15);

  /// How many images one single-shot request may produce, read off the
  /// workbench options: the group ceiling (`maxImages`), or 17 for a layer
  /// decomposition (a base and up to 16 layers — docs/api/volcengine-ark.md
  /// §6). The keys only exist on tables that declare them, so every other
  /// model answers 1.
  static int _requestedImageCount(Map<String, dynamic>? options) {
    if (options?['imageTask'] == 'layers') return 17;
    return int.tryParse('${options?['maxImages'] ?? ''}') ?? 1;
  }

  /// How much output to size the deadline against, best source first.
  ///
  /// 1. **`maxTokens`**, then the model's stored cap — the cap the request
  ///    will actually carry (the same ranking as `outputCapFor`). A fact, so
  ///    nothing beats it.
  /// 2. **[expectedOutputTokensKey]** — what the caller expects to *receive*.
  ///    Reaches no payload; it exists because ① and ③ send no cap at all, so
  ///    the alternative is a guess, and an agent that knows it is asking for
  ///    a 6-7 K-token document knows better than the guess does.
  /// 3. **A family default.** ④ has no server-side default and the adapter
  ///    substitutes [anthropicDefaultMaxTokens], so that number is a fact
  ///    about the request being sent. ① and ③ leave the field off and let the
  ///    host decide, which is not knowable here — 4096 stands in, low enough
  ///    that the floor usually wins and short calls keep the old behaviour.
  int _outputCap(LLMTarget target, Map<String, dynamic>? options) {
    final requested = outputCapFor(target, options);
    if (requested != null) return requested;

    final expected = options?[expectedOutputTokensKey];
    if (expected is num && expected >= 1) return expected.toInt();

    return target.vendor.family == ProtocolFamily.anthropic ? anthropicDefaultMaxTokens : 4096;
  }

  // ---------------------------------------------------------------------------
  // Synchronous generation
  // ---------------------------------------------------------------------------

  Future<LLMResponse> generate(
    LLMModelConfig config,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    if (options?[ImageJob.resumeKey] case final ImageJob job) {
      return _dashscopeImagesAsync.resume(
        resolveTarget(config),
        job,
        options: options,
        logger: logger,
      );
    }
    options = await _generationOptions(config, history, options);
    final target = resolveTarget(config);
    history = _historyForTarget(target, history);
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        return _midjourney.generate(
          target,
          history,
          options: options,
          tools: tools,
          logger: logger,
        );

      case ProtocolFamily.anthropic:
        // ④ itself has no image surface — but a ④ *vendor* may. MiniMax
        // serves `/v1/image_generation` on the same host and key as its
        // `/anthropic/v1` chat, so the check is the vendor's declaration
        // rather than the family, exactly as on ① below.
        if (_hasNativeImageRoute(target)) {
          return _nativeImageProtocol(target)
              .generateImage(target, history, options: options, logger: logger);
        }
        // Through [_chatGenerate] rather than straight at the protocol, so a
        // ④ vendor whose chat face sits at a derived path gets its endpoint
        // rewritten like every other family's. Identical routing for every ④
        // vendor that declares no `protocolBases` — the menu of a ④ vendor
        // has one entry, so the resolved face is always [_anthropicChat].
        return _chatGenerate(target, history, options: options, tools: tools, logger: logger);

      case ProtocolFamily.gemini:
        // Imagen uses the dedicated `:predict` surface, not `:generateContent`.
        if (target.model.family == ModelFamily.geminiImagen) {
          return _imagen.generateImage(target, history, options: options, logger: logger);
        }
        // The Interactions API — pinned as the chat face or as the image face
        // — rides its own protocol at the interactions route address. The
        // classic generateContent face below keeps its byte-identical call.
        if (_usesGeminiInteractions(target)) {
          return _geminiInteractions.generate(
            _interactionsTarget(target),
            history,
            options: options,
            tools: tools,
            logger: logger,
          );
        }
        return _geminiChat.generate(
          target,
          history,
          options: options,
          tools: tools,
          logger: logger,
        );

      case ProtocolFamily.openai:
        // Native OpenAI image models use the dedicated Images API, not chat.
        if (target.model.family == ModelFamily.openaiImage) {
          return _openaiImages.generateImage(target, history, options: options, logger: logger);
        }
        // The vendor-native image surfaces — DashScope's and MiniMax's — on
        // a vendor that declares the matching one. Everywhere else (a relay
        // that lists `qwen-image` or `image-01`) the model keeps falling
        // through to chat below, which is where those relays actually serve
        // it: they answer with images in the chat response, and most expose
        // no image endpoint for it at all. Routing on the strength of the
        // model family alone would break channels that work today. Which
        // protocol, when a vendor offers more than one, is the model's pinned
        // selection — see [_nativeImageProtocol].
        if (_hasNativeImageRoute(target)) {
          return _nativeImageProtocol(target)
              .generateImage(target, history, options: options, logger: logger);
        }

        // Grok Imagine image models: xAI's JSON Images API on native
        // channels; OpenAI-style Images API when served through a relay.
        if (target.model.family == ModelFamily.xaiImage) {
          final protocol = target.vendor.imageMenu.contains(WireProtocol.xaiImages)
              ? _xaiImages
              : _openaiImages;
          return protocol.generateImage(target, history, options: options, logger: logger);
        }

        // Seedream on a relay (Ark itself is the native route above): Ark's
        // body at the relay's Images path, the same place its
        // `/images/generations` lives. A pin to chat or to the Images API
        // re-describes the model into that route's family, so it never
        // reaches here.
        if (target.model.family == ModelFamily.seedreamImage) {
          return _arkImages.generateImage(target, history, options: options, logger: logger);
        }

        // The chat surface itself can be multi-face (DashScope's
        // ④-compatible `/apps/anthropic/v1/messages` and its own
        // `/api/v1/services/aigc/*` beside its ①). The pinned selection
        // decides; the vendor's protocolBases rewrite the endpoint so a
        // generic protocol serving an alternate face stays vendor-blind.
        return _chatGenerate(target, history, options: options, tools: tools, logger: logger);

      case ProtocolFamily.dashscope:
        // Native-first DashScope. The image menu is the same one its
        // compatible sibling declares, so an image model takes the same
        // native route by the same pinned selection; everything else is
        // chat, on whichever of the three faces the model pinned.
        if (_hasNativeImageRoute(target)) {
          return _nativeImageProtocol(target)
              .generateImage(target, history, options: options, logger: logger);
        }
        return _chatGenerate(target, history, options: options, tools: tools, logger: logger);
    }
  }

  /// Run one chat request on the face this target resolves to.
  Future<LLMResponse> _chatGenerate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) {
    final face = _chatFace(target);
    return _chatProtocolFor(
      face,
    ).generate(_faceTarget(target, face), history, options: options, tools: tools, logger: logger);
  }

  // ---------------------------------------------------------------------------
  // Streaming generation
  // ---------------------------------------------------------------------------

  /// Whether this route's streaming surface declares client tools, i.e.
  /// whether a tool-bearing request may stream instead of falling back to
  /// [generate].
  ///
  /// The routing question `LLMService` asks before choosing a path, kept here
  /// with every other routing branch rather than derived from the protocol
  /// object at the call site. Written per family rather than as a lookup so
  /// that a family losing or gaining the ability is a visible one-line change
  /// here, not a silent behaviour flip somewhere else. Every chat family
  /// answers `true` today; the branch stays because the answer is a property
  /// of the resolved route, and a new family arrives at `false`.
  bool streamSupportsTools(LLMModelConfig config) {
    final target = resolveTarget(config);
    switch (target.vendor.family) {
      case ProtocolFamily.anthropic:
        // An image model on a ④ vendor has no tools and no streaming surface
        // of its own; the chat route is the only one this question is about.
        return _hasNativeImageRoute(target) ? false : _anthropicChat.streamingDeclaresTools;
      case ProtocolFamily.gemini:
        // Imagen and Veo have no tools and no streaming surface of their own;
        // the chat route is the only one this question can be about.
        if (target.model.family == ModelFamily.geminiImagen) return false;
        if (_usesGeminiInteractions(target)) {
          return _geminiInteractions.streamingDeclaresTools;
        }
        return _geminiChat.streamingDeclaresTools;
      case ProtocolFamily.openai:
      case ProtocolFamily.dashscope:
        // Asked of the resolved face rather than of the family, so a face
        // gaining or losing the ability needs no change here. All four chat
        // wires answer true today — each has its own tool-call accumulator
        // — while an image model routed off chat entirely has no tools to
        // declare.
        if (_hasNativeImageRoute(target) || target.model.family == ModelFamily.seedreamImage) {
          return false;
        }
        return _chatProtocolFor(_chatFace(target)).streamingDeclaresTools;
      case ProtocolFamily.midjourney:
        return false;
    }
  }

  /// Whether a family's chat wire consumes [LLMModelConfig.reasoningEffort].
  ///
  /// The model editor shows the reasoning-intensity control only where
  /// turning the knob changes the request — a knob whose only effect is
  /// nothing is worse than no knob. The answer lives here, with every other
  /// capability query the UI consults (`streamSupportsTools`,
  /// `protocolMenu`), because a copy of it in the editor is a silent
  /// failure the day a family gains the ability: C2 read
  /// `effectiveReasoningEffort` to drive `enable_thinking` from the day it
  /// shipped, while the editor's own two-family gate kept the control hidden
  /// on every dashscope-native channel — thinking could never be turned off
  /// there, with nothing anywhere reporting why.
  ///
  /// Asked of the resolved chat **face**, not of the vendor's family: a
  /// multi-face vendor's model can ride a wire its family does not name, and
  /// the wire is what spells (or ignores) the setting.
  static bool chatConsumesReasoningEffort(WireProtocol face) {
    switch (face) {
      case WireProtocol.openaiChat: // reasoning_effort / thinking / enable_thinking
      case WireProtocol.openaiResponses: // reasoning.{effort, summary}
      case WireProtocol.anthropicChat: // thinking + output_config.effort
      case WireProtocol.dashscopeChat: // parameters.enable_thinking
      case WireProtocol.geminiChat: // generationConfig.thinkingConfig
      case WireProtocol.geminiInteractions: // generation_config.thinking_level
        return true;
      default: // Midjourney, and every non-chat surface
        return false;
    }
  }

  /// The reasoning rungs that each send a different request for [modelId] on
  /// a [channelType] channel, in the order the editor offers them. `null` is
  /// Default: send nothing. Empty when no rung reaches the wire at all — the
  /// wire ignores reasoning, or the model's kind does not go down chat.
  ///
  /// A rung that sends exactly what its neighbour sends is a knob whose only
  /// effect is nothing, so each wire offers only the rungs it tells apart:
  ///
  /// The wire is the chat face the request will take ([wireProtocol] when it
  /// is a valid pin, else auto), not the vendor's family — see the body.
  ///
  /// * ① sends every rung as its own `reasoning_effort` value. DeepSeek's off
  ///   travels as the `thinking` object instead, but it is still its own
  ///   request. A face declaring the `enable_thinking` switch (Bailian's ①)
  ///   is Default, an explicit Off, and on.
  /// * ③ sends `thinkingConfig`: Default, Off, Low, Medium, High (Max is
  ///   High); nothing for a model that takes no thinkingConfig.
  /// * ④'s current spelling withholds `thinking` for Off exactly as it does
  ///   for Default, so there is no Off; the intensity rides in
  ///   `output_config.effort`.
  /// * ④'s budget spelling (Claude 4.5 and earlier, Bailian's ④ face) and
  ///   MiniMax's bare adaptive object carry no intensity: thinking is on or
  ///   it is not. Default and one "on" rung, stored as Medium.
  /// * DashScope native sends `enable_thinking`: Default, an explicit Off
  ///   (Qwen 3 thinks unless told), and on.
  static List<ReasoningEffort?> reasoningLadder({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
  }) {
    // The chat face the request will actually take — the model's pin when it
    // is still on the menu, else auto — resolved exactly as [_chatFace] does
    // for routing. Switching on the vendor's family instead answered for the
    // wrong wire whenever a multi-face channel pinned another face: a
    // compatible-mode Bailian channel pinned to ④ offered ①'s six rungs to a
    // budget spelling that has two, and a native channel pinned to ① offered
    // the native switch for a wire that spells it differently.
    final face = resolvedChatFace(
      channelType: channelType,
      modelId: modelId,
      tag: tag,
      wireProtocol: wireProtocol,
    );
    if (face == null || !chatConsumesReasoningEffort(face)) return const [];
    final vendor = Vendors.byId(channelType);
    switch (face) {
      case WireProtocol.openaiChat:
        // A declared switch sends a boolean in place of reasoning_effort, so
        // its intensities are one request.
        return switch (vendor.thinkingFor(face)) {
          ThinkingDialect.openaiEnableThinking || ThinkingDialect.openaiAdaptiveObject => const [
            null,
            ReasoningEffort.off,
            ReasoningEffort.medium,
          ],
          _ => const [
            null,
            ReasoningEffort.off,
            ReasoningEffort.low,
            ReasoningEffort.medium,
            ReasoningEffort.high,
            ReasoningEffort.max,
          ],
        };
      case WireProtocol.openaiResponses:
        // `reasoning.effort` per rung, off as `none` (reasoning 03 §7.1).
        // Not trimmed per model: Grok 4.5/4.6 reject `none` and GPT-5.4
        // rejects `max` with a 400 naming the value — the editor says so
        // rather than guessing the ceiling from an id a relay may rename.
        return const [
          null,
          ReasoningEffort.off,
          ReasoningEffort.low,
          ReasoningEffort.medium,
          ReasoningEffort.high,
          ReasoningEffort.max,
        ];
      case WireProtocol.dashscopeChat:
        return const [null, ReasoningEffort.off, ReasoningEffort.medium];
      case WireProtocol.anthropicChat:
        final dialect = declaredAnthropicThinkingDialect(
          vendor.thinkingFor(face),
          legacyModel: ModelDescriptor.of(modelId).usesLegacyAnthropicThinking,
        );
        return switch (dialect) {
          ThinkingDialect.anthropicAdaptive => const [
            null,
            ReasoningEffort.low,
            ReasoningEffort.medium,
            ReasoningEffort.high,
            ReasoningEffort.max,
          ],
          ThinkingDialect.anthropicBudget ||
          ThinkingDialect.adaptive => const [null, ReasoningEffort.medium],
          ThinkingDialect.none ||
          ThinkingDialect.openaiThinkingObject ||
          ThinkingDialect.openaiEnableThinking ||
          ThinkingDialect.openaiAdaptiveObject => const [],
        };
      case WireProtocol.geminiChat:
      case WireProtocol.geminiInteractions:
        // thinkingConfig: Max and High both send the top of the scale, so
        // Max is not a rung of its own. A model that takes no thinkingConfig
        // (a pre-2.5 Gemini) has none — the field would be an error there.
        // Gemini 4 (levelNoMinimal / levelXhigh) never sends MINIMAL, so Off
        // is not a rung: it would only restate Low. XHIGH is a rung of its
        // own where the model takes it (levelXhigh), so Max appears there.
        return switch (ModelDescriptor.of(modelId).geminiThinking) {
          GeminiThinkingGeneration.none => const [],
          GeminiThinkingGeneration.level || GeminiThinkingGeneration.budget => const [
            null,
            ReasoningEffort.off,
            ReasoningEffort.low,
            ReasoningEffort.medium,
            ReasoningEffort.high,
          ],
          GeminiThinkingGeneration.levelNoMinimal => const [
            null,
            ReasoningEffort.low,
            ReasoningEffort.medium,
            ReasoningEffort.high,
          ],
          GeminiThinkingGeneration.levelXhigh => const [
            null,
            ReasoningEffort.low,
            ReasoningEffort.medium,
            ReasoningEffort.high,
            ReasoningEffort.max,
          ],
        };
      default:
        return const [];
    }
  }

  /// Whether this (channel, model, kind, pinned face) can switch on the
  /// host's own web search, and whether the reply then shows what it read.
  ///
  /// The editor's single question, answered from the chat face routing
  /// resolves — the same resolution [reasoningLadder] uses — so the switch is
  /// shown exactly where a request would carry it, instead of the editor
  /// guessing from the channel's family (which hid it on every Bailian
  /// channel, and would have shown it on Bailian's ④ face, where nothing is
  /// declared).
  ///
  /// * ④ ([WireProtocol.anthropicChat]) on a ④ vendor: the protocol declares
  ///   the `web_search` server tool, whose sources come back.
  /// * ① and DashScope native on a vendor that lists the face in
  ///   [VendorProfile.serverWebSearchFaces]: the traceless `enable_search`.
  /// * Everything else: unsupported.
  static ServerWebSearch serverWebSearch({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
  }) {
    final face = resolvedChatFace(
      channelType: channelType,
      modelId: modelId,
      tag: tag,
      wireProtocol: wireProtocol,
    );
    if (face == null) return ServerWebSearch.unsupported;
    return Vendors.byId(channelType).webSearchOn(face);
  }

  Stream<LLMResponseChunk> generateStream(
    LLMModelConfig config,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async* {
    options = await _generationOptions(config, history, options);
    final target = resolveTarget(config);
    history = _historyForTarget(target, history);
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        yield* _midjourney.generateStream(target, history, options: options, logger: logger);
        return;

      case ProtocolFamily.anthropic:
        // A ④ vendor's native image surface has no streaming form — run the
        // single-shot call and emit its result as chunks.
        if (_streamIsSingleShot(target)) {
          logger?.call(
            'Image model does not support streaming; using the vendor image surface.',
            level: 'DEBUG',
          );
          final response = await generate(config, history, options: options, logger: logger);
          yield* _asChunks(response);
          return;
        }
        final anthropicFace = _chatFace(target);
        yield* _chatProtocolFor(anthropicFace).generateStream(
          _faceTarget(target, anthropicFace),
          history,
          options: options,
          tools: tools,
          logger: logger,
        );
        return;

      case ProtocolFamily.gemini:
        // Imagen has no streaming surface — run the single-shot predict call
        // and emit its result as chunks.
        if (_streamIsSingleShot(target)) {
          final response = await _imagen.generateImage(
            target,
            history,
            options: options,
            logger: logger,
          );
          yield* _asChunks(response);
          return;
        }
        // Interactions streams on its own surface, chat face or image face.
        if (_usesGeminiInteractions(target)) {
          yield* _geminiInteractions.generateStream(
            _interactionsTarget(target),
            history,
            options: options,
            tools: tools,
            logger: logger,
          );
          return;
        }
        yield* _geminiChat.generateStream(
          target,
          history,
          options: options,
          tools: tools,
          logger: logger,
        );
        return;

      case ProtocolFamily.openai:
        if (_openAIImageStreamIsLive(target)) {
          yield* _openaiImages.generateImageStream(
            target,
            history,
            options: options,
            logger: logger,
          );
          return;
        }
        // Ark's image surface streams for the versions that declare it: one
        // event per finished image (docs/api/volcengine-ark.md §5).
        if (_imageStreamIsLive(target)) {
          yield* _arkImages.generateImageStream(target, history, options: options, logger: logger);
          return;
        }
        // Remaining image routes use their single-shot adapter — fall back to a
        // call and surface the result as chunks.
        if (_streamIsSingleShot(target)) {
          logger?.call('Image model does not support streaming; using Images API.', level: 'DEBUG');
          final response = await generate(config, history, options: options, logger: logger);
          yield* _asChunks(response);
          return;
        }
        final face = _chatFace(target);
        yield* _chatProtocolFor(face).generateStream(
          _faceTarget(target, face),
          history,
          options: options,
          tools: tools,
          logger: logger,
        );
        return;

      case ProtocolFamily.dashscope:
        // Same two rules as the ① branch: the native image surface has no
        // streaming form, so its single-shot result is surfaced as chunks;
        // everything else streams on the resolved chat face.
        if (_streamIsSingleShot(target)) {
          logger?.call(
            'Image model does not support streaming; using the DashScope image surface.',
            level: 'DEBUG',
          );
          final response = await generate(config, history, options: options, logger: logger);
          yield* _asChunks(response);
          return;
        }
        final dashscopeFace = _chatFace(target);
        yield* _chatProtocolFor(dashscopeFace).generateStream(
          _faceTarget(target, dashscopeFace),
          history,
          options: options,
          tools: tools,
          logger: logger,
        );
        return;
    }
  }

  /// Whether [generateStream] on this route is really a single-shot call
  /// re-emitted as chunks, rather than a live stream.
  ///
  /// Image surfaces without a live streaming route run their whole generation
  /// runs inside one awaited `generate()` and the first chunk appears only
  /// once it is finished. Public because the guard wrapped around the stream
  /// has to know: an idle gap sized for "is this connection still alive"
  /// measures nothing here but the generation itself, and firing it abandons
  /// a task that is already billed and still running — see
  /// [LLMService], and [generateTimeout] for the non-streaming twin of the
  /// same rule.
  bool streamIsSingleShot(LLMModelConfig config) => _streamIsSingleShot(resolveTarget(config));

  /// Whether a request on this route pays for a generation as soon as
  /// upstream *accepts* it — so a failure seen after that point may belong to
  /// a job that is still running, and billing, upstream.
  ///
  /// `LLMService`'s retry loop asks this before re-sending. On a chat route a
  /// 502 means "try again"; on a billed route it can equally be a relay that
  /// timed out *after* upstream finished drawing, and re-sending buys the same
  /// picture twice (standards 13 §4.3, 14 §3, 06 §3). Such routes retry only
  /// failures provably before acceptance.
  ///
  /// True for:
  /// * every single-shot image surface ([streamIsSingleShot]) — the native
  ///   Images APIs, Imagen, DashScope's and MiniMax's image faces (DashScope's
  ///   async task included: it submits inside that one call);
  /// * Midjourney, whose generate() contains the whole submit → poll cycle;
  /// * any model whose surface is not chat — an image model riding the chat
  ///   face (`chatImage`, e.g. a Gemini image model or a relay's
  ///   `gpt-image-1`) is a billed generation all the same, and a video model
  ///   has nothing but a job to start.
  ///
  /// Routing knowledge, so it lives here with [streamIsSingleShot] rather
  /// than being re-derived at the call site.
  bool isBilledOnSubmit(LLMModelConfig config, {Map<String, dynamic>? options}) {
    final target = resolveTarget(config);
    if (_responsesImageTool(target, options)) return true;
    if (target.vendor.family == ProtocolFamily.midjourney) return true;
    if (_streamIsSingleShot(target)) return true;
    return surfaceForModel(config.modelId, tag: config.tag) != Surface.chat;
  }

  List<LLMMessage> _historyForTarget(LLMTarget target, List<LLMMessage> history) {
    if (!history.any((message) => message.generatedImageContext.isNotEmpty) ||
        _chatFace(target) == WireProtocol.openaiResponses) {
      return history;
    }
    return [
      for (final message in history) ...[
        // Put the note before the whole client function exchange so its
        // call and output remain adjacent on every destination protocol.
        if (message.generatedImageContext.isNotEmpty)
          LLMMessage(role: LLMRole.assistant, content: message.generatedImageContext),
        if (!message.isImageOnlyReply) message,
      ],
    ];
  }

  bool _responsesImageTool(LLMTarget target, Map<String, dynamic>? options) {
    if (options?[responsesImageGenerationKey] != true ||
        surfaceForModel(target.config.modelId, tag: target.config.tag) != Surface.chat ||
        _chatFace(target) != WireProtocol.openaiResponses) {
      return false;
    }
    return offersResponsesImageGeneration(
      _faceTarget(target, WireProtocol.openaiResponses),
      options,
    );
  }

  bool supportsResponsesImageGeneration(LLMModelConfig config) =>
      _responsesImageTool(resolveTarget(config), const {responsesImageGenerationKey: true});

  bool _streamIsSingleShot(LLMTarget target) {
    if (_imageStreamIsLive(target) || _openAIImageStreamIsLive(target)) return false;
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        return false;
      case ProtocolFamily.anthropic:
        return _hasNativeImageRoute(target);
      case ProtocolFamily.gemini:
        return target.model.family == ModelFamily.geminiImagen;
      case ProtocolFamily.openai:
        return target.model.family == ModelFamily.openaiImage ||
            target.model.family == ModelFamily.xaiImage ||
            target.model.family == ModelFamily.seedreamImage ||
            _hasNativeImageRoute(target);
      case ProtocolFamily.dashscope:
        return _hasNativeImageRoute(target);
    }
  }

  bool _openAIImageStreamIsLive(LLMTarget target) =>
      target.model.family == ModelFamily.openaiImage &&
      target.model.capabilities.streamsImages &&
      target.vendor.family == ProtocolFamily.openai;

  /// Whether [generateStream] on this route is an image surface that really
  /// streams — each chunk one finished image. Seedream on Ark's own channel,
  /// for a version whose table declares `streamsImages`. A relay keeps the
  /// synchronous body: whether it passes `stream` through, and SSE back, is
  /// unknown, and one that rejects the field would turn a working channel
  /// into a 400.
  bool _imageStreamIsLive(LLMTarget target) =>
      target.model.family == ModelFamily.seedreamImage &&
      target.model.capabilities.streamsImages &&
      _hasNativeImageRoute(target) &&
      identical(_nativeImageProtocol(target), _arkImages);

  /// GPT Image has already been billed by the time a slow response arrives.
  /// Keep waiting on this route, including its older single-response models.
  bool keepsLateImageResults(LLMModelConfig config) =>
      _keepsLateImageResults(resolveTarget(config));

  bool _keepsLateImageResults(LLMTarget target) =>
      target.vendor.family == ProtocolFamily.openai &&
      target.model.family == ModelFamily.openaiImage;

  /// How long a live image stream (Ark or GPT Image) may go quiet, or
  /// null for every other route.
  ///
  /// Chunks carry whole images or progressive previews; upstream may go quiet,
  /// so the silence before each one is a generation, not a stalled
  /// connection: the chat stream's two-minute idle guard would abandon a 4K
  /// image that is still being drawn — and billed. Each gap gets the
  /// single-image deadline instead.
  Duration? imageStreamChunkGap(LLMModelConfig config, {Map<String, dynamic>? options}) {
    final target = resolveTarget(config);
    if (_responsesImageTool(target, options)) return GptImageTimeout.fromOptions(options);
    if (!_imageStreamIsLive(target) &&
        !_openAIImageStreamIsLive(target) &&
        _pinnedProtocol(target, Surface.imageGen) != WireProtocol.geminiInteractionsImage) {
      return null;
    }
    return _generateTimeout(target, options);
  }

  /// Surface a single-shot [response] through the chunk protocol.
  Stream<LLMResponseChunk> _asChunks(LLMResponse response) async* {
    if (response.text.isNotEmpty) {
      yield LLMResponseChunk(textPart: response.text);
    }
    // Each picture says how many references it was made from — and what the
    // provider charged, where it said — so a consumer that stops before the
    // closing chunk still bills them, and by the provider's figure rather
    // than the table's.
    final perImage = response.metadata;
    for (final (i, img) in response.generatedImages.indexed) {
      yield LLMResponseChunk(
        imagePart: img,
        metadata: perImage,
        imageLayer: i < response.imageLayers.length ? response.imageLayers[i] : null,
      );
    }
    yield LLMResponseChunk(metadata: response.metadata, isDone: true);
  }

  // ---------------------------------------------------------------------------
  // Long-running operations (video jobs)
  // ---------------------------------------------------------------------------

  Future<LLMOperationTicket> startLongRunning(
    LLMModelConfig config,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    LLMLogger? logger,
  }) async {
    options = await _generationOptions(config, history, options);
    final target = resolveTarget(config);
    final route = _videoSubmitRoute(target);
    if (route != null) {
      final submission = await route.protocol.submit(
        target,
        history,
        options: options,
        logger: logger,
      );
      return LLMOperationTicket(
        submission.requestId,
        route.surface,
        origin: _videoOrigin(target, route.surface, submission.requestId),
        inputImages: submission.inputImages,
        inputVideoSeconds: submission.inputVideoSeconds,
      );
    }
    // No surface: say why, per family.
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        throw UnsupportedError(
          'Midjourney generation runs inside generate()/generateStream(); '
          'long-running operations are not used by this protocol.',
        );

      case ProtocolFamily.anthropic:
        // Same reasoning as the image branch in generate(): the *protocol*
        // has no video surface, but the vendor serving it may. MiniMax's
        // `/v2/video_generation` is on the same host and key as its
        // `/anthropic/v1` chat. Resolved through the shared declaration
        // lookup rather than naming one protocol, so a second ④ vendor with
        // a video surface needs no change here.
        throw UnsupportedError(
          'The Anthropic Messages API has no image or video generation '
          'surface, and this channel declares no vendor-native one; '
          '"${config.modelId}" cannot run a long-running operation.',
        );

      case ProtocolFamily.gemini:
        throw StateError('Veo always has a surface; unreachable.');

      case ProtocolFamily.dashscope:
        throw UnsupportedError(
          'The model "${config.modelId}" is not a DashScope video model; '
          'use wan3.0-video / wan3.0-video-prime for video generation.',
        );

      case ProtocolFamily.openai:
        final isSimulation = options?['simulation'] == true || target.model.isMockModel;
        if (isSimulation) {
          logger?.call(
            'Simulating long-running operation for OpenAI-style model: ${config.modelId}',
            level: 'INFO',
          );
          // No wire surface issued this id; a null surface routes its polls
          // through the legacy family switch, whose sim check answers them.
          final name = 'openai_lro_sim_${DateTime.now().millisecondsSinceEpoch}';
          return LLMOperationTicket(name, null, origin: _videoOrigin(target, null, name));
        }

        throw UnsupportedError(
          'The model "${config.modelId}" on the OpenAI protocol family does not support long-running operations. '
          'Use a sora-* / grok-imagine-* / wan2.5-* / kling-* model for video generation.',
        );
    }
  }

  /// A one-way, versioned identity of the actual submission target. Include
  /// the complete effective address (including project, region and base
  /// path) without serializing the address itself or any credentials.
  String _videoOrigin(LLMTarget target, WireProtocol? surface, String operationName) {
    final config = target.config;
    final base = switch (surface) {
      WireProtocol.dashscopeVideo => dashscopeNativeBase(config.endpoint),
      WireProtocol.minimaxVideo => minimaxV2Base(config.endpoint),
      _ => trimBaseUrl(config.endpoint),
    };
    final encoded = jsonEncode([
      config.channelId,
      config.id,
      config.modelId,
      config.responsesRoute,
      target.vendor.id,
      surface?.id,
      base,
      operationName,
    ]);
    return 'v1:${sha256.convert(utf8.encode(encoded))}';
  }

  bool matchesVideoOrigin(
    LLMModelConfig config,
    String operationName,
    String? surfaceId,
    String origin,
  ) {
    final target = resolveTarget(config);
    final surface = _videoSubmitRoute(target)?.surface;
    if (surfaceId != surface?.id) return false;
    if (surface == null &&
        (target.vendor.family != ProtocolFamily.openai ||
            !operationName.startsWith('openai_lro_sim_'))) {
      return false;
    }
    return origin == _videoOrigin(target, surface, operationName);
  }

  /// Polls a long-running operation.
  ///
  /// [surfaceId] is the persisted provenance from the [LLMOperationTicket]
  /// that started the job. When it names a video surface, the poll goes
  /// straight there — the channel's current family, vendor declaration and
  /// id shape are all ignored, because the record of where the job was
  /// submitted outranks every heuristic about where it *would* be submitted
  /// today. Absent or unrecognized (a pre-v38 task row, the simulated path,
  /// a row written by a newer build), routing falls back to the family
  /// switch below with its id-prefix guards.
  Future<Map<String, dynamic>> checkOperation(
    LLMModelConfig config,
    String operationName, {
    String? surfaceId,
    Map<String, dynamic>? options,
    LLMLogger? logger,
  }) async {
    final target = resolveTarget(config);
    final pinned = _videoJobProtocolFor(WireProtocol.tryParse(surfaceId));
    if (pinned != null) {
      return pinned.poll(target, operationName, options: options, logger: logger);
    }
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        // Translated into the same Veo-shaped envelope every other family's
        // poll returns — the only caller (the videoGenerate executor) speaks
        // that envelope, and this used to be the one branch handing back the
        // raw /mj/task JSON instead. Midjourney models classify as an image
        // family, so the branch is defensive rather than routine; all the
        // more reason for it to honor the contract when it does fire.
        final mjTask = await _midjourney.fetchTaskStatus(target, operationName);
        final mjStatus = mjTask['status']?.toString() ?? '';
        if (mjStatus == 'FAILURE') {
          throw LLMApiException(
            'Midjourney task $operationName failed: ${mjTask['failReason'] ?? mjTask}',
          );
        }
        if (mjStatus == 'SUCCESS') {
          return {
            'name': operationName,
            'done': true,
            'response': {
              'generateVideoResponse': {
                'generatedSamples': [
                  {
                    // A Discord/CDN link: never the channel key.
                    'video': {
                      'uri': mjTask['imageUrl']?.toString() ?? '',
                      videoRequiresAuthKey: false,
                    },
                  },
                ],
              },
            },
          };
        }
        return {
          'name': operationName,
          'done': false,
          'progress': mjTask['progress'] ?? 0,
          'status': mjStatus,
        };

      case ProtocolFamily.anthropic:
        // The id decides ahead of the vendor's declaration, same rule (and
        // comment) as the ① branch below: tasks outlive the config that
        // started them, and a channel re-pointed at a ④ vendor mid-poll must
        // not hand a Sora-style id to MiniMax's `/v2` query, where it means
        // nothing and the in-flight task fails permanently.
        if (operationName.startsWith('video_')) {
          return _openaiVideos.poll(target, operationName, options: options, logger: logger);
        }
        // Symmetric with the submit above: an operation on this channel can
        // only have come from the vendor-native surface it declares.
        final nativeVideo = _nativeVideoProtocol(target.vendor.videoProtocol);
        if (nativeVideo != null) {
          return nativeVideo.poll(target, operationName, options: options, logger: logger);
        }
        throw UnsupportedError(
          'Operation "$operationName" cannot belong to this Anthropic channel '
          '— neither the family nor this vendor has a long-running surface to '
          'have started it.',
        );

      case ProtocolFamily.gemini:
        return _veo.poll(target, operationName, options: options, logger: logger);

      case ProtocolFamily.dashscope:
        // Same in-flight guard as the ① and ④ branches — a `video_…` id was
        // issued by the `/v1/videos` surface, never by `video-synthesis`,
        // whatever the channel's wiring says today.
        if (operationName.startsWith('video_')) {
          return _openaiVideos.poll(target, operationName, options: options, logger: logger);
        }
        // Symmetric with the submit above: an operation on this channel can
        // only have come from `video-synthesis`, and its poll already
        // translates DashScope's task states into the Veo-shaped envelope
        // the task executor speaks.
        return _dashscopeVideo.poll(target, operationName, options: options, logger: logger);

      case ProtocolFamily.openai:
        if (operationName.startsWith('openai_lro_sim_')) {
          // Simulate a completion. The TaskQueueService handles polling.
          return {
            'name': operationName,
            'done': true,
            'response': {
              'generateVideoResponse': {
                'generatedSamples': [
                  {
                    'video': {
                      'uri': 'https://storage.googleapis.com/tf-js-examples/webcam-transfer-learning/video/cat.mp4',
                      videoRequiresAuthKey: false,
                    },
                  },
                ],
              },
            },
          };
        }

        // Sora-style ids start with `video_` (NewAPI / OpenAI Sora format),
        // which only the ① `/v1/videos` surface emits — so the id itself,
        // not the channel's current wiring, decides where it is polled.
        // (Tasks submitted since the ticket carries a surface never reach
        // this switch; the prefix guards here and in the ④/C2 branches keep
        // rows persisted before that — and any caller without a surface —
        // polling correctly.)
        //
        // Ahead of the vendor switch below on purpose. Tasks outlive the
        // config that started them: a vendor that gains a `videoProtocol`
        // (DashScope did) would otherwise re-route the operations already
        // sitting in the `tasks` table to its native `GET /tasks/{id}`,
        // where a `video_…` id means nothing — every in-flight video from
        // before the upgrade fails permanently.
        if (operationName.startsWith('video_')) {
          return _openaiVideos.poll(target, operationName, options: options, logger: logger);
        }

        // Vendors with a native video surface poll it with their own status
        // vocabulary: xAI's `GET /videos/{request_id}`
        // (pending/done/expired/failed), DashScope's `GET /tasks/{task_id}`
        // (PENDING/RUNNING/SUCCEEDED/FAILED/CANCELED/UNKNOWN). Symmetric
        // with the submit routing above — an operation started on this
        // channel can only have come from its own surface.
        final nativeVideo = _nativeVideoProtocol(target.vendor.videoProtocol);
        if (nativeVideo != null) {
          return nativeVideo.poll(target, operationName, options: options, logger: logger);
        }

        // Non-prefixed ids some upstreams emit (e.g. Wanxiang) dispatch by
        // model family instead.
        if (target.model.family == ModelFamily.openaiVideo) {
          return _openaiVideos.poll(target, operationName, options: options, logger: logger);
        }

        throw UnsupportedError(
          'Operation "$operationName" is not recognized by the OpenAI protocol family.',
        );
    }
  }

  /// Best-effort: ask upstream to stop an operation the user abandoned.
  ///
  /// Returns what upstream reports it did, or null when there was nothing to
  /// ask — which is the common case. Most video surfaces this app talks to
  /// have no cancel at all: a job, once submitted, runs and bills whether or
  /// not anyone is still waiting for it. Where a surface does have one, the
  /// protocol implements [CancellableJobProtocol] and owns the judgement of
  /// when calling it is safe (MiniMax's endpoint, for instance, *deletes* a
  /// finished task rather than cancelling it).
  ///
  /// Never throws for a refusal, and callers must not treat a null as a
  /// failure: the local task is going away either way, and this only decides
  /// whether the upstream one goes with it.
  Future<String?> cancelOperation(
    LLMModelConfig config,
    String operationName, {
    String? surfaceId,
    LLMLogger? logger,
  }) async {
    final target = resolveTarget(config);
    // Same provenance rule as checkOperation: a persisted surface names the
    // one place a cancel may go. If that surface has no cancel, the answer
    // is null — falling back to the channel's *current* declaration here
    // would aim the cancel at a surface the job never ran on.
    final surface = WireProtocol.tryParse(surfaceId);
    if (surface != null) {
      // Typed Object? so the `is!` test can promote: CancellableJobProtocol
      // is a sibling interface of VideoJobProtocol, not a subtype.
      final Object? pinned = _videoJobProtocolFor(surface);
      if (pinned is! CancellableJobProtocol) return null;
      return pinned.cancel(target, operationName, logger: logger);
    }
    final protocol = _cancellableJobProtocol(target);
    if (protocol == null) return null;
    return protocol.cancel(target, operationName, logger: logger);
  }

  /// The vendor-native async-video protocol a `videoProtocol` declaration
  /// names, or null when the vendor declares none.
  ///
  /// The single place that maps the declaration onto an implementation.
  /// Families that also have a default (①'s Sora-style `/v1/videos`) fall
  /// back to it themselves; ④ has no default, so for it a null here is the
  /// whole answer. Written once because [canRunVideoJob] has to give the
  /// model picker the same answer this gives routing — two switches drifting
  /// apart is how a model reaches a channel that then refuses it, or (worse)
  /// vanishes from the picker for a channel that would have served it.
  VideoJobProtocol? _nativeVideoProtocol(WireProtocol? declared) => switch (declared) {
    WireProtocol.xaiVideos => _xaiVideos,
    WireProtocol.dashscopeVideo => _dashscopeVideo,
    WireProtocol.minimaxVideo => _minimaxVideo,
    WireProtocol.minimaxH3BaseVideo => _minimaxH3BaseVideo,
    _ => null,
  };

  /// The implementation behind *any* video-job surface — the superset of
  /// [_nativeVideoProtocol] that also answers for the two surfaces vendors
  /// never declare (①'s Sora-style default and Veo, which are family
  /// defaults rather than declarations). This is what a persisted
  /// [LLMOperationTicket.surfaceId] resolves through, so every surface a
  /// ticket can name must appear here; a non-video or unknown value answers
  /// null and the caller falls back to legacy routing.
  VideoJobProtocol? _videoJobProtocolFor(WireProtocol? surface) => switch (surface) {
    WireProtocol.openaiVideos => _openaiVideos,
    WireProtocol.geminiVeo => _veo,
    _ => _nativeVideoProtocol(surface),
  };

  /// Whether this channel can start a video job for this model at all — the
  /// question the workbench's model picker asks before listing it.
  ///
  /// Mirrors [startLongRunning]'s branches exactly, and lives here so it
  /// cannot answer differently: the picker used to carry its own copy of the
  /// rule, and when a ④ vendor gained a native video surface the copy still
  /// said "the Anthropic family has no video", hiding the model from the UI
  /// while the route behind it worked.
  bool canRunVideoJob(LLMModelConfig config) => _videoSubmitRoute(resolveTarget(config)) != null;

  /// Where a video job for [target] is submitted, or null when this channel
  /// has no video surface for the model — the one answer both
  /// [startLongRunning] and [canRunVideoJob] read, so the picker cannot list
  /// a model the submit then refuses. (It could: the picker offered every
  /// video model on a DashScope channel while the submit also required the
  /// vendor to declare `video-synthesis`.)
  ({VideoJobProtocol protocol, WireProtocol surface})? _videoSubmitRoute(LLMTarget target) {
    final isVideoModel = target.model.family == ModelFamily.openaiVideo;
    switch (target.vendor.family) {
      case ProtocolFamily.gemini:
        // Veo via `:predictLongRunning`.
        return (protocol: _veo, surface: WireProtocol.geminiVeo);
      case ProtocolFamily.midjourney:
        // Generation runs inside generate(); there is no job to start.
        return null;
      case ProtocolFamily.anthropic:
        // No family default — only a vendor-declared native surface.
        final native = _nativeVideoProtocol(target.vendor.videoProtocol);
        if (!isVideoModel || native == null) return null;
        return (protocol: native, surface: target.vendor.videoProtocol!);
      case ProtocolFamily.dashscope:
        // `video-synthesis` + the shared task poller, only where the vendor
        // declares it: a DashScope channel with no video surface declared
        // should say so, not submit blindly.
        if (!isVideoModel || target.vendor.videoProtocol != WireProtocol.dashscopeVideo) {
          return null;
        }
        return (protocol: _dashscopeVideo, surface: WireProtocol.dashscopeVideo);
      case ProtocolFamily.openai:
        if (!isVideoModel) return null;
        // Vendors with a native async-video surface replace the Sora-style
        // multipart `/videos` default: xAI's `/videos/generations` JSON,
        // DashScope's `video-synthesis` task flow.
        final declared = _nativeVideoProtocol(target.vendor.videoProtocol);
        return declared != null
            ? (protocol: declared, surface: target.vendor.videoProtocol!)
            : (protocol: _openaiVideos, surface: WireProtocol.openaiVideos);
    }
  }

  /// The headers that carry this channel's credentials on a download of a
  /// generated asset — applied only to a result URL its protocol marked
  /// [videoRequiresAuthKey].
  ///
  /// Asked here so the executor never resolves a vendor itself: which header
  /// an asset host wants is layer 2 ([VendorProfile.downloadHeaders]), and
  /// `Vendors.byId(channel.type)` in the executor was that decision leaking
  /// out of the LLM layer.
  Map<String, String> downloadHeaders(LLMModelConfig config) =>
      resolveTarget(config).vendor.downloadHeaders(config.apiKey);

  /// The job protocol serving this target, if it can be cancelled upstream.
  ///
  /// Resolved through the same `videoProtocol` declaration [startLongRunning]
  /// and [checkOperation] route on, so a cancel can never reach a surface the
  /// task did not come from.
  CancellableJobProtocol? _cancellableJobProtocol(LLMTarget target) {
    final protocol = switch (target.vendor.videoProtocol) {
      WireProtocol.minimaxVideo => _minimaxVideo,
      _ => null,
    };
    return protocol is CancellableJobProtocol ? protocol : null;
  }

  // ---------------------------------------------------------------------------
  // Model discovery
  // ---------------------------------------------------------------------------

  Future<List<DiscoveredModel>> discoverModels(LLMModelConfig rawConfig) async {
    final config = await GoogleServiceAccountAuth.instance.authorize(rawConfig);
    final target = resolveTarget(config);
    List<DiscoveredModel> listed;
    try {
      listed = await _fetchListedModels(target);
    } catch (e) {
      // The catalog's whole reason to exist is hosts whose listing endpoint
      // is *missing* — a stock SGLang H3-Base serve often has no
      // `GET /v1/models` at all — so a missing listing must fall back to the
      // catalog rather than error out on the exact deployment it was declared
      // for. But only a missing listing: an auth failure, a 5xx, or a dead
      // connection is a real error the user needs to see, and swallowing it
      // into a three-row catalog would make a mistyped key read as a working
      // channel. A vendor that declares no catalog keeps every error — there
      // the listing is the only possible answer.
      if (target.vendor.unlistedModels.isEmpty || !_isMissingListing(e)) {
        rethrow;
      }
      return mergeUnlistedModels(target.vendor, const []);
    }
    // Applied on every family rather than in the branches that need it, so
    // "does this vendor's catalog take effect here?" is never a per-family
    // question. A vendor that declares none passes through untouched.
    return mergeUnlistedModels(target.vendor, listed);
  }

  /// What this target's listing endpoint returns, on the face that serves it.
  Future<List<DiscoveredModel>> _fetchListedModels(LLMTarget target) {
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        return _midjourneyDiscovery.fetchModels(target);
      case ProtocolFamily.anthropic:
        return _anthropicDiscovery.fetchModels(_faceTarget(target, WireProtocol.anthropicChat));
      case ProtocolFamily.gemini:
        final face = _faceTarget(target, WireProtocol.geminiChat);
        final derive = target.vendor.discoveryBase;
        return _geminiDiscovery.fetchModels(
          derive == null
              ? face
              : LLMTarget(
                  config: face.config.withEndpoint(derive(face.config.endpoint)),
                  vendor: face.vendor,
                  model: face.model,
                ),
        );
      case ProtocolFamily.openai:
      case ProtocolFamily.dashscope:
        // Both rewrite the base, for the same reason from opposite ends.
        // DashScope publishes no listing on its native surface — the only
        // `GET /models` it serves is on the compatible face of the same host,
        // under the same key. MiniMax serves one on each chat face but none
        // on `/v2`, where a user who followed the video doc may have pointed
        // the channel. Either way the listing lives on the vendor's chat
        // face, and that is what the derivation resolves to; the alternative
        // was a "fetch models" button that could only ever fail.
        return _openaiDiscovery.fetchModels(_faceTarget(target, WireProtocol.openaiChat));
    }
  }

  /// Whether [e] means "this host serves no model listing", the only failure
  /// the unlisted-models catalog is a fallback for.
  ///
  /// A 404/405 (`GET /models` not routed) or a non-JSON body (the base URL
  /// answered with an HTML 404 / login page rather than the API) are the
  /// "no listing here" signatures. An auth failure (401/403), a server error
  /// (5xx), a rate limit, or a transport failure (SocketException,
  /// ClientException, timeout) are real errors the caller must see, not
  /// reasons to silently substitute the catalog.
  static bool _isMissingListing(Object e) {
    if (e is! LLMApiException) return false;
    if (e.isNonJsonBody) return true;
    return e.statusCode == 404 || e.statusCode == 405;
  }
}

/// [listed] plus [vendor]'s native-surface models
/// ([VendorProfile.unlistedModels]), minus any the listing already covered.
///
/// Appended rather than prepended: the live answer is the authoritative part
/// of the list, and a hardcoded id that upstream has since renamed should
/// read as a trailing extra, not as the headline.
///
/// Top-level rather than a method so it can be tested directly. The listing
/// half of discovery needs the network, so the one line in [
/// LLMDispatcher.discoverModels] that calls this is not itself covered —
/// deleting the call would leave the suite green. What is covered is every
/// rule the merge applies.
List<DiscoveredModel> mergeUnlistedModels(VendorProfile vendor, List<DiscoveredModel> listed) {
  final extra = vendor.unlistedBeyond(listed.map((m) => m.modelId));
  if (extra.isEmpty) return listed;
  return [
    ...listed,
    for (final m in extra)
      DiscoveredModel(
        modelId: m.id,
        displayName: m.id,
        description: m.description,
        // Marked so a reader of a saved model row can tell a catalog entry
        // from one the endpoint actually returned.
        rawData: {'id': m.id, 'source': 'vendor-catalog'},
      ),
  ];
}
