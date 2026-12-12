/// **Layer 2 — the vendor.**
///
/// A [VendorProfile] describes one *supplier* of a wire protocol: which
/// protocol family it speaks, how the API key is presented on the wire, and
/// which (if any) vendor-native surfaces replace the family defaults.
///
/// The profile's [id] is the string stored in `llm_channels.type` — the seven
/// historical channel-type values map 1:1 onto vendor profiles, so no channel
/// data migration is needed.
///
/// Layering rule: protocols (layer 1) may call [headers] / [decorateUrl] for
/// authentication, but must never branch on [id] — anything vendor-specific
/// beyond auth belongs either in a dedicated protocol implementation selected
/// by the dispatcher, or in a declarative flag on this profile.
library;

import 'google_service_account_key.dart';

/// The wire-protocol family a vendor serves (**layer 1** identity).
///
/// * [openai] — OpenAI-style REST: `/chat/completions` (+ the sibling
///   `/images/*` and `/videos*` surfaces).
/// * [gemini] — Google GenAI REST: `/models/{m}:generateContent` (+ the
///   sibling `:predict` and `:predictLongRunning` surfaces).
/// * [midjourney] — the open-source midjourney-proxy REST surface (`/mj/*`).
/// * [anthropic] — Anthropic Messages: `POST /messages`, content-block
///   messages, typed SSE events.
/// * [dashscope] — Alibaba DashScope's own REST: three-section
///   `{model, input, parameters}` bodies under `/api/v1/services/aigc/*`,
///   replies nested under `output`, and a `{code, message, request_id}`
///   error envelope none of the other three use. Distinct from an ①-family
///   vendor that merely *hosts* DashScope models behind a compatible face
///   ([Vendors.dashscope]) — that one speaks OpenAI on the wire and only
///   borrows the native image/video surfaces.
enum ProtocolFamily { openai, gemini, midjourney, anthropic, dashscope }

/// The call surface a request belongs to. A protocol serves exactly one
/// surface; a vendor may offer more than one protocol per surface (the menus
/// on [VendorProfile]), and a model may pick one of them
/// (`llm_models.wire_protocol`).
enum Surface { chat, imageGen, videoJob }

/// One concrete wire-protocol implementation the dispatcher can route to —
/// the unit of the per-surface menus below and of the per-model selection
/// stored in `llm_models.wire_protocol`.
///
/// [id] is the stable string stored in the database; renaming an enum value
/// is free, renaming an [id] is a data migration. Values are scarce on
/// purpose: only an implemented protocol earns one, so a stored id always
/// resolves to code that exists.
enum WireProtocol {
  openaiChat('openai-chat', Surface.chat),

  /// OpenAI's Responses API (`POST {base}/responses`) — the ② family in the
  /// standard's numbering. Same base URL, bearer auth and `/models` listing
  /// as [openaiChat], so it is a chat face of the `openai` family rather
  /// than a family of its own; the body (`instructions` + `input` items),
  /// the typed stream events and the replay carrier (whole output items,
  /// [LLMMessage.rawResponseItems]) are all different, which is why it is a
  /// protocol of its own rather than a flag on ① (provider layering 01 §3.1).
  openaiResponses('openai-responses', Surface.chat),
  anthropicChat('anthropic-chat', Surface.chat),
  geminiChat('gemini-chat', Surface.chat),

  /// Gemini's Interactions API (`POST {base}/interactions`) — Google's
  /// current interface beside the classic `:generateContent`. Same key and
  /// host as [geminiChat], but a chat route of its own (the way ①'s `chat`
  /// and `responses` are two routes on one platform): the body (`model` +
  /// `input` steps), the typed SSE events and the replay carrier (the model's
  /// steps verbatim, [LLMMessage.rawInteractionSteps]) are all different,
  /// which is why it is a protocol of its own. Never the auto route: a model
  /// rides it only when the user pins it, because third-party relays of the
  /// Gemini format do not proxy `/interactions`.
  geminiInteractions('gemini-interactions', Surface.chat),
  midjourney('midjourney', Surface.chat),
  dashscopeChat('dashscope-chat', Surface.chat),
  openaiImages('openai-images', Surface.imageGen),

  /// Images through the channel's *chat* face, delivered inside the chat
  /// reply — how most relays serve image models. Not a protocol class of its
  /// own: it names the route the dispatcher's image branches have always
  /// fallen through to, which until it had a name could be taken but not
  /// chosen (a relay's `gpt-image-1` could not be sent through chat). It
  /// resolves to code that exists, so it keeps the scarcity rule.
  chatImage('chat-image', Surface.imageGen),
  xaiImages('xai-images', Surface.imageGen),
  geminiImagen('gemini-imagen', Surface.imageGen),

  /// Gemini native image output through generateContent / streamGenerateContent.
  geminiImage('gemini-image', Surface.imageGen),

  /// Image output through the Interactions API (`response_format: {type:
  /// "image"}`), on the same route address as [geminiInteractions]. Chosen
  /// per model like the chat face, and for the same reason: it is where the
  /// Interactions-only image controls live (`response_format.mime_type`).
  geminiInteractionsImage('gemini-interactions-image', Surface.imageGen),
  dashscopeImagesSync('dashscope-images-sync', Surface.imageGen),
  dashscopeImagesAsync('dashscope-images-async', Surface.imageGen),
  minimaxImages('minimax-images', Surface.imageGen),

  /// Volcengine Ark's Seedream surface: `POST {base}/images/generations` with
  /// Ark's JSON body (references inline as `image`, tier-or-pixel `size`,
  /// group generation, watermark). The OpenAI Images path, so — unlike the
  /// other vendor-native image faces — a relay that passes the body through
  /// serves it at the same place.
  arkImages('ark-images', Surface.imageGen),
  openaiVideos('openai-videos', Surface.videoJob),
  xaiVideos('xai-videos', Surface.videoJob),
  geminiVeo('gemini-veo', Surface.videoJob),
  dashscopeVideo('dashscope-video', Surface.videoJob),
  minimaxVideo('minimax-video', Surface.videoJob),
  minimaxH3BaseVideo('minimax-h3-base-video', Surface.videoJob);

  final String id;
  final Surface surface;
  const WireProtocol(this.id, this.surface);

  /// The enum value a stored id names, or null for an unknown/legacy string —
  /// callers treat null as "auto", never as an error, so a database written
  /// by a newer build degrades to today's routing instead of failing.
  static WireProtocol? tryParse(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final p in values) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// One surface's protocol menu for a (channel, model, kind), as
/// `LLMDispatcher.protocolMenu` resolves it: what the model editor may offer,
/// and what "auto" routes to.
///
/// [auto] is its own field rather than "the first option". The menu lists
/// every route the user may pin, which can be more than the route auto takes:
/// a `qwen-image` on a MiniMax channel is offered MiniMax's image surface but
/// keeps riding chat until someone says otherwise. When non-null it is always
/// one of [options], so "auto · resolves to X" is never a lie.
class ProtocolMenu {
  final Surface surface;
  final List<WireProtocol> options;

  /// What an unset selection routes to. Null when the channel has no route
  /// for this surface at all (an Anthropic relay asked for video), and for a
  /// [fixed] menu.
  final WireProtocol? auto;

  /// One route and nothing to choose, which is not the same answer as "no
  /// route": Midjourney's generation lives inside its own protocol whatever
  /// the model is, so the editor shows no protocol section there rather than
  /// a "this channel cannot" note.
  final bool fixed;

  /// Whether the model's id corroborates [surface] — it classifies into a
  /// family of that surface. False for a relay's `nano-banana-pro` tagged
  /// image: auto is then the channel's default for the kind rather than a
  /// route chosen for the model, and parameters come from the protocol's
  /// default table. The editor says so ("未识别此模型 ID") and explains where
  /// the parameters come from; a recognized model needs neither.
  final bool recognized;

  const ProtocolMenu({
    required this.surface,
    required this.options,
    required this.auto,
    required this.recognized,
  }) : fixed = false;

  const ProtocolMenu.fixed(this.surface)
    : options = const [],
      auto = null,
      fixed = true,
      recognized = true;
}

/// The `anthropic-version` every Anthropic-shaped request must carry.
///
/// Required by Anthropic's own host and by New API's relay of it; MiniMax's
/// compat endpoint does not require it but ignores it. There is no "latest"
/// alias — omitting the header is an error, not a request for the newest
/// version — so a client has to pin one, and this is the only version the
/// current `/messages` shape has ever been served under.
const String anthropicApiVersion = '2023-06-01';

/// Anthropic's own host. Auth differs here from everywhere else: it is the
/// one host that takes *only* `x-api-key`.
const String _anthropicOfficialHost = 'api.anthropic.com';

/// How the API key is put on the wire.
enum AuthScheme {
  /// `Authorization: Bearer <key>` — OpenAI convention, also used by
  /// midjourney-proxy and by New API's Gemini-format relays.
  bearer,

  /// Google's key conventions: `x-goog-api-key` header *and* `?key=` query
  /// parameter (the query form survives header-stripping proxies). Never a
  /// bearer token — Google's own host treats one as an OAuth2 access token
  /// and rejects the request with 401.
  googleApiKey,

  /// [googleApiKey] plus an additional `Authorization: Bearer <key>` header
  /// for third-party hosts that emulate the Gemini dialect but expect
  /// OpenAI-style auth. The bearer header is suppressed automatically when
  /// the endpoint host is `*.googleapis.com`.
  googleApiKeyWithBearerFallback,

  /// Google Cloud Vertex AI / Gemini Enterprise Agent Platform auth: sends an
  /// OAuth2 access token (`ya29.*`) as `Authorization: Bearer <token>`, or a
  /// Google Cloud API key as `x-goog-api-key` — never both, and never `?key=`
  /// in the query string. A service-account JSON key is exchanged for such a
  /// token before the request (`GoogleServiceAccountAuth`).
  googleCloud,

  /// Anthropic's `x-api-key` plus the mandatory `anthropic-version` header,
  /// and — for every host except Anthropic's own — an additional
  /// `Authorization: Bearer <key>`.
  ///
  /// The ④-family compat layers surveyed (New API, MiniMax) accept *either*
  /// spelling and document neither as preferred, while Anthropic itself takes
  /// only `x-api-key` and the `ANTHROPIC_AUTH_TOKEN → Bearer` convention is
  /// just as established in the ecosystem. Sending both is the only choice
  /// that needs no per-relay knowledge; the bearer header is suppressed on
  /// `api.anthropic.com` so a plain API key is never presented there as
  /// something it might be mistaken for.
  anthropicApiKeyWithBearerFallback,
}

/// How a ④ vendor spells "think before answering".
///
/// The ④ hosts this app talks to do not share a vocabulary, so the protocol
/// cannot hardcode one and — by the layering rule — must not ask which
/// vendor it is talking to either. It reads this instead: layer 2 says *which
/// dialect*, layer 1 owns *what the JSON looks like*.
///
/// The vendor's value is a **default**, not the final word. Anthropic's own
/// vocabulary changed between model generations — 4.5 and earlier take only
/// [anthropicBudget], 4.7 and later reject it with a 400 and take only
/// [anthropicAdaptive] — and both generations are served on the same host
/// under the same key. So the ④ protocol resolves the dialect per request:
/// a layer-3 fact about the model (`ModelDescriptor.usesLegacyAnthropicThinking`)
/// overrides the vendor default, and a 400 that names the thinking field
/// flips to the alternate spelling once and remembers it for that endpoint
/// and model (`resolveAnthropicThinkingDialect`). On a relay the model name
/// is free text and the generation cannot be read off it reliably, which is
/// what the retry is for.
enum ThinkingDialect {
  /// No thinking control: the vendor either has none or decides for itself.
  /// Asking for thinking is then a no-op rather than a 400.
  none,

  /// Anthropic's **manual** mode, the only one Claude 4.5 and earlier know:
  /// `{"type": "enabled", "budget_tokens": N}`, where the budget is carved
  /// out of `max_tokens` and has a floor of 1024. Rejected outright (400) by
  /// 4.7 and later. Also what Bailian documents for its ④ face.
  anthropicBudget,

  /// Anthropic's **current** mode, Claude 4.6 and later:
  /// `{"type": "adaptive", "display": "summarized"}` plus a top-level
  /// `output_config: {"effort": …}` carrying the intensity. `display` is sent
  /// explicitly because the newest models default it to `omitted` — the
  /// thinking is still billed, the text just never arrives. Unknown to 4.5
  /// and earlier, which reject `output_config`.
  anthropicAdaptive,

  /// MiniMax M3's: `{"type": "adaptive"}` alone — no `display`, no
  /// `output_config` (its documentation lists neither), no budget to size,
  /// and **off** unless asked, which is the opposite of the current Claude
  /// generation.
  adaptive,

  /// DeepSeek's spelling on the **①** wire: a top-level
  /// `thinking: {"type": "enabled" | "disabled"}` object beside
  /// `reasoning_effort`. The one ① dialect this enum names, because it is the
  /// one where the generic spelling silently fails: DeepSeek's
  /// `reasoning_effort` ladder has no `none`, so `reasoning_effort: "none"` —
  /// what every other ① host takes as "off" — is ignored there and the model
  /// thinks on, and bills on, with nothing in the response saying so. Only
  /// `{"type": "disabled"}` switches it off. A non-DeepSeek ① host would
  /// reject the object as an unknown field, which is why it is per vendor.
  openaiThinkingObject,

  /// Alibaba DashScope's spelling on the **①** wire (compatible mode): a
  /// top-level `enable_thinking: bool`, sent **instead of**
  /// `reasoning_effort` — the reasoning 03 §3 `switch` dialect in its ①
  /// spelling. A plain switch: every level above off means "on".
  ///
  /// Needed because the commercial Qwen3-Max/Plus generation thinks only
  /// when told, and `reasoning_effort` does not tell it — the model silently
  /// never thinks (pitfalls 11 §A9). Qwen documents `reasoning_effort` and
  /// `thinking_budget` as mutually exclusive, and declaring a switch is
  /// itself the statement that this face has no intensity to send. The
  /// newest Qwen (3.7+) also reads `reasoning_effort`; the declaration is the
  /// vendor's default for the face, not a guess about the model.
  openaiEnableThinking,

  /// MiniMax's spelling on the **①** wire: a top-level
  /// `thinking: {"type": "adaptive" | "disabled"}`, sent **instead of**
  /// `reasoning_effort` (docs/api/minimax.md §1, which lists no
  /// `reasoning_effort`). A switch like [openaiEnableThinking]: every level
  /// above off means "on". Differs from [openaiThinkingObject] in the on
  /// value (`adaptive`, not `enabled`) and in sending no intensity.
  ///
  /// It matters for "off": thinking is **on by default** on this face, so the
  /// generic `reasoning_effort: "none"` left the model thinking, and billing
  /// for it, with nothing in the response saying so.
  openaiAdaptiveObject,
}

/// Which name the ① wire's output cap goes out under — a Layer 2 fact.
///
/// The field was renamed inside the family (`max_tokens` →
/// `max_completion_tokens`, usage 04 §3) and hosts moved at different speeds:
/// OpenAI's reasoning models (GPT-5.x, the o-series) reject the old name with
/// a 400 `Unsupported parameter`, while Ollama and the older relays know only
/// the old one, and DeepSeek, Bailian's compatible face and MiniMax document
/// the old name as deprecated but still accepted. So the spelling is declared
/// per vendor rather than guessed per model — a protocol may not sniff the
/// model id to pick it, and one declaration per host is what a relay's
/// free-text model names leave room for. The default is the old name: it is
/// the one every non-OpenAI ① host has been shown to accept.
enum OutputCapField {
  /// `max_tokens` — the original spelling.
  maxTokens('max_tokens'),

  /// `max_completion_tokens` — the current spelling on OpenAI's own host
  /// (and through New API, which passes both through).
  maxCompletionTokens('max_completion_tokens');

  const OutputCapField(this.wireName);

  /// The JSON key as it appears in the request body.
  final String wireName;
}

/// What switching on the host's own web search does for a (channel, model,
/// kind, face), as `LLMDispatcher.serverWebSearch` resolves it — the model
/// editor's one source for whether to show the switch and what to say.
enum ServerWebSearch {
  /// The wire has no switch this app sends: nothing to show.
  unsupported,

  /// ④'s `web_search` server tool: the searches and their sources come back
  /// as blocks and are logged (tools 05 §5).
  withSources,

  /// DashScope's `enable_search` flag (① top level, native `parameters`):
  /// the answer absorbs the results and nothing in the response says a
  /// search ran (pitfalls 11 §A10). Nothing is invented on the response side;
  /// the editor says so instead.
  traceless,
}

class VendorProfile {
  /// Official image Batch is deliberately host-gated; generic relays don't inherit it.
  bool supportsImageBatchAt(String endpoint) =>
      imageBatch &&
      Uri.tryParse(endpoint)?.host == 'api.openai.com' &&
      Uri.tryParse(endpoint)?.scheme == 'https';
  final bool imageBatch;

  /// The chat faces on which this vendor accepts a host-run web search
  /// *switch* — DashScope's `enable_search`, spelled at the top level on ①
  /// and under `parameters` on its native face.
  ///
  /// A declaration, never inferred: `enable_search` is a private extension,
  /// and official OpenAI answers an unknown top-level field with a 400. The ①
  /// adapter checks this set before sending the flag, because a stored
  /// `enable_web_search` travels with the model row (imports, channel-type
  /// changes) to hosts that never had it (tools 05 §5). Empty for every
  /// vendor but Bailian's two. ④'s server tool is not listed here — see
  /// [webSearchOn].
  final Set<WireProtocol> serverWebSearchFaces;

  /// What a stored web-search switch becomes on [face] for this vendor — the
  /// one answer the editor (through `LLMDispatcher.serverWebSearch`) and the
  /// payload builders share, so a switch the editor hides is never sent.
  ///
  /// ④'s `web_search` server tool belongs to the ④ vendors themselves; a
  /// vendor of another family reaching its ④ face (Bailian's
  /// compatible-mode Anthropic endpoint) never declared it, and a flag that
  /// travelled there with the model row must stay home. ① and DashScope
  /// native follow [serverWebSearchFaces].
  ServerWebSearch webSearchOn(WireProtocol face) {
    switch (face) {
      case WireProtocol.anthropicChat:
        return family == ProtocolFamily.anthropic
            ? ServerWebSearch.withSources
            : ServerWebSearch.unsupported;
      case WireProtocol.openaiChat:
      case WireProtocol.dashscopeChat:
        return serverWebSearchFaces.contains(face)
            ? ServerWebSearch.traceless
            : ServerWebSearch.unsupported;
      default:
        return ServerWebSearch.unsupported;
    }
  }

  /// Whether a stored web-search switch is sent on [face] — [webSearchOn]
  /// for the payload builders, which only need yes or no.
  bool sendsWebSearchOn(WireProtocol face) => webSearchOn(face) != ServerWebSearch.unsupported;

  /// Stable id, stored verbatim in `llm_channels.type`.
  final String id;

  /// Which layer-1 protocol family this vendor serves.
  final ProtocolFamily family;

  final AuthScheme auth;

  /// The chat-surface protocols this vendor serves beyond its [family]
  /// default, first entry first. Empty for the common single-face vendor —
  /// the dispatcher then routes by [family] exactly as before this field
  /// existed.
  ///
  /// A non-empty menu makes the *first* entry the vendor's chat default and
  /// the rest per-model alternates (`llm_models.wire_protocol`). More than
  /// one entry is what surfaces the protocol selector in the model editor;
  /// a single-entry menu renders no UI at all.
  final List<WireProtocol> chatMenu;

  /// The vendor-native image protocols serving the model families the
  /// dispatcher routes here (xAI's JSON surface, DashScope's native
  /// surface). Empty everywhere else — a relay listing `qwen-image` keeps
  /// its chat route, because the relay serves it through its own
  /// compatibility layer, not through these surfaces.
  ///
  /// First entry is the default; additional entries are per-model alternates
  /// (DashScope's sync/async pair), gated further by what the concrete model
  /// supports (layer 3).
  final List<WireProtocol> imageMenu;

  /// The vendor-native async-video protocol replacing the family default
  /// (`openaiVideos` / `geminiVeo`), or null to keep the family default.
  final WireProtocol? videoProtocol;

  /// Base-URL derivations for *generic* protocols this vendor serves on an
  /// alternate face — e.g. DashScope's Anthropic-compatible chat lives under
  /// `/apps/anthropic/v1` while the channel stores the compatible-mode base.
  /// The dispatcher rewrites the target's endpoint through this before
  /// handing it to the protocol, so the protocol itself stays vendor-blind.
  ///
  /// Vendor-specific protocols (the DashScope image/video ones) are not
  /// listed here: their path shape is the protocol's own knowledge and they
  /// derive it internally.
  final Map<WireProtocol, String Function(String endpoint)> protocolBases;

  /// Models this vendor serves on a **native** surface, which its `/models`
  /// listing therefore cannot describe.
  ///
  /// A compatible-face listing enumerates the compatible face and nothing
  /// else. MiniMax's `GET /v1/models` answers with the M-series chat models;
  /// `image-01` and `MiniMax-H3` live behind `/v1/image_generation` and
  /// `/v2/video_generation`, which that endpoint has no vocabulary for
  /// (docs/api/minimax.md §5). So "fetch models" on such a channel is not
  /// incomplete by accident — the models it cannot reach are exactly the ones
  /// the vendor's native surfaces were added for, and without this the user
  /// has to know the ids by heart and type them in.
  ///
  /// Merged into discovery rather than replacing it: Midjourney's built-in
  /// catalog *is* the whole answer there, because that proxy serves no
  /// listing at all. This is the additive case.
  final List<UnlistedModel> unlistedModels;

  /// Which thinking spelling this vendor understands by default — the ④
  /// surface's, for the ④ vendors and Bailian; DeepSeek's ① object. Read per
  /// face through [thinkingFor], which lets [thinkingByProtocol] override it.
  final ThinkingDialect thinking;

  /// Per-face overrides of [thinking], for a multi-face vendor whose faces
  /// spell thinking differently. Bailian's ④ face takes the manual budget
  /// form while its ① face takes the `enable_thinking` switch
  /// ([ThinkingDialect.openaiEnableThinking]); one [thinking] value could say
  /// only one of the two. Empty for every single-face vendor, whose requests
  /// are therefore unchanged.
  final Map<WireProtocol, ThinkingDialect> thinkingByProtocol;

  /// The thinking spelling for requests on [face]: the face's override, else
  /// the vendor default. The one place protocols and the editor's reasoning
  /// ladder read the declaration from, so the two cannot disagree.
  ThinkingDialect thinkingFor(WireProtocol face) => thinkingByProtocol[face] ?? thinking;

  /// Whether this vendor understands ④'s `cache_control` breakpoints.
  ///
  /// Opt-in rather than on by default, because declaring it costs nothing to
  /// get right and a whole request to get wrong: marking the prefix requires
  /// sending `system` as a **block array** instead of a plain string, and a
  /// relay that reconstructs the payload rather than forwarding it may not
  /// accept that shape. A host that turns out not to support it fails the
  /// entire request, not just the caching.
  ///
  /// Meaningless outside ④ — ① and ③ have no equivalent and ignore the flag.
  final bool promptCaching;

  /// Whether a channel of this vendor can be saved with an empty API key.
  ///
  /// True only for the locally-hosted runtimes (Ollama, LM Studio), which
  /// serve an OpenAI-compatible surface on localhost with no auth at all.
  /// The key field stays on screen for them — someone may have put a
  /// reverse proxy in front — but it stops being required, because a user
  /// with no key to give was otherwise forced to type a junk character to
  /// get past the check.
  final bool keyOptional;

  /// Whether this vendor also serves its protocol family's *generic* media
  /// surfaces — ① `openaiImages` / `openaiVideos`, ③ `geminiImagen` /
  /// `geminiVeo` — plus images through chat, as protocol choices beyond what
  /// [imageMenu] and [videoProtocol] declare.
  ///
  /// True for the generic hosts and relays, where model names are free text
  /// and the only way to route a `nano-banana-pro` or a `my-sora` correctly is
  /// to let the user say which surface serves it.
  ///
  /// False by default, and for every first-party vendor whose declared menus
  /// are the whole answer: Bailian's compatible face has no `/images`, xAI no
  /// Sora-shaped `/videos`, DeepSeek neither — offering them would put a
  /// guaranteed 404 on the menu. Also false, deliberately, for the local
  /// runtimes (Ollama, LM Studio) until their upstream docs are checked for
  /// an image surface. A family default that is today's route for a
  /// recognized id is still offered regardless (it is auto), so turning this
  /// off never takes a working route away.
  final bool offersFamilyMediaSurfaces;

  /// Whether a Responses request ([WireProtocol.openaiResponses]) must ask
  /// for `include: ["reasoning.encrypted_content"]` to get the encrypted
  /// reasoning back on its reasoning items.
  ///
  /// xAI returns reasoning items without `encrypted_content` unless asked,
  /// and a tool turn replayed without it still answers 200 — only the
  /// continuation of the earlier reasoning is lost, silently (reasoning 03
  /// §7.3, provider layering 01 §9.1). OpenAI (via relays, `store:false`)
  /// attaches it unasked, and whether its own host drops it without the flag
  /// is unverified, so the default sends nothing: every proactively sent
  /// field is one a relay can reject. A declaration, never a vendor-id branch
  /// inside the protocol.
  final bool responsesIncludeEncryptedReasoning;

  /// Whether this OpenAI profile can ask its official endpoint for encrypted
  /// reasoning on stored turns. Custom relays may reject the optional field.
  final bool responsesIncludeStoredEncryptedReasoning;

  bool includesResponsesEncryptedReasoning(String endpoint, {required bool stored}) {
    if (responsesIncludeEncryptedReasoning) return true;
    if (!stored || !responsesIncludeStoredEncryptedReasoning) return false;
    final uri = Uri.tryParse(endpoint);
    return uri?.scheme == 'https' && uri?.host == 'api.openai.com';
  }

  /// The name the ① chat wire sends the output cap under on this vendor's
  /// hosts. See [OutputCapField]; read through [outputCapFieldFor], which
  /// adds the one host that is known by address rather than by profile.
  final OutputCapField outputCapField;

  /// Whether image output MIME formatting rides inside
  /// `generationConfig.imageConfig.imageOutputOptions.mimeType` (Google Cloud
  /// Vertex AI proto schema) instead of AI Studio's single-object
  /// `generationConfig.responseFormat`.
  final bool geminiImageOutputOptions;

  /// Whether Veo long-running operations poll via
  /// `POST /models/{model}:fetchPredictOperation` (Vertex AI) instead of
  /// `GET /{operationName}` (Gemini Developer API).
  final bool usesFetchPredictOperation;

  /// Where this vendor's model listing lives, derived from the stored
  /// endpoint, when it is not `{endpoint}/models` (Vertex AI serves it on the
  /// `v1beta1` Model Garden path). Null means the face's own base.
  final String Function(String endpoint)? discoveryBase;

  /// The cap field for a request to [endpoint]: the declared spelling, or
  /// the new one on OpenAI's own host. By address because the generic ①
  /// profile ([Vendors.openAIRest]) is also every custom relay's — the
  /// "Custom (OpenAI-compatible)" preset, the fallback for an unknown stored
  /// type — and a relay may know only the old name, while `api.openai.com`
  /// rejects it for its reasoning models. The same shape as
  /// [AuthScheme.anthropicApiKeyWithBearerFallback]'s host check: Layer 2
  /// knowledge, keyed on the endpoint, invisible to the protocol.
  OutputCapField outputCapFieldFor(String endpoint) {
    if (outputCapField == OutputCapField.maxCompletionTokens) return outputCapField;
    final host = Uri.tryParse(endpoint)?.host.toLowerCase();
    return host == 'api.openai.com' ? OutputCapField.maxCompletionTokens : outputCapField;
  }

  const VendorProfile({
    this.imageBatch = false,
    required this.id,
    required this.family,
    required this.auth,
    this.chatMenu = const [],
    this.imageMenu = const [],
    this.videoProtocol,
    this.protocolBases = const {},
    this.unlistedModels = const [],
    this.thinking = ThinkingDialect.none,
    this.thinkingByProtocol = const {},
    this.serverWebSearchFaces = const {},
    this.promptCaching = false,
    this.keyOptional = false,
    this.offersFamilyMediaSurfaces = false,
    this.responsesIncludeEncryptedReasoning = false,
    this.responsesIncludeStoredEncryptedReasoning = false,
    this.outputCapField = OutputCapField.maxTokens,
    this.geminiImageOutputOptions = false,
    this.usesFetchPredictOperation = false,
    this.discoveryBase,
  });

  /// The menu of protocols this vendor offers for [surface], honoring the
  /// family default when no explicit menu is declared. This is what the
  /// model editor renders (further intersected with what the concrete model
  /// supports — layer 3's business, applied by the dispatcher).
  List<WireProtocol> menuFor(Surface surface) {
    switch (surface) {
      case Surface.chat:
        if (chatMenu.isNotEmpty) return chatMenu;
        switch (family) {
          case ProtocolFamily.openai:
            return const [WireProtocol.openaiChat];
          case ProtocolFamily.gemini:
            return const [WireProtocol.geminiChat];
          case ProtocolFamily.anthropic:
            return const [WireProtocol.anthropicChat];
          case ProtocolFamily.midjourney:
            return const [WireProtocol.midjourney];
          case ProtocolFamily.dashscope:
            return const [WireProtocol.dashscopeChat];
        }
      case Surface.imageGen:
        return imageMenu;
      case Surface.videoJob:
        return videoProtocol == null ? const [] : [videoProtocol!];
    }
  }

  /// The [unlistedModels] entries [listedIds] has not already covered.
  ///
  /// Compared case-insensitively: a relay that happens to list `minimax-h3`
  /// in lower case has covered `MiniMax-H3`, and two rows for one model is a
  /// worse answer than the one we started with.
  List<UnlistedModel> unlistedBeyond(Iterable<String> listedIds) {
    if (unlistedModels.isEmpty) return const [];
    final seen = listedIds.map((id) => id.toLowerCase()).toSet();
    return unlistedModels.where((m) => !seen.contains(m.id.toLowerCase())).toList();
  }

  static bool _isGoogleOAuthToken(String apiKey) => apiKey.trim().startsWith('ya29.');

  /// Request headers for this vendor. [endpoint] is needed because
  /// [AuthScheme.googleApiKeyWithBearerFallback] keys off the endpoint host.
  Map<String, String> headers(String apiKey, String endpoint) {
    // An empty key is a real state now that [keyOptional] vendors exist, and
    // `Authorization: Bearer ` (empty value) is not the same request as no
    // Authorization header at all — some local runtimes and proxies reject
    // the former. Only the key-bearing headers drop out: `anthropic-version`
    // is a protocol requirement, not authentication, and must survive.
    // [downloadHeaders] and [decorateUrl] already guard on empty the same way.
    final bool keyed = apiKey.isNotEmpty;
    switch (auth) {
      case AuthScheme.bearer:
        return {'Content-Type': 'application/json', if (keyed) 'Authorization': 'Bearer $apiKey'};
      case AuthScheme.googleApiKey:
        return {'Content-Type': 'application/json', if (keyed) 'x-goog-api-key': apiKey};
      case AuthScheme.googleCloud:
        // A service-account document is exchanged for a token before the
        // request (GoogleServiceAccountAuth); if one still arrives here,
        // sending its private key as a credential would be a leak.
        if (GoogleServiceAccountKey.looks(apiKey)) {
          return {'Content-Type': 'application/json'};
        }
        return {
          'Content-Type': 'application/json',
          if (keyed)
            if (_isGoogleOAuthToken(apiKey))
              'Authorization': 'Bearer $apiKey'
            else
              'x-goog-api-key': apiKey,
        };
      case AuthScheme.googleApiKeyWithBearerFallback:
        final headers = {'Content-Type': 'application/json', if (keyed) 'x-goog-api-key': apiKey};
        final host = Uri.tryParse(endpoint)?.host ?? '';
        if (keyed && !host.endsWith('googleapis.com')) {
          headers['Authorization'] = 'Bearer $apiKey';
        }
        return headers;
      case AuthScheme.anthropicApiKeyWithBearerFallback:
        final headers = {
          'Content-Type': 'application/json',
          if (keyed) 'x-api-key': apiKey,
          'anthropic-version': anthropicApiVersion,
        };
        final host = Uri.tryParse(endpoint)?.host ?? '';
        if (keyed && host != _anthropicOfficialHost) {
          headers['Authorization'] = 'Bearer $apiKey';
        }
        return headers;
    }
  }

  /// Headers for downloading a vendor-hosted asset — the video/image URI a
  /// generation job hands back, fetched with a plain GET from a CDN or relay
  /// rather than an API surface (so [headers]' Content-Type would be wrong
  /// and the full auth ritual unnecessary).
  ///
  /// Keyed off the auth scheme so the decision lives on this layer: the task
  /// executor used to branch on the protocol family itself, and since each
  /// side silently ignores the header it doesn't recognize, the next
  /// non-bearer vendor would have sent the wrong header with no error
  /// anywhere — just a 403 on download.
  Map<String, String> downloadHeaders(String apiKey) {
    if (apiKey.isEmpty) return const {};
    switch (auth) {
      case AuthScheme.googleApiKey:
      case AuthScheme.googleApiKeyWithBearerFallback:
        return {'x-goog-api-key': apiKey};
      case AuthScheme.googleCloud:
        if (GoogleServiceAccountKey.looks(apiKey)) return const {};
        return _isGoogleOAuthToken(apiKey)
            ? {'Authorization': 'Bearer $apiKey'}
            : {'x-goog-api-key': apiKey};
      case AuthScheme.bearer:
      case AuthScheme.anthropicApiKeyWithBearerFallback:
        return {'Authorization': 'Bearer $apiKey'};
    }
  }

  /// Vendor-specific URL decoration. Google-keyed vendors append the
  /// documented `?key=` query parameter (preserving existing parameters such
  /// as `alt=sse`); every other scheme returns the URL untouched so the key
  /// never leaks into a query string.
  ///
  /// Written as an exhaustive switch rather than "everything except bearer
  /// gets `?key=`": that spelling silently opted each *new* scheme into
  /// Google's query-parameter convention, so an Anthropic request would have
  /// gone out with the key in its URL — and into every log that prints one.
  Uri decorateUrl(Uri url, String apiKey) {
    if (apiKey.isEmpty) return url;
    switch (auth) {
      case AuthScheme.googleApiKey:
      case AuthScheme.googleApiKeyWithBearerFallback:
        return url.replace(queryParameters: {...url.queryParameters, 'key': apiKey});
      case AuthScheme.bearer:
      case AuthScheme.googleCloud:
      case AuthScheme.anthropicApiKeyWithBearerFallback:
        return url;
    }
  }
}

/// One model a vendor serves on a surface its listing endpoint does not
/// describe. See [VendorProfile.unlistedModels].
///
/// Deliberately not a [DiscoveredModel]: that type belongs to layer 1 and
/// carries the raw listing payload, which by definition does not exist here.
class UnlistedModel {
  /// The id exactly as the generation endpoint expects it. Case matters —
  /// `MiniMax-H3` is what `/v2/video_generation` accepts.
  final String id;

  /// Shown beside the id in the model picker. Says which surface serves it,
  /// because that is the thing the listing failed to convey.
  final String description;

  const UnlistedModel(this.id, {this.description = ''});
}

/// Returns [url] with the `key` query parameter masked, safe for logging.
///
/// URLs built by [VendorProfile.decorateUrl] can embed the plaintext API key;
/// anything that prints a full request URL (console log, debug log files)
/// must go through this first so the key never leaves the process.
String redactUrl(Uri url) {
  if (!url.queryParameters.containsKey('key')) return url.toString();
  return url.replace(queryParameters: {...url.queryParameters, 'key': '***MASKED***'}).toString();
}

/// Default Gemini sibling of a compatible base. Explicit channel route paths
/// take precedence; keep reverse-proxy prefixes and already-native bases.
String geminiImageBase(String endpoint) {
  final base = endpoint.replaceFirst(RegExp(r'/+$'), '');
  if (base.endsWith('/v1beta/openai')) return base.substring(0, base.length - 7);
  if (base.endsWith('/v1')) return '${base.substring(0, base.length - 3)}/v1beta';
  final uri = Uri.tryParse(base);
  if (uri != null && uri.hasAuthority && uri.path.isEmpty) return '$base/v1beta';
  return base;
}

/// The Vertex Model Garden listing base: the endpoint's host with
/// `/v1beta1/publishers/google`, since `/v1/.../models` (Express and
/// project-scoped) returns 404 (docs/api/google-cloud-vertex.md).
String geminiVertexDiscoveryBase(String endpoint) {
  final uri = Uri.tryParse(endpoint.trim());
  if (uri == null || !uri.hasAuthority) return endpoint;
  return '${uri.scheme}://${uri.authority}/v1beta1/publishers/google';
}

/// The Vertex base the Interactions API lives on: the project address with the
/// trailing `/publishers/google` stripped (`…/v1beta1/projects/{p}/locations/{l}`),
/// so the protocol's `/interactions` lands at
/// `…/v1beta1/projects/{p}/locations/{l}/interactions`.
///
/// Total by construction — it never throws, because `ChannelRoutes.legacy` and
/// `withRoute` call it on the read path. A Vertex **Express** endpoint
/// (`…/v1beta1/publishers/google`, no project) has no project to build the address
/// from, so it is returned unchanged; the protocol refuses it at request time
/// with a message that says to use a project endpoint instead.
String geminiInteractionsVertexBase(String endpoint) {
  final base = endpoint.replaceFirst(RegExp(r'/+$'), '');
  if (!base.contains('/projects/')) return base;
  const suffix = '/publishers/google';
  return base.endsWith(suffix) ? base.substring(0, base.length - suffix.length) : base;
}
