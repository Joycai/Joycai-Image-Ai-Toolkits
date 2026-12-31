import '../../db/database_service.dart';
import '../../db/repositories/assistant_session_repository.dart';
import '../../llm/llm_types.dart';
import '../assistant_messages.dart';
import '../prompt_optimizer_session.dart';

/// Owns a turn's row, image files and retention writes on the same database.
class AssistantSessionPersistence {
  AssistantSessionPersistence(this.db) : repo = AssistantSessionRepository(db: db);
  final DatabaseService db;
  final AssistantSessionRepository repo;
  static const String retentionSettingKey = 'assistant_session_retention';
  static const int defaultRetention = 20;

  Future<List<LLMAttachment>> saveImages(String sessionId, LLMResponse response) =>
      repo.saveGeneratedImages(sessionId, response.generatedImages);

  Future<void> discardImages(List<LLMAttachment> images) => repo.discardGeneratedImages(images);

  /// Upserts the session row (title derived from the first user message) and
  /// appends any not-yet-persisted history messages, then applies the
  /// retention policy.
  Future<void> sync(
    PromptOptimizerSession session,
    List<Map<String, String>> referenceImages,
  ) async {
    if (session.history.isEmpty) return;
    session.title ??= _deriveTitle(session.history);
    await repo.upsertSession(
      id: session.id,
      title: session.title,
      mode: session.mode,
      refImages: referenceImages,
    );
    if (session.history.length > session.persistedCount) {
      final startSeq = await repo.nextSeq(session.id);
      await repo.appendMessages(
        session.id,
        startSeq,
        session.history.sublist(session.persistedCount),
      );
      session.persistedCount = session.history.length;
    }
    final keepStr = await db.getSetting(retentionSettingKey);
    await repo.enforceRetention(int.tryParse(keepStr ?? '') ?? defaultRetention);
  }

  static String _deriveTitle(List<LLMMessage> history) {
    final first = history
        .where(isRealUserTurn)
        .map((m) => m.content.trim())
        .firstWhere((c) => c.isNotEmpty, orElse: () => '');
    final oneLine = first.replaceAll(RegExp(r'\s+'), ' ');
    return oneLine.length <= 40 ? oneLine : '${oneLine.substring(0, 40)}…';
  }
}
