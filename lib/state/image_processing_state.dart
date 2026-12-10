import 'package:flutter/foundation.dart';

import '../models/image_processing.dart';
import '../services/llm/llm_types.dart' show LLMCancelled;
import '../services/media/image_processing_workspace_service.dart';

class ImageProcessingDraft {
  ImageProcessingDraft({
    Iterable<String> names = const [],
    Iterable<ImageProcessingPin> pins = const [],
    this.marking = false,
    Iterable<ImageProcessingResult> results = const [],
    this.selected = 0,
    this.composite = false,
  }) : names = List.unmodifiable(names),
       pins = List.unmodifiable(pins),
       results = List.unmodifiable(results);

  final List<String> names;
  final List<ImageProcessingPin> pins;
  final bool marking;
  final List<ImageProcessingResult> results;
  final int selected;
  final bool composite;

  ImageProcessingDraft copyWith({
    List<String>? names,
    List<ImageProcessingPin>? pins,
    bool? marking,
    List<ImageProcessingResult>? results,
    int? selected,
    bool? composite,
  }) => ImageProcessingDraft(
    names: names ?? this.names,
    pins: pins ?? this.pins,
    marking: marking ?? this.marking,
    results: results ?? this.results,
    selected: selected ?? this.selected,
    composite: composite ?? this.composite,
  );
}

/// Session-scoped processing. A run always uses a captured draft and source;
/// neither a late provider response nor a dismissed review can replace results.
class ImageProcessingState extends ChangeNotifier {
  ImageProcessingState(this._service);

  final ImageProcessingService _service;
  List<ImageProcessingSource> _sources = const [];
  List<ImageProcessingSource> get sources => _sources;
  ImageProcessingSource? _source;
  ImageProcessingSource? get source => _source;
  ImageProcessingMode _mode = ImageProcessingMode.cutout;
  ImageProcessingMode get mode => _mode;
  final _choices = <ImageProcessingMode, int>{};
  int? get chosenModel => _choices[mode];
  final _drafts = <(ImageProcessingSource?, ImageProcessingMode), ImageProcessingDraft>{};
  (ImageProcessingSource?, ImageProcessingMode) get _key => (source, mode);
  ImageProcessingDraft get draft => _drafts[_key] ?? _newDraft(mode);
  static ImageProcessingDraft _newDraft(ImageProcessingMode mode) => ImageProcessingDraft(
    names: List.filled(switch (mode) {
      ImageProcessingMode.cutout => 1,
      ImageProcessingMode.segment => 2,
      ImageProcessingMode.layers => 3,
    }, ''),
  );

  List<ImageProcessingResult> _candidates = const [];
  List<ImageProcessingResult> get candidates => _candidates;
  ({int? slot, List<ImageProcessingTarget> targets})? _review;
  bool get reviewing => _review != null;
  int? get reviewSlot => _review?.slot;
  bool _busy = false;
  bool get busy => _busy;
  bool _loading = false;
  bool get loading => _loading;
  bool _disposed = false;
  int _epoch = 0;
  int _completed = 0;
  int get completed => _completed;
  int _total = 0;
  int get total => _total;
  Object? _error;
  Object? get error => _error;

  int? activeModel(List<ImageProcessingModel> options) {
    final chosen = chosenModel;
    if (chosen == null) return options.firstOrNull?.id;
    return options.any((option) => option.id == chosen) ? chosen : null;
  }

  void chooseModel(int modelId) {
    if (_locked) return;
    _choices[mode] = modelId;
    notifyListeners();
  }

  bool get _locked => busy || loading || reviewing;
  bool get valid => source != null && draft.names.every((name) => name.trim().isNotEmpty);

  Future<void> addSource(String path) async {
    if (_locked) return;
    final token = ++_epoch;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final loaded = await _service.loadSource(path);
      if (_epoch != token) return;
      final existing = _sources.where((item) => item.path == loaded.path).firstOrNull;
      if (existing == null) _sources = List.unmodifiable([..._sources, loaded]);
      _source = existing ?? loaded;
    } on Object {
      if (_epoch == token) _error = ImageProcessingFailure.invalidSource;
    } finally {
      if (_epoch == token) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void selectSource(ImageProcessingSource value) {
    if (_locked || identical(source, value) || !sources.contains(value)) return;
    _source = value;
    _error = null;
    notifyListeners();
  }

  void selectMode(ImageProcessingMode value) {
    if (_locked || value == mode) return;
    _mode = value;
    _error = null;
    notifyListeners();
  }

  void _change(ImageProcessingDraft next) {
    _drafts[_key] = next;
    notifyListeners();
  }

  void setName(int index, String value) {
    if (_locked || draft.names[index] == value) return;
    _change(draft.copyWith(names: [...draft.names]..[index] = value));
  }

  void setCount(int count) {
    if (_locked || count == draft.names.length) return;
    final allowed = switch (mode) {
      ImageProcessingMode.cutout => false,
      ImageProcessingMode.segment => count >= 2 && count <= 8,
      ImageProcessingMode.layers => count >= 3 && count <= 6,
    };
    if (!allowed) return;
    final names = draft.names;
    _change(draft.copyWith(names: List.generate(count, (i) => i < names.length ? names[i] : '')));
  }

  void toggleMarking() {
    if (_locked || source == null || mode != ImageProcessingMode.cutout) return;
    _change(draft.copyWith(marking: !draft.marking));
  }

  void addPin(ImageProcessingPin point) {
    if (_locked || !draft.marking || draft.pins.length >= 8) return;
    _change(draft.copyWith(pins: [...draft.pins, point]));
  }

  void clearPins() {
    if (!_locked) _change(draft.copyWith(pins: []));
  }

  void selectResult(int index) {
    if (_locked || index < 0 || index >= draft.results.length) return;
    _change(draft.copyWith(selected: index, composite: false));
  }

  void showComposite() {
    if (!_locked && mode == ImageProcessingMode.layers && draft.results.isNotEmpty) {
      _change(draft.copyWith(composite: !draft.composite));
    }
  }

  List<ImageProcessingTarget> _targets() {
    final names = draft.names.map((name) => name.trim()).toList();
    return [
      if (mode == ImageProcessingMode.layers)
        ImageProcessingTarget(slot: 0, subject: '', isBackground: true, removeSubjects: names),
      for (final (index, name) in names.indexed)
        ImageProcessingTarget(
          slot: mode == ImageProcessingMode.layers ? index + 1 : index,
          subject: name,
          pins: draft.marking && mode == ImageProcessingMode.cutout ? draft.pins : const [],
        ),
    ];
  }

  bool openReview({int? slot}) {
    if (_locked || source == null || draft.results.isEmpty || (slot == null && !valid)) {
      return false;
    }
    final current = slot == null
        ? null
        : draft.results.where((r) => r.target.slot == slot).firstOrNull;
    if (slot != null && current == null) return false;
    _review = (
      slot: slot,
      targets: List.unmodifiable(current == null ? _targets() : [current.target]),
    );
    _error = null;
    notifyListeners();
    return true;
  }

  Future<void> run(int modelId, {String correction = ''}) async {
    final original = source;
    final review = _review;
    if (busy ||
        loading ||
        original == null ||
        (review == null && (!valid || draft.results.isNotEmpty))) {
      return;
    }
    final token = ++_epoch;
    _choices[mode] = modelId;
    final current = draft;
    final targets = review?.targets ?? _targets();
    final results = <ImageProcessingResult>[];
    bool cancelled() => _epoch != token;
    _busy = true;
    _completed = 0;
    _total = targets.length;
    _error = null;
    _candidates = const [];
    notifyListeners();
    try {
      for (final target in targets) {
        if (cancelled()) return;
        final png = await _service.process(
          source: original,
          target: target,
          modelId: modelId,
          cancelled: cancelled,
          correction: correction,
        );
        if (cancelled()) return;
        final version =
            current.results.where((r) => r.target.slot == target.slot).firstOrNull?.version ?? 0;
        results.add(ImageProcessingResult(target: target, png: png, version: version + 1));
        _completed = results.length;
        notifyListeners();
      }
      if (cancelled()) return;
      if (review == null) {
        _drafts[_key] = current.copyWith(results: results, selected: 0, composite: false);
      } else {
        _candidates = List.unmodifiable(results);
      }
    } on LLMCancelled {
      // No output can be adopted once the run is cancelled.
    } on Object catch (error) {
      if (!cancelled()) _error = error;
    } finally {
      if (!cancelled()) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  void adopt() {
    if (!reviewing || candidates.isEmpty || busy) return;
    final current = draft;
    final next = reviewSlot == null
        ? candidates
        : [
            for (final result in current.results)
              if (result.target.slot == reviewSlot) candidates.single else result,
          ];
    _drafts[_key] = current.copyWith(
      results: next,
      selected: current.selected.clamp(0, next.length - 1),
    );
    dismissReview();
  }

  void cancelRun() {
    if (!busy) return;
    _epoch++;
    _busy = false;
    _candidates = const [];
    notifyListeners();
  }

  void dismissReview() {
    if (!reviewing) return;
    _epoch++;
    _review = null;
    _busy = false;
    _candidates = const [];
    _error = null;
    notifyListeners();
  }

  void leave() {
    if (_disposed) return;
    if (reviewing) {
      dismissReview();
    } else if (busy) {
      cancelRun();
    } else if (loading) {
      _epoch++;
      _loading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    super.dispose();
  }
}
