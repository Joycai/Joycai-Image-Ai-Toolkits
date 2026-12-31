import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_node.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/image_layer_repository.dart';
import 'package:joycai_image_ai_toolkits/services/files/persistent_media_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/output_spec.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_node_runner.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

Uint8List _bytes(int slot) => Uint8List.fromList([0xff, 0xd8, 0xff, slot]);

class _Workspace implements ImageProcessingService {
  final started = <String>[];
  final second = Completer<void>();
  bool fail = false;

  @override
  Future<ImageProcessingSource> loadSource(String path) async =>
      ImageProcessingSource(path: path, name: 'input', width: 1, height: 1, png: _bytes(0));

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
    started.add(execution!.usageRowId);
    if (target.slot == 0) {
      await second.future;
      if (cancelled()) throw const LLMCancelled();
    } else if (target.slot == 1) {
      // Resolve slot 0 after slot 1 to force out-of-order completion.
      scheduleMicrotask(second.complete);
      if (fail) throw StateError('provider failure');
    }
    return _bytes(target.slot);
  }
}

void main() {
  sqfliteFfiInit();

  test('native results retain layer offsets and cost when an image is invalid', () {
    final output = WorkflowProcessedImages.fromNative(
      LLMResponse(
        text: '',
        generatedImages: [Uint8List(0), _bytes(1), _bytes(2)],
        imageLayers: const [
          null,
          GeneratedImageLayer(zIndex: 7, name: 'sky'),
        ],
        metadata: const {reportedCostKey: 0.25},
      ),
    );
    expect(output.reportedCost, 0.25);
    final images = output.images.toList();
    expect(images.first, isNull);
    expect(images[1]!.slot, 1);
    expect(images[1]!.label, 'sky');
    expect(images[1]!.layer!.zIndex, 7);
    expect(images[2]!.layer, isNull);
  });

  group('workflow workspace', () {
    late _Workspace workspace;
    late Future<WorkflowImageResult> Function() run;
    late ImageLayerRepository layers;
    late List<File> saved;
    late bool cancelled;
    setUp(() async {
      final db = await openTestDatabase();
      addTearDown(() => closeTestDatabase(db));
      final previous = ImageLayerRepository.layeredPaths.value;
      addTearDown(() => ImageLayerRepository.layeredPaths.value = previous);
      final dir = await Directory.systemTemp.createTemp('workflow-process-');
      addTearDown(() => dir.delete(recursive: true));
      final channel = await db.addChannel(
        LLMChannel(
          displayName: 'Google',
          type: Vendors.officialGoogle,
          endpoint: 'https://generativelanguage.googleapis.com/v1beta',
          apiKey: 'k',
        ),
      );
      final model = await db.addModel(
        LLMModel(
          channelId: channel,
          modelId: 'gemini-nano-banana-3',
          modelName: 'NB3',
          tag: 'image',
        ),
      );
      layers = ImageLayerRepository(db: db);
      workspace = _Workspace();
      saved = [];
      cancelled = false;
      final runner = WorkflowNodeRunner(
        database: db,
        mediaStorage: PersistentMediaService(dataDirectory: () async => dir.path),
        imageProcessing: workspace,
      );
      run = () => runner.runImageProcessNode(
        runId: 'r',
        node: WorkflowNode(
          id: 'p',
          type: WorkflowNodeType.imageProcess,
          title: 'Layers',
          x: 0,
          y: 0,
          config: {'operation': 'layers', 'modelDbId': model},
        ),
        attempt: 2,
        sourceImagePath: 'input',
        instruction: 'a,b,c',
        outputDirectory: null,
        isCancelled: () => cancelled,
        onImageSaved: saved.add,
        onLog: (_) {},
      );
    });

    test('persists in slot order with a distinct usage key for each target', () async {
      final result = await run();
      expect(workspace.started, [for (var i = 0; i < 4; i++) 'workflow:r:p:2:s$i']);
      expect(result.itemLabels, ['background', 'a', 'b', 'c']);
      expect(result.imagePaths, saved.map((file) => file.path));
      expect(result.layerSetId, 'wf_r_p_2');
      for (var i = 0; i < 4; i++) {
        expect(await saved[i].readAsBytes(), _bytes(i));
        final layer = await layers.findByPath(saved[i].path);
        expect(layer!.zIndex, i);
        expect(layer.name, result.itemLabels[i]);
        expect(layer.setId, result.layerSetId);
      }
    });

    test('a provider failure stops new requests and publishes no partial files', () async {
      workspace.fail = true;
      await expectLater(
        run(),
        throwsA(isA<StateError>().having((e) => e.message, 'cause', 'provider failure')),
      );
      expect(workspace.started, hasLength(2));
      expect(saved, isEmpty);
    });

    test('cancellation before scheduling skips all targets', () async {
      cancelled = true;
      await expectLater(run(), throwsA(isA<LLMCancelled>()));
      expect(workspace.started, isEmpty);
      expect(saved, isEmpty);
    });
  });
}
