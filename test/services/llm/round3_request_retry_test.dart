import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:joycai_image_ai_toolkits/models/token_usage.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  const model = 'gpt-4o';
  final messages = [LLMMessage(role: LLMRole.user, content: 'hello')];
  final service = LLMService();
  final usage = <TokenUsage>[];

  setUp(() {
    usage.clear();
    LLMService.configResolverOverride = (_) => LLMModelConfig(
      modelId: model,
      channelType: Vendors.openAIRest,
      endpoint: 'https://fixture.invalid/v1',
      apiKey: 'test',
    );
    LLMService.usageSinkOverride = (row) async => usage.add(row);
  });

  tearDown(() {
    LLMClientPool.disposeAll();
    LLMService.configResolverOverride = null;
    LLMService.usageSinkOverride = null;
  });

  for (final streaming in [false, true]) {
    test('cancel a 429 backoff without resubmitting (requestStream=$streaming)', () async {
      var attempts = 0;
      var stopped = false;
      final listener = service.addLogListener((message, {level = 'INFO', contextId}) {
        if (level == 'WARN' && message.contains('Retrying in')) {
          // Let the first delay start before changing the cancellation probe.
          scheduleMicrotask(() => stopped = true);
        }
      });
      addTearDown(() => service.removeLogListener(listener));
      final options = {'retryCount': 2, llmCancellationProbeKey: () => stopped};

      await http.runWithClient(
        () async {
          final request = streaming
              ? service
                    .requestStream(modelIdentifier: model, messages: messages, options: options)
                    .drain<void>()
              : service.request(
                  modelIdentifier: model,
                  messages: messages,
                  options: options,
                  useStream: false,
                );
          await expectLater(request, throwsA(isA<LLMCancelled>()));
        },
        () => MockClient((_) async {
          attempts++;
          return http.Response('busy', 429, headers: {'retry-after': '45'});
        }),
      );
      expect(stopped, isTrue);
      expect(attempts, 1);
      expect(usage, isEmpty);
    });
  }

  test('requestStream never replays delivered text after a transient disconnect', () async {
    var attempts = 0;
    final received = <String>[];
    final failure = TimeoutException('connection stalled');
    Stream<List<int>> body() async* {
      yield utf8.encode('data: {"choices":[{"delta":{"content":"partial answer"}}]}\n\n');
      throw failure;
    }

    await http.runWithClient(
      () async {
        final stream = service.requestStream(
          modelIdentifier: model,
          messages: messages,
          options: const {'retryCount': 1},
        );
        await expectLater(
          stream.forEach((chunk) {
            if (chunk.textPart case final text?) received.add(text);
          }),
          throwsA(same(failure)),
        );
      },
      () => MockClient.streaming((_, _) async {
        attempts++;
        return http.StreamedResponse(body(), 200);
      }),
    );
    expect(received.join(), 'partial answer');
    expect(attempts, 1);
    expect(usage, isEmpty);
  });
}
