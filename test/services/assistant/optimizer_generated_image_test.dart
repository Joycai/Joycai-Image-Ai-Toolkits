import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/assistant/prompt_optimizer_agent.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/assistant_session_repository.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/private_data_dir.dart';

void main() {
  usePrivateDataDir('joycai_assistant_image_test');

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDown(() => PromptOptimizerAgent.debugRequestOverride = null);

  test('an image-only reply is displayed, restored and removed with its session', () async {
    final session = PromptOptimizerSession()..addUserTurn('Draw a lighthouse.');
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jf4sAAAAASUVORK5CYII=',
    );
    PromptOptimizerAgent.debugRequestOverride = (messages, tools, options) async {
      expect(options[responsesImageGenerationKey], isTrue);
      return LLMResponse(text: '', generatedImages: [bytes]);
    };

    await PromptOptimizerAgent.runTurn(
      session: session,
      modelIdentifier: 'model',
      referenceImages: const [],
    );

    final reply = session.transcript.last;
    expect(reply.kind, OptimizerEntryKind.assistant);
    expect(reply.text, isEmpty);
    final file = File(reply.generatedImages.single.path!);
    expect(await file.readAsBytes(), bytes);

    final repo = AssistantSessionRepository();
    final stored = await repo.loadMessages(session.id);
    final restored = PromptOptimizerSession.fromStored(
      id: session.id,
      mode: session.mode,
      history: stored.map((row) => row.message).toList(),
    );
    expect(restored.transcript.last.generatedImages.single.path, file.path);

    await repo.deleteSession(session.id);
    expect(await file.exists(), isFalse);
  });
}
