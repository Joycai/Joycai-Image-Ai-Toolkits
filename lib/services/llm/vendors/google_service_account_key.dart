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

  String get tokenUri {
    final v = json['token_uri'];
    return v is String && v.trim().isNotEmpty ? v.trim() : 'https://oauth2.googleapis.com/token';
  }

  String get universeDomain {
    final v = json['universe_domain'];
    return v is String && v.trim().isNotEmpty ? v.trim() : 'googleapis.com';
  }

  String get _privateKey => json['private_key'] is String ? json['private_key'] as String : '';

  /// Whether the private key carries a complete PEM envelope. Structure only —
  /// whether it actually signs is the token exchange's answer.
  bool get privateKeyPemValid =>
      RegExp(r'-----BEGIN (RSA )?PRIVATE KEY-----').hasMatch(_privateKey) &&
      RegExp(r'-----END (RSA )?PRIVATE KEY-----').hasMatch(_privateKey);

  /// Approximate DER size of the private key, for the preview line.
  int get privateKeyBytes {
    final body = _privateKey
        .replaceAll(RegExp(r'-----[^-]+-----'), '')
        .replaceAll(RegExp(r'\s+'), '');
    return body.length * 3 ~/ 4;
  }

  /// Whether the e-mail is a Google-managed service account.
  bool get emailIsIamServiceAccount => clientEmail.endsWith('.iam.gserviceaccount.com');

  /// Whether the token address is on a Google domain.
  bool get tokenUriIsGoogle {
    final host = Uri.tryParse(tokenUri)?.host ?? '';
    return host == 'googleapis.com' || host.endsWith('.googleapis.com');
  }

  // --- Display masks: what a preview may show of the secrets -----------------

  /// `abc•••••@project.iam.gserviceaccount.com`.
  String get maskedEmail {
    final at = clientEmail.indexOf('@');
    if (at <= 0) return maskMiddle(clientEmail);
    final user = clientEmail.substring(0, at);
    return '${user.substring(0, user.length < 3 ? user.length : 3)}•••••${clientEmail.substring(at)}';
  }

  /// `gen-lang••••7997`.
  String get maskedProjectId => projectId.length <= 8 ? projectId : maskMiddle(projectId, 8, 4);

  /// `3fcf••••••••3c4d`.
  String get maskedPrivateKeyId => maskMiddle(privateKeyId);

  /// Keeps [head] and [tail] characters of [value] around a fixed run of dots,
  /// so the length of the secret is not leaked either.
  static String maskMiddle(String value, [int head = 4, int tail = 4]) {
    if (value.length <= head + tail) return '•' * value.length;
    return '${value.substring(0, head)}••••••••${value.substring(value.length - tail)}';
  }
}
