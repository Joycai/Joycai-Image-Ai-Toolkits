import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'protocols/protocol.dart' show trimBaseUrl;

/// A connection fingerprint for both consent and response-ID scoping.
/// The persisted channel revision changes on endpoint or credential edits.
/// The provider credential is not used as fingerprint input.
String responsesConnectionScope({
  required int? channelId,
  required String channelType,
  required String base,
  required int revision,
}) {
  final connection = utf8.encode(
    jsonEncode(['responses-session-v1', channelId, channelType, trimBaseUrl(base), revision]),
  );
  return sha256.convert(connection).toString();
}
