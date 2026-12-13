import '../model_capabilities.dart';
import '../vendors/vendor_profile.dart';

/// Explicit compatibility vocabulary for native alias profiles. Names are
/// stable persistence IDs, not model-ID heuristics. Chat dialects keep their
/// conservative existing descriptor until they have a declared alias contract.
class GenerationProfiles {
  static final byWire = ModelCapabilities.aliasProfilesByWire;

  static List<String> compatible(WireProtocol? wire) => byWire[wire] ?? const [];

  static ModelCapabilities? resolve(String? profile, WireProtocol? wire) {
    if (profile == null) return null;
    if (!compatible(wire).contains(profile)) {
      throw ArgumentError.value(profile, 'generationProfile', 'Incompatible with ${wire?.id}');
    }
    return ModelCapabilities.profiles[profile]!;
  }
}
