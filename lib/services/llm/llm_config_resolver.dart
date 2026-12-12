import 'package:flutter/foundation.dart';

import '../../models/llm_model.dart';
import '../../models/media_pricing.dart';
import '../../models/pricing_group.dart';
import '../../models/spec_rate.dart';
import '../catalogue/builtin_model_specs.dart';
import '../db/database_service.dart';
import 'generation/generation_profile_store.dart';
import 'llm_types.dart';
import 'model_routes.dart';
import 'vendors/vendors.dart';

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

class LLMConfigResolver {
  LLMConfigResolver({DatabaseService? database}) : _db = database ?? DatabaseService();

  final DatabaseService _db;

  /// Refuses a channel with no API key unless its vendor declares that it
  /// works keyless ([VendorProfile.keyOptional] — the local runtimes).
  ///
  /// Without this the request went out with no auth header at all
  /// ([VendorProfile.headers] drops it for an empty key) and came back as a
  /// provider 401 that names neither the channel nor the missing key
  /// (standard 11 §D39). Whitespace counts as empty: a pasted blank is the
  /// usual way a key goes missing.
  @visibleForTesting
  static void requireApiKey({
    required String channelType,
    required String apiKey,
    required String channelName,
    required String modelId,
  }) {
    if (apiKey.trim().isNotEmpty) return;
    if (Vendors.byId(channelType).keyOptional) return;
    throw LLMConfigException(
      LLMConfigErrorKind.missingApiKey,
      'Channel "$channelName" has no API key, so "$modelId" cannot be '
      'requested. Add the key in the channel settings.',
    );
  }

  Future<LLMModelConfig> resolveConfig(
    dynamic modelIdentifier, {
    Function(String, {String level})? logger,
  }) async {
    final models = await _db.getModels();

    LLMModel modelData;

    if (modelIdentifier is int) {
      modelData = models.firstWhere(
        (m) => m.id == modelIdentifier,
        orElse: () => throw LLMConfigException(
          LLMConfigErrorKind.modelNotFound,
          'Model with PK $modelIdentifier not found (it may have been '
          'deleted).',
        ),
      );
    } else {
      // Fallback for legacy string IDs (takes the first match)
      modelData = models.firstWhere(
        (m) => m.modelId == modelIdentifier,
        orElse: () => throw LLMConfigException(
          LLMConfigErrorKind.modelNotFound,
          'Model $modelIdentifier not found in database.',
        ),
      );
    }

    // Fetch Pricing Group
    final pricingGroupId = modelData.feeGroupId;
    var pricingKnown = false;
    var mediaPricing = const MediaPricing();
    double inputFee = 0.0;
    double? cacheInputFee;
    double outputFee = 0.0;
    String billingMode = 'token';
    double requestFee = 0.0;
    OutputUnit outputUnit = OutputUnit.image;
    List<SpecRate> outputRates = const [];
    double inputUnitFee = 0.0;
    int inputFreeUnits = 0;

    PricingGroup? resolvedGroup;
    if (pricingGroupId != null) {
      final pricingGroups = await _db.getPricingGroups();
      resolvedGroup = pricingGroups.cast<PricingGroup?>().firstWhere(
        (g) => g?.id == pricingGroupId,
        orElse: () => null,
      );
    }
    // Fall back to official API pricing for recognized built-in models when no
    // user fee group is assigned.
    if (resolvedGroup == null) {
      final builtin = BuiltinModelSpecs.match(modelData.modelId)?.spec;
      if (builtin != null) {
        resolvedGroup = builtin.pricing.toPricingGroup(name: builtin.displayName);
      }
    }
    if (resolvedGroup != null) {
      pricingKnown = true;
      mediaPricing = resolvedGroup.mediaPricing;
      inputFee = resolvedGroup.inputPrice;
      cacheInputFee = resolvedGroup.cacheInputPrice;
      outputFee = resolvedGroup.outputPrice;
      billingMode = resolvedGroup.billingMode;
      requestFee = resolvedGroup.requestPrice;
      outputUnit = resolvedGroup.outputUnit;
      outputRates = resolvedGroup.outputRates;
      // Spec under every unit and request mode (`D2e`); never token.
      if (resolvedGroup.chargesInputImages) {
        inputUnitFee = resolvedGroup.inputUnitPrice;
        inputFreeUnits = resolvedGroup.inputFreeUnits;
      }
    }

    final modelId = modelData.modelId;
    final channelId = modelData.channelId;

    if (channelId == null) {
      throw LLMConfigException(
        LLMConfigErrorKind.noChannel,
        'Model $modelId has no associated channel.',
      );
    }

    final channelData = await _db.getChannel(channelId);
    if (channelData == null) {
      throw LLMConfigException(
        LLMConfigErrorKind.channelNotFound,
        'Channel for model $modelId not found (it may have been deleted).',
      );
    }

    // The channel as this model's route sees it — never the flat columns,
    // which hold the primary route whatever the model rides.
    final routed = RoutedChannel.forModel(channelData, modelData);
    if (routed.missing) {
      throw LLMConfigException(
        LLMConfigErrorKind.routeNotFound,
        'Model $modelId is set to the "${modelData.activeRoute}" route, '
        'which channel "${channelData.displayName}" no longer offers. '
        'Choose one of its routes in the model settings.',
      );
    }
    final endpoint = routed.endpoint;
    final apiKey = channelData.apiKey;
    final channelType = routed.channelType;
    final responsesGrant = routed.responsesGrantFor(channelData, modelData);
    final responsesAuthorized =
        responsesGrant != null &&
        responsesGrant == modelData.responsesSessionGrants[routed.route.id];

    requireApiKey(
      channelType: channelType,
      apiKey: apiKey,
      channelName: channelData.displayName,
      modelId: modelId,
    );

    // Global Proxy Settings
    final proxyEnabled = (await _db.getSetting('proxy_enabled')) == 'true';
    final proxyUrl = await _db.getSetting('proxy_url');
    final proxyUsername = await _db.getSetting('proxy_username');
    final proxyPassword = await _db.getSetting('proxy_password');

    return LLMModelConfig(
      generationProfile: await GenerationProfileStore.read(_db, modelData.id),
      channelId: channelData.id,
      responsesConnectionRevision: channelData.responsesRevisionForRoute(routed.route.id),
      responsesRoute: routed.route.id,
      responsesSessionGrant: responsesAuthorized ? responsesGrant : null,
      id: modelData.id,
      modelId: modelId,
      channelType: channelType,
      endpoint: endpoint,
      apiKey: apiKey,
      uploadConfig: RoutedChannel.routesOf(channelData).uploadConfig,
      enableThinking: modelData.enableThinking,
      reasoningEffort: ReasoningEffort.tryParse(modelData.reasoningEffort),
      enableWebSearch: modelData.enableWebSearch,
      serverSession: routed.usesResponses(modelData)
          ? responsesAuthorized
          : modelData.serverSession,
      wireProtocol: routed.wireProtocol,
      faceBases: routed.faceBases,
      tag: modelData.tag,
      // Raw tri-state; ContextBudget alone decodes it (preflight size check).
      contextWindow: modelData.contextWindow,
      // Raw too; `outputCapFor` in the protocol layer is its only reader.
      maxOutputTokens: modelData.maxOutputTokens,
      pricingKnown: pricingKnown,
      mediaPricing: mediaPricing,
      inputFee: inputFee,
      cacheInputFee: cacheInputFee,
      outputFee: outputFee,
      billingMode: billingMode,
      requestFee: requestFee,
      outputUnit: outputUnit,
      outputRates: outputRates,
      inputUnitFee: inputUnitFee,
      inputFreeUnits: inputFreeUnits,
      proxyEnabled: proxyEnabled,
      proxyUrl: proxyUrl,
      proxyUsername: proxyUsername,
      proxyPassword: proxyPassword,
    );
  }
}
