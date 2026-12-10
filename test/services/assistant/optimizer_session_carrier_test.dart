import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/assistant/prompt_optimizer_agent.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';

/// The server-side session anchor ([LLMMessage.interactionId]) is a replay
/// carrier like the verbatim steps: wherever history rewrites a turn, the
/// stored interaction no longer stands for what the app would send, so the
/// id must go with the raw steps. A surviving id would continue a server
/// chain whose stored turn differs from the rewritten one — silently.
void main() {
  LLMMessage writeTurn({String? interactionId}) => LLMMessage(
    role: LLMRole.assistant,
    content: '',
    interactionId: interactionId,
    rawThinkingModelId: 'gemini-4-neon',
    rawInteractionSteps: [
      {'type': 'thought', 'signature': 'SIG'},
      {
        'type': 'function_call',
        'id': 'c1',
        'name': 'write_knowledge_file',
        'arguments': {'path': 'a.md', 'content': 'x' * 500},
      },
    ],
    toolCalls: [
      LLMToolCall(
        id: 'c1',
        name: 'write_knowledge_file',
        arguments: {'path': 'a.md', 'content': 'x' * 500},
      ),
    ],
  );

  test('eliding a bulky write drops the id with the verbatim steps', () {
    final elided = PromptOptimizerAgent.elideForTest(writeTurn(interactionId: 'int_1'));
    expect(elided.interactionId, isNull);
    expect(elided.rawInteractionSteps, isNull);
    // The elision itself still happened — the body is out of the arguments.
    expect(elided.toolCalls.single.arguments['content'], contains('elided'));
  });

  test('a repair that strips calls drops the id too', () {
    final duplicated = LLMMessage(
      role: LLMRole.assistant,
      content: '',
      interactionId: 'int_1',
      rawThinkingModelId: 'gemini-4-neon',
      toolCalls: [
        LLMToolCall(id: 'c1', name: 'f', arguments: const {}),
        LLMToolCall(id: 'c1', name: 'f', arguments: const {}),
      ],
    );
    final out = PromptOptimizerAgent.repairToolCallPairing([
      LLMMessage(role: LLMRole.user, content: 'go'),
      duplicated,
      LLMMessage(role: LLMRole.tool, content: '{}', toolCallId: 'c1', toolName: 'f'),
    ]);
    final rewritten = out[1];
    expect(rewritten.toolCalls, hasLength(1));
    expect(rewritten.interactionId, isNull);
  });

  test('an intact history keeps the id — the same objects come back', () {
    final turn = writeTurn(interactionId: 'int_1');
    final h = [
      LLMMessage(role: LLMRole.user, content: 'go'),
      turn,
      LLMMessage(
        role: LLMRole.tool,
        content: '{"status":"ok"}',
        toolCallId: 'c1',
        toolName: 'write_knowledge_file',
      ),
    ];
    final out = PromptOptimizerAgent.repairToolCallPairing(h);
    expect(identical(out[1], turn), isTrue);
    expect(out[1].interactionId, 'int_1');
  });
}
