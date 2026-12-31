import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/file_utils.dart';
import '../../../core/video_magic.dart';
import '../../../models/task_item.dart';
import '../../llm/generation/generation_execution_context.dart';
import '../../llm/job_poll.dart';
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';
import '../../llm/output_spec.dart' show reportedCostOf;
import '../../privacy/ai_consent_service.dart';
import '../generation_result_text.dart';
import '../generation_task_data.dart';
import '../task_failure.dart';
import 'task_execution_context.dart';

/// Overall bound on a video job: every poll, and the download after it.
const Duration _videoJobDeadline = Duration(minutes: 30);
const videoJobOriginKey = 'video_job_origin';
final _videoOriginFormat = RegExp(r'^v1:[a-f0-9]{64}$');

/// The least time a finished job's download gets, even at the very end of
/// [_videoJobDeadline] — the job is already billed in full.
const Duration _videoDownloadFloor = Duration(minutes: 2);

/// Poll pacing for video jobs: first poll at once, then a mild backoff from
/// 7 s to a 20 s ceiling (it was a flat, uninterruptible 10 s).
Duration _videoPollInterval(int pollsSoFar) => Duration(seconds: math.min(5 + pollsSoFar * 2, 20));

extension VideoGenerateExecutor on TaskAttempt {
  Future<void> executeVideoGenerate() async {
    task.addLog('Start video generation with model: ${task.modelDbId ?? task.modelId}');

    final outputDir = await context.outputDirectory(task);

    // A job id persisted by an earlier run means the job was already accepted
    // — and billed. Resuming its poll is the only correct move; submitting
    // again would pay for the same video twice.
    final persistedOperation = task.operationName;
    final hasOrigin = task.parameters.containsKey(videoJobOriginKey);
    final String operationName;
    if (persistedOperation != null && persistedOperation.isNotEmpty) {
      if (!hasOrigin) throw VideoJobOriginFailure.missing;
      operationName = persistedOperation;
      task.addLog(
        'Resuming upstream job $operationName submitted by an earlier run; '
        'no new job is submitted.',
      );
    } else {
      if (hasOrigin ||
          task.operationSurface != null ||
          task.parameters.containsKey('video_usage_row_id')) {
        throw VideoJobOriginFailure.invalid;
      }
      operationName = await _submitVideoJob();
    }
    if (context.isDisposed()) return;
    final origin = task.parameters[videoJobOriginKey];
    if (origin is! String || !_videoOriginFormat.hasMatch(origin)) {
      throw VideoJobOriginFailure.invalid;
    }
    if (!cancelled()) context.emit(task.id, TaskEventType.progress, 0.05);

    // Polling through the shared loop (standard 14 §3): a failed poll is
    // ridden out up to three times in a row — a single one used to kill a
    // paid job — the sleep between polls is sliced so cancel lands within
    // half a second, and the interval backs off gently. Giving up is
    // LLMJobAbandoned, which names the job id.
    final jobStart = DateTime.now();
    final Map<String, dynamic> done;
    late LLMModelConfig pollConfig;
    try {
      done = await pollJobUntilDone<Map<String, dynamic>>(
        job: 'Video job $operationName',
        jobId: operationName,
        deadline: _videoJobDeadline,
        interval: _videoPollInterval,
        sleepBeforeFirstPoll: false,
        isCancelled: cancelled,
        // A terminal job state is thrown by the poll with no status code and
        // is not retryable; only transport failures and 5xx/429 polls count
        // toward the tolerance.
        isTransient: LLMService.isRetryable,
        logger: (msg, {level = 'INFO'}) {
          task.addLog(level == 'INFO' ? msg : '$level: $msg');
          context.notify();
        },
        fetch: () async {
          final poll = await context.llm.checkOperation(
            modelIdentifier: task.modelDbId ?? task.modelId,
            operationName: operationName,
            operationSurface: task.operationSurface,
            origin: origin,
            contextId: task.id,
            isCancelled: cancelled,
          );
          pollConfig = poll.config;
          return poll.status;
        },
        interpret: (opStatus) {
          if (opStatus['done'] == true) return opStatus;
          if (cancelled()) return null;
          task.addLog('Generation in progress...');
          context.emit(task.id, TaskEventType.progress, 0.5); // Placeholder progress
          return null;
        },
      );
    } on LLMCancelled {
      if (context.isDisposed()) return;
      // The local task is over either way; this only decides whether the
      // upstream one goes with it. Most surfaces have no cancel and answer
      // null without a request — see LLMDispatcher.cancelOperation.
      final String? action;
      try {
        action = await context.llm.cancelOperation(
          modelIdentifier: task.modelDbId ?? task.modelId,
          operationName: operationName,
          operationSurface: task.operationSurface,
          origin: origin,
          contextId: task.id,
        );
      } on VideoJobOriginFailure catch (error) {
        task.addLog(videoJobOriginMessage(error, context.locale()));
        return;
      }
      task.addLog(
        action == null
            ? 'Cancelled locally; the upstream job was left running.'
            : 'Cancelled locally; upstream reports "$action".',
      );
      // Cancelled upstream too: there is no job left to resume.
      if (action != null) await _forgetVideoJob(task);
      return;
    } on LLMApiException catch (e) {
      if (e.isJobEnded) await _forgetVideoJob(task);
      rethrow;
    }

    // What the terminal poll knows that the submit could only estimate: the
    // length rendered and, on xAI, the charge itself.
    {
      final settle = videoSettlementOf(done);
      await context.llm.settleVideoUsage(
        modelIdentifier: task.modelDbId ?? task.modelId,
        operationName: operationName,
        usageRowId: LLMService.videoUsageRowId(operationName, scope: task.id),
        renderedSeconds: settle?.renderedSeconds,
        evidence: {
          if (done['input_video_seconds'] != null) ...{
            'input_seconds': done['input_video_seconds'],
            'input_seconds_source': 'reported',
          },
          'protocol': task.operationSurface,
          if (done['input_image_count'] != null) 'input_images': done['input_image_count'],
          if (done['output_size'] != null) 'output_size': done['output_size'],
        },
        reportedCost: settle?.reportedCost,
        options: task.generationOptions,
        contextId: task.id,
      );
    }

    final response = done['response'] as Map?;
    final generated = response?['generateVideoResponse'] as Map?;
    final samples = generated?['generatedSamples'] as List?;
    final Map? video = samples != null && samples.isNotEmpty
        ? ((samples.first as Map?)?['video'] as Map?)
        : null;
    final videoUri = video?['uri'] as String?;
    if (videoUri == null || videoUri.isEmpty) {
      await _forgetVideoJob(task);
      throw Exception('Operation $operationName finished without a video URL.');
    }
    // The protocol that produced the URL decided whether it may carry the
    // channel's key (signed storage links must not).
    final requiresAuth = video?[videoRequiresAuthKey] == true;

    if (cancelled()) return;

    // Download, bounded by what is left of the job deadline — with a floor,
    // because a job that finished at minute 29 was billed in full and is
    // still worth fetching.
    task.addLog(
      videoUri.startsWith('data:')
          ? 'Downloading video from: inline base64 payload (${videoUri.length} chars)'
          : 'Downloading generated video.',
    );
    context.emit(task.id, TaskEventType.progress, 0.8);

    var budget = _videoJobDeadline - DateTime.now().difference(jobStart);
    if (budget < _videoDownloadFloor) budget = _videoDownloadFloor;
    final headers = requiresAuth
        ? context.llm.videoDownloadHeaders(pollConfig)
        : const <String, String>{};
    final downloaded = File(
      await _downloadVideo(
        videoUri,
        task,
        outputDir,
        config: pollConfig,
        headers: headers,
        budget: budget,
      ),
    );
    final file = task.parameters['origin'] == 'mcp'
        ? File(await downloaded.resolveSymbolicLinks())
        : downloaded;
    final downloadPath = file.path;

    task.resultPaths.add(downloadPath);
    await saveGenerationResultText(task, downloadPath);
    if (cancelled()) return;
    context.emit(
      task.id,
      TaskEventType.imageResult,
      downloadPath,
    ); // Reusing imageResult for video path
    task.addLog('Saved video to: $downloadPath');

    context.onFile(file);
  }

  /// Drops [task]'s upstream job id once the job is known to be over with
  /// nothing to fetch — failed, cancelled, expired, filtered, or finished
  /// without a video — so the task stops offering to resume it
  /// (TaskQueueService.canResumeVideoJob); a retry submits a new one. The
  /// id stays in the task log.
  Future<void> _forgetVideoJob(TaskItem task) async {
    if (task.operationName == null) return;
    task.addLog(
      'Upstream job ${task.operationName} is over and cannot be '
      'resumed.',
    );
    task.operationName = null;
    task.operationSurface = null;
    task.parameters.remove(videoJobOriginKey);
    task.parameters.remove('video_usage_row_id');
    await context.database.saveTask(task);
  }

  /// Builds the request, submits the job, and persists its id and surface
  /// before anything else can fail. Returns the operation id.
  Future<String> _submitVideoJob() async {
    // 1. Prepare messages and attachments
    final attachments = <LLMAttachment>[];

    if (task.generationOptions['sourceVideoPath'] case final String path) {
      attachments.add(
        LLMAttachment.fromFile(
          File(path),
          context.mimeTypeForPath(path),
          referenceType: LLMReferenceType.sourceVideo,
        ),
      );
    }
    // First frame
    final firstFramePath = task.generationOptions['firstFramePath'] as String?;
    if (firstFramePath != null && firstFramePath.isNotEmpty) {
      attachments.add(
        await context.buildReferenceAttachment(
          task,
          firstFramePath,
          referenceType: LLMReferenceType.firstFrame,
        ),
      );
      task.addLog('Added first frame: ${p.basename(firstFramePath)}');
    }

    // Last frame
    final lastFramePath = task.generationOptions['lastFramePath'] as String?;
    if (lastFramePath != null && lastFramePath.isNotEmpty) {
      attachments.add(
        await context.buildReferenceAttachment(
          task,
          lastFramePath,
          referenceType: LLMReferenceType.lastFrame,
        ),
      );
      task.addLog('Added last frame: ${p.basename(lastFramePath)}');
    }

    // Reference images
    final referenceImagePaths = task.generationOptions['referenceImagePaths'] as List<dynamic>?;
    if (referenceImagePaths != null) {
      for (final path in referenceImagePaths) {
        final pathStr = path as String;
        attachments.add(
          await context.buildReferenceAttachment(
            task,
            pathStr,
            referenceType: LLMReferenceType.asset,
          ),
        );
        task.addLog('Added reference image: ${p.basename(pathStr)}');
      }
    }

    for (final (key, role) in [
      ('referenceVideoPaths', LLMReferenceType.referenceVideo),
      ('referenceAudioPaths', LLMReferenceType.referenceAudio),
    ]) {
      for (final path in (task.generationOptions[key] as List?) ?? []) {
        // Audio/video never goes through image recompression.
        attachments.add(
          LLMAttachment.fromFile(
            File(path as String),
            context.mimeTypeForPath(path),
            referenceType: role,
          ),
        );
      }
    }
    final messages = [
      LLMMessage(
        role: LLMRole.user,
        content: task.generationOptions['prompt'] ?? '',
        attachments: attachments,
      ),
    ];

    // 2. Start Long Running Operation
    final ticket = await context.llm.startLongRunning(
      modelIdentifier: task.modelDbId ?? task.modelId,
      messages: messages,
      contextId: task.id,
      // A function cannot be persisted in task.parameters, so attach the
      // live cancellation probe only to this request copy. LLMService turns
      // it into an AbortableRequest trigger while the job is being submitted.
      options: {
        ...task.generationOptions,
        ...GenerationExecutionContext(isCancelled: cancelled).legacyOptions,
      },
    );

    // Keep the ticket, protocol, and target identity in the same durable write.
    task.operationName = ticket.name;
    task.operationSurface = ticket.surfaceId;
    task.parameters[videoJobOriginKey] = ticket.origin;
    task.parameters['video_usage_row_id'] = LLMService.videoUsageRowId(ticket.name, scope: task.id);
    await context.database.saveTask(task);

    task.addLog('LRO started: ${ticket.name}');
    return ticket.name;
  }

  String _videoStem(TaskItem task) {
    final prefix = FileUtils.safeFilenamePrefix(
      '${task.parameters['imagePrefix'] ?? 'video'}',
      fallback: 'video',
    );
    final suffix = task.parameters['origin'] == 'mcp' ? '_${const Uuid().v4()}' : '';
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}$suffix';
  }

  /// Downloads a finished video: one retry, bounded by [budget], and only a
  /// real video container is kept (standard 14 §3.4). Inline `data:` payloads
  /// (such as Vertex AI Veo responses) are decoded directly without HTTP.
  Future<String> _downloadVideo(
    String url,
    TaskItem task,
    String outputDir, {
    required LLMModelConfig config,
    required Map<String, String> headers,
    required Duration budget,
  }) async {
    if (cancelled()) throw const LLMCancelled();
    if (url.startsWith('data:')) {
      final Uint8List bytes;
      try {
        bytes = UriData.parse(url).contentAsBytes();
      } on FormatException {
        throw const FormatException('Invalid inline video payload.');
      }
      final head = Uint8List.sublistView(bytes, 0, math.min(bytes.length, videoMagicHeadLength));
      final extension = videoExtensionFromBytes(head);
      if (extension == null) {
        throw Exception('Inline video payload is not a video (${bytes.length} bytes).');
      }
      final path = p.join(outputDir, '${_videoStem(task)}$extension');
      await File(path).writeAsBytes(bytes, flush: true);
      return path;
    }

    final deadline = DateTime.now().add(budget);
    Object? lastError;
    for (var attempt = 1; attempt <= 2; attempt++) {
      if (cancelled()) throw const LLMCancelled();
      if (!DateTime.now().isBefore(deadline)) break;
      try {
        return await _downloadVideoOnce(url, task, outputDir, config, headers, deadline);
      } on AiConsentRequired {
        rethrow;
      } on LLMCancelled {
        rethrow;
      } catch (e) {
        // Client and parse failures may embed the URL, including its signature.
        lastError = e is http.ClientException || e is FormatException ? e.runtimeType : e;
        task.addLog('Video download attempt $attempt failed: $lastError');
        if (e is FileSystemException && (Platform.isMacOS || Platform.isIOS)) {
          outputDir = (await context.media.resultsDirectory()).path;
          task.warnings.add('Video download will retry in persistent app storage.');
        }
        if (attempt == 1) {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
    }
    throw Exception(
      'Video download failed after one retry: '
      '${lastError ?? 'the job deadline passed'}. The job itself finished '
      'upstream and can be resumed.',
    );
  }

  /// One download attempt, written to a `.part` file that becomes the result
  /// only after its leading bytes prove a video container. A non-200, an HTML
  /// error page served as 200, a stalled body or a cancel deletes the partial
  /// file instead of leaving an unplayable `.mp4` in the output folder.
  Future<String> _downloadVideoOnce(
    String url,
    TaskItem task,
    String outputDir,
    LLMModelConfig config,
    Map<String, String> headers,
    DateTime deadline,
  ) async {
    Duration left() {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('Video download ran past the job deadline.');
      }
      return remaining;
    }

    final client = config.createClient();
    File? part;
    try {
      final request = http.Request('GET', Uri.parse(url))..headers.addAll(headers);
      final response = await client.send(request).timeout(left());
      if (response.statusCode != 200) {
        throw Exception('Failed to download video: HTTP ${response.statusCode}');
      }

      final stem = _videoStem(task);
      part = File(p.join(outputDir, '$stem.part'));
      final sink = part.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream.timeout(const Duration(seconds: 60))) {
          if (cancelled()) throw const LLMCancelled();
          left();
          sink.add(chunk);
          received += chunk.length;
        }
      } finally {
        await sink.close();
      }

      final raf = await part.open();
      final Uint8List head;
      try {
        head = await raf.read(videoMagicHeadLength);
      } finally {
        await raf.close();
      }
      final extension = videoExtensionFromBytes(head);
      if (extension == null) {
        throw Exception(
          'Downloaded body is not a video ($received bytes, content-type '
          '${response.headers['content-type'] ?? 'none'}) — most likely an error '
          'page or an expired link.',
        );
      }

      final saved = await part.rename(p.join(outputDir, '$stem$extension'));
      part = null;
      return saved.path;
    } catch (_) {
      final leftover = part;
      if (leftover != null) {
        try {
          if (await leftover.exists()) await leftover.delete();
        } catch (_) {
          // Best effort: a partial file that cannot be removed is still
          // better reported than hidden behind a second error.
        }
      }
      rethrow;
    } finally {
      client.close();
    }
  }
}

/// What a finished video job's envelope lets the submit row be settled by:
/// the seconds rendered ([videoRenderedSecondsKey]) and the cost the
/// provider reported ([reportedCostKey]), either alone or both. Null when
/// the envelope says neither — the row then stays as the submit priced it.
/// Pure, so the seam between the poll and [LLMService.settleVideoUsage] is
/// pinned on its own (`video_settlement_test.dart`).
({num? renderedSeconds, double? reportedCost})? videoSettlementOf(Map<String, dynamic> done) {
  final rendered = done[videoRenderedSecondsKey];
  final reported = reportedCostOf(done);
  if (rendered is! num && reported == null) return null;
  return (renderedSeconds: rendered is num ? rendered : null, reportedCost: reported);
}
