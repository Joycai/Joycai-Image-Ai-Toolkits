import '../../models/image_processing.dart';

const kAlignmentGuard =
    'CRITICAL PIXEL REGISTRATION RULE: Output on the EXACT same full canvas dimensions, framing, '
    'and scale as the input illustration. Every originally visible pixel of this part must align '
    '1:1 with the input image (DO NOT crop, DO NOT recenter, DO NOT zoom, DO NOT shift).';

const kAmodalSolidRule =
    'CRITICAL NO-HOLLOW / AMODAL COMPLETION RULE: This layer must be a physically COMPLETE, '
    '100% SOLID standalone texture asset — NEVER leave hollow cutouts, cookie-cutter voids, '
    'silhouette-shaped transparent holes (such as a head/neck/body-shaped hole in back hair or '
    'hair-shaped notches in clothing/eyebrows), or missing interior chunks where foreground '
    'parts overlapped. Solidly paint and reconstruct every previously occluded interior region of '
    'this part with consistent anime colors, soft inner shadows, and lineart so rotating or '
    'animating the part never exposes empty gaps.';

const kRemoveBgPrompt =
    'Isolate the anime character cleanly from the background. '
    'Keep every pixel of the character in the EXACT same position, scale, colors, and lineart. '
    'DO NOT crop, DO NOT rescale, DO NOT shift, DO NOT alter facial features or outfit. '
    'Remove the entire background cleanly with crisp anti-aliased silhouette edges and hair '
    'strand transparency. $kAlignmentGuard';

class CharacterPartSpec {
  const CharacterPartSpec({
    required this.role,
    required this.defaultName,
    required this.zIndex,
    required this.partKind,
    required this.prompt,
    this.lightPrompt,
    this.optional = false,
    this.inLightPreset = false,
    this.depth = 0,
    this.followHead = 1,
    this.physicsWeight = 0,
    this.meshCols = 12,
    this.meshRows = 12,
  });

  final String role;
  final String defaultName;
  final int zIndex;
  final CharacterPartKind partKind;
  final String prompt;
  final String? lightPrompt;
  final bool optional;
  final bool inLightPreset;
  final double depth;
  final double followHead;
  final double physicsWeight;
  final int meshCols;
  final int meshRows;
}

const List<CharacterPartSpec> kCharacterPartSpecs = [
  CharacterPartSpec(
    role: 'back_hair',
    defaultName: 'Back hair',
    zIndex: 10,
    partKind: CharacterPartKind.amodal,
    inLightPreset: true,
    depth: -0.68,
    followHead: 0.85,
    physicsWeight: 0.65,
    meshCols: 14,
    meshRows: 18,
    prompt:
        'Paint the COMPLETE, 100% SOLID back hair layer (the full curtain of hair hanging behind '
        'the head, neck, and torso) as a standalone asset. CRITICAL SOLID FILL — ZERO HOLLOW '
        'HOLE: Do NOT leave a transparent head-shaped, neck-shaped, shoulder-shaped, or '
        'body-shaped hole/cutout in the middle! Completely fill the ENTIRE center interior behind '
        'where the head, neck, shoulders, and torso stood with continuous, solid, flowing hair '
        'strands and deeper inner-hair shadow matching the character\'s exact hair palette and '
        'anime cel-shading. Remove the face, body, outfit, front bangs, and side twin-tails, '
        'leaving ONLY one unbroken solid back-hair sheet. $kAmodalSolidRule $kAlignmentGuard',
    lightPrompt:
        'Paint the COMPLETE, 100% SOLID back hair layer (including ALL rear hair and side '
        'twin-tails hanging behind the head, neck, and torso) as a standalone asset. CRITICAL '
        'SOLID FILL — ZERO HOLLOW HOLE: Do NOT leave a transparent head-shaped, neck-shaped, '
        'shoulder-shaped, or body-shaped cutout/void in the center! Completely fill the ENTIRE '
        'middle region behind where the head, neck, shoulders, and torso stood with continuous, '
        'solid, flowing hair strands and deeper inner-hair shadow matching the character\'s exact '
        'hair color and anime cel-shading. Remove the face, eyes, mouth, body, outfit, and front '
        'bangs, leaving ONLY one unbroken solid hair sheet. $kAmodalSolidRule $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'twin_tail_l',
    defaultName: 'Left twin-tail',
    zIndex: 15,
    partKind: CharacterPartKind.amodal,
    depth: -0.46,
    followHead: 0.92,
    physicsWeight: 1.0,
    meshCols: 12,
    meshRows: 20,
    prompt:
        'Paint the COMPLETE, SOLID LEFT-SIDE twin-tail / long side hair bundle and its left hair '
        'tie/ribbon (on the left side of the image) as a standalone physics layer. Solidly '
        'reconstruct any occluded hair strands behind shoulders, arms, collar, or accessories so '
        'the entire hair bundle is continuous and unbroken from root to tip with ZERO cutout '
        'notches. Remove everything else (body, face, front bangs, back hair, right hair). '
        '$kAmodalSolidRule $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'twin_tail_r',
    defaultName: 'Right twin-tail',
    zIndex: 16,
    partKind: CharacterPartKind.amodal,
    depth: -0.46,
    followHead: 0.92,
    physicsWeight: 1.0,
    meshCols: 12,
    meshRows: 20,
    prompt:
        'Paint the COMPLETE, SOLID RIGHT-SIDE twin-tail / long side hair bundle and its right '
        'hair tie/ribbon (on the right side of the image) as a standalone physics layer. Solidly '
        'reconstruct any occluded hair strands behind shoulders, arms, collar, or accessories so '
        'the entire hair bundle is continuous and unbroken from root to tip with ZERO cutout '
        'notches. Remove everything else (body, face, front bangs, back hair, left hair). '
        '$kAmodalSolidRule $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'body',
    defaultName: 'Body / outfit',
    zIndex: 25,
    partKind: CharacterPartKind.amodal,
    inLightPreset: true,
    depth: -0.15,
    followHead: 0.08,
    physicsWeight: 0.35,
    meshCols: 16,
    meshRows: 16,
    prompt:
        'Paint the COMPLETE, 100% SOLID neck, collar/choker, shoulders, outfit, arms, and body as '
        'a standalone rigging layer. Remove the head, face, and ALL hair strands. CRITICAL SOLID '
        'FILL — ZERO HAIR CUTOUTS: Completely reconstruct and paint solid skin, shoulders, '
        'collar, chest, sleeves, and clothing fabric underneath every area where hair locks, '
        'twin-tails, or back hair overlapped (ZERO transparent cutouts or hair-shaped holes). '
        'NECK-PLUG REQUIREMENT: Extend the neck cylinder cleanly upward by ~25% into the hidden '
        'jaw area with a smooth rounded skin top (shaded like a Live2D neck joint) so the head '
        'can tilt and nod ±30° without ever revealing a neck gap. '
        '$kAmodalSolidRule $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'head_base',
    defaultName: 'Head base',
    zIndex: 40,
    partKind: CharacterPartKind.amodal,
    inLightPreset: true,
    depth: 0.04,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 16,
    meshRows: 16,
    prompt:
        'Paint the COMPLETE, 100% SOLID bald oval head and face skin base (full upper '
        'forehead/crown silhouette, temples, cheeks, ears, jawline, chin, subtle nose dot and '
        'cheek blush) as a standalone base head layer. CRITICAL SOLID FILL — ZERO CUTOUTS: Remove '
        'front bangs, side hair, eyes, eyebrows, mouth, body, and back hair — and solidly fill the '
        'ENTIRE forehead, eye sockets, and mouth area with smooth, seamless matching skin tone '
        '(ZERO transparent holes or bangs-shaped cutouts anywhere inside the oval head!). JAWLINE '
        'REQUIREMENT: Cut cleanly along the bottom chin/jawline and COMPLETELY REMOVE the neck '
        'below the chin (the neck belongs strictly to the separate body layer). '
        '$kAmodalSolidRule $kAlignmentGuard',
    lightPrompt:
        'Paint the COMPLETE, 100% SOLID oval head and face (KEEPING the character\'s open eyes, '
        'eyebrows, nose, cheek blush, ears, and neutral closed mouth intact) as a standalone head '
        'layer. CRITICAL SOLID FILL — ZERO BANGS CUTOUT: Remove ONLY the front bangs, hair, back '
        'hair, and body — and solidly paint smooth, seamless matching skin tone across the ENTIRE '
        'forehead and crown behind where the bangs overlapped (ZERO hollow cutouts or '
        'bangs-shaped gaps!). JAWLINE REQUIREMENT: Cut cleanly along the bottom chin/jawline and '
        'COMPLETELY REMOVE the neck below the chin. $kAmodalSolidRule $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'eye_l',
    defaultName: 'Left eye',
    zIndex: 50,
    partKind: CharacterPartKind.extract,
    depth: 0.34,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 10,
    meshRows: 10,
    prompt:
        'Paint ONLY the COMPLETE, UNBROKEN single eye on the LEFT side of the image (full '
        'upper/lower eyelashes, complete white sclera, colored iris, highlights) for rigging. If '
        'front bangs or hair strands crossed over any part of the eyelash or sclera, solidly '
        'complete the occluded portion so the eye is 100% whole with ZERO notches or gaps. '
        'Remove all skin, face, hair, eyebrows, and the other eye completely. $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'eye_r',
    defaultName: 'Right eye',
    zIndex: 51,
    partKind: CharacterPartKind.extract,
    depth: 0.34,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 10,
    meshRows: 10,
    prompt:
        'Paint ONLY the COMPLETE, UNBROKEN single eye on the RIGHT side of the image (full '
        'upper/lower eyelashes, complete white sclera, colored iris, highlights) for rigging. If '
        'front bangs or hair strands crossed over any part of the eyelash or sclera, solidly '
        'complete the occluded portion so the eye is 100% whole with ZERO notches or gaps. '
        'Remove all skin, face, hair, eyebrows, and the other eye completely. $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'eye_closed',
    defaultName: 'Closed eyes',
    zIndex: 54,
    partKind: CharacterPartKind.generatedDiff,
    optional: true,
    inLightPreset: true,
    depth: 0.36,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 10,
    meshRows: 8,
    prompt:
        'Generate ONLY the matching closed-eye anime eyelashes (both left and right eyes gently '
        'closed in crisp, continuous curved eyelash lines matching the character\'s exact art '
        'style) positioned at the EXACT same eye coordinates as the input image. Do not notch or '
        'break the lashes where bangs overlap. Everything else on the canvas must be completely '
        'transparent. $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'mouth',
    defaultName: 'Mouth (closed)',
    zIndex: 56,
    partKind: CharacterPartKind.extract,
    depth: 0.36,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 8,
    meshRows: 8,
    prompt:
        'Extract ONLY the character\'s complete, clean neutral mouth line from the input '
        'illustration. Everything else must be completely transparent. $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'mouth_open',
    defaultName: 'Mouth (open)',
    zIndex: 57,
    partKind: CharacterPartKind.generatedDiff,
    optional: true,
    inLightPreset: true,
    depth: 0.36,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 8,
    meshRows: 8,
    prompt:
        'Generate ONLY a complete, solid cute open anime speaking mouth (soft pink inner mouth '
        'cavity with upper teeth hint matching the character\'s exact lineart and style) at the '
        'EXACT same mouth position as the input image. Everything else must be completely '
        'transparent. $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'eyebrows',
    defaultName: 'Eyebrows',
    zIndex: 58,
    partKind: CharacterPartKind.extract,
    depth: 0.38,
    followHead: 1.0,
    physicsWeight: 0.0,
    meshCols: 12,
    meshRows: 6,
    prompt:
        'Paint ONLY the two COMPLETE, UNBROKEN eyebrows (matching the character\'s exact brow '
        'style and color). Solidly complete any section hidden behind front bangs so each eyebrow '
        'is a smooth, continuous stroke with ZERO gaps or cutouts. Remove all skin, eyes, hair, '
        'and body. $kAlignmentGuard',
  ),
  CharacterPartSpec(
    role: 'front_hair',
    defaultName: 'Front hair',
    zIndex: 70,
    partKind: CharacterPartKind.amodal,
    inLightPreset: true,
    depth: 0.56,
    followHead: 1.0,
    physicsWeight: 0.45,
    meshCols: 16,
    meshRows: 16,
    prompt:
        'Paint the COMPLETE, SOLID front hair bangs, crown top hair parting, and face-framing '
        'side cheek locks as a standalone front-hair layer. Keep all hair strands solid and '
        'continuous (reconstruct any tiny section hidden behind hairpins/accessories if '
        'separated, leaving no accidental holes). Remove the face, eyes, mouth, body, outfit, '
        'back hair, and rear twin-tails cleanly. $kAmodalSolidRule $kAlignmentGuard',
  ),
];

final Map<String, CharacterPartSpec> _specsByRole = {
  for (final spec in kCharacterPartSpecs) spec.role: spec,
};

CharacterPartSpec? characterPartSpecForRole(String role) => _specsByRole[role];

List<CharacterPartDraft> buildCharacterPartDrafts(
  CharacterPartPreset preset, {
  bool hasTwinTails = true,
  bool includeExpressions = true,
}) {
  final list = <CharacterPartDraft>[];
  for (final spec in kCharacterPartSpecs) {
    if (preset == CharacterPartPreset.light && !spec.inLightPreset) continue;
    if (preset == CharacterPartPreset.detailed &&
        !hasTwinTails &&
        (spec.role == 'twin_tail_l' || spec.role == 'twin_tail_r')) {
      continue;
    }
    if (!includeExpressions && spec.partKind == CharacterPartKind.generatedDiff) continue;
    list.add(
      CharacterPartDraft(
        role: spec.role,
        name: spec.defaultName,
        zIndex: spec.zIndex,
        partKind: spec.partKind,
        optional: spec.optional,
        depth: spec.depth,
        followHead: spec.followHead,
        physicsWeight: spec.physicsWeight,
        meshCols: spec.meshCols,
        meshRows: spec.meshRows,
      ),
    );
  }
  list.sort((a, b) => a.zIndex.compareTo(b.zIndex));
  return list;
}

String buildCharacterPartPrompt(CharacterPartDraft part, {required CharacterPartPreset preset}) {
  final spec = _specsByRole[part.role];
  final basePrompt = switch ((spec, preset)) {
    (final s?, CharacterPartPreset.light) when s.lightPrompt != null => s.lightPrompt!,
    (final s?, _) => s.prompt,
    (null, _) =>
      'Paint the COMPLETE, 100% SOLID "${part.name.trim()}" part of this character as a '
          'standalone transparent RGBA layer. Remove all overlapping and unrelated parts cleanly. '
          'CRITICAL SOLID FILL — ZERO CUTOUTS: Solidly reconstruct any regions occluded by '
          'overlapping parts so there are ZERO hollow cutouts or silhouette holes. '
          '$kAmodalSolidRule $kAlignmentGuard',
  };
  final extra = part.customInstruction.trim();
  return extra.isEmpty ? basePrompt : '$basePrompt\nAdditional part instruction: $extra';
}

CharacterPoint pivotForCharacterRole(String role, CharacterLandmarks landmarks) => switch (role) {
  'back_hair' => (x: landmarks.headCenter.x, y: landmarks.bangsRoot.y),
  'twin_tail_l' => landmarks.hairRootL,
  'twin_tail_r' => landmarks.hairRootR,
  'body' || 'head_base' => landmarks.headPivot,
  'eye_l' => (x: landmarks.leftEye.x, y: landmarks.leftEye.y),
  'eye_r' => (x: landmarks.rightEye.x, y: landmarks.rightEye.y),
  'eye_closed' => (x: landmarks.headCenter.x, y: (landmarks.leftEye.y + landmarks.rightEye.y) / 2),
  'eyebrows' => (x: landmarks.headCenter.x, y: (landmarks.leftBrow.y + landmarks.rightBrow.y) / 2),
  'mouth' || 'mouth_open' => (x: landmarks.mouth.x, y: landmarks.mouth.y),
  'front_hair' => landmarks.bangsRoot,
  _ => landmarks.headCenter,
};
