import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../llm_types.dart';
import '../responses_session_scope.dart';
import 'openai_responses_payload.dart';
import 'protocol.dart';

/// The `POST /responses` body for [target].
///
/// Rules that fail silently when broken (protocol 02 §7.1):
/// * `instructions` always, even `""`;
/// * `store: false` by default. The model's server session opt-in allows
///   storage and resumes only a verified Responses history prefix;
/// * function tools flat with an explicit `strict: false` — omitted, the
///   official host promotes the tool to strict and rewrites every schema
///   with optional fields into an "all required or 400" contract;
/// * `tool_choice` only beside function tools;
/// * `max_output_tokens` only when the caller capped the output;
/// * `include: ["reasoning.encrypted_content"]` only where the vendor
///   declares it needs asking.
Map<String, dynamic> buildResponsesPayload(
  LLMTarget target,
  List<LLMMessage> history, {
  Map<String, dynamic>? options,
  required bool isStreaming,
  List<LLMTool>? tools,
}) {
  return ResponsesRequest(
    target,
    history,
    isStreaming: isStreaming,
    options: options,
    tools: tools,
  ).payload;
}

/// Fingerprint the wire input, including any images and opaque replay items.
/// Sort object keys so a JSON round trip cannot invalidate a valid anchor.
String _digest(Object? value) =>
    sha256.convert(utf8.encode(jsonEncode(_ordered(value)))).toString();

Object? _ordered(Object? value) => switch (value) {
  Map<String, dynamic>() => {
    for (final key in (value.keys.toList()..sort())) key: _ordered(value[key]),
  },
  List() => value.map(_ordered).toList(),
  _ => value,
};

String _replyDigest(String text, List<LLMToolCall> calls, List<Map<String, dynamic>>? items) =>
    _digest([calls.isEmpty ? text.trim() : text, calls.map((c) => c.toJson()).toList(), items]);

/// A full, replayable body plus the optional continuation for this request.
final class ResponsesRequest {
  final Map<String, dynamic> fullPayload;
  final String scope;
  final String? historyDigest;
  final Map<String, dynamic> payload;

  factory ResponsesRequest(
    LLMTarget target,
    List<LLMMessage> history, {
    required bool isStreaming,
    Map<String, dynamic>? options,
    List<LLMTool>? tools,
  }) {
    final config = target.config;
    final connection = responsesConnectionScope(
      channelId: config.channelId,
      channelType: config.channelType,
      base: config.endpoint,
      revision: config.responsesConnectionRevision,
      route: config.responsesRoute,
    );
    final scope = _digest([
      config.id,
      connection,
      config.modelId,
      if (config.responsesConnectionRevision == null)
        unmanagedResponsesCredentialScope(config.apiKey),
    ]);
    final store =
        config.serverSession &&
        (config.responsesSessionGrant == null
            ? config.responsesConnectionRevision == null
            : config.responsesSessionGrant == connection);
    final offsets = store ? <int>[] : null;
    final input = buildResponsesInput(
      history,
      modelId: config.modelId,
      sessionScope: scope,
      messageOffsets: offsets,
    );
    final full = encodeResponsesPayload(
      target,
      history,
      isStreaming: isStreaming,
      input: input,
      store: store,
      options: options,
      tools: tools,
    );
    if (offsets == null) return ResponsesRequest._(full, scope, null, full);

    // Hash each serialized item once. Prefix validation and the new link
    // then hash only its short hashes, even when old items include images.
    final itemDigests = input.map(_digest).toList(growable: false);
    final anchor = _matchingAnchor(history, scope, offsets, itemDigests);
    final payload = anchor == null
        ? full
        : {
            ...full,
            'previous_response_id': history[anchor].responsesSession!.id,
            'input': input.sublist(offsets[anchor + 1]),
          };
    return ResponsesRequest._(full, scope, _digest(itemDigests), payload);
  }

  ResponsesRequest._(this.fullPayload, this.scope, this.historyDigest, this.payload);

  static int? _matchingAnchor(
    List<LLMMessage> history,
    String scope,
    List<int> offsets,
    List<String> itemDigests,
  ) {
    final index = history.lastIndexWhere((message) => message.role == LLMRole.assistant);
    if (index < 0) return null;
    final message = history[index];
    final link = message.responsesSession;
    if (link == null || link.id == null || link.scope != scope || message.truncated) return null;

    final tail = history.skip(index + 1).where((m) => m.role != LLMRole.system);
    if (tail.isEmpty) return null;
    final pending = message.toolCalls.map((c) => c.id).toSet();
    if (pending.length != message.toolCalls.length) return null;
    for (final m in tail) {
      if (m.role == LLMRole.tool) {
        if (!pending.remove(m.toolCallId)) return null;
      } else if (m.role != LLMRole.user || pending.isNotEmpty) {
        return null;
      }
    }
    if (pending.isNotEmpty ||
        link.replyDigest !=
            _replyDigest(message.content, message.toolCalls, message.rawResponseItems) ||
        link.historyDigest != _digest(itemDigests.sublist(0, offsets[index]))) {
      return null;
    }
    return index;
  }

  bool get storesHistory => historyDigest != null;

  bool rejectsSessionBody(Map<String, dynamic> body) =>
      storesHistory && _unsupportedResponsesSession(_responsesErrorField(body));

  bool rejectsSessionEvent(Map<String, dynamic> event) =>
      storesHistory && _unsupportedResponsesSession(_responsesEventError(event));

  ResponsesSessionLink? replayLink(
    Map<String, dynamic> body,
    String text,
    List<LLMToolCall> calls,
    List<Map<String, dynamic>>? items,
  ) {
    final digest = historyDigest;
    if (digest == null) return null;
    final rawId = body['id'];
    final id =
        body['status'] == 'completed' &&
            body['incomplete_details'] == null &&
            body['store'] != false &&
            (calls.isEmpty || items != null) &&
            rawId is String &&
            rawId.isNotEmpty
        ? rawId
        : null;
    if (id == null && items == null) return null;
    return ResponsesSessionLink(
      id: id,
      scope: scope,
      historyDigest: digest,
      replyDigest: _replyDigest(text, calls, items),
    );
  }
}

/// A plain HTTP failure must never trigger a replay of a potentially billed turn.
enum ResponsesSessionFailure { unsupported, staleAnchor, other }

ResponsesSessionFailure classifyResponsesFailure(
  int statusCode,
  List<int> bytes,
  Object? previousId,
) {
  final error = _responsesError(bytes);
  if (_unsupportedResponsesSession(error)) return ResponsesSessionFailure.unsupported;
  if ((statusCode == 400 || statusCode == 404) &&
      previousId is String &&
      _rejectedResponsesAnchor(error, previousId)) {
    return ResponsesSessionFailure.staleAnchor;
  }
  return ResponsesSessionFailure.other;
}

Map<String, dynamic>? _responsesError(List<int> bytes) {
  try {
    final decoded = jsonDecode(utf8.decode(bytes, allowMalformed: true));
    return _responsesErrorField(decoded);
  } on FormatException {
    // An unstructured transport error is handled by the ordinary HTTP path.
  }
  return null;
}

Map<String, dynamic>? _responsesErrorField(Object? envelope) {
  if (envelope is! Map<String, dynamic>) return null;
  return switch (envelope) {
    {'error': final Map<String, dynamic> error} => error,
    {'error': final String message} ||
    {'detail': final String message} => {...envelope, 'message': message},
    _ => null,
  };
}

Map<String, dynamic>? _responsesEventError(Map<String, dynamic> event) => switch (event['type']) {
  'error' => _responsesErrorField(event) ?? event,
  'response.failed' => _responsesErrorField(event['response']),
  _ => null,
};

final _staleResponseSubject = RegExp(
  r'''\b(?<subject>(?:previous )?response(?: id)?|previous_response_id)\b'''
  r'''(?:\s+(?:with\s+id\s+)?(?:['"`][a-z0-9_.:-]+['"`]|resp_[a-z0-9_-]+))?'''
  r'''\s*[:=]?\s*(?:(?:was|is|has)\s+)?'''
  r'''(?:not found|cannot be found|could not be found|does not exist|no longer exists|expired)\b''',
  caseSensitive: false,
);

final _unsupportedResponsesMessage = RegExp(
  r'\b(?:unsupported|not supported|not implemented|does not support|unknown parameter|unrecognized parameter)\b',
  caseSensitive: false,
);

final _namedResponsesSessionParam = RegExp(
  r'''\bprevious_response_id\b|['"`](?:store|previous_response_id)['"`]|\bstore\s+parameter\b|\bparameter\s*:?\s+store\b|\bstore\s*=\s*true\b|\bdoes\s+not\s+support\s+store\b|\bstore\s+is\s+(?:unsupported|not supported)\b''',
  caseSensitive: false,
);

final _falseOnlyStore = RegExp(
  r'\bmust\s+(?:be\s+(?:set\s+to\s+)?)?["\x27`]?false\b',
  caseSensitive: false,
);

final _explicitFalseOnlyStore = RegExp(
  r'''\bstore\b["'`]?\s+must\s+(?:be\s+(?:set\s+to\s+)?)?["'`]?false\b''',
  caseSensitive: false,
);

bool _unsupportedResponsesCode(Object? code) => switch (code) {
  'unsupported_parameter' || 'unsupported_value' || 'not_supported' || 'unknown_parameter' => true,
  _ => false,
};

bool _genericResponsesError(Object? code) =>
    code == null ||
    code == 'invalid_request_error' ||
    code == 'invalid_parameter' ||
    code == 'invalid_value';

bool _mentionsResponseId(String message, String id) =>
    RegExp('(?:^|[^a-zA-Z0-9_-])${RegExp.escape(id)}(?:[^a-zA-Z0-9_-]|\$)').hasMatch(message);

final _explicitResponseIds = RegExp(
  r'''\b(resp_[a-zA-Z0-9_-]+)\b|\b(?:previous response(?: id)?|response(?: id)?|previous_response_id)\s*[:=]?\s*['"`]([a-zA-Z0-9_.:-]+)['"`]''',
  caseSensitive: false,
);

final _genericNotFoundMessage = RegExp(
  r'^(?:(?:404|resource)\s+)?not found\.?$',
  caseSensitive: false,
);

bool _hasNoSpecificNotFoundDetail(Object? message) =>
    message == null ||
    (message is String &&
        (message.trim().isEmpty || _genericNotFoundMessage.hasMatch(message.trim())));

bool _rejectedResponsesAnchor(Map<String, dynamic>? error, String previousId) {
  final message = error?['message'];
  if (message is String &&
      _explicitResponseIds.allMatches(message).any((m) => (m[1] ?? m[2]) != previousId)) {
    return false;
  }
  return _matchesStaleResponsesError(error, previousId);
}

bool _matchesStaleResponsesError(Map<String, dynamic>? error, String previousId) => switch (error) {
  {'code': 'previous_response_not_found' || 'previous_response_expired'} => true,
  {'param': 'previous_response_id', 'code': 'response_not_found' || 'response_expired'} => true,
  {'param': 'previous_response_id', 'code': 'not_found'}
      when _hasNoSpecificNotFoundDetail(error['message']) =>
    true,
  {'message': final String message}
      when (error['param'] == null || error['param'] == 'previous_response_id') &&
          (_genericResponsesError(error['code']) ||
              error['code'] == 'response_not_found' ||
              error['code'] == 'not_found' ||
              error['code'] == 'response_expired') =>
    _staleResponseSubject
        .allMatches(message)
        .any(
          (match) =>
              error['param'] == 'previous_response_id' ||
              match.namedGroup('subject')!.toLowerCase().startsWith('previous') ||
              _mentionsResponseId(match[0]!, previousId),
        ),
  _ => false,
};

bool _unsupportedResponsesSession(Map<String, dynamic>? error) => switch (error) {
  {
    'param': 'store' || 'previous_response_id',
    'code':
        'unsupported_parameter' || 'unsupported_value' || 'not_supported' || 'unknown_parameter',
  } =>
    true,
  {'param': 'store' || 'previous_response_id', 'message': final String message}
      when _genericResponsesError(error['code']) =>
    _unsupportedResponsesMessage.hasMatch(message) ||
        (error['param'] == 'store' && _falseOnlyStore.hasMatch(message)),
  {'message': final String message} when error['param'] == null =>
    (_namedResponsesSessionParam.hasMatch(message) &&
            (_unsupportedResponsesCode(error['code']) ||
                (_genericResponsesError(error['code']) &&
                    _unsupportedResponsesMessage.hasMatch(message)))) ||
        (_genericResponsesError(error['code']) && _explicitFalseOnlyStore.hasMatch(message)),
  _ => false,
};
