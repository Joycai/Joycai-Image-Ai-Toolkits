import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../models/image_layer.dart';
import '../../models/image_processing.dart';
import '../db/database_service.dart';
import '../db/repositories/image_layer_repository.dart';
import 'character_part_presets.dart';

class CharacterBundleExportResult {
  const CharacterBundleExportResult({
    required this.directory,
    required this.manifestPath,
    required this.partPaths,
    required this.layerSet,
    this.sourcePath,
  });

  final String directory;
  final String manifestPath;
  final List<String> partPaths;
  final String? sourcePath;
  final ImageLayerSet layerSet;
}

/// Exports decomposed character part PNGs with a `komarig/v1` `rig.model.json`
/// manifest and registers the exported stack in [ImageLayerRepository].
class DecompositionExportService {
  DecompositionExportService({DatabaseService? database, ImageLayerRepository? layerRepository})
    : _layers = layerRepository ?? ImageLayerRepository(db: database);

  final ImageLayerRepository _layers;

  static String sanitizeFileSegment(String name, String fallback) {
    final cleaned = name
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9\u4e00-\u9fa5_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  static Map<String, dynamic> buildKomaRigManifest({
    required String id,
    required String name,
    required int width,
    required int height,
    required CharacterLandmarks landmarks,
    required List<({ImageProcessingResult result, String relativeFile})> entries,
    Set<int> hiddenSlots = const {},
    DateTime? createdAt,
  }) {
    final timestamp = (createdAt ?? DateTime.now()).toUtc().toIso8601String();
    final manifestParts = <Map<String, dynamic>>[];
    for (final entry in entries) {
      final target = entry.result.target;
      final role = target.role ?? 'custom';
      final spec = characterPartSpecForRole(role);
      final zIndex = target.zIndex ?? spec?.zIndex ?? (target.slot * 10);
      final pivot = pivotForCharacterRole(role, landmarks);
      manifestParts.add({
        'id': 'part_${sanitizeFileSegment(role, 'custom')}_${target.slot}',
        'name': target.subject,
        'role': role,
        'file': entry.relativeFile,
        'zIndex': zIndex,
        'depth': target.depth ?? spec?.depth ?? 0.0,
        'pivot': {'x': pivot.x, 'y': pivot.y},
        'bounds': const {'x': 0, 'y': 0, 'w': 1, 'h': 1},
        'followHead': target.followHead ?? spec?.followHead ?? 1.0,
        'physicsWeight': target.physicsWeight ?? spec?.physicsWeight ?? 0.0,
        'meshCols': target.meshCols ?? spec?.meshCols ?? 12,
        'meshRows': target.meshRows ?? spec?.meshRows ?? 12,
        'opacity': 1.0,
        'visible': !hiddenSlots.contains(target.slot),
        'source': 'nano-banana-3',
      });
    }

    return {
      'schema': 'komarig/v1',
      'generator': 'Joycai Image AI Toolkits (Gemini Nano Banana 3)',
      'id': id,
      'name': name,
      'width': width,
      'height': height,
      'createdWith': 'nano-banana-3',
      'createdAt': timestamp,
      'landmarks': landmarks.toJson(),
      'parts': manifestParts,
    };
  }

  Future<CharacterBundleExportResult> exportCharacterBundle({
    required String targetDirectory,
    required String bundleName,
    required String taskId,
    required ImageProcessingSource source,
    required List<ImageProcessingResult> results,
    required CharacterLandmarks landmarks,
    Set<int> hiddenSlots = const {},
    Uint8List? cleanSourcePng,
    bool registerInLayerRepository = true,
    DateTime? now,
  }) async {
    final safeBase = sanitizeFileSegment(p.basenameWithoutExtension(bundleName), 'character_parts');
    var bundleDir = Directory(p.join(targetDirectory, '${safeBase}_komarig'));
    for (var n = 2; await bundleDir.exists(); n++) {
      bundleDir = Directory(p.join(targetDirectory, '${safeBase}_komarig_$n'));
    }
    final partsDir = Directory(p.join(bundleDir.path, 'parts'));
    await partsDir.create(recursive: true);

    final sorted = [...results]
      ..sort(
        (a, b) => (a.target.zIndex ?? a.target.slot).compareTo(b.target.zIndex ?? b.target.slot),
      );

    final usedNames = <String>{};
    final manifestEntries = <({ImageProcessingResult result, String relativeFile})>[];
    final partPaths = <String>[];
    final timestamp = now ?? DateTime.now();
    final setId = 'characterParts:$taskId:${timestamp.millisecondsSinceEpoch}';
    final imageLayers = <ImageLayer>[];

    for (var i = 0; i < sorted.length; i++) {
      final result = sorted[i];
      final target = result.target;
      final role = sanitizeFileSegment(target.role ?? 'custom', 'custom');
      final zIndex = target.zIndex ?? target.slot;
      final baseFilename = '${zIndex.toString().padLeft(2, '0')}_$role';
      var filename = '$baseFilename.png';
      for (var suffix = 2; usedNames.contains(filename); suffix++) {
        filename = '${baseFilename}_$suffix.png';
      }
      usedNames.add(filename);

      final filePath = p.join(partsDir.path, filename);
      await File(filePath).writeAsBytes(result.png, flush: true);
      partPaths.add(filePath);
      manifestEntries.add((result: result, relativeFile: 'parts/$filename'));

      final layer = ImageLayer(
        path: filePath,
        setId: setId,
        zIndex: math.max(1, target.zIndex ?? (i + 1)),
        name: target.subject,
        description: target.role,
      );
      imageLayers.add(layer);
      if (registerInLayerRepository) {
        await _layers.save(layer, now: timestamp);
      }
    }

    String? writtenSourcePath;
    final srcBytes = cleanSourcePng != null && cleanSourcePng.isNotEmpty
        ? cleanSourcePng
        : source.png;
    if (srcBytes.isNotEmpty) {
      writtenSourcePath = p.join(bundleDir.path, 'source.png');
      await File(writtenSourcePath).writeAsBytes(srcBytes, flush: true);
    }

    final manifest = buildKomaRigManifest(
      id: taskId,
      name: p.basenameWithoutExtension(bundleName).trim().isEmpty
          ? safeBase
          : p.basenameWithoutExtension(bundleName).trim(),
      width: source.width,
      height: source.height,
      landmarks: landmarks,
      entries: manifestEntries,
      hiddenSlots: hiddenSlots,
      createdAt: timestamp,
    );
    final manifestPath = p.join(bundleDir.path, 'rig.model.json');
    await File(manifestPath)
        .writeAsString(const JsonEncoder.withIndent('  ').convert(manifest), flush: true);

    return CharacterBundleExportResult(
      directory: bundleDir.path,
      manifestPath: manifestPath,
      partPaths: List.unmodifiable(partPaths),
      sourcePath: writtenSourcePath,
      layerSet: ImageLayerSet(setId, imageLayers),
    );
  }
}
