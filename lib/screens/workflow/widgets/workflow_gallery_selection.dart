import 'dart:collection';

/// Which gallery collection the picker is currently browsing (kept local so
/// `GalleryState.viewMode` in the Workbench is never mutated).
enum WorkflowGallerySource { sources, results, workspace }

/// Ordered picker-local selection. A quick second tap confirms a single
/// choice. Multi-selection never closes the picker automatically.
class WorkflowGallerySelection {
  WorkflowGallerySelection(this.multiSelect, List<String> initialPaths) {
    for (final path in initialPaths) {
      if (path.isEmpty || _paths.contains(path)) continue;
      _paths.add(path);
      if (!multiSelect) break;
    }
  }

  static const _repeatInterval = Duration(milliseconds: 350);
  final bool multiSelect;
  final List<String> _paths = [];
  String? _lastTapPath;
  DateTime? _lastTapAt;

  late final paths = UnmodifiableListView(_paths);

  bool toggle(String path, DateTime now) {
    if (multiSelect) {
      if (!_paths.remove(path)) _paths.add(path);
      return false;
    }
    final confirm =
        _lastTapPath == path &&
        _lastTapAt != null &&
        now.difference(_lastTapAt!) < _repeatInterval &&
        _paths.firstOrNull == path;
    _lastTapPath = path;
    _lastTapAt = now;
    _paths
      ..clear()
      ..add(path);
    return confirm;
  }
}
