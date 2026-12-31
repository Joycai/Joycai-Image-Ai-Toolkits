import '../llm_types.dart';
import '../output_spec.dart' show inputImageCountKey, parseWxH, reportedCostKey;

/// Map the per-model aspectRatio + resolution options onto a `WxH` size
/// string shared by the Sora-style and xAI video surfaces. Falls back to the
/// upstream default if neither is set.
///
/// Three-tier resolution ladder (480p / 720p / 1080p, defaulting to 720p for
/// anything unrecognized — e.g. the legacy Veo "4k" option) crossed with the
/// aspect ratios exposed across families.
String? resolveVideoSize(Map<String, dynamic>? options) {
  if (options == null) return null;

  // Explicit WxH wins, in any of the spellings [parseWxH] reads.
  final explicit = parseWxH(options['size']);
  if (explicit != null) return '${explicit.width}x${explicit.height}';

  final aspect = options['aspectRatio']?.toString();
  final resolution = options['resolution']?.toString() ?? '720p';

  final tier = resolution.contains('1080')
      ? '1080'
      : resolution.contains('480')
      ? '480'
      : '720';

  const sizes = {
    '16:9': {'480': '854x480', '720': '1280x720', '1080': '1920x1080'},
    '9:16': {'480': '480x854', '720': '720x1280', '1080': '1080x1920'},
    '1:1': {'480': '480x480', '720': '720x720', '1080': '1080x1080'},
    '4:3': {'480': '640x480', '720': '960x720', '1080': '1440x1080'},
    '3:4': {'480': '480x640', '720': '720x960', '1080': '1080x1440'},
    '3:2': {'480': '720x480', '720': '1080x720', '1080': '1620x1080'},
    '2:3': {'480': '480x720', '720': '720x1080', '1080': '1080x1620'},
  };

  return sizes[aspect]?[tier];
}

String? resolveVideoSeconds(Map<String, dynamic>? options) {
  final s = options?['seconds'];
  if (s == null) return null;
  return s.toString();
}

/// Whether a result URL points back at the API origin itself — the one case
/// where the channel's key belongs on the download. A signed storage or CDN
/// link lives on another origin. Host alone is insufficient: sending a key to
/// the same hostname over a different scheme or port can disclose it to an
/// unrelated service.
bool videoUriNeedsAuth(String uri, String endpoint) {
  final u = Uri.tryParse(uri);
  final e = Uri.tryParse(endpoint);
  if (u == null || e == null || u.host.isEmpty || e.host.isEmpty) {
    return false;
  }
  int effectivePort(Uri value) {
    if (value.hasPort) return value.port;
    return switch (value.scheme.toLowerCase()) {
      'https' => 443,
      'http' => 80,
      _ => -1,
    };
  }

  return u.scheme.toLowerCase() == e.scheme.toLowerCase() &&
      u.host.toLowerCase() == e.host.toLowerCase() &&
      effectivePort(u) == effectivePort(e);
}

num? _positiveSeconds(Object? raw) {
  final n = raw is num ? raw : num.tryParse(raw?.toString() ?? '');
  return n != null && n.isFinite && n >= 0 ? n : null;
}

/// The Veo-shaped "done" envelope every video poll returns
/// (`VideoJobProtocol.poll`), with the download-auth decision attached.
///
/// [renderedSeconds] is the length the provider reports it rendered, when it
/// reports one ([videoRenderedSecondsKey]). [reportedCost] is what the
/// provider says the job cost, in dollars, when it says so on the terminal
/// poll — xAI's `usage.cost_in_usd_ticks` arrives only there, never at
/// submit — published under the same [reportedCostKey] an images protocol
/// uses, so the executor settles it onto the submit's usage row. A protocol
/// converts its own field (`reportedCostFromTicks`) and passes the dollars;
/// negative or non-finite is left out like an absent one.
Map<String, dynamic> videoDoneEnvelope(
  String operationName,
  String uri, {
  required bool requiresAuth,
  Object? renderedSeconds,
  Object? inputSeconds,
  Object? inputImages,
  String? outputSize,
  double? reportedCost,
}) => {
  'name': operationName,
  'done': true,
  if (inputImages is num && inputImages.isFinite && inputImages >= 0)
    inputImageCountKey: inputImages,
  'output_size': ?outputSize,
  if (inputSeconds is num && inputSeconds.isFinite && inputSeconds >= 0)
    'input_video_seconds': inputSeconds,
  videoRenderedSecondsKey: ?_positiveSeconds(renderedSeconds),
  if (reportedCost != null && reportedCost.isFinite && reportedCost >= 0)
    reportedCostKey: reportedCost,
  'response': {
    'generateVideoResponse': {
      'generatedSamples': [
        {
          'video': {'uri': uri, videoRequiresAuthKey: requiresAuth},
        },
      ],
    },
  },
};
