import 'dart:convert';

/// The regions offered for a service-account Vertex channel, `global` first
/// (the default; the newest models are served only there). `us` / `eu` are the
/// multi-region endpoints — the only non-global ones the Interactions API takes.
const List<String> kVertexLocations = [
  'global',
  'us',
  'eu',
  'us-central1',
  'us-east5',
  'europe-west4',
  'asia-southeast1',
];

/// The Vertex AI host serving [location]: `global` has no region prefix.
String vertexHostFor(String location) => location == 'global'
    ? 'https://aiplatform.googleapis.com'
    : 'https://$location-aiplatform.googleapis.com';

/// The `locations/{x}` segment of a Vertex project address, or null.
String? vertexLocationOf(String address) =>
    RegExp(r'/locations/([^/]+)').firstMatch(address)?.group(1);

/// Whether [host] (`scheme://authority`) is a Vertex AI host rather than a
/// proxy of the user's own — only a Vertex host is rewritten for a region.
bool isVertexHost(String host) => RegExp(
  r'^https://(?:[a-z0-9-]+-)?aiplatform\.googleapis\.com$',
  caseSensitive: false,
).hasMatch(host);

/// [endpoint] re-addressed to [projectId] in [location]: the Express form
/// (`…/v1beta1/publishers/google`) and an existing project form both become
/// `{host}/{version}/projects/{p}/locations/{l}[/publishers/google]`. An
/// endpoint on a host that is not Vertex's is returned unchanged.
String vertexEndpointFor(String endpoint, String projectId, String location) {
  final uri = Uri.tryParse(endpoint.trim());
  if (uri == null || !uri.hasAuthority) return endpoint;
  final host = '${uri.scheme}://${uri.authority}';
  if (!isVertexHost(host)) return endpoint;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  var version = 'v1beta1';
  if (segments.isNotEmpty && RegExp(r'^v1(beta1)?$').hasMatch(segments.first)) {
    version = segments.removeAt(0);
  }
  if (segments.length >= 4 && segments[0] == 'projects' && segments[2] == 'locations') {
    segments.removeRange(0, 4);
  }
  final rest = segments.isEmpty ? '' : '/${segments.join('/')}';
  return '${vertexHostFor(location)}/$version/projects/$projectId/locations/$location$rest';
}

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
