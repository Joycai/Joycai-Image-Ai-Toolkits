import 'dart:convert';
import 'dart:io';

import '../db/database_service.dart';
import '../llm/llm_types.dart';
import 'assistant_context_window.dart';
import 'assistant_messages.dart';
import 'assistant_toolset.dart';
import 'execution/assistant_turn_policy.dart';
import 'knowledge_base_service.dart';
import 'prompt_optimizer_session.dart';
import 'tools/assistant_delegate.dart';

/// Runs one tool call of a batch and returns its result, or null when it
/// staged an ask_user card — that call stays unpaired and the caller ends
/// the turn. A throwing executor becomes an error result. The caller
/// handles cancellation, which is sticky across the batch.
Future<Map<String, dynamic>?> dispatchToolCall(
  LLMToolCall call,
  List<LLMToolCall> batch,
  PromptOptimizerSession session, {
  required DatabaseService db,
  required Set<String> offered,
  required dynamic modelIdentifier,
  required dynamic kbSubAgentModelIdentifier,
  required int? kbSubAgentContextWindow,
  required String? knowledgeRoot,
  required AssistantTurnPolicy policy,
  required List<Map<String, String>> pendingViews,
  required String systemPromptText,
  required int? contextWindow,
  required String? contextId,
  required void Function(String message)? onLog,
  required bool Function()? isCancelled,
  required void Function() onContextExhausted,
}) async {
  if (!offered.contains(call.name)) {
    // Standard 07 §4.6 rule 3: only a tool offered in this request
    // may run. A model can name any tool it has ever seen — a
    // delegate it was never given, a write tool in a read-only
    // session, a tool withdrawn when the window filled — and every
    // executor below would otherwise act on it. The executors keep
    // their own precondition checks as defence in depth.
    onLog?.call('Tool call rejected: "${call.name}" was not offered in this request.');
    return {
      'status': 'error',
      'message':
          'Tool "${call.name}" was not offered in this request, so it '
          'did not run. '
          '${offered.isEmpty ? 'No tools are available right now — answer in plain text.' : 'Available tools: ${offered.join(', ')}.'}',
    };
  } else if (call.name == requestImageGenerationTool.name) {
    return {
      'status': 'ready',
      'message': 'The next request can use image_generation to produce the requested image.',
    };
  } else if (call.name == 'ask_user') {
    if (!SessionActions.canStageAskUser(batch)) {
      return {
        'status': 'error',
        'message':
            'ask_user must be the only tool call in a message, '
            'so this question was NOT shown to the user. The other '
            'calls in this message ran normally — ask again on its own '
            'in your next message.',
      };
    } else {
      final questions = AskUserQuestion.tryParse(call.arguments['questions']);
      if (questions == null) {
        return {
          'status': 'error',
          'message':
              'Invalid questions payload. Pass 1-4 questions, '
              'each with a non-empty header, a non-empty question, and '
              '2-4 options with non-empty labels.',
        };
      } else {
        onLog?.call(
          'Tool call: ask_user (${questions.length} question(s)) '
          '— waiting for the user.',
        );
        session.stageAskUser(call.id, questions);
        return null; // Deliberately NO paired result — the caller skips pairing.
      }
    }
  }

  // A failed executor still owes the provider a result for this call.
  try {
    switch (call.name) {
      case 'delegate':
        // The delegate uses its own model and window as a pair when configured.
        return await executeDelegate(
          call,
          session,
          kbSubAgentModelIdentifier ?? modelIdentifier,
          knowledgeRoot,
          db: db,
          availableKinds: policy.delegateKinds,
          referenceImages: policy.effectiveRefs,
          contextWindow: kbSubAgentModelIdentifier != null
              ? kbSubAgentContextWindow
              : contextWindow,
          contextId: contextId,
          onLog: onLog,
          isCancelled: isCancelled,
        );
      case 'write_knowledge_file':
        return await _executeWriteKnowledge(call, session, knowledgeRoot, onLog);
      case 'read_note':
        return await executeReadNote(
          call,
          session,
          db: db,
          systemPrompt: systemPromptText,
          contextWindow: contextWindow,
          onLog: onLog,
        );
      default:
        return _executeTool(
          call,
          policy.effectiveRefs,
          session,
          pendingViews,
          policy.effectiveForceView,
          knowledgeRoot,
          onLog,
          systemPrompt: systemPromptText,
          contextWindow: contextWindow,
          onContextExhausted: onContextExhausted,
        );
    }
  } catch (e) {
    final message = 'Tool ${call.name} failed: $e';
    onLog?.call(message);
    return {'status': 'error', 'message': message};
  }
}

/// The page of [existing] (at the read tool's constant page size) that holds
/// [heading], when no live read of [relPath] covers it; null when a live read
/// does — a whole-file read (`total_pages: 1`) covers everything, a paged one
/// only its page. Reads of a file that fits in one page are always whole.
int? _sectionOnUnreadPage(
  PromptOptimizerSession session,
  String relPath,
  String existing,
  String heading,
  Set<int> livePages,
) {
  final starts = KnowledgeBaseService.pageBoundaries(existing, KnowledgeBaseService.pageSize);
  if (starts.length <= 1) return null;
  // The heading's offset: the first line that is exactly it.
  var offset = -1;
  var cursor = 0;
  for (final line in existing.split(RegExp(r'\r?\n'))) {
    if (line.trim() == heading) {
      offset = cursor;
      break;
    }
    cursor += line.length + 1;
  }
  if (offset < 0) return null; // Not found: the splice reports that itself.
  var page = 1;
  while (page < starts.length && starts[page] <= offset) {
    page++;
  }
  if (_liveWholeReads(session, relPath)) return null;
  return livePages.contains(page) ? null : page;
}

/// Whether any live read of [relPath] returned the whole file.
bool _liveWholeReads(PromptOptimizerSession session, String relPath) {
  final history = session.history;
  final boundary = recentBoundary(history);
  final staleAt = staleFrom(session, relPath);
  final from = boundary > staleAt ? boundary : staleAt;
  for (int i = from; i < history.length; i++) {
    final m = history[i];
    if (m.role != LLMRole.tool || m.toolName != 'read_knowledge_file') continue;
    final Object? decoded;
    try {
      decoded = jsonDecode(m.content);
    } catch (_) {
      continue;
    }
    if (decoded is! Map || decoded['path'] != relPath || decoded['content'] == null) continue;
    if (decoded['total_pages'] == 1) return true;
  }
  return false;
}

/// The `write_knowledge_file` tool.
///
/// Out here rather than in [_executeTool]'s switch because it can now
/// await: with per-edit confirmation off it writes the staged edit
/// straight through. Same placement as `delegate` and `read_note`, and
/// the same pairing contract — every path returns a result.
Future<Map<String, dynamic>> _executeWriteKnowledge(
  LLMToolCall call,
  PromptOptimizerSession session,
  String? knowledgeRoot,
  void Function(String message)? onLog,
) async {
  if (knowledgeRoot == null) return knowledgeUnavailable();
  // The tool is only registered when both halves of `canWriteKnowledge`
  // hold, but a model can hallucinate a tool name it was never offered —
  // the session, not the tool list, is what decides whether edits may be
  // proposed at all. The two halves are refused separately because they are
  // different situations: one is the wrong mode, the other is the user
  // having said no, and telling the model "wrong mode" when it is in the
  // right one invites it to keep trying.
  if (!session.writePolicy.allowWrites) {
    return {
      'status': 'error',
      'message':
          'The user has turned off knowledge-base writing for this '
          'session. Do not retry — say what you would have changed instead.',
    };
  }
  if (!session.canWriteKnowledge) {
    return {
      'status': 'error',
      'message':
          'This session is read-only. Knowledge files can only be '
          'edited in the knowledge-base maintenance mode.',
    };
  }
  final writePath = call.arguments['path']?.toString() ?? '';
  final writeContent = call.arguments['content']?.toString() ?? '';
  final section = call.arguments['section']?.toString().trim();
  // A section named with no mode means the section mode: the alternative —
  // silently staging a 30-byte fragment as the whole file — is the very
  // failure the modes exist to end, and the default is the one destructive
  // choice.
  final mode =
      call.arguments['mode']?.toString() ??
      (section != null && section.isNotEmpty ? 'replace_section' : 'replace_file');
  onLog?.call(
    'Tool call: write_knowledge_file $writePath '
    '(${writeContent.length} chars, $mode${section == null || section.isEmpty ? '' : ' "$section"'})',
  );
  if (writePath.trim().isEmpty) {
    return {'status': 'error', 'message': 'The path argument must not be empty.'};
  }
  // Whitespace counts as empty: in a section mode it would wipe the section
  // (a body of one blank line), in the file mode the file.
  if (writeContent.trim().isEmpty) {
    return {
      'status': 'error',
      'message':
          'The content argument must not be empty. Pass the complete '
          '${mode == 'replace_file' ? 'file' : 'section'} content.',
    };
  }
  if (mode != 'replace_file' && mode != 'replace_section' && mode != 'append') {
    return {
      'status': 'error',
      'message': 'Unknown mode "$mode". Use replace_file, replace_section or append.',
    };
  }
  if (mode == 'replace_section' && (section == null || section.isEmpty)) {
    return {
      'status': 'error',
      'message':
          'replace_section needs a section: the heading line exactly as '
          'the file spells it (for example "## Lighting").',
    };
  }
  try {
    final kb = KnowledgeBaseService();
    final existing = kb.readFullFile(knowledgeRoot, writePath);
    if (mode != 'replace_file' && existing == null) {
      return {
        'status': 'error',
        'message':
            '$writePath does not exist, so there is no section to '
            '$mode into. Create it with the whole-file mode.',
      };
    }
    // Read-before-write rail, enforced here rather than left to the
    // system prompt: overwriting a file the model has not read is the
    // cheapest way for it to silently destroy the user's rules. Keyed on
    // a *live* read, so a read that has since been elided or compacted
    // away no longer licenses a write — the model must fetch the file
    // again and diff against what it can actually see.
    final livePages = existing == null ? const <int>{} : liveReadPages(session, writePath);
    if (existing != null && livePages.isEmpty) {
      return {
        'status': 'error',
        'message':
            'Read $writePath with read_knowledge_file first — you '
            'must not overwrite a file you have not read.',
      };
    }
    // A section mode chains on an edit of the same file the user has not
    // decided on yet: the second card's diff is against the first card's
    // result, so applying them in order applies both, and applying the
    // second alone conflicts audibly instead of silently dropping the first.
    // The whole-file mode replaces whatever is pending, as it always did.
    final pendingBase = mode == 'replace_file' ? null : session.pendingKbEditContent(writePath);
    final base = pendingBase ?? existing;
    // The targeted modes send one section over the wire; what is staged is
    // still the whole file, spliced here, so the diff card, the suspicious-
    // shrink check and the apply path see exactly what they always did.
    final String newContent;
    if (mode == 'replace_file') {
      newContent = writeContent;
    } else {
      final sectionOrNull = section == null || section.isEmpty ? null : section;
      // The page holding the heading must be one the model has read: with
      // a paged file the rail above only proves *some* page is live, and a
      // section on an unread page would be rewritten from a guess. A read
      // that came back whole covers every heading.
      if (sectionOrNull != null && pendingBase == null) {
        final unread = _sectionOnUnreadPage(
          session,
          writePath,
          existing!,
          sectionOrNull,
          livePages,
        );
        if (unread != null) {
          return {
            'status': 'error',
            'message':
                'The section "$sectionOrNull" of $writePath is on page '
                '$unread, which you have not read — read that page first.',
          };
        }
      }
      newContent = KnowledgeBaseService.spliceSection(
        base!,
        sectionOrNull,
        writeContent,
        append: mode == 'append',
      );
    }
    final editId = session.stageKbEdit(
      relPath: writePath,
      newContent: newContent,
      oldContent: base,
      knowledgeRoot: knowledgeRoot,
      note: call.arguments['note']?.toString(),
      scope: switch (mode) {
        'replace_section' => KbEditScope.replaceSection,
        'append' => KbEditScope.append,
        _ => KbEditScope.file,
      },
      section: mode == 'replace_file' || section == null || section.isEmpty ? null : section,
    );
    // Staged either way, then applied here when the user has turned per-edit
    // confirmation off. Going through the same card rather than writing
    // behind its back is what keeps the transcript a truthful record: the
    // edit is still reviewable after the fact, still shows its diff, and
    // still says what happened to it.
    if (!session.writePolicy.confirmEachWrite) {
      // The tool result below (or the error the outer catch returns) already
      // tells the model what happened — no outcomes record for this one.
      session.markEditReported(editId);
      await SessionActions.applyStagedKbEdit(session: session, editId: editId);
      return {
        'status': 'ok',
        'message':
            'Wrote $writePath. Per-edit confirmation is off for this '
            'session, so the change is already on disk.',
      };
    }
    return {
      'status': 'ok',
      'message':
          'Edit to $writePath staged for user approval. It is NOT '
          'written yet — do not assume it was applied, and do not re-read '
          'the file expecting your new content.',
    };
  } on KbPathException catch (e) {
    return {'status': 'error', 'message': e.message};
  } catch (e) {
    return {'status': 'error', 'message': 'Failed to stage edit for $writePath: $e'};
  }
}

Map<String, dynamic> _executeTool(
  LLMToolCall call,
  List<Map<String, String>> referenceImages,
  PromptOptimizerSession session,
  List<Map<String, String>> pendingViews,
  bool forceViewAllImages,
  String? knowledgeRoot,
  void Function(String message)? onLog, {
  required String systemPrompt,
  required int? contextWindow,
  required void Function() onContextExhausted,
}) {
  switch (call.name) {
    case 'list_knowledge_files':
      if (knowledgeRoot == null) return knowledgeUnavailable();
      final dir = call.arguments['dir']?.toString();
      onLog?.call('Tool call: list_knowledge_files (${dir ?? '.'})');
      session.addEntry(
        OptimizerChatEntry(
          kind: OptimizerEntryKind.tool,
          text: dir ?? '',
          toolName: 'list_knowledge_files',
        ),
      );
      try {
        final files = KnowledgeBaseService().listFiles(knowledgeRoot, dir: dir);
        return {
          'files': [for (final f in files) f.toJson()],
        };
      } on KbPathException catch (e) {
        return {'status': 'error', 'message': e.message};
      } catch (e) {
        // listSync/lengthSync throw FileSystemException when the folder
        // vanishes mid-session; surface it as a tool error instead of
        // letting it escape and unpair the tool-call batch.
        return {'status': 'error', 'message': 'Failed to list knowledge files: $e'};
      }

    case 'read_knowledge_file':
      if (knowledgeRoot == null) return knowledgeUnavailable();
      final relPath = call.arguments['path']?.toString() ?? '';
      final rawPage = call.arguments['page'];
      final page = rawPage is int ? rawPage : int.tryParse(rawPage?.toString() ?? '') ?? 1;
      onLog?.call('Tool call: read_knowledge_file $relPath (page $page)');
      if (liveReadPages(session, relPath).contains(page)) {
        return {
          'status': 'ok',
          // Named even though the content is not repeated, so the UI can
          // still credit the file as something this answer rests on. A
          // cache hit means the model is *using* it, not ignoring it, and a
          // citation list that dropped it would shrink as a conversation
          // went on. `liveReadPages` is unaffected: it requires a non-null
          // `content` (see the invariant it documents), which this lacks.
          'path': relPath,
          'note': 'This page is already in the conversation — refer to the earlier result instead of re-reading it.',
        };
      }
      final cap = readCapNow(
        session,
        systemPrompt,
        contextWindow,
        keepCurrentTurnImages: forceViewAllImages,
      );
      if (cap < minReadChars) {
        // Returning a sliver instead would be worse than refusing: the model
        // would keep asking for more, and every retry is another full-window
        // request. Nothing reclaims context mid-turn, so say so and take the
        // tool away rather than let the loop grind through its remaining
        // iterations.
        onContextExhausted();
        onLog?.call(
          'Context exhausted (~$cap chars free) — knowledge reading '
          'disabled for the rest of this turn.',
        );
        return {
          'status': 'error',
          'message':
              'Not enough context left to read more of the knowledge '
              'base. Work with what you have already read, or tell the user '
              'to start a new conversation for a fresh context.',
        };
      }
      try {
        final result = KnowledgeBaseService().readFile(
          knowledgeRoot,
          relPath,
          page: page,
          maxChars: cap,
        );
        session.addEntry(
          OptimizerChatEntry(
            kind: OptimizerEntryKind.tool,
            text: result.totalPages > 1
                ? '$relPath (${result.page}/${result.totalPages})'
                : relPath,
            toolName: 'read_knowledge_file',
          ),
        );
        return {
          'path': relPath,
          'page': result.page,
          'total_pages': result.totalPages,
          'content': result.content,
          if (result.totalPages > result.page)
            'note': 'File continues — request the next page only if this part is not enough.',
        };
      } on KbPathException catch (e) {
        return {'status': 'error', 'message': e.message};
      } catch (e) {
        return {'status': 'error', 'message': 'Failed to read $relPath: $e'};
      }
    case 'list_reference_images':
      onLog?.call('Tool call: list_reference_images (${referenceImages.length} images)');
      session.addEntry(
        OptimizerChatEntry(
          kind: OptimizerEntryKind.tool,
          text: '',
          toolName: 'list_reference_images',
        ),
      );
      if (referenceImages.isEmpty) {
        return {'images': [], 'note': 'The user attached no reference images.'};
      }
      // Result images (fed back from generation) are the same list entries
      // as references — the distinction is derived from the feedback
      // messages in history, so it needs no extra plumbing or persistence.
      final resultInfo = AssistantMessages.resultImageInfoByName(session.history);
      return {
        'images': [
          for (int i = 0; i < referenceImages.length; i++)
            () {
              final name = referenceImages[i]['name'];
              final info = resultInfo[name];
              return {
                'id': i + 1,
                'name': name,
                'size_kb': _fileSizeKb(referenceImages[i]['path']),
                'kind': info == null ? 'reference' : 'result',
                if (info?.promptVersion != null) 'prompt_version': info!.promptVersion,
                if (info != null && info.feedback.isNotEmpty)
                  'user_feedback': info.feedback.length > 300
                      ? '${info.feedback.substring(0, 300)}…'
                      : info.feedback,
              };
            }(),
        ],
      };

    case 'view_image':
      // Accept both a JSON number and a numeric string — smaller models
      // often quote integer arguments.
      final rawId = call.arguments['id'];
      final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (id == null || id < 1 || id > referenceImages.length) {
        onLog?.call('Tool call rejected: unknown image id "$rawId"');
        return {
          'status': 'error',
          'message':
              'Unknown id. Use an id exactly as returned by '
              'list_reference_images (1..${referenceImages.length}).',
        };
      }
      final image = referenceImages[id - 1];
      final path = image['path']!;
      onLog?.call('Tool call: view_image #$id (${image['name']})');
      final alreadyAttached = pendingViews.any((v) => v['path'] == path);
      // Derived, not tracked: only refuse when the earlier attachment is
      // still inside the recent window and therefore actually part of the
      // next request. Once trimForSend has elided it (or compaction folded
      // it), the model may legitimately ask to see the image again.
      if (liveViewedPaths(session, keepCurrentTurnImages: forceViewAllImages).contains(path) ||
          alreadyAttached) {
        return {
          'status': 'ok',
          'note':
              'Image #$id was already attached earlier in this '
              'conversation — refer to that attachment.',
        };
      }
      if (!File(path).existsSync()) {
        return {'status': 'error', 'message': 'Image #$id no longer exists on disk.'};
      }
      pendingViews.add({'id': '$id', 'name': image['name'] ?? '', 'path': path});
      session.markViewed(path);
      session.addEntry(
        OptimizerChatEntry(
          kind: OptimizerEntryKind.tool,
          text: image['name'] ?? '',
          toolName: 'view_image',
        ),
      );
      final unviewed = [
        for (int i = 0; i < referenceImages.length; i++)
          if (!session.viewedImagePaths.contains(referenceImages[i]['path'])) i + 1,
      ];
      return {
        'status': 'ok',
        'note': 'Image #$id is attached in the next message.',
        if (forceViewAllImages && unviewed.isNotEmpty)
          'reminder':
              'Still unviewed image ids: ${unviewed.join(', ')}. '
              'View them all before calling submit_prompt.',
      };

    case 'submit_prompt':
      final prompt = call.arguments['prompt']?.toString() ?? '';
      if (prompt.trim().isEmpty) {
        return {'status': 'error', 'message': 'The prompt argument must not be empty.'};
      }
      onLog?.call(
        'Tool call: submit_prompt (v${session.promptVersions + 1}, ${prompt.length} chars)',
      );
      session.stagePrompt(prompt, call.arguments['note']?.toString());
      return {
        'status': 'ok',
        'message': 'Prompt v${session.promptVersions} staged and shown to the user.',
      };

    default:
      return {
        'status': 'error',
        'message':
            'Unknown tool "${call.name}". Available tools: '
            'list_reference_images, view_image, submit_prompt, ask_user'
            '${knowledgeRoot != null ? ', list_knowledge_files, read_knowledge_file' : ''}'
            '${session.canWriteKnowledge ? ', write_knowledge_file' : ''}.',
      };
  }
}

int _fileSizeKb(String? path) {
  if (path == null) return 0;
  try {
    return (File(path).lengthSync() / 1024).round();
  } catch (_) {
    return 0;
  }
}
