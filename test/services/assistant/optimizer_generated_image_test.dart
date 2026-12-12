import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/assistant/prompt_optimizer_agent.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/assistant_session_repository.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/private_data_dir.dart';

void main() {
  final data = usePrivateDataDir('joycai_assistant_image_test');
  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jf4sAAAAASUVORK5CYII=',
  );
  LLMResponse requestImageGeneration() => LLMResponse(
    text: '',
    toolCalls: [LLMToolCall(id: 'image', name: 'request_image_generation', arguments: const {})],
  );

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDown(() => PromptOptimizerAgent.debugRequestOverride = null);

  test('an image-only reply is displayed, restored and removed with its session', () async {
    final session = PromptOptimizerSession()..addUserTurn('Draw a lighthouse.');
    PromptOptimizerAgent.debugRequestOverride = (messages, tools, options) async {
      if (tools!.any((tool) => tool.name == 'request_image_generation')) {
        expect(options, isNot(contains(responsesImageGenerationKey)));
        return requestImageGeneration();
      }
      expect(options[responsesImageGenerationKey], isTrue);
      return LLMResponse(
        text: '',
        generatedImages: [bytes],
        metadata: const {responsesHostedImagesKey: 1},
      );
    };

    await PromptOptimizerAgent.runTurn(
      session: session,
      modelIdentifier: 'model',
      referenceImages: const [],
      supportsHostedImages: true,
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

  test('images returned by other chat routes stay out of the transcript', () async {
    final session = PromptOptimizerSession()..addUserTurn('Say hello.');
    PromptOptimizerAgent.debugRequestOverride = (_, _, options) async {
      expect(options, isNot(contains(responsesImageGenerationKey)));
      return LLMResponse(text: 'Hello.', generatedImages: [bytes]);
    };
    await PromptOptimizerAgent.runTurn(
      session: session,
      modelIdentifier: 'model',
      referenceImages: const [],
      supportsHostedImages: true,
    );
    expect(session.transcript.last.text, 'Hello.');
    expect(session.transcript.last.generatedImages, isEmpty);
  });

  test('a stop after saving deletes the undelivered image', () async {
    final session = PromptOptimizerSession()..addUserTurn('Draw a lighthouse.');
    final directory = Directory(p.join(data.path, 'media', 'assistant'));
    List<File> images() => directory.existsSync()
        ? directory.listSync(recursive: true).whereType<File>().toList()
        : [];
    var stopped = false;
    PromptOptimizerAgent.debugRequestOverride = (_, _, options) async =>
        options[responsesImageGenerationKey] == true
        ? LLMResponse(
            text: '',
            generatedImages: [bytes],
            metadata: const {responsesHostedImagesKey: 1},
          )
        : requestImageGeneration();
    await PromptOptimizerAgent.runTurn(
      session: session,
      modelIdentifier: 'model',
      referenceImages: const [],
      supportsHostedImages: true,
      isCancelled: () => stopped |= images().any((file) => file.path.endsWith('.png')),
    );
    expect(stopped, isTrue);
    expect(images(), isEmpty);
    expect(session.transcript.last.kind, OptimizerEntryKind.user);
  });
}
