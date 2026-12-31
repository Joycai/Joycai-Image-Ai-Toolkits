import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../workflow/canvas/workflow_canvas_controller.dart';
import 'workflow_node_labels.dart';

class WorkflowNodeHeader extends StatelessWidget {
  const WorkflowNodeHeader({
    super.key,
    required this.node,
    required this.runState,
    required this.dirty,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
    this.downstreamSkipped = false,
    this.onToggleEnabled,
    this.onPanCancel,
  });

  final WorkflowNode node;
  final WorkflowNodeRunState runState;
  final bool dirty;
  final bool downstreamSkipped;
  final ValueChanged<bool>? onToggleEnabled;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final GestureDragEndCallback onPanEnd;
  final VoidCallback? onPanCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final isInactive = !node.enabled || downstreamSkipped;
    final roleColors = workflowNodeRoleColors(context, node.type);
    final iconBg = isInactive ? scheme.surfaceContainerHighest : roleColors.bg;
    final iconFg = isInactive ? scheme.onSurfaceVariant : roleColors.fg;
    final badge = WorkflowStatusPill.forNodeStatus(
      context,
      status: runState.status,
      dirty: dirty,
      succeeded: runState.succeeded,
      nodeEnabled: node.enabled,
      downstreamSkipped: downstreamSkipped,
    );

    return Container(
      height: WorkflowNodeMetrics.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow.withValues(alpha: 0.6),
        border: Border(bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.75))),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: onPanStart,
              onPanUpdate: onPanUpdate,
              onPanEnd: onPanEnd,
              onPanCancel: onPanCancel,
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(workflowNodeIcon(node.type), size: AppSize.iconSm, color: iconFg),
                  ),
                  const SizedBox(width: AppSpace.s6),
                  Expanded(
                    child: Text(
                      node.title.isEmpty ? workflowNodeTypeLabel(l10n, node.type) : node.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isInactive ? scheme.onSurfaceVariant : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: AppSpace.s4),
                    ConstrainedBox(constraints: const BoxConstraints(maxWidth: 92), child: badge),
                  ],
                ],
              ),
            ),
          ),
          if (onToggleEnabled != null) ...[
            const SizedBox(width: AppSpace.s4),
            Semantics(
              button: true,
              toggled: node.enabled,
              label: node.enabled ? l10n.workflowDisableNode : l10n.workflowEnableNode,
              child: Tooltip(
                message: node.enabled ? l10n.workflowDisableNode : l10n.workflowEnableNode,
                child: Material(
                  color: node.enabled ? Colors.transparent : scheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    side: node.enabled ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    onTap: () => onToggleEnabled!(!node.enabled),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: Icon(
                        Icons.power_settings_new_rounded,
                        size: AppSize.iconSm,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
