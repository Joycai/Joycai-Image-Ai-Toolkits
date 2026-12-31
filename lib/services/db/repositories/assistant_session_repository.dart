import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/image_magic.dart';
import '../../../models/assistant_mode.dart';
import '../../files/persistent_media_service.dart';
import '../../llm/llm_types.dart';
import '../database_connection.dart' show RepositoryContext;

/// Metadata row of a persisted assistant conversation.
class AssistantSessionMeta {
  final String id;
  final String? title;
  final AssistantMode mode;
  final List<Map<String, String>> refImages; // {path, name}
  final DateTime createdAt;
  final DateTime updatedAt;

  const AssistantSessionMeta({
    required this.id,
    this.title,
    required this.mode,
    this.refImages = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  static AssistantSessionMeta fromRow(Map<String, dynamic> row) {
    List<Map<String, String>> images = [];
    try {
      images = [
        for (final e in (jsonDecode(row['ref_images'] as String? ?? '[]') as List))
          if (e is Map) e.map((k, v) => MapEntry(k.toString(), v.toString())),
      ];
    } catch (_) {}
    return AssistantSessionMeta(
      id: row['id'] as String,
      title: row['title'] as String?,
      mode: AssistantMode.values.asNameMap()[row['mode']] ?? AssistantMode.systemPrompt,
      refImages: images,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int? ?? 0),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int? ?? 0),
    );
  }
}

/// One persisted message (raw LLM history entry) of a conversation.
class StoredAssistantMessage {
  final int seq;
  final LLMMessage message;
  final bool compacted;
  final bool isSummary;

  const StoredAssistantMessage({
    required this.seq,
    required this.message,
    this.compacted = false,
    this.isSummary = false,
  });
}

/// SQLite persistence for prompt-assistant conversations.
///
/// Messages are stored as one JSON blob per row ([LLMMessage.toJson]);
/// attachments round-trip as file paths only. Rows that were folded into a
/// compaction summary keep `compacted = 1` so the full history stays
/// inspectable while replay skips them.
class AssistantSessionRepository {
  AssistantSessionRepository({RepositoryContext? db, this._media})
    : _dbService = db ?? RepositoryContext();

  final RepositoryContext _dbService;
  final PersistentMediaService? _media;

  Future<Database> _getDb() async => _dbService.database;

  Future<void> upsertSession({
    required String id,
    String? title,
    required AssistantMode mode,
    required List<Map<String, String>> refImages,
  }) async {
    final db = await _getDb();
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await db.query(
      'assistant_sessions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert('assistant_sessions', {
        'id': id,
        'title': title,
        'mode': mode.name,
        'ref_images': jsonEncode(refImages),
        'created_at': now,
        'updated_at': now,
      });
    } else {
      await db.update(
        'assistant_sessions',
        {
          'title': ?title,
          // Not fixed at insert: a knowledge session moves between writing
          // prompts and maintenance without becoming another session.
          'mode': mode.name,
          'ref_images': jsonEncode(refImages),
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  /// Records a knowledge session's switch of use at once, rather than at the
  /// next turn's sync — a switch followed by quitting would otherwise restore
  /// into the mode it left. A session with no row yet has nothing to update;
  /// its first sync writes the mode it has by then.
  Future<void> setSessionMode(String id, AssistantMode mode) async {
    final db = await _getDb();
    await db.update('assistant_sessions', {'mode': mode.name}, where: 'id = ?', whereArgs: [id]);
  }

  /// Appends [messages] starting at [startSeq] (the session's message count
  /// before this batch). Also bumps the session's updated_at.
  Future<void> appendMessages(String sessionId, int startSeq, List<LLMMessage> messages) async {
    if (messages.isEmpty) return;
    final db = await _getDb();
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    for (int i = 0; i < messages.length; i++) {
      batch.insert('assistant_messages', {
        'session_id': sessionId,
        'seq': startSeq + i,
        'message': jsonEncode(messages[i].toJson()),
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    batch.update(
      'assistant_sessions',
      {'updated_at': now},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
    await batch.commit(noResult: true);
  }

  /// Compaction: flags every currently active row as `compacted`, then
  /// appends [active] (summary first, then the kept tail) as fresh rows.
  /// Replay reads only non-compacted rows in seq order, so it sees exactly
  /// the new in-memory history; the flagged rows remain for full-history
  /// inspection.
  Future<void> compactAll(String sessionId, List<LLMMessage> active) async {
    final db = await _getDb();
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.update(
        'assistant_messages',
        {'compacted': 1},
        where: 'session_id = ? AND compacted = 0',
        whereArgs: [sessionId],
      );
      final rows = await txn.rawQuery(
        'SELECT MAX(seq) AS m FROM assistant_messages WHERE session_id = ?',
        [sessionId],
      );
      final int seq = ((rows.first['m'] as int?) ?? -1) + 1;
      for (int i = 0; i < active.length; i++) {
        await txn.insert('assistant_messages', {
          'session_id': sessionId,
          'seq': seq + i,
          'message': jsonEncode(active[i].toJson()),
          'compacted': 0,
          'is_summary': i == 0 ? 1 : 0,
          'created_at': now,
        });
      }
      await txn.update(
        'assistant_sessions',
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [sessionId],
      );
    });
  }

  Future<List<AssistantSessionMeta>> listSessions() async {
    final db = await _getDb();
    await _cleanDeletedImages(db);
    final rows = await db.query('assistant_sessions', orderBy: 'updated_at DESC');
    return rows.map(AssistantSessionMeta.fromRow).toList();
  }

  Future<AssistantSessionMeta?> getSession(String id) async {
    final db = await _getDb();
    final rows = await db.query('assistant_sessions', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AssistantSessionMeta.fromRow(rows.first);
  }

  /// Messages for replay: compacted rows excluded, summary rows included.
  /// Individually corrupt rows are dropped with a debug log — a damaged
  /// message must not make the whole conversation unopenable.
  Future<List<StoredAssistantMessage>> loadMessages(
    String sessionId, {
    bool includeCompacted = false,
  }) async {
    final db = await _getDb();
    final rows = await db.query(
      'assistant_messages',
      where: includeCompacted ? 'session_id = ?' : 'session_id = ? AND compacted = 0',
      whereArgs: [sessionId],
      orderBy: 'seq ASC',
    );
    final result = <StoredAssistantMessage>[];
    for (final row in rows) {
      try {
        final json = (jsonDecode(row['message'] as String) as Map).cast<String, dynamic>();
        // An unrecognized role would make LLMMessage.fromJson throw; checked
        // first so the log names the row. Dropping it is the honest outcome;
        // the pairing repair on restore
        // (PromptOptimizerAgent.repairToolCallPairing) absorbs the gap it
        // leaves.
        if (!LLMRole.values.asNameMap().containsKey(json['role'])) {
          debugPrint(
            'assistant_messages: dropping row seq=${row['seq']} '
            'with unknown role ${json['role']}',
          );
          continue;
        }
        result.add(
          StoredAssistantMessage(
            seq: row['seq'] as int,
            message: LLMMessage.fromJson(json),
            compacted: row['compacted'] == 1,
            isSummary: row['is_summary'] == 1,
          ),
        );
      } catch (e) {
        debugPrint('assistant_messages: dropping corrupt row seq=${row['seq']}: $e');
      }
    }
    return result;
  }

  /// Highest stored seq + 1 (i.e. the next free sequence number).
  Future<int> nextSeq(String sessionId) async {
    final db = await _getDb();
    final rows = await db.rawQuery(
      'SELECT MAX(seq) AS m FROM assistant_messages WHERE session_id = ?',
      [sessionId],
    );
    final max = rows.first['m'] as int?;
    return (max ?? -1) + 1;
  }

  /// The stored messages that link a model — a reply's "open this model"
  /// button, [LLMMessage.modelDbId] inside the JSON blob — as (row id,
  /// decoded message, linked model id). The LIKE only narrows the scan; the
  /// id is read from the decoded JSON, never matched as text.
  Future<List<(int, Map<String, dynamic>, int)>> _modelLinks(DatabaseExecutor db) async {
    final rows = await db.query(
      'assistant_messages',
      columns: ['id', 'message'],
      where: 'message LIKE ?',
      whereArgs: ['%"modelDbId"%'],
    );
    final links = <(int, Map<String, dynamic>, int)>[];
    for (final row in rows) {
      try {
        final json = (jsonDecode(row['message'] as String) as Map).cast<String, dynamic>();
        final linked = json['modelDbId'];
        if (linked is int) links.add((row['id'] as int, json, linked));
      } catch (_) {
        // A corrupt row links nothing; loadMessages drops it the same way.
      }
    }
    return links;
  }

  /// Moves every stored model link through [idMap] — a channel merge's
  /// merged-away models to the ones they became (standard 04 §4), so a saved
  /// conversation keeps opening the model its reply came from.
  Future<void> remapModelLinks(Map<int, int> idMap) async {
    if (idMap.isEmpty) return;
    final db = await _getDb();
    await db.transaction((txn) async {
      for (final (id, json, linked) in await _modelLinks(txn)) {
        final to = idMap[linked];
        if (to == null) continue;
        json['modelDbId'] = to;
        await txn.update(
          'assistant_messages',
          {'message': jsonEncode(json)},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  /// How many stored messages link one of [ids].
  Future<int> countModelLinks(Iterable<int> ids) async {
    final set = ids.toSet();
    if (set.isEmpty) return 0;
    final db = await _getDb();
    return (await _modelLinks(db)).where((l) => set.contains(l.$3)).length;
  }

  Future<void> renameSession(String id, String title) async {
    final db = await _getDb();
    await db.update('assistant_sessions', {'title': title}, where: 'id = ?', whereArgs: [id]);
  }

  PersistentMediaService? _sessionMedia(Database db) {
    if (_media != null) return _media;
    if (db.path.contains(':memory:') || db.path.contains('mode=memory')) return null;
    return PersistentMediaService(dataDirectory: () async => p.dirname(db.path));
  }

  Future<List<LLMAttachment>> saveGeneratedImages(String id, List<Uint8List> images) async {
    if (images.isEmpty) return const [];
    final db = await _getDb();
    final media = _sessionMedia(db);
    final attachments = <LLMAttachment>[];
    try {
      await db.transaction((txn) async {
        // Serialize publishing files with session deletion. A response that
        // arrives after the delete must not recreate the session directory.
        final session = await txn.query(
          'assistant_sessions',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (session.isEmpty) return;
        for (final bytes in images) {
          final mime = imageMimeFromBytes(bytes);
          final extension = extensionForImageMime(mime);
          if (mime == null || extension == null) continue;
          if (media != null) {
            try {
              final file = await media.saveAssistantImage(id, bytes, extension);
              attachments.add(LLMAttachment.fromFile(file, mime));
              continue;
            } on FileSystemException catch (error) {
              debugPrint('Could not save an assistant image: $error');
            }
          }
          attachments.add(LLMAttachment.fromBytes(bytes, mime));
        }
      });
    } catch (_) {
      await discardGeneratedImages(attachments);
      rethrow;
    }
    return attachments;
  }

  /// Discard only files created for a response that was cancelled before delivery.
  Future<void> discardGeneratedImages(List<LLMAttachment> images) async {
    for (final image in images) {
      final path = image.path;
      if (path == null) continue;
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } on FileSystemException catch (error) {
        debugPrint('Could not discard a cancelled assistant image: $error');
      }
    }
  }

  Future<void> deleteSession(String id) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('assistant_messages', where: 'session_id = ?', whereArgs: [id]);
      await txn.delete('assistant_notes', where: 'session_id = ?', whereArgs: [id]);
      await txn.delete('assistant_sessions', where: 'id = ?', whereArgs: [id]);
      if (_sessionMedia(db) != null) {
        await txn.insert('assistant_media_cleanup', {
          'session_id': id,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
    await _cleanDeletedImages(db, sessionId: id);
  }

  /// The deletion transaction queues cleanup before touching files. A failed
  /// transaction leaves the session and its images intact. A locked file or
  /// an interruption after commit leaves a record for a later attempt.
  Future<void> _cleanDeletedImages(Database db, {String? sessionId}) async {
    final media = _sessionMedia(db);
    if (media == null) return;
    try {
      await db.transaction((txn) async {
        final rows = await txn.rawQuery(
          'SELECT session_id FROM assistant_media_cleanup '
          'WHERE NOT EXISTS (SELECT 1 FROM assistant_sessions WHERE id = session_id) '
          '${sessionId == null ? '' : 'AND session_id = ?'}',
          sessionId == null ? null : [sessionId],
        );
        for (final row in rows) {
          final id = row['session_id'] as String;
          try {
            await media.deleteAssistantImages(id);
          } on FileSystemException catch (error) {
            debugPrint('Could not clean up deleted assistant images: $error');
            continue;
          }
          await txn.delete('assistant_media_cleanup', where: 'session_id = ?', whereArgs: [id]);
        }
      });
    } on DatabaseException catch (error) {
      // The session deletion committed separately. The queue transaction
      // retains its records if this cleanup attempt could not finish.
      debugPrint('Could not finish assistant image cleanup: $error');
    }
  }

  /// Keeps the [keep] most recently updated sessions, deleting the rest.
  Future<void> enforceRetention(int keep) async {
    final db = await _getDb();
    await _cleanDeletedImages(db);
    if (keep <= 0) return;
    final rows = await db.query('assistant_sessions', orderBy: 'updated_at DESC', columns: ['id']);
    for (final row in rows.skip(keep)) {
      await deleteSession(row['id'] as String);
    }
  }
}
