import '../protocols/protocol.dart';

/// Hint for sizing a deadline when the wire carries no output cap. Sending it
/// as maxTokens would change the request and could exceed the model's limit.
const String expectedOutputTokensKey = 'expectedOutputTokens';

/// Inputs are resolved by the dispatcher. No vendor or wire selection here.
abstract final class DispatchDeadlinePolicy {
  // The adapter runs submit + polling inside a single request.
  static const submitAndPoll = Duration(minutes: 11);
  static const asyncImage = Duration(minutes: 10);
  static const _singleImage = Duration(minutes: 5);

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
  /// either wire (the Gemini 4 flag is a model property). The
  /// output-cap scaling still applies above it, up to a generous ceiling.
  static const Duration _gemini4Deadline = Duration(minutes: 15);
  static const Duration _gemini4MaxDeadline = Duration(minutes: 20);

  /// Long synchronous answers may take several minutes before the first byte.
  /// Prefer an actual cap over a caller's estimate, then the protocol default.
  static Duration chat(
    LLMTarget target,
    Map<String, dynamic>? options, {
    required int defaultTokens,
  }) {
    final hint = options?[expectedOutputTokensKey];
    final tokens =
        outputCapFor(target, options) ?? (hint is num && hint >= 1 ? hint.toInt() : defaultTokens);
    final deadline =
        _nonGenerationAllowance + Duration(seconds: tokens ~/ _assumedOutputTokensPerSecond);
    final floor = target.model.isGemini4 ? _gemini4Deadline : const Duration(minutes: 2);
    final ceiling = target.model.isGemini4 ? _gemini4MaxDeadline : _maxChatDeadline;
    if (deadline < floor) return floor;
    return deadline > ceiling ? ceiling : deadline;
  }

  static Duration images(Map<String, dynamic>? options) {
    final images = _requestedImageCount(options);
    if (images <= 1) return _singleImage;
    final scaled = _singleImage + _perExtraImage * (images - 1);
    return scaled > _maxGroupDeadline ? _maxGroupDeadline : scaled;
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
}
