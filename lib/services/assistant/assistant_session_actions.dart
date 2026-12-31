part of 'prompt_optimizer_session.dart';

abstract final class SessionActions {
  /// Writes a staged edit to disk after the user approved it, and flips the
  /// transcript card to its terminal state. This is the only path that mutates
  /// the knowledge base — the agent never writes directly.
  ///
  /// Throws [KbEditConflictException] — card marked failed, nothing written —
  /// when the file on disk no longer matches the content the edit was proposed
  /// against.
  static Future<void> applyStagedKbEdit({
    required PromptOptimizerSession session,
    required String editId,
  }) async {
    final entry = session._findKbEdit(editId);
    if (entry == null || entry.editState != KbEditState.pending) return;
    final relPath = entry.targetPath!;
    try {
      final kb = KnowledgeBaseService();
      // The root the edit was staged against, not whatever Settings says now:
      // a card can wait a long time, and the folder can be switched meanwhile.
      final root = entry.knowledgeRoot ?? await kb.getRoot();
      if (root == null) throw KbPathException('The knowledge base folder is not configured.');
      // Re-verify against disk (standard 08 §3.6). The card previews a diff
      // from oldContent; if the file no longer holds that — a hand edit while
      // the card waited, or another card for the same file applied first —
      // writing would silently discard changes nobody reviewed. A create
      // (oldContent == null) conflicts with a file that appeared meanwhile.
      if (kb.readFullFile(root, relPath) != entry.oldContent) {
        throw KbEditConflictException(relPath);
      }
      // Before the write, not after: the point of the copy is the content that
      // is about to stop existing (standard 08 §3.2 — a failed backup fails the
      // write). Forced when the write skips confirmation: nobody read it before
      // it landed. Only a file's first write of the session is backed up, so
      // the .bak holds the user's own version rather than being rewritten to
      // the agent's previous draft on every edit. A create has nothing to copy.
      final policy = session.writePolicy;
      final backupKey = '$root|$relPath';
      if ((policy.backupBeforeOverwrite || !policy.confirmEachWrite) &&
          entry.oldContent != null &&
          !session._backedUpPaths.contains(backupKey)) {
        await kb.backupFile(root, relPath);
        session._backedUpPaths.add(backupKey);
      }
      await kb.writeFile(root, relPath, entry.newContent!);
      // The file changed, so every read of it recorded so far describes content
      // that no longer exists — and page boundaries move on a rewrite, so
      // invalidating single pages would be meaningless. Marking the point in
      // history rather than dropping a flag keeps the re-read that follows
      // able to satisfy the read-before-write rail again.
      session.knowledgeStaleAt[relPath] = session.history.isEmpty ? null : session.history.last;
      session._resolveKbEdit(editId, KbEditState.applied);
    } catch (e) {
      session._resolveKbEdit(editId, KbEditState.failed, error: '$e');
      rethrow;
    }
  }

  /// Discards a staged edit. The read cache is deliberately left alone — the
  /// file on disk never changed.
  static void rejectStagedKbEdit({
    required PromptOptimizerSession session,
    required String editId,
  }) {
    final entry = session._findKbEdit(editId);
    if (entry == null || entry.editState != KbEditState.pending) return;
    session._resolveKbEdit(editId, KbEditState.rejected);
  }

  /// Whether an `ask_user` call may be staged — left deliberately unpaired so
  /// the turn can suspend on it (invariant 8).
  ///
  /// Only when it is the message's **only** tool call. Suspending is safe
  /// precisely because the dangling call is then the last thing in the
  /// history: the result appended when the user answers lands immediately
  /// after the assistant message that made it. Batched with anything else that
  /// runs, that stops being true — `view_image` appends the image as a *user*
  /// message once the batch finishes, so the answer would arrive behind it and
  /// the history would read `assistant(tool_calls) → tool → user → tool`.
  /// Providers reject that ("an assistant message with 'tool_calls' must be
  /// followed by tool messages responding to each tool_call_id",
  /// docs/api/tools.md §3), and because history is cumulative the request
  /// never becomes valid again — the session is dead, not just the turn.
  ///
  /// The turn loop selects one valid question before dispatch and defers all
  /// sibling calls without running them. It passes only that question here;
  /// this guard prevents any other caller from suspending an executed batch.
  static bool canStageAskUser(List<LLMToolCall> batch) => batch.length == 1;

  /// Content of the stub result [repairToolCallPairing] gives a call whose
  /// real result is missing.
  static const String notRunStubMessage =
      '[not run] No result was recorded for this tool call — treat it as not executed.';

  /// Makes [history] pairable again (standard 07 §3.2, 10 §4.3).
  ///
  /// Returns a new list; retained messages are the same objects. Rules:
  ///  * a call with no result in the contiguous tool run after its assistant
  ///    message gets a `[not run]` stub at the end of that run, so the batch
  ///    stays one block;
  ///  * a tool message outside such a run, answering no call of its batch, or
  ///    answering one twice, is dropped;
  ///  * calls with an empty id cannot be answered and are stripped; an
  ///    assistant message left with neither text nor calls is dropped.
  ///
  /// The one call left dangling on purpose is a valid `ask_user` at the very
  /// end of the history — the suspended question of invariant 8, which
  /// [pendingAskUser] derives and the next turn pairs.
  static List<LLMMessage> repairToolCallPairing(List<LLMMessage> history) => [
    for (final e in _repairPairingWithOrigins(history)) e.message,
  ];

  /// Pairs the pending ask_user call with the user's structured answers and
  /// flips the card. Does NOT run the model — the caller re-enqueues a
  /// promptRefine task. No-ops when [callId] is not the pending call (same
  /// idempotence contract as [rejectStagedKbEdit]).
  static void answerAskUser({
    required PromptOptimizerSession session,
    required String callId,
    required List<AskUserAnswer> answers,
  }) {
    if (session.pendingAskUser?.callId != callId) return;
    final payload = [for (final a in answers) a.toJson()];
    _pairDanglingAskUser(
      session,
      callId,
      {'status': 'ok', 'answers': payload},
      // Only reachable for a pre-rail history (see _pairDanglingAskUser): the
      // choices still have to reach the model, just in the user role.
      fallback: 'Answers to the questions you asked: ${jsonEncode(payload)}',
    );
    session._resolveAskUser(callId, AskUserState.answered, answers: answers);
  }

  /// Pairs the pending ask_user call with a "user answered in free text"
  /// note. Called by the send path before appending the user turn, so typing
  /// into the normal input box always works as an escape hatch while a
  /// question is pending.
  static void resolvePendingAskUserAsFreeText({
    required PromptOptimizerSession session,
    required String callId,
  }) {
    if (session.pendingAskUser?.callId != callId) return;
    // No fallback message: the user's free text is appended as its own user
    // turn by the caller, right after this.
    _pairDanglingAskUser(session, callId, {
      'status': 'ok',
      'note':
          'The user replied in free text instead of choosing options — '
          'see the user message that follows.',
    });
    session._resolveAskUser(callId, AskUserState.dismissed);
  }
}
