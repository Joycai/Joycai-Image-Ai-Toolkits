import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/file_utils.dart';
import '../../core/image_magic.dart';
import '../../models/image_layer.dart';
import '../../models/image_processing.dart';
import '../../models/llm_model.dart';
import '../../models/prompt.dart';
import '../../models/workflow/workflow_node.dart';
import '../../models/workflow/workflow_port.dart';
import '../assistant/knowledge_base_service.dart';
import '../assistant/prompt_optimizer_agent.dart';
import '../db/database_service.dart';
import '../db/repositories/image_layer_repository.dart';
import '../files/directory_access_service.dart';
import '../files/persistent_media_service.dart';
import '../llm/generation/generation_execution_context.dart';
import '../llm/generation/generation_profile_store.dart';
import '../llm/generation/generation_request.dart';
import '../llm/generation/generation_schema.dart';
import '../llm/generation/generation_value.dart';
import '../llm/llm_dispatcher.dart';
import '../llm/llm_service.dart';
import '../llm/llm_types.dart';
import '../llm/model_routes.dart';
import '../llm/output_spec.dart' show reportedCostOf;
import '../media/image_processing_workspace_service.dart' as ws_ip;
import 'workflow_validator.dart';

class WorkflowLlmResult {
  const WorkflowLlmResult({required this.text, this.modelLabel = '', this.reportedCost});

  final String text;
  final String modelLabel;
  final double? reportedCost;
}

class WorkflowImageResult {
  const WorkflowImageResult({
    required this.imagePaths,
    this.modelLabel = '',
    this.reportedCost,
    this.layerSetId,
    this.itemLabels = const [],
  });

  final List<String> imagePaths;
  final String modelLabel;
  final double? reportedCost;
  final String? layerSetId;
  final List<String> itemLabels;
}

/// Injectable single-node executor used by `TaskType.workflowRun`.
///
/// Reuses [LLMService], [LLMDispatcher], [PromptOptimizerAgent], and
/// [ws_ip.ImageProcessingService] directly without duplicating business logic
/// or sniffing model IDs.
class WorkflowNodeRunner {
  WorkflowNodeRunner({
    DatabaseService? database,
    PersistentMediaService? mediaStorage,
    ws_ip.ImageProcessingService? imageProcessing,
  }) : _db = database ?? DatabaseService(),
       _media = mediaStorage ?? PersistentMediaService.instance,
       _imageProcessing = imageProcessing ?? ws_ip.ImageProcessingService(database: database);

  final DatabaseService _db;
  final PersistentMediaService _media;
  final ws_ip.ImageProcessingService _imageProcessing;
  static const _uuid = Uuid();

  Future<WorkflowLlmResult> runLlmPromptNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String instruction,
    required List<String> imagePaths,
    required bool Function() isCancelled,
    required void Function(String chunk) onTextChunk,
    required void Function(String message) onLog,
  }) async {
    final model = await _resolveModel(node);
    if (model == null || model.id == null) {
      throw StateError('No model configured for LLM node "${node.title}".');
    }
    final channel = model.channelId == null ? null : await _db.getChannel(model.channelId!);
    if (channel == null) {
      throw StateError('Channel not found for model "${model.modelName}".');
    }
    final routed = RoutedChannel.forModel(channel, model);
    if (routed.missing) {
      throw StateError('Route unavailable for model "${model.modelName}".');
    }

    final descriptor = LLMDispatcher.descriptorFor(
      channelType: routed.channelType,
      modelId: model.modelId,
      tag: model.tag,
      wireProtocol: routed.wireProtocol,
    );
    final acceptsImages = descriptor.acceptsImageInput;
    final contextId = 'workflow:$runId:${node.id}:$attempt';
    final modelLabel = model.modelName.isNotEmpty ? model.modelName : model.modelId;

    if (node.llmMode == 'agent') {
      final session = PromptOptimizerSession(
        mode: node.useKnowledgeBase ? AssistantMode.knowledgeBase : AssistantMode.systemPrompt,
      );
      session.addUserTurn(instruction);
      String? knowledgeRoot;
      String? knowledgeEntry;
      if (node.useKnowledgeBase) {
        final kb = KnowledgeBaseService(database: _db);
        knowledgeRoot = await kb.getRoot();
        final status = await kb.validate(knowledgeRoot);
        if (status != KbStatus.ok) {
          throw StateError('Knowledge base unavailable ($status).');
        }
        knowledgeEntry = kb.readEntry(knowledgeRoot!);
      }

      double? agentCost;
      await PromptOptimizerAgent.runTurn(
        session: session,
        modelIdentifier: model.id!,
        systemPrompt: node.systemPrompt.isEmpty ? null : node.systemPrompt,
        outputKind: PresetOutputKind.prompt,
        forceViewAllImages: model.forceViewAllImages,
        acceptsImageInput: acceptsImages,
        supportsHostedImages: false,
        knowledgeRoot: knowledgeRoot,
        knowledgeEntryContent: knowledgeEntry,
        referenceImages: [
          for (final path in imagePaths)
            if (File(path).existsSync()) {'path': path, 'name': p.basename(path)},
        ],
        contextId: contextId,
        contextWindow: model.contextWindow,
        onLog: onLog,
        onReportedCost: (cost) => agentCost = (agentCost ?? 0) + cost,
        isCancelled: isCancelled,
        database: _db,
        persistSession: false,
        allowAskUser: false,
      );
      if (isCancelled()) throw const LLMCancelled();

      final refined = session.refinedPrompt?.trim() ?? '';
      String output = refined;
      if (output.isEmpty) {
        if (session.pendingAskUser != null) {
          throw StateError('LLM prompt node unexpectedly paused waiting for user input.');
        }
        for (var i = session.transcript.length - 1; i >= 0; i--) {
          final entry = session.transcript[i];
          if (entry.kind == OptimizerEntryKind.error && entry.text.trim().isNotEmpty) {
            final text = entry.text.trim();
            if (text == PromptOptimizerAgent.truncationStopNoticeToken) {
              throw StateError('LLM prompt node stopped due to output truncation.');
            }
            if (text == PromptOptimizerAgent.roundLimitNoticeToken) {
              throw StateError('LLM prompt node reached the maximum turn limit.');
            }
            throw StateError('LLM prompt node failed: $text');
          }
          if (entry.kind == OptimizerEntryKind.notice && entry.text.trim().isNotEmpty) {
            final text = entry.text.trim();
            if (text == PromptOptimizerAgent.truncationStopNoticeToken) {
              throw StateError('LLM prompt node stopped due to output truncation.');
            }
            if (text == PromptOptimizerAgent.roundLimitNoticeToken) {
              throw StateError('LLM prompt node reached the maximum turn limit.');
            }
          }
        }
        final lastMsg = _lastAssistantMessage(session);
        if (lastMsg != null && lastMsg.truncated) {
          throw StateError('LLM prompt node stopped due to output truncation.');
        }
        output = lastMsg?.content.trim() ?? '';
        if (output.isEmpty) {
          throw StateError('LLM prompt node returned empty output.');
        }
      }
      onTextChunk(output);
      return WorkflowLlmResult(text: output, modelLabel: modelLabel, reportedCost: agentCost);
    }

    // Direct mode: single-shot low-latency request.
    final llm = LLMService(database: _db);
    final messages = <LLMMessage>[
      if (node.systemPrompt.trim().isNotEmpty)
        LLMMessage(role: LLMRole.system, content: node.systemPrompt.trim()),
      LLMMessage(
        role: LLMRole.user,
        content: instruction,
        attachments: acceptsImages
            ? [
                for (final path in imagePaths)
                  if (File(path).existsSync()) LLMAttachment.fromFile(File(path), _mimeOf(path)),
              ]
            : const [],
      ),
    ];

    final buffer = StringBuffer();
    double? reportedCost;
    if (model.supportsStream) {
      final stream = llm.requestStream(
        modelIdentifier: model.id!,
        messages: messages,
        contextId: contextId,
        options: GenerationExecutionContext(isCancelled: isCancelled).legacyOptions,
      );
      await for (final chunk in stream) {
        if (isCancelled()) throw const LLMCancelled();
        if (chunk.metadata != null) {
          reportedCost ??= reportedCostOf(chunk.metadata!);
        }
        if (chunk.textPart != null && chunk.textPart!.isNotEmpty) {
          buffer.write(chunk.textPart);
          onTextChunk(chunk.textPart!);
        }
      }
    } else {
      final response = await llm.request(
        modelIdentifier: model.id!,
        messages: messages,
        contextId: contextId,
        useStream: false,
        isCancelled: isCancelled,
      );
      if (isCancelled()) throw const LLMCancelled();
      if (response.metadata.isNotEmpty) {
        reportedCost = reportedCostOf(response.metadata);
      }
      buffer.write(response.text);
      if (response.text.isNotEmpty) onTextChunk(response.text);
    }

    final result = buffer.toString().trim();
    if (result.isEmpty) {
      throw StateError('LLM prompt node returned empty output.');
    }
    return WorkflowLlmResult(text: result, modelLabel: modelLabel, reportedCost: reportedCost);
  }

  Future<WorkflowImageResult> runImageGenerateNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String prompt,
    required List<String> referencePaths,
    required String? outputDirectory,
    required bool Function() isCancelled,
    required void Function(File file) onImageSaved,
    required void Function(String message) onLog,
  }) async {
    final model = await _resolveModel(node);
    if (model == null || model.id == null) {
      throw StateError('No model configured for image node "${node.title}".');
    }
    final channel = model.channelId == null ? null : await _db.getChannel(model.channelId!);
    if (channel == null) {
      throw StateError('Channel not found for model "${model.modelName}".');
    }
    final routed = RoutedChannel.forModel(channel, model);
    if (routed.missing) {
      throw StateError('Route unavailable for model "${model.modelName}".');
    }

    final profile = await GenerationProfileStore.read(_db, model.id);
    final schema = LLMDispatcher.generationSchemaFor(
      channelType: routed.channelType,
      modelId: model.modelId,
      tag: model.tag,
      wireProtocol: routed.wireProtocol,
      profile: profile,
    );
    final media = [
      for (final path in referencePaths)
        if (File(path).existsSync()) GenerationMedia(GenerationMediaRole.reference, path),
    ];
    final draft = schema.readLegacy(node.generationParams);
    final operation = schema.operation(draft, media);
    final effective = schema.effective(draft, operation);
    final options = <String, dynamic>{
      'prompt': prompt,
      ...schema.legacyOptions(effective),
      ...GenerationExecutionContext(isCancelled: isCancelled).legacyOptions,
    };

    final outputDir = await _resolveOutputDir(outputDirectory);
    final prefix = FileUtils.safeFilenamePrefix(
      node.alias.isNotEmpty ? node.alias : 'workflow_${node.id}',
      fallback: 'workflow',
    );
    final attachments = [
      for (final path in referencePaths)
        if (File(path).existsSync()) LLMAttachment.fromFile(File(path), _mimeOf(path)),
    ];
    final messages = [LLMMessage(role: LLMRole.user, content: prompt, attachments: attachments)];
    final contextId = 'workflow:$runId:${node.id}:$attempt';
    final llm = LLMService(database: _db);
    final savedPaths = <String>[];
    double? reportedCost;
    var received = 0;

    Future<void> saveBytes(Uint8List bytes) async {
      if (imageMimeFromBytes(bytes) == null) return;
      final index = received++;
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final name =
          '${prefix}_${stamp}_${index}_${_uuid.v4().substring(0, 6)}${imageExtensionFromBytes(bytes)}';
      final preferred = p.join(outputDir, name);
      final saved = await _media.saveResult(
        bytes,
        preferred,
        allowFallback: Platform.isMacOS || Platform.isIOS,
      );
      savedPaths.add(saved.path);
      onImageSaved(saved);
      onLog('Saved workflow image: ${saved.path}');
    }

    final useStream = node.useStream && model.supportsStream;
    if (useStream) {
      final stream = llm.requestStream(
        modelIdentifier: model.id!,
        messages: messages,
        contextId: contextId,
        options: options,
      );
      await for (final chunk in stream) {
        if (isCancelled()) throw const LLMCancelled();
        if (chunk.metadata != null) {
          reportedCost ??= reportedCostOf(chunk.metadata!);
        }
        if (chunk.imagePart != null) {
          await saveBytes(chunk.imagePart!);
        }
      }
    } else {
      final response = await llm.request(
        modelIdentifier: model.id!,
        messages: messages,
        contextId: contextId,
        options: options,
        useStream: false,
        isCancelled: isCancelled,
      );
      if (isCancelled()) throw const LLMCancelled();
      if (response.metadata.isNotEmpty) {
        reportedCost = reportedCostOf(response.metadata);
      }
      for (final bytes in response.generatedImages) {
        if (isCancelled()) throw const LLMCancelled();
        await saveBytes(bytes);
      }
    }

    if (savedPaths.isEmpty) {
      throw StateError('Image generation node "${node.title}" returned no valid images.');
    }

    final label = node.alias.isNotEmpty
        ? node.alias
        : (model.modelName.isNotEmpty ? model.modelName : model.modelId);
    return WorkflowImageResult(
      imagePaths: savedPaths,
      modelLabel: label,
      reportedCost: reportedCost,
    );
  }

  Future<WorkflowImageResult> runImageProcessNode({
    required String runId,
    required WorkflowNode node,
    required int attempt,
    required String sourceImagePath,
    required String instruction,
    required String? outputDirectory,
    required bool Function() isCancelled,
    required void Function(File file) onImageSaved,
    required void Function(String message) onLog,
  }) async {
    final model = await _resolveModel(node);
    if (model == null || model.id == null) {
      throw StateError('No model configured for image process node "${node.title}".');
    }
    final channel = model.channelId == null ? null : await _db.getChannel(model.channelId!);
    if (channel == null) {
      throw StateError('Channel not found for model "${model.modelName}".');
    }
    final routed = RoutedChannel.forModel(channel, model);
    if (routed.missing) {
      throw StateError('Route unavailable for model "${model.modelName}".');
    }

    final operation = node.processOperation;
    final profile = await GenerationProfileStore.read(_db, model.id);
    if (!WorkflowValidator.supportsImageProcessOperation(
      model: model,
      channel: channel,
      operation: operation,
      generationProfile: profile,
    )) {
      throw StateError(
        'Model "${model.modelName}" does not support "${operation.name}" on this route.',
      );
    }

    final contextId = 'workflow:$runId:${node.id}:$attempt';
    final outputDir = await _resolveOutputDir(outputDirectory);
    final prefix = FileUtils.safeFilenamePrefix(
      'workflow_${node.id}_${operation.name}',
      fallback: 'workflow_process',
    );
    final label = model.modelName.isNotEmpty ? model.modelName : model.modelId;

    Future<File> savePng(Uint8List bytes, int slot) async {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final ext = imageExtensionFromBytes(bytes);
      final name = '${prefix}_${stamp}_${slot}_${_uuid.v4().substring(0, 6)}$ext';
      final preferred = p.join(outputDir, name);
      final saved = await _media.saveResult(
        bytes,
        preferred,
        allowFallback: Platform.isMacOS || Platform.isIOS,
      );
      onImageSaved(saved);
      onLog('Saved processed image: ${saved.path}');
      return saved;
    }

    final usesNb3 = WorkflowValidator.imageProcessUsesNb3Workspace(
      model: model,
      channel: channel,
      operation: operation,
      generationProfile: profile,
    );

    if (usesNb3) {
      final source = await _imageProcessing.loadSource(sourceImagePath);
      final size = node.processImageSize == '1K'
          ? ImageProcessingSize.s1k
          : ImageProcessingSize.s2k;
      final config = LLMModelConfig(
        modelId: model.modelId,
        id: model.id,
        channelId: channel.id,
        channelType: routed.channelType,
        endpoint: routed.endpoint,
        apiKey: channel.apiKey,
        tag: model.tag,
        wireProtocol: routed.wireProtocol,
        faceBases: routed.faceBases,
        generationProfile: profile,
      );
      final dispatcher = LLMDispatcher();
      final schema = LLMDispatcher.generationSchemaFor(
        channelType: routed.channelType,
        modelId: model.modelId,
        tag: model.tag,
        wireProtocol: routed.wireProtocol,
        profile: profile,
      );
      final intent = GenerationRequest(
        prompt: '',
        operation: GenerationOperation.editImage,
        values: {
          'outputFormat': const GenerationValue(GenerationValueKind.choice, 'png'),
          'imageSize': GenerationValue(GenerationValueKind.choice, size.apiValue),
        },
        media: [GenerationMedia(GenerationMediaRole.source, source.path)],
        modelId: model.modelId,
        modelRowId: model.id!,
        channelRowId: channel.id!,
        channelType: routed.channelType,
        protocolId: schema.protocol?.id,
        profileId: schema.profileId,
      );
      final routeDigest = dispatcher.imageProcessingRouteDigest(config);

      final List<ImageProcessingTarget> targets;
      final String correction;
      if (operation == WorkflowImageProcessOperation.cutout) {
        final subject = node.processSubject.trim().isNotEmpty
            ? node.processSubject.trim()
            : (instruction.trim().isNotEmpty ? instruction.trim() : 'the main subject');
        targets = [ImageProcessingTarget(slot: 0, subject: subject)];
        correction = node.processCorrection.trim();
      } else if (operation == WorkflowImageProcessOperation.segment) {
        final subjects = WorkflowValidator.parseProcessSubjects(node.processSubjects, instruction);
        if (subjects.length < 2 || subjects.length > 8) {
          throw StateError('Segmentation requires between 2 and 8 subjects.');
        }
        targets = [
          for (var i = 0; i < subjects.length; i++)
            ImageProcessingTarget(slot: i, subject: subjects[i]),
        ];
        correction = node.processCorrection.trim();
      } else {
        final subjects = WorkflowValidator.parseProcessSubjects(node.processSubjects, instruction);
        if (subjects.length < 3 || subjects.length > 6) {
          throw StateError('Layer decomposition requires between 3 and 6 subjects.');
        }
        targets = [
          ImageProcessingTarget(
            slot: 0,
            subject: 'background',
            isBackground: true,
            removeSubjects: subjects,
          ),
          for (var i = 0; i < subjects.length; i++)
            ImageProcessingTarget(slot: i + 1, subject: subjects[i]),
        ];
        correction = node.processCorrection.trim();
      }

      final outputs = List<Uint8List?>.filled(targets.length, null);
      final workerCount = targets.length > 1 ? math.min(2, targets.length) : 1;
      var cursor = 0;
      Object? fatalError;

      Future<void> worker() async {
        while (cursor < targets.length) {
          if (isCancelled()) throw const LLMCancelled();
          if (fatalError != null) return;
          final index = cursor++;
          final target = targets[index];
          try {
            final png = await _imageProcessing.process(
              source: source,
              target: target,
              modelId: model.id!,
              cancelled: () => isCancelled() || fatalError != null,
              correction: correction,
              imageSize: size,
              execution: (
                intent: intent,
                routeDigest: routeDigest,
                taskId: contextId,
                usageRowId: '$contextId:s${target.slot}',
              ),
            );
            outputs[index] = png;
          } on LLMCancelled {
            if (fatalError != null) return;
            rethrow;
          } on Object catch (e) {
            fatalError ??= e;
            rethrow;
          }
        }
      }

      await Future.wait(List.generate(workerCount, (_) => worker()));
      if (isCancelled()) throw const LLMCancelled();

      final savedPaths = <String>[];
      final itemLabels = <String>[];
      String? layerSetId;
      if (operation == WorkflowImageProcessOperation.layers) {
        layerSetId = 'wf_${runId}_${node.id}_$attempt';
      }
      final layerRepo = ImageLayerRepository(db: _db);
      for (var i = 0; i < targets.length; i++) {
        if (isCancelled()) throw const LLMCancelled();
        final bytes = outputs[i];
        if (bytes == null) continue;
        final target = targets[i];
        final saved = await savePng(bytes, target.slot);
        savedPaths.add(saved.path);
        itemLabels.add(target.isBackground ? 'background' : target.subject);
        if (layerSetId != null) {
          try {
            await layerRepo.save(
              ImageLayer(
                path: saved.path,
                setId: layerSetId,
                zIndex: target.slot,
                name: target.isBackground ? 'background' : target.subject,
              ),
            );
          } catch (e) {
            onLog('Warning: could not record workflow layer ${target.slot}: $e');
          }
        }
      }

      if (savedPaths.isEmpty) {
        throw StateError('Image processing node "${node.title}" produced no images.');
      }
      return WorkflowImageResult(
        imagePaths: savedPaths,
        modelLabel: label,
        layerSetId: layerSetId,
        itemLabels: itemLabels,
      );
    }

    // Native `imageTask` path: `upscale`, Seedream `transparent`, Seedream `layers`.
    final taskKey = switch (operation) {
      WorkflowImageProcessOperation.upscale => 'upscale',
      WorkflowImageProcessOperation.cutout => 'transparent',
      WorkflowImageProcessOperation.layers => 'layers',
      WorkflowImageProcessOperation.segment => throw StateError(
        'Segmentation is only supported on NB3 workspace routes.',
      ),
    };
    final schema = LLMDispatcher.generationSchemaFor(
      channelType: routed.channelType,
      modelId: model.modelId,
      tag: model.tag,
      wireProtocol: routed.wireProtocol,
      profile: profile,
    );
    final options = <String, dynamic>{
      'imageTask': taskKey,
      'imageSize': node.processImageSize,
      ...GenerationExecutionContext(isCancelled: isCancelled).legacyOptions,
    };
    final draft = schema.readLegacy(options);
    final op = schema.operation(draft, [
      GenerationMedia(GenerationMediaRole.source, sourceImagePath),
    ]);
    final effective = schema.effective(draft, op);
    options.addAll(schema.legacyOptions(effective));
    options['imageTask'] = taskKey;

    final promptParts = <String>[
      if (node.processCorrection.trim().isNotEmpty) node.processCorrection.trim(),
      if (instruction.trim().isNotEmpty) instruction.trim(),
    ];
    final prompt = promptParts.join('\n');
    final llm = LLMService(database: _db);
    final response = await llm.request(
      modelIdentifier: model.id!,
      messages: [
        LLMMessage(
          role: LLMRole.user,
          content: prompt,
          attachments: [LLMAttachment.fromFile(File(sourceImagePath), _mimeOf(sourceImagePath))],
        ),
      ],
      contextId: contextId,
      options: options,
      useStream: false,
      isCancelled: isCancelled,
    );
    if (isCancelled()) throw const LLMCancelled();

    final savedPaths = <String>[];
    final itemLabels = <String>[];
    String? layerSetId;
    if (operation == WorkflowImageProcessOperation.layers && response.imageLayers.isNotEmpty) {
      layerSetId = 'wf_${runId}_${node.id}_$attempt';
    }
    final layerRepo = ImageLayerRepository(db: _db);
    for (var i = 0; i < response.generatedImages.length; i++) {
      if (isCancelled()) throw const LLMCancelled();
      final bytes = response.generatedImages[i];
      if (imageMimeFromBytes(bytes) == null) continue;
      final saved = await savePng(bytes, i);
      savedPaths.add(saved.path);
      final meta = i < response.imageLayers.length ? response.imageLayers[i] : null;
      itemLabels.add(meta?.name ?? '');
      if (layerSetId != null && meta != null) {
        try {
          await layerRepo.save(
            ImageLayer(
              path: saved.path,
              setId: layerSetId,
              zIndex: meta.zIndex,
              name: meta.name,
              description: meta.description,
              box: meta.box,
            ),
          );
        } catch (e) {
          onLog('Warning: could not record workflow layer ${meta.zIndex}: $e');
        }
      }
    }
    if (savedPaths.isEmpty) {
      throw StateError('Image processing node "${node.title}" returned no valid images.');
    }
    final reportedCost = response.metadata.isNotEmpty ? reportedCostOf(response.metadata) : null;
    return WorkflowImageResult(
      imagePaths: savedPaths,
      modelLabel: label,
      reportedCost: reportedCost,
      layerSetId: layerSetId,
      itemLabels: itemLabels,
    );
  }

  Future<LLMModel?> _resolveModel(WorkflowNode node) async {
    final models = await _db.getModels();
    if (node.modelDbId != null) {
      for (final m in models) {
        if (m.id == node.modelDbId) return m;
      }
    }
    if (node.modelIdFallback.isNotEmpty) {
      for (final m in models) {
        if (m.modelId == node.modelIdFallback) return m;
      }
    }
    return null;
  }

  Future<String> _resolveOutputDir(String? requested) async {
    var primary = requested ?? await _db.getSetting('output_directory');
    final legacy = await _db.getSetting('legacy_result_cache_directory');
    if (legacy != null && primary == legacy) primary = null;
    if (primary != null && primary.isNotEmpty) {
      try {
        if (await DirectoryAccessService.instance.restore(primary) ==
            DirectoryAccessStatus.available) {
          final dir = Directory(primary);
          if (!dir.existsSync()) await dir.create(recursive: true);
          return primary;
        }
      } catch (_) {}
    }
    return (await _media.resultsDirectory()).path;
  }

  LLMMessage? _lastAssistantMessage(PromptOptimizerSession session) {
    for (var i = session.history.length - 1; i >= 0; i--) {
      final msg = session.history[i];
      if (msg.role == LLMRole.assistant && msg.toolCalls.isEmpty && msg.content.trim().isNotEmpty) {
        return msg;
      }
    }
    return null;
  }

  String _mimeOf(String path) {
    final ext = p.extension(path).toLowerCase();
    if (ext == '.png') return 'image/png';
    if (ext == '.webp') return 'image/webp';
    if (ext == '.heic') return 'image/heic';
    if (ext == '.heif') return 'image/heif';
    return 'image/jpeg';
  }
}
