import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'protocols/protocol.dart' show trimBaseUrl;

/// A connection fingerprint for both consent and response-ID scoping.
/// Persist the fingerprint only. Changing the endpoint or credential changes
/// the scope even if the channel was edited in place.
String responsesConnectionScope({
  required int? channelId,
  required String channelType,
  required String base,
  required String credential,
  required int revision,
}) {
  final connection = utf8.encode(
    jsonEncode(['responses-session-v1', channelId, channelType, trimBaseUrl(base), revision]),
  );
  return Hmac(sha256, utf8.encode(credential)).convert(connection).toString();
}
