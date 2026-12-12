import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:googleapis_auth/auth_io.dart' as gauth;
import 'package:http/http.dart' as http;

import '../privacy/ai_consent_service.dart';
import 'llm_config_resolver.dart';
import 'llm_errors.dart';
import 'llm_model_config.dart';
import 'vendors/google_service_account_key.dart';
import 'vendors/vendors.dart';

/// Exchanges a service-account key for an access token.
typedef TokenMinter = Future<({String token, DateTime expiry})> Function(
  GoogleServiceAccountKey key,
  http.Client client,
);

const String _cloudPlatformScope = 'https://www.googleapis.com/auth/cloud-platform';

/// How long before expiry a cached token stops being reused.
const Duration _refreshMargin = Duration(minutes: 5);

Future<({String token, DateTime expiry})> _mintWithGoogle(
  GoogleServiceAccountKey key,
  http.Client client,
) async {
  final credentials = gauth.ServiceAccountCredentials.fromJson(key.json);
  final access = await gauth.obtainAccessCredentialsViaServiceAccount(credentials, const [
    _cloudPlatformScope,
  ], client);
  return (token: access.accessToken.data, expiry: access.accessToken.expiry);
}

/// Turns a Vertex channel whose API key is a Google service-account JSON into
/// a config carrying a short-lived OAuth2 access token.
///
/// The token lives only in the returned config; the channel keeps the JSON.
class GoogleServiceAccountAuth {
  GoogleServiceAccountAuth({TokenMinter? minter, DateTime Function()? clock})
    : _minter = minter ?? _mintWithGoogle,
      _clock = clock ?? DateTime.now;

  static GoogleServiceAccountAuth instance = GoogleServiceAccountAuth();

  final TokenMinter _minter;
  final DateTime Function() _clock;
  final Map<String, ({String token, DateTime expiry})> _cache = {};
  final Map<String, Future<({String token, DateTime expiry})>> _inFlight = {};

  @visibleForTesting
  static void resetForTest([GoogleServiceAccountAuth? replacement]) {
    instance = replacement ?? GoogleServiceAccountAuth();
  }

  /// [config], or a copy whose key is an access token when its key is a
  /// service-account document on a Google Cloud channel.
  Future<LLMModelConfig> authorize(LLMModelConfig config) async {
    if (Vendors.byId(config.channelType).auth != AuthScheme.googleCloud ||
        !GoogleServiceAccountKey.looks(config.apiKey)) {
      return config;
    }
    final key = GoogleServiceAccountKey.tryParse(config.apiKey);
    if (key == null) {
      throw const LLMConfigException(
        LLMConfigErrorKind.invalidCredentials,
        'Channel key looks like a Google service account JSON but is incomplete '
        '(needs client_email, private_key, private_key_id).',
      );
    }
    final cached = _cache[key.cacheKey];
    if (cached != null && cached.expiry.subtract(_refreshMargin).isAfter(_clock())) {
      return config.withApiKey(cached.token, sameAccount: true);
    }
    var pending = _inFlight[key.cacheKey];
    if (pending == null) {
      pending = _mint(key, config);
      _inFlight[key.cacheKey] = pending;
    }
    try {
      final minted = await pending;
      return config.withApiKey(minted.token, sameAccount: true);
    } finally {
      if (identical(_inFlight[key.cacheKey], pending)) _inFlight.remove(key.cacheKey)?.ignore();
    }
  }

  /// The exchange goes through the channel's pooled client, so it honours the
  /// proxy and raises the AI-consent prompt for `oauth2.googleapis.com` once.
  Future<({String token, DateTime expiry})> _mint(
    GoogleServiceAccountKey key,
    LLMModelConfig config,
  ) async {
    final client = config.createClient();
    try {
      final minted = await _minter(key, client);
      _cache[key.cacheKey] = minted;
      return minted;
    } on AiConsentRequired {
      rethrow;
    } on http.RequestAbortedException {
      rethrow;
    } on LLMApiException {
      rethrow;
    } catch (e) {
      throw LLMApiException(
        'Google service account token request failed for ${key.clientEmail}: '
        '${_safe(e, key)}',
        statusCode: 401,
      );
    } finally {
      client.close();
    }
  }

  /// [e] as text, with anything key-shaped removed and capped in length.
  static String _safe(Object e, GoogleServiceAccountKey key) {
    var text = e.toString();
    final privateKey = key.json['private_key'];
    if (privateKey is String && privateKey.isNotEmpty) {
      text = text.replaceAll(privateKey, '[redacted]');
    }
    text = text.replaceAll(RegExp(r'-----BEGIN[\s\S]*?(-----END[^-]*-----|$)'), '[redacted]');
    return text.length > 300 ? '${text.substring(0, 300)}…' : text;
  }
}
