import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/app_paths.dart';
import '../../core/constants.dart';
import '../../core/image_magic.dart';
import '../../core/safety_settings.dart';
import '../../core/video_magic.dart';
import '../../models/llm_model.dart';
import '../db/database_service.dart';
import '../db/repositories/image_layer_repository.dart';
import '../db/repositories/mcp_request_repository.dart';
import '../db/repositories/task_repository.dart';
import '../llm/generation/generation_preferences.dart';
import '../llm/generation/generation_profile_store.dart';
import '../llm/generation/generation_request.dart';
import '../llm/generation/generation_schema.dart';
import '../llm/generation/generation_value.dart';
import '../llm/llm_config_resolver.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/model_routes.dart';
import '../llm/protocols/dashscope_upload.dart';
import '../llm/protocols/generation_contract.dart';
import '../media/video_source_probe.dart';
import 'external_generation_files.dart';
import 'generation_submission_error.dart';
import 'task_queue_service.dart';

/// Non-UI generation API. No workbench selection/draft is mutated by a caller.
class GenerationSubmissionService {
  GenerationSubmissionService({
    required this.queue,
    DatabaseService? database,
    this.stagingRoot,
    required this.allowedRoots,
  }) : _db = database ?? DatabaseService();
  final DatabaseService _db;
  final TaskQueueService queue;
  final String? stagingRoot;
  final List<String> Function() allowedRoots;
  Future<void> _submissionTail = Future.value();
  int _waiting = 0;

  Future<({LLMModel model, RoutedChannel route, GenerationSchema schema})> _resolve(int id) async {
    final model = (await _db.getModels()).where((m) => m.id == id).firstOrNull;
    if (model == null || model.channelId == null) {
      throw const GenerationSubmissionError(
        'modelNotFound',
        'The configured model no longer exists.',
      );
    }
    final channel = await _db.getChannel(model.channelId!);
    if (channel == null) {
      throw const GenerationSubmissionError(
        'channelNotFound',
        'Configure a channel for this model.',
      );
    }
    final route = RoutedChannel.forModel(channel, model);
    if (route.missing) {
      throw const GenerationSubmissionError('routeMissing', 'The model route is not configured.');
    }
    final schema = LLMDispatcher.generationSchemaFor(
      channelType: route.channelType,
      modelId: model.modelId,
      tag: model.tag,
      wireProtocol: route.wireProtocol,
      profile: await GenerationProfileStore.read(_db, id),
    );
    if (model.tag == ModelTag.video.value && !schema.isVideo) {
      throw const GenerationSubmissionError('routeMissing', 'This route cannot generate video.');
    }
    if (!schema.isVideo &&
        !schema.capabilities.isImageGenerator &&
        model.tag != ModelTag.image.value) {
      throw const GenerationSubmissionError(
        'unsupportedModel',
        'Choose an image or video generation model.',
      );
    }
    try {
      final config = await LLMConfigResolver(database: _db).resolveConfig(id);
      if (schema.isVideo && !LLMDispatcher().canRunVideoJob(config)) {
        throw const GenerationSubmissionError('routeMissing', 'This route cannot generate video.');
      }
    } on LLMConfigException {
      throw const GenerationSubmissionError(
        'credentialsMissing',
        'Configure credentials for this model in the application.',
      );
    }
    return (model: model, route: route, schema: schema);
  }

  Future<Map<String, dynamic>> listModels({String? mediaType}) async {
    final result = <Map<String, dynamic>>[];
    for (final model in await _db.getModels()) {
      if (mediaType == 'video' && model.tag != ModelTag.video.value ||
          mediaType == 'image' && model.tag == ModelTag.video.value) {
        continue;
      }
      try {
        final resolved = await _resolve(model.id!);
        if (mediaType != null && mediaType != (resolved.schema.isVideo ? 'video' : 'image')) {
          continue;
        }
        result.add({
          'modelId': model.id,
          'name': model.modelName,
          'upstreamModel': model.modelId,
          'channelId': model.channelId,
          'mediaType': resolved.schema.isVideo ? 'video' : 'image',
          'supportsReferences':
              resolved.schema.isVideo || resolved.schema.capabilities.supportsReferenceImages,
          'ready': resolved.schema.configurationDiagnostics.isEmpty,
          'diagnostics': [for (final d in resolved.schema.configurationDiagnostics) d.code],
        });
      } on GenerationSubmissionError catch (e) {
        if (e.code != 'unsupportedModel') {
          result.add({
            'modelId': model.id,
            'name': model.modelName,
            if (model.tag == ModelTag.image.value || model.tag == ModelTag.video.value)
              'mediaType': model.tag,
            'ready': false,
            'error': e.toJson(),
          });
        }
      }
    }
    return {'models': result};
  }

  Future<Map<String, dynamic>> modelSchema(int id) async {
    final resolved = await _resolve(id);
    final schema = resolved.schema;
    final contract = schema.contract;
    final modes = schema.params.where((p) => p.key == 'videoTask').firstOrNull?.legacy.options;
    final imageModes = schema.params.where((p) => p.key == 'imageTask').firstOrNull?.legacy.options;
    final layers = imageModes?.any((mode) => mode.value == 'layers') == true;
    final transparent = imageModes?.any((mode) => mode.value == 'transparent') == true;
    final upscale = imageModes?.any((mode) => mode.value == 'upscale') == true;
    return {
      'modelId': id,
      'schemaVersion': GenerationSchema.version,
      'mediaType': schema.isVideo ? 'video' : 'image',
      'operations': [
        if (schema.isVideo) ...[
          'text-to-video',
          'first-frame',
          if (schema.supportsLastFrame)
            contract.standaloneLastFrame ? 'first/last-frame or last-frame' : 'first/last-frame',
          if (schema.capabilities.supportsReferenceImages || contract.referenceAudioVideo)
            'reference-to-video',
          if (contract.videoEdit != null && modes?.any((m) => m.value == 'edit') == true)
            'edit-video',
          if (contract.videoExtend != null && modes?.any((m) => m.value == 'extend') == true)
            'extend-video',
        ] else ...[
          'text-to-image',
          if (schema.capabilities.supportsReferenceImages) 'reference/edit',
          if (layers) 'layers',
          if (transparent) 'transparent',
          if (upscale) 'upscale',
        ],
      ],
      'maxReferenceImages': schema.capabilities.maxReferenceImages,
      'applicationReferenceLimit': 16,
      if (layers || transparent || upscale)
        'imageTaskConstraints': {
          if (layers) 'layers': {'referenceCount': 1, 'promptRequired': false},
          if (transparent)
            'transparent': {
              'referenceCount': 1,
              'promptRequired': true,
              'sourceRequiresAlpha': true,
              'outputFormat': 'png',
            },
          if (upscale)
            'upscale': {
              'minReferenceCount': 1,
              'maxReferenceCount': schema.capabilities.maxReferenceImages,
              'promptRequired': false,
            },
        },
      if (schema.isVideo)
        'videoReferences': {
          'roles': [
            'firstFrame',
            if (schema.supportsLastFrame) 'lastFrame',
            if (schema.capabilities.supportsReferenceImages) 'reference',
            if (contract.referenceAudioVideo) ...['referenceVideo', 'referenceAudio'],
            if ([
              contract.videoEdit?.sourceKind,
              contract.videoExtend?.sourceKind,
            ].any((kind) => kind != null && kind != VideoSourceKind.remoteHandle))
              'sourceVideo',
          ],
          'framesExcludeReferences': contract.exclusiveFrames,
          'lastFrameRequiresFirst': !contract.standaloneLastFrame,
          'maxReferenceVideos': contract.maxReferenceVideos,
          'maxReferenceAudios': contract.maxReferenceAudios,
          if (contract.referenceAudioVideo) 'maxTotalMedia': contract.maxReferenceMedia,
          'maxReferenceSeconds': ?contract.referenceMaxSeconds,
          'maxReferenceResolution': ?contract.referenceMaxResolution,
          'maxPromptCharacters': ?contract.promptMaxCharacters,
          'promptOptionalWithMedia': contract.promptOptionalWithMedia,
        },
      'diagnostics': [for (final d in schema.configurationDiagnostics) d.code],
      'parameters': [
        for (final param in schema.params)
          {
            'key': param.key,
            'type': param.valueType.name,
            'default': param.defaultValue.toJson(),
            'choices': [
              for (final choice in param.legacy.options) param.decode(choice.value).toJson(),
            ],
            if (param.legacy.min != null) 'minimum': param.legacy.min,
            if (param.legacy.max != null) 'maximum': param.legacy.max,
            if (param.legacy.sizeRules case final rules?)
              'sizeRules': {
                'edgeStep': rules.edgeStep,
                'minEdge': rules.minEdge,
                'maxEdge': rules.maxEdge,
                'maxRatio': rules.maxRatio,
                'minPixels': rules.minPixels,
                'maxPixels': rules.maxPixels,
              },
          },
      ],
      'parameterEncoding': 'Values use {"kind":"choice","value":"..."}, or integer/boolean/size/decimal; unset and auto have no value. Use the advertised choices.',
    };
  }

  /// Serializes the short acceptance phase, never the paid generation itself.
  Future<Map<String, dynamic>> submit(Map<String, dynamic> args, {bool video = false}) async {
    if (_waiting >= 16) {
      throw const GenerationSubmissionError('busy', 'Too many submissions; retry later.');
    }
    _waiting++;
    final previous = _submissionTail;
    final done = Completer<void>();
    _submissionTail = done.future;
    try {
      await previous;
      return await _submit(args, video: video);
    } finally {
      _waiting--;
      done.complete();
    }
  }

  Future<Map<String, dynamic>> _submit(Map<String, dynamic> args, {required bool video}) async {
    await queue.ready;
    const keys = {'requestId', 'modelId', 'prompt', 'parameters', 'references', 'defaults'};
    if (args.keys.any((key) => !keys.contains(key))) {
      throw const GenerationSubmissionError('invalidArguments', 'Unknown generation argument.');
    }
    final key = args['requestId'];
    final id = args['modelId'];
    final prompt = !video && !args.containsKey('prompt') ? '' : args['prompt'];
    if (key is! String ||
        key.isEmpty ||
        key.length > 128 ||
        id is! int ||
        prompt is! String ||
        prompt.length > 32000) {
      throw const GenerationSubmissionError(
        'invalidArguments',
        'Provide requestId (1–128 characters), modelId and prompt (at most 32000 characters).',
      );
    }
    final mode = args['defaults'] ?? 'model';
    if (mode != 'model' && mode != 'saved') {
      throw const GenerationSubmissionError('invalidDefaults', 'defaults must be model or saved.');
    }
    // Keep existing image request digests valid across upgrades.
    final digestInput = video ? {'tool': 'generate_video', 'arguments': args} : args;
    final digest = sha256.convert(utf8.encode(jsonEncode(_canonical(digestInput)))).toString();
    final requests = McpRequestRepository(db: _db);
    final existing = await requests.find(key);
    if (existing != null) {
      if (existing['digest'] != digest) {
        throw const GenerationSubmissionError(
          'requestConflict',
          'This requestId was already used with different inputs.',
        );
      }
      return status(existing['task_id']! as String);
    }
    if (queue.queue
            .where((t) => t.status == TaskStatus.pending || t.status == TaskStatus.processing)
            .length >=
        100) {
      throw const GenerationSubmissionError(
        'queueFull',
        'The generation queue is full. Retry later.',
      );
    }
    final resolved = await _resolve(id);
    final schema = resolved.schema;
    if (video != schema.isVideo) {
      throw GenerationSubmissionError(
        'unsupportedModel',
        video ? 'Choose a video generation model.' : 'Choose an image generation model.',
      );
    }
    final refs = args['references'] ?? <dynamic>[];
    if (refs is! List || refs.length > 16) {
      throw const GenerationSubmissionError(
        'invalidReferences',
        'references must be an array with at most 16 files.',
      );
    }
    final references = [for (final ref in refs) _parseReference(ref, video: video)];
    final media = [for (final ref in references) GenerationMedia(ref.role, '')];
    Map<String, dynamic> saved = {};
    if (mode == 'saved') {
      final raw = await _db.getSetting(video ? 'workbench_video_params' : 'workbench_image_params');
      if (raw != null) saved = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    }
    final family = LLMDispatcher.descriptorFor(
      channelType: resolved.route.channelType,
      modelId: resolved.model.modelId,
      tag: resolved.model.tag,
      wireProtocol: resolved.route.wireProtocol,
    ).family.name;
    final base = GenerationPreferences.base(
      model: id,
      channel: resolved.model.channelId,
      protocol: schema.protocol?.id,
    );
    final explicit = <String, GenerationValue>{};
    final overrides = args['parameters'] ?? <String, dynamic>{};
    if (overrides is! Map) {
      throw const GenerationSubmissionError('invalidParameter', 'parameters must be an object.');
    }
    for (final entry in overrides.entries) {
      final param = schema.params.where((p) => p.key == entry.key).firstOrNull;
      if (param == null ||
          entry.value is! Map ||
          (entry.value as Map).keys.any((k) => k != 'kind' && k != 'value')) {
        throw GenerationSubmissionError(
          'invalidParameter',
          'Unsupported parameter or value representation.',
          field: entry.key.toString(),
        );
      }
      try {
        final value = GenerationValue.fromJson(Map<String, dynamic>.from(entry.value as Map));
        if (!param.accepts(value)) throw const FormatException();
        explicit[param.key] = value;
      } catch (_) {
        throw GenerationSubmissionError(
          'invalidParameter',
          'Value is not allowed by this model schema.',
          field: param.key,
        );
      }
    }
    final operation = schema.operation(explicit, media);
    final layers = operation == GenerationOperation.layers;
    final transparent = operation == GenerationOperation.transparent;
    final upscale = operation == GenerationOperation.upscale;
    final transforming =
        operation == GenerationOperation.editVideo || operation == GenerationOperation.extendVideo;
    final values = <String, GenerationValue>{};
    for (final param in schema.params) {
      final key = param.key;
      final stored = key == 'imageTask' || key == 'videoTask'
          ? null
          : saved[GenerationPreferences.key(base, operation, key)] ??
                (transforming || layers || transparent || upscale ? null : saved['$family.$key']);
      values[key] =
          explicit[key] ??
          (stored is String && param.legacy.isValid(stored)
              ? param.decode(stored)
              : schema.defaultValueFor(key, operation));
    }
    final effective = schema.effective(values, operation);
    final diagnostics = [
      ...schema.validate(effective, media),
      ...schema.validatePrompt(prompt, media, operation),
      if (prompt.trim().isEmpty && (video ? media.isEmpty : !(layers || upscale)))
        const GenerationDiagnostic('promptRequired', field: 'prompt'),
      if ((operation == GenerationOperation.editVideo &&
              schema.contract.videoEdit?.sourceKind == VideoSourceKind.remoteHandle) ||
          (operation == GenerationOperation.extendVideo &&
              schema.contract.videoExtend?.sourceKind == VideoSourceKind.remoteHandle))
        const GenerationDiagnostic('unsupportedLocalSource', field: 'references'),
    ];
    if (diagnostics.isNotEmpty) {
      throw GenerationSubmissionError(
        diagnostics.first.code,
        'Generation inputs do not satisfy the model schema.',
        field: diagnostics.first.field,
      );
    }
    final taskId = const Uuid().v4();
    final root = stagingRoot ?? p.join(await AppPaths.getDataDirectory(), 'mcp-inputs');
    final directory = Directory(p.join(root, taskId));
    var accepted = false;
    try {
      final staged = <GenerationMedia>[];
      for (final (i, ref) in references.indexed) {
        final source = ref.path ?? await outputPath(ref.taskId!, ref.outputId!);
        final path = await ExternalGenerationFiles.stage(
          source,
          allowedRoots(),
          directory,
          i,
          registeredOutput: ref.taskId != null,
          role: ref.role,
          requireAlpha: transparent,
        );
        staged.add(GenerationMedia(ref.role, path));
      }
      if (transforming) {
        final sourceDiagnostics = videoSourceDiagnostics(
          schema: schema,
          operation: operation,
          options: schema.legacyOptions(effective),
          uploadSupported:
              !schema.contract.referenceUpload ||
              dashscopeSupportsTemporaryUpload(resolved.route.endpoint),
          probes: [
            for (final item in staged)
              if (item.role == GenerationMediaRole.sourceVideo ||
                  item.role == GenerationMediaRole.referenceVideo)
                await probeVideoSource(item.path),
          ],
        );
        if (sourceDiagnostics.isNotEmpty) {
          throw GenerationSubmissionError(
            sourceDiagnostics.first.code,
            'Video files do not satisfy the model schema.',
            field: 'references',
          );
        }
      }
      final request = GenerationRequest(
        prompt: upscale ? '' : prompt,
        operation: operation,
        values: effective,
        media: staged,
        modelId: resolved.model.modelId,
        modelRowId: id,
        channelRowId: resolved.model.channelId,
        channelType: resolved.route.channelType,
        protocolId: schema.protocol?.id,
        profileId: schema.profileId,
      );
      final rawSafety = await _db.getSetting('safety_thresholds');
      final task = TaskItem(
        id: taskId,
        type: video ? TaskType.videoGenerate : TaskType.imageProcess,
        imagePaths: [
          for (final role in const [
            GenerationMediaRole.firstFrame,
            GenerationMediaRole.lastFrame,
            GenerationMediaRole.reference,
          ])
            for (final item in staged)
              if (item.role == role) item.path,
        ],
        modelId: resolved.model.modelName,
        modelDbId: id,
        parameters: {
          GenerationRequest.taskKey: request.toJson(),
          'origin': 'mcp',
          'imagePrefix': await _db.getSetting('image_prefix') ?? (video ? 'video' : 'result'),
          'outputDirectory': await _db.getSetting('output_directory'),
          'retryCount': int.tryParse(await _db.getSetting('retry_count') ?? '') ?? 0,
          'saveGenerationText': await _db.getSetting('save_generation_text') == 'true',
          'compressReferenceImages':
              await _db.getSetting('workbench_compress_reference_images') == 'true',
          SafetySettings.paramKey: rawSafety == null
              ? SafetySettings.defaults()
              : SafetySettings.normalize(jsonDecode(rawSafety) as Map),
        },
        useStream: !video && await _db.getSetting('workbench_use_stream') != 'false',
      );
      await requests.insert(key, digest, task);
      accepted = true;
      await queue.enqueuePersistedTask(task);
      return await status(taskId);
    } on FileSystemException {
      throw const GenerationSubmissionError(
        'fileUnavailable',
        'A reference file or staging folder could not be read or written.',
      );
    } finally {
      if (!accepted && await directory.exists()) await directory.delete(recursive: true);
    }
  }

  static ({GenerationMediaRole role, String? path, String? taskId, int? outputId}) _parseReference(
    Object? input, {
    required bool video,
  }) {
    const invalid = GenerationSubmissionError(
      'invalidReference',
      'Use an absolute path, or a taskId and outputId, with a supported role for video.',
    );
    if (input is! Map) throw invalid;
    final fields = Map.of(input);
    final name = video ? fields.remove('role') : GenerationMediaRole.reference.name;
    final role = GenerationMediaRole.values.where((r) => r.name == name).firstOrNull;
    if (role == null || role == GenerationMediaRole.source) throw invalid;
    final path = fields['path'];
    if (fields.length == 1 && path is String && p.isAbsolute(path)) {
      return (role: role, path: path, taskId: null, outputId: null);
    }
    if (fields.length == 2 && fields['taskId'] is String && fields['outputId'] is int) {
      return (
        role: role,
        path: null,
        taskId: fields['taskId'] as String,
        outputId: fields['outputId'] as int,
      );
    }
    throw invalid;
  }

  Future<TaskItem> task(String id) async {
    final task = await TaskRepository(db: _db).getTask(id);
    if (task == null || task.parameters['origin'] != 'mcp') {
      throw const GenerationSubmissionError(
        'taskNotFound',
        'This MCP generation is unavailable or its history was removed.',
      );
    }
    return task;
  }

  Future<Map<String, dynamic>> status(String id) async {
    final item = await task(id);
    final request = GenerationRequest.fromTask(item.parameters)!;
    return {
      'taskId': id,
      'status': item.status.name,
      'modelId': item.modelDbId,
      'mediaType': item.type == TaskType.videoGenerate ? 'video' : 'image',
      'operation': request.operation.name,
      'parameters': {for (final e in request.values.entries) e.key: e.value.toJson()},
      'outputs': [
        for (var i = 0; i < item.resultPaths.length; i++)
          await _describeOutput(
            item,
            i,
            includeLayer: request.operation == GenerationOperation.layers,
          ),
      ],
      'warnings': item.warnings,
      'error': item.error,
      if (item.status == TaskStatus.cancelled)
        'cancellationNotice':
            'Saved outputs are retained. Cancellation does not imply an upstream refund.',
    };
  }

  Future<Map<String, dynamic>> _describeOutput(
    TaskItem item,
    int index, {
    required bool includeLayer,
  }) async {
    final video = item.type == TaskType.videoGenerate;
    final path = item.resultPaths[index];
    final result = <String, dynamic>{
      'outputId': index,
      'path': path,
      if (!video) 'uri': 'joycai://generations/${item.id}/images/$index',
    };
    try {
      final safePath = await outputPath(item.id, index);
      if (video) {
        final file = await File(safePath).open();
        try {
          result.addAll({
            'mimeType': await _videoMime(file),
            'byteLength': await file.length(),
            'available': true,
          });
        } finally {
          await file.close();
        }
        return result;
      }
      final layer = includeLayer ? await ImageLayerRepository(db: _db).findByPath(safePath) : null;
      if (layer != null) {
        result['layer'] = {
          'setId': layer.setId,
          'zIndex': layer.zIndex,
          'isBase': layer.isBase,
          'name': ?layer.name,
          'description': ?layer.description,
          if (layer.box case final box?) 'boundingBox': [box.left, box.top, box.right, box.bottom],
        };
      }
      final bytes = await ExternalGenerationFiles.read(safePath);
      result.addAll({
        'available': true,
        'byteLength': bytes.length,
        'mimeType': imageMimeFromBytes(bytes),
        ...await ExternalGenerationFiles.dimensions(bytes),
      });
    } on GenerationSubmissionError catch (e) {
      result.addAll({'available': false, 'error': e.toJson()});
    } on FileSystemException {
      result.addAll({
        'available': false,
        'error': {'code': 'outputUnavailable', 'message': 'The output file is no longer readable.'},
      });
    }
    return result;
  }

  Future<Map<String, dynamic>> cancel(String id) async {
    await task(id);
    await queue.cancelTask(id);
    return status(id);
  }

  Future<String> outputPath(String id, int output) async {
    final item = await task(id);
    if (output < 0 || output >= item.resultPaths.length) {
      throw const GenerationSubmissionError(
        'outputNotFound',
        'No such output exists for this generation.',
      );
    }
    final path = item.resultPaths[output];
    if (await FileSystemEntity.type(path, followLinks: false) != FileSystemEntityType.file) {
      throw const GenerationSubmissionError(
        'outputUnavailable',
        'The output was moved, removed or replaced by a link.',
      );
    }
    if (await File(path).resolveSymbolicLinks() != p.normalize(p.absolute(path))) {
      throw const GenerationSubmissionError(
        'outputUnavailable',
        'The output path was replaced by a link.',
      );
    }
    return path;
  }

  Future<Map<String, dynamic>> readImage(String id, int output, {bool preview = true}) async {
    final item = await _requireOutputType(id, TaskType.imageProcess);
    final bytes = await ExternalGenerationFiles.read(await outputPath(id, output));
    await ExternalGenerationFiles.dimensions(bytes);
    final mime = imageMimeFromBytes(bytes);
    if (mime == null) {
      throw const GenerationSubmissionError(
        'invalidImage',
        'The output is no longer a valid image.',
      );
    }
    final operation = GenerationRequest.fromTask(item.parameters)?.operation;
    final preserveAlpha =
        operation == GenerationOperation.layers || operation == GenerationOperation.transparent;
    final content = preview
        ? await ExternalGenerationFiles.preview(bytes, preserveAlpha: preserveAlpha)
        : bytes;
    final dimensions = await ExternalGenerationFiles.dimensions(content);
    return {
      'taskId': id,
      'outputId': output,
      ...dimensions,
      'mimeType': preview ? (preserveAlpha ? 'image/png' : 'image/jpeg') : mime,
      'data': base64Encode(content),
      'preview': preview,
    };
  }

  Future<Map<String, dynamic>> readVideo(
    String id,
    int output, {
    required int offset,
    required int length,
  }) async {
    await _requireOutputType(id, TaskType.videoGenerate);
    if (offset < 0 || length < 1 || length > 1024 * 1024) {
      throw const GenerationSubmissionError('invalidRange', 'Request up to 1 MiB per read.');
    }
    final file = await File(await outputPath(id, output)).open();
    try {
      final mime = await _videoMime(file);
      final size = await file.length();
      if (offset >= size) {
        throw const GenerationSubmissionError('invalidRange', 'Offset is outside the video.');
      }
      await file.setPosition(offset);
      final bytes = await file.read(length);
      final end = offset + bytes.length;
      return {
        'taskId': id,
        'outputId': output,
        'mimeType': mime,
        'byteLength': size,
        'offset': offset,
        'data': base64Encode(bytes),
        if (end < size) 'nextOffset': end,
      };
    } finally {
      await file.close();
    }
  }

  Future<TaskItem> _requireOutputType(String id, TaskType type) async {
    final item = await task(id);
    if (item.type != type) {
      throw const GenerationSubmissionError('wrongMediaType', 'Use the matching media read tool.');
    }
    return item;
  }

  static Future<String> _videoMime(RandomAccessFile file) async =>
      switch (videoExtensionFromBytes(await file.read(videoMagicHeadLength))) {
        '.mp4' => 'video/mp4',
        '.mov' => 'video/quicktime',
        '.webm' => 'video/webm',
        _ => throw const GenerationSubmissionError('invalidVideo', 'The output is not a video.'),
      };

  static dynamic _canonical(dynamic value) {
    if (value is Map) {
      final keys = value.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: _canonical(value[key])};
    }
    if (value is List) return value.map(_canonical).toList();
    return value;
  }
}
