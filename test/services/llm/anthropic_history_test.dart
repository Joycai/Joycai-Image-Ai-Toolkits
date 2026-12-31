import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/anthropic_history.dart';

void main() {
  const text = {'type': 'text', 'text': 'visible'};
  const signed = {'type': 'thinking', 'thinking': 'summary', 'signature': 'seal'};
  const redacted = {'type': 'redacted_thinking', 'data': 'opaque'};

  test('hoists system prompts, drops empty turns and merges adjacent user text', () {
    final history = buildAnthropicHistory([
      LLMMessage(role: LLMRole.system, content: 'first'),
      LLMMessage(role: LLMRole.user, content: 'visible'),
      LLMMessage(role: LLMRole.system, content: ''),
      LLMMessage(role: LLMRole.assistant, content: ''),
      LLMMessage(role: LLMRole.system, content: 'second'),
      LLMMessage(role: LLMRole.user, content: 'more'),
    ]);
    expect(history.system, 'first\n\nsecond');
    expect(history.messages, [
      {
        'role': 'user',
        'content': [
          text,
          {'type': 'text', 'text': 'more'},
        ],
      },
    ]);
  });

  test('parallel tool results share one user turn and distinguish author text', () {
    final history = buildAnthropicHistory([
      LLMMessage(
        role: LLMRole.assistant,
        content: 'visible',
        toolCalls: [
          for (final id in ['a', 'b']) LLMToolCall(id: id, name: 'lookup', arguments: {'key': id}),
        ],
      ),
      LLMMessage(role: LLMRole.tool, toolCallId: 'a', content: ''),
      LLMMessage(role: LLMRole.tool, toolCallId: 'b', content: 'found'),
      LLMMessage(role: LLMRole.user, content: '[view_image result] image'),
      LLMMessage(role: LLMRole.user, content: 'continue'),
    ]);
    expect(history.system, isNull);
    expect(history.messages, [
      {
        'role': 'assistant',
        'content': [
          text,
          for (final id in ['a', 'b'])
            {
              'type': 'tool_use',
              'id': id,
              'name': 'lookup',
              'input': {'key': id},
            },
        ],
      },
      {
        'role': 'user',
        'content': [
          {'type': 'tool_result', 'tool_use_id': 'a', 'content': '(no output)'},
          {'type': 'tool_result', 'tool_use_id': 'b', 'content': 'found'},
          {'type': 'text', 'text': '[view_image result] image'},
          {'type': 'text', 'text': '[User message]\ncontinue'},
        ],
      },
    ]);
  });

  test('raw blocks retain order and never fall back to foreign display fields', () {
    final turn = LLMMessage(
      role: LLMRole.assistant,
      content: 'visible',
      rawThinkingModelId: 'source',
      rawThinkingBlocks: const [redacted, signed],
      reasoningContent: 'display',
      reasoningSignature: 'other',
    );
    List blocks(String model) =>
        buildAnthropicHistory([turn], modelId: model).messages.single['content'] as List;
    expect(blocks('source'), [redacted, signed, text]);
    expect(blocks('different'), [text]);
  });

  test('legacy thinking needs a signature and a compatible producer', () {
    List blocks({String? producer, String? signature}) =>
        buildAnthropicHistory([
              LLMMessage(
                role: LLMRole.assistant,
                content: 'visible',
                reasoningContent: 'summary',
                reasoningSignature: signature,
                rawThinkingModelId: producer,
              ),
            ], modelId: 'source').messages.single['content']
            as List;
    expect(blocks(signature: 'seal'), [signed, text]);
    expect(blocks(producer: 'source'), [text]);
    expect(blocks(producer: 'different', signature: 'seal'), [text]);
  });

  test('server tools are replayed verbatim for their model without mutating history', () {
    final original = <Map<String, dynamic>>[
      {'type': 'server_tool_use', 'id': 'search', 'name': 'web_search'},
      {
        'type': 'web_search_tool_result',
        'tool_use_id': 'search',
        'content': [
          {'type': 'web_search_result', 'encrypted_content': 'opaque'},
        ],
      },
    ];
    final turn = LLMMessage(
      role: LLMRole.assistant,
      content: 'visible',
      rawThinkingModelId: 'source',
      rawContentBlocks: original,
    );
    final replay =
        buildAnthropicHistory([turn], modelId: 'source').messages.single['content'] as List;
    expect(replay, original);
    replay.last['cache_control'] = {'type': 'ephemeral'};
    expect(original.last, isNot(contains('cache_control')));
    expect(buildAnthropicHistory([turn], modelId: 'different').messages.single['content'], [text]);
  });
}
