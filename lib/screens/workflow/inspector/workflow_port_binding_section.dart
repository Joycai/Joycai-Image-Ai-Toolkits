import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_section_label.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../nodes/workflow_node_card.dart';
import '../nodes/workflow_port_badge.dart';

/// Accessible upstream binding editor so every connection and `imageList`
/// order (`[1]`, `[2]`) can be managed with keyboard/screen reader without
/// canvas pointer dragging.
class WorkflowPortBindingSection extends StatelessWidget {
  const WorkflowPortBindingSection({
    super.key,
    required this.workflow,
    required this.node,
    required this.workflowState,
  });

  final WorkflowDocument workflow;
  final WorkflowNode node;
  final WorkflowState workflowState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final inputs = node.inputPorts;
    if (inputs.isEmpty) return const SizedBox.shrink();

    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionLabel(l10n.workflowUpstreamBindings, padding: EdgeInsets.zero),
            const SizedBox(height: AppSpace.s6),
            for (var i = 0; i < inputs.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpace.s6),
              _InputPortBindingCard(
                workflow: workflow,
                node: node,
                port: inputs[i],
                workflowState: workflowState,
                l10n: l10n,
                scheme: scheme,
                textTheme: textTheme,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InputPortBindingCard extends StatelessWidget {
  const _InputPortBindingCard({
    required this.workflow,
    required this.node,
    required this.port,
    required this.workflowState,
    required this.l10n,
    required this.scheme,
    required this.textTheme,
  });

  final WorkflowDocument workflow;
  final WorkflowNode node;
  final WorkflowPortSpec port;
  final WorkflowState workflowState;
  final AppLocalizations l10n;
  final ColorScheme scheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final incoming = workflow.incomingEdges(node.id, portId: port.id);
    final candidates = <(String nodeId, String portId, String label)>[];
    for (final other in workflow.nodes) {
      if (other.id == node.id) continue;
      if (WorkflowValidator.wouldCreateCycle(workflow, other.id, node.id)) continue;
      for (final outPort in other.outputPorts) {
        if (!isWorkflowPortCompatible(outPort.type, port.type)) continue;
        final exists = incoming.any(
          (e) => e.sourceNodeId == other.id && e.sourcePortId == outPort.id,
        );
        if (exists) continue;
        final baseTitle = other.title.isEmpty
            ? workflowNodeTypeLabel(l10n, other.type)
            : other.title;
        final isInactive = !other.enabled || workflowState.skippedNodeIds.contains(other.id);
        final statusSuffix = !other.enabled
            ? ' (${l10n.workflowStatusDisabled})'
            : (isInactive ? ' (${l10n.workflowStatusSkipped})' : '');
        final label = other.outputPorts.length > 1
            ? '$baseTitle (${workflowPortLabel(l10n, outPort.type)})$statusSuffix'
            : '$baseTitle$statusSuffix';
        candidates.add((other.id, outPort.id, label));
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WorkflowPortChip(
                portType: port.type,
                labelOverride: workflowPortDisplayLabel(l10n, node.type, port),
              ),
              const Spacer(),
              if (incoming.isNotEmpty)
                Text(
                  '${incoming.length}',
                  style: textTheme.labelSmall?.mono.copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
          ),
          if (incoming.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s6),
            for (final (index, edge) in incoming.indexed)
              Padding(
                padding: EdgeInsets.only(bottom: index == incoming.length - 1 ? 0 : AppSpace.s4),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s6, AppSpace.s4, 2, AppSpace.s4),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      if (port.multiInput) ...[
                        Container(
                          width: 18,
                          height: 18,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: textTheme.labelSmall?.mono.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              height: 1,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s6),
                      ],
                      Expanded(
                        child: Builder(
                          builder: (_) {
                            final srcNode = workflow.nodeById(edge.sourceNodeId);
                            final srcTitle = srcNode == null
                                ? edge.sourceNodeId
                                : (srcNode.title.isEmpty
                                      ? workflowNodeTypeLabel(l10n, srcNode.type)
                                      : srcNode.title);
                            final srcInactive =
                                srcNode != null &&
                                (!srcNode.enabled ||
                                    workflowState.skippedNodeIds.contains(srcNode.id));
                            return Row(
                              children: [
                                Flexible(
                                  child: Tooltip(
                                    message: srcTitle,
                                    child: Text(
                                      srcTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: srcInactive ? scheme.onSurfaceVariant : null,
                                      ),
                                    ),
                                  ),
                                ),
                                if (srcInactive) ...[
                                  const SizedBox(width: AppSpace.s4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpace.s4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(AppRadius.xs),
                                    ),
                                    child: Text(
                                      srcNode.enabled
                                          ? l10n.workflowStatusSkipped
                                          : l10n.workflowStatusDisabled,
                                      maxLines: 1,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                      if (port.multiInput && incoming.length > 1) ...[
                        IconButton(
                          icon: const Icon(Icons.arrow_upward, size: AppSize.iconSm),
                          tooltip: l10n.moveUp,
                          visualDensity: VisualDensity.compact,
                          constraints: BoxConstraints.tightFor(
                            width: Responsive.isMobile(context) ? AppSize.touch : 24,
                            height: Responsive.isMobile(context) ? AppSize.touch : 24,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: index == 0
                              ? null
                              : () => workflowState.reorderIncomingEdge(
                                  node.id,
                                  port.id,
                                  index,
                                  index - 1,
                                ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_downward, size: AppSize.iconSm),
                          tooltip: l10n.moveDown,
                          visualDensity: VisualDensity.compact,
                          constraints: BoxConstraints.tightFor(
                            width: Responsive.isMobile(context) ? AppSize.touch : 24,
                            height: Responsive.isMobile(context) ? AppSize.touch : 24,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: index == incoming.length - 1
                              ? null
                              : () => workflowState.reorderIncomingEdge(
                                  node.id,
                                  port.id,
                                  index,
                                  index + 1,
                                ),
                        ),
                      ],
                      IconButton(
                        icon: const Icon(Icons.link_off, size: AppSize.iconSm),
                        tooltip: l10n.workflowDeleteEdge,
                        visualDensity: VisualDensity.compact,
                        constraints: BoxConstraints.tightFor(
                          width: Responsive.isMobile(context) ? AppSize.touch : 24,
                          height: Responsive.isMobile(context) ? AppSize.touch : 24,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => workflowState.disconnectEdge(edge.id),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          if (candidates.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s6),
            AppDropdown<String>(
              size: AppFieldSize.regular,
              value: null,
              hint: l10n.workflowBindUpstream,
              items: [
                for (final c in candidates) AppDropdownItem(value: '${c.$1}::${c.$2}', label: c.$3),
              ],
              onChanged: (value) {
                if (value == null) return;
                final parts = value.split('::');
                if (parts.length != 2) return;
                final result = workflowState.connectPorts(
                  sourceNodeId: parts[0],
                  sourcePortId: parts[1],
                  targetNodeId: node.id,
                  targetPortId: port.id,
                );
                if (result == WorkflowConnectResult.wouldCreateCycle) {
                  AppSnackBar.warning(context, l10n.workflowPortCycleError);
                } else if (result == WorkflowConnectResult.incompatibleType) {
                  AppSnackBar.warning(context, l10n.workflowPortIncompatible);
                }
              },
            ),
          ] else if (incoming.isEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              l10n.workflowNoUpstreamCandidates,
              style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
