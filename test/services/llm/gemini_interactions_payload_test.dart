import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/app_distribution.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_descriptor.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_interactions_payload.dart';

/// Verbatim request-payload assertions for the Interactions wire (layer 1).
/// The body is snake_case, stateless (`store: false`), and replays a
/// tool-calling turn's model steps unchanged — these pin the exact JSON so a
/// drift in spelling, ordering or the replay contract is caught here rather
/// than by a 400 upstream.
void main() {
  const defaultSafety = [
    {'type': 'harassment', 'threshold': 'block_medium_and_above'},
    {'type': 'hate_speech', 'threshold': 'block_medium_and_above'},
    {'type': 'sexually_explicit', 'threshold': 'block_medium_and_above'},
    {'type': 'dangerous_content', 'threshold': 'block_medium_and_above'},
  ];

  group('prepareInteractionsPayload', () {
    test('a minimal text turn is stateless and snake_case', () {
      final payload = prepareInteractionsPayload(
        [LLMMessage(role: LLMRole.user, content: 'hi')],
        null,
        modelId: 'gemini-4-neon',
      );
      expect(payload, {
        'model': 'gemini-4-neon',
        'input': [
          {
            'type': 'user_input',
            'content': [
              {'type': 'text', 'text': 'hi'},
            ],
          },
        ],
        'safety_settings': defaultSafety,
        'store': false,
      });
    });

    test('system instruction joins system turns; thinking asks for summaries', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.system, content: 'Be brief.'),
          LLMMessage(role: LLMRole.system, content: 'No preamble.'),
          LLMMessage(role: LLMRole.user, content: 'hi'),
        ],
        null,
        modelId: 'gemini-4-neon',
        thinking: GeminiThinkingGeneration.levelXhigh,
        reasoningEffort: ReasoningEffort.max,
      );
      expect(payload['system_instruction'], 'Be brief.\n\nNo preamble.');
      expect(payload['generation_config'], {
        'thinking_level': 'xhigh',
        'thinking_summaries': 'auto',
      });
    });

    test('tools are function declarations, resent every request', () {
      final payload = prepareInteractionsPayload(
        [LLMMessage(role: LLMRole.user, content: 'weather?')],
        null,
        tools: [
          LLMTool(
            name: 'get_weather',
            description: 'Look up weather.',
            parameters: {
              'type': 'object',
              'properties': {
                'city': {'type': 'string'},
              },
            },
          ),
        ],
        modelId: 'gemini-4-hydrogen',
        stream: true,
      );
      expect(payload['tools'], [
        {
          'type': 'function',
          'name': 'get_weather',
          'description': 'Look up weather.',
          'parameters': {
            'type': 'object',
            'properties': {
              'city': {'type': 'string'},
            },
          },
        },
      ]);
      expect(payload['generation_config'], {'stream_function_call_arguments': true});
      expect(payload['stream'], true);
    });

    test('streamed tool args: Vertex /v1 rejects, /v1beta1 and AI Studio accept', () {
      const v1 = 'https://aiplatform.googleapis.com/v1/projects/p/locations/global';
      expect(interactionsAcceptsStreamedToolArgs(v1), isFalse);
      expect(interactionsAcceptsStreamedToolArgs(v1.replaceFirst('/v1/', '/v1beta1/')), isTrue);
      expect(
        interactionsAcceptsStreamedToolArgs('https://generativelanguage.googleapis.com/v1beta'),
        isTrue,
      );
    });

    test('streamToolArguments: false omits stream_function_call_arguments', () {
      final payload = prepareInteractionsPayload(
        [LLMMessage(role: LLMRole.user, content: 'weather?')],
        null,
        tools: [
          LLMTool(name: 'get_weather', description: 'd', parameters: {'type': 'object'}),
        ],
        modelId: 'gemini-4-hydrogen',
        stream: true,
        streamToolArguments: false,
      );
      expect(payload.containsKey('generation_config'), isFalse);
      expect(payload['stream'], true);
    });

    test('image output declares a single ImageResponseFormat', () {
      final payload = prepareInteractionsPayload(
        [LLMMessage(role: LLMRole.user, content: 'draw a cat')],
        {'aspectRatio': '16:9', 'imageSize': '2K', 'outputFormat': 'png'},
        emitsImages: true,
        modelId: 'gemini-nano-banana-3',
      );
      expect(payload['response_format'], {
        'type': 'image',
        'aspect_ratio': '16:9',
        'image_size': '2K',
        'mime_type': 'image/png',
      });
      // The documented examples send response_format alone.
      expect(payload.containsKey('response_modalities'), isFalse);
    });

    test('transparent JPEG is refused before it reaches the wire', () {
      expect(
        () => prepareInteractionsPayload(
          [LLMMessage(role: LLMRole.user, content: 'draw')],
          {'background': 'transparent', 'outputFormat': 'jpeg'},
          emitsImages: true,
          modelId: 'gemini-nano-banana-3',
        ),
        throwsA(isA<LLMApiException>()),
      );
    });

    test('a tool-calling turn replays its model steps verbatim, same model', () {
      final steps = [
        {
          'type': 'thought',
          'signature': 'SIG-1',
          'summary': [
            {'type': 'text', 'text': 'considering'},
          ],
        },
        {
          'type': 'function_call',
          'id': 'call_1',
          'name': 'get_weather',
          'arguments': {'city': 'Paris'},
        },
      ];
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'weather?'),
          LLMMessage(
            role: LLMRole.assistant,
            content: '',
            toolCalls: [
              LLMToolCall(id: 'call_1', name: 'get_weather', arguments: {'city': 'Paris'}),
            ],
            rawInteractionSteps: steps,
            rawThinkingModelId: 'gemini-4-neon',
          ),
          LLMMessage(
            role: LLMRole.tool,
            content: '{"temp": 20}',
            toolCallId: 'call_1',
            toolName: 'get_weather',
          ),
          LLMMessage(role: LLMRole.user, content: 'thanks'),
        ],
        null,
        modelId: 'gemini-4-neon',
      );
      expect(payload['input'], [
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'weather?'},
          ],
        },
        {
          'type': 'thought',
          'signature': 'SIG-1',
          'summary': [
            {'type': 'text', 'text': 'considering'},
          ],
        },
        {
          'type': 'function_call',
          'id': 'call_1',
          'name': 'get_weather',
          'arguments': {'city': 'Paris'},
        },
        {
          'type': 'function_result',
          'call_id': 'call_1',
          'name': 'get_weather',
          'result': [
            {'type': 'text', 'text': '{"temp": 20}'},
          ],
        },
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'thanks'},
          ],
        },
      ]);
    });

    test('a mismatched model drops the thoughts and rebuilds bare calls', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'weather?'),
          LLMMessage(
            role: LLMRole.assistant,
            content: '',
            toolCalls: [
              LLMToolCall(id: 'call_1', name: 'get_weather', arguments: {'city': 'Paris'}),
            ],
            rawInteractionSteps: [
              {'type': 'thought', 'signature': 'SIG-1'},
              {
                'type': 'function_call',
                'id': 'call_1',
                'name': 'get_weather',
                'arguments': {'city': 'Paris'},
              },
            ],
            rawThinkingModelId: 'gemini-4-neon',
          ),
          LLMMessage(
            role: LLMRole.tool,
            content: '{}',
            toolCallId: 'call_1',
            toolName: 'get_weather',
          ),
        ],
        null,
        modelId: 'gemini-4-carbon',
      );
      // No thought step survives; the call is rebuilt without a signature.
      expect(payload['input'], [
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'weather?'},
          ],
        },
        {
          'type': 'function_call',
          'id': 'call_1',
          'name': 'get_weather',
          'arguments': {'city': 'Paris'},
        },
        {
          'type': 'function_result',
          'call_id': 'call_1',
          'name': 'get_weather',
          'result': [
            {'type': 'text', 'text': '{}'},
          ],
        },
      ]);
    });
  });

  group('server-side sessions', () {
    // A stored turn: the server kept it, the app recorded its id.
    LLMMessage storedTurn({String model = 'gemini-4-neon', String id = 'int_1'}) => LLMMessage(
      role: LLMRole.assistant,
      content: 'hello',
      interactionId: id,
      rawThinkingModelId: model,
    );

    test('the first stored turn replays in full with store: true', () {
      final payload = prepareInteractionsPayload(
        [LLMMessage(role: LLMRole.user, content: 'hi')],
        null,
        modelId: 'gemini-4-neon',
        serverSession: true,
      );
      expect(payload['store'], true);
      expect(payload.containsKey('previous_interaction_id'), isFalse);
      expect(payload['input'], [
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'hi'},
          ],
        },
      ]);
    });

    test('a clean tail continues the stored turn with only the new steps', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'hi'),
          storedTurn(),
          LLMMessage(role: LLMRole.user, content: 'next'),
        ],
        null,
        modelId: 'gemini-4-neon',
        serverSession: true,
      );
      expect(payload['store'], true);
      expect(payload['previous_interaction_id'], 'int_1');
      expect(payload['input'], [
        {
          'type': 'user_input',
          'content': [
            {'type': 'text', 'text': 'next'},
          ],
        },
      ]);
    });

    test('a tool loop continues with the results alone; names come from the anchor', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'weather?'),
          LLMMessage(
            role: LLMRole.assistant,
            content: '',
            interactionId: 'int_1',
            rawThinkingModelId: 'gemini-4-neon',
            toolCalls: [
              LLMToolCall(id: 'call_1', name: 'get_weather', arguments: {'city': 'Paris'}),
            ],
            rawInteractionSteps: [
              {'type': 'thought', 'signature': 'SIG-1'},
              {
                'type': 'function_call',
                'id': 'call_1',
                'name': 'get_weather',
                'arguments': {'city': 'Paris'},
              },
            ],
          ),
          // Persisted without a name: the anchor's call supplies it.
          LLMMessage(role: LLMRole.tool, content: '{"temp": 20}', toolCallId: 'call_1'),
        ],
        null,
        modelId: 'gemini-4-neon',
        serverSession: true,
      );
      expect(payload['previous_interaction_id'], 'int_1');
      // The stored steps are the server's now — never resent beside the id.
      expect(payload['input'], [
        {
          'type': 'function_result',
          'call_id': 'call_1',
          'name': 'get_weather',
          'result': [
            {'type': 'text', 'text': '{"temp": 20}'},
          ],
        },
      ]);
    });

    test('several client steps after the anchor all ride the delta', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'hi'),
          storedTurn(),
          LLMMessage(role: LLMRole.tool, content: '{}', toolCallId: 'c', toolName: 'f'),
          LLMMessage(role: LLMRole.user, content: 'looked at the image'),
          LLMMessage(role: LLMRole.user, content: 'next'),
        ],
        null,
        modelId: 'gemini-4-neon',
        serverSession: true,
      );
      expect(payload['previous_interaction_id'], 'int_1');
      expect((payload['input'] as List).length, 3);
    });

    test('a model switch replays in full under store: true, without the id', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'hi'),
          storedTurn(),
          LLMMessage(role: LLMRole.user, content: 'next'),
        ],
        null,
        modelId: 'gemini-4-carbon',
        serverSession: true,
      );
      expect(payload['store'], true);
      expect(payload.containsKey('previous_interaction_id'), isFalse);
      expect((payload['input'] as List).length, 3);
    });

    test('a stateless or rewritten last turn breaks the chain', () {
      for (final last in [
        // A turn produced with store: false — its id was never kept.
        LLMMessage(role: LLMRole.assistant, content: 'hello'),
        // A rewritten turn: the repair dropped the id with the raw steps.
        LLMMessage(role: LLMRole.assistant, content: 'hello', rawThinkingModelId: 'gemini-4-neon'),
      ]) {
        final payload = prepareInteractionsPayload(
          [
            LLMMessage(role: LLMRole.user, content: 'hi'),
            storedTurn(),
            last,
            LLMMessage(role: LLMRole.user, content: 'next'),
          ],
          null,
          modelId: 'gemini-4-neon',
          serverSession: true,
        );
        expect(payload.containsKey('previous_interaction_id'), isFalse);
        expect((payload['input'] as List).length, 4);
      }
    });

    test('an empty tail replays in full — there is nothing new to say', () {
      final payload = prepareInteractionsPayload(
        [LLMMessage(role: LLMRole.user, content: 'hi'), storedTurn()],
        null,
        modelId: 'gemini-4-neon',
        serverSession: true,
      );
      expect(payload.containsKey('previous_interaction_id'), isFalse);
      expect((payload['input'] as List).length, 2);
    });

    test('the switch off stays stateless even with ids in history', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'hi'),
          storedTurn(),
          LLMMessage(role: LLMRole.user, content: 'next'),
        ],
        null,
        modelId: 'gemini-4-neon',
      );
      expect(payload['store'], false);
      expect(payload.containsKey('previous_interaction_id'), isFalse);
      expect((payload['input'] as List).length, 3);
    });

    test('the fallback replay keeps store: true and drops only the id', () {
      final payload = prepareInteractionsPayload(
        [
          LLMMessage(role: LLMRole.user, content: 'hi'),
          storedTurn(),
          LLMMessage(role: LLMRole.user, content: 'next'),
        ],
        null,
        modelId: 'gemini-4-neon',
        serverSession: true,
        resumeServerSession: false,
      );
      expect(payload['store'], true);
      expect(payload.containsKey('previous_interaction_id'), isFalse);
      expect((payload['input'] as List).length, 3);
    });
  });

  group('the stored interaction id', () {
    test('survives persistence and the model-link rewrite', () {
      final m = LLMMessage(
        role: LLMRole.assistant,
        content: 'hello',
        interactionId: 'int_1',
        rawThinkingModelId: 'gemini-4-neon',
      );
      final back = LLMMessage.fromJson(m.toJson());
      expect(back.interactionId, 'int_1');
      expect(back.rawThinkingModelId, 'gemini-4-neon');
      expect(back.withModelDbId(7).interactionId, 'int_1');
    });

    test('an absent or empty id reads as null', () {
      expect(
        LLMMessage.fromJson(const {'role': 'assistant', 'content': 'x'}).interactionId,
        isNull,
      );
      expect(
        LLMMessage.fromJson(const {'role': 'assistant', 'content': 'x', 'interactionId': ''})
            .interactionId,
        isNull,
      );
    });
  });

  group('interactionsThinkingLevel', () {
    String? level(GeminiThinkingGeneration g, ReasoningEffort? e) =>
        interactionsThinkingLevel(g, e);

    test('default effort sends nothing', () {
      expect(level(GeminiThinkingGeneration.levelXhigh, null), isNull);
      expect(level(GeminiThinkingGeneration.none, ReasoningEffort.high), isNull);
    });

    test('Gemini 3 levels keep minimal; max is high', () {
      expect(level(GeminiThinkingGeneration.level, ReasoningEffort.off), 'minimal');
      expect(level(GeminiThinkingGeneration.level, ReasoningEffort.max), 'high');
    });

    test('Gemini 4 never sends minimal; off falls to low', () {
      for (final g in [
        GeminiThinkingGeneration.levelNoMinimal,
        GeminiThinkingGeneration.levelXhigh,
      ]) {
        expect(level(g, ReasoningEffort.off), 'low', reason: '$g');
        expect(level(g, ReasoningEffort.low), 'low', reason: '$g');
      }
    });

    test('xhigh is the top only where the model takes it', () {
      expect(level(GeminiThinkingGeneration.levelXhigh, ReasoningEffort.max), 'xhigh');
      expect(level(GeminiThinkingGeneration.levelNoMinimal, ReasoningEffort.max), 'high');
    });
  });

  group('interactionsSafetySettings', () {
    test('BLOCK_NONE and OFF both map to the wire\'s single off rung', () {
      final settings = interactionsSafetySettings({
        'HARM_CATEGORY_HARASSMENT': 'BLOCK_NONE',
        'HARM_CATEGORY_HATE_SPEECH': 'OFF',
        'HARM_CATEGORY_SEXUALLY_EXPLICIT': 'BLOCK_ONLY_HIGH',
        'HARM_CATEGORY_DANGEROUS_CONTENT': 'BLOCK_LOW_AND_ABOVE',
      });
      // Store builds normalize() constrains thresholds to low/medium before
      // the wire mapping ever sees them, so the permissive rungs only reach
      // 'off' in a direct build (the same branch the ③ safety tests use).
      const off = AppDistribution.direct ? 'off' : 'block_medium_and_above';
      const onlyHigh = AppDistribution.direct ? 'block_only_high' : 'block_medium_and_above';
      expect(settings, [
        {'type': 'harassment', 'threshold': off},
        {'type': 'hate_speech', 'threshold': off},
        {'type': 'sexually_explicit', 'threshold': onlyHigh},
        {'type': 'dangerous_content', 'threshold': 'block_low_and_above'},
      ]);
    });
  });

  group('interactionsUsageMetadata', () {
    test('output excludes thoughts; the normalizer sums them back', () {
      // The official SSE trace arithmetic: 62 + 171 + 297 = 530.
      final meta = interactionsUsageMetadata({
        'total_input_tokens': 62,
        'total_output_tokens': 171,
        'total_thought_tokens': 297,
        'total_tokens': 530,
        'total_cached_tokens': 10,
        'input_tokens_by_modality': [
          {'modality': 'text', 'tokens': 62},
        ],
        'output_tokens_by_modality': [
          {'modality': 'text', 'tokens': 171},
        ],
      });
      expect(meta['promptTokenCount'], 62);
      expect(meta['candidatesTokenCount'], 171);
      expect(meta['thoughtsTokenCount'], 297);
      expect(meta['totalTokenCount'], 530);
      expect(meta['cachedContentTokenCount'], 10);
      expect(meta['promptTokensDetails'], [
        {'modality': 'TEXT', 'tokenCount': 62},
      ]);
      expect(meta['candidatesTokensDetails'], [
        {'modality': 'TEXT', 'tokenCount': 171},
      ]);
    });

    test('a non-map usage is empty', () {
      expect(interactionsUsageMetadata(null), isEmpty);
    });
  });

  group('interactionsFinishReason', () {
    test('incomplete and requires_continuation read as a cut reply', () {
      expect(interactionsFinishReason('incomplete'), 'length');
      expect(interactionsFinishReason('requires_continuation'), 'length');
    });

    test('a normal end reads as stop', () {
      expect(interactionsFinishReason('completed'), 'stop');
      expect(interactionsFinishReason('requires_action'), 'stop');
      expect(interactionsFinishReason(null), isNull);
    });
  });

  group('InteractionsStepsCollector', () {
    test('keeps model steps only for a turn that called a tool', () {
      final withCall = InteractionsStepsCollector()
        ..feedSteps([
          {'type': 'user_input', 'content': 'hi'},
          {'type': 'thought', 'signature': 'S'},
          {'type': 'function_call', 'id': 'c', 'name': 'f', 'arguments': {}},
          {'type': 'model_output', 'content': []},
        ]);
      expect(withCall.toolTurnSteps, [
        {'type': 'thought', 'signature': 'S'},
        {'type': 'function_call', 'id': 'c', 'name': 'f', 'arguments': {}},
        {'type': 'model_output', 'content': []},
      ]);

      final noCall = InteractionsStepsCollector()
        ..feedSteps([
          {'type': 'thought', 'signature': 'S'},
          {'type': 'model_output', 'content': []},
        ]);
      expect(noCall.toolTurnSteps, isNull);
    });
  });
}
