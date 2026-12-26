import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/image_layer_repository.dart';
import 'package:joycai_image_ai_toolkits/services/media/decomposition_export_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();

  Uint8List solidPng(int r, int g, int b) {
    final im = img.Image(width: 8, height: 8, numChannels: 4);
    img.fillRect(im, x1: 0, y1: 0, x2: 7, y2: 7, color: img.ColorRgba8(r, g, b, 255));
    return img.encodePng(im);
  }

  test(
    'exports komarig/v1 bundle cleanly, avoids overwrites, and registers ImageLayerSet',
    () async {
      final db = await openTestDatabase();
      final dir = await Directory.systemTemp.createTemp('komarig-export-');
      addTearDown(() async {
        await closeTestDatabase(db);
        await dir.delete(recursive: true);
      });

      final repo = ImageLayerRepository(db: db);
      final service = DecompositionExportService(database: db, layerRepository: repo);
      final landmarks = CharacterLandmarks.defaults();
      final source = ImageProcessingSource(
        path: p.join(dir.path, 'avatar.png'),
        name: 'My Avatar!.png',
        width: 8,
        height: 8,
        png: solidPng(10, 10, 10),
      );
      final cleanBytes = solidPng(20, 20, 20);
      final results = [
        ImageProcessingResult(
          target: ImageProcessingTarget(
            slot: 1,
            subject: 'Front hair',
            role: 'front_hair',
            zIndex: 70,
            partKind: CharacterPartKind.amodal,
          ),
          png: solidPng(200, 100, 50),
          version: 1,
        ),
        ImageProcessingResult(
          target: ImageProcessingTarget(
            slot: 0,
            subject: 'Back hair',
            role: 'back_hair',
            zIndex: 10,
            partKind: CharacterPartKind.amodal,
          ),
          png: solidPng(80, 40, 20),
          version: 1,
        ),
        ImageProcessingResult(
          target: ImageProcessingTarget(
            slot: 2,
            subject: 'Clip A',
            role: 'custom',
            zIndex: 65,
            partKind: CharacterPartKind.amodal,
          ),
          png: solidPng(100, 200, 50),
          version: 1,
        ),
        ImageProcessingResult(
          target: ImageProcessingTarget(
            slot: 3,
            subject: 'Clip B',
            role: 'custom',
            zIndex: 65,
            partKind: CharacterPartKind.amodal,
          ),
          png: solidPng(50, 100, 200),
          version: 1,
        ),
      ];

      final first = await service.exportCharacterBundle(
        targetDirectory: dir.path,
        bundleName: source.name,
        taskId: 'task-1',
        source: source,
        results: results,
        landmarks: landmarks,
        hiddenSlots: const {3},
        cleanSourcePng: cleanBytes,
        now: DateTime.utc(2026, 12, 26, 12, 0),
      );

      expect(p.basename(first.directory), 'My_Avatar_komarig');
      expect(first.partPaths.map(p.basename), [
        '10_back_hair.png',
        '65_custom.png',
        '65_custom_2.png',
        '70_front_hair.png',
      ]);
      expect(File(first.sourcePath!).readAsBytesSync(), cleanBytes);

      final manifest =
          jsonDecode(File(first.manifestPath).readAsStringSync()) as Map<String, dynamic>;
      expect(manifest['schema'], 'komarig/v1');
      expect(manifest['width'], 8);
      expect(manifest['height'], 8);
      expect(manifest['landmarks'], landmarks.toJson());
      final parts = (manifest['parts'] as List).cast<Map<String, dynamic>>();
      expect(parts.map((e) => e['file']), [
        'parts/10_back_hair.png',
        'parts/65_custom.png',
        'parts/65_custom_2.png',
        'parts/70_front_hair.png',
      ]);
      expect(parts.first['pivot'], {'x': 0.5, 'y': 0.15});
      expect(parts.first['visible'], isTrue);
      expect(parts[2]['visible'], isFalse);

      final layerSet = await repo.setFor(first.partPaths.first);
      expect(layerSet, isNotNull);
      expect(layerSet!.overlays, hasLength(4));
      expect(layerSet.overlays.first.box, isNull);
      expect(ImageLayerRepository.layeredPaths.value[first.partPaths.first], 10);

      final second = await service.exportCharacterBundle(
        targetDirectory: dir.path,
        bundleName: source.name,
        taskId: 'task-2',
        source: source,
        results: [results.first],
        landmarks: landmarks,
      );
      expect(p.basename(second.directory), 'My_Avatar_komarig_2');
    },
  );
}
