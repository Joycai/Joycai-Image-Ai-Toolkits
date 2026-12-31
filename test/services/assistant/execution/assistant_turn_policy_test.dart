import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/assistant/execution/assistant_turn_policy.dart';

void main() {
  AssistantTurnPolicy policy({
    bool knowledge = false,
    bool edit = false,
    bool distill = false,
    bool acceptsImages = true,
    bool draftAcceptsImages = true,
    List<Map<String, String>> references = const [],
  }) => AssistantTurnPolicy(
    knowledgeMode: knowledge,
    editMode: edit,
    distillTurn: distill,
    acceptsImageInput: acceptsImages,
    supportsHostedImages: true,
    allowAskUser: true,
    forceViewAllImages: true,
    referenceImages: references,
    kbSubAgentEnabled: true,
    kbSubAgentAcceptsImages: draftAcceptsImages,
  );

  Set<String> tools(
    AssistantTurnPolicy turn, {
    int round = 0,
    bool exhausted = false,
    bool requested = false,
  }) => turn
      .toolsForRound(round, contextExhausted: exhausted, imageGenerationRequested: requested)
      .map((tool) => tool.name)
      .toSet();

  test('budget protects one view per reference and reserves extra knowledge rounds', () {
    expect(policy().maxTurns, 12);
    expect(policy(knowledge: true).maxTurns, 20);
    expect(policy(knowledge: true, edit: true).maxTurns, 24);
    final refs = List.generate(25, (i) => {'name': 'image$i'});
    final turn = policy(knowledge: true, references: refs);
    expect(turn.maxTurns, 33);
    expect(policy(references: refs).maxTurns, 29);
    refs.clear();
    expect(turn.maxTurns, 33);
    expect(turn.effectiveRefs, hasLength(25));
  });

  test('text-only models cannot spend rounds on hidden references or delegate a draft', () {
    final refs = List.generate(25, (i) => {'name': 'image$i'});
    final turn = policy(knowledge: true, acceptsImages: false, references: refs);
    expect(turn.effectiveRefs, isEmpty);
    expect(turn.effectiveForceView, isFalse);
    expect(turn.maxTurns, 20);
    expect(turn.delegateKinds, {'knowledge'});
    expect(tools(turn), isNot(contains('view_image')));
    expect(policy(references: refs, draftAcceptsImages: false).delegateKinds, isEmpty);
    expect(policy(references: refs).delegateKinds, {'draft'});
  });

  test('a distill prompt alone cannot enable writes or hosted generation', () {
    final turn = policy(knowledge: true, distill: true);
    expect(tools(turn), isNot(contains('write_knowledge_file')));
    expect(tools(turn), isNot(contains('request_image_generation')));
    expect(tools(turn), contains('read_knowledge_file'));
    expect(tools(turn, exhausted: true), isNot(contains('read_knowledge_file')));
    expect(tools(turn, exhausted: true), contains('delegate'));
    expect(
      tools(policy(knowledge: true, edit: true, distill: true)),
      contains('write_knowledge_file'),
    );
  });

  test('hosted generation needs a following round before the final plain-text answer', () {
    final turn = policy();
    expect(tools(turn, round: turn.maxTurns - 3), contains('request_image_generation'));
    expect(tools(turn, round: turn.maxTurns - 2), isNot(contains('request_image_generation')));
    expect(tools(turn, requested: true), isNot(contains('request_image_generation')));
    expect(tools(turn, round: turn.maxTurns - 1), isEmpty);
  });
}
