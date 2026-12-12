import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/assistant/prompt_optimizer_agent.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/assistant_session_repository.dart';
import 'package:joycai_image_ai_toolkits/services/files/persistent_media_service.dart';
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
    expect(await repo.saveGeneratedImages(session.id, [bytes]), isEmpty);
    expect(await file.parent.exists(), isFalse);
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

  test('an unsaved image keeps its conversation link through restoration', () async {
    const id = 'unsaved-image';
    final repo = AssistantSessionRepository();
    await repo.upsertSession(id: id, mode: AssistantMode.systemPrompt, refImages: const []);
    await repo.appendMessages(id, 0, [
      LLMMessage(role: LLMRole.user, content: 'Draw a lighthouse.'),
      LLMMessage(
        role: LLMRole.assistant,
        content: '',
        generatedImages: [LLMAttachment.fromBytes(bytes, 'image/png')],
        responsesSession: const ResponsesSessionLink(
          id: 'resp_image',
          scope: 'scope',
          historyDigest: 'history',
          replyDigest: 'reply',
        ),
      ),
    ]);
    final stored = await repo.loadMessages(id);
    final restored = PromptOptimizerSession.fromStored(
      id: id,
      mode: AssistantMode.systemPrompt,
      history: stored.map((row) => row.message).toList(),
    );
    expect(restored.transcript.last.generatedImageUnsaved, isTrue);
    expect(restored.transcript.last.generatedImages, isEmpty);
    expect(restored.history.last.responsesSession?.id, 'resp_image');
    expect(restored.history.last.generatedImageContext, '[An image was generated.]');
  });

  test(
    'a completed but unusable hosted image disarms generation for the rest of the turn',
    () async {
      final session = PromptOptimizerSession()..addUserTurn('Draw a lighthouse.');
      var requests = 0;
      PromptOptimizerAgent.debugRequestOverride = (_, _, options) async {
        switch (++requests) {
          case 1:
            return requestImageGeneration();
          case 2:
            expect(options[responsesImageGenerationKey], isTrue);
            return LLMResponse(
              text: '',
              toolCalls: [
                LLMToolCall(id: 'refs', name: 'list_reference_images', arguments: const {}),
              ],
              metadata: const {responsesHostedImagesKey: 1, responsesUndeliveredImagesKey: 1},
            );
          default:
            expect(options, isNot(contains(responsesImageGenerationKey)));
            return LLMResponse(text: 'The provider did not return a usable image.');
        }
      };
      await PromptOptimizerAgent.runTurn(
        session: session,
        modelIdentifier: 'model',
        referenceImages: const [],
        supportsHostedImages: true,
      );
      expect(requests, 3);
      expect(session.transcript.any((entry) => entry.generatedImageUnavailable), isTrue);
      final stored = await AssistantSessionRepository().loadMessages(session.id);
      final restored = PromptOptimizerSession.fromStored(
        id: session.id,
        mode: session.mode,
        history: stored.map((row) => row.message).toList(),
      );
      expect(restored.transcript.any((entry) => entry.generatedImageUnavailable), isTrue);
    },
  );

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

  test('a failed deletion transaction leaves saved media untouched', () async {
    const id = 'failed-image-deletion';
    final db = await DatabaseService().database;
    final repo = AssistantSessionRepository();
    await repo.upsertSession(id: id, mode: AssistantMode.systemPrompt, refImages: const []);
    final file = File((await repo.saveGeneratedImages(id, [bytes])).single.path!);
    await db.execute('''
      CREATE TRIGGER fail_assistant_deletion BEFORE DELETE ON assistant_sessions
      WHEN OLD.id = '$id' BEGIN SELECT RAISE(ABORT, 'cannot delete'); END
    ''');
    try {
      await expectLater(repo.deleteSession(id), throwsA(isA<DatabaseException>()));
      expect(await file.exists(), isTrue);
      expect((await repo.listSessions()).map((session) => session.id), contains(id));
    } finally {
      await db.execute('DROP TRIGGER fail_assistant_deletion');
      await repo.deleteSession(id);
    }
  });

  test('a locked image is cleaned up later using the persisted deletion record', () async {
    const id = 'locked-image-deletion';
    final media = _InitiallyLockedMedia(() async => data.path);
    final repo = AssistantSessionRepository(media: media);
    await repo.upsertSession(id: id, mode: AssistantMode.systemPrompt, refImages: const []);
    final file = File((await repo.saveGeneratedImages(id, [bytes])).single.path!);

    await repo.deleteSession(id);
    expect(await file.exists(), isTrue);

    final reopenedRepo = AssistantSessionRepository();
    expect((await reopenedRepo.listSessions()).map((session) => session.id), isNot(contains(id)));
    expect(await file.exists(), isFalse);
  });

  test(
    'failed cleanup bookkeeping does not report a committed session deletion as failed',
    () async {
      const id = 'failed-cleanup-bookkeeping';
      final db = await DatabaseService().database;
      final repo = AssistantSessionRepository();
      await repo.upsertSession(id: id, mode: AssistantMode.systemPrompt, refImages: const []);
      await repo.saveGeneratedImages(id, [bytes]);
      await db.execute('''
      CREATE TRIGGER fail_assistant_cleanup BEFORE DELETE ON assistant_media_cleanup
      WHEN OLD.session_id = '$id' BEGIN SELECT RAISE(ABORT, 'cannot clear cleanup'); END
    ''');
      Future<List<Map<String, Object?>>> pending() =>
          db.query('assistant_media_cleanup', where: 'session_id = ?', whereArgs: [id]);
      try {
        await repo.deleteSession(id);
        expect(await pending(), hasLength(1));
        expect((await repo.listSessions()).map((session) => session.id), isNot(contains(id)));
      } finally {
        await db.execute('DROP TRIGGER fail_assistant_cleanup');
      }
      await repo.listSessions();
      expect(await pending(), isEmpty);
    },
  );
}

class _InitiallyLockedMedia extends PersistentMediaService {
  _InitiallyLockedMedia(Future<String> Function() dataDirectory)
    : super(dataDirectory: dataDirectory);

  @override
  Future<void> deleteAssistantImages(String sessionId) async {
    throw const FileSystemException('The file is locked');
  }
}
