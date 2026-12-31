import '../../llm/llm_types.dart';
import '../assistant_toolset.dart';

/// Capabilities are frozen at turn start. Only exhaustion, image requests
/// and the final round can withdraw tools during the loop.
class AssistantTurnPolicy {
  AssistantTurnPolicy({
    required this.knowledgeMode,
    required this.editMode,
    required this.distillTurn,
    required this.acceptsImageInput,
    required this.supportsHostedImages,
    required this.allowAskUser,
    required bool forceViewAllImages,
    required List<Map<String, String>> referenceImages,
    required bool kbSubAgentEnabled,
    required bool kbSubAgentAcceptsImages,
  }) : effectiveRefs = acceptsImageInput ? List.unmodifiable(referenceImages) : const [],
       effectiveForceView = acceptsImageInput && forceViewAllImages,
       delegateKinds = Set.unmodifiable({
         if (kbSubAgentEnabled && knowledgeMode) 'knowledge',
         if (kbSubAgentEnabled &&
             acceptsImageInput &&
             referenceImages.isNotEmpty &&
             kbSubAgentAcceptsImages)
           'draft',
       });

  final bool knowledgeMode;
  final bool editMode;
  final bool distillTurn;
  final bool acceptsImageInput;
  final bool supportsHostedImages;
  final bool allowAskUser;
  final List<Map<String, String>> effectiveRefs;
  final bool effectiveForceView;
  final Set<String> delegateKinds;
  static const _editRounds = 24;
  static const _knowledgeRounds = 20;
  static const _regularRounds = 12;
  static const _knowledgeHeadroom = 8;
  static const _regularHeadroom = 4;

  int get maxTurns {
    // Weak local models tend to issue a single tool call per turn, so viewing
    // every reference image one by one needs list + N views + submit turns.
    // Knowledge mode needs extra headroom for file listing/reading rounds.
    // Edit mode needs more still — not because writes are expensive, but
    // because the read-before-write rail forces a read round per file touched.
    final base = editMode ? _editRounds : (knowledgeMode ? _knowledgeRounds : _regularRounds);
    final minimum = effectiveRefs.length + (knowledgeMode ? _knowledgeHeadroom : _regularHeadroom);
    return base > minimum ? base : minimum;
  }

  List<LLMTool> toolsForRound(
    int turn, {
    required bool contextExhausted,
    required bool imageGenerationRequested,
  }) {
    // Once there is no room to read, stop offering the tool at all. Left in
    // the list the model would keep calling it and keep being refused, and
    // each refusal costs another full-window request — the loop still has
    // its remaining iterations to burn. Without it the model can only
    // answer, submit or delegate (the sub-agent researches in its own
    // fresh context, so it stays useful exactly when this one is full).
    //
    // The final round offers nothing at all (standard 07 §3.8): a model
    // still working must write its answer down rather than spend the
    // last request on one more call and end the turn with nothing said.
    final finalRound = turn == maxTurns - 1;
    return finalRound
        ? const <LLMTool>[]
        : [
            ...AssistantTools.toolsetFor(
              acceptsImageInput: acceptsImageInput,
              knowledgeMode: knowledgeMode,
              editMode: editMode,
              delegateKinds: delegateKinds,
              contextExhausted: contextExhausted,
              allowAskUser: allowAskUser,
            ),
            if (supportsHostedImages &&
                !distillTurn &&
                !imageGenerationRequested &&
                turn < maxTurns - 2)
              requestImageGenerationTool,
          ];
  }
}
