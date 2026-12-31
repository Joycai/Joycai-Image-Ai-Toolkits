import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../models/result_feedback.dart';
import '../llm/llm_types.dart';

/// Classify history for display and context only. Untagged rows retain their
/// original cards. For write access, check [LLMMessage.userOrigin] directly:
/// a legacy distill marker cannot prove the user requested an edit.
extension AssistantMessageOrigin on LLMMessage {
  UserMessageOrigin get assistantOrigin {
    if (userOrigin case final origin?) return origin;
    if (content.startsWith(AssistantMessages.viewResultMarker)) {
      return UserMessageOrigin.viewResult;
    }
    if (content.startsWith(AssistantMessages.summaryMarker)) return UserMessageOrigin.summary;
    if (content.startsWith(AssistantMessages.kbEditOutcomesMarker)) {
      return UserMessageOrigin.kbEditOutcomes;
    }
    if (content.startsWith(AssistantMessages.resultFeedbackMarker)) {
      return UserMessageOrigin.resultFeedback;
    }
    if (content.startsWith(AssistantMessages.kbDistillMarker)) {
      return UserMessageOrigin.kbDistill;
    }
    return UserMessageOrigin.typed;
  }
}

abstract final class AssistantMessages {
  /// Marker prefixes used to recognize synthetic messages in the history.
  static const String viewResultMarker = '[view_image result]';
  static const String summaryMarker = '[Conversation summary]';

  /// Heads the latest submitted prompt inside a compaction summary message.
  /// The app appends it there itself: the summarizer used to be asked to
  /// reproduce "the LATEST submitted prompt in full", a 6–8K-token document
  /// re-typed by a non-streaming call whose deadline assumed 4096 — and the
  /// app already holds that text, byte for byte, in the folded history.
  static const String latestPromptMarker = '[Latest submitted prompt]';

  /// Marker of a user turn reporting a generation result — see
  /// [PromptOptimizerSession.addResultFeedback] for the wire format.
  static const String resultFeedbackMarker = '[result_feedback]';

  /// Marker of the user's "distill this session into the knowledge base"
  /// request. Unlike [viewResultMarker]/[summaryMarker] messages, both this
  /// and [resultFeedbackMarker] ARE real user turns ([isRealUserTurn]): they
  /// open a turn the user initiated, so they count toward the protected
  /// window and boundary math like any typed message.
  static const String kbDistillMarker = '[kb_distill]';

  /// Marker of the synthetic record of staged-edit outcomes that opens a turn
  /// (invariant 11). Like [viewResultMarker] it is not a real user turn.
  static const String kbEditOutcomesMarker = '[kb_edit_outcomes]';

  /// What a task-preset session runs on when no preset is chosen — the
  /// built-in one. Public because the panel shows it (`A3d 4b`): a default
  /// the user cannot see is a default they cannot judge, or copy from.
  static const String builtinPresetInstructions =
      'You are an expert prompt engineer for AI image and video generation.';

  /// Transcript-notice tokens, mapped to localized strings at render time.
  static const String compactedNoticeToken = '__compacted__';
  static const String imageMissingNoticeToken = '__image_missing__';
  static const String kbEntryTooLargeNoticeToken = '__kb_entry_too_large__';

  /// The turn's model does not accept images, and the session has some
  /// (`A3e 5f`). The entry's `note` is how many were held back, its
  /// `modelDbId` the model that could not take them.
  static const String imagesNotOfferedNoticeToken = '__images_not_offered__';
  static const String kbDistillNoticeToken = '__kb_distill__';

  /// The divider a knowledge session leaves when its use is switched —
  /// see [PromptOptimizerSession.switchKnowledgeUse].
  static const String kbUseMaintainNoticeToken = '__kb_use_maintain__';
  static const String kbUseWriteNoticeToken = '__kb_use_write__';

  /// A turn used every round and the final, tools-free one still produced no
  /// answer (standard 07 §3.8).
  static const String roundLimitNoticeToken = '__round_limit__';

  /// Error-entry text token: `maxTruncatedRounds` consecutive replies were
  /// cut at the output limit while carrying tool calls, so the turn stopped
  /// rather than burn its remaining rounds on the same cut. The UI renders
  /// the explanation and a jump to the model's max-output setting.
  static const String unsupportedServerSessionNoticeToken = '__unsupported_server_session__';

  static const String truncationStopNoticeToken = '__truncation_stop__';

  /// Parses a [resultFeedbackMarker] message back into its parts, or null when
  /// the header line is not the JSON [PromptOptimizerSession.addResultFeedback]
  /// writes. Shared by transcript restore, the iteration ledger, and the
  /// result-image metadata in `list_reference_images` — one format, one parser.
  static ({
    int? promptVersion,
    String imageName,
    String feedback,
    bool? satisfied,
    List<ResultFeedbackReason> reasons,
  })?
  tryParseResultFeedback(String content) {
    if (!content.startsWith(resultFeedbackMarker)) return null;
    final rest = content.substring(resultFeedbackMarker.length);
    final newline = rest.indexOf('\n');
    final headerLine = (newline < 0 ? rest : rest.substring(0, newline)).trim();
    final feedback = newline < 0 ? '' : rest.substring(newline + 1).trim();
    try {
      final header = jsonDecode(headerLine);
      if (header is! Map) return null;
      final image = header['image']?.toString() ?? '';
      if (image.isEmpty) return null;
      final rawVersion = header['prompt_version'];
      final version = rawVersion is int ? rawVersion : int.tryParse(rawVersion?.toString() ?? '');
      // Absent on reports older than the rating (`3b`); an unknown value
      // reads as unrated rather than as a verdict the user never gave.
      final satisfied = switch (header['rating']) {
        'satisfied' => true,
        'unsatisfied' => false,
        _ => null,
      };
      final rawReasons = header['reasons'];
      final reasons = <ResultFeedbackReason>[
        if (rawReasons is List)
          for (final id in rawReasons) ?ResultFeedbackReason.fromWireId(id.toString()),
      ];
      return (
        promptVersion: version,
        imageName: image,
        feedback: feedback,
        satisfied: satisfied,
        reasons: reasons,
      );
    } catch (_) {
      return null;
    }
  }

  /// Result-image metadata derived from [history], keyed by image name:
  /// which prompt version the image came from and what the user said about
  /// it (the latest feedback wins when an image is reported on twice).
  ///
  /// Derived per call rather than stored anywhere — feedback lives in the
  /// history as [resultFeedbackMarker] messages, so this works identically
  /// for live and restored sessions and nothing can go stale.
  static Map<String, ({int? promptVersion, String feedback})> resultImageInfoByName(
    List<LLMMessage> history,
  ) {
    final info = <String, ({int? promptVersion, String feedback})>{};
    for (final m in history) {
      if (m.role != LLMRole.user || m.assistantOrigin != UserMessageOrigin.resultFeedback) continue;
      final parsed = tryParseResultFeedback(m.content);
      if (parsed == null) continue;
      info[parsed.imageName] = (promptVersion: parsed.promptVersion, feedback: parsed.feedback);
    }
    return info;
  }
}

/// Whether [m] is something the *user* actually said, as opposed to a
/// message the agent injects into the user role.
///
/// `view_image` results and compaction summaries both arrive as user
/// messages; counting either as a turn would split a turn in half or make
/// the protected window shorter than it claims. Shared so the two callers
/// that need this cannot drift apart.
bool isRealUserTurn(LLMMessage m) =>
    m.role == LLMRole.user &&
    switch (m.assistantOrigin) {
      UserMessageOrigin.typed ||
      UserMessageOrigin.kbDistill ||
      UserMessageOrigin.resultFeedback => true,
      UserMessageOrigin.viewResult ||
      UserMessageOrigin.summary ||
      UserMessageOrigin.kbEditOutcomes => false,
    };

/// The prompt (and the version label) appended to a summary message, or
/// null when none was.
({int? version, String prompt})? appendedPromptOf(String summaryContent) {
  final at = summaryContent.indexOf('\n\n${AssistantMessages.latestPromptMarker}');
  if (at < 0) return null;
  final section = summaryContent.substring(at).trimLeft();
  final newline = section.indexOf('\n');
  if (newline < 0) return null;
  final prompt = section.substring(newline + 1);
  if (prompt.isEmpty) return null;
  final version = int.tryParse(
    RegExp(r' v(\d+)$').firstMatch(section.substring(0, newline).trimRight())?.group(1) ?? '',
  );
  return (version: version, prompt: prompt);
}

/// Both view_image and draft delegation send references for inspection only.
/// Oversized attachments may be recompressed without affecting generation.
LLMAttachment viewAttachment(String path) => LLMAttachment.fromFile(
  File(path),
  _mimeTypeFor(path),
  referenceType: LLMReferenceType.viewOnly,
);

String _mimeTypeFor(String path) {
  final ext = p.extension(path).toLowerCase();
  if (ext == '.png') return 'image/png';
  if (ext == '.webp') return 'image/webp';
  if (ext == '.gif') return 'image/gif';
  return 'image/jpeg';
}
