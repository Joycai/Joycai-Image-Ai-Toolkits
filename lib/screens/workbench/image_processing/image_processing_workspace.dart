import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/image_processing.dart';
import '../../../services/files/directory_access_service.dart';
import '../../../services/media/layer_quality_validator.dart';
import '../../../services/tasks/task_queue_service.dart' show DecompositionFailure;
import '../../../state/image_processing_state.dart';
import '../../../widgets/tasks/decomposition_retry_dialog.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_card.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_icon_button.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_setting_row.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../widgets/layers/layer_canvas_page.dart' show showLayerCanvas;
import '../widgets/layers/layer_stack_view.dart' show CheckerboardPainter;

part 'image_processing_preview.dart';
part 'image_processing_review.dart';

class ImageProcessingWorkspace extends StatefulWidget {
  const ImageProcessingWorkspace({
    super.key,
    required this.state,
    required this.models,
    this.visionModels = const [],
  });

  final ImageProcessingState state;
  final List<ImageProcessingModel> models;
  final List<CharacterVisionModel> visionModels;

  @override
  State<ImageProcessingWorkspace> createState() => _ImageProcessingWorkspaceState();
}

class _ImageProcessingWorkspaceState extends State<ImageProcessingWorkspace> {
  final _config = GlobalKey();
  _PreviewMode _preview = _PreviewMode.both;

  ImageProcessingState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(state.restore());
    });
  }

  Future<void> _pickImage({bool relink = false}) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      final path = files.singleOrNull?.path;
      if (mounted && path != null) await state.addSource(path, relink: relink);
    } on Exception {
      if (mounted) AppSnackBar.error(context, l10n.ipBadSource);
    }
  }

  Future<void> _analyzeCharacter(int visionModelId) async {
    final l10n = AppLocalizations.of(context)!;
    final res = await state.analyzeCharacter(visionModelId);
    if (!mounted || res == null) return;
    if (res.detected) {
      AppSnackBar.success(context, l10n.ipLandmarksDetected);
    } else {
      AppSnackBar.info(context, l10n.ipAnalysisFallback);
    }
  }

  Future<void> _openInLayerCanvas() async {
    final l10n = AppLocalizations.of(context)!;
    final set = await state.buildLayerSetForCanvas();
    if (!mounted) return;
    if (set == null) {
      AppSnackBar.info(context, l10n.layerSetUnavailable);
      return;
    }
    final initialPath = set.overlays.firstOrNull?.path ?? set.layers.first.path;
    await showLayerCanvas(context, set, initialPath);
  }

  Future<void> _exportBundle() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final dir = await DirectoryAccessService.instance.pickDirectory(
        dialogTitle: l10n.ipExportKomaRigBundle,
      );
      if (!mounted || dir == null) return;
      final exported = await state.exportCharacterBundle(dir);
      if (!mounted || exported == null) return;
      AppSnackBar.success(context, l10n.ipExportBundleSuccess(exported.partPaths.length));
    } on Exception catch (error) {
      if (mounted) AppSnackBar.error(context, l10n.saveFailed('$error'));
    }
  }

  Future<void> _openReview(int? modelId, {int? slot, String? initialCorrection}) async {
    if (!state.openReview(slot: slot, initialCorrection: initialCorrection)) return;
    final workspace = state;
    try {
      await showDialog<void>(
        context: context,
        animationStyle: appDialogAnimation(context),
        barrierDismissible: false,
        builder: (_) => _ProcessingReview(state: workspace, modelId: modelId),
      );
    } finally {
      workspace.closeReview();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context)!;
        final source = state.source;
        final eligible = widget.models.where((model) => model.modes.contains(state.mode)).toList();
        final modelId = state.activeModel(eligible);
        final visionModelId = state.activeVisionModel(widget.visionModels);
        final locked = state.busy || state.navigationLocked || state.viewingHistorical;
        final draft = state.draft;
        final configuration = KeyedSubtree(
          key: _config,
          child: _ProcessingConfiguration(
            key: ValueKey((source, state.mode)),
            state: state,
            models: eligible,
            modelId: modelId,
            visionModels: widget.visionModels,
            visionModelId: visionModelId,
            locked: locked,
            onAnalyze: visionModelId == null || locked || !state.sourceAvailable
                ? null
                : () => _analyzeCharacter(visionModelId),
            onRelink: () => _pickImage(relink: true),
            onReview: () => _openReview(modelId),
            onRestart: modelId == null || locked || !state.valid
                ? null
                : () => state.run(modelId, restart: true),
            onGenerate: modelId == null || locked || !state.valid
                ? null
                : () => draft.results.isEmpty ? state.run(modelId) : _openReview(modelId),
            onMark: () {
              if (!draft.marking && _preview == _PreviewMode.result) {
                setState(() => _preview = _PreviewMode.both);
              }
              state.toggleMarking();
            },
          ),
        );
        final sources = _ProcessingPanel(
          title: l10n.ipSources,
          children: [
            AppButton(
              label: l10n.ipPickSource,
              variant: AppButtonVariant.secondary,
              icon: Icons.add_photo_alternate_outlined,
              fullWidth: true,
              onPressed: state.navigationLocked ? null : _pickImage,
            ),
            if (state.loading) _ProcessingMessage(l10n.ipLoadingSource),
            for (final image in state.sources)
              _ProcessingTile(
                png: image.png,
                label: image.name,
                selected: identical(image, source),
                onTap: state.navigationLocked ? null : () => state.selectSource(image),
              ),
          ],
        );
        final centre = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ProcessingPanel(
              title: l10n.preview,
              children: [
                AppSegmentedControl<_PreviewMode>(
                  value: _preview,
                  expand: true,
                  tightLabels: true,
                  segments: [
                    AppSegment(value: _PreviewMode.both, label: l10n.ipBoth),
                    AppSegment(value: _PreviewMode.original, label: l10n.ipOriginal),
                    AppSegment(value: _PreviewMode.result, label: l10n.ipResult),
                  ],
                  onChanged: (value) => setState(() => _preview = value),
                ),
                _ProcessingPreview(
                  view: _preview,
                  source: source,
                  draft: draft,
                  onMark: draft.marking && !locked ? state.addPin : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s16),
            _ProcessingPanel(
              title: l10n.ipResult,
              children: [
                if (draft.results.isEmpty) _ProcessingMessage(l10n.ipEmptyResult),
                if (!state.hasCandidate && state.partial.isNotEmpty) ...[
                  _ProcessingMessage(l10n.ipSavedSteps),
                  for (final result in state.partial)
                    _ProcessingTile(
                      png: result.png,
                      label: _resultName(l10n, result.target),
                      quality: result.quality,
                      selected: false,
                      onTap: null,
                    ),
                ],
                if (state.mode == ImageProcessingMode.characterParts && state.hasLowCoverage)
                  _QualityBanner(
                    messages: [l10n.ipQualityLowCoverage((state.compositeCoverage! * 100).round())],
                  ),
                if ((state.mode == ImageProcessingMode.layers ||
                        state.mode == ImageProcessingMode.characterParts) &&
                    draft.results.isNotEmpty)
                  Wrap(
                    spacing: AppSpace.s6,
                    runSpacing: AppSpace.s6,
                    children: [
                      AppButton(
                        label: l10n.ipComposite,
                        icon: draft.composite ? Icons.check : Icons.layers_outlined,
                        variant: AppButtonVariant.secondary,
                        onPressed: locked
                            ? null
                            : () {
                                if (_preview == _PreviewMode.original) {
                                  setState(() => _preview = _PreviewMode.both);
                                }
                                state.showComposite();
                              },
                      ),
                      AppButton(
                        label: l10n.ipOpenLayerCanvas,
                        icon: Icons.open_in_new_outlined,
                        variant: AppButtonVariant.secondary,
                        onPressed: state.navigationLocked ? null : _openInLayerCanvas,
                      ),
                      if (state.mode == ImageProcessingMode.characterParts)
                        AppButton(
                          label: l10n.ipExportKomaRigBundle,
                          icon: Icons.folder_zip_outlined,
                          variant: AppButtonVariant.secondary,
                          onPressed: state.navigationLocked ? null : _exportBundle,
                        ),
                    ],
                  ),
                if (draft.results.isNotEmpty && source != null && !draft.composite) ...[
                  Wrap(
                    spacing: AppSpace.s6,
                    runSpacing: AppSpace.s6,
                    children: [
                      AppButton(
                        label: l10n.ipSavePng,
                        variant: AppButtonVariant.secondary,
                        icon: Icons.download_outlined,
                        onPressed: () =>
                            _saveResult(context, source, draft.results[draft.selected]),
                      ),
                      AppButton(
                        label: l10n.ipRerun,
                        variant: AppButtonVariant.secondary,
                        icon: Icons.refresh,
                        onPressed:
                            modelId == null ||
                                locked ||
                                !state.sourceAvailable ||
                                state.hasCandidate ||
                                state.canRetry
                            ? null
                            : () => _openReview(
                                modelId,
                                slot: draft.results[draft.selected].target.slot,
                              ),
                      ),
                    ],
                  ),
                  if (draft.results[draft.selected].quality case final q? when q.hasWarnings)
                    _QualityBanner(
                      messages: _qualityMessages(l10n, q),
                      action: LayerQualityValidator.guidedRetryHintFor(q).isEmpty
                          ? null
                          : AppButton(
                              label: l10n.ipGuidedRetry,
                              variant: AppButtonVariant.secondary,
                              icon: Icons.auto_fix_high_outlined,
                              onPressed:
                                  modelId == null ||
                                      locked ||
                                      !state.sourceAvailable ||
                                      state.hasCandidate ||
                                      state.canRetry
                                  ? null
                                  : () => _openReview(
                                      modelId,
                                      slot: draft.results[draft.selected].target.slot,
                                      initialCorrection: LayerQualityValidator.guidedRetryHintFor(
                                        q,
                                      ),
                                    ),
                            ),
                    ),
                ],
                for (final (index, result) in draft.results.indexed)
                  _ProcessingTile(
                    png: result.png,
                    label: _resultName(l10n, result.target),
                    version: result.version,
                    quality: result.quality,
                    visible: !draft.hiddenSlots.contains(result.target.slot),
                    onToggleVisibility:
                        draft.composite &&
                            (state.mode == ImageProcessingMode.layers ||
                                state.mode == ImageProcessingMode.characterParts)
                        ? () => state.toggleResultVisibility(result.target.slot)
                        : null,
                    selected: !draft.composite && index == draft.selected,
                    onTap: locked
                        ? null
                        : () {
                            if (_preview == _PreviewMode.original) {
                              setState(() => _preview = _PreviewMode.both);
                            }
                            state.selectResult(index);
                          },
                  ),
              ],
            ),
          ],
        );
        return LayoutBuilder(
          builder: (context, constraints) {
            final desktop = Responsive.isDesktop(context) && constraints.maxWidth >= 830;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.s16,
                    runSpacing: AppSpace.s6,
                    children: [
                      Text(l10n.wbImageProcessing, style: Theme.of(context).textTheme.titleLarge),
                      if (!desktop)
                        AppButton(
                          label: l10n.ipJumpConfig,
                          variant: AppButtonVariant.secondary,
                          onPressed: () {
                            final target = _config.currentContext;
                            if (target != null) Scrollable.ensureVisible(target);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s10),
                  if (constraints.maxWidth >= 520)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppSegmentedControl<ImageProcessingMode>(
                        value: state.mode,
                        expand: !desktop,
                        tightLabels: !desktop,
                        segments: [
                          AppSegment(
                            value: ImageProcessingMode.cutout,
                            label: l10n.ipCutout,
                            enabled: !state.navigationLocked,
                          ),
                          AppSegment(
                            value: ImageProcessingMode.segment,
                            label: l10n.ipSegment,
                            enabled: !state.navigationLocked,
                          ),
                          AppSegment(
                            value: ImageProcessingMode.layers,
                            label: l10n.ipLayers,
                            enabled: !state.navigationLocked,
                          ),
                          AppSegment(
                            value: ImageProcessingMode.characterParts,
                            label: l10n.ipCharacterParts,
                            enabled: !state.navigationLocked,
                          ),
                        ],
                        onChanged: state.selectMode,
                      ),
                    )
                  else
                    AppDropdown<ImageProcessingMode>(
                      value: state.mode,
                      enabled: !state.navigationLocked,
                      items: [
                        AppDropdownItem(value: ImageProcessingMode.cutout, label: l10n.ipCutout),
                        AppDropdownItem(value: ImageProcessingMode.segment, label: l10n.ipSegment),
                        AppDropdownItem(value: ImageProcessingMode.layers, label: l10n.ipLayers),
                        AppDropdownItem(
                          value: ImageProcessingMode.characterParts,
                          label: l10n.ipCharacterParts,
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) state.selectMode(value);
                      },
                    ),
                  const SizedBox(height: AppSpace.s16),
                  if (desktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 164, child: sources),
                        const SizedBox(width: AppSpace.s16),
                        Expanded(child: centre),
                        const SizedBox(width: AppSpace.s16),
                        SizedBox(width: 258, child: configuration),
                      ],
                    )
                  else ...[
                    sources,
                    const SizedBox(height: AppSpace.s16),
                    centre,
                    const SizedBox(height: AppSpace.s16),
                    configuration,
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ProcessingConfiguration extends StatelessWidget {
  const _ProcessingConfiguration({
    super.key,
    required this.state,
    required this.models,
    required this.modelId,
    required this.visionModels,
    required this.visionModelId,
    required this.locked,
    required this.onAnalyze,
    required this.onGenerate,
    required this.onMark,
    required this.onRelink,
    required this.onReview,
    required this.onRestart,
  });

  final ImageProcessingState state;
  final List<ImageProcessingModel> models;
  final int? modelId;
  final List<CharacterVisionModel> visionModels;
  final int? visionModelId;
  final bool locked;
  final VoidCallback? onAnalyze;
  final VoidCallback? onGenerate;
  final VoidCallback onMark;
  final VoidCallback onRelink;
  final VoidCallback onReview;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final draft = state.draft;
    final mode = state.mode;
    final cutout = mode == ImageProcessingMode.cutout;
    final layers = mode == ImageProcessingMode.layers;
    final characterParts = mode == ImageProcessingMode.characterParts;
    final requestCount = characterParts
        ? (draft.removeBgFirst ? 1 : 0) + draft.enabledPartCount
        : 0;
    return _ProcessingPanel(
      title: l10n.ipConfig,
      children: [
        AppDropdown<int>(
          label: l10n.model,
          hint: models.isEmpty ? l10n.ipNoModel : l10n.ipChooseModel,
          value: modelId,
          enabled: !locked && models.isNotEmpty,
          items: [
            for (final m in models)
              AppDropdownItem(value: m.id, label: '${m.model} · ${m.channel}'),
          ],
          onChanged: (id) {
            if (id != null) state.chooseModel(id);
          },
        ),
        if (characterParts) ...[
          AppDropdown<int>(
            label: l10n.ipVisionModel,
            hint: visionModels.isEmpty ? l10n.ipNoVisionModel : l10n.ipChooseModel,
            value: visionModelId,
            enabled: !locked && visionModels.isNotEmpty,
            items: [
              for (final m in visionModels)
                AppDropdownItem(value: m.id, label: '${m.model} · ${m.channel}'),
            ],
            onChanged: (id) {
              if (id != null) state.chooseVisionModel(id);
            },
          ),
          AppButton(
            label: state.analyzing ? l10n.ipAnalyzingCharacter : l10n.ipAnalyzeCharacter,
            variant: AppButtonVariant.secondary,
            icon: Icons.face_retouching_natural_outlined,
            fullWidth: true,
            onPressed: onAnalyze,
          ),
          if (draft.landmarksDetected)
            Text(
              l10n.ipLandmarksDetected,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.semantic.success),
            ),
          AppDropdown<CharacterPartPreset>(
            label: l10n.ipPreset,
            value: draft.characterPreset,
            enabled: !locked,
            items: [
              AppDropdownItem(value: CharacterPartPreset.detailed, label: l10n.ipPresetDetailed),
              AppDropdownItem(value: CharacterPartPreset.light, label: l10n.ipPresetLight),
            ],
            onChanged: (preset) {
              if (preset != null) state.setCharacterPreset(preset);
            },
          ),
          AppDropdown<ImageProcessingSize>(
            label: l10n.ipImageSize,
            value: draft.imageSize,
            enabled: !locked,
            items: [
              for (final size in ImageProcessingSize.values)
                AppDropdownItem(value: size, label: size.apiValue),
            ],
            onChanged: (size) {
              if (size != null) state.setImageSize(size);
            },
          ),
          AppDropdown<int>(
            label: l10n.ipConcurrency,
            value: draft.characterConcurrency,
            enabled: !locked,
            items: [
              for (final n in const [1, 2, 3]) AppDropdownItem(value: n, label: '$n'),
            ],
            onChanged: (value) {
              if (value != null) state.setCharacterConcurrency(value);
            },
          ),
          AppToggleRow(
            title: l10n.ipRemoveBgFirst,
            description: state.source?.hasTransparency == true ? l10n.ipTransparentDetected : null,
            value: draft.removeBgFirst,
            onChanged: locked ? null : state.setRemoveBgFirst,
          ),
          if (draft.characterPreset == CharacterPartPreset.detailed)
            AppToggleRow(
              title: l10n.ipIncludeTwinTails,
              value: draft.includeTwinTails,
              onChanged: locked ? null : state.setIncludeTwinTails,
            ),
          AppToggleRow(
            title: l10n.ipIncludeExpressions,
            value: draft.includeExpressions,
            onChanged: locked ? null : state.setIncludeExpressions,
          ),
          Text(l10n.ipPartsList, style: Theme.of(context).textTheme.labelLarge),
          for (final (index, part) in draft.characterParts.indexed)
            _CharacterPartRow(
              key: ValueKey(part.id ?? part.role),
              part: part,
              label: _characterPartRoleLabel(l10n, part.role, fallback: part.name),
              enabled: !locked,
              onToggle: part.enabled || draft.canEnablePart
                  ? () => state.toggleCharacterPart(index)
                  : null,
              onNameChanged: part.isCustom ? (v) => state.setCharacterPartName(index, v) : null,
              onRemove: part.isCustom ? () => state.removeCustomCharacterPart(index) : null,
            ),
          if (draft.canEnablePart)
            AppButton(
              label: l10n.ipAddCustomPart,
              variant: AppButtonVariant.secondary,
              icon: Icons.add,
              fullWidth: true,
              onPressed: locked
                  ? null
                  : () => state.addCustomCharacterPart(l10n.ipCustomPartDefault),
            ),
          _ProcessingMessage(
            draft.characterConcurrency > 1
                ? l10n.ipRequestCountConcurrentHint(requestCount, draft.characterConcurrency)
                : l10n.ipRequestCountHint(requestCount),
          ),
        ] else ...[
          if (!cutout)
            AppDropdown<int>(
              label: layers ? l10n.ipLayerCount : l10n.ipTargetCount,
              value: draft.names.length,
              enabled: !locked,
              items: [
                for (var n = layers ? 3 : 2; n <= (layers ? 6 : 8); n++)
                  AppDropdownItem(value: n, label: '$n'),
              ],
              onChanged: (n) {
                if (n != null) state.setCount(n);
              },
            ),
          if (layers) _ProcessingMessage(l10n.ipBottomToTop),
          for (final (index, name) in draft.names.indexed)
            _ProcessingField(
              key: ValueKey(index),
              value: name,
              label: cutout
                  ? l10n.ipSubject
                  : layers
                  ? l10n.ipLayerNumber(index + 1)
                  : l10n.ipTargetNumber(index + 1),
              hint: cutout ? l10n.ipSubjectHint : null,
              lines: cutout ? 3 : 1,
              enabled: !locked,
              onChanged: (value) => state.setName(index, value),
            ),
          if (cutout) ...[
            Wrap(
              spacing: AppSpace.s6,
              runSpacing: AppSpace.s6,
              children: [
                AppButton(
                  label: l10n.ipMark,
                  variant: AppButtonVariant.secondary,
                  icon: draft.marking ? Icons.check : Icons.location_on_outlined,
                  onPressed: locked || state.source == null ? null : onMark,
                ),
                if (draft.marking && draft.pins.isNotEmpty)
                  AppButton(
                    label: l10n.clear,
                    variant: AppButtonVariant.secondary,
                    onPressed: locked ? null : state.clearPins,
                  ),
              ],
            ),
            if (draft.marking) _ProcessingMessage(l10n.ipMarkHint),
          ],
        ],
        _ProcessingMessage(l10n.ipCostHint),
        if (state.viewingHistorical)
          AppButton(
            label: l10n.ipCurrent,
            variant: AppButtonVariant.secondary,
            onPressed: state.showCurrentVersion,
          ),
        if (state.error case final error?)
          _ProcessingMessage(_errorLabel(l10n, error), error: true)
        else if (state.busy && !state.reviewing)
          _ProcessingProgress(state: state)
        else if (!state.valid)
          _ProcessingMessage(state.source == null ? l10n.ipEmptySource : l10n.ipMissingTargets),
        if (state.needsRelink && !state.busy)
          AppButton(label: l10n.ipRelink, onPressed: onRelink, variant: AppButtonVariant.secondary),
        if (state.hasCandidate)
          AppButton(label: l10n.ipOpenCandidate, onPressed: state.reviewing ? null : onReview),
        if (state.busy && !state.reviewing)
          AppButton(
            label: l10n.cancel,
            onPressed: state.cancelRun,
            variant: AppButtonVariant.secondary,
          )
        else if (state.canRetry && !state.hasCandidate) ...[
          AppButton(
            label: l10n.ipRetryRemaining,
            fullWidth: true,
            onPressed: state.sourceAvailable || state.completed == state.total
                ? () => _retryProcessing(context, state)
                : null,
          ),
          AppButton(
            label: l10n.ipRestart,
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            onPressed: onRestart,
          ),
        ] else if (!state.hasCandidate)
          AppButton(
            label: draft.results.isEmpty ? l10n.ipRun : l10n.ipRerunAll,
            icon: draft.results.isEmpty ? Icons.auto_awesome_outlined : Icons.refresh,
            fullWidth: true,
            size: AppButtonSize.large,
            onPressed: onGenerate,
          ),
      ],
    );
  }
}

class _ProcessingField extends StatefulWidget {
  const _ProcessingField({
    super.key,
    required this.value,
    this.label,
    this.hint,
    this.lines = 1,
    required this.enabled,
    required this.onChanged,
  });

  final String value;
  final String? label;
  final String? hint;
  final int lines;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<_ProcessingField> createState() => _ProcessingFieldState();
}

class _ProcessingFieldState extends State<_ProcessingField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_ProcessingField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    label: widget.label,
    hint: widget.hint,
    maxLines: widget.lines,
    enabled: widget.enabled,
    inputFormatters: [LengthLimitingTextInputFormatter(1000)],
    onChanged: widget.onChanged,
  );
}

class _ProcessingPanel extends StatelessWidget {
  const _ProcessingPanel({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    outlined: true,
    padding: const EdgeInsets.all(AppSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        for (final child in children) ...[const SizedBox(height: AppSpace.s10), child],
      ],
    ),
  );
}

class _ProcessingMessage extends StatelessWidget {
  const _ProcessingMessage(this.text, {this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: error,
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: error ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ProcessingProgress extends StatelessWidget {
  const _ProcessingProgress({required this.state});
  final ImageProcessingState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final active = state.queued ? const <ImageProcessingTarget>[] : state.activeTargets;
    final activeLabel = active.map((target) => _resultName(l10n, target)).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: state.total > 0 ? state.completed / state.total : null),
        const SizedBox(height: AppSpace.s6),
        Semantics(
          liveRegion: true,
          child: _ProcessingMessage(
            state.queued ? l10n.pendingTasks : l10n.ipRunProgress(state.completed, state.total),
          ),
        ),
        if (activeLabel.isNotEmpty) _ProcessingMessage(activeLabel),
      ],
    );
  }
}

class _CharacterPartRow extends StatelessWidget {
  const _CharacterPartRow({
    super.key,
    required this.part,
    required this.label,
    required this.enabled,
    required this.onToggle,
    this.onNameChanged,
    this.onRemove,
  });

  final CharacterPartDraft part;
  final String label;
  final bool enabled;
  final VoidCallback? onToggle;
  final ValueChanged<String>? onNameChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final checkbox = Checkbox(
      value: part.enabled,
      onChanged: enabled && onToggle != null ? (_) => onToggle!() : null,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    if (onNameChanged != null) {
      return Row(
        children: [
          checkbox,
          const SizedBox(width: AppSpace.s4),
          Expanded(
            child: _ProcessingField(
              value: part.name,
              hint: l10n.ipCustomPartDefault,
              enabled: enabled,
              onChanged: onNameChanged!,
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: AppSpace.s4),
            AppIconButton(
              icon: Icons.close,
              tooltip: l10n.delete,
              outlined: false,
              size: AppSize.control,
              onPressed: enabled ? onRemove : null,
            ),
          ],
        ],
      );
    }
    return InkWell(
      onTap: enabled ? onToggle : null,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              checkbox,
              const SizedBox(width: AppSpace.s4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: part.enabled ? colors.onSurface : colors.onSurfaceVariant,
                  ),
                ),
              ),
              if (part.optional) ...[
                const SizedBox(width: AppSpace.s4),
                Text(
                  l10n.ipPartOptionalTag,
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
              const SizedBox(width: AppSpace.s6),
              Text(
                'z${part.zIndex}',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _characterPartRoleLabel(AppLocalizations l10n, String? role, {required String fallback}) =>
    switch (role) {
      'clean_source' => l10n.ipPartCleanSource,
      'back_hair' => l10n.ipPartBackHair,
      'twin_tail_l' => l10n.ipPartTwinTailL,
      'twin_tail_r' => l10n.ipPartTwinTailR,
      'body' => l10n.ipPartBody,
      'head_base' => l10n.ipPartHeadBase,
      'eye_l' => l10n.ipPartEyeL,
      'eye_r' => l10n.ipPartEyeR,
      'eye_closed' => l10n.ipPartEyeClosed,
      'eyebrows' => l10n.ipPartEyebrows,
      'mouth' => l10n.ipPartMouth,
      'mouth_open' => l10n.ipPartMouthOpen,
      'front_hair' => l10n.ipPartFrontHair,
      _ => fallback,
    };

String _resultName(AppLocalizations l10n, ImageProcessingTarget target) => target.isBackground
    ? l10n.ipBackground
    : _characterPartRoleLabel(l10n, target.role, fallback: target.subject);

class _QualityBanner extends StatelessWidget {
  const _QualityBanner({required this.messages, this.isSuccess = false, this.action});

  final List<String> messages;
  final bool isSuccess;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final semantic = context.semantic;
    final theme = Theme.of(context);
    final bg = isSuccess ? semantic.successContainer : semantic.warningContainer;
    final fg = isSuccess ? semantic.onSuccessContainer : semantic.onWarningContainer;
    final title = isSuccess ? l10n.ipQualityPassed : l10n.ipQualityWarning;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.sm)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isSuccess ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                  size: AppSize.iconSm,
                  color: fg,
                ),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(title, style: theme.textTheme.labelMedium?.copyWith(color: fg)),
                      if (!isSuccess)
                        for (final message in messages)
                          Text(message, style: theme.textTheme.bodySmall?.copyWith(color: fg)),
                    ],
                  ),
                ),
              ],
            ),
            if (action case final button?) ...[
              const SizedBox(height: AppSpace.s6),
              Align(alignment: AlignmentDirectional.centerStart, child: button),
            ],
          ],
        ),
      ),
    );
  }
}

List<String> _qualityMessages(AppLocalizations l10n, LayerQualityReport report) {
  final messages = <String>[];
  for (final flag in report.flags) {
    switch (flag) {
      case LayerQualityFlag.interiorHole:
        final percent = ((report.interiorHoleRatio ?? 0) * 100).round().clamp(1, 100);
        messages.add(l10n.ipQualityInteriorHole(percent));
      case LayerQualityFlag.alignmentMismatch:
        if (report.alignmentMae case final mae? when mae > 42.0) {
          messages.add(l10n.ipQualityAlignmentMismatch(mae.round()));
        } else {
          messages.add(l10n.ipQualityAlignmentOutside);
        }
      case LayerQualityFlag.positionDrift:
        messages.add(l10n.ipQualityPositionDrift);
      case LayerQualityFlag.lowCoverage:
        final percent = ((report.coverageRatio ?? 0) * 100).round().clamp(0, 100);
        messages.add(l10n.ipQualityLowCoverage(percent));
    }
  }
  return messages;
}

String _errorLabel(AppLocalizations l10n, Object error) => switch (error) {
  ImageProcessingFailure.invalidSource => l10n.ipBadSource,
  ImageProcessingFailure.invalidImage => l10n.ipBadOutput,
  ImageProcessingFailure.invalidAlpha => l10n.ipBadAlpha,
  ImageProcessingFailure.misaligned => l10n.ipBadAlignment,
  DecompositionFailure(code: 'invalidImage') => l10n.ipBadOutput,
  DecompositionFailure(code: 'invalidAlpha') => l10n.ipBadAlpha,
  DecompositionFailure(code: 'misaligned') => l10n.ipBadAlignment,
  DecompositionFailure(code: 'inputChanged' || 'inputUnavailable') => l10n.ipInputChanged,
  DecompositionFailure(code: 'outputMissing') => l10n.ipOutputMissing,
  DecompositionFailure(code: 'outcomeUnknown' || 'confirmationRequired') => l10n.ipResendCost,
  DecompositionFailure(code: 'baseChanged') => l10n.ipBaseChanged,
  DecompositionFailure(code: 'rateLimited') => l10n.ipRateLimited,
  DecompositionFailure(code: 'configurationChanged' || 'providerAuthentication') =>
    l10n.ipRouteChanged,
  DecompositionFailure(code: 'alreadyRunning') => l10n.ipAlreadyRunning,
  _ => l10n.ipFailed,
};

Future<void> _retryProcessing(BuildContext context, ImageProcessingState state) async {
  final id = state.retryTaskId;
  await state.retry();
  if (!context.mounted || state.retryTaskId != id) return;
  if (state.error case DecompositionFailure(code: 'confirmationRequired')) {
    if (await confirmDecompositionResend(context) && state.retryTaskId == id) {
      await state.retry(confirmResend: true);
    }
  }
}

Future<void> _saveResult(
  BuildContext context,
  ImageProcessingSource source,
  ImageProcessingResult result,
) async {
  final l10n = AppLocalizations.of(context)!;
  final stem = p.basenameWithoutExtension(source.name);
  final role = result.target.role;
  final z = result.target.zIndex;
  final name = role != null && z != null
      ? role == 'custom'
            ? '${stem}_${z.toString().padLeft(2, '0')}_custom_${result.target.slot}.png'
            : '${stem}_${z.toString().padLeft(2, '0')}_$role.png'
      : '$stem-${result.target.slot + 1}-v${result.version}.png';
  try {
    final path = await FilePicker.saveFile(
      dialogTitle: l10n.ipSavePng,
      fileName: name,
      bytes: result.png,
    );
    if (context.mounted && path != null) AppSnackBar.success(context, l10n.ipSaved);
  } on Exception catch (error) {
    if (context.mounted) AppSnackBar.error(context, l10n.saveFailed('$error'));
  }
}
