import '../../models/image_decomposition_task_data.dart';
import '../../models/image_processing.dart';
import '../../services/media/character_part_presets.dart';

class ImageProcessingDraft {
  ImageProcessingDraft({
    Iterable<String> names = const [],
    Iterable<ImageProcessingPin> pins = const [],
    this.marking = false,
    Iterable<ImageProcessingResult> results = const [],
    this.selected = 0,
    this.composite = false,
    this.characterPreset = CharacterPartPreset.detailed,
    this.imageSize = ImageProcessingSize.s2k,
    this.removeBgFirst = false,
    this.characterConcurrency = 2,
    this.includeTwinTails = true,
    this.includeExpressions = true,
    this.landmarks,
    this.landmarksDetected = false,
    this.hasLongBackHair = true,
    Iterable<CharacterPartDraft> characterParts = const [],
    Iterable<int> hiddenSlots = const [],
  }) : names = List.unmodifiable(names),
       pins = List.unmodifiable(pins),
       results = List.unmodifiable(results),
       characterParts = List.unmodifiable(characterParts),
       hiddenSlots = Set.unmodifiable(hiddenSlots);
  factory ImageProcessingDraft.initial(
    ImageProcessingMode mode, {
    bool sourceHasTransparency = false,
  }) => switch (mode) {
    ImageProcessingMode.characterParts => ImageProcessingDraft(
      characterPreset: CharacterPartPreset.detailed,
      imageSize: ImageProcessingSize.s2k,
      removeBgFirst: !sourceHasTransparency,
      characterConcurrency: 2,
      includeTwinTails: true,
      includeExpressions: true,
      characterParts: buildCharacterPartDrafts(
        CharacterPartPreset.detailed,
        hasTwinTails: true,
        includeExpressions: true,
      ),
    ),
    _ => ImageProcessingDraft(
      names: List.filled(switch (mode) {
        ImageProcessingMode.cutout => 1,
        ImageProcessingMode.segment => 2,
        ImageProcessingMode.layers => 3,
        ImageProcessingMode.characterParts => 0,
      }, ''),
    ),
  };

  final List<String> names;
  final List<ImageProcessingPin> pins;
  final bool marking;
  final List<ImageProcessingResult> results;
  final int selected;
  final bool composite;
  final CharacterPartPreset characterPreset;
  final ImageProcessingSize imageSize;
  final bool removeBgFirst;
  final int characterConcurrency;
  final bool includeTwinTails;
  final bool includeExpressions;
  final CharacterLandmarks? landmarks;
  final bool landmarksDetected;
  final bool hasLongBackHair;
  final List<CharacterPartDraft> characterParts;
  final Set<int> hiddenSlots;

  int get enabledPartCount => characterParts.where((part) => part.enabled).length;
  bool get canEnablePart => enabledPartCount < maxEnabledCharacterParts;

  ImageProcessingDraft copyWith({
    List<String>? names,
    List<ImageProcessingPin>? pins,
    bool? marking,
    List<ImageProcessingResult>? results,
    int? selected,
    bool? composite,
    CharacterPartPreset? characterPreset,
    ImageProcessingSize? imageSize,
    bool? removeBgFirst,
    int? characterConcurrency,
    bool? includeTwinTails,
    bool? includeExpressions,
    CharacterLandmarks? landmarks,
    bool? landmarksDetected,
    bool? hasLongBackHair,
    List<CharacterPartDraft>? characterParts,
    Set<int>? hiddenSlots,
  }) => ImageProcessingDraft(
    names: names ?? this.names,
    pins: pins ?? this.pins,
    marking: marking ?? this.marking,
    results: results ?? this.results,
    selected: selected ?? this.selected,
    composite: composite ?? this.composite,
    characterPreset: characterPreset ?? this.characterPreset,
    imageSize: imageSize ?? this.imageSize,
    removeBgFirst: removeBgFirst ?? this.removeBgFirst,
    characterConcurrency: characterConcurrency ?? this.characterConcurrency,
    includeTwinTails: includeTwinTails ?? this.includeTwinTails,
    includeExpressions: includeExpressions ?? this.includeExpressions,
    landmarks: landmarks ?? this.landmarks,
    landmarksDetected: landmarksDetected ?? this.landmarksDetected,
    hasLongBackHair: hasLongBackHair ?? this.hasLongBackHair,
    characterParts: characterParts ?? this.characterParts,
    hiddenSlots: hiddenSlots ?? this.hiddenSlots,
  );

  bool validFor(ImageProcessingMode mode) {
    if (mode == ImageProcessingMode.characterParts) {
      final enabled = characterParts.where((p) => p.enabled).toList();
      return enabled.isNotEmpty &&
          enabled.length <= maxEnabledCharacterParts &&
          enabled.every((p) => p.name.trim().isNotEmpty);
    }
    return names.every((name) => name.trim().isNotEmpty);
  }

  ImageProcessingDraft resize(ImageProcessingMode mode, int count) {
    if (count == names.length) return this;
    final allowed = switch (mode) {
      ImageProcessingMode.cutout || ImageProcessingMode.characterParts => false,
      ImageProcessingMode.segment => count >= 2 && count <= 8,
      ImageProcessingMode.layers => count >= 3 && count <= 6,
    };

    if (!allowed) return this;
    return copyWith(names: List.generate(count, (i) => i < names.length ? names[i] : ''));
  }

  ImageProcessingDraft configureCharacter({
    CharacterPartPreset? preset,
    bool? twinTails,
    bool? expressions,
  }) {
    final nextPreset = preset ?? characterPreset;
    final nextTails = twinTails ?? includeTwinTails;
    final nextExpressions = expressions ?? includeExpressions;
    if (nextPreset == characterPreset &&
        nextTails == includeTwinTails &&
        nextExpressions == includeExpressions) {
      return this;
    }
    return copyWith(
      characterPreset: nextPreset,
      includeTwinTails: nextTails,
      includeExpressions: nextExpressions,
      characterParts: _rebuildCharacterParts(
        preset: nextPreset,
        includeTwinTails: nextTails,
        includeExpressions: nextExpressions,
      ),
    );
  }

  List<CharacterPartDraft> _rebuildCharacterParts({
    required CharacterPartPreset preset,
    required bool includeTwinTails,
    required bool includeExpressions,
  }) {
    final existingByRole = {
      for (final p in characterParts)
        if (!p.isCustom) p.role: p,
    };
    final built = buildCharacterPartDrafts(
      preset,
      hasTwinTails: includeTwinTails,
      includeExpressions: includeExpressions,
    );
    final merged = [
      for (final part in built)
        existingByRole[part.role] == null
            ? part
            : part.copyWith(
                enabled: existingByRole[part.role]!.enabled,
                customInstruction: existingByRole[part.role]!.customInstruction,
              ),
      for (final part in characterParts)
        if (part.isCustom) part,
    ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    // Keep custom parts and retained choices. A larger preset can introduce
    // more defaults than there are available slots; leave those unchecked.
    var available =
        maxEnabledCharacterParts -
        merged.where((p) => p.enabled && (p.isCustom || existingByRole.containsKey(p.role))).length;
    for (final (index, part) in merged.indexed) {
      if (part.isCustom || existingByRole.containsKey(part.role) || !part.enabled) continue;
      if (available > 0) {
        available--;
      } else {
        merged[index] = part.copyWith(enabled: false);
      }
    }
    return merged;
  }

  ImageProcessingDraft updatePart(int index, CharacterPartDraft Function(CharacterPartDraft) edit) {
    if (index < 0 || index >= characterParts.length) return this;
    final previous = characterParts[index];
    final next = edit(previous);
    if (identical(previous, next) || (!previous.enabled && next.enabled && !canEnablePart)) {
      return this;
    }
    return copyWith(characterParts: [...characterParts]..[index] = next);
  }

  ImageProcessingDraft addCustomPart(String defaultName, String Function() newId) {
    if (!canEnablePart) return this;
    final next = [
      ...characterParts,
      CharacterPartDraft(
        id: newId(),
        role: 'custom',
        name: defaultName,
        zIndex: 65,
        partKind: CharacterPartKind.amodal,
        isCustom: true,
      ),
    ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    return copyWith(characterParts: next);
  }

  ImageProcessingDraft removeCustomPart(int index) {
    if (index < 0 || index >= characterParts.length || !characterParts[index].isCustom) return this;
    return copyWith(characterParts: [...characterParts]..removeAt(index));
  }

  ImageProcessingDraft withAnalysis(CharacterAnalysisResult result) {
    if (!result.detected) {
      return landmarks == null
          ? copyWith(landmarks: result.landmarks, landmarksDetected: false)
          : this;
    }
    return copyWith(
      landmarks: result.landmarks,
      landmarksDetected: true,
      hasLongBackHair: result.hasLongBackHair,
      includeTwinTails: result.hasTwinTails,
      characterParts: _rebuildCharacterParts(
        preset: characterPreset,
        includeTwinTails: result.hasTwinTails,
        includeExpressions: includeExpressions,
      ),
    );
  }

  List<ImageProcessingTarget> targets(ImageProcessingMode mode) {
    if (mode == ImageProcessingMode.characterParts) {
      final enabled = [
        for (final part in characterParts)
          if (part.enabled) part,
      ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
      var slot = 0;
      return [
        if (removeBgFirst)
          ImageProcessingTarget(
            slot: slot++,
            subject: 'clean_source',
            role: 'clean_source',
            zIndex: 0,
            partKind: CharacterPartKind.cleanSource,
            promptOverride: kRemoveBgPrompt,
            isPreprocess: true,
          ),
        for (final part in enabled)
          ImageProcessingTarget(
            slot: slot++,
            subject: part.name.trim(),
            role: part.role,
            zIndex: part.zIndex,
            partKind: part.partKind,
            promptOverride: buildCharacterPartPrompt(part, preset: characterPreset),
            optional: part.optional,
            depth: part.depth,
            followHead: part.followHead,
            physicsWeight: part.physicsWeight,
            meshCols: part.meshCols,
            meshRows: part.meshRows,
          ),
      ];
    }
    final names = this.names.map((name) => name.trim()).toList();
    return [
      if (mode == ImageProcessingMode.layers)
        ImageProcessingTarget(slot: 0, subject: '', isBackground: true, removeSubjects: names),
      for (final (index, name) in names.indexed)
        ImageProcessingTarget(
          slot: mode == ImageProcessingMode.layers ? index + 1 : index,
          subject: name,
          pins: marking && mode == ImageProcessingMode.cutout ? pins : const [],
        ),
    ];
  }

  /// Seed an untouched draft from the latest full ancestor. Once edited, only
  /// replace its output and reconcile the selected and hidden slots.
  ImageProcessingDraft withResults({
    required ImageProcessingMode mode,
    required List<ImageProcessingResult> results,
    required ImageDecompositionTaskData? prefill,
    required ImageDecompositionTaskData? fullAncestor,
    required String Function() newId,
  }) {
    final fullPrefillData = prefill == null || !prefill.single
        ? prefill
        : mode == ImageProcessingMode.characterParts
        ? fullAncestor
        : null;
    final names = prefill == null || prefill.single || mode == ImageProcessingMode.characterParts
        ? null
        : [
            for (final target in prefill.targets)
              if (!target.isBackground) target.subject,
          ];
    final characterParts = fullPrefillData != null && mode == ImageProcessingMode.characterParts
        ? [
            for (final target in fullPrefillData.targets)
              if (!target.isPreprocess)
                CharacterPartDraft(
                  id: _isCustom(target) ? newId() : null,
                  role: target.role ?? 'custom',
                  name: target.subject,
                  zIndex: target.zIndex ?? (target.slot * 10),
                  partKind: target.partKind ?? CharacterPartKind.amodal,
                  optional: target.optional,
                  isCustom: _isCustom(target),
                  depth: target.depth ?? 0,
                  followHead: target.followHead ?? 1,
                  physicsWeight: target.physicsWeight ?? 0,
                  meshCols: target.meshCols ?? 12,
                  meshRows: target.meshRows ?? 12,
                ),
          ]
        : null;
    final resultSlots = {for (final r in results) r.target.slot};
    final hiddenSlots = {
      for (final slot in this.hiddenSlots)
        if (resultSlots.contains(slot)) slot,
    };
    return copyWith(
      names: names,
      pins: prefill?.targets.first.pins,
      marking: prefill?.targets.first.pins.isNotEmpty,
      characterPreset: fullPrefillData?.characterPreset,
      imageSize: fullPrefillData?.imageSize,
      removeBgFirst: fullPrefillData != null && mode == ImageProcessingMode.characterParts
          ? fullPrefillData.removeBgFirst
          : null,
      characterConcurrency: fullPrefillData != null && mode == ImageProcessingMode.characterParts
          ? fullPrefillData.concurrency
          : null,
      includeTwinTails: characterParts?.any(
        (p) => p.role == 'twin_tail_l' || p.role == 'twin_tail_r',
      ),
      includeExpressions: characterParts?.any((p) => p.partKind == CharacterPartKind.generatedDiff),
      landmarks: fullPrefillData?.landmarks,
      landmarksDetected: fullPrefillData?.landmarksDetected,
      characterParts: characterParts,
      hiddenSlots: hiddenSlots,
      results: results,
      selected: results.isEmpty ? 0 : selected.clamp(0, results.length - 1),
    );
  }

  static bool _isCustom(ImageProcessingTarget target) =>
      target.role == 'custom' || characterPartSpecForRole(target.role ?? '') == null;
}
