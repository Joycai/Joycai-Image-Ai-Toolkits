import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/media/character_part_presets.dart';

void main() {
  test('detailed preset builds 12 sorted parts and respects twin-tails/expressions flags', () {
    final full = buildCharacterPartDrafts(CharacterPartPreset.detailed);
    expect(full, hasLength(12));
    expect(full.map((p) => p.role), [
      'back_hair',
      'twin_tail_l',
      'twin_tail_r',
      'body',
      'head_base',
      'eye_l',
      'eye_r',
      'eye_closed',
      'mouth',
      'mouth_open',
      'eyebrows',
      'front_hair',
    ]);
    for (var i = 1; i < full.length; i++) {
      expect(full[i].zIndex, greaterThan(full[i - 1].zIndex));
    }

    final noTwin = buildCharacterPartDrafts(CharacterPartPreset.detailed, hasTwinTails: false);
    expect(noTwin, hasLength(10));
    expect(noTwin.any((p) => p.role.startsWith('twin_tail_')), isFalse);

    final noExpr = buildCharacterPartDrafts(
      CharacterPartPreset.detailed,
      includeExpressions: false,
    );
    expect(noExpr, hasLength(10));
    expect(noExpr.where((p) => p.optional), isEmpty);
  });

  test('light preset builds 4 or 6 parts and uses light-specific prompts', () {
    final lightWithExpr = buildCharacterPartDrafts(CharacterPartPreset.light);
    expect(lightWithExpr.map((p) => p.role), [
      'back_hair',
      'body',
      'head_base',
      'eye_closed',
      'mouth_open',
      'front_hair',
    ]);

    final lightCore = buildCharacterPartDrafts(
      CharacterPartPreset.light,
      includeExpressions: false,
    );
    expect(lightCore.map((p) => p.role), ['back_hair', 'body', 'head_base', 'front_hair']);

    final headPart = lightCore.firstWhere((p) => p.role == 'head_base');
    final lightPrompt = buildCharacterPartPrompt(headPart, preset: CharacterPartPreset.light);
    final detailedPrompt = buildCharacterPartPrompt(headPart, preset: CharacterPartPreset.detailed);
    expect(lightPrompt, contains('KEEPING the character\'s open eyes'));
    expect(detailedPrompt, contains('bald oval head'));
    expect(lightPrompt, contains(kAmodalSolidRule));
    expect(lightPrompt, contains(kAlignmentGuard));
  });

  test('custom part prompt includes solid fill rules and optional instruction', () {
    const custom = CharacterPartDraft(
      role: 'custom',
      name: 'Cat ears headband',
      zIndex: 65,
      partKind: CharacterPartKind.amodal,
      customInstruction: 'Keep the bell sharp',
      isCustom: true,
    );
    final prompt = buildCharacterPartPrompt(custom, preset: CharacterPartPreset.detailed);
    expect(prompt, contains('Cat ears headband'));
    expect(prompt, contains(kAmodalSolidRule));
    expect(prompt, contains(kAlignmentGuard));
    expect(prompt, contains('Additional part instruction: Keep the bell sharp'));
  });

  test('pivotForCharacterRole maps landmarks per KomaRig role', () {
    final landmarks = CharacterLandmarks.defaults();
    expect(pivotForCharacterRole('back_hair', landmarks), (
      x: landmarks.headCenter.x,
      y: landmarks.bangsRoot.y,
    ));
    expect(pivotForCharacterRole('twin_tail_l', landmarks), landmarks.hairRootL);
    expect(pivotForCharacterRole('body', landmarks), landmarks.headPivot);
    expect(pivotForCharacterRole('eye_l', landmarks), (
      x: landmarks.leftEye.x,
      y: landmarks.leftEye.y,
    ));
    expect(pivotForCharacterRole('front_hair', landmarks), landmarks.bangsRoot);
  });
}
