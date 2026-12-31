import 'dart:async';

import 'package:http/http.dart' as http;

import '../llm_types.dart';

typedef LLMLogger = Function(String, {String level});

/// The abort trigger `LLMService` put in [options] ([llmAbortTriggerKey]),
/// or null when the caller supplied none.
Future<void>? abortTriggerOf(Map<String, dynamic>? options) {
  final trigger = options?[llmAbortTriggerKey];
  return trigger is Future<void> ? trigger : null;
}

/// One non-streaming request that `LLMService` can abort while it is in
/// flight — the shared send path for JSON request/submit surfaces.
///
/// Byte-for-byte what `client.post(url, headers:, body:)` sends (headers
/// first, then the string body, so a declared `Content-Type` is kept and
/// only gains a charset), but as an [http.AbortableRequest] wired to
/// [abortTriggerOf] `options`. The client is pooled per endpoint and its
/// `close()` is a lease release, so closing it cannot stop one request; the
/// trigger can, and only this one.
///
/// Aborting throws [http.RequestAbortedException]. A billed submit aborted
/// after upstream accepted it is still billed — the user asked to stop, and
/// `LLMService` never retries an aborted attempt.
Future<http.Response> sendJsonRequest(
  http.Client client,
  Uri url, {
  required Map<String, String> headers,
  required String body,
  Map<String, dynamic>? options,
  String method = 'POST',
}) async {
  final request = buildJsonRequest(method, url, headers: headers, body: body, options: options);
  return http.Response.fromStream(await client.send(trackBodySent(request, options)));
}

/// Builds an abortable JSON request for one-shot and streaming paths alike.
///
/// Cancelling a response subscription only helps after headers arrive. While
/// a stream waits for its first byte (or uploads a multimodal body), the
/// request-level trigger is the only way to stop it without closing the
/// channel's shared pooled client.
http.AbortableRequest buildJsonRequest(
  String method,
  Uri url, {
  required Map<String, String> headers,
  required String body,
  Map<String, dynamic>? options,
}) {
  final request = http.AbortableRequest(method, url, abortTrigger: abortTriggerOf(options));
  request.headers.addAll(headers);
  request.body = body;
  return request;
}

/// The body-sent callback `LLMService` put in [options] ([llmBodySentKey]),
/// or null when the caller supplied none.
void Function()? bodySentHookOf(Map<String, dynamic>? options) {
  final hook = options?[llmBodySentKey];
  return hook is void Function() ? hook : null;
}

/// [request] as it should be handed to `client.send`: unchanged, or — when
/// `options` carry [llmBodySentKey] — reporting the moment its body has been
/// handed to the connection in full. Apply it to a fully built request, at
/// the send call.
http.BaseRequest trackBodySent(http.BaseRequest request, Map<String, dynamic>? options) {
  final hook = bodySentHookOf(options);
  return hook == null ? request : _BodySentRequest(request, hook);
}

/// Forwards everything to [_inner] and calls [_onBodySent] when the body
/// stream ends. The client pipes [finalize] into the socket, so that end is
/// the moment the whole body has left this process. A wrapper because
/// `package:http`'s abortable request classes are final.
class _BodySentRequest extends http.BaseRequest with http.Abortable {
  final http.BaseRequest _inner;
  final void Function() _onBodySent;

  _BodySentRequest(this._inner, this._onBodySent) : super(_inner.method, _inner.url) {
    followRedirects = _inner.followRedirects;
    maxRedirects = _inner.maxRedirects;
    persistentConnection = _inner.persistentConnection;
  }

  @override
  Future<void>? get abortTrigger {
    final inner = _inner;
    return inner is http.Abortable ? inner.abortTrigger : null;
  }

  @override
  http.ByteStream finalize() {
    final body = _inner.finalize();
    // Copied after the inner finalize: a multipart request only settles its
    // boundary Content-Type and length there.
    headers.addAll(_inner.headers);
    contentLength = _inner.contentLength;
    super.finalize();
    return http.ByteStream(
      body.transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleDone: (sink) {
            _onBodySent();
            sink.close();
          },
        ),
      ),
    );
  }
}
