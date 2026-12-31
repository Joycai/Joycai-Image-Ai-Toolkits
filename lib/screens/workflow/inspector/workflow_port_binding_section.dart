import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionLabel(l10n.workflowUpstreamBindings, padding: EdgeInsets.zero),
        const SizedBox(height: AppSpace.s6),
        for (final input in inputs) ...[
          _InputPortBindingCard(
            workflow: workflow,
            node: node,
            port: input,
            workflowState: workflowState,
            l10n: l10n,
            scheme: scheme,
            textTheme: textTheme,
          ),
          const SizedBox(height: AppSpace.s6),
        ],
      ],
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
        final baseTitle = other.title.isEmpty ? other.id : other.title;
        final label = other.outputPorts.length > 1
            ? '$baseTitle (${workflowPortLabel(l10n, outPort.type)})'
            : baseTitle;
        candidates.add((other.id, outPort.id, label));
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WorkflowPortChip(portType: port.type),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: Text(
                  port.id,
                  style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          if (incoming.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s6),
            for (final (index, edge) in incoming.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s4),
                child: Row(
                  children: [
                    if (port.multiInput)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpace.s6),
                        child: Text(
                          '[${index + 1}]',
                          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final srcTitle =
                              workflow.nodeById(edge.sourceNodeId)?.title ?? edge.sourceNodeId;
                          return Tooltip(
                            message: srcTitle,
                            child: Text(
                              srcTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                    ),
                    if (port.multiInput && incoming.length > 1) ...[
                      IconButton(
                        icon: const Icon(Icons.arrow_upward, size: AppSize.iconSm),
                        tooltip: 'Up',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(width: 22, height: 22),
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
                        tooltip: 'Down',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(width: 22, height: 22),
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
                      constraints: const BoxConstraints.tightFor(width: 22, height: 22),
                      padding: EdgeInsets.zero,
                      onPressed: () => workflowState.disconnectEdge(edge.id),
                    ),
                  ],
                ),
              ),
          ],
          if (candidates.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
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
              style: textTheme.labelSmall?.copyWith(color: scheme.outline),
            ),
          ],
        ],
      ),
    );
  }
}
