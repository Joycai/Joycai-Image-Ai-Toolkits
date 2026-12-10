import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/protocols/gemini_interactions_stream.dart';

/// The typed SSE event stream and the synchronous body parser. Pins the
/// step-index assembly, the whole-call-at-step.stop guarantee, the verbatim
/// replay carrier, and the terminal-status handling.
void main() {
  List<LLMResponseChunk> run(InteractionsStreamAssembler asm, List<Map<String, dynamic>> events) =>
      [for (final e in events) ...asm.feed(e)];

  group('InteractionsStreamAssembler', () {
    test('EOF without a terminal status marks text incomplete and rejects a tool batch', () {
      final text = InteractionsStreamAssembler();
      run(text, [
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {
            'type': 'model_output',
            'content': [
              {'type': 'text', 'text': 'partial'},
            ],
          },
        },
      ]);
      expect(text.finish()?.metadata, containsPair('stream_incomplete', true));

      final tools = InteractionsStreamAssembler();
      run(tools, [
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {'type': 'function_call', 'id': 'call_1', 'name': 'lookup', 'arguments': {}},
        },
        {'event_type': 'step.stop', 'index': 0},
      ]);
      expect(tools.finish, throwsA(isA<LLMApiException>()));
    });

    test('replay uses step indexes, and status updates can end without a token', () {
      final asm = InteractionsStreamAssembler();
      run(asm, [
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {'type': 'thought', 'signature': 'signed'},
        },
        {
          'event_type': 'step.start',
          'index': 1,
          'step': {'type': 'function_call', 'id': 'call_1', 'name': 'lookup', 'arguments': {}},
        },
        {'event_type': 'step.stop', 'index': 1},
        {'event_type': 'step.stop', 'index': 0},
        {'event_type': 'interaction.status_update', 'status': 'requires_action'},
      ]);
      expect(asm.finish(), isNull);
      expect(asm.toolTurnSteps?.map((step) => step['type']), ['thought', 'function_call']);
    });

    test('text deltas accumulate; completed publishes usage and finish', () {
      final asm = InteractionsStreamAssembler();
      final chunks = run(asm, [
        {
          'event_type': 'interaction.created',
          'interaction': {'id': 'i1', 'status': 'in_progress'},
        },
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {'type': 'model_output'},
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {'type': 'text', 'text': 'Hel'},
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {'type': 'text', 'text': 'lo'},
        },
        {'event_type': 'step.stop', 'index': 0},
        {
          'event_type': 'interaction.completed',
          'interaction': {
            'id': 'i1',
            'status': 'completed',
            'usage': {'total_input_tokens': 5, 'total_output_tokens': 2, 'total_tokens': 7},
          },
        },
      ]);
      expect(chunks.where((c) => c.textPart != null).map((c) => c.textPart).join(), 'Hello');
      expect(asm.sawEvent, isTrue);
      expect(asm.lastMetadata?['finish_reason'], 'stop');
      expect(asm.lastMetadata?['finish_reason_raw'], 'completed');
      expect(asm.lastMetadata?['promptTokenCount'], 5);
      expect(asm.toolTurnSteps, isNull);
    });

    test('a function call is emitted whole at step.stop, arguments decoded once', () {
      final asm = InteractionsStreamAssembler();
      final chunks = run(asm, [
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {'type': 'function_call', 'name': 'get_weather', 'id': 'call_1'},
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {'type': 'arguments_delta', 'arguments': '{"city":'},
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {'type': 'arguments_delta', 'arguments': '"Paris"}'},
        },
        {'event_type': 'step.stop', 'index': 0},
        {
          'event_type': 'interaction.completed',
          'interaction': {'id': 'i1', 'status': 'requires_action'},
        },
      ]);
      final calls = chunks
          .where((c) => c.toolCallPart != null)
          .map((c) => c.toolCallPart!)
          .toList();
      expect(calls, hasLength(1));
      expect(calls.single.id, 'call_1');
      expect(calls.single.name, 'get_weather');
      expect(calls.single.arguments, {'city': 'Paris'});
      // The carrier holds the decoded object, not the streamed fragments.
      expect(asm.toolTurnSteps, [
        {
          'type': 'function_call',
          'id': 'call_1',
          'name': 'get_weather',
          'arguments': {'city': 'Paris'},
        },
      ]);
      expect(asm.lastMetadata?['finish_reason'], 'stop');
    });

    test('thought summary and signature assemble into the replay carrier', () {
      final asm = InteractionsStreamAssembler();
      final chunks = run(asm, [
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {'type': 'thought'},
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {
            'type': 'thought_summary',
            'content': {'type': 'text', 'text': 'considering'},
          },
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {'type': 'thought_signature', 'signature': 'SIG-1'},
        },
        {'event_type': 'step.stop', 'index': 0},
        {
          'event_type': 'step.start',
          'index': 1,
          'step': {'type': 'function_call', 'name': 'f', 'id': 'c'},
        },
        {'event_type': 'step.stop', 'index': 1},
      ]);
      expect(
        chunks.where((c) => c.reasoningPart != null).map((c) => c.reasoningPart).join(),
        'considering',
      );
      expect(asm.toolTurnSteps, [
        {
          'type': 'thought',
          'signature': 'SIG-1',
          'summary': [
            {'type': 'text', 'text': 'considering'},
          ],
        },
        {'type': 'function_call', 'name': 'f', 'id': 'c', 'arguments': {}},
      ]);
    });

    test('an image delta becomes an image part and rides the carrier', () {
      final bytes = base64Encode([1, 2, 3, 4]);
      final asm = InteractionsStreamAssembler();
      final chunks = run(asm, [
        {
          'event_type': 'step.start',
          'index': 0,
          'step': {'type': 'model_output'},
        },
        {
          'event_type': 'step.delta',
          'index': 0,
          'delta': {'type': 'image', 'mime_type': 'image/png', 'data': bytes},
        },
        {'event_type': 'step.stop', 'index': 0},
      ]);
      expect(chunks.where((c) => c.imagePart != null).map((c) => c.imagePart).toList(), [
        [1, 2, 3, 4],
      ]);
    });

    test('an error event throws as an envelope error', () {
      final asm = InteractionsStreamAssembler();
      expect(
        () => asm.feed({
          'event_type': 'error',
          'error': {'code': 'not_found', 'message': 'boom'},
        }).toList(),
        throwsA(isA<LLMApiException>().having((e) => e.isEnvelope, 'isEnvelope', isTrue)),
      );
    });

    test('a failed status update throws', () {
      final asm = InteractionsStreamAssembler();
      expect(
        () => asm.feed({'event_type': 'interaction.status_update', 'status': 'failed'}).toList(),
        throwsA(isA<LLMApiException>()),
      );
    });

    test('requires_continuation records the token and reads as a cut reply', () {
      final asm = InteractionsStreamAssembler();
      run(asm, [
        {
          'event_type': 'interaction.status_update',
          'status': 'requires_continuation',
          'continuation_token': 'tok-1',
        },
      ]);
      expect(asm.lastMetadata?['continuation_token'], 'tok-1');
      expect(asm.lastMetadata?['finish_reason'], 'length');
    });
  });

  group('parseInteractionsResponse', () {
    test('a synchronous body yields thought, text and metadata', () {
      final chunks = parseInteractionsResponse({
        'id': 'i1',
        'status': 'completed',
        'steps': [
          {
            'type': 'thought',
            'signature': 'S',
            'summary': [
              {'type': 'text', 'text': 'hmm'},
            ],
          },
          {
            'type': 'model_output',
            'content': [
              {'type': 'text', 'text': 'answer'},
            ],
          },
        ],
        'usage': {'total_input_tokens': 3, 'total_output_tokens': 1, 'total_tokens': 4},
      }).toList();
      expect(
        chunks.where((c) => c.reasoningPart != null).map((c) => c.reasoningPart).join(),
        'hmm',
      );
      expect(chunks.where((c) => c.textPart != null).map((c) => c.textPart).join(), 'answer');
      expect(chunks.last.metadata?['finish_reason'], 'stop');
      expect(chunks.last.metadata?['promptTokenCount'], 3);
    });

    test('a failed body throws', () {
      expect(
        () => parseInteractionsResponse({'status': 'failed', 'steps': []}).toList(),
        throwsA(isA<LLMApiException>()),
      );
    });
  });

  group('interactionsChunksFromSseLine', () {
    test('data framing tolerates the optional space and skips named events', () {
      final asm = InteractionsStreamAssembler();
      expect(interactionsChunksFromSseLine('event: step.delta', asm), isEmpty);
      expect(interactionsChunksFromSseLine(': keep-alive', asm), isEmpty);
      expect(interactionsChunksFromSseLine('data: [DONE]', asm), isEmpty);
      final spaced = interactionsChunksFromSseLine(
        'data: {"event_type":"step.start","index":0,"step":{"type":"model_output"}}',
        asm,
      ).toList();
      expect(spaced, isEmpty); // step.start emits nothing on its own
      expect(asm.sawEvent, isTrue);
      final unspaced = interactionsChunksFromSseLine(
        'data:{"event_type":"step.delta","index":0,"delta":{"type":"text","text":"x"}}',
        asm,
      ).toList();
      expect(unspaced.single.textPart, 'x');
    });
  });
}
