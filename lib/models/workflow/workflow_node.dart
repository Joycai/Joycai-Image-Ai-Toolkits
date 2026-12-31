import 'workflow_port.dart';

/// Immutable node definition inside a [WorkflowDocument].
///
/// Pure Dart — no Flutter imports.
class WorkflowNode {
  WorkflowNode({
    required this.id,
    required this.type,
    required this.title,
    required this.x,
    required this.y,
    this.enabled = true,
    Map<String, dynamic> config = const {},
  }) : config = Map<String, dynamic>.unmodifiable(_normalizeConfig(type, config));

  final String id;
  final WorkflowNodeType type;
  final String title;
  final double x;
  final double y;
  final bool enabled;
  final Map<String, dynamic> config;

  List<WorkflowPortSpec> get inputPorts => workflowInputPortsOf(type);
  List<WorkflowPortSpec> get outputPorts => workflowOutputPortsOf(type);

  String _str(String key, [String fallback = '']) =>
      config[key] is String ? config[key] as String : fallback;

  // ── ImageInput getters ───────────────────────────────────────────────────
  String get imagePath => _str('imagePath');
  String get imageFilenameHint => _str('imageFilenameHint');
  String get roleLabel => _str('roleLabel');

  // ── TextInput getters ────────────────────────────────────────────────────
  String get text => _str('text');

  // ── PromptMerge getters ──────────────────────────────────────────────────
  WorkflowPromptMergeSeparator get promptMergeSeparatorMode {
    final raw = config['separatorMode']?.toString();
    return WorkflowPromptMergeSeparator.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => WorkflowPromptMergeSeparator.doubleNewline,
    );
  }

  String get promptMergeCustomSeparator => _str('customSeparator');

  String get promptMergeResolvedSeparator => switch (promptMergeSeparatorMode) {
    WorkflowPromptMergeSeparator.doubleNewline => '\n\n',
    WorkflowPromptMergeSeparator.newline => '\n',
    WorkflowPromptMergeSeparator.comma => ', ',
    WorkflowPromptMergeSeparator.space => ' ',
    WorkflowPromptMergeSeparator.custom => promptMergeCustomSeparator,
  };

  String get inlinePromptA => _str('inlinePromptA');
  String get inlinePromptB => _str('inlinePromptB');

  /// Deterministic helper that trims and joins two prompt texts using [separator].
  static String mergePromptTexts(String promptA, String promptB, String separator) {
    final a = promptA.trim();
    final b = promptB.trim();
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    return '$a$separator$b';
  }

  // ── ImageMux getters ─────────────────────────────────────────────────────
  /// Optional per-incoming-edge role annotations keyed by `edge.id`.
  Map<String, String> get muxRoleNotes {
    final raw = config['roleNotes'];
    if (raw is! Map) return const {};
    return Map<String, String>.unmodifiable({
      for (final entry in raw.entries) entry.key.toString(): entry.value?.toString() ?? '',
    });
  }

  // ── ImageProcess getters ─────────────────────────────────────────────────
  WorkflowImageProcessOperation get processOperation {
    final raw = config['operation']?.toString();
    return WorkflowImageProcessOperation.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => WorkflowImageProcessOperation.cutout,
    );
  }

  String get processImageSize => processOperation.resolveSize(_str('imageSize'));
  String get processSubject => _str('subject');

  List<String> get processSubjects {
    final raw = config['subjects'];
    if (raw is! List) return const [];
    return List<String>.unmodifiable([
      for (final item in raw)
        if (item.toString().trim().isNotEmpty) item.toString().trim(),
    ]);
  }

  String get processCorrection => _str('correction');

  // ── Shared model getters (LlmPrompt / ImageGenerate / ImageProcess) ──────
  int? get modelDbId {
    final raw = config['modelDbId'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return null;
  }

  String get modelIdFallback => _str('modelIdFallback');

  // ── LlmPrompt getters ────────────────────────────────────────────────────
  /// `'direct'` (single-shot low-latency) or `'agent'` (`PromptOptimizerAgent`).
  String get llmMode => config['mode'] == 'direct' ? 'direct' : 'agent';
  String get systemPrompt => _str('systemPrompt');
  bool get useKnowledgeBase => config['useKnowledgeBase'] == true;

  /// Defaults to `true` per confirmed Phase 1 decision: prevent accidental
  /// downstream multi-model image spend before user prompt review.
  bool get pauseForReview => config['pauseForReview'] is bool ? config['pauseForReview'] : true;
  String get inlineInstruction => _str('inlineInstruction');
  String get manualPromptOverride => _str('manualPromptOverride');
  bool get lockOverride => config['lockOverride'] == true;

  // ── ImageGenerate getters ────────────────────────────────────────────────
  Map<String, String> get generationParams {
    final raw = config['params'];
    if (raw is! Map) return const {};
    return Map<String, String>.unmodifiable({
      for (final entry in raw.entries) entry.key.toString(): entry.value?.toString() ?? '',
    });
  }

  bool get useStream => config['useStream'] is bool ? config['useStream'] : true;
  String get alias => _str('alias');
  String get inlinePrompt => _str('inlinePrompt');

  // ── OutputPreview getters ────────────────────────────────────────────────
  bool get autoSaveToGallery =>
      config['autoSaveToGallery'] is bool ? config['autoSaveToGallery'] : true;

  static Map<String, dynamic> _normalizeConfig(WorkflowNodeType type, Map<String, dynamic> raw) {
    final copy = <String, dynamic>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is Map) {
        copy[entry.key] = Map<String, dynamic>.unmodifiable({
          for (final sub in value.entries) sub.key.toString(): sub.value,
        });
      } else if (value is List) {
        copy[entry.key] = List<dynamic>.unmodifiable(value);
      } else {
        copy[entry.key] = value;
      }
    }
    if (type == WorkflowNodeType.promptMerge) {
      copy.putIfAbsent('separatorMode', () => WorkflowPromptMergeSeparator.doubleNewline.name);
    } else if (type == WorkflowNodeType.imageMux) {
      copy.putIfAbsent('roleNotes', () => const <String, String>{});
    } else if (type == WorkflowNodeType.llmPrompt) {
      copy.putIfAbsent('mode', () => 'agent');
      copy.putIfAbsent('pauseForReview', () => true);
      copy.putIfAbsent('useKnowledgeBase', () => false);
      copy.putIfAbsent('lockOverride', () => false);
    } else if (type == WorkflowNodeType.imageGenerate) {
      copy.putIfAbsent('useStream', () => true);
      copy.putIfAbsent('params', () => const <String, String>{});
    } else if (type == WorkflowNodeType.imageProcess) {
      copy.putIfAbsent('operation', () => WorkflowImageProcessOperation.cutout.name);
      copy.putIfAbsent('imageSize', () => WorkflowImageProcessOperation.defaultSize);
      copy.putIfAbsent('subjects', () => const <String>[]);
    } else if (type == WorkflowNodeType.outputPreview) {
      copy.putIfAbsent('autoSaveToGallery', () => true);
    }
    return copy;
  }

  WorkflowNode copyWith({
    String? id,
    WorkflowNodeType? type,
    String? title,
    double? x,
    double? y,
    bool? enabled,
    Map<String, dynamic>? config,
  }) => WorkflowNode(
    id: id ?? this.id,
    type: type ?? this.type,
    title: title ?? this.title,
    x: x ?? this.x,
    y: y ?? this.y,
    enabled: enabled ?? this.enabled,
    config: config ?? this.config,
  );

  WorkflowNode withConfigPatch(Map<String, dynamic> patch) {
    final next = <String, dynamic>{...config};
    for (final entry in patch.entries) {
      if (entry.value == null) {
        next.remove(entry.key);
      } else {
        next[entry.key] = entry.value;
      }
    }
    return copyWith(config: next);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'x': x,
    'y': y,
    'enabled': enabled,
    'config': _deepMutable(config),
  };

  factory WorkflowNode.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? WorkflowNodeType.textInput.name;
    final type = WorkflowNodeType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => WorkflowNodeType.textInput,
    );
    final rawConfig = json['config'];
    return WorkflowNode(
      id: json['id']?.toString() ?? '',
      type: type,
      title: json['title']?.toString() ?? '',
      x: json['x'] is num ? (json['x'] as num).toDouble() : 0,
      y: json['y'] is num ? (json['y'] as num).toDouble() : 0,
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      config: rawConfig is Map ? Map<String, dynamic>.from(rawConfig) : const {},
    );
  }

  static dynamic _deepMutable(dynamic value) {
    if (value is Map) {
      return {for (final e in value.entries) e.key.toString(): _deepMutable(e.value)};
    }
    if (value is List) {
      return [for (final item in value) _deepMutable(item)];
    }
    return value;
  }
}
