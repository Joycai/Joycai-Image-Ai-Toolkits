import '../vendors/vendor_profile.dart';

/// What a video submission hands back: the upstream operation id
/// together with the wire surface that issued it.
///
/// Persist [origin] and [surfaceId] beside the operation id. The surface alone
/// cannot establish which service issued the id.
class LLMOperationTicket {
  final String name;
  final WireProtocol? surface;
  final String origin;

  /// Reference images included in the submission. Simulated jobs use zero.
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
