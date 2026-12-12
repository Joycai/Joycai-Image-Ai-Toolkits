import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_debug_logger.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/responses_session_scope.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

import '../../support/private_data_dir.dart';

void main() {
  usePrivateDataDir('responses_session');
  setUpAll(() => HttpOverrides.global = null);
  late HttpServer server;
  final requests = <Map<String, dynamic>>[];
  late int Function(Map<String, dynamic>) statusFor;
  late Map<String, String> Function(int) errorFor;
  late List<Map<String, dynamic>>? outputOverride;
  late bool omitResponseId;
  late Map<String, dynamic>? envelopeError;
  late Map<String, dynamic>? httpErrorBody;
  final dispatcher = LLMDispatcher();
  final first = LLMMessage(role: LLMRole.user, content: 'first');
  final followup = LLMMessage(role: LLMRole.user, content: 'next');

  LLMModelConfig config({
    bool store = true,
    int channelId = 1,
    String apiKey = 'test',
    int? revision,
  }) {
    final endpoint = 'http://127.0.0.1:${server.port}/v1';
    return LLMModelConfig(
      modelId: 'gpt-5.5',
      channelId: channelId,
      responsesConnectionRevision: revision,
      responsesSessionGrant: revision == null
          ? null
          : responsesConnectionScope(
              channelId: channelId,
              channelType: Vendors.openAIRest,
              base: endpoint,
              revision: revision,
              route: null,
            ),
      channelType: Vendors.openAIRest,
      endpoint: endpoint,
      apiKey: apiKey,
      serverSession: store,
      wireProtocol: WireProtocol.openaiResponses.id,
    );
  }

  setUp(() async {
    requests.clear();
    statusFor = (_) => 200;
    errorFor = (status) => {'code': status == 400 ? 'previous_response_not_found' : 'not_found'};
    outputOverride = null;
    omitResponseId = false;
    envelopeError = null;
    httpErrorBody = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;
      requests.add(body);
      final response = request.response;
      final status = statusFor(body);
      response.statusCode = status;
      if (status != 200) {
        response.write(jsonEncode(httpErrorBody ?? {'error': errorFor(status)}));
      } else if (envelopeError != null) {
        if (body['stream'] == true) {
          response.write('data: ${jsonEncode({'type': 'error', ...envelopeError!})}\n\n');
        } else {
          response.write(jsonEncode({'error': envelopeError}));
        }
      } else {
        final output =
            outputOverride ??
            [
              {
                'type': 'message',
                'status': 'completed',
                'content': [
                  {'type': 'output_text', 'text': 'hello'},
                ],
              },
            ];
        final result = {
          if (!omitResponseId) 'id': 'resp_${requests.length}',
          'status': 'completed',
          'store': body['store'],
          'output': output,
        };
        if (body['stream'] == true) {
          for (final event in [
            for (var i = 0; i < output.length; i++)
              {'type': 'response.output_item.done', 'item': output[i], 'output_index': i},
            {'type': 'response.completed', 'response': result},
          ]) {
            response.write('data: ${jsonEncode(event)}\n\n');
          }
        } else {
          response.write(jsonEncode(result));
        }
      }
      await response.close();
    });
  });
  tearDown(() => server.close(force: true));

  Future<LLMMessage> savedReply({LLMModelConfig? original}) async {
    final response = await dispatcher.generate(original ?? config(), [first]);
    expect(response.responsesSession?.id, 'resp_1');
    return LLMMessage.fromJson(
      jsonDecode(
        jsonEncode(
          LLMMessage(
            role: LLMRole.assistant,
            content: response.text,
            responsesSession: response.responsesSession,
          ).toJson(),
        ),
      ) as Map<String, dynamic>,
    );
  }

  test('reopened history sends only new input and resends current instructions', () async {
    final reply = await savedReply();
    await dispatcher.generate(config(), [
      LLMMessage(role: LLMRole.system, content: 'new instructions'),
      first,
      reply,
      followup,
    ]);
    expect(requests.first['store'], true);
    expect(requests.first, isNot(contains('previous_response_id')));
    expect(requests.last['previous_response_id'], 'resp_1');
    expect(requests.last['instructions'], 'new instructions');
    expect(requests.last['input'], hasLength(1));
  });

  test('changed history, channel, credential and opt-out each replay in full', () async {
    final reply = await savedReply();
    await dispatcher.generate(config(), [followup, reply, first]);
    await dispatcher.generate(config(channelId: 2), [first, reply, followup]);
    await dispatcher.generate(config(apiKey: 'different'), [first, reply, followup]);
    await dispatcher.generate(config(revision: 1), [first, reply, followup]);
    final off = await dispatcher.generate(config(store: false), [first, reply, followup]);
    for (final request in requests.skip(1)) {
      expect(request, isNot(contains('previous_response_id')));
      expect(request['input'], hasLength(3));
    }
    expect(requests.last['store'], false);
    expect(off.responsesSession, isNull);
  });

  test(
    'stream retries a missing response once with full history and captures the new ID',
    () async {
      final reply = await savedReply();
      statusFor = (request) => request.containsKey('previous_response_id') ? 400 : 200;
      final chunks = await dispatcher.generateStream(config(), [first, reply, followup]).toList();
      expect(requests, hasLength(3));
      expect(requests[1]['previous_response_id'], 'resp_1');
      expect(requests[2], isNot(contains('previous_response_id')));
      expect(requests[2]['store'], true);
      expect(requests[2]['input'], hasLength(3));
      expect(chunks.last.responsesSession?.id, 'resp_3');
    },
  );

  test(
    'debug log attributes continuation rejection and full replay to their own attempts',
    () async {
      final reply = await savedReply();
      statusFor = (request) => request.containsKey('previous_response_id') ? 400 : 200;
      final correlation = LLMLogCorrelation(contextId: 'responses', request: 1, leg: 0, attempt: 0);
      LLMDebugLogger.enabled = true;
      addTearDown(() => LLMDebugLogger.enabled = false);
      await LLMDebugLogger.runCorrelated(
        correlation,
        () => dispatcher.generate(config(), [first, reply, followup]),
      );
      final log = await correlation.opened.single.file.readAsString();
      expect(
        log,
        matches(
          RegExp(
            r'previous_response_id[\s\S]+Status: 400[\s\S]+previous_response_not_found'
            r'[\s\S]+--- RETRY REQUEST ---[\s\S]+first[\s\S]+--- RETRY RESPONSE ---'
            r'[\s\S]+Status: 200[\s\S]+Elapsed:',
          ),
        ),
      );
      expect(log, isNot(contains('Bearer test')));
    },
  );

  test('a rejected storage request records its outcome and closes the debug log', () async {
    statusFor = (_) => 400;
    errorFor = (_) => {'param': 'store', 'code': 'unsupported_value'};
    final correlation = LLMLogCorrelation(contextId: 'responses', request: 2, leg: 0, attempt: 0);
    LLMDebugLogger.enabled = true;
    addTearDown(() => LLMDebugLogger.enabled = false);
    await expectLater(
      LLMDebugLogger.runCorrelated(correlation, () => dispatcher.generate(config(), [first])),
      throwsA(isA<LLMServerSessionUnsupported>()),
    );
    final log = await correlation.opened.single.file.readAsString();
    expect(
      log,
      allOf(contains('Status: 400'), contains('unsupported_value'), contains('Elapsed:')),
    );
    expect(log, isNot(contains('--- RETRY REQUEST ---')));
  });

  test('generic 404 does not resend conversation', () async {
    final reply = await savedReply();
    statusFor = (_) => 404;
    await expectLater(
      dispatcher.generate(config(), [first, reply, followup]),
      throwsA(isA<LLMApiException>()),
    );
    expect(requests, hasLength(2));
  });

  test('replacing a database-resolved key drops the previous replay scope', () async {
    final original = config(revision: 0);
    final reply = await savedReply(original: original);
    await dispatcher.generate(original.withApiKey('replacement'), [first, reply, followup]);
    expect(requests.last, isNot(contains('previous_response_id')));
    expect(requests.last['store'], false);
    expect(requests.last['input'], hasLength(3));
  });

  test('an endpoint override cannot carry the original storage grant', () async {
    final original = config(revision: 0);
    final reply = await savedReply(original: original);
    expect(requests.first['store'], true);
    final replaced = original.withEndpoint('${original.endpoint}/replacement');
    await dispatcher.generate(replaced, [first, reply, followup]);
    expect(requests.last['store'], false);
    expect(requests.last, isNot(contains('previous_response_id')));
  });

  for (final detail in [null, 'Not Found']) {
    test('a structured not-found for previous_response_id retries with detail=$detail', () async {
      final reply = await savedReply();
      statusFor = (request) => request.containsKey('previous_response_id') ? 404 : 200;
      errorFor = (_) => {'code': 'not_found', 'param': 'previous_response_id', 'message': ?detail};
      await dispatcher.generate(config(), [first, reply, followup]);
      expect(requests, hasLength(3));
      expect(requests.last, isNot(contains('previous_response_id')));
    });
  }

  for (final subject in ['The previous response', 'Response']) {
    test('an explicit $subject error without param retries once', () async {
      final reply = await savedReply();
      statusFor = (request) => request.containsKey('previous_response_id') ? 404 : 200;
      errorFor = (_) => {
        'code': 'response_not_found',
        'message': "$subject 'resp_1' was not found.",
      };
      await dispatcher.generate(config(), [first, reply, followup]);
      expect(requests, hasLength(3));
      expect(requests.last, isNot(contains('previous_response_id')));
    });
  }

  test('a stale error naming a different response does not trigger replay', () async {
    final reply = await savedReply();
    statusFor = (_) => 404;
    errorFor = (_) => {
      'code': 'response_not_found',
      'message': "Previous response 'resp_10' was not found.",
    };
    await expectLater(
      dispatcher.generate(config(), [first, reply, followup]),
      throwsA(isA<LLMApiException>()),
    );
    expect(requests, hasLength(2));
  });

  for (final param in [null, 'previous_response_id']) {
    test(
      'a missing tool in the prior response does not trigger replay with param=$param',
      () async {
        final reply = await savedReply();
        statusFor = (_) => 400;
        errorFor = (_) => {
          'code': 'invalid_request_error',
          'param': ?param,
          'message': "Tool call 'call_a' was not found in response 'resp_1'.",
        };
        await expectLater(
          dispatcher.generate(config(), [first, reply, followup]),
          throwsA(isA<LLMApiException>()),
        );
        expect(requests, hasLength(2));
      },
    );
  }

  for (final code in [null, 'invalid_request_error']) {
    test('an explicit stale ID error with code $code retries local history once', () async {
      final reply = await savedReply();
      statusFor = (request) => request.containsKey('previous_response_id') ? 404 : 200;
      errorFor = (_) => {
        'param': 'previous_response_id',
        'message': 'Previous response could not be found.',
        'code': ?code,
      };
      await dispatcher.generate(config(), [first, reply, followup]);
      expect(requests, hasLength(3));
      expect(requests.last, isNot(contains('previous_response_id')));
    });
  }

  test('unsupported storage reports a distinct error without silently retrying', () async {
    statusFor = (_) => 400;
    errorFor = (_) => {'param': 'store', 'code': 'unsupported_value'};
    await expectLater(
      dispatcher.generate(config(), [first]),
      throwsA(isA<LLMServerSessionUnsupported>()),
    );
    expect(requests, hasLength(1));
  });

  for (final message in ['This endpoint does not support store.', 'store=true is not supported.']) {
    test('explicit message-only storage refusal: $message', () async {
      statusFor = (_) => 400;
      errorFor = (_) => {'message': message};
      await expectLater(
        dispatcher.generate(config(), [first]),
        throwsA(isA<LLMServerSessionUnsupported>()),
      );
      expect(requests, hasLength(1));
    });
  }

  test('a provider requiring store false gets an explicit opt-out error', () async {
    statusFor = (_) => 400;
    errorFor = (_) => {
      'param': 'store',
      'code': 'invalid_value',
      'message': 'Store must be set to false.',
    };
    await expectLater(
      dispatcher.generate(config(), [first]),
      throwsA(isA<LLMServerSessionUnsupported>()),
    );
    expect(requests, hasLength(1));
  });

  test('a relay refusal in top-level detail gets an explicit opt-out error', () async {
    statusFor = (_) => 400;
    httpErrorBody = {'detail': 'Store must be set to false.'};
    await expectLater(
      dispatcher.generate(config(), [first]),
      throwsA(isA<LLMServerSessionUnsupported>()),
    );
    expect(requests, hasLength(1));
  });

  test('unknown continuation parameter is reported as unsupported', () async {
    final reply = await savedReply();
    statusFor = (_) => 422;
    errorFor = (_) => {'param': 'previous_response_id', 'code': 'unknown_parameter'};
    await expectLater(
      dispatcher.generate(config(), [first, reply, followup]),
      throwsA(isA<LLMServerSessionUnsupported>()),
    );
    expect(requests, hasLength(2));
  });

  test('an explicit HTTP 501 session rejection is classified as permanent', () async {
    final reply = await savedReply();
    statusFor = (_) => 501;
    errorFor = (_) => {'param': 'previous_response_id', 'code': 'unsupported_parameter'};
    await expectLater(
      dispatcher.generate(config(), [first, reply, followup]),
      throwsA(isA<LLMServerSessionUnsupported>().having((e) => e.isTransient, 'retryable', false)),
    );
    expect(requests, hasLength(2));
  });

  for (final streaming in [false, true]) {
    test('session rejection in HTTP 200 is reported for streaming=$streaming', () async {
      envelopeError = {'code': 'unsupported_parameter', 'param': 'store'};
      final messages = [first];
      final request = streaming
          ? dispatcher.generateStream(config(), messages).toList()
          : dispatcher.generate(config(), messages);
      await expectLater(request, throwsA(isA<LLMServerSessionUnsupported>()));
      expect(requests, hasLength(1));
    });
  }

  test('an unsupported field named only in the error message is detected', () async {
    final reply = await savedReply();
    statusFor = (_) => 400;
    errorFor = (_) => {
      'code': 'unknown_parameter',
      'message': "Unknown parameter: 'previous_response_id'.",
    };
    await expectLater(
      dispatcher.generate(config(), [first, reply, followup]),
      throwsA(isA<LLMServerSessionUnsupported>()),
    );
    expect(requests, hasLength(2));
  });

  test('parallel tool results resume only when every call has one result', () async {
    outputOverride = [
      {'type': 'reasoning', 'id': 'rs_expired', 'summary': []},
      {'type': 'reasoning', 'id': 'rs_encrypted', 'summary': [], 'encrypted_content': 'opaque'},
      for (final id in ['call_a', 'call_b'])
        {
          'type': 'function_call',
          'id': 'item_$id',
          'call_id': id,
          'name': 'lookup',
          'arguments': '{}',
        },
    ];
    final turn = await dispatcher.generate(config(), [first]);
    expect(requests.first, isNot(contains('include')));
    final reply = LLMMessage(
      role: LLMRole.assistant,
      content: turn.text,
      toolCalls: turn.toolCalls,
      rawResponseItems: turn.rawResponseItems,
      rawThinkingModelId: turn.rawThinkingModelId,
      responsesSession: turn.responsesSession,
    );
    final results = [
      for (final id in ['call_a', 'call_b'])
        LLMMessage(role: LLMRole.tool, toolCallId: id, content: 'result'),
    ];
    outputOverride = null;
    await dispatcher.generate(config(), [first, reply, ...results]);
    expect(requests.last['previous_response_id'], 'resp_1');
    final input = requests.last['input'] as List;
    expect(input.map((item) => item['type']), ['function_call_output', 'function_call_output']);
    statusFor = (request) => request.containsKey('previous_response_id') ? 400 : 200;
    await dispatcher.generate(config(), [first, reply, ...results]);
    final fallback = requests.last['input'] as List;
    expect(fallback.map((item) => item['id']), isNot(contains('rs_expired')));
    expect(fallback.map((item) => item['id']), contains('rs_encrypted'));
    final fallbackCalls = fallback.where((item) => item['type'] == 'function_call');
    expect(fallbackCalls.map((item) => item['call_id']), ['call_a', 'call_b']);
    expect(fallbackCalls.map((item) => item['id']), [null, null]);

    await dispatcher.generate(config(apiKey: 'replacement'), [first, reply, ...results]);
    expect(requests.last, isNot(contains('previous_response_id')));
    final acrossCredentials = requests.last['input'] as List;
    expect(acrossCredentials.where((item) => item['type'] == 'reasoning'), isEmpty);
    expect(acrossCredentials.where((item) => item['type'] == 'function_call'), hasLength(2));
    await dispatcher.generate(config(), [first, reply, results.first]);
    expect(requests.last, isNot(contains('previous_response_id')));
  });

  test('a stored tool turn without a response ID retains replay scope', () async {
    omitResponseId = true;
    outputOverride = [
      {'type': 'reasoning', 'id': 'rs_remote_only', 'summary': []},
      {'type': 'reasoning', 'id': 'rs_opaque', 'summary': [], 'encrypted_content': 'opaque'},
      {'type': 'function_call', 'call_id': 'call_a', 'name': 'lookup', 'arguments': '{}'},
    ];
    final turn = await dispatcher.generate(config(), [first]);
    expect(turn.responsesSession, isNotNull);
    expect(turn.responsesSession!.id, isNull);
    final reply = LLMMessage.fromJson(
      LLMMessage(
        role: LLMRole.assistant,
        content: turn.text,
        toolCalls: turn.toolCalls,
        rawResponseItems: turn.rawResponseItems,
        rawThinkingModelId: turn.rawThinkingModelId,
        responsesSession: turn.responsesSession,
      ).toJson(),
    );
    final result = LLMMessage(role: LLMRole.tool, toolCallId: 'call_a', content: 'result');
    outputOverride = null;
    await dispatcher.generate(config(), [first, reply, result]);
    expect(requests.last, isNot(contains('previous_response_id')));
    final replay = requests.last['input'] as List;
    expect(replay.map((item) => item['id']), isNot(contains('rs_remote_only')));
    expect(replay.map((item) => item['id']), contains('rs_opaque'));
    await dispatcher.generate(config(apiKey: 'replacement'), [first, reply, result]);
    final across = requests.last['input'] as List;
    expect(across.where((item) => item['type'] == 'reasoning'), isEmpty);
    expect(across.where((item) => item['type'] == 'function_call'), hasLength(1));
  });
}
