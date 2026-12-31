import 'dart:io';
import 'dart:math' as math;

import '../../models/image_decomposition_task_data.dart';
import '../../models/image_layer.dart';
import '../../models/image_processing.dart';
import '../../services/tasks/task_queue_service.dart';

typedef PreviewCache = Map<(String, int, int, int), ImageProcessingResult>;

/// A snapshot local to a single read. The state checks the revision again
/// before installing it, including after the final filesystem await.
typedef ImageProcessingView = ({
  TaskItem? focused,
  TaskItem? approved,
  TaskItem? missingOwner,
  ImageDecompositionTaskData? fullAncestor,
  ImageDecompositionTaskData? active,
  List<ImageProcessingResult> results,
  List<ImageProcessingResult> previews,
  Map<int, String> resultFiles,
  PreviewCache cache,
  double? compositeCoverage,
});

Future<ImageProcessingView?> loadProcessingView({
  required TaskQueueService queue,
  required List<TaskItem> rows,
  required ImageProcessingMode mode,
  required String? pinnedId,
  required PreviewCache previewCache,
  required bool Function() current,
}) async {
  final approved = ImageDecompositionQueue.approvedDecomposition(rows, mode);
  final focused =
      rows.where((row) => row.id == pinnedId).firstOrNull ??
      rows.where((row) {
        final data = row.decomposition;
        return data?.mode == mode &&
            data?.disposition == DecompositionDisposition.open &&
            data?.baseId == approved?.id;
      }).firstOrNull ??
      approved;
  final active = focused?.decomposition;
  final formal = active?.disposition == DecompositionDisposition.adopted ? focused : approved;
  final cache = <(String, int, int, int), ImageProcessingResult>{};
  TaskItem? missingOwner;
  Future<ImageProcessingResult?> load(TaskItem owner, int index, int version) async {
    final data = owner.readDecomposition();
    final step = data.steps[index];
    final key = (owner.id, step.slot, step.attempt, version);
    final cached = previewCache[key];
    if (cached != null && await queue.decompositionOutputAvailable(owner, step)) {
      return cache[key] = cached;
    }
    final bytes = cached == null ? await queue.decompositionOutput(owner, step) : null;
    if (bytes == null) {
      missingOwner ??= owner;
      return null;
    }
    return cache[key] = ImageProcessingResult(
      target: data.targets[index],
      png: bytes,
      version: version,
      quality: step.quality,
    );
  }

  // Resolve the newest reference for each slot before reading any bytes.
  // History can contain many older revisions of the same image.
  final byId = {for (final row in rows) row.id: row};
  final lineage = <TaskItem>[];
  final visited = <String>{};
  for (
    var row = formal;
    row != null && visited.add(row.id);
    row = byId[row.decomposition?.baseId]
  ) {
    lineage.add(row);
  }
  var refs = <int, (TaskItem, int, int)>{};
  for (final row in lineage.reversed) {
    final data = row.readDecomposition();
    final next = data.single ? Map.of(refs) : <int, (TaskItem, int, int)>{};
    for (final (index, target) in data.targets.indexed) {
      if (target.isPreprocess) continue;
      if (data.steps[index].status == DecompositionStepStatus.skipped) continue;
      next[target.slot] = (row, index, (refs[target.slot]?.$3 ?? 0) + 1);
    }
    refs = next;
  }
  final results = <ImageProcessingResult>[];
  final resultFiles = <int, String>{};
  for (final (owner, index, version) in refs.values) {
    if (!current()) return null;
    if (await load(owner, index, version) case final result?) {
      results.add(result);
      final step = owner.readDecomposition().steps[index];
      final filePath = await queue.decompositionOutputPath(owner, step);
      if (filePath != null) resultFiles[result.target.slot] = filePath;
    }
  }
  final previews = <ImageProcessingResult>[];
  if (focused != null && active?.disposition == DecompositionDisposition.open) {
    for (final (index, step) in active!.steps.indexed) {
      if (!current()) return null;
      if (step.status != DecompositionStepStatus.saved || active.targets[index].isPreprocess) {
        continue;
      }
      if (await load(focused, index, (refs[step.slot]?.$3 ?? 0) + 1) case final result?) {
        previews.add(result);
      }
    }
  }

  if (mode == ImageProcessingMode.characterParts) {
    results.sort(_layerOrder);
    previews.sort(_layerOrder);
  }
  return (
    focused: focused,
    approved: approved,
    missingOwner: missingOwner,
    fullAncestor: lineage
        .map((row) => row.decomposition)
        .where((data) => data != null && !data.single)
        .firstOrNull,
    active: active,
    results: results,
    previews: List<ImageProcessingResult>.unmodifiable(previews),
    resultFiles: Map<int, String>.unmodifiable(resultFiles),
    cache: cache,
    compositeCoverage: formal?.decomposition?.compositeCoverage,
  );
}

int _layerOrder(ImageProcessingResult a, ImageProcessingResult b) =>
    (a.target.zIndex ?? a.target.slot).compareTo(b.target.zIndex ?? b.target.slot);

Future<ImageLayerSet?> processingLayers({
  required List<ImageProcessingResult> results,
  required Map<int, String> resultFiles,
  required String ownerId,
  required ImageProcessingMode mode,
}) async {
  final layers = <ImageLayer>[];
  for (var i = 0; i < results.length; i++) {
    final r = results[i];
    final path = resultFiles[r.target.slot];
    if (path == null || !await File(path).exists()) continue;
    final isBase = mode == ImageProcessingMode.layers && r.target.isBackground;
    layers.add(
      ImageLayer(
        path: path,
        setId: 'workspace:$ownerId',
        zIndex: isBase
            ? 0
            : mode == ImageProcessingMode.characterParts
            ? math.max(1, r.target.zIndex ?? (i + 1))
            : r.target.slot + 1,
        name: r.target.subject,
        description: r.target.role,
      ),
    );
  }
  final set = ImageLayerSet('workspace:$ownerId', layers);
  return set.overlays.isEmpty ? null : set;
}
