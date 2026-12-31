import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../llm_types.dart';
import '../output_spec.dart' show billedImageCountKey, inputImageCountKey, reportedCostKey;
import '../vendors/vendor_profile.dart' show redactUrl;

/// Throws when a 200 response body is actually an error envelope.
///
/// Compat layers deliver failures inside a successful HTTP response in at
/// least two spellings (streaming.md §3.1/§3.2): an `error` field (relays,
/// audits, quota), or MiniMax's `base_resp.status_code != 0` (auth 1004,
/// balance 1008, rate 1002, token limit 1039). A client that only checks the
/// HTTP status reads an expired key as a normal empty reply.
///
/// Lives here rather than in one protocol because every JSON surface a relay
/// fronts can return it — the images endpoints as much as chat.
void throwIfEnvelopeError(Map<String, dynamic> data) {
  final err = data['error'];
  if (err != null) {
    final msg = err is Map ? (err['message'] ?? err.toString()) : err.toString();
    throw LLMApiException('API error in response body: $msg', isEnvelope: true);
  }
  final baseResp = data['base_resp'];
  if (baseResp is Map) {
    final code = baseResp['status_code'];
    if (code is num && code != 0) {
      throw LLMApiException(
        'API error (base_resp $code): ${baseResp['status_msg'] ?? 'unknown'}',
        isEnvelope: true,
      );
    }
  }
}

/// Decodes a JSON API response in the one safe order: status first, then
/// JSON, then shape, then in-body error envelopes. Returns the body as a map.
///
/// The order matters. The Gemini protocols used to `jsonDecode` before
/// checking the status code, so a gateway's HTML 502 surfaced as
/// `FormatException: Unexpected character` — the real status never appeared
/// anywhere and the retry policy could not see the 5xx. Checking the status
/// first keeps the code in the error; decoding second turns "the base URL
/// points at something that is not this API" (nginx 404 pages, login pages,
/// CDN errors) into words instead of a parser crash; the envelope check last
/// catches relays that deliver failures inside a 200 (protocol.dart
/// [throwIfEnvelopeError]).
///
/// On a non-2xx status the body is still probed for a JSON `error.message` so
/// the thrown message leads with the provider's own words when there are any.
///
/// [checkEnvelope] exists for the async-job *poll* surfaces, which must pass
/// false: a failed job arrives inside a 200 as `{status: "failed", error:
/// {...}}` and the poller's own status machine turns that into an error that
/// names the operation — the generic envelope check would fire first and
/// discard that context. Every request/submit surface keeps the default.
Map<String, dynamic> decodeJsonBody(
  http.Response response, {
  String apiName = 'API',
  bool checkEnvelope = true,
}) {
  final status = response.statusCode;
  final body = response.body;
  if (status < 200 || status >= 300) {
    String detail = _bodyExcerpt(body);
    final decoded = _tryJsonDecode(body);
    if (decoded is Map) {
      final err = decoded['error'];
      if (err is Map && err['message'] != null) {
        detail =
            '${err['message']}'
            '${err['status'] != null ? ' (${err['status']})' : ''}';
      }
    }
    throw LLMApiException(
      '$apiName request failed: $status${_requestUrlNote(response)} - '
      '$detail',
      statusCode: status,
      retryAfter: parseRetryAfter(response.headers),
    );
  }

  final decoded = _tryJsonDecode(body);
  if (decoded == null) {
    throw LLMApiException(
      '$apiName returned a non-JSON body (HTML error page?)'
      '${_requestUrlNote(response)} — the base URL may point at something '
      'that is not this API. Body: ${_bodyExcerpt(body)}',
      isNonJsonBody: true,
    );
  }
  if (decoded is! Map) {
    throw LLMApiException(
      '$apiName returned an unexpected body shape '
      '(${decoded.runtimeType})${_requestUrlNote(response)}: '
      '${_bodyExcerpt(body)}',
    );
  }

  final data = decoded.cast<String, dynamic>();
  if (checkEnvelope) throwIfEnvelopeError(data);
  return data;
}

/// Reads a required status from an asynchronous job response.
///
/// An empty status is a malformed poll response, not a future in-progress
/// state. Treating it as the latter makes callers poll the wrong endpoint or
/// envelope until the multi-minute job deadline.
String requireJobStatus(Object? value, {required String job, required String jobId}) {
  final status = value?.toString().trim() ?? '';
  if (status.isEmpty) {
    throw LLMApiException(
      '$job $jobId returned no status; the poll response has an unexpected '
      'shape.',
    );
  }
  return status;
}

/// The wait a failed response asked for, read off its headers, or null when
/// it named none (or named one that does not parse).
///
/// Three spellings, checked in this order:
///  * `retry-after-ms` — milliseconds, fractional allowed (OpenAI and several
///    relays send it beside `retry-after` with more precision);
///  * `retry-after` as delay-seconds (RFC 9110 §10.2.3);
///  * `retry-after` as an HTTP-date, turned into a delay from [now]; a date
///    already past means "now" ([Duration.zero]).
///
/// Transport facts, so they live here and are read on every surface alike —
/// no vendor branch decides whether a 429 is honoured.
Duration? parseRetryAfter(Map<String, String> headers, {DateTime? now}) {
  String? header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value.trim();
    }
    return null;
  }

  final ms = header('retry-after-ms');
  if (ms != null) {
    final value = double.tryParse(ms);
    if (value != null && value >= 0 && value.isFinite) {
      return Duration(microseconds: (value * Duration.microsecondsPerMillisecond).round());
    }
  }

  final raw = header('retry-after');
  if (raw == null || raw.isEmpty) return null;
  final seconds = double.tryParse(raw);
  if (seconds != null) {
    if (seconds < 0 || !seconds.isFinite) return null;
    return Duration(milliseconds: (seconds * Duration.millisecondsPerSecond).round());
  }
  try {
    final at = HttpDate.parse(raw);
    final delay = at.difference(now ?? DateTime.now());
    return delay.isNegative ? Duration.zero : delay;
  } on HttpException {
    return null;
  } on FormatException {
    return null;
  }
}

Object? _tryJsonDecode(String body) {
  try {
    return jsonDecode(body);
  } on FormatException {
    return null;
  }
}

/// ` (<url>)` for the request [response] answered, redacted — or empty when
/// the response carries no request (tests build bare ones).
///
/// Errors name the URL because the commonest third-party failure is a base
/// URL that resolved somewhere unexpected, and a bare `404: <html>` gives the
/// user nothing to compare against what they pasted (errors 06 §2). Never the
/// key: [redactUrl] masks `?key=`, and auth headers are not part of the URL.
String _requestUrlNote(http.Response response) {
  final url = response.request?.url;
  return url == null ? '' : ' (${redactUrl(url)})';
}

String _bodyExcerpt(String body) {
  const maxChars = 500;
  final s = body.trim();
  return s.length > maxChars ? '${s.substring(0, maxChars)}…' : s;
}

/// The payload of one SSE line, or null when the line carries none.
///
/// The single space after `data:` is *optional* in the SSE grammar — a relay
/// emitting `data:{"id":…}` is as conformant as one emitting `data: {"id":…}` —
/// but only the spaced spelling was recognized, and an unrecognized line fell
/// through to a JSON decode of the whole `data:{…}` string, which fails and is
/// skipped as noise. The reply arrived in full and parsed as nothing, with no
/// error anywhere.
///
/// Comments (`:` keep-alives), blank lines and the `[DONE]` terminator carry no
/// payload. A line with no `data:` prefix at all is returned unchanged, keeping
/// the tolerance for relays that stream bare JSON lines without SSE framing —
/// which is also why a caller that receives named events (④'s `event: …`
/// lines) must skip those itself before calling this.
///
/// Lives here rather than in one protocol because two families now parse SSE
/// and the `data:`-framing rules are the transport's, not either family's.
String? sseDataPayload(String line) {
  var s = line.trimRight();
  if (s.isEmpty) return null;
  const prefix = 'data:';
  if (s.startsWith(prefix)) {
    s = s.substring(prefix.length);
    if (s.startsWith(' ')) s = s.substring(1);
  } else if (s.startsWith(':')) {
    return null;
  }
  if (s.isEmpty || s == '[DONE]') return null;
  return s;
}

/// A provider's `usage` block (or any upstream map) as it may be spread
/// into response metadata: cast, and with the keys this app reserves
/// for its own conclusions taken out. [reportedCostKey] is the app's billed
/// figure and outranks every price the user set; [inputImageCountKey] is
/// what a spec group charges references by; [billedImageCountKey] outranks
/// the pictures delivered. All must only ever come from a protocol's own
/// conversion of a vendor field it recognises (`reportedCostFromTicks`,
/// `sentInputImages(reported:)`, `arkResultMetadata`) — never verbatim from
/// the wire, where a relay or a vendor could name a field the same. Every
/// spread of an upstream map into metadata goes through here; the usage
/// recorder reads the keys for every vendor alike. Empty for anything not a
/// map.
Map<String, dynamic> upstreamUsage(Object? raw) {
  if (raw is! Map) return const {};
  final usage = raw.cast<String, dynamic>();
  if (!_reservedMetadataKeys.any(usage.containsKey)) return usage;
  return {
    for (final e in usage.entries)
      if (!_reservedMetadataKeys.contains(e.key)) e.key: e.value,
  };
}

const _reservedMetadataKeys = {
  reportedCostKey,
  inputImageCountKey,
  billedImageCountKey,
  'image_token_output',
  'input_video_seconds',
};
