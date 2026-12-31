import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/image_processing.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_segmented_control.dart';

class ProcessingLayout extends StatelessWidget {
  const ProcessingLayout({
    super.key,
    required this.mode,
    required this.navigationLocked,
    required this.onModeChanged,
    required this.sources,
    required this.previewAndResults,
    required this.configuration,
    required this.onJumpToConfiguration,
  });

  final ImageProcessingMode mode;
  final bool navigationLocked;
  final ValueChanged<ImageProcessingMode> onModeChanged;
  final Widget sources;
  final Widget previewAndResults;
  final Widget configuration;
  final VoidCallback onJumpToConfiguration;

  static const _threeColumnWidth = 830.0;
  static const _segmentedModeWidth = 520.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final choices = [
      (ImageProcessingMode.cutout, l10n.ipCutout),
      (ImageProcessingMode.segment, l10n.ipSegment),
      (ImageProcessingMode.layers, l10n.ipLayers),
      (ImageProcessingMode.characterParts, l10n.ipCharacterParts),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = Responsive.isDesktop(context) && constraints.maxWidth >= _threeColumnWidth;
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
                      onPressed: onJumpToConfiguration,
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s10),
              if (constraints.maxWidth >= _segmentedModeWidth)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppSegmentedControl<ImageProcessingMode>(
                    value: mode,
                    expand: !desktop,
                    tightLabels: !desktop,
                    segments: [
                      for (final (value, label) in choices)
                        AppSegment(value: value, label: label, enabled: !navigationLocked),
                    ],
                    onChanged: onModeChanged,
                  ),
                )
              else
                AppDropdown<ImageProcessingMode>(
                  value: mode,
                  enabled: !navigationLocked,
                  items: [
                    for (final (value, label) in choices)
                      AppDropdownItem(value: value, label: label),
                  ],
                  onChanged: (value) {
                    if (value != null) onModeChanged(value);
                  },
                ),
              const SizedBox(height: AppSpace.s16),
              if (desktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 164, child: sources),
                    const SizedBox(width: AppSpace.s16),
                    Expanded(child: previewAndResults),
                    const SizedBox(width: AppSpace.s16),
                    SizedBox(width: 258, child: configuration),
                  ],
                )
              else ...[
                sources,
                const SizedBox(height: AppSpace.s16),
                previewAndResults,
                const SizedBox(height: AppSpace.s16),
                configuration,
              ],
            ],
          ),
        );
      },
    );
  }
}
