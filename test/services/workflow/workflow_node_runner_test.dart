import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/prompt.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/services/assistant/prompt_optimizer_agent.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/output_spec.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_node_runner.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();
  late DatabaseService db;
  late int modelId;
  const maxTurns = 12;

  setUp(() async {
    db = await openTestDatabase();
    final channelId = await db.addChannel(
      LLMChannel(
        displayName: 'Test',
        endpoint: 'http://localhost',
        apiKey: 'k',
        type: 'openai-api-rest',
      ),
    );
    modelId = await db.addModel(
      LLMModel(channelId: channelId, modelId: 'chat-test', modelName: 'Chat Test', tag: 'chat'),
    );
  });

  tearDown(() async {
    PromptOptimizerAgent.debugRequestOverride = null;
    await closeTestDatabase(db);
  });

  test(
    'headless agent emits roundLimitNoticeToken when final round answers in plain text',
    () async {
      final session = PromptOptimizerSession(mode: AssistantMode.systemPrompt);
      session.addUserTurn('Synthesize cosplay prompt');
      var requests = 0;
      PromptOptimizerAgent.debugRequestOverride = (messages, tools, options) async {
        requests++;
        if (requests < maxTurns) {
          return LLMResponse(
            text: 'Checking references...',
            toolCalls: [
              LLMToolCall(id: 'list-$requests', name: 'list_reference_images', arguments: const {}),
            ],
            metadata: const {reportedCostKey: 0.25},
          );
        }
        return LLMResponse(
          text: 'Status report: I ran out of turns before calling submit_prompt.',
          metadata: const {reportedCostKey: 0.1},
        );
      };

      double reportedTotal = 0;
      await PromptOptimizerAgent.runTurn(
        session: session,
        modelIdentifier: modelId,
        outputKind: PresetOutputKind.prompt,
        referenceImages: const [],
        database: db,
        persistSession: false,
        allowAskUser: false,
        onReportedCost: (cost) => reportedTotal += cost,
      );

      expect(requests, maxTurns);
      expect(session.refinedPrompt, isNull);
      expect(
        session.transcript.any(
          (e) =>
              e.kind == OptimizerEntryKind.notice &&
              e.text == PromptOptimizerAgent.roundLimitNoticeToken,
        ),
        isTrue,
      );
      expect(reportedTotal, closeTo((maxTurns - 1) * 0.25 + 0.1, 0.0001));
    },
  );

  test('WorkflowNodeRunner rejects final-round status report and truncated plain text', () async {
    final runner = WorkflowNodeRunner(database: db);
    final node = WorkflowNode(
      id: 'n_llm',
      type: WorkflowNodeType.llmPrompt,
      title: 'LLM',
      x: 0,
      y: 0,
      config: {'modelDbId': modelId, 'mode': 'agent', 'pauseForReview': false},
    );

    // 1. Final round plain-text report must throw instead of leaking as a prompt.
    var calls = 0;
    PromptOptimizerAgent.debugRequestOverride = (messages, tools, options) async {
      calls++;
      if (calls < maxTurns) {
        return LLMResponse(
          text: '',
          toolCalls: [
            LLMToolCall(id: 'l-$calls', name: 'list_reference_images', arguments: const {}),
          ],
        );
      }
      return LLMResponse(text: 'I could not finish in time.');
    };
    await expectLater(
      () => runner.runLlmPromptNode(
        runId: 'r-limit',
        node: node,
        attempt: 1,
        instruction: 'test',
        imagePaths: const [],
        isCancelled: () => false,
        onTextChunk: (_) {},
        onLog: (_) {},
      ),
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', contains('maximum turn limit')),
      ),
    );

    // 2. Truncated plain-text reply must throw instead of leaking cut-off text.
    PromptOptimizerAgent.debugRequestOverride = (messages, tools, options) async =>
        LLMResponse(text: 'Cut off half sen', metadata: const {'finish_reason': 'length'});
    await expectLater(
      () => runner.runLlmPromptNode(
        runId: 'r-trunc',
        node: node,
        attempt: 1,
        instruction: 'test',
        imagePaths: const [],
        isCancelled: () => false,
        onTextChunk: (_) {},
        onLog: (_) {},
      ),
      throwsA(isA<StateError>().having((e) => e.message, 'message', contains('truncation'))),
    );
  });
}
