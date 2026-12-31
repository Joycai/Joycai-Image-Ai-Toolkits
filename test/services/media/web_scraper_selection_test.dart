import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/media/web_scraper_service.dart';

class _SelectionModel extends Fake implements LLMService {
  final LLMResponse Function(List<LLMMessage>) reply;
  _SelectionModel(this.reply);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #request) {
      return Future.value(reply(invocation.namedArguments[#messages] as List<LLMMessage>));
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  const link = ResponsesSessionLink(id: 'id', scope: 'scope', historyDigest: 'a', replyDigest: 'b');
  LLMResponse response(Map<String, dynamic> args, {bool cut = false}) => LLMResponse(
    text: '',
    rawContentBlocks: [
      {'type': 'server_tool_use'},
    ],
    responsesSession: link,
    metadata: {if (cut) 'finish_reason': 'length'},
    toolCalls: [LLMToolCall(id: 'select', name: 'select_images', arguments: args)],
  );
  Future<Set<String>> select(LLMResponse Function(List<LLMMessage>) reply) =>
      WebScraperService().selectImagesInBatch(
        llm: _SelectionModel(reply),
        modelIdentifier: 'model',
        requirement: 'flowers',
        pageUrl: 'https://example.org',
        batch: [
          {'url': 'a'},
        ],
      );

  test('cut tool calls never select images', () async {
    await expectLater(
      select(
        (_) => response({
          'ids': [0],
        }, cut: true),
      ),
      throwsException,
    );
  });

  test('a missing or malformed list cannot masquerade as an empty selection', () async {
    for (final args in <Map<String, dynamic>>[
      {},
      {'ids': 'no'},
      {
        'ids': [0, 'bad'],
      },
      {
        'ids': [9],
      },
    ]) {
      await expectLater(select((_) => response(args)), throwsException);
    }
    expect(await select((_) => response({'ids': []})), isEmpty);
  });

  test('repair round echoes server state and permits corrected arguments', () async {
    var requests = 0;
    final result = await select((messages) {
      if (++requests == 1) return response({});
      final replay = messages[messages.length - 2];
      expect(replay.responsesSession, same(link));
      expect(replay.rawContentBlocks!.single['type'], 'server_tool_use');
      expect(messages.last.toolCallId, 'select');
      return response({
        'ids': [0],
      });
    });
    expect(result, {'a'});
    expect(requests, 2);
  });
}
