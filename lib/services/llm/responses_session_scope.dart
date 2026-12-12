import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'protocols/protocol.dart' show trimBaseUrl;

final _processScopeKey = (() {
  final random = Random.secure();
  return List<int>.generate(32, (_) => random.nextInt(256));
})();

/// Direct callers can replay within this process under the same credential.
/// A restart discards the key used to identify these unmanaged connections.
String unmanagedResponsesCredentialScope(String credential) =>
    Hmac(sha256, _processScopeKey).convert(utf8.encode(credential)).toString();

/// A connection fingerprint for both consent and response-ID scoping.
/// The persisted channel revision changes on endpoint or credential edits.
/// The provider credential is not used as fingerprint input.
String responsesConnectionScope({
  required int? channelId,
  required String channelType,
  required String base,
  required int? revision,
  required String? route,
}) {
  final connection = utf8.encode(
    jsonEncode([
      'responses-session-v1',
      channelId,
      channelType,
      trimBaseUrl(base),
      revision,
      route,
    ]),
  );
  return sha256.convert(connection).toString();
}
