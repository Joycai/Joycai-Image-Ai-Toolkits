import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../models/llm_model.dart';
import '../../../models/task_item.dart';
import '../../db/database_service.dart';
import '../../files/directory_access_service.dart';
import '../../files/persistent_media_service.dart';
import '../../llm/image_compression.dart';
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';
import '../generation_task_data.dart';

Map<String, dynamic> _compressReferenceInIsolate(Map<String, dynamic> input) {
  final result = ImageCompressor.compress(input['bytes'] as Uint8List, input['mimeType'] as String);
  return {'bytes': result.bytes, 'mimeType': result.mimeType};
}

/// Long-lived dependencies and live event sinks. Queue membership and
/// scheduling stay private to the queue.
class TaskExecutionContext {
  const TaskExecutionContext({
    required this.database,
    required this.media,
    required this.llm,
    required this.notify,
    required this.emit,
    required this.onFile,
    required this.locale,
    required this.isDisposed,
  });
  final DatabaseService database;
  final PersistentMediaService media;
  final LLMService llm;
  final void Function() notify;
  final void Function(String, TaskEventType, [dynamic]) emit;
  final void Function(File) onFile;
  final Locale? Function() locale;
  final bool Function() isDisposed;
  Future<bool> shouldUseStream(TaskItem task) async {
    if (!task.useStream) return false;
    if (task.modelDbId == null) return true; // Fallback for legacy

    final models = await database.getModels();
    final model = models.cast<LLMModel?>().firstWhere(
      (m) => m?.id == task.modelDbId,
      orElse: () => null,
    );

    if (model != null) {
      if (!model.supportsStream) {
        task.addLog('Model does not support streaming. Falling back to standard request.');
        return false;
      }
    }
    return true;
  }

  /// Builds a reference-image attachment, optionally pre-compressing it when
  /// the user opted in via the workbench "compress reference images" toggle
  /// (`task.parameters['compressReferenceImages']`). [referenceType] is
  /// preserved either way so Veo instance placement (first/last frame vs
  /// asset) keeps working on the compressed bytes.
  Future<LLMAttachment> buildReferenceAttachment(
    TaskItem task,
    String path, {
    LLMReferenceType referenceType = LLMReferenceType.media,
  }) async {
    final mimeType = mimeTypeForPath(path);
    if (task.parameters['compressReferenceImages'] != true || task.generationSourceNeedsAlpha) {
      return LLMAttachment.fromFile(File(path), mimeType, referenceType: referenceType);
    }
    final raw = await File(path).readAsBytes();
    if (raw.length <= ImageCompressor.maxBytes) {
      return LLMAttachment.fromFile(File(path), mimeType, referenceType: referenceType);
    }
    final compressed = await compute(_compressReferenceInIsolate, {
      'bytes': raw,
      'mimeType': mimeType,
    });
    return LLMAttachment.fromBytes(
      compressed['bytes'] as Uint8List,
      compressed['mimeType'] as String,
      referenceType: referenceType,
    );
  }

  String mimeTypeForPath(String path) {
    final ext = p.extension(path).toLowerCase();
    if (ext == '.mp4') return 'video/mp4';
    if (ext == '.mov') return 'video/quicktime';
    if (ext == '.mp3') return 'audio/mpeg';
    if (ext == '.wav') return 'audio/wav';
    if (ext == '.heic') return 'image/heic';
    if (ext == '.heif') return 'image/heif';
    if (ext == '.png') return 'image/png';
    if (ext == '.webp') return 'image/webp';
    return 'image/jpeg';
  }

  /// Checks if primary output is writable, returns it or falls back to Result Cache.
  Future<String> outputDirectory(TaskItem task) async {
    String? primary =
        task.parameters['outputDirectory'] as String? ??
        await database.getSetting('output_directory');
    final legacy = await database.getSetting('legacy_result_cache_directory');
    if (legacy != null && primary == legacy) primary = null;

    // Resolve durable fallback here too: task startup must not depend on a
    // gallery reload having initialized a database setting.
    Future<String?> fallback() async =>
        Platform.isIOS || Platform.isMacOS ? (await media.resultsDirectory()).path : null;

    if (primary == null || primary.isEmpty) {
      final path = await fallback();
      if (path != null) return path;
      throw Exception('Output directory not set!');
    }

    try {
      if (await DirectoryAccessService.instance.restore(primary) !=
          DirectoryAccessStatus.available) {
        throw FileSystemException('Output directory requires authorization', primary);
      }
      final dir = Directory(primary);
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      // Test writability
      final testFile = File(p.join(primary, '.write_test_${task.id}'));
      await testFile.writeAsString('test');
      await testFile.delete();
      return primary;
    } catch (e) {
      task.warnings.add('The output folder is unavailable; using the result cache when available.');
      task.addLog(
        'Warning: Primary output directory is unwritable ($e). Falling back to Result Cache.',
      );
      final path = await fallback();
      if (path != null) return path;
      rethrow;
    }
  }
}

/// Captured once per run. A late provider callback must never target the
/// next attempt of the same task, even when its ID is unchanged.
class TaskAttempt {
  const TaskAttempt(
    this.context,
    this.task, {
    required this.cancelled,
    required this.canCheckpoint,
  });
  final TaskExecutionContext context;
  final TaskItem task;
  final bool Function() cancelled;
  final bool Function() canCheckpoint;
}
