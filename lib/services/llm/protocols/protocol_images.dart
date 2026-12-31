import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/image_magic.dart';
import '../../privacy/ai_consent_service.dart';
import '../llm_debug_logger.dart';
import '../llm_types.dart';
import '../output_spec.dart' show inputImageCountKey;
import 'protocol_transport.dart' show LLMLogger;

const _imageDownloadRetryDelay = Duration(seconds: 1);

String? _safeImageUrl(String value) =>
    Uri.tryParse(value)?.replace(userInfo: '', query: '', fragment: '').toString();

/// Turn one image reference from a response into bytes.
///
/// Three spellings, because the surfaces that hand back images disagree:
///  * an `http(s)` URL — fetched here rather than passed onward as a link.
///    These are signed object-storage URLs that expire (24 h on both
///    DashScope and MiniMax), so a gallery holding them is empty a day later.
///    The GET carries no auth header: the signature is in the URL and the API
///    key has no meaning at that host.
///  * a `data:<mime>;base64,…` URI.
///  * a bare base64 payload, which is what `response_format: base64` returns.
///
/// Shared rather than per-protocol: every image surface that receives a
/// reference needs exactly this — the Images APIs' `url` / `b64_json` items,
/// DashScope, MiniMax, Midjourney — and a fix to the fetch path has to land
/// in one place to be worth making (standard 13 §6).
///
/// Two rules every path obeys:
///  * **Bytes must be an image** ([imageMimeFromBytes]). Relays answer an
///    expired or unauthorised link with `200` + an HTML page; accepting it
///    wrote a `.png` nobody could open while the task reported success.
///    Unrecognised bytes are rejected with a WARN, never returned.
///  * **A URL gets one retry** after [retryDelay]. The image is already
///    billed, a freshly minted signed link plus a jittery network fail
///    together often enough, and the alternative is the whole generation
///    thrown away.
///
/// A `data:` URI or bare base64 is accepted wherever it turns up — relays
/// put it in the `url` field, where fetching it as a link fails on a desktop
/// HTTP stack.
Future<Uint8List?> resolveImageRef(
  String ref,
  http.Client client,
  LLMLogger? logger, {
  Duration retryDelay = _imageDownloadRetryDelay,
  Future<void>? abortTrigger,
  LLMDebugLog? debugLog,
}) async {
  Future<void> record(String message, {String level = 'DEBUG'}) async {
    await LLMDebugLogger.appendLine(debugLog, 'Image retrieval [$level]: $message');
    logger?.call(message, level: level);
  }

  final trimmed = ref.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    // Omit signed query strings and user-info from diagnostics.
    final safeUrl = _safeImageUrl(trimmed) ?? '(invalid URL)';
    const attempts = 2;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      final timer = Stopwatch()..start();
      var stage = 'send';
      await record('GET $safeUrl attempt=$attempt/$attempts');
      try {
        final request = http.AbortableRequest(
          'GET',
          Uri.parse(trimmed),
          abortTrigger: abortTrigger,
        );
        final response = await client.send(request);
        stage = 'read-body';
        await record(
          'Download headers: attempt=$attempt status=${response.statusCode} '
          'content-type=${response.headers['content-type'] ?? '(missing)'} '
          'content-length=${response.headers['content-length'] ?? '(missing)'} '
          'content-encoding=${response.headers['content-encoding'] ?? '(missing)'} '
          'elapsedMs=${timer.elapsedMilliseconds}',
        );
        final resp = await http.Response.fromStream(response);
        final mime = imageMimeFromBytes(resp.bodyBytes);
        await record(
          'Download body: attempt=$attempt bytes=${resp.bodyBytes.length} '
          'detectedMime=${mime ?? '(unknown)'} elapsedMs=${timer.elapsedMilliseconds}',
        );
        if (resp.statusCode == 200) {
          final bytes = resp.bodyBytes;
          if (mime != null) return bytes;
          await record(
            'Image URL answered 200 but the body is not an image '
            '(${resp.headers['content-type'] ?? 'no content-type'}, '
            '${bytes.length} bytes): $safeUrl',
            level: 'WARN',
          );
        } else {
          await record('Image URL returned ${resp.statusCode}: $safeUrl', level: 'WARN');
        }
      } on AiConsentRequired catch (error) {
        await record(
          'Image download blocked by consent: reason=${error.reason} '
          'recipient=${error.scope?.recipient ?? safeUrl} '
          'service=${error.scope?.service ?? '(unknown)'} '
          'attempt=$attempt stage=$stage; no retry. $error',
          level: 'WARN',
        );
        rethrow;
      } on http.RequestAbortedException {
        await record('Download aborted: attempt=$attempt stage=$stage', level: 'WARN');
        rethrow;
      } catch (e) {
        // HTTP exceptions may embed the original signed URL.
        final detail = e
            .toString()
            .replaceAll(trimmed, safeUrl)
            .replaceAllMapped(
              RegExp(r'https?://[^\s)]+'),
              (match) => _safeImageUrl(match[0]!) ?? '(URL)',
            );
        await record(
          'Failed to fetch image URL: attempt=$attempt stage=$stage '
          'elapsedMs=${timer.elapsedMilliseconds} exception=${e.runtimeType} $detail',
          level: 'WARN',
        );
      }
      if (attempt < attempts) {
        await record('Retrying the image download once.', level: 'INFO');
        await Future<void>.delayed(retryDelay);
      }
    }
    await record('Image download exhausted $attempts attempts: $safeUrl', level: 'WARN');
    return null;
  }

  var payload = trimmed;
  if (trimmed.startsWith('data:')) {
    final comma = trimmed.indexOf(',');
    if (comma < 0) {
      // Length-guarded: a truncated ref can be shorter than the excerpt, and
      // a RangeError out of the *log line* would abort the generation this
      // path exists to skip past.
      const maxChars = 32;
      final excerpt = trimmed.length > maxChars ? '${trimmed.substring(0, maxChars)}…' : trimmed;
      await record('Malformed data URI (no comma): $excerpt', level: 'WARN');
      return null;
    }
    payload = trimmed.substring(comma + 1);
  }
  final Uint8List bytes;
  try {
    // Line-wrapped and URL-safe base64 both occur in relay output.
    bytes = base64Decode(base64.normalize(payload.replaceAll(RegExp(r'\s'), '')));
  } catch (e) {
    await record(
      'Failed to decode inline image: exception=${e.runtimeType} chars=${payload.length}',
      level: 'WARN',
    );
    return null;
  }
  final mime = imageMimeFromBytes(bytes);
  if (mime == null) {
    await record(
      'Inline image data is not a recognisable image (${bytes.length} '
      'bytes); skipped.',
      level: 'WARN',
    );
    return null;
  }
  await record('Inline image decoded: bytes=${bytes.length} detectedMime=$mime');
  return bytes;
}

/// [resolveImageRef] over every reference one response carried, warning when
/// only some of them could be turned into images.
///
/// A partial result is still delivered — the pictures that arrived were paid
/// for — but it must not read as complete: the missing ones were billed too,
/// and their links expire. [source] names the surface in that warning.
Future<List<Uint8List>> resolveImageRefs(
  Iterable<String> refs,
  http.Client client,
  LLMLogger? logger, {
  required String source,
  Duration retryDelay = _imageDownloadRetryDelay,
  Future<void>? abortTrigger,
  LLMDebugLog? debugLog,
}) async {
  final all = refs.toList();
  final images = <Uint8List>[];
  for (final ref in all) {
    final bytes = await resolveImageRef(
      ref,
      client,
      logger,
      retryDelay: retryDelay,
      abortTrigger: abortTrigger,
      debugLog: debugLog,
    );
    if (bytes != null) images.add(bytes);
  }
  if (images.isNotEmpty && images.length < all.length) {
    logger?.call(
      '$source: only ${images.length} of ${all.length} generated image(s) '
      'could be retrieved; the rest were billed but are not saved.',
      level: 'WARN',
    );
  }
  return images;
}

/// The prompt the provider actually drew from, when it rewrote the one it
/// was sent — or `''` when none of [items] carries one.
///
/// Image surfaces that rewrite prompts say so per result item, under a key
/// the surface names ([key]): OpenAI's Images API `data[].revised_prompt`
/// (dall-e-3), DashScope's async task `output.results[].actual_prompt` (only
/// when `prompt_extend` is on). Returned as the response's text so the
/// executor's log shows what was really generated (standard 13 §1) — the
/// saved image is unaffected. Distinct values are joined by a blank line; a
/// batch that rewrote every picture the same way reads as one prompt.
String revisedPromptFrom(Object? items, {String key = 'revised_prompt'}) {
  if (items is! List) return '';
  final prompts = <String>{};
  for (final item in items) {
    if (item is! Map) continue;
    final value = item[key];
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        prompts.add(trimmed);
      }
    }
  }
  return prompts.join('\n\n');
}

/// One image as a multipart part, with the `Content-Type` the bytes actually
/// are.
///
/// `MultipartFile.fromBytes` without a content type labels the part
/// `application/octet-stream`. The official Images API tolerates that; a relay
/// that translates the multipart edit into its own JSON request (`images[]`
/// with `data:` URLs) copies the part's declared type into the data URL and
/// then rejects its own request with 400 "unsupported MIME type
/// 'application/octet-stream'" (seen live, 2026-09-05). The type is read off
/// the bytes ([resolveImageMime]) so a `.png` that holds JPEG is labelled
/// truthfully — the same rule every other surface follows.
http.MultipartFile imageMultipartFile(
  String field,
  Uint8List bytes, {
  required String declaredMime,
  required String baseName,
}) {
  final mime = resolveImageMime(bytes, declaredMime);
  return http.MultipartFile.fromBytes(
    field,
    bytes,
    filename: '$baseName.${extForMime(mime)}',
    contentType: MediaType.parse(mime),
  );
}

/// An input image as a `data:` URL whose MIME type is what the bytes are.
///
/// The declared type is the attachment's *file extension* (the executor
/// labels a `.png` as `image/png` whatever it holds), and renamed downloads
/// or relay output saved under the wrong name are ordinary. Hosts that
/// validate the declaration against the bytes reject the whole request; the
/// lenient ones decode by content and bill the same. [resolveImageMime] keeps
/// the declaration only for bytes it cannot recognise — the rule the
/// multipart path ([imageMultipartFile]) already follows.
String imageDataUrl(Uint8List bytes, String declaredMime) =>
    'data:${resolveImageMime(bytes, declaredMime)};base64,${base64Encode(bytes)}';

/// [attachments] cut to the [maxRef] reference images a model accepts —
/// the first ones, since the prompt numbers them in order. Null is no cap.
/// Said at WARN: the user picked more than were used.
///
/// Not the number that is *sent*: an attachment that cannot be read is
/// dropped afterwards, while the request body is built. A protocol counts
/// what it put in the body and publishes that — [sentInputImages].
List<LLMAttachment> capReferenceImages(
  List<LLMAttachment> attachments,
  int? maxRef,
  LLMLogger? logger,
) {
  if (maxRef == null || maxRef < 0 || attachments.length <= maxRef) {
    return attachments;
  }
  logger?.call(
    'Model accepts at most $maxRef reference image(s); using the first '
    '$maxRef of ${attachments.length}.',
    level: 'WARN',
  );
  return attachments.sublist(0, maxRef);
}

/// The metadata entry saying how many reference images a request carried
/// ([inputImageCountKey]) — spread into an images protocol's response
/// metadata, which is how a spec-billed fee group comes to charge for them.
/// [reported] is the provider's own count where it gives one, and outranks
/// [sent], the entries this client put in the body — the same precedence the
/// echoed output size has over the requested one. Empty for a request that
/// carried none, so text-to-image metadata stays as it was — but a
/// *reported* zero is published as a zero: on a stream the pictures already
/// went out carrying [sent], merged metadata keeps a key a later chunk
/// merely omits, and only an explicit value can lower it.
Map<String, dynamic> sentInputImages(int sent, {Object? reported}) {
  if (reported is num && reported.isFinite && reported >= 0) {
    return {inputImageCountKey: reported.toInt()};
  }
  return {if (sent > 0) inputImageCountKey: sent};
}

Future<Uint8List?> readAttachmentBytes(LLMAttachment att) async {
  if (att.path != null) return File(att.path!).readAsBytes();
  if (att.bytes != null) return att.bytes;
  return null;
}

String extForMime(String mime) {
  if (mime.contains('png')) return 'png';
  if (mime.contains('webp')) return 'webp';
  return 'jpg';
}
