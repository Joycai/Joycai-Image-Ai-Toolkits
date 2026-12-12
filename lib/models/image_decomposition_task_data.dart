import 'image_processing.dart';

enum DecompositionStepStatus { waiting, sending, saved, failed, unknown, missing }

enum DecompositionDisposition { open, adopted, discarded }

class DecompositionStep {
  const DecompositionStep(
    this.slot, {
    this.status = DecompositionStepStatus.waiting,
    this.attempt = 0,
    this.output,
    this.error,
  });

  final int slot;
  final DecompositionStepStatus status;
  final int attempt;

  /// Relative to the application's decomposition directory.
  final String? output;
  final String? error;

  bool get needsConfirmation =>
      status == DecompositionStepStatus.sending ||
      status == DecompositionStepStatus.unknown ||
      status == DecompositionStepStatus.missing ||
      const {'invalidImage', 'invalidAlpha', 'misaligned', 'contentBlocked'}.contains(error);

  Map<String, dynamic> toJson() => {
    'slot': slot,
    'status': status.name,
    'attempt': attempt,
    'output': ?output,
    'error': ?error,
  };

  factory DecompositionStep.fromJson(Map<String, dynamic> json) => DecompositionStep(
    json['slot'] as int,
    status: DecompositionStepStatus.values.byName(json['status'] as String),
    attempt: json['attempt'] as int,
    output: json['output'] as String?,
    error: json['error'] as String?,
  );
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
    Iterable<DecompositionStep>? steps,
  }) : targets = List.unmodifiable(targets),
       steps = List.unmodifiable(steps ?? targets.map((t) => DecompositionStep(t.slot))) {
    _validate();
  }

  static const key = 'imageDecomposition';
  static const version = 1;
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
  final List<DecompositionStep> steps;

  bool get initial => baseId == null;
  int get completed => steps.where((s) => s.status == DecompositionStepStatus.saved).length;
  bool get needsConfirmation => steps.any((s) => s.needsConfirmation);

  ImageDecompositionTaskData update({
    Iterable<DecompositionStep>? steps,
    DecompositionDisposition? disposition,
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
    steps: steps ?? this.steps,
  );

  void _validate() {
    final digest = RegExp(r'^[0-9a-f]{64}$');
    final count = targets.length;
    final limit = switch (mode) {
      ImageProcessingMode.cutout => (1, 1),
      ImageProcessingMode.segment => (2, 8),
      ImageProcessingMode.layers => (4, 7),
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
    for (final (i, target) in targets.indexed) {
      final step = steps[i];
      if ((!single && target.slot != i) ||
          target.slot < 0 ||
          target.slot >= limit.$2 ||
          target.isBackground != (mode == ImageProcessingMode.layers && target.slot == 0) ||
          (!target.isBackground && target.subject.trim().isEmpty) ||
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
          },
      ],
      'correction': correction,
      'baseId': ?baseId,
      'single': single,
    },
    'steps': [for (final step in steps) step.toJson()],
    'disposition': disposition.name,
  };

  factory ImageDecompositionTaskData.fromJson(Map<String, dynamic> json) {
    if (json['version'] != version) {
      throw const FormatException('Unsupported image decomposition task version');
    }
    final intent = json['intent'] as Map<String, dynamic>;
    return ImageDecompositionTaskData(
      workspaceId: json['workspaceId'] as String,
      sourceDigest: intent['sourceDigest'] as String,
      sourceName: intent['sourceName'] as String,
      width: intent['width'] as int,
      height: intent['height'] as int,
      routeDigest: intent['routeDigest'] as String,
      mode: ImageProcessingMode.values.byName(intent['mode'] as String),
      targets: [
        for (final target in intent['targets'] as List)
          ImageProcessingTarget(
            slot: target['slot'] as int,
            subject: target['subject'] as String,
            isBackground: target['background'] as bool,
            removeSubjects: (target['remove'] as List).cast<String>(),
            pins: [
              for (final pin in target['pins'] as List)
                (x: (pin[0] as num).toDouble(), y: (pin[1] as num).toDouble()),
            ],
          ),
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
}
