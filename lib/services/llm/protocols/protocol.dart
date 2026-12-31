import 'dart:async';

import '../llm_types.dart';
import '../model_descriptor.dart';
import '../vendors/vendor_profile.dart';
import 'protocol_transport.dart' show LLMLogger;

export '../endpoint.dart' show trimBaseUrl;
// The shared async-job poll loop (cancel probe, sliced sleep, consecutive
// failure tolerance, non-retryable abandon) — see job_poll.dart.
export '../job_poll.dart';
export '../output_spec.dart' show parseWxH;
// Every debug-log line that prints a request URL must redact it first —
// Google-keyed vendors carry `?key=<API_KEY>` in the URL (VendorProfile
// .decorateUrl), and relying on the log sink's regex to catch it made one
// mechanism's bug a credential leak. Re-exported here so protocols need no
// extra import.
export '../vendors/vendor_profile.dart' show redactUrl;
export 'protocol_images.dart';
export 'protocol_response.dart';
export 'protocol_transport.dart';
export 'protocol_video.dart';

/// **Layer 1 — the protocol.**
///
/// A protocol is one *wire format*: an endpoint shape, a request payload, a
/// response/stream parsing rule. Protocols are stateless and vendor-agnostic —
/// the only vendor input they take is authentication ([VendorProfile.headers] /
/// [VendorProfile.decorateUrl]) and the only model input is the resolved
/// [ModelDescriptor]. A protocol must never branch on a vendor id and never
/// sniff a model id.
///
/// The dispatcher (`llm_dispatcher.dart`) composes the three layers: it picks
/// the protocol from `vendor.family` + `model.family` and hands the protocol a
/// fully-resolved [LLMTarget].

/// Everything a protocol needs to execute one request: the channel config
/// (endpoint, key, proxy), the vendor profile (auth) and the model descriptor
/// (capabilities, extension flags).
class LLMTarget {
  final LLMModelConfig config;
  final VendorProfile vendor;
  final ModelDescriptor model;

  const LLMTarget({required this.config, required this.vendor, required this.model});

  Map<String, String> headers() => vendor.headers(config.apiKey, config.endpoint);

  Uri decorateUrl(Uri url) => vendor.decorateUrl(url, config.apiKey);
}

/// The output cap this request carries, in tokens, or null for "send none".
///
/// The one place the protocol layer ranks its sources, so every chat wire
/// agrees: a per-request `options['maxTokens']` first (the channel probe asks
/// for one token so a connection test does not pay for a generation), then
/// the model's stored cap ([LLMModelConfig.maxOutputTokens], the user's
/// declaration in the model editor), then nothing. Null means the family's
/// own behaviour — ①②③ leave the field off and the host applies its default,
/// ④ substitutes `anthropicDefaultMaxTokens` because its field is mandatory.
/// A stored cap is deliberately not clamped against the context window here:
/// a hosted endpoint refuses an impossible request audibly, a local runtime
/// truncates on its own, and a silent rewrite would be a third behaviour the
/// user cannot see. The editor warns instead.
int? outputCapFor(LLMTarget target, Map<String, dynamic>? options) =>
    requestedMaxTokens(options) ?? target.config.maxOutputTokens;

/// Synchronous + streaming conversation surface.
abstract class ChatProtocol {
  Future<LLMResponse> generate(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  });

  /// Whether [generateStream] declares client tools and can return complete
  /// calls through [LLMResponseChunk.toolCallPart].
  ///
  /// False by default, because assembling a call out of deltas is real
  /// machinery and each family needs its own: ④ buffers `input_json_delta`
  /// per content-block index, while on ① `function.arguments` arrives
  /// fragmented across chunks and `delta.tool_calls[].index` — not `id`,
  /// which is fragmented too — is the only reliable grouping key
  /// (docs/api/tools.md §4).
  ///
  /// ① and DashScope's native face share one accumulator
  /// (`StreamingToolCallAccumulator`) because they share the wire spelling;
  /// ④ and ③ each have their own. A new family arrives without one, hence the
  /// default.
  ///
  /// `LLMService.request` reads this (via `LLMDispatcher.streamSupportsTools`)
  /// and falls back to [generate] where it is false. Overriding it without
  /// implementing the accumulator means a tool-bearing request silently
  /// answers as though no tools existed — the one failure mode an agent loop
  /// cannot detect.
  bool get streamingDeclaresTools => false;

  /// [tools] is ignored unless [streamingDeclaresTools] is true.
  ///
  /// Streaming matters for a tool-bearing request even though an agent loop
  /// cannot act on a partial batch — it needs every call in the message
  /// before it can pair a single result. The reason is not incremental
  /// consumption but **keeping the request alive**: `LLMService`'s streaming
  /// guard is per chunk and resets on every one, where the non-streaming
  /// guard has to cover the whole generation. A 6-7 K-token answer has no
  /// realistic flat deadline, which is what made every Prompt Assistant
  /// delivery time out mid-write (docs/plans/2026-08-assistant-timeout.md).
  Stream<LLMResponseChunk> generateStream(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
    LLMLogger? logger,
  });
}

/// Single-shot image generation/editing surface (no streaming).
abstract class ImageGenProtocol {
  Future<LLMResponse> generateImage(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    LLMLogger? logger,
  });
}

/// Asynchronous job surface: submit returns an operation id, poll reports
/// status. Poll results use the Veo-shaped envelope
/// (`{done, response: {generateVideoResponse: ...}}`) the task executor
/// already speaks, regardless of the upstream's native format.
/// What a video surface hands back from an accepted submit: the upstream
/// job id, and how many reference images (first frame, last frame,
/// references) this client actually put in the body — counted after an
/// unreadable attachment was dropped and after a surface's own exclusions
/// (xAI keeps the first frame over its references; MiniMax keeps frames
/// over references), so the number is what upstream received, never what
/// the user picked. Published on the submit's usage row as
/// `inputImageCountKey` — the same key the images protocols publish — so a
/// fee group charges a video's frames the way it charges an edit's
/// references (`D2e`; xAI prices both at \$0.01).
class VideoSubmission {
  final String requestId;
  final int inputImages;

  final num? inputVideoSeconds;
  const VideoSubmission(this.requestId, {this.inputImages = 0, this.inputVideoSeconds = 0});
}

abstract class VideoJobProtocol {
  Future<VideoSubmission> submit(
    LLMTarget target,
    List<LLMMessage> history, {
    Map<String, dynamic>? options,
    LLMLogger? logger,
  });

  Future<Map<String, dynamic>> poll(
    LLMTarget target,
    String operationName, {
    Map<String, dynamic>? options,
    LLMLogger? logger,
  });
}

/// An async job surface that can also be *stopped* upstream.
///
/// Optional, and deliberately not folded into [VideoJobProtocol]: most
/// upstreams have no cancel at all, and the ones that do disagree about what
/// it means. Implementing this is a claim that abandoning the local task can
/// be made to mean something upstream — the dispatcher asks whether the
/// resolved protocol implements it and skips the call otherwise, so a family
/// without one keeps today's behaviour (give up locally, let the job run).
///
/// Best-effort by contract: a cancel that upstream refuses is a fact to log,
/// not a task failure. The local task is already going away either way.
abstract class CancellableJobProtocol {
  /// Returns what upstream reports it did, or null when it declined (or when
  /// the task was past the point where cancelling is safe). Implementations
  /// must not throw for an ordinary refusal.
  Future<String?> cancel(LLMTarget target, String operationName, {LLMLogger? logger});
}

/// A model surfaced by a [DiscoveryProtocol] listing.
class DiscoveredModel {
  final String modelId;
  final String displayName;
  final String description;
  final Map<String, dynamic> rawData;

  DiscoveredModel({
    required this.modelId,
    required this.displayName,
    this.description = '',
    required this.rawData,
  });
}

/// Model listing surface.
abstract class DiscoveryProtocol {
  Future<List<DiscoveredModel>> fetchModels(LLMTarget target);
}

String? readStringOption(Map<String, dynamic>? options, String key) {
  final v = options?[key];
  if (v is String && v.isNotEmpty) return v;
  return null;
}

/// [options] with its `imageSize` checked against the size control the
/// target's model declares (layer 3) — the same guard DashScope's payload
/// has always applied (`ParamSpec.normalize`), for every other image route.
///
/// A size the model does not take — kept from a model of another family, a
/// hand-typed `WxH` past gpt-image-2's area cap, `4K` on a Gemini that stops
/// at 2K — used to go out as stored, and the answer was a 400 at best and a
/// silently re-sized (and re-priced) picture at worst. It is replaced by the
/// control's default and the swap is logged. Returned unchanged when the
/// model declares no size control, when no size was chosen, or when the
/// chosen one is valid.
Map<String, dynamic>? optionsWithCheckedSize(
  LLMTarget target,
  Map<String, dynamic>? options, {
  LLMLogger? logger,
}) {
  final raw = options?['imageSize'];
  if (raw is! String || raw.isEmpty) return options;
  final spec = target.model.capabilities.imageParams.where((p) => p.key == 'imageSize').firstOrNull;
  if (spec == null || spec.isValid(raw)) return options;
  final fallback = spec.defaultValue;
  logger?.call(
    'Size "$raw" is not one ${target.config.modelId} accepts; sending '
    '"$fallback" instead.',
    level: 'WARN',
  );
  return {...options!, 'imageSize': fallback};
}
