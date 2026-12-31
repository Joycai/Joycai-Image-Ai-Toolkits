import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/image_output_config.dart';
import '../../../state/app_state.dart';
import '../../../state/gallery_state.dart';
import '../../../widgets/shell/app_destinations.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../widgets/generation_params/generation_param_texts.dart';

void showMissingImageModels(BuildContext context) {
  final appState = context.read<AppState>();
  final l10n = AppLocalizations.of(context)!;
  AppSnackBar.warning(
    context,
    l10n.noModelsConfigured,
    action: AppSnackBarAction(
      label: l10n.models,
      onPressed: () => appState.navigateToScreen(AppDestination.models.index),
    ),
  );
}

/// The prompt card and submit button must agree on what the enabled outputs need.
class ImageOutputRequirements {
  const ImageOutputRequirements._(
    this.hasOutputs,
    this.enabled,
    this.needsSource,
    this.upscaleOnly,
  );

  final bool hasOutputs;
  final List<ImageOutputConfig> enabled;
  final bool needsSource;
  final bool upscaleOnly;

  factory ImageOutputRequirements(AppState appState, List<ImageOutputConfig> configs) {
    final enabledConfigs = configs.where((c) => c.enabled).toList(growable: false);
    // Upscale sends the source alone. When every enabled output is an upscale
    // task the prompt card gives way to the selection card, and the CTA asks
    // for a source instead of a prompt; a mixed set still needs both. The
    // task is the config's own mode value, so no media is needed to read it.
    bool configUpscale(ImageOutputConfig config) {
      final model = appState.resolveOutputModel(config);
      if (model == null) return false;
      return appState.effectiveParamsForOutput(
            model,
            config.params,
            media: const [],
          )['imageTask'] ==
          'upscale';
    }

    final upscaleCount = enabledConfigs.where(configUpscale).length;
    return ImageOutputRequirements._(
      configs.isNotEmpty,
      enabledConfigs,
      upscaleCount > 0,
      upscaleCount > 0 && upscaleCount == enabledConfigs.length,
    );
  }

  bool canSubmit(int selectedCount, String prompt) =>
      enabled.isNotEmpty &&
      (upscaleOnly || prompt.isNotEmpty) &&
      (!needsSource || selectedCount > 0);

  String label(BuildContext context, int selectedCount) {
    final l10n = AppLocalizations.of(context)!;
    final appState = context.read<AppState>();
    final upscaleNeedsSource = needsSource && selectedCount == 0;
    final String ctaLabel;
    if (!hasOutputs) {
      ctaLabel = l10n.addOutputConfigFirst;
    } else if (enabled.isEmpty) {
      ctaLabel = l10n.enableOutputConfigFirst;
    } else if (upscaleNeedsSource) {
      ctaLabel = l10n.generationUpscaleSource;
    } else if (enabled.length == 1) {
      final single = enabled.single;
      final singleModel = appState.resolveOutputModel(single);
      final singleBatch = single.useBatch && appState.supportsImageBatch(singleModel);
      ctaLabel = singleBatch
          ? l10n.batchSubmit
          : selectedCount == 0
          ? l10n.processPrompt
          : l10n.processImages(selectedCount);
    } else {
      ctaLabel = selectedCount == 0
          ? l10n.processPromptOutputs(enabled.length)
          : l10n.processImagesOutputs(enabled.length, selectedCount);
    }

    return ctaLabel;
  }
}

class ConfigSubmitButton extends StatelessWidget {
  const ConfigSubmitButton({
    super.key,
    required this.outputs,
    required this.controller,
    required this.inSheet,
  });

  final ImageOutputRequirements outputs;
  final TextEditingController controller;
  final bool inSheet;

  Future<void> _submit(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final appState = Provider.of<AppState>(context, listen: false);
    if (appState.imageModels.isEmpty) {
      showMissingImageModels(context);
      return;
    }

    final ({int submitted, OutputSubmitFailure? failure}) result;
    try {
      result = await appState.submitImageOutputs(prompt: controller.text);
    } catch (error) {
      if (context.mounted) AppSnackBar.warning(context, error.toString());
      return;
    }
    if (!context.mounted) return;

    if (result.failure case final failure?) {
      final modelLabel = failure.model?.modelName ?? failure.config.modelIdFallback ?? l10n.model;
      final message = failure.modelMissing
          ? l10n.outputConfigValidationError(modelLabel, l10n.outputConfigModelUnavailable)
          : l10n.outputConfigValidationError(
              modelLabel,
              GenerationParamTexts.diagnostic(l10n, failure.diagnostic!),
            );
      AppSnackBar.warning(context, message);
      return;
    }

    if (result.submitted == 0) return;

    if (inSheet) {
      Navigator.pop(context);
    }

    AppSnackBar.info(
      context,
      result.submitted == 1 ? l10n.taskSubmitted : l10n.tasksSubmittedCount(result.submitted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Selector<GalleryState, int>(
      selector: (_, s) => s.selectedImages.length,
      builder: (context, selectedCount, _) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, promptValue, _) {
          final enabled = outputs.canSubmit(selectedCount, promptValue.text);
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: colorScheme.accentRing,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: FilledButton(
              onPressed: enabled ? () => _submit(context) : null,
              style: FilledButton.styleFrom(
                minimumSize: Size(double.infinity, inSheet ? AppSize.touch : AppSize.large),
              ),
              child: Text(
                outputs.label(context, selectedCount),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }
}
