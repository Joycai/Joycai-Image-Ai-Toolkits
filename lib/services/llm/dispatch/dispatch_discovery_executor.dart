import '../llm_errors.dart';
import '../protocols/protocol.dart';
import '../vendors/vendor_profile.dart';

/// A catalog supplements a live listing. It can replace only a missing listing,
/// never a failed authentication, rate limit or transport error.
Future<List<DiscoveredModel>> discoverWithCatalog(
  LLMTarget target,
  Future<List<DiscoveredModel>> Function(LLMTarget) fetch,
) async {
  List<DiscoveredModel> listed;
  try {
    listed = await fetch(target);
  } catch (e) {
    if (target.vendor.unlistedModels.isEmpty || !_isMissingListing(e)) {
      rethrow;
    }
    return mergeUnlistedModels(target.vendor, const []);
  }
  return mergeUnlistedModels(target.vendor, listed);
}

bool _isMissingListing(Object e) {
  if (e is! LLMApiException) return false;
  if (e.isNonJsonBody) return true;
  return e.statusCode == 404 || e.statusCode == 405;
}

/// [listed] plus [vendor]'s native-surface models
/// ([VendorProfile.unlistedModels]), minus any the listing already covered.
///
/// Appended rather than prepended: the live answer is the authoritative part
/// of the list, and a hardcoded id that upstream has since renamed should
/// read as a trailing extra, not as the headline.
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
