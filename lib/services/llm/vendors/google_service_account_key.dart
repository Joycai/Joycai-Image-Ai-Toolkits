import 'dart:convert';

/// A Google Cloud service-account key (the JSON file downloaded from IAM),
/// stored verbatim — compacted to one line — in a channel's API key column.
///
/// Pure parsing only: signing and token exchange live in
/// `google_service_account_auth.dart`. The vendor profile uses [looks] to make
/// sure the private key is never sent as a credential header.
class GoogleServiceAccountKey {
  final String clientEmail;
  final String privateKeyId;
  final String projectId;

  /// The decoded key document, as `ServiceAccountCredentials.fromJson` wants it.
  final Map<String, dynamic> json;

  const GoogleServiceAccountKey._({
    required this.clientEmail,
    required this.privateKeyId,
    required this.projectId,
    required this.json,
  });

  /// Whether [apiKey] is a JSON document, which on a Google Cloud channel can
  /// only be meant as a service-account key (valid or not). Deliberately
  /// broad: a document missing its `type` must still never go out as a header.
  static bool looks(String apiKey) => apiKey.trim().startsWith('{');

  /// The parsed key, or null unless [apiKey] is a complete service-account
  /// document (`client_email`, `private_key`, `private_key_id` present).
  static GoogleServiceAccountKey? tryParse(String apiKey) {
    final Object? decoded;
    try {
      decoded = jsonDecode(apiKey.trim());
    } on FormatException {
      return null;
    }
    if (decoded is! Map || decoded['type'] != 'service_account') return null;
    final map = decoded;
    String? field(String name) {
      final v = map[name];
      return v is String && v.trim().isNotEmpty ? v : null;
    }

    final email = field('client_email');
    final keyId = field('private_key_id');
    if (email == null || keyId == null || field('private_key') == null) return null;
    return GoogleServiceAccountKey._(
      clientEmail: email,
      privateKeyId: keyId,
      projectId: field('project_id') ?? '',
      json: map.cast<String, dynamic>(),
    );
  }

  /// The compact one-line form stored in the channel.
  String get compactJson => jsonEncode(json);

  String get cacheKey => '$clientEmail|$privateKeyId';
}
