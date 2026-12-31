import 'dart:io';

import '../../db/database_service.dart';
import '../../db/repositories/assistant_note_repository.dart';
import '../../llm/context_budget.dart';
import '../../llm/llm_types.dart';
import '../assistant_context_window.dart';
import '../assistant_messages.dart';
import '../assistant_system_prompts.dart';
import '../assistant_toolset.dart';
import '../knowledge_base_service.dart';
import '../prompt_optimizer_session.dart';
import '../sub_agent_runner.dart';

/// The sub-agent's task message. Two shapes, not one template with an
/// empty slot: a brief without paths must not contain a "start from"
/// section at all — a heading over nothing reads as an instruction to go
/// find those (nonexistent) sources.
String buildDelegateTask(String task, List<String> paths) {
  if (paths.isEmpty) return task;
  return '$task\n\nStart from these knowledge-base files:\n'
      '${paths.map((p) => '- $p').join('\n')}';
}

/// Digest cap for what a delegate run reports back into the main context —
/// enough to judge the findings, deliberately not enough to substitute for
/// reading the note (the playbook's 800-char rule: a digest that could
/// stand in for the note would just move the flooding one level up).
const int _delegateSummaryChars = 800;

/// Runs one `delegate` call: validates with zero side effects, then runs a
/// [SubAgentRunner] over the knowledge base and returns a digest result.
///
/// [modelIdentifier] and [contextWindow] describe the model the sub-agent
/// actually runs on — the session's own by default, or the dedicated
/// binding from Settings when one is configured (resolved by the task
/// executor; a broken binding disables delegation there rather than
/// silently falling back here).
Future<Map<String, dynamic>> executeDelegate(
  LLMToolCall call,
  PromptOptimizerSession session,
  dynamic modelIdentifier,
  String? knowledgeRoot, {
  required DatabaseService db,
  required Set<String> availableKinds,
  required List<Map<String, String>> referenceImages,
  int? contextWindow,
  String? contextId,
  void Function(String message)? onLog,
  bool Function()? isCancelled,
}) async {
  // Precondition checks first, with zero side effects: a refused delegate
  // must not have sent a request or produced a transcript entry. The model
  // can hallucinate a kind it was never offered; what decides is each
  // kind's precondition, not the schema it happened to see (same rule as
  // write_knowledge_file).
  final kind = call.arguments['kind']?.toString() ?? '';
  if (!availableKinds.contains(kind)) {
    return {
      'status': 'error',
      'message':
          'Delegate kind "$kind" is not available here'
          '${availableKinds.isEmpty ? '' : ' (available: ${availableKinds.join(', ')})'}. '
          '"knowledge" needs a knowledge-base session; "draft" needs '
          'reference images and an image-capable sub-agent model.',
    };
  }
  final task = call.arguments['task']?.toString().trim() ?? '';
  if (task.isEmpty) {
    return {
      'status': 'error',
      'message':
          'The task argument must not be empty. Write a '
          'self-contained brief — the sub-agent sees nothing of this '
          'conversation.',
    };
  }

  if (kind == 'draft') {
    return _runDraftDelegate(
      call,
      session,
      modelIdentifier,
      task,
      referenceImages,
      db: db,
      contextId: contextId,
      onLog: onLog,
      isCancelled: isCancelled,
    );
  }

  // kind == 'knowledge'
  if (knowledgeRoot == null) return knowledgeUnavailable();
  final rawPaths = call.arguments['paths'];
  final paths = [
    if (rawPaths is List)
      for (final p in rawPaths)
        if (p.toString().trim().isNotEmpty) p.toString().trim(),
  ];

  onLog?.call('Tool call: delegate (knowledge) — ${_clipPreview(task)}');
  session.addEntry(
    OptimizerChatEntry(
      kind: OptimizerEntryKind.tool,
      text: _clipPreview(task),
      toolName: 'delegate',
    ),
  );

  final result = await SubAgentRunner.run(
    modelIdentifier: modelIdentifier,
    systemPrompt: kbSubAgentSystemPrompt,
    task: buildDelegateTask(task, paths),
    tools: knowledgeTools,
    executeTool: (c, occupied) =>
        _executeSubAgentKbTool(c, knowledgeRoot, contextWindow, occupied, onLog),
    isCancelled: isCancelled,
    onLog: (m) => onLog?.call('[KB sub-agent] $m'),
    contextId: contextId,
    usageTag: 'subagent:knowledge',
    database: db,
    // The same tally the main loop budgets with — tool-call arguments
    // included — so the sub-agent's read cap is not over-granted.
    measureOccupancy: (messages) => AssistantContext.occupiedChars('', messages),
  );
  return _finishDelegateRun(session, db, task, result, onLog);
}

String _clipPreview(String task) => task.length > 120 ? '${task.substring(0, 120)}…' : task;

/// One `draft` run: a single-shot sub-agent over exactly one reference
/// image. No tools and one turn — the whole point is that the image and
/// its description live in the sub-agent's context, not the main one.
Future<Map<String, dynamic>> _runDraftDelegate(
  LLMToolCall call,
  PromptOptimizerSession session,
  dynamic modelIdentifier,
  String task,
  List<Map<String, String>> referenceImages, {
  required DatabaseService db,
  String? contextId,
  void Function(String message)? onLog,
  bool Function()? isCancelled,
}) async {
  final rawImageId = call.arguments['image_id'];
  final imageId = rawImageId is int ? rawImageId : int.tryParse(rawImageId?.toString() ?? '');
  if (imageId == null || imageId < 1 || imageId > referenceImages.length) {
    return {
      'status': 'error',
      'message':
          'Pass image_id between 1 and ${referenceImages.length} — '
          'the ids list_reference_images shows. One image per draft run.',
    };
  }
  final ref = referenceImages[imageId - 1];
  final path = ref['path'];
  if (path == null || !File(path).existsSync()) {
    return {
      'status': 'error',
      'message': 'Reference image #$imageId is no longer available on disk.',
    };
  }

  onLog?.call('Tool call: delegate (draft, image #$imageId) — ${_clipPreview(task)}');
  session.addEntry(
    OptimizerChatEntry(
      kind: OptimizerEntryKind.tool,
      text: '[draft #$imageId] ${_clipPreview(task)}',
      toolName: 'delegate',
    ),
  );

  final result = await SubAgentRunner.run(
    modelIdentifier: modelIdentifier,
    systemPrompt: draftSubAgentSystemPrompt,
    task: task,
    attachments: [viewAttachment(path)],
    tools: const [],
    executeTool: (_, _) => const {
      'status': 'error',
      'message': 'A draft run has no tools — answer in plain text.',
    },
    maxTurns: 1,
    isCancelled: isCancelled,
    onLog: (m) => onLog?.call('[draft sub-agent] $m'),
    contextId: contextId,
    usageTag: 'subagent:draft',
    database: db,
  );
  return _finishDelegateRun(session, db, task, result, onLog);
}

/// Shared tail of every delegate run: cancellation, the empty-output rule
/// (no note, no digest — an empty note would just relocate the nothing),
/// then note storage + digest.
Future<Map<String, dynamic>> _finishDelegateRun(
  PromptOptimizerSession session,
  DatabaseService db,
  String task,
  SubAgentResult result,
  void Function(String message)? onLog,
) async {
  if (result.cancelled) {
    return {
      'status': 'cancelled',
      'message':
          'The user cancelled the task while the sub-agent was '
          'running.',
    };
  }
  final output = result.output.trim();
  if (output.isEmpty) {
    return {
      'status': 'error',
      'message':
          'The sub-agent returned nothing. Try a narrower or more '
          'specific task, or do the work yourself with your own tools.',
    };
  }
  onLog?.call(
    'Sub-agent finished in ${result.turnsUsed} turn(s), '
    '${output.length} chars of findings.',
  );

  // Full findings go to the session's note store; the main context gets a
  // digest and the note id. Best-effort: a storage failure downgrades to
  // digest-only rather than failing a research run that already succeeded.
  AssistantNote? note;
  try {
    note = await AssistantNoteRepository(db: db).insert(
      sessionId: session.id,
      title: task.length > 80 ? task.substring(0, 80) : task,
      content: output,
    );
  } catch (e) {
    onLog?.call('Note storage failed (returning digest only): $e');
  }

  final truncated = output.length > _delegateSummaryChars;
  return {
    'status': 'ok',
    if (note != null) 'note_id': note.id,
    'summary': truncated ? '${output.substring(0, _delegateSummaryChars)}…' : output,
    if (note != null && truncated)
      'hint':
          'Full findings (${output.length} chars) are saved as note '
          '${note.id} — call read_note with that note_id when you need the '
          'detail.',
  };
}

/// Runs one `read_note` call: pages a stored sub-agent note back into the
/// conversation. Session-scoped (a foreign note id reads as not-found) and
/// behind the same read-cap gate as knowledge reads — its results are
/// elided by [elide] later, exactly like a knowledge read, and can simply
/// be re-read then (notes have no staleness: nothing rewrites them).
Future<Map<String, dynamic>> executeReadNote(
  LLMToolCall call,
  PromptOptimizerSession session, {
  required DatabaseService db,
  required String systemPrompt,
  required int? contextWindow,
  void Function(String message)? onLog,
}) async {
  final rawId = call.arguments['note_id'];
  final noteId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
  if (noteId == null) {
    return {
      'status': 'error',
      'message': 'Pass note_id — the integer id a delegate result returned.',
    };
  }
  final rawPage = call.arguments['page'];
  final page = rawPage is int ? rawPage : int.tryParse(rawPage?.toString() ?? '') ?? 1;
  onLog?.call('Tool call: read_note #$noteId (page $page)');

  final cap = readCapNow(session, systemPrompt, contextWindow);
  if (cap < minReadChars) {
    return {
      'status': 'error',
      'message':
          'Not enough context left to read the note — work with the '
          'summary you already have.',
    };
  }

  final note = await AssistantNoteRepository(db: db).get(noteId, sessionId: session.id);
  if (note == null) {
    return {
      'status': 'error',
      'message':
          'No note $noteId in this conversation. Use the note_id a '
          'delegate result returned.',
    };
  }
  session.addEntry(
    OptimizerChatEntry(
      kind: OptimizerEntryKind.tool,
      text: '#$noteId ${note.title}',
      toolName: 'read_note',
    ),
  );

  // Paged like knowledge reads: a fixed page size keeps page numbers
  // stable across reads; only a window tighter than one page shrinks it.
  final pageSize = cap < KnowledgeBaseService.pageSize ? cap : KnowledgeBaseService.pageSize;
  final content = note.content;
  final bounds = KnowledgeBaseService.pageBoundaries(content, pageSize);
  final total = bounds.length;
  final idx = page < 1 ? 1 : (page > total ? total : page);
  final start = bounds[idx - 1];
  final end = idx < total ? bounds[idx] : content.length;
  return {
    'note_id': noteId,
    'page': idx,
    'total_pages': total,
    'content': content.substring(start, end),
    if (total > idx)
      'note':
          'Note continues — request the next page only if this part '
          'is not enough.',
  };
}

/// The sub-agent's view of the knowledge tools: same wire definitions
/// ([knowledgeTools]), lean execution — no session, no transcript entries,
/// no live-read cache (its context is fresh). Reads are budgeted against
/// the **sub-agent's own** model window ([contextWindow], tri-state) and
/// its run's occupancy — the whole point of delegation is that this budget
/// is independent of how full the main conversation is.
Map<String, dynamic> _executeSubAgentKbTool(
  LLMToolCall call,
  String knowledgeRoot,
  int? contextWindow,
  int occupiedChars,
  void Function(String message)? onLog,
) {
  switch (call.name) {
    case 'list_knowledge_files':
      final dir = call.arguments['dir']?.toString();
      onLog?.call('[KB sub-agent] list_knowledge_files (${dir ?? '.'})');
      try {
        final files = KnowledgeBaseService().listFiles(knowledgeRoot, dir: dir);
        return {
          'files': [for (final f in files) f.toJson()],
        };
      } on KbPathException catch (e) {
        return {'status': 'error', 'message': e.message};
      } catch (e) {
        return {'status': 'error', 'message': 'Failed to list knowledge files: $e'};
      }
    case 'read_knowledge_file':
      final relPath = call.arguments['path']?.toString() ?? '';
      final rawPage = call.arguments['page'];
      final page = rawPage is int ? rawPage : int.tryParse(rawPage?.toString() ?? '') ?? 1;
      onLog?.call('[KB sub-agent] read_knowledge_file $relPath (page $page)');
      final cap = ContextBudget.readCapChars(contextWindow, occupiedChars);
      if (cap < minReadChars) {
        return {
          'status': 'error',
          'message':
              'Not enough context left in this research run to read '
              'more. Write your findings now from what you have already '
              'read.',
        };
      }
      try {
        final result = KnowledgeBaseService().readFile(
          knowledgeRoot,
          relPath,
          page: page,
          maxChars: cap,
        );
        return {
          'path': relPath,
          'page': result.page,
          'total_pages': result.totalPages,
          'content': result.content,
          if (result.totalPages > result.page)
            'note':
                'File continues — request the next page only if this '
                'part is not enough.',
        };
      } on KbPathException catch (e) {
        return {'status': 'error', 'message': e.message};
      } catch (e) {
        return {'status': 'error', 'message': 'Failed to read $relPath: $e'};
      }
    default:
      return {
        'status': 'error',
        'message':
            'Unknown tool "${call.name}". Available tools: '
            'list_knowledge_files, read_knowledge_file.',
      };
  }
}
