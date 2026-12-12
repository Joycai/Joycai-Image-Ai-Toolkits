import 'dart:convert';

import '../../models/llm_channel.dart';
import '../../models/llm_model.dart';
import 'channel_routes.dart';
import 'llm_dispatcher.dart';
import 'responses_session_scope.dart';
import 'vendors/platforms.dart';
import 'vendors/vendors.dart';

/// The parameters that belong to a (model, route) pair rather than to the
/// model — the one list switching and saving both act on (standard 03 §1–2).
///
/// Each has evidence that the same model on the same channel needs a
/// different value per wire: the reasoning ladder differs per face
/// (`LLMDispatcher.reasoningLadder`), the thinking switch is read by ④ alone
/// in a per-face dialect, the output cap is required on ④ but optional
/// elsewhere, under a per-vendor field name, and the server-side session
/// switch applies to Interactions. Responses has its own connection grant.
/// Web search is kept on the model and checked per route at send time.
class RouteParams {
  final int? maxOutputTokens;
  final bool enableThinking;
  final String? reasoningEffort;

  /// The server-side session switch ([LLMModel.serverSession]).
  /// Read by Gemini Interactions.
  final bool serverSession;

  const RouteParams({
    this.maxOutputTokens,
    this.enableThinking = false,
    this.reasoningEffort,
    this.serverSession = false,
  });

  /// Never configured: nothing is sent.
  static const RouteParams empty = RouteParams();

  factory RouteParams.ofModel(LLMModel model) => RouteParams(
    maxOutputTokens: model.maxOutputTokens,
    enableThinking: model.enableThinking,
    reasoningEffort: model.reasoningEffort,
    serverSession: model.serverSession,
  );

  bool get isEmpty =>
      maxOutputTokens == null && !enableThinking && reasoningEffort == null && !serverSession;

  Map<String, Object> toJson() => {
    'max_output_tokens': ?maxOutputTokens,
    if (enableThinking) 'enable_thinking': true,
    'reasoning_effort': ?reasoningEffort,
    if (serverSession) 'server_session': true,
  };

  /// Field by field; a malformed value reads as unset, never as something
  /// to send.
  static RouteParams fromJson(Object? json) {
    if (json is! Map) return empty;
    final cap = json['max_output_tokens'];
    final effort = json['reasoning_effort'];
    return RouteParams(
      maxOutputTokens: cap is int && cap > 0 ? cap : null,
      enableThinking: json['enable_thinking'] == true,
      reasoningEffort: effort is String && effort.isNotEmpty ? effort : null,
      serverSession: json['server_session'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RouteParams &&
      other.maxOutputTokens == maxOutputTokens &&
      other.enableThinking == enableThinking &&
      other.reasoningEffort == reasoningEffort &&
      other.serverSession == serverSession;

  @override
  int get hashCode => Object.hash(maxOutputTokens, enableThinking, reasoningEffort, serverSession);

  @override
  String toString() =>
      'RouteParams(cap: $maxOutputTokens, thinking: $enableThinking, '
      'effort: $reasoningEffort, serverSession: $serverSession)';
}

/// How a stored model sits on its channel's routes. Pure; reads the raw
/// `active_route` / `route_params` / `wire_protocol` columns.
class ModelRoutes {
  ModelRoutes._();

  /// Whether [model] rides a route at all: chat-surface models do, image and
  /// video models pick a dedicated endpoint instead.
  static bool usesRoutes(LLMModel model) =>
      LLMDispatcher.surfaceForModel(model.modelId, tag: model.tag) == Surface.chat;

  /// The parameters parked for [model]'s other routes, by route.
  static Map<RouteKind, RouteParams> parked(LLMModel model) {
    final raw = model.routeParams;
    if (raw == null || raw.trim().isEmpty) return const {};
    Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const {};
    }
    if (json is! Map) return const {};
    return {
      for (final entry in json.entries)
        ?RouteKind.tryParse(entry.key as String?): RouteParams.fromJson(entry.value),
    };
  }

  /// [parked] as the `route_params` column, or null when there is nothing.
  static String? encodeParked(Map<RouteKind, RouteParams> parked) {
    if (parked.isEmpty) return null;
    return jsonEncode({for (final e in parked.entries) e.key.id: e.value.toJson()});
  }

  /// The route [model] chose explicitly: its `active_route`, else — for a row
  /// written before routes — the chat face its `wire_protocol` pinned. Null
  /// means "follow the primary route".
  static RouteKind? explicitRoute(LLMModel model) {
    if (!usesRoutes(model)) return null;
    final stored = RouteKind.tryParse(model.activeRoute);
    if (stored != null) return stored;
    final pin = WireProtocol.tryParse(model.wireProtocol);
    return pin == null ? null : RouteKind.ofFace(pin);
  }

  /// The route a *request* for [model] takes on [routes], or null when the
  /// model chose a route the channel no longer offers — which the resolver
  /// reports rather than quietly sending over the primary route with
  /// parameters set for another wire (standard 02 §2).
  ///
  /// A legacy pin the channel does not offer is the exception: before routes
  /// such a pin was stale and silently degraded to the channel default, so
  /// it still does — the one reading that keeps every old row's request
  /// unchanged.
  static RouteKind? requestRoute(LLMModel model, ChannelRoutes routes) {
    if (!usesRoutes(model)) return routes.primary.kind;
    final stored = RouteKind.tryParse(model.activeRoute);
    if (stored != null) return routes.has(stored) ? stored : null;
    final legacy = explicitRoute(model);
    if (legacy != null && routes.has(legacy)) return legacy;
    return routes.primary.kind;
  }

  /// The route to *show* for [model]: [requestRoute], falling back to the
  /// primary so a list or an estimate never fails on a missing route.
  static RouteKind displayRoute(LLMModel model, ChannelRoutes routes) =>
      requestRoute(model, routes) ?? routes.primary.kind;

  /// The routes [model] has enabled on [routes], its current one first: the
  /// current route plus every route with parked parameters, in the channel's
  /// order. Routes the channel offers but the model never enabled are not
  /// here — the editor shows them as "add".
  static List<RouteKind> enabledRoutes(LLMModel model, ChannelRoutes routes) {
    final current = displayRoute(model, routes);
    final parkedKinds = parked(model).keys.toSet();
    return [
      current,
      for (final k in routes.kinds)
        if (k != current && parkedKinds.contains(k)) k,
    ];
  }
}

/// A channel as one model sees it: the flat vendor / endpoint / protocol
/// selection of the route that model rides, which is what every reader that
/// predates routes asks a channel for (standard 02 §2, "按模型的线路看渠道").
///
/// Replaces "find the channel by id, read its `type` and `endpoint`"
/// wherever the answer feeds a protocol question — a request, a descriptor,
/// a capability gate. Reading the channel's flat columns there instead would
/// answer for the primary route after the model moved to another one.
class RoutedChannel {
  final ChannelRoutes routes;

  /// The route answered for: the model's, or the primary when the model
  /// rides none (media) or its route is gone ([missing]).
  final RouteKind route;

  /// The model chose a route the channel no longer offers. A request must
  /// fail on this; a list or an estimate uses the primary route instead.
  final bool missing;

  /// Vendor profile id serving [route] — what `LLMModelConfig.channelType`
  /// and every dispatcher static take.
  final String channelType;

  /// [route]'s full base address.
  final String endpoint;

  /// The protocol selection to hand the dispatcher: the chat face of
  /// [route] when it is not the vendor's own default, the media selection
  /// for image and video models.
  final String? wireProtocol;

  const RoutedChannel._({
    required this.routes,
    required this.route,
    required this.missing,
    required this.channelType,
    required this.endpoint,
    required this.wireProtocol,
  });

  Map<WireProtocol, String> get faceBases => routes.faceBases;

  bool usesResponses(LLMModel model) =>
      LLMDispatcher.resolvedChatFace(
        channelType: channelType,
        modelId: model.modelId,
        tag: model.tag,
        wireProtocol: wireProtocol,
      ) ==
      WireProtocol.openaiResponses;

  /// Null on other protocols or if the model's intended route is missing.
  String? responsesGrantFor(LLMChannel channel, LLMModel model) {
    if (missing || !usesResponses(model)) return null;
    final base = LLMDispatcher.protocolBase(
      WireProtocol.openaiResponses,
      endpoint,
      faceBases,
      Vendors.byId(channelType),
    );
    return responsesConnectionScope(
      channelId: channel.id,
      channelType: channelType,
      base: base,
      revision: channel.responsesRevisionForRoute(route.id),
      route: route.id,
    );
  }

  /// The address a route would use if dispatched as Responses.
  static String? responsesBaseForRoute(ChannelRoutes routes, RouteKind kind) {
    final endpoint = routes.addressOf(kind);
    final vendor = routes.vendorOf(kind);
    if (endpoint == null || vendor == null) return null;
    return LLMDispatcher.protocolBase(
      WireProtocol.openaiResponses,
      endpoint,
      routes.faceBases,
      Vendors.byId(vendor),
    );
  }

  static ChannelRoutes routesOf(LLMChannel channel) =>
      ChannelRoutes.resolve(channel.type, channel.endpoint, channel.routes);

  /// The channel through its primary route — discovery, probes, anything
  /// asked of the channel rather than of a model on it.
  factory RoutedChannel.primary(LLMChannel channel) {
    final routes = routesOf(channel);
    return RoutedChannel._(
      routes: routes,
      route: routes.primary.kind,
      missing: false,
      channelType: routes.primaryVendorId,
      endpoint: routes.primaryAddress,
      wireProtocol: null,
    );
  }

  factory RoutedChannel.forModel(LLMChannel channel, LLMModel model) {
    final routes = routesOf(channel);
    if (!ModelRoutes.usesRoutes(model)) {
      // Interactions is a chat route. The classic image/video surfaces still
      // need the generateContent base, especially on project-scoped Vertex.
      final base = routes.primary.kind == RouteKind.geminiInteractions
          ? routes.addressOf(RouteKind.gemini) ?? routes.primaryAddress
          : routes.primaryAddress;
      return RoutedChannel._(
        routes: routes,
        route: routes.primary.kind,
        missing: false,
        channelType: routes.primaryVendorId,
        endpoint: base,
        wireProtocol: model.wireProtocol,
      );
    }
    final requested = ModelRoutes.requestRoute(model, routes);
    final kind = requested ?? routes.primary.kind;
    final vendorId = routes.vendorOf(kind)!;
    final face = kind.face;
    final vendorDefault = Vendors.byId(vendorId).menuFor(Surface.chat).first;
    return RoutedChannel._(
      routes: routes,
      route: kind,
      missing: requested == null,
      channelType: vendorId,
      endpoint: routes.addressOf(kind)!,
      // The default face needs no pin; one the row already spelled out is
      // kept verbatim so nothing downstream sees a different selection.
      wireProtocol: face != vendorDefault || model.wireProtocol == face.id ? face.id : null,
    );
  }
}
