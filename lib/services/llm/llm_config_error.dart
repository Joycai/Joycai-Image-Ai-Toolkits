/// Why a model identifier could not be turned into a request configuration.
enum LLMConfigErrorKind {
  /// No model row for the identifier (deleted, or a stale reference).
  modelNotFound,

  /// The model row has no channel.
  noChannel,

  /// The model's channel row no longer exists.
  channelNotFound,

  /// The channel has no API key, and its vendor does not work without one.
  missingApiKey,

  /// The model rides a route its channel no longer offers. Never answered by
  /// quietly sending over the primary route instead: the model's parameters
  /// were set for the route it chose, and on another wire they are a
  /// cross-protocol request (standard 02 §2).
  routeNotFound,

  /// The channel's key is a credential document that cannot be used (an
  /// incomplete Google service-account JSON).
  invalidCredentials,
}

/// A request that cannot be sent as configured. Thrown before any network
/// traffic, so it is never retried and never billed.
///
/// Typed rather than a bare `Exception` so callers can tell a configuration
/// problem from a provider failure without matching prose, and so the
/// message can name what to fix.
class LLMConfigException implements Exception {
  final LLMConfigErrorKind kind;
  final String message;

  const LLMConfigException(this.kind, this.message);

  @override
  String toString() => message;
}
