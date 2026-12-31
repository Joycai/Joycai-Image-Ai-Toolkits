import 'dart:typed_data';

enum ImageProcessingMode { cutout, segment, layers, characterParts }

enum ImageProcessingSize {
  s1k('1K'),
  s2k('2K');

  const ImageProcessingSize(this.apiValue);
  final String apiValue;
}

enum CharacterPartPreset { detailed, light }

enum CharacterPartKind { cleanSource, amodal, extract, generatedDiff }

enum LayerQualityFlag { alignmentMismatch, interiorHole, positionDrift, lowCoverage }

const double kLayerLowCoverageThreshold = 0.85;

typedef CharacterPoint = ({double x, double y});
typedef CharacterRect = ({double x, double y, double w, double h});
typedef CharacterBrow = ({double x, double y, double w});

class LayerQualityReport {
  const LayerQualityReport({
    this.flags = const [],
    this.alignmentMae,
    this.interiorHoleRatio,
    this.interiorHolePixels,
    this.coverageRatio,
    this.centroid,
  });

  final List<LayerQualityFlag> flags;
  final double? alignmentMae;
  final double? interiorHoleRatio;
  final int? interiorHolePixels;
  final double? coverageRatio;
  final CharacterPoint? centroid;

  bool get hasWarnings => flags.isNotEmpty;

  Map<String, dynamic> toJson() => {
    if (flags.isNotEmpty) 'flags': [for (final f in flags) f.name],
    if (alignmentMae != null) 'alignmentMae': alignmentMae,
    if (interiorHoleRatio != null) 'interiorHoleRatio': interiorHoleRatio,
    if (interiorHolePixels != null) 'interiorHolePixels': interiorHolePixels,
    if (coverageRatio != null) 'coverageRatio': coverageRatio,
    if (centroid != null) 'centroid': {'x': centroid!.x, 'y': centroid!.y},
  };

  factory LayerQualityReport.fromJson(Map<String, dynamic> json) {
    final rawFlags = json['flags'];
    final flags = <LayerQualityFlag>[];
    if (rawFlags is List) {
      for (final raw in rawFlags) {
        if (raw is String) {
          for (final value in LayerQualityFlag.values) {
            if (value.name == raw) {
              flags.add(value);
              break;
            }
          }
        }
      }
    }
    final rawCentroid = json['centroid'];
    final centroid = rawCentroid is Map && rawCentroid['x'] is num && rawCentroid['y'] is num
        ? (x: (rawCentroid['x'] as num).toDouble(), y: (rawCentroid['y'] as num).toDouble())
        : null;
    return LayerQualityReport(
      flags: List.unmodifiable(flags),
      alignmentMae: (json['alignmentMae'] as num?)?.toDouble(),
      interiorHoleRatio: (json['interiorHoleRatio'] as num?)?.toDouble(),
      interiorHolePixels: json['interiorHolePixels'] as int?,
      coverageRatio: (json['coverageRatio'] as num?)?.toDouble(),
      centroid: centroid,
    );
  }
}

class CharacterLandmarks {
  const CharacterLandmarks({
    required this.headPivot,
    required this.headCenter,
    required this.faceRadius,
    required this.leftEye,
    required this.rightEye,
    required this.mouth,
    required this.leftBrow,
    required this.rightBrow,
    required this.leftCheek,
    required this.rightCheek,
    required this.bustCenter,
    required this.hairRootL,
    required this.hairRootR,
    required this.bangsRoot,
  });

  factory CharacterLandmarks.defaults() => const CharacterLandmarks(
    headPivot: (x: 0.5, y: 0.52),
    headCenter: (x: 0.5, y: 0.36),
    faceRadius: (rx: 0.145, ry: 0.155),
    leftEye: (x: 0.425, y: 0.365, w: 0.088, h: 0.056),
    rightEye: (x: 0.575, y: 0.365, w: 0.088, h: 0.056),
    mouth: (x: 0.5, y: 0.455, w: 0.06, h: 0.036),
    leftBrow: (x: 0.425, y: 0.315, w: 0.082),
    rightBrow: (x: 0.575, y: 0.315, w: 0.082),
    leftCheek: (x: 0.395, y: 0.415),
    rightCheek: (x: 0.605, y: 0.415),
    bustCenter: (x: 0.5, y: 0.69, w: 0.3, h: 0.2),
    hairRootL: (x: 0.32, y: 0.19),
    hairRootR: (x: 0.68, y: 0.19),
    bangsRoot: (x: 0.5, y: 0.15),
  );

  final CharacterPoint headPivot;
  final CharacterPoint headCenter;
  final ({double rx, double ry}) faceRadius;
  final CharacterRect leftEye;
  final CharacterRect rightEye;
  final CharacterRect mouth;
  final CharacterBrow leftBrow;
  final CharacterBrow rightBrow;
  final CharacterPoint leftCheek;
  final CharacterPoint rightCheek;
  final CharacterRect bustCenter;
  final CharacterPoint hairRootL;
  final CharacterPoint hairRootR;
  final CharacterPoint bangsRoot;

  static double _clamp(Object? value, double min, double max, double fallback) {
    if (value is num && value.isFinite) {
      return value.toDouble().clamp(min, max);
    }
    return fallback;
  }

  static CharacterPoint _point(Object? raw, CharacterPoint fallback) {
    final map = raw is Map ? raw : null;
    return (
      x: _clamp(map?['x'], 0.02, 0.98, fallback.x),
      y: _clamp(map?['y'], 0.02, 0.98, fallback.y),
    );
  }

  static CharacterRect _rect(
    Object? raw,
    CharacterRect fallback, {
    required double minW,
    required double maxW,
    required double minH,
    required double maxH,
  }) {
    final map = raw is Map ? raw : null;
    return (
      x: _clamp(map?['x'], 0.02, 0.98, fallback.x),
      y: _clamp(map?['y'], 0.02, 0.98, fallback.y),
      w: _clamp(map?['w'], minW, maxW, fallback.w),
      h: _clamp(map?['h'], minH, maxH, fallback.h),
    );
  }

  static CharacterBrow _brow(Object? raw, CharacterBrow fallback) {
    final map = raw is Map ? raw : null;
    return (
      x: _clamp(map?['x'], 0.02, 0.98, fallback.x),
      y: _clamp(map?['y'], 0.02, 0.98, fallback.y),
      w: _clamp(map?['w'], 0.02, 0.2, fallback.w),
    );
  }

  factory CharacterLandmarks.fromJson(Map<String, dynamic> json) {
    final d = CharacterLandmarks.defaults();
    final radius = json['faceRadius'] is Map ? json['faceRadius'] as Map : null;
    return CharacterLandmarks(
      headPivot: _point(json['headPivot'], d.headPivot),
      headCenter: _point(json['headCenter'], d.headCenter),
      faceRadius: (
        rx: _clamp(radius?['rx'], 0.04, 0.35, d.faceRadius.rx),
        ry: _clamp(radius?['ry'], 0.04, 0.35, d.faceRadius.ry),
      ),
      leftEye: _rect(json['leftEye'], d.leftEye, minW: 0.02, maxW: 0.22, minH: 0.012, maxH: 0.16),
      rightEye: _rect(
        json['rightEye'],
        d.rightEye,
        minW: 0.02,
        maxW: 0.22,
        minH: 0.012,
        maxH: 0.16,
      ),
      mouth: _rect(json['mouth'], d.mouth, minW: 0.015, maxW: 0.18, minH: 0.01, maxH: 0.12),
      leftBrow: _brow(json['leftBrow'], d.leftBrow),
      rightBrow: _brow(json['rightBrow'], d.rightBrow),
      leftCheek: _point(json['leftCheek'], d.leftCheek),
      rightCheek: _point(json['rightCheek'], d.rightCheek),
      bustCenter: _rect(
        json['bustCenter'],
        d.bustCenter,
        minW: 0.1,
        maxW: 0.55,
        minH: 0.08,
        maxH: 0.4,
      ),
      hairRootL: _point(json['hairRootL'], d.hairRootL),
      hairRootR: _point(json['hairRootR'], d.hairRootR),
      bangsRoot: _point(json['bangsRoot'], d.bangsRoot),
    );
  }

  Map<String, dynamic> toJson() => {
    'headPivot': {'x': headPivot.x, 'y': headPivot.y},
    'headCenter': {'x': headCenter.x, 'y': headCenter.y},
    'faceRadius': {'rx': faceRadius.rx, 'ry': faceRadius.ry},
    'leftEye': {'x': leftEye.x, 'y': leftEye.y, 'w': leftEye.w, 'h': leftEye.h},
    'rightEye': {'x': rightEye.x, 'y': rightEye.y, 'w': rightEye.w, 'h': rightEye.h},
    'mouth': {'x': mouth.x, 'y': mouth.y, 'w': mouth.w, 'h': mouth.h},
    'leftBrow': {'x': leftBrow.x, 'y': leftBrow.y, 'w': leftBrow.w},
    'rightBrow': {'x': rightBrow.x, 'y': rightBrow.y, 'w': rightBrow.w},
    'leftCheek': {'x': leftCheek.x, 'y': leftCheek.y},
    'rightCheek': {'x': rightCheek.x, 'y': rightCheek.y},
    'bustCenter': {'x': bustCenter.x, 'y': bustCenter.y, 'w': bustCenter.w, 'h': bustCenter.h},
    'hairRootL': {'x': hairRootL.x, 'y': hairRootL.y},
    'hairRootR': {'x': hairRootR.x, 'y': hairRootR.y},
    'bangsRoot': {'x': bangsRoot.x, 'y': bangsRoot.y},
  };
}

/// Preprocessing the source, when requested, occupies a separate slot.
const maxEnabledCharacterParts = 16;

class CharacterPartDraft {
  const CharacterPartDraft({
    this.id,
    required this.role,
    required this.name,
    required this.zIndex,
    required this.partKind,
    this.enabled = true,
    this.optional = false,
    this.customInstruction = '',
    this.isCustom = false,
    this.depth = 0,
    this.followHead = 1,
    this.physicsWeight = 0,
    this.meshCols = 12,
    this.meshRows = 12,
  });

  final String? id;
  final String role;
  final String name;
  final int zIndex;
  final CharacterPartKind partKind;
  final bool enabled;
  final bool optional;
  final String customInstruction;
  final bool isCustom;
  final double depth;
  final double followHead;
  final double physicsWeight;
  final int meshCols;
  final int meshRows;

  CharacterPartDraft copyWith({
    String? id,
    String? role,
    String? name,
    int? zIndex,
    CharacterPartKind? partKind,
    bool? enabled,
    bool? optional,
    String? customInstruction,
    bool? isCustom,
    double? depth,
    double? followHead,
    double? physicsWeight,
    int? meshCols,
    int? meshRows,
  }) => CharacterPartDraft(
    id: id ?? this.id,
    role: role ?? this.role,
    name: name ?? this.name,
    zIndex: zIndex ?? this.zIndex,
    partKind: partKind ?? this.partKind,
    enabled: enabled ?? this.enabled,
    optional: optional ?? this.optional,
    customInstruction: customInstruction ?? this.customInstruction,
    isCustom: isCustom ?? this.isCustom,
    depth: depth ?? this.depth,
    followHead: followHead ?? this.followHead,
    physicsWeight: physicsWeight ?? this.physicsWeight,
    meshCols: meshCols ?? this.meshCols,
    meshRows: meshRows ?? this.meshRows,
  );
}

typedef ImageProcessingPin = ({double x, double y});

class ImageProcessingModel {
  const ImageProcessingModel({
    required this.id,
    required this.model,
    required this.channel,
    required this.modes,
  });

  final int id;
  final String model;
  final String channel;
  final Set<ImageProcessingMode> modes;
}

/// A snapshot, so a rerun never reads a changed file from the same path.
class ImageProcessingSource {
  final String path;
  final String name;
  final int width;
  final int height;
  final Uint8List png;
  final bool hasTransparency;

  ImageProcessingSource({
    required this.path,
    required this.name,
    required this.width,
    required this.height,
    required Uint8List png,
    this.hasTransparency = false,
  }) : png = png.asUnmodifiableView();
}

/// The unit sent to the model and the identity used to apply a candidate.
class ImageProcessingTarget {
  final int slot;
  final String subject;
  final bool isBackground;
  final List<String> removeSubjects;
  final List<ImageProcessingPin> pins;
  final String? role;
  final int? zIndex;
  final CharacterPartKind? partKind;
  final String? promptOverride;
  final bool optional;
  final bool isPreprocess;
  final double? depth;
  final double? followHead;
  final double? physicsWeight;
  final int? meshCols;
  final int? meshRows;

  ImageProcessingTarget({
    required this.slot,
    required this.subject,
    this.isBackground = false,
    Iterable<String> removeSubjects = const [],
    Iterable<ImageProcessingPin> pins = const [],
    this.role,
    this.zIndex,
    this.partKind,
    this.promptOverride,
    this.optional = false,
    this.isPreprocess = false,
    this.depth,
    this.followHead,
    this.physicsWeight,
    this.meshCols,
    this.meshRows,
  }) : removeSubjects = List.unmodifiable(removeSubjects),
       pins = List.unmodifiable(pins);
}

class ImageProcessingResult {
  final ImageProcessingTarget target;
  final Uint8List png;
  final int version;
  final LayerQualityReport? quality;

  ImageProcessingResult({
    required this.target,
    required Uint8List png,
    required this.version,
    this.quality,
  }) : png = png.asUnmodifiableView();
}

enum ImageProcessingFailure implements Exception {
  invalidSource,
  invalidImage,
  invalidAlpha,
  misaligned,
}

class CharacterVisionModel {
  const CharacterVisionModel({required this.id, required this.model, required this.channel});

  final int id;
  final String model;
  final String channel;
}

class CharacterAnalysisResult {
  const CharacterAnalysisResult({
    required this.landmarks,
    required this.hasTwinTails,
    required this.hasLongBackHair,
    required this.detected,
  });

  factory CharacterAnalysisResult.fallback() => CharacterAnalysisResult(
    landmarks: CharacterLandmarks.defaults(),
    hasTwinTails: true,
    hasLongBackHair: true,
    detected: false,
  );

  final CharacterLandmarks landmarks;
  final bool hasTwinTails;
  final bool hasLongBackHair;
  final bool detected;
}
