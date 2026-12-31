import 'image_processing.dart';

enum DecompositionStepStatus { waiting, sending, saved, failed, unknown, missing, skipped }

enum DecompositionDisposition { open, adopted, discarded }

class DecompositionStep {
  const DecompositionStep(
    this.slot, {
    this.status = DecompositionStepStatus.waiting,
    this.attempt = 0,
    this.output,
    this.error,
    this.quality,
  });

  final int slot;
  final DecompositionStepStatus status;
  final int attempt;

  /// Relative to the application's decomposition directory.
  final String? output;
  final String? error;
  final LayerQualityReport? quality;

  bool get needsConfirmation =>
      status != DecompositionStepStatus.skipped &&
      (status == DecompositionStepStatus.sending ||
          status == DecompositionStepStatus.unknown ||
          status == DecompositionStepStatus.missing ||
          const {'invalidImage', 'invalidAlpha', 'misaligned', 'contentBlocked'}.contains(error));

  Map<String, dynamic> toJson() => {
    'slot': slot,
    'status': status.name,
    'attempt': attempt,
    'output': ?output,
    'error': ?error,
    if (quality != null) 'quality': quality!.toJson(),
  };

  factory DecompositionStep.fromJson(Map<String, dynamic> json) {
    final rawQuality = json['quality'];
    return DecompositionStep(
      json['slot'] as int,
      status: DecompositionStepStatus.values.byName(json['status'] as String),
      attempt: json['attempt'] as int,
      output: json['output'] as String?,
      error: json['error'] as String?,
      quality: rawQuality is Map<String, dynamic> ? LayerQualityReport.fromJson(rawQuality) : null,
    );
  }
}

/// The generation snapshot owns the route and source media. This document owns
/// the workspace intent and the checkpoints for its individual model calls.
class ImageDecompositionTaskData {
  ImageDecompositionTaskData({
    required this.workspaceId,
    required this.sourceDigest,
    required this.sourceName,
    required this.width,
    required this.height,
    required this.routeDigest,
    required this.mode,
    required Iterable<ImageProcessingTarget> targets,
    this.correction = '',
    this.baseId,
    this.single = false,
    this.disposition = DecompositionDisposition.open,
    this.imageSize = ImageProcessingSize.s2k,
    this.removeBgFirst = false,
    this.concurrency = 1,
    this.characterPreset,
    this.landmarks,
    this.landmarksDetected = false,
    this.compositeCoverage,
    Iterable<DecompositionStep>? steps,
  }) : targets = List.unmodifiable(targets),
       steps = List.unmodifiable(steps ?? targets.map((t) => DecompositionStep(t.slot))) {
    _validate();
  }

  static const key = 'imageDecomposition';
  static const version = 2;
  final String workspaceId;
  final String sourceDigest;
  final String sourceName;
  final int width;
  final int height;
  final String routeDigest;
  final ImageProcessingMode mode;
  final List<ImageProcessingTarget> targets;
  final String correction;
  final String? baseId;
  final bool single;
  final DecompositionDisposition disposition;
  final ImageProcessingSize imageSize;
  final bool removeBgFirst;
  final int concurrency;
  final CharacterPartPreset? characterPreset;
  final CharacterLandmarks? landmarks;
  final bool landmarksDetected;
  final double? compositeCoverage;
  final List<DecompositionStep> steps;

  bool get initial => baseId == null;
  int get completed => steps.where((s) => s.status == DecompositionStepStatus.saved).length;
  int get finished => steps
      .where(
        (s) =>
            s.status == DecompositionStepStatus.saved ||
            s.status == DecompositionStepStatus.skipped,
      )
      .length;
  bool get allFinished => finished == steps.length;
  int get savedNonPreprocessCount {
    var count = 0;
    for (var i = 0; i < steps.length; i++) {
      if (steps[i].status == DecompositionStepStatus.saved && !targets[i].isPreprocess) {
        count++;
      }
    }
    return count;
  }

  bool get needsConfirmation => steps.any((s) => s.needsConfirmation);

  ImageDecompositionTaskData update({
    Iterable<DecompositionStep>? steps,
    DecompositionDisposition? disposition,
    double? compositeCoverage,
  }) => ImageDecompositionTaskData(
    workspaceId: workspaceId,
    sourceDigest: sourceDigest,
    sourceName: sourceName,
    width: width,
    height: height,
    routeDigest: routeDigest,
    mode: mode,
    targets: targets,
    correction: correction,
    baseId: baseId,
    single: single,
    disposition: disposition ?? this.disposition,
    imageSize: imageSize,
    removeBgFirst: removeBgFirst,
    concurrency: concurrency,
    characterPreset: characterPreset,
    landmarks: landmarks,
    landmarksDetected: landmarksDetected,
    compositeCoverage: compositeCoverage ?? this.compositeCoverage,
    steps: steps ?? this.steps,
  );

  void _validate() {
    final digest = RegExp(r'^[0-9a-f]{64}$');
    final count = targets.length;
    final limit = switch (mode) {
      ImageProcessingMode.cutout => (1, 1),
      ImageProcessingMode.segment => (2, 8),
      ImageProcessingMode.layers => (4, 7),
      // Old documents can contain 17 ordinary parts. Keep those readable
      // and slot 16 addressable in single-part reruns. Cap new submissions
      // independently of this persisted slot range.
      ImageProcessingMode.characterParts => (1, maxEnabledCharacterParts + 1),
    };
    if (!digest.hasMatch(workspaceId) ||
        !digest.hasMatch(sourceDigest) ||
        !digest.hasMatch(routeDigest) ||
        width < 1 ||
        height < 1 ||
        (single ? count != 1 || initial : count < limit.$1 || count > limit.$2) ||
        steps.length != count) {
      throw const FormatException('Invalid image decomposition intent');
    }
    if (concurrency < 1 || concurrency > 3) {
      throw const FormatException('Invalid image decomposition concurrency');
    }
    if (compositeCoverage != null &&
        (!compositeCoverage!.isFinite || compositeCoverage! < 0 || compositeCoverage! > 1)) {
      throw const FormatException('Invalid image decomposition coverage');
    }
    final preprocessCount = targets.where((t) => t.isPreprocess).length;
    if (preprocessCount > 1 ||
        (preprocessCount > 0 &&
            (single ||
                mode != ImageProcessingMode.characterParts ||
                !removeBgFirst ||
                !targets.first.isPreprocess ||
                count < 2))) {
      throw const FormatException('Invalid image decomposition preprocess target');
    }
    for (final (i, target) in targets.indexed) {
      final step = steps[i];
      if ((!single && target.slot != i) ||
          target.slot < 0 ||
          target.slot >= limit.$2 ||
          target.isBackground != (mode == ImageProcessingMode.layers && target.slot == 0) ||
          (target.isPreprocess && mode != ImageProcessingMode.characterParts) ||
          (!target.isBackground && !target.isPreprocess && target.subject.trim().isEmpty) ||
          (target.zIndex != null && target.zIndex! < 0) ||
          (target.isBackground &&
              (target.removeSubjects.length < 3 ||
                  target.removeSubjects.length > 6 ||
                  (!single &&
                      !Iterable<int>.generate(count - 1).every(
                        (index) =>
                            target.removeSubjects.length == count - 1 &&
                            target.removeSubjects[index] == targets[index + 1].subject,
                      )))) ||
          target.pins.length > 8 ||
          (mode != ImageProcessingMode.cutout && target.pins.isNotEmpty) ||
          target.pins.any(
            (pin) =>
                !pin.x.isFinite ||
                !pin.y.isFinite ||
                pin.x < 0 ||
                pin.x > 1 ||
                pin.y < 0 ||
                pin.y > 1,
          ) ||
          step.slot != target.slot ||
          step.attempt < 0 ||
          (step.status == DecompositionStepStatus.skipped &&
              (!target.optional || step.output != null)) ||
          (step.status == DecompositionStepStatus.saved && step.output == null) ||
          (step.output != null && step.attempt < 1)) {
        throw const FormatException('Invalid image decomposition step');
      }
    }
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'workspaceId': workspaceId,
    'intent': {
      'sourceDigest': sourceDigest,
      'sourceName': sourceName,
      'width': width,
      'height': height,
      'routeDigest': routeDigest,
      'mode': mode.name,
      'imageSize': imageSize.apiValue,
      'removeBgFirst': removeBgFirst,
      if (concurrency != 1) 'concurrency': concurrency,
      if (characterPreset != null) 'characterPreset': characterPreset!.name,
      if (landmarks != null) 'landmarks': landmarks!.toJson(),
      if (landmarksDetected) 'landmarksDetected': true,
      'targets': [
        for (final target in targets)
          {
            'slot': target.slot,
            'subject': target.subject,
            'background': target.isBackground,
            'remove': target.removeSubjects,
            'pins': [
              for (final pin in target.pins) [pin.x, pin.y],
            ],
            if (target.role != null) 'role': target.role,
            if (target.zIndex != null) 'zIndex': target.zIndex,
            if (target.partKind != null) 'partKind': target.partKind!.name,
            if (target.promptOverride != null) 'promptOverride': target.promptOverride,
            if (target.optional) 'optional': target.optional,
            if (target.isPreprocess) 'preprocess': target.isPreprocess,
            if (target.depth != null) 'depth': target.depth,
            if (target.followHead != null) 'followHead': target.followHead,
            if (target.physicsWeight != null) 'physicsWeight': target.physicsWeight,
            if (target.meshCols != null) 'meshCols': target.meshCols,
            if (target.meshRows != null) 'meshRows': target.meshRows,
          },
      ],
      'correction': correction,
      'baseId': ?baseId,
      'single': single,
    },
    'steps': [for (final step in steps) step.toJson()],
    'disposition': disposition.name,
    if (compositeCoverage != null) 'compositeCoverage': compositeCoverage,
  };

  factory ImageDecompositionTaskData.fromJson(Map<String, dynamic> json) {
    final docVersion = json['version'];
    if (docVersion != 1 && docVersion != version) {
      throw const FormatException('Unsupported image decomposition task version');
    }
    final intent = json['intent'] as Map<String, dynamic>;
    final rawSize = intent['imageSize'] as String?;
    final rawConcurrency = intent['concurrency'];
    if (rawConcurrency != null && rawConcurrency is! int) {
      throw const FormatException('Invalid image decomposition concurrency');
    }
    final rawPreset = intent['characterPreset'] as String?;
    final rawLandmarks = intent['landmarks'];
    return ImageDecompositionTaskData(
      workspaceId: json['workspaceId'] as String,
      sourceDigest: intent['sourceDigest'] as String,
      sourceName: intent['sourceName'] as String,
      width: intent['width'] as int,
      height: intent['height'] as int,
      routeDigest: intent['routeDigest'] as String,
      mode: ImageProcessingMode.values.byName(intent['mode'] as String),
      imageSize: rawSize == null
          ? ImageProcessingSize.s2k
          : ImageProcessingSize.values.firstWhere(
              (s) => s.apiValue == rawSize || s.name == rawSize,
              orElse: () => throw const FormatException('Unsupported image size'),
            ),
      removeBgFirst: intent['removeBgFirst'] as bool? ?? false,
      concurrency: rawConcurrency as int? ?? 1,
      characterPreset: rawPreset == null ? null : CharacterPartPreset.values.byName(rawPreset),
      landmarks: rawLandmarks is Map<String, dynamic>
          ? CharacterLandmarks.fromJson(rawLandmarks)
          : null,
      landmarksDetected: intent['landmarksDetected'] as bool? ?? false,
      compositeCoverage: (json['compositeCoverage'] as num?)?.toDouble(),
      targets: [
        for (final raw in intent['targets'] as List) _targetFromJson(raw as Map<String, dynamic>),
      ],
      correction: intent['correction'] as String,
      baseId: intent['baseId'] as String?,
      single: intent['single'] as bool,
      disposition: DecompositionDisposition.values.byName(json['disposition'] as String),
      steps: [
        for (final step in json['steps'] as List)
          DecompositionStep.fromJson(step as Map<String, dynamic>),
      ],
    );
  }

  static ImageProcessingTarget _targetFromJson(Map<String, dynamic> target) {
    final rawKind = target['partKind'] as String?;
    return ImageProcessingTarget(
      slot: target['slot'] as int,
      subject: target['subject'] as String,
      isBackground: target['background'] as bool,
      removeSubjects: (target['remove'] as List).cast<String>(),
      pins: [
        for (final pin in target['pins'] as List)
          (x: (pin[0] as num).toDouble(), y: (pin[1] as num).toDouble()),
      ],
      role: target['role'] as String?,
      zIndex: target['zIndex'] as int?,
      partKind: rawKind == null ? null : CharacterPartKind.values.byName(rawKind),
      promptOverride: target['promptOverride'] as String?,
      optional: target['optional'] as bool? ?? false,
      isPreprocess: target['preprocess'] as bool? ?? false,
      depth: (target['depth'] as num?)?.toDouble(),
      followHead: (target['followHead'] as num?)?.toDouble(),
      physicsWeight: (target['physicsWeight'] as num?)?.toDouble(),
      meshCols: target['meshCols'] as int?,
      meshRows: target['meshRows'] as int?,
    );
  }
}
