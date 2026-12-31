import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../core/workflow_port_palette.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_port.dart';

String workflowPortLabel(AppLocalizations l10n, WorkflowPortType type) => switch (type) {
  WorkflowPortType.image => l10n.workflowPortImage,
  WorkflowPortType.imageList => l10n.workflowPortImageList,
  WorkflowPortType.text => l10n.workflowPortText,
  WorkflowPortType.video => l10n.workflowPortVideo,
  WorkflowPortType.audio => l10n.workflowPortAudio,
};

String workflowPortDisplayLabel(
  AppLocalizations l10n,
  WorkflowNodeType nodeType,
  WorkflowPortSpec port,
) {
  if (nodeType == WorkflowNodeType.promptMerge) {
    return switch (port.id) {
      'promptA' => l10n.workflowPortPromptA,
      'promptB' => l10n.workflowPortPromptB,
      _ => workflowPortLabel(l10n, port.type),
    };
  }
  return workflowPortLabel(l10n, port.type);
}

IconData workflowPortIcon(WorkflowPortType type) => switch (type) {
  WorkflowPortType.image => Icons.image_outlined,
  WorkflowPortType.imageList => Icons.collections_outlined,
  WorkflowPortType.text => Icons.notes_outlined,
  WorkflowPortType.video => Icons.movie_outlined,
  WorkflowPortType.audio => Icons.graphic_eq_outlined,
};

/// Distinct shape + color + optional label port marker for accessibility
/// (never relies on hue alone).
class WorkflowPortAnchor extends StatelessWidget {
  const WorkflowPortAnchor({
    super.key,
    required this.portType,
    this.highlighted = false,
    this.invalid = false,
    this.connected = false,
    this.size = 12,
  });

  final WorkflowPortType portType;
  final bool highlighted;
  final bool invalid;
  final bool connected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = WorkflowPortPalette.of(context).forKey(portType.name);
    final stroke = invalid ? scheme.error : colors.stroke;
    final fill = highlighted || connected ? stroke : scheme.surface;

    final BorderRadius? radius = switch (portType) {
      WorkflowPortType.image => null,
      WorkflowPortType.imageList => BorderRadius.circular(AppRadius.xs),
      WorkflowPortType.text => BorderRadius.circular(AppRadius.xs / 2),
      WorkflowPortType.video => BorderRadius.circular(AppRadius.pill),
      WorkflowPortType.audio => BorderRadius.circular(AppRadius.xs),
    };

    final isFilled = highlighted || connected || invalid;
    Widget shape = Container(
      width: portType == WorkflowPortType.video ? size + 4 : size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: portType == WorkflowPortType.image ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: radius,
        border: Border.all(color: stroke, width: highlighted || invalid ? 2.4 : 1.9),
        boxShadow: [BoxShadow(color: scheme.surface, spreadRadius: 1.5)],
      ),
      child: isFilled
          ? Center(
              child: Container(
                width: 3.5,
                height: 3.5,
                decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
              ),
            )
          : null,
    );

    if (portType == WorkflowPortType.text) {
      shape = Transform.rotate(angle: math.pi / 4, child: shape);
    }

    return SizedBox(
      width: size + 6,
      height: size + 6,
      child: Center(child: shape),
    );
  }
}

/// Compact pill identifying a port's type with both icon and text.
class WorkflowPortChip extends StatelessWidget {
  const WorkflowPortChip({super.key, required this.portType, this.labelOverride});

  final WorkflowPortType portType;
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = WorkflowPortPalette.of(context).forKey(portType.name);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.container,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: colors.stroke.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(workflowPortIcon(portType), size: AppSize.iconSm - 2, color: colors.onContainer),
          const SizedBox(width: AppSpace.s4),
          Text(
            labelOverride ?? workflowPortLabel(l10n, portType),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: colors.onContainer, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
