import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/constants.dart' show ModelTag;
import '../../models/image_processing.dart';
import 'dispatch/dispatch_deadline_policy.dart';
import 'dispatch/dispatch_discovery_executor.dart';
import 'dispatch/dispatch_generation_options.dart';
import 'dispatch/dispatch_operation_ticket.dart';
import 'dispatch/dispatch_protocol_registry.dart' as protocols;
import 'dispatch/dispatch_reasoning_levels.dart';
import 'dispatch/dispatch_stream_adapter.dart';
import 'generation/generation_profiles.dart';
import 'generation/generation_request.dart';
import 'generation/generation_schema.dart';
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
import 'protocols/dashscope_chat_protocol.dart';
import 'protocols/dashscope_payload.dart' show dashscopeNativeBase;
import 'protocols/gemini_chat_protocol.dart';
import 'protocols/gemini_interactions_payload.dart';
import 'protocols/midjourney_protocol.dart';
import 'protocols/minimax_payload.dart' show minimaxV2Base;
import 'protocols/openai_chat_protocol.dart';
import 'protocols/openai_image_batch_protocol.dart';
import 'protocols/openai_responses_protocol.dart';
import 'protocols/protocol.dart';
import 'vendors/vendors.dart';

export 'dispatch/dispatch_deadline_policy.dart' show expectedOutputTokensKey;
export 'dispatch/dispatch_discovery_executor.dart' show mergeUnlistedModels;
export 'dispatch/dispatch_operation_ticket.dart' show LLMOperationTicket;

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

  /// Resolve the descriptor as served by the selected route and profile.
  LLMTarget resolveTarget(LLMModelConfig config) {
    final target = LLMTarget(
      config: config,
      vendor: Vendors.byId(config.channelType),
      model: descriptorFor(
        channelType: config.channelType,
        modelId: config.modelId,
        tag: config.tag,
        wireProtocol: config.wireProtocol,
      ).withCapabilities(_schemaFor(config).capabilities),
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

  /// Use the served descriptor for UI and state, including aliases pinned to an image API.
  static ModelDescriptor descriptorFor({
    required String channelType,
    required String modelId,
    String? tag,
    String? wireProtocol,
  }) => ModelDescriptor.of(
    modelId,
    servedBy: _servedBy(channelType, modelId, tag: tag, stored: wireProtocol),
  );

  /// Compose the schema from the same menu used by the editor.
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

  GenerationSchema _schemaFor(LLMModelConfig config) => generationSchemaFor(
    channelType: config.channelType,
    modelId: config.modelId,
    tag: config.tag,
    wireProtocol: config.wireProtocol,
    profile: config.generationProfile,
  );

  Future<Map<String, dynamic>?> _generationOptions(
    LLMModelConfig config,
    List<LLMMessage> history,
    Map<String, dynamic>? options,
  ) async {
    final schema = _schemaFor(config);
    return checkedGenerationOptions(config, schema, history, options);
  }

  /// Preview the non-streaming URL using the selected protocol’s own builder.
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

  /// Shared menu for the editor, stale-selection check and routing. Explicit pins may
  /// override an id’s family. A conflicting tag uses the declared surface as an alias.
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

  /// Only known incompatible families lose the async option. Keep both for aliases.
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

  /// Seedream leads with Ark because relays can accept its body at their Images path.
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

  /// Default route before pinning. Keep in sync with generation and video submit.
  /// The menu answers for the original id or a tag-only alias. Execution answers
  /// for the served descriptor, which already reflects a valid pin. Deriving the
  /// former from the latter would make descriptor resolution recursive.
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

  /// A pin matching the id’s own route preserves its full parameter table.
  /// For example, a DashScope image model on a relay may already use chat.
  /// Reclassifying that explicit chat pin would silently lose image controls.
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

  /// Intersect with the vendor menu to determine which native options can serve a family.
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

  /// Relays can list native model ids while serving them only through chat.
  bool _hasNativeImageRoute(LLMTarget target) =>
      target.vendor.imageMenu.any((p) => _imageProtocolsFor(target.model.family).contains(p));

  /// What "auto" resolves to for this (channel, model, kind). Null when the
  /// channel has no route for the surface, and for a fixed route.
  static WireProtocol? autoProtocolFor(String channelType, String modelId, {String? tag}) =>
      protocolMenu(channelType, modelId, tag: tag).auto;

  /// Invalid pins are visible in the editor but degrade to auto when routing.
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

  /// A user-provided face base takes precedence over vendor URL derivation.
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

  /// Use the pinned chat face when available or the vendor’s first chat entry.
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

  /// Exhaustive so a new chat face can never silently fall back to an OpenAI body.
  ChatProtocol _chatProtocolFor(WireProtocol face) => switch (face) {
    WireProtocol.openaiChat => protocols.openaiChat,
    // Same base and auth as ①, so no `protocolBases` entry: the stored
    // endpoint is already the Responses base.
    WireProtocol.openaiResponses => protocols.openaiResponses,
    WireProtocol.anthropicChat => protocols.anthropicChat,
    WireProtocol.geminiChat => protocols.geminiChat,
    WireProtocol.geminiInteractions => protocols.geminiInteractions,
    WireProtocol.dashscopeChat => protocols.dashscopeChat,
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

  /// The valid pin or auto, shared by capability queries and chat routing.
  /// A multi-face vendor can use a different wire from its family default.
  /// Using the family here would expose reasoning settings the wire ignores.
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

  /// The editor and the send path must agree on Interactions for both images and chat.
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
    final schema = _schemaFor(config);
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

  /// Called only after checking native support. A valid pin takes priority over auto.
  ImageGenProtocol _nativeImageProtocol(LLMTarget target) {
    final pinned = _pinnedProtocol(target, Surface.imageGen);
    final face =
        pinned ??
        protocolMenu(target.config.channelType, target.config.modelId, tag: target.config.tag).auto;
    switch (face) {
      case WireProtocol.dashscopeImagesAsync:
        return protocols.dashscopeImagesAsync;
      case WireProtocol.minimaxImages:
        return protocols.minimaxImages;
      case WireProtocol.arkImages:
        return protocols.arkImages;
      default:
        return protocols.dashscopeImages;
    }
  }

  /// An offline catalog says nothing about connectivity.
  bool discoveryUsesNetwork(LLMModelConfig config) =>
      resolveTarget(config).vendor.family != ProtocolFamily.midjourney;

  /// Also sizes the first-chunk guard for single-shot streams.
  Duration generateTimeout(LLMModelConfig config, {Map<String, dynamic>? options}) =>
      _generateTimeout(resolveTarget(config), options);

  Duration _generateTimeout(LLMTarget target, Map<String, dynamic>? options) {
    if (target.vendor.family == ProtocolFamily.midjourney) {
      return DispatchDeadlinePolicy.submitAndPoll;
    }
    if (_keepsLateImageResults(target) || _responsesImageTool(target, options)) {
      return GptImageTimeout.fromOptions(options);
    }
    if (target.model.capabilities.longRunning) {
      if (_pinnedProtocol(target, Surface.imageGen) == WireProtocol.dashscopeImagesAsync) {
        return DispatchDeadlinePolicy.asyncImage;
      }
      return DispatchDeadlinePolicy.images(options);
    }
    return DispatchDeadlinePolicy.chat(
      target,
      options,
      defaultTokens: target.vendor.family == ProtocolFamily.anthropic
          ? anthropicDefaultMaxTokens
          : 4096,
    );
  }

  /// A null result means the request rides a chat-style protocol, even for
  /// images. Relays often list native model ids but serve them only over chat.
  ImageGenProtocol? _imageProtocol(LLMTarget target) {
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        return null;
      case ProtocolFamily.gemini:
        return target.model.family == ModelFamily.geminiImagen ? protocols.imagen : null;
      case ProtocolFamily.anthropic:
      case ProtocolFamily.dashscope:
        return _hasNativeImageRoute(target) ? _nativeImageProtocol(target) : null;
      case ProtocolFamily.openai:
        if (target.model.family == ModelFamily.openaiImage) return protocols.openaiImages;
        if (_hasNativeImageRoute(target)) return _nativeImageProtocol(target);
        return switch (target.model.family) {
          ModelFamily.xaiImage =>
            target.vendor.imageMenu.contains(WireProtocol.xaiImages)
                ? protocols.xaiImages
                : protocols.openaiImages,
          // A relay can serve Ark's body on its own Images endpoint.
          ModelFamily.seedreamImage => protocols.arkImages,
          _ => null,
        };
    }
  }

  /// Both request modes must use the same chat wire and derived endpoint.
  (ChatProtocol, LLMTarget) _chatRoute(LLMTarget target) {
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        return (protocols.midjourney, target);
      case ProtocolFamily.gemini:
        return _usesGeminiInteractions(target)
            ? (protocols.geminiInteractions, _interactionsTarget(target))
            : (protocols.geminiChat, target);
      case ProtocolFamily.anthropic:
      case ProtocolFamily.openai:
      case ProtocolFamily.dashscope:
        final face = _chatFace(target);
        return (_chatProtocolFor(face), _faceTarget(target, face));
    }
  }

  Future<LLMResponse> generate(
    LLMModelConfig config,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  }) async {
    if (options?[ImageJob.resumeKey] case final ImageJob job) {
      return protocols.dashscopeImagesAsync.resume(
        resolveTarget(config),
        job,
        options: options,
        logger: logger,
      );
    }
    options = await _generationOptions(config, history, options);
    final target = resolveTarget(config);
    history = _historyForTarget(target, history);
    final image = _imageProtocol(target);
    if (image != null) {
      return image.generateImage(target, history, options: options, logger: logger);
    }
    final (chat, routed) = _chatRoute(target);
    return chat.generate(routed, history, options: options, tools: tools, logger: logger);
  }

  /// Tool support is a capability query, so it must never validate credentials
  /// or require an endpoint before the model editor has finished configuring it.
  bool streamSupportsTools(LLMModelConfig config) {
    final target = resolveTarget(config);
    return switch (target.vendor.family) {
      ProtocolFamily.midjourney => false,
      ProtocolFamily.anthropic =>
        !_hasNativeImageRoute(target) && protocols.anthropicChat.streamingDeclaresTools,
      ProtocolFamily.gemini =>
        target.model.family != ModelFamily.geminiImagen &&
            (_usesGeminiInteractions(target) ? protocols.geminiInteractions : protocols.geminiChat)
                .streamingDeclaresTools,
      ProtocolFamily.openai || ProtocolFamily.dashscope =>
        !_hasNativeImageRoute(target) &&
            target.model.family != ModelFamily.seedreamImage &&
            _chatProtocolFor(_chatFace(target)).streamingDeclaresTools,
    };
  }

  /// Whether this resolved chat face consumes the editor's effort setting.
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
  static List<ReasoningEffort?> reasoningLadder({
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
    if (face == null || !chatConsumesReasoningEffort(face)) return const [];
    final vendor = Vendors.byId(channelType);
    return switch (face) {
      WireProtocol.openaiChat => ReasoningLevels.openAI(vendor.thinkingFor(face)),
      WireProtocol.openaiResponses => ReasoningLevels.full,
      WireProtocol.dashscopeChat => ReasoningLevels.toggle,
      WireProtocol.anthropicChat => ReasoningLevels.anthropic(
        declaredAnthropicThinkingDialect(
          vendor.thinkingFor(face),
          legacyModel: ModelDescriptor.of(modelId).usesLegacyAnthropicThinking,
        ),
      ),
      WireProtocol.geminiChat || WireProtocol.geminiInteractions => ReasoningLevels.gemini(
        ModelDescriptor.of(modelId).geminiThinking,
      ),
      _ => const [],
    };
  }

  /// Whether this (channel, model, kind, pinned face) can switch on the
  /// host's own web search, and whether the reply then shows what it read.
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
    if (_openAIImageStreamIsLive(target)) {
      yield* protocols.openaiImages.generateImageStream(
        target,
        history,
        options: options,
        logger: logger,
      );
      return;
    }
    if (target.vendor.family == ProtocolFamily.openai && _imageStreamIsLive(target)) {
      yield* protocols.arkImages.generateImageStream(
        target,
        history,
        options: options,
        logger: logger,
      );
      return;
    }
    if (_streamIsSingleShot(target)) {
      final notice = switch (target.vendor.family) {
        ProtocolFamily.anthropic => 'the vendor image surface',
        ProtocolFamily.dashscope => 'the DashScope image surface',
        ProtocolFamily.openai => 'Images API',
        _ => null,
      };
      if (notice != null) {
        logger?.call('Image model does not support streaming; using $notice.', level: 'DEBUG');
      }
      // Imagen uses the already validated history and options. Other image
      // calls may be resumes and must preserve generate's checkpoint path.
      final response = target.vendor.family == ProtocolFamily.gemini
          ? await protocols.imagen.generateImage(target, history, options: options, logger: logger)
          : await generate(config, history, options: options, logger: logger);
      yield* singleShotChunks(response);
      return;
    }
    final (chat, routed) = _chatRoute(target);
    yield* chat.generateStream(
      routed,
      history,
      options: options,
      tools: target.vendor.family == ProtocolFamily.midjourney ? null : tools,
      logger: logger,
    );
  }

  /// The first chunk from a buffered request must wait for the whole generation.
  bool streamIsSingleShot(LLMModelConfig config) => _streamIsSingleShot(resolveTarget(config));

  /// On a billed route a timeout may follow acceptance. A retry could buy a
  /// second generation, so the service retries only proven pre-acceptance failures.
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

  bool _streamIsSingleShot(LLMTarget target) =>
      !_imageStreamIsLive(target) &&
      !_openAIImageStreamIsLive(target) &&
      _imageProtocol(target) != null;

  bool _openAIImageStreamIsLive(LLMTarget target) =>
      target.model.family == ModelFamily.openaiImage &&
      target.model.capabilities.streamsImages &&
      target.vendor.family == ProtocolFamily.openai;

  /// Ark supports live image streams only on its native surface for eligible models.
  bool _imageStreamIsLive(LLMTarget target) =>
      target.model.family == ModelFamily.seedreamImage &&
      target.model.capabilities.streamsImages &&
      _hasNativeImageRoute(target) &&
      identical(_nativeImageProtocol(target), protocols.arkImages);

  /// GPT Image has already been billed by the time a slow response arrives.
  /// Keep waiting on this route, including its older single-response models.
  bool keepsLateImageResults(LLMModelConfig config) =>
      _keepsLateImageResults(resolveTarget(config));

  bool _keepsLateImageResults(LLMTarget target) =>
      target.vendor.family == ProtocolFamily.openai &&
      target.model.family == ModelFamily.openaiImage;

  /// A live image may take a full generation deadline between chunks.
  /// A chat-style idle guard could abandon an already billed 4K image.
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

  /// A persisted surface outranks the current channel and legacy id heuristics.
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
    final family = target.vendor.family;
    if (family == ProtocolFamily.midjourney) {
      final task = await protocols.midjourney.fetchTaskStatus(target, operationName);
      final status = task['status']?.toString() ?? '';
      if (status == 'FAILURE') {
        throw LLMApiException(
          'Midjourney task $operationName failed: ${task['failReason'] ?? task}',
        );
      }
      if (status == 'SUCCESS') {
        return videoDoneEnvelope(
          operationName,
          task['imageUrl']?.toString() ?? '',
          requiresAuth: false,
        );
      }
      return {
        'name': operationName,
        'done': false,
        'progress': task['progress'] ?? 0,
        'status': status,
      };
    }
    if (family == ProtocolFamily.openai && operationName.startsWith('openai_lro_sim_')) {
      return videoDoneEnvelope(
        operationName,
        'https://storage.googleapis.com/tf-js-examples/webcam-transfer-learning/video/cat.mp4',
        requiresAuth: false,
      );
    }
    final protocol = _legacyPollProtocol(target, operationName);
    return protocol.poll(target, operationName, options: options, logger: logger);
  }

  VideoJobProtocol _legacyPollProtocol(LLMTarget target, String operationName) {
    // Pre-ticket Sora ids outlive channel edits. A newly declared native
    // surface would reject ids issued earlier on /v1/videos.
    final family = target.vendor.family;
    if (family == ProtocolFamily.gemini) return protocols.veo;
    if (operationName.startsWith('video_')) return protocols.openaiVideos;
    if (family == ProtocolFamily.dashscope) return protocols.dashscopeVideo;
    final native = _nativeVideoProtocol(target.vendor.videoProtocol);
    if (native != null) return native;
    if (family == ProtocolFamily.anthropic) {
      throw UnsupportedError(
        'Operation "$operationName" cannot belong to this Anthropic channel '
        '— neither the family nor this vendor has a long-running surface to '
        'have started it.',
      );
    }
    if (target.model.family == ModelFamily.openaiVideo) return protocols.openaiVideos;
    throw UnsupportedError(
      'Operation "$operationName" is not recognized by the OpenAI protocol family.',
    );
  }

  /// Only the issuing protocol may cancel a job. Null means no cancellation.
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
  VideoJobProtocol? _nativeVideoProtocol(WireProtocol? declared) => switch (declared) {
    WireProtocol.xaiVideos => protocols.xaiVideos,
    WireProtocol.dashscopeVideo => protocols.dashscopeVideo,
    WireProtocol.minimaxVideo => protocols.minimaxVideo,
    WireProtocol.minimaxH3BaseVideo => protocols.minimaxH3BaseVideo,
    _ => null,
  };

  /// Tickets may also name family defaults.
  VideoJobProtocol? _videoJobProtocolFor(WireProtocol? surface) => switch (surface) {
    WireProtocol.openaiVideos => protocols.openaiVideos,
    WireProtocol.geminiVeo => protocols.veo,
    _ => _nativeVideoProtocol(surface),
  };

  bool canRunVideoJob(LLMModelConfig config) => _videoSubmitRoute(resolveTarget(config)) != null;

  /// The model picker and submission path must accept the same set of video jobs.
  ({VideoJobProtocol protocol, WireProtocol surface})? _videoSubmitRoute(LLMTarget target) {
    final isVideoModel = target.model.family == ModelFamily.openaiVideo;
    switch (target.vendor.family) {
      case ProtocolFamily.gemini:
        // Veo via `:predictLongRunning`.
        return (protocol: protocols.veo, surface: WireProtocol.geminiVeo);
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
        return (protocol: protocols.dashscopeVideo, surface: WireProtocol.dashscopeVideo);
      case ProtocolFamily.openai:
        if (!isVideoModel) return null;
        // Vendors with a native async-video surface replace the Sora-style
        // multipart `/videos` default: xAI's `/videos/generations` JSON,
        // DashScope's `video-synthesis` task flow.
        final declared = _nativeVideoProtocol(target.vendor.videoProtocol);
        return declared != null
            ? (protocol: declared, surface: target.vendor.videoProtocol!)
            : (protocol: protocols.openaiVideos, surface: WireProtocol.openaiVideos);
    }
  }

  /// Only use for URLs the issuing protocol marked with [videoRequiresAuthKey].
  Map<String, String> downloadHeaders(LLMModelConfig config) =>
      resolveTarget(config).vendor.downloadHeaders(config.apiKey);

  /// The job protocol serving this target, if it can be cancelled upstream.
  ///
  /// Resolved through the same `videoProtocol` declaration [startLongRunning]
  /// and [checkOperation] route on, so a cancel can never reach a surface the
  /// task did not come from.
  CancellableJobProtocol? _cancellableJobProtocol(LLMTarget target) {
    final protocol = switch (target.vendor.videoProtocol) {
      WireProtocol.minimaxVideo => protocols.minimaxVideo,
      _ => null,
    };
    return protocol is CancellableJobProtocol ? protocol : null;
  }

  Future<List<DiscoveredModel>> discoverModels(LLMModelConfig rawConfig) async {
    final config = await GoogleServiceAccountAuth.instance.authorize(rawConfig);
    final target = resolveTarget(config);
    return discoverWithCatalog(target, _fetchListedModels);
  }

  /// What this target's listing endpoint returns, on the face that serves it.
  Future<List<DiscoveredModel>> _fetchListedModels(LLMTarget target) {
    switch (target.vendor.family) {
      case ProtocolFamily.midjourney:
        return protocols.midjourneyDiscovery.fetchModels(target);
      case ProtocolFamily.anthropic:
        return protocols.anthropicDiscovery.fetchModels(
          _faceTarget(target, WireProtocol.anthropicChat),
        );
      case ProtocolFamily.gemini:
        final face = _faceTarget(target, WireProtocol.geminiChat);
        final derive = target.vendor.discoveryBase;
        return protocols.geminiDiscovery.fetchModels(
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
        // Both families list models at the compatible chat base.
        return protocols.openaiDiscovery.fetchModels(_faceTarget(target, WireProtocol.openaiChat));
    }
  }
}
