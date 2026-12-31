import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/image_processing.dart';
import '../../../services/files/directory_access_service.dart';
import '../../../services/media/layer_quality_validator.dart';
import '../../../state/image_processing_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_card.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_icon_button.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../widgets/layers/layer_canvas_page.dart' show showLayerCanvas;
import '../widgets/layers/layer_stack_view.dart' show CheckerboardPainter;
import 'image_processing_configuration.dart';
import 'image_processing_controls.dart';
import 'image_processing_layout.dart';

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
          child: ProcessingConfiguration(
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

        return ProcessingLayout(
          mode: state.mode,
          navigationLocked: state.navigationLocked,
          onModeChanged: state.selectMode,
          configuration: configuration,
          onJumpToConfiguration: () {
            final target = _config.currentContext;
            if (target != null) Scrollable.ensureVisible(target);
          },
          sources: _sources(l10n),
          previewAndResults: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _previewPanel(l10n, locked: locked),
              const SizedBox(height: AppSpace.s16),
              _results(l10n, modelId, locked: locked),
            ],
          ),
        );
      },
    );
  }

  Widget _sources(AppLocalizations l10n) {
    final source = state.source;
    return ProcessingPanel(
      title: l10n.ipSources,
      children: [
        AppButton(
          label: l10n.ipPickSource,
          variant: AppButtonVariant.secondary,
          icon: Icons.add_photo_alternate_outlined,
          fullWidth: true,
          onPressed: state.navigationLocked ? null : _pickImage,
        ),
        if (state.loading) ProcessingMessage(l10n.ipLoadingSource),
        for (final image in state.sources)
          _ProcessingTile(
            png: image.png,
            label: image.name,
            selected: identical(image, source),
            onTap: state.navigationLocked ? null : () => state.selectSource(image),
          ),
      ],
    );
  }

  Widget _previewPanel(AppLocalizations l10n, {required bool locked}) {
    final draft = state.draft;
    return ProcessingPanel(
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
          source: state.source,
          draft: draft,
          onMark: draft.marking && !locked ? state.addPin : null,
        ),
      ],
    );
  }

  void _revealResult() {
    if (_preview == _PreviewMode.original) {
      setState(() => _preview = _PreviewMode.both);
    }
  }

  Widget _results(AppLocalizations l10n, int? modelId, {required bool locked}) {
    final draft = state.draft;
    final source = state.source;
    final layered =
        state.mode == ImageProcessingMode.layers ||
        state.mode == ImageProcessingMode.characterParts;
    return ProcessingPanel(
      title: l10n.ipResult,
      children: [
        if (draft.results.isEmpty) ProcessingMessage(l10n.ipEmptyResult),
        if (!state.hasCandidate && state.partial.isNotEmpty) ...[
          ProcessingMessage(l10n.ipSavedSteps),
          for (final result in state.partial)
            _ProcessingTile(
              png: result.png,
              label: processingResultName(l10n, result.target),
              quality: result.quality,
              selected: false,
              onTap: null,
            ),
        ],
        if (state.mode == ImageProcessingMode.characterParts && state.hasLowCoverage)
          _QualityBanner(
            messages: [l10n.ipQualityLowCoverage((state.compositeCoverage! * 100).round())],
          ),
        if (layered && draft.results.isNotEmpty) _layerActions(l10n, locked: locked),
        if (draft.results.isNotEmpty && source != null && !draft.composite)
          ..._itemActions(l10n, source, draft.results[draft.selected], modelId, locked: locked),
        for (final (index, result) in draft.results.indexed)
          _ProcessingTile(
            png: result.png,
            label: processingResultName(l10n, result.target),
            version: result.version,
            quality: result.quality,
            visible: !draft.hiddenSlots.contains(result.target.slot),
            onToggleVisibility: draft.composite && layered
                ? () => state.toggleResultVisibility(result.target.slot)
                : null,
            selected: !draft.composite && index == draft.selected,
            onTap: locked
                ? null
                : () {
                    _revealResult();
                    state.selectResult(index);
                  },
          ),
      ],
    );
  }

  Widget _layerActions(AppLocalizations l10n, {required bool locked}) {
    final draft = state.draft;
    return Wrap(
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
                  _revealResult();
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
    );
  }

  List<Widget> _itemActions(
    AppLocalizations l10n,
    ImageProcessingSource source,
    ImageProcessingResult result,
    int? modelId, {
    required bool locked,
  }) {
    final canRerun =
        modelId != null &&
        !locked &&
        state.sourceAvailable &&
        !state.hasCandidate &&
        !state.canRetry;
    return [
      Wrap(
        spacing: AppSpace.s6,
        runSpacing: AppSpace.s6,
        children: [
          AppButton(
            label: l10n.ipSavePng,
            variant: AppButtonVariant.secondary,
            icon: Icons.download_outlined,
            onPressed: () => _saveResult(context, source, result),
          ),
          AppButton(
            label: l10n.ipRerun,
            variant: AppButtonVariant.secondary,
            icon: Icons.refresh,
            onPressed: canRerun ? () => _openReview(modelId, slot: result.target.slot) : null,
          ),
        ],
      ),
      if (result.quality case final q? when q.hasWarnings)
        _QualityBanner(
          messages: _qualityMessages(l10n, q),
          action: LayerQualityValidator.guidedRetryHintFor(q).isEmpty
              ? null
              : AppButton(
                  label: l10n.ipGuidedRetry,
                  variant: AppButtonVariant.secondary,
                  icon: Icons.auto_fix_high_outlined,
                  onPressed: canRerun
                      ? () => _openReview(
                          modelId,
                          slot: result.target.slot,
                          initialCorrection: LayerQualityValidator.guidedRetryHintFor(q),
                        )
                      : null,
                ),
        ),
    ];
  }
}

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
