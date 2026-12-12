import 'model_capabilities.dart';
import 'model_family.dart';
import 'vendors/vendor_profile.dart' show WireProtocol, Surface;

// The one layer-3 vocabulary type protocols consume: they read the value off
// a resolved descriptor and never call the classifier that produced it.
export 'model_family.dart' show GeminiThinkingGeneration;

/// **Layer 3 — the model.**
///
/// A [ModelDescriptor] is everything the rest of the LLM stack is allowed to
/// know about a concrete model id: its [family] classification, its
/// [capabilities] (parameter specs, reference-image limits, generator flags)
/// and a handful of derived routing hints.
///
/// This is the *only* place model-id string sniffing is permitted.
/// [ModelFamilyClassifier] and [ModelCapabilities] are implementation details
/// of this layer — protocols (layer 1) and vendors (layer 2) must never call
/// them directly; they receive a resolved descriptor instead.
class ModelDescriptor {
  /// Mainline models documented for the OpenAI Responses image tool.
  bool get supportsResponsesImageGeneration => const {
    'chat-latest',
    'gpt-4.1',
    'gpt-4.1-mini',
    'gpt-4.1-nano',
    'gpt-4o',
    'gpt-4o-mini',
    'gpt-5.2',
    'gpt-5.2-pro',
    'gpt-5.4',
    'gpt-5.4-mini',
    'gpt-5.4-pro',
    'gpt-5.5',
    'gpt-5.5-pro',
    'gpt-5.6-cyber',
    'gpt-5.6-luna',
    'gpt-5.6-sol',
    'gpt-5.6-terra',
    'gpt-6-astra',
    'gpt-6-cyber',
    'gpt-6-luna',
    'gpt-6-sol',
    'gpt-6.1-sol',
    'gpt-6.1-terra',
    'gpt-6.2-astra',
    'gpt-6.2-sol',
    'gpt-6.3-astra',
  }.contains(modelId.replaceFirst(_snapshotDate, ''));

  static final _snapshotDate = RegExp(r'-\d{4}-\d{2}-\d{2}$');

  /// Explicit official Batch model allowlist, not permissive relay classification.
  bool get supportsImageBatch => const {
    'gpt-image-2',
    'gpt-image-2-2026-04-21',
    'gpt-image-2.5-flare',
    'gpt-image-2.5-flare-2026-09-08',
    'gpt-image-2.5-sunburst',
    'gpt-image-2.5-sunburst-2026-09-08',
  }.contains(modelId);

  final String modelId;
  final ModelFamily family;
  final ModelCapabilities capabilities;

  ModelDescriptor._(this.modelId, this.family, this.capabilities);

  /// A checked profile changes capabilities, never classification or routing.
  ModelDescriptor withCapabilities(ModelCapabilities value) => identical(value, capabilities)
      ? this
      : _profileCache.putIfAbsent((
          modelId,
          family,
          value,
        ), () => ModelDescriptor._(modelId, family, value));

  static final Map<(String, ModelFamily, ModelCapabilities), ModelDescriptor> _profileCache = {};

  static final Map<String, ModelDescriptor> _cache = {};

  /// Descriptors re-described by a serving protocol, keyed by the pair.
  ///
  /// A separate map keyed by a record rather than a composed string: the
  /// pair is the identity, and no separator character can make two
  /// different pairs collide.
  static final Map<(String, WireProtocol), ModelDescriptor> _servedCache = {};

  /// Resolve the descriptor for [modelId]. Cached — classification is pure.
  ///
  /// Without [servedBy] this is the model as its id classifies. With it, it is
  /// the model as that protocol serves it, which differs only where the id
  /// could not have been routed there on its own:
  ///
  /// * **A protocol with a surface of its own** (the Images API, a video
  ///   task…) keeps the id's precise table when the id is one of the models
  ///   it serves, and otherwise describes the model by the protocol — its
  ///   family, and its default table ([ModelCapabilities.forProtocol]). A
  ///   relay's `nano-banana-pro` pinned to the Images API is, for every
  ///   purpose downstream, an unnamed `gpt-image`.
  /// * **A chat face, or images through chat**, demotes a model whose family
  ///   routes somewhere dedicated to the chat family of the same provider:
  ///   `gpt-image-1` sent through chat must stop being the family the Images
  ///   API branch looks for. Gemini's go to [ModelFamily.geminiChat], not
  ///   [ModelFamily.other], because the OpenAI-compatible chat wire adds its
  ///   Gemini extensions by family — and dropping them fails silently.
  ///
  /// Only the dispatcher passes [servedBy], and only when the route differs
  /// from the one the id alone takes, so a model routed as it always was gets
  /// the very same cached object as before.
  ///
  /// The protocol is part of the cache key. Two channels holding the same
  /// model id under different selections are two descriptors; keyed by the id
  /// alone, the second would silently read the first one's family and
  /// parameter table.
  factory ModelDescriptor.of(String modelId, {WireProtocol? servedBy}) {
    final byId = _cache.putIfAbsent(
      modelId,
      () => ModelDescriptor._(
        modelId,
        ModelFamilyClassifier.classify(modelId),
        ModelCapabilities.forModel(modelId),
      ),
    );
    if (servedBy == null) return byId;
    final served = _familyServedBy(byId.family, servedBy);
    if (served == null) {
      if (servedBy.surface != Surface.videoJob ||
          byId.capabilities.supportsVideoProtocol(servedBy)) {
        return byId;
      }
      return _servedCache.putIfAbsent((
        modelId,
        servedBy,
      ), () => ModelDescriptor._(modelId, byId.family, ModelCapabilities.forProtocol(servedBy)));
    }
    return _servedCache.putIfAbsent((
      modelId,
      servedBy,
    ), () => ModelDescriptor._(modelId, served, ModelCapabilities.forProtocol(servedBy)));
  }

  /// The family [protocol] makes of a model whose id classified as [id], or
  /// null when the id's own descriptor already describes it — the protocol
  /// serves that family, so the id's precise table stands.
  static ModelFamily? _familyServedBy(ModelFamily id, WireProtocol protocol) {
    ModelFamily? unlessServes(List<ModelFamily> serves, ModelFamily makes) =>
        serves.contains(id) ? null : makes;

    switch (protocol) {
      case WireProtocol.openaiImages:
        // xAI's image ids already fall back to this surface on relays.
        return unlessServes(const [
          ModelFamily.openaiImage,
          ModelFamily.xaiImage,
        ], ModelFamily.openaiImage);
      case WireProtocol.xaiImages:
        return unlessServes(const [ModelFamily.xaiImage], ModelFamily.xaiImage);
      case WireProtocol.geminiImage:
        return unlessServes(const [ModelFamily.geminiImage], ModelFamily.geminiImage);
      // The Interactions image face serves the same models with the same
      // table as the generateContent one; only the wire differs.
      case WireProtocol.geminiInteractionsImage:
        return unlessServes(const [ModelFamily.geminiImage], ModelFamily.geminiImage);
      case WireProtocol.geminiImagen:
        return unlessServes(const [ModelFamily.geminiImagen], ModelFamily.geminiImagen);
      case WireProtocol.dashscopeImagesSync:
      case WireProtocol.dashscopeImagesAsync:
        return unlessServes(const [ModelFamily.dashscopeImage], ModelFamily.dashscopeImage);
      case WireProtocol.minimaxImages:
        return unlessServes(const [ModelFamily.minimaxImage], ModelFamily.minimaxImage);
      case WireProtocol.arkImages:
        return unlessServes(const [ModelFamily.seedreamImage], ModelFamily.seedreamImage);
      case WireProtocol.openaiVideos:
      case WireProtocol.xaiVideos:
      case WireProtocol.dashscopeVideo:
      case WireProtocol.minimaxVideo:
      case WireProtocol.minimaxH3BaseVideo:
        return unlessServes(const [ModelFamily.openaiVideo], ModelFamily.openaiVideo);
      case WireProtocol.geminiVeo:
        return unlessServes(const [ModelFamily.geminiVideo], ModelFamily.geminiVideo);
      case WireProtocol.chatImage:
        // The image families that already draw through chat keep their
        // tables; anything else becomes an image generator with no
        // parameters of its own.
        return unlessServes(const [
          ModelFamily.geminiImage,
          ModelFamily.midjourney,
        ], _chatSibling(id));
      case WireProtocol.openaiChat:
      case WireProtocol.openaiResponses:
      case WireProtocol.anthropicChat:
      case WireProtocol.geminiChat:
      // A chat face like its generateContent sibling: a Gemini image model
      // sent through it is described as the chat family of the same provider,
      // so nothing Gemini-specific is dropped.
      case WireProtocol.geminiInteractions:
      case WireProtocol.dashscopeChat:
      case WireProtocol.midjourney:
        final sibling = _chatSibling(id);
        return sibling == id ? null : sibling;
    }
  }

  /// The chat family of the provider behind [family]: itself for every family
  /// that is already served by chat, and the demotion for the ones routed
  /// somewhere dedicated.
  static ModelFamily _chatSibling(ModelFamily family) {
    switch (family) {
      case ModelFamily.geminiImagen:
      case ModelFamily.geminiVideo:
        return ModelFamily.geminiChat;
      case ModelFamily.openaiImage:
      case ModelFamily.xaiImage:
      case ModelFamily.dashscopeImage:
      case ModelFamily.minimaxImage:
      case ModelFamily.seedreamImage:
      case ModelFamily.openaiVideo:
        return ModelFamily.other;
      case ModelFamily.geminiImage:
      case ModelFamily.geminiChat:
      case ModelFamily.openaiChat:
      case ModelFamily.midjourney:
      case ModelFamily.other:
        return family;
    }
  }

  /// True for any Gemini/Google-served family. When such a model is reached
  /// through an OpenAI-shaped vendor (relay or Google's own OpenAI-compat
  /// endpoint), the chat protocol adds the Gemini compatibility extensions
  /// (`modalities`, `image_config`, `safety_settings`).
  bool get isGeminiFamily => ModelFamilyClassifier.isGemini(family);

  /// True when this id is a Niji variant of Midjourney (drives the proxy's
  /// `botType` field).
  bool get isNijiVariant => ModelFamilyClassifier.isNijiVariant(modelId);

  /// Whether the model accepts image *input* (multimodal understanding), as
  /// opposed to the generation-side capabilities in [capabilities].
  ///
  /// Drives whether image-viewing tools are offered to agent loops: sending
  /// an `image_url` part to a text-only endpoint either 400s or — worse —
  /// gets silently dropped, so the model answers as if it saw the image.
  ///
  /// Default is true (the historical behavior); only families/ids known to be
  /// text-only opt out — the rule itself lives in the classifier's table.
  bool get acceptsImageInput => !ModelFamilyClassifier.isTextOnlyChat(modelId);

  /// Whether DashScope's *native* chat surface serves this model on its
  /// multimodal endpoint rather than its text one.
  ///
  /// Read by the native chat protocol to pick between the two paths. A fact
  /// about the model, not about the vendor — which is why it is answered
  /// here rather than by a branch inside the protocol.
  bool get needsMultimodalChatSurface => ModelFamilyClassifier.isDashScopeMultimodalChat(modelId);

  /// Whether this is a Claude of the generation (4.5 and earlier) that knows
  /// only the manual thinking form and rejects the adaptive one.
  ///
  /// Read by the ④ protocol to override the vendor's default
  /// `ThinkingDialect`: both generations live on one host under one key, so
  /// the vendor can only say what the *current* spelling is, and this is the
  /// per-model exception. False for anything not recognizably a Claude id.
  bool get usesLegacyAnthropicThinking => ModelFamilyClassifier.isLegacyClaudeThinking(modelId);

  /// Which `thinkingConfig` field generation ③ may send for this model.
  ///
  /// [GeminiThinkingGeneration.none] for anything whose job is to generate
  /// an image or a video, whatever its id: an image request carrying
  /// `thinkingConfig` to a model that does not think is an error, and a relay
  /// name re-described as images-through-chat (`servedBy: chatImage`) says
  /// nothing about whether the model behind it thinks. Otherwise the id's
  /// generation, with the loud-failure guess for ids it cannot place — see
  /// [ModelFamilyClassifier.geminiThinkingGeneration].
  GeminiThinkingGeneration get geminiThinking =>
      capabilities.isImageGenerator || capabilities.isVideoGenerator
      ? GeminiThinkingGeneration.none
      : ModelFamilyClassifier.geminiThinkingGeneration(modelId);

  /// A Gemini 4 model (Neon / Hydrogen / Carbon / Argon): "Hard prompts can
  /// take several minutes. Use background execution, or set HTTP client
  /// timeouts to at least 15 minutes" (the Gemini 4 model pages, 2026-12).
  ///
  /// Read by the dispatcher, which widens the non-streaming deadline for
  /// exactly these models — a property of the model, not of the wire, so it
  /// holds on generateContent and on Interactions alike.
  bool get isGemini4 =>
      geminiThinking == GeminiThinkingGeneration.levelNoMinimal ||
      geminiThinking == GeminiThinkingGeneration.levelXhigh;

  /// True for the `mock-*` ids the simulated long-running-operation path
  /// accepts. Here rather than in the dispatcher because model-id sniffing is
  /// this layer's monopoly.
  bool get isMockModel => ModelFamilyClassifier.isMockModel(modelId);
}
