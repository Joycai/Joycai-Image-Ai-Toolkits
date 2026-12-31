import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/file_utils.dart';
import '../../../core/image_magic.dart';
import '../../../models/image_layer.dart';
import '../../../models/task_item.dart';
import '../../db/repositories/image_layer_repository.dart';
import '../../llm/generation/generation_execution_context.dart';
import '../../llm/image_job.dart';
import '../../llm/llm_types.dart';
import '../generation_result_text.dart';
import '../generation_task_data.dart';
import '../task_failure.dart';
import 'task_execution_context.dart';

/// Why an image task that ran to the end still failed, or null when at least
/// one image was saved.
///
/// Zero results is a failure, not an empty success: a chat-surface image
/// model that answers in prose (a refusal, "I can't draw that", a question
/// back) returns HTTP 200 with no image, and the queue used to mark that task
/// completed with nothing in the gallery. The model's own words are the only
/// explanation the user gets, so they travel in the message.
@visibleForTesting
String? imageTaskFailure({
  required int received,
  required int unrecognised,
  required String reply,
}) {
  if (received > 0 && unrecognised < received) return null;
  final trimmed = reply.trim();
  final said = trimmed.isEmpty
      ? ''
      : ' Model said: ${trimmed.length > 500 ? '${trimmed.substring(0, 500)}…' : trimmed}';
  if (received == 0) return 'The model returned no image.$said';
  return 'None of the $received returned result(s) is a '
      'recognisable image; nothing was saved.$said';
}

extension ImageProcessExecutor on TaskAttempt {
  Future<void> executeImageProcess() async {
    task.addLog('Start processing with model: ${task.modelDbId ?? task.modelId}');

    final outputDir = await context.outputDirectory(task);

    final resumeJob = task.operationName == null
        ? null
        : ImageJob.fromJson(task.parameters[ImageJob.taskKey]);
    if (task.operationName != null &&
        (resumeJob == null ||
            resumeJob.id != task.operationName ||
            task.operationSurface != ImageJob.surface)) {
      throw LLMJobAbandoned(task.operationName!, 'Image task recovery data is missing.');
    }
    final attachments = resumeJob != null
        ? <LLMAttachment>[]
        : await Future.wait(
            task.generationImagePaths.map((path) => context.buildReferenceAttachment(task, path)),
          );

    final messages = [
      LLMMessage(
        role: LLMRole.user,
        content: task.generationOptions['prompt'] ?? '',
        attachments: attachments,
      ),
    ];

    final actualUseStream = resumeJob == null && await context.shouldUseStream(task);

    // A fresh map, not a mutation of task.parameters: the probe is a function
    // value and task.parameters is persisted as JSON. Only the async image
    // task loop reads it — a cancelled task stops polling within ~1 s instead
    // of riding the job out.
    final requestOptions = <String, dynamic>{
      ...task.generationOptions,
      ImageJob.resumeKey: ?resumeJob,
      ImageJob.callbackKey: (ImageJob job) async {
        if (!canCheckpoint()) return;
        task.operationName = job.id;
        task.operationSurface = ImageJob.surface;
        task.parameters[ImageJob.taskKey] = job.toJson();
        await context.database.saveTask(task);
        context.notify();
      },
      ...GenerationExecutionContext(isCancelled: cancelled).legacyOptions,
    };

    var received = 0;
    var unrecognised = 0;
    final reply = StringBuffer();
    final prefix = FileUtils.safeFilenamePrefix(
      '${task.parameters['imagePrefix'] ?? 'result'}',
      fallback: 'result',
    );
    // One decomposition per request: every layer this run saves shares it.
    final layerSetId = '${task.id}_${DateTime.now().millisecondsSinceEpoch}';
    Future<void> save(Uint8List bytes, [GeneratedImageLayer? layer]) async {
      final i = received++;
      // Refused rather than defaulted to `.png`: bytes no image format
      // recognises are an HTML error page or a truncated body, and writing
      // them out put an unopenable file in the gallery under a success.
      if (imageMimeFromBytes(bytes) == null) {
        unrecognised++;
        task.warnings.add('An invalid image returned by the provider was skipped.');
        task.addLog(
          'Warning: result ${i + 1} is not a recognisable image '
          '(${bytes.length} bytes) and was not saved.',
        );
        return;
      }
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      // Named by what the bytes are, not by what any header claimed. Relays
      // have returned JPEG under `mimeType: image/png`, and `b64_json`
      // carries no type at all — every result used to be written as `.png`
      // regardless.
      final suffix = task.parameters['origin'] == 'mcp' ? '_${const Uuid().v4()}' : '';
      final fileName = '${prefix}_${timestamp}_$i$suffix${imageExtensionFromBytes(bytes)}';
      final preferredPath = p.join(outputDir, fileName);
      final saved = await context.media.saveResult(
        bytes,
        preferredPath,
        allowFallback: Platform.isMacOS || Platform.isIOS,
      );
      if (saved.path != preferredPath) {
        task.warnings.add('Output became unavailable; the result was saved in app storage.');
      }
      final file = task.parameters['origin'] == 'mcp'
          ? File(await saved.resolveSymbolicLinks())
          : saved;
      final filePath = file.path;
      task.resultPaths.add(filePath);
      await saveGenerationResultText(task, filePath);
      if (layer != null) await _recordLayer(task, filePath, layerSetId, layer);
      // Persist every delivered image before exposing it outside the executor.
      await context.database.saveTask(task);
      if (cancelled()) return;
      context.emit(task.id, TaskEventType.imageResult, filePath);
      task.addLog('Saved result image to: $filePath');

      context.onFile(file);
    }

    if (actualUseStream) {
      final stream = context.llm.requestStream(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        contextId: task.id,
        options: requestOptions,
      );

      await for (final chunk in stream) {
        if (cancelled()) break;

        if (chunk.textPart != null) {
          reply.write(chunk.textPart);
          context.emit(task.id, TaskEventType.textChunk, chunk.textPart);
          task.addLog('AI: ${chunk.textPart}');
          context.notify();
        }

        if (chunk.imagePreview != null && imageMimeFromBytes(chunk.imagePreview!) != null) {
          task.imagePreview = chunk.imagePreview;
          context.emit(task.id, TaskEventType.imagePreview);
          context.notify();
        }

        // Saved the moment it arrives, not when the stream ends: on a route
        // that streams images one by one (Seedream on Ark) the first of a
        // group lands minutes before the last, and one that fails late no
        // longer takes the finished — and billed — ones with it.
        if (chunk.imagePart != null) {
          task.imagePreview = null;
          task.addLog('Received image chunk.');
          await save(chunk.imagePart!, chunk.imageLayer);
          context.notify();
        }
      }
    } else {
      final response = await context.llm.request(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        options: requestOptions,
        useStream: false,
      );

      if (cancelled()) return;
      if (response.text.isNotEmpty) {
        reply.write(response.text);
        context.emit(task.id, TaskEventType.textChunk, response.text);
        task.addLog('AI: ${response.text}');
      }

      for (final (i, bytes) in response.generatedImages.indexed) {
        if (cancelled()) break;
        await save(bytes, i < response.imageLayers.length ? response.imageLayers[i] : null);
      }
    }

    task.addLog('LLM Task finished.');

    if (cancelled()) return;

    final failure = imageTaskFailure(
      received: received,
      unrecognised: unrecognised,
      reply: reply.toString(),
    );
    if (failure != null) throw ImageGenerationFailure(failure);
  }

  /// Records where a saved decomposition file belongs, so the layer canvas
  /// can stack it back. Before the result event, so a gallery refreshed by
  /// that event already sees the row. A failure costs the placement, never
  /// the image: it is logged and the task carries on.
  Future<void> _recordLayer(
    TaskItem task,
    String path,
    String setId,
    GeneratedImageLayer layer,
  ) async {
    try {
      await ImageLayerRepository(db: context.database).save(
        ImageLayer(
          path: path,
          setId: setId,
          zIndex: layer.zIndex,
          name: layer.name,
          description: layer.description,
          box: layer.box,
        ),
      );
      task.addLog(
        layer.zIndex == 0
            ? 'Layer decomposition: saved the base.'
            : 'Layer decomposition: saved layer ${layer.zIndex}'
                  '${layer.name == null ? '' : ' (${layer.name})'} at ${layer.box}.',
      );
    } catch (e) {
      task.addLog(
        'Warning: could not record layer ${layer.zIndex} of '
        '$path — the image is saved, its placement is not ($e).',
      );
    }
  }
}
