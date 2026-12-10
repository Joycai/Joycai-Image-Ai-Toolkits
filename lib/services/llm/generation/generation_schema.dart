import '../image_size_rules.dart';
import '../model_capabilities.dart';
import '../protocols/generation_contract.dart';
import '../vendors/vendor_profile.dart';
import 'generation_param.dart';
import 'generation_value.dart';

enum GenerationOperation {
  textImage,
  editImage,
  subjectImage,
  layers,
  transparent,
  upscale,
  textVideo,
  firstFrame,
  firstLastFrame,
  referenceVideo,
  editVideo,
  extendVideo,
}

enum GenerationMediaRole {
  sourceVideo,
  source,
  reference,
  firstFrame,
  lastFrame,
  referenceVideo,
  referenceAudio,
}

enum GenerationFieldState { active, inactive, fixed }

class GenerationMedia {
  const GenerationMedia(this.role, this.path);
  final GenerationMediaRole role;
  final String path;

  Map<String, dynamic> toJson() => {'role': role.name, 'path': path};

  factory GenerationMedia.fromJson(Map<String, dynamic> json) => GenerationMedia(
    GenerationMediaRole.values.byName(json['role'] as String),
    json['path'] as String,
  );
}

class GenerationDiagnostic {
  const GenerationDiagnostic(this.code, {this.field, this.count});
  final String code;
  final String? field;
  final int? count;
}

/// An effective contract receives an already resolved wire, never routes.
class GenerationSchema {
  GenerationSchema({
    required this.protocol,
    required this.capabilities,
    required this.profileId,
    this.configurationDiagnostics = const [],
  }) : params = List.unmodifiable([
         for (final spec
             in capabilities.isVideoGenerator ? capabilities.videoParams : capabilities.imageParams)
           GenerationParam(spec),
       ]);

  final WireProtocol? protocol;
  final ModelCapabilities capabilities;
  final String profileId;
  final List<GenerationParam> params;
  final List<GenerationDiagnostic> configurationDiagnostics;
  static const version = 1;
  static final semanticKeys = Set<String>.unmodifiable({
    for (final caps in ModelCapabilities.profiles.values)
      for (final param in [...caps.imageParams, ...caps.videoParams]) param.key,
  });

  bool get isVideo => capabilities.isVideoGenerator;
  GenerationProtocolContract get contract =>
      (protocol == WireProtocol.xaiVideos ? capabilities.nativeVideoContract : null) ??
      GenerationProtocolContract.forWire(protocol);
  bool get supportsLastFrame => isVideo && contract.lastFrame;
  bool get exclusiveFrames => contract.exclusiveFrames;

  GenerationOperation operation(Map<String, GenerationValue> values, List<GenerationMedia> media) {
    final mode = values['imageTask']?.value;
    if (mode == 'layers') return GenerationOperation.layers;
    if (mode == 'transparent') return GenerationOperation.transparent;
    if (mode == 'upscale') return GenerationOperation.upscale;
    if (!isVideo) {
      if (media.isEmpty) return GenerationOperation.textImage;
      return contract.subjectReferences
          ? GenerationOperation.subjectImage
          : GenerationOperation.editImage;
    }
    if (values['videoTask']?.value == 'edit') return GenerationOperation.editVideo;
    if (values['videoTask']?.value == 'extend') return GenerationOperation.extendVideo;
    if (media.any((m) => m.role == GenerationMediaRole.lastFrame)) {
      return GenerationOperation.firstLastFrame;
    }
    if (media.any((m) => m.role == GenerationMediaRole.firstFrame)) {
      return GenerationOperation.firstFrame;
    }
    return media.isEmpty ? GenerationOperation.textVideo : GenerationOperation.referenceVideo;
  }

  GenerationFieldState fieldState(
    String key,
    GenerationOperation operation, [
    Map<String, GenerationValue> values = const {},
  ]) {
    if (key == 'extendDirection' &&
        (operation != GenerationOperation.extendVideo || contract.videoExtend == null)) {
      return GenerationFieldState.inactive;
    }
    if (key == 'seconds' &&
        ((operation == GenerationOperation.editVideo &&
                contract.videoEdit?.durationEditable == false) ||
            (operation == GenerationOperation.extendVideo &&
                contract.videoExtend?.durationSemantics ==
                    VideoExtendDurationSemantics.fixedIncrement))) {
      return GenerationFieldState.inactive;
    }
    if (key == 'aspectRatio') {
      final policy = aspectPolicyFor(operation);
      if (policy == VideoAspectPolicy.fixedAdaptive) return GenerationFieldState.fixed;
      if (policy == VideoAspectPolicy.inherited) return GenerationFieldState.inactive;
    }
    if (key == 'aspectRatio' &&
        contract.frameRatioAdaptive &&
        (operation == GenerationOperation.firstFrame ||
            operation == GenerationOperation.firstLastFrame)) {
      return GenerationFieldState.fixed;
    }
    if (capabilities.imageRequestShape == ImageRequestShape.dashscopeWan &&
        key == 'imageThinking' &&
        operation != GenerationOperation.textImage) {
      return GenerationFieldState.inactive;
    }
    if ((key == 'promptExtendMode' || key == 'imageThinking') &&
        values['promptExtend']?.value == false) {
      return GenerationFieldState.inactive;
    }
    if (key == 'outputCompression' && !['jpeg', 'webp'].contains(values['outputFormat']?.value)) {
      return GenerationFieldState.inactive;
    }
    if (operation == GenerationOperation.layers && key == 'aspectRatio') {
      return GenerationFieldState.inactive;
    }
    // Upscale keeps the source's composition: the ratio is never sent, and
    // the form says so where the control would be. Thinking and group count
    // have no meaning for a resample of the source.
    if (operation == GenerationOperation.upscale &&
        (key == 'aspectRatio' ||
            key == 'thinkingLevel' ||
            key == 'imageThinking' ||
            key == 'maxImages')) {
      return GenerationFieldState.inactive;
    }
    if ((operation == GenerationOperation.layers || operation == GenerationOperation.transparent) &&
        key == 'maxImages') {
      return GenerationFieldState.inactive;
    }
    if (operation == GenerationOperation.transparent && key == 'outputFormat') {
      return GenerationFieldState.fixed;
    }
    return GenerationFieldState.active;
  }

  /// The options [spec] offers under [operation], where the operation narrows
  /// them: upscale's target is a tier above the source, so `not_set` (the
  /// source's own size) and 1K (a downscale) are not offers. The form renders
  /// this list and [effective] corrects a parked value into it, so what the
  /// control shows and what the request carries cannot disagree.
  List<ParamOption> optionsFor(ParamSpec spec, GenerationOperation operation) =>
      operation == GenerationOperation.upscale && spec.key == 'imageSize'
      ? const [ParamOption('2K'), ParamOption('4K'), ParamOption('8K')]
      : spec.options;

  Map<String, GenerationValue> effective(
    Map<String, GenerationValue> draft,
    GenerationOperation operation,
  ) => {
    for (final param in params)
      if (fieldState(param.key, operation, draft) != GenerationFieldState.inactive)
        param.key: fieldState(param.key, operation, draft) == GenerationFieldState.fixed
            ? fixedValue(param.key)
            : _operationValue(
                param,
                draft[param.key] ?? defaultValueFor(param.key, operation),
                operation,
              ),
  };

  GenerationValue _operationValue(
    GenerationParam param,
    GenerationValue value,
    GenerationOperation operation,
  ) {
    final options = optionsFor(param.legacy, operation);
    if (options.length != param.legacy.options.length &&
        !options.any((o) => o.value == value.value)) {
      return param.decode(defaultStringFor(param.legacy, operation));
    }
    return value;
  }

  GenerationValue fixedValue(String key) =>
      GenerationValue(GenerationValueKind.choice, key == 'aspectRatio' ? 'adaptive' : 'png');

  Map<String, dynamic> legacyOptions(Map<String, GenerationValue> values) => {
    for (final param in params)
      if (values[param.key] case final value?) param.key: param.encode(value),
  };

  VideoAspectPolicy? aspectPolicyFor(GenerationOperation operation) => switch (operation) {
    GenerationOperation.editVideo => contract.videoEdit?.aspectPolicy,
    GenerationOperation.extendVideo => contract.videoExtend?.aspectPolicy,
    _ => null,
  };

  String defaultStringFor(ParamSpec spec, GenerationOperation operation) {
    if (spec.key == 'seconds') {
      final duration = switch (operation) {
        GenerationOperation.editVideo => contract.videoEdit?.defaultDuration,
        GenerationOperation.extendVideo => contract.videoExtend?.defaultDuration,
        _ => null,
      };
      if (duration != null) return duration;
    }
    if (spec.key == 'aspectRatio' &&
        [
          VideoAspectPolicy.recommendedAdaptive,
          VideoAspectPolicy.fixedAdaptive,
        ].contains(aspectPolicyFor(operation))) {
      return 'adaptive';
    }
    // Upscale targets a tier above the source by definition; 1K would be a
    // downscale. The source's own size is not an option here.
    if (spec.key == 'imageSize' && operation == GenerationOperation.upscale) {
      return '2K';
    }
    return spec.defaultValue;
  }

  GenerationValue defaultValueFor(String key, GenerationOperation operation) {
    final param = params.firstWhere((p) => p.key == key);
    return param.decode(defaultStringFor(param.legacy, operation));
  }

  Map<String, GenerationValue> readLegacy(Map<String, dynamic> options) => {
    for (final param in params)
      param.key: options[param.key] == null
          ? defaultValueFor(
              param.key,
              operation({
                if (options['videoTask'] case final String mode)
                  'videoTask': GenerationValue(GenerationValueKind.choice, mode),
              }, const []),
            )
          : param.decode(options[param.key].toString()),
  };

  /// Prompt presence and length are independent of the chosen input mode.
  bool allowsEmptyPrompt(List<GenerationMedia> media, {GenerationOperation? operation}) =>
      operation == GenerationOperation.upscale ||
      (!(operation == GenerationOperation.editVideo &&
              contract.videoEdit?.promptRequired == true) &&
          !(operation == GenerationOperation.extendVideo &&
              contract.videoExtend?.promptRequired == true) &&
          contract.promptOptionalWithMedia &&
          media.isNotEmpty);

  List<GenerationDiagnostic> validatePrompt(
    String prompt, [
    List<GenerationMedia> media = const [],
    GenerationOperation? operation,
  ]) {
    // Upscale sends the source alone; a parked prompt never reaches the wire,
    // so neither its absence nor its length is a diagnostic.
    if (operation == GenerationOperation.upscale) return const [];
    final limit = contract.promptMaxCharacters;
    return [
      if ((contract.promptRequired ||
              (operation == GenerationOperation.editVideo &&
                  contract.videoEdit?.promptRequired == true) ||
              (operation == GenerationOperation.extendVideo &&
                  contract.videoExtend?.promptRequired == true)) &&
          prompt.trim().isEmpty &&
          !allowsEmptyPrompt(media, operation: operation))
        const GenerationDiagnostic('promptRequired'),
      if (limit != null && prompt.runes.length > limit)
        GenerationDiagnostic('promptTooLong', count: limit),
    ];
  }

  List<GenerationDiagnostic> validate(
    Map<String, GenerationValue> values,
    List<GenerationMedia> media,
  ) {
    final diagnostics = <GenerationDiagnostic>[...configurationDiagnostics];
    if (media.isNotEmpty &&
        capabilities.imageRequestShape == ImageRequestShape.dashscopeWan &&
        dashscopeEditSizeTooLarge(values['imageSize']?.value?.toString())) {
      diagnostics.add(const GenerationDiagnostic('wanEditSize', field: 'imageSize'));
    }
    if (media.isNotEmpty &&
        values['promptExtendMode']?.value == 'agent' &&
        values['promptExtend']?.value != false) {
      diagnostics.add(const GenerationDiagnostic('agentTextOnly', field: 'promptExtendMode'));
    }
    for (final param in params) {
      if (fieldState(param.key, operation(values, media), values) == GenerationFieldState.fixed) {
        continue;
      }
      if (values[param.key] case final value?) {
        if (!param.accepts(value)) {
          diagnostics.add(GenerationDiagnostic('invalidParameter', field: param.key));
        }
      }
    }
    if (values['background']?.value == 'transparent' && values['outputFormat']?.value == 'jpeg') {
      diagnostics.add(const GenerationDiagnostic('transparentJpeg', field: 'outputFormat'));
    }
    final first = media.where((m) => m.role == GenerationMediaRole.firstFrame).length;
    final last = media.where((m) => m.role == GenerationMediaRole.lastFrame).length;
    final sources = media.where((m) => m.role == GenerationMediaRole.sourceVideo).length;
    final videos =
        sources + media.where((m) => m.role == GenerationMediaRole.referenceVideo).length;
    final operationKind = operation(values, media);
    final editing = operationKind == GenerationOperation.editVideo;
    final extending = operationKind == GenerationOperation.extendVideo;
    if (editing || extending) {
      if ((editing && contract.videoEdit == null) || (extending && contract.videoExtend == null)) {
        diagnostics.add(
          GenerationDiagnostic(editing ? 'unsupportedVideoEdit' : 'unsupportedVideoExtend'),
        );
      }
      if (sources != 1) diagnostics.add(const GenerationDiagnostic('sourceVideoRequired'));
      if (first + last > 0) diagnostics.add(const GenerationDiagnostic('conflictingMedia'));
      final imagesAllowed = editing
          ? contract.videoEdit?.allowsReferenceImages
          : contract.videoExtend?.allowsReferenceImages;
      final audioAllowed = editing
          ? contract.videoEdit?.allowsReferenceAudio
          : contract.videoExtend?.allowsReferenceAudio;
      final videosAllowed = editing
          ? contract.videoEdit?.allowsExtraReferenceVideos
          : contract.videoExtend?.allowsExtraReferenceVideos;
      if (media.any(
        (m) =>
            (m.role == GenerationMediaRole.reference && imagesAllowed != true) ||
            (m.role == GenerationMediaRole.referenceAudio && audioAllowed != true) ||
            (m.role == GenerationMediaRole.referenceVideo && videosAllowed != true),
      )) {
        diagnostics.add(const GenerationDiagnostic('unsupportedReferenceMedia'));
      }
    } else if (sources > 0) {
      diagnostics.add(const GenerationDiagnostic('unsupportedReferenceMedia'));
    }
    final audios = media.where((m) => m.role == GenerationMediaRole.referenceAudio).length;
    final refs = media.length - first - last - videos - audios;
    if (videos + audios > 0 && !contract.referenceAudioVideo) {
      diagnostics.add(const GenerationDiagnostic('unsupportedReferenceMedia'));
    }
    if (contract.referenceAudioVideo &&
        (videos > contract.maxReferenceVideos ||
            audios > contract.maxReferenceAudios ||
            media.length > contract.maxReferenceMedia)) {
      diagnostics.add(const GenerationDiagnostic('tooManyReferences'));
    }
    if (first > 1 || last > 1) diagnostics.add(const GenerationDiagnostic('duplicateFrame'));
    if (last > 0 && !supportsLastFrame) {
      diagnostics.add(const GenerationDiagnostic('unsupportedLastFrame'));
    }
    if (last > 0 && first == 0 && !contract.standaloneLastFrame) {
      diagnostics.add(const GenerationDiagnostic('missingFirstFrame'));
    }
    if (exclusiveFrames && first + last > 0 && refs + videos + audios > 0) {
      diagnostics.add(const GenerationDiagnostic('conflictingMedia'));
    }
    // A pinned last frame (alone or with a first frame) is reference mode too.
    if (refs > 0 || last > 0) {
      final seconds = values['seconds']?.value;
      if (contract.referenceMaxSeconds case final max?) {
        if (seconds is num && seconds > max) {
          diagnostics.add(const GenerationDiagnostic('invalidParameter', field: 'seconds'));
        }
      }
      if (contract.referenceMaxResolution case final max?) {
        final resolution = values['resolution']?.value?.toString();
        final pixels = int.tryParse(resolution?.replaceAll('p', '') ?? '');
        if (pixels != null && pixels > int.parse(max.replaceAll('p', ''))) {
          diagnostics.add(const GenerationDiagnostic('invalidParameter', field: 'resolution'));
        }
      }
    }
    final limit = capabilities.maxReferenceImages;
    if (limit != null && refs > limit) {
      diagnostics.add(GenerationDiagnostic('tooManyReferences', count: limit));
    }
    final op = operation(values, media);
    if ((op == GenerationOperation.layers || op == GenerationOperation.transparent) &&
        media.length != 1) {
      diagnostics.add(const GenerationDiagnostic('singleSourceRequired'));
    }
    // Upscale resamples a source: without one there is nothing to enlarge.
    // The ceiling stays the profile's reference limit.
    if (op == GenerationOperation.upscale && media.isEmpty) {
      diagnostics.add(const GenerationDiagnostic('upscaleSourceRequired'));
    }
    if (contract.groupLimit != null &&
        op != GenerationOperation.layers &&
        op != GenerationOperation.transparent) {
      final count = values['maxImages']?.value;
      if (count is int && count + media.length > contract.groupLimit!) {
        diagnostics.add(GenerationDiagnostic('groupLimit', count: contract.groupLimit));
      }
    }
    return List.unmodifiable(diagnostics);
  }
}
