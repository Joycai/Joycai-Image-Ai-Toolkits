import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/files/persistent_media_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:path/path.dart' as p;

class ImageDecompositionFixture {
  ImageDecompositionFixture(this.db, this.root, this.sourcePath, this.modelId, this.service);

  final DatabaseService db;
  final Directory root;
  final String sourcePath;
  final int modelId;
  final DecompositionTestService service;

  static Future<ImageDecompositionFixture> create(DatabaseService db, Directory root) async {
    final channel = await db.addChannel(
      LLMChannel(
        displayName: 'Studio',
        endpoint: 'https://generativelanguage.googleapis.com/v1beta',
        apiKey: 'offline-fixture',
        type: Vendors.officialGoogle,
      ),
    );
    final model = await db.addModel(
      LLMModel(
        modelId: 'gemini-nano-banana-3',
        modelName: 'Nano Banana 3',
        tag: 'image',
        channelId: channel,
      ),
    );
    final path = p.join(root.path, 'sample.png');
    final png = img.encodePng(img.Image(width: 4, height: 3));
    await File(path).writeAsBytes(png);
    return ImageDecompositionFixture(db, root, path, model, DecompositionTestService(png));
  }

  TaskQueueService createQueue({ImageProcessingService? service, bool preserve = false}) =>
      TaskQueueService(
        database: db,
        mediaStorage: PersistentMediaService(dataDirectory: () async => root.path),
        preserveTaskInputs: preserve,
        imageProcessing: service ?? this.service,
      );
}

class DecompositionTestService extends ImageProcessingService {
  DecompositionTestService(this.png) : super(request: (_, _, _, _) => fail('Unexpected transport'));

  final Uint8List png;
  final calls =
      <
        ({
          ImageProcessingSource source,
          ImageProcessingTarget target,
          String correction,
          ImageProcessingSize imageSize,
          bool Function() cancelled,
          ImageProcessingExecution? execution,
        })
      >[];
  List<int> get slots => calls.map((call) => call.target.slot).toList();

  int? failSlot;
  Object failure = LLMApiException('Fixture rejected request', statusCode: 403);
  Future<void> Function(ImageProcessingTarget)? onProcess;
  Uint8List? Function(ImageProcessingTarget)? onResult;

  @override
  Future<ImageProcessingSource> loadSource(String path) async {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodePng(bytes);
    final hasTransparency =
        decoded != null &&
        decoded.hasAlpha &&
        decoded.any((pixel) => pixel.a < decoded.maxChannelValue);
    return ImageProcessingSource(
      path: path,
      name: p.basename(path),
      width: decoded?.width ?? 4,
      height: decoded?.height ?? 3,
      png: bytes,
      hasTransparency: hasTransparency,
    );
  }

  @override
  Future<Uint8List> process({
    required ImageProcessingSource source,
    required ImageProcessingTarget target,
    required int modelId,
    required bool Function() cancelled,
    String correction = '',
    ImageProcessingSize imageSize = ImageProcessingSize.s2k,
    ImageProcessingExecution? execution,
  }) async {
    calls.add((
      source: source,
      target: target,
      correction: correction,
      imageSize: imageSize,
      cancelled: cancelled,
      execution: execution,
    ));
    await onProcess?.call(target);
    if (target.slot == failSlot) throw failure;
    return onResult?.call(target) ?? png;
  }
}

Future<void> waitForDecomposition(TaskQueueService queue, String id, TaskStatus status) async {
  final done = Completer<void>();
  void check() {
    if (!done.isCompleted &&
        queue.queue.any((task) => task.id == id && task.status == status) &&
        (!{TaskStatus.failed, TaskStatus.completed, TaskStatus.cancelled}.contains(status) ||
            !queue.isDecompositionExecuting(id))) {
      done.complete();
    }
  }

  queue.addListener(check);
  try {
    check();
    await done.future.timeout(const Duration(seconds: 10));
  } finally {
    queue.removeListener(check);
  }
}
