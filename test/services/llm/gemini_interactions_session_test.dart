import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

/// The server-side session on the wire (P2): `store: true` keeps each turn,
/// `previous_interaction_id` continues the last stored one with only the new
/// steps, and a rejected id is retried once as a full replay. The anchor
/// rule itself is pinned verbatim in `gemini_interactions_payload_test.dart`;
/// this file pins what actually reaches the socket and what the response
/// carries back.
void main() {
  HttpOverrides.global = null; // flutter_test answers every real request with a 400.

  late _SessionServer server;
  setUp(() async => server = await _SessionServer.start());
  tearDown(() => server.server.close(force: true));

  LLMModelConfig config({bool session = true}) => LLMModelConfig(
    modelId: 'gemini-4-neon',
    channelType: Vendors.googleRest,
    endpoint: '${server.host}/v1beta',
    apiKey: 'k',
    tag: 'chat',
    wireProtocol: WireProtocol.geminiInteractions.id,
    serverSession: session,
  );

  List<LLMMessage> continuationHistory() => [
    LLMMessage(role: LLMRole.user, content: 'hi'),
    LLMMessage(
      role: LLMRole.assistant,
      content: 'hello',
      interactionId: 'int_1',
      rawThinkingModelId: 'gemini-4-neon',
    ),
    LLMMessage(role: LLMRole.user, content: 'next'),
  ];

  group('sync', () {
    test('a continued turn sends the id and the delta; the new id comes back', () async {
      server.replies.add(_Reply.json(_completedBody('int_2')));
      final response = await LLMDispatcher().generate(config(), continuationHistory());
      final body = jsonDecode(server.seen.single.body) as Map<String, dynamic>;
      expect(body['store'], true);
      expect(body['previous_interaction_id'], 'int_1');
      expect(body['input'], [
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'next'},
          ],
        },
      ]);
      expect(response.interactionId, 'int_2');
      expect(response.rawThinkingModelId, 'gemini-4-neon');
    });

    test('a stateless request records no id even though the body carries one', () async {
      server.replies.add(_Reply.json(_completedBody('int_2')));
      final response = await LLMDispatcher().generate(
        config(session: false),
        continuationHistory(),
      );
      final body = jsonDecode(server.seen.single.body) as Map<String, dynamic>;
      expect(body['store'], false);
      expect(body.containsKey('previous_interaction_id'), isFalse);
      expect(response.interactionId, isNull);
    });

    test('a rejected id is retried once as a full replay under store: true', () async {
      server.replies.add(_Reply(400, '{"error":{"message":"unknown interaction"}}'));
      server.replies.add(_Reply.json(_completedBody('int_9')));
      final response = await LLMDispatcher().generate(config(), continuationHistory());
      expect(server.seen, hasLength(2));
      final first = jsonDecode(server.seen[0].body) as Map<String, dynamic>;
      final second = jsonDecode(server.seen[1].body) as Map<String, dynamic>;
      expect(first['previous_interaction_id'], 'int_1');
      expect(second['store'], true);
      expect(second.containsKey('previous_interaction_id'), isFalse);
      expect((second['input'] as List).length, 3);
      expect(response.interactionId, 'int_9');
    });

    test('a 400 on a request without an id is not retried', () async {
      server.replies.add(_Reply(400, '{"error":{"message":"bad body"}}'));
      await expectLater(
        LLMDispatcher().generate(config(), [LLMMessage(role: LLMRole.user, content: 'hi')]),
        throwsA(isA<LLMApiException>()),
      );
      expect(server.seen, hasLength(1));
    });

    test('a second rejection surfaces — the fallback is one shot', () async {
      server.replies.add(_Reply(400, '{"error":{"message":"unknown interaction"}}'));
      server.replies.add(_Reply(400, '{"error":{"message":"still bad"}}'));
      await expectLater(
        LLMDispatcher().generate(config(), continuationHistory()),
        throwsA(isA<LLMApiException>()),
      );
      expect(server.seen, hasLength(2));
    });
  });

  group('stream', () {
    test('a continued stream sends the delta and ends with the new id', () async {
      server.replies.add(_Reply.sse(_completedSse('int_2')));
      final chunks = await LLMDispatcher().generateStream(config(), continuationHistory()).toList();
      final body = jsonDecode(server.seen.single.body) as Map<String, dynamic>;
      expect(body['store'], true);
      expect(body['previous_interaction_id'], 'int_1');
      expect((body['input'] as List).length, 1);
      expect(chunks.last.isDone, isTrue);
      expect(chunks.where((c) => c.interactionId != null).single.interactionId, 'int_2');
      expect(chunks.map((c) => c.textPart ?? '').join(), 'ok');
    });

    test('a rejected id is retried once before any event reaches the caller', () async {
      server.replies.add(_Reply(400, '{"error":{"message":"unknown interaction"}}'));
      server.replies.add(_Reply.sse(_completedSse('int_9')));
      final chunks = await LLMDispatcher().generateStream(config(), continuationHistory()).toList();
      expect(server.seen, hasLength(2));
      final second = jsonDecode(server.seen[1].body) as Map<String, dynamic>;
      expect(second['store'], true);
      expect(second.containsKey('previous_interaction_id'), isFalse);
      expect(chunks.where((c) => c.interactionId != null).single.interactionId, 'int_9');
    });

    test('an interrupted stream carries no id to continue from', () async {
      // A text step, then EOF — no terminal status. The reply is marked
      // incomplete, and its interaction is not a chain link.
      server.replies.add(
        _Reply.sse(
          'data: {"event_type":"step.start","index":0,"step":{"type":"model_output"}}\n\n'
          'data: {"event_type":"step.delta","index":0,"delta":{"type":"text","text":"partial"}}\n\n',
        ),
      );
      final chunks = await LLMDispatcher().generateStream(config(), [
        LLMMessage(role: LLMRole.user, content: 'hi'),
      ]).toList();
      expect(chunks.any((c) => c.metadata?['stream_incomplete'] == true), isTrue);
      expect(chunks.every((c) => c.interactionId == null), isTrue);
    });

    test('a stateless stream records no id', () async {
      server.replies.add(_Reply.sse(_completedSse('int_2')));
      final chunks = await LLMDispatcher().generateStream(config(session: false), [
        LLMMessage(role: LLMRole.user, content: 'hi'),
      ]).toList();
      expect(chunks.every((c) => c.interactionId == null), isTrue);
    });
  });
}

Map<String, dynamic> _completedBody(String id) => {
  'id': id,
  'status': 'completed',
  'model': 'gemini-4-neon',
  'steps': [
    {
      'type': 'model_output',
      'content': [
        {'type': 'text', 'text': 'ok'},
      ],
    },
  ],
  'usage': {
    'total_input_tokens': 10,
    'total_output_tokens': 5,
    'total_thought_tokens': 0,
    'total_tokens': 15,
  },
};

String _completedSse(String id) =>
    'data: {"event_type":"interaction.created","interaction":{"id":"$id","status":"in_progress"}}\n\n'
    'data: {"event_type":"step.start","index":0,"step":{"type":"model_output"}}\n\n'
    'data: {"event_type":"step.delta","index":0,"delta":{"type":"text","text":"ok"}}\n\n'
    'data: {"event_type":"step.stop","index":0}\n\n'
    'data: {"event_type":"interaction.completed","interaction":${jsonEncode(_completedBody(id))}}\n\n';

/// One canned answer: a status, a body, and whether it is an SSE stream.
class _Reply {
  final int status;
  final String body;
  final bool sse;
  _Reply(this.status, this.body) : sse = false;
  _Reply.json(Map<String, dynamic> body) : this(200, jsonEncode(body));
  _Reply.sse(this.body) : status = 200, sse = true;
}

/// A loopback server that records every request and answers from a queue.
class _SessionServer {
  late HttpServer server;
  final List<({String url, String body})> seen = [];
  final List<_Reply> replies = [];

  static Future<_SessionServer> start() async {
    final s = _SessionServer();
    s.server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    s.server.listen((req) async {
      final body = await utf8.decoder.bind(req).join();
      s.seen.add((url: req.uri.toString(), body: body));
      final reply = s.replies.isNotEmpty
          ? s.replies.removeAt(0)
          : _Reply(500, '{"error":{"message":"no reply queued"}}');
      req.response.statusCode = reply.status;
      req.response.headers.contentType = reply.sse
          ? ContentType('text', 'event-stream')
          : ContentType.json;
      req.response.write(reply.body);
      await req.response.close();
    });
    return s;
  }

  String get host => 'http://127.0.0.1:${server.port}';
}
