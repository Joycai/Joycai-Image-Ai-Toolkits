import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../workflow/canvas/workflow_canvas_controller.dart';
import 'workflow_node_body.dart';
import 'workflow_node_header.dart';
import 'workflow_port_badge.dart';

export 'workflow_node_labels.dart';

/// Opaque warm-stone node card rendered on the Workflow Canvas.
///
/// Borders are painted on a foreground overlay (zero layout shift on selection)
/// and port sockets sit above the inner [ClipRRect] so edge-straddling anchors
/// are never clipped.
class WorkflowNodeCard extends StatelessWidget {
  const WorkflowNodeCard({
    super.key,
    required this.node,
    required this.selected,
    required this.dirty,
    required this.runState,
    required this.issues,
    required this.modelLabel,
    required this.onTap,
    required this.onHeaderPanStart,
    required this.onHeaderPanUpdate,
    required this.onHeaderPanEnd,
    this.onHeaderPanCancel,
    required this.onOutputPortPanStart,
    required this.onOutputPortPanUpdate,
    required this.onOutputPortPanEnd,
    this.onOutputPortPanCancel,
    this.connectedInputPortIds = const {},
    this.connectedOutputPortIds = const {},
    this.highlightedInputPortId,
    this.invalidInputPortId,
    this.onApprovePaused,
    this.onRetryNode,
    this.onPickImage,
    this.downstreamSkipped = false,
    this.onToggleEnabled,
    this.pausedReviewDraft,
  });

  final WorkflowNode node;
  final bool selected;
  final bool dirty;
  final bool downstreamSkipped;
  final WorkflowNodeRunState runState;
  final String? pausedReviewDraft;
  final List<WorkflowValidationIssue> issues;
  final String? modelLabel;
  final VoidCallback onTap;
  final GestureDragStartCallback onHeaderPanStart;
  final GestureDragUpdateCallback onHeaderPanUpdate;
  final GestureDragEndCallback onHeaderPanEnd;
  final VoidCallback? onHeaderPanCancel;
  final void Function(WorkflowPortSpec port, DragStartDetails details) onOutputPortPanStart;
  final void Function(WorkflowPortSpec port, DragUpdateDetails details) onOutputPortPanUpdate;
  final void Function(WorkflowPortSpec port, DragEndDetails details) onOutputPortPanEnd;
  final void Function(WorkflowPortSpec port)? onOutputPortPanCancel;
  final Set<String> connectedInputPortIds;
  final Set<String> connectedOutputPortIds;
  final String? highlightedInputPortId;
  final String? invalidInputPortId;
  final VoidCallback? onApprovePaused;
  final VoidCallback? onRetryNode;
  final VoidCallback? onPickImage;
  final ValueChanged<bool>? onToggleEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    final isInactive = !node.enabled || downstreamSkipped;
    final hasError =
        !isInactive &&
        (issues.any((i) => i.isError) || runState.status == WorkflowNodeStatus.failed);
    final isPaused = !isInactive && runState.status == WorkflowNodeStatus.pausedForReview;

    final borderColor = selected
        ? scheme.primary
        : isPaused
        ? semantic.warning
        : hasError
        ? scheme.error
        : scheme.outlineVariant;
    final borderWidth = selected || isPaused || hasError ? 1.6 : 1.0;

    final shadows = selected
        ? [
            BoxShadow(color: scheme.accentRing, spreadRadius: 4, blurRadius: 8),
            BoxShadow(color: scheme.primary, spreadRadius: 1.5),
          ]
        : isInactive
        ? const <BoxShadow>[]
        : isPaused
        ? [
            BoxShadow(
              color: semantic.warning.withValues(alpha: 0.24),
              spreadRadius: 2,
              blurRadius: 8,
            ),
            ...scheme.shadowRaised,
          ]
        : hasError
        ? [
            BoxShadow(color: scheme.error.withValues(alpha: 0.22), spreadRadius: 2, blurRadius: 8),
            ...scheme.shadowRaised,
          ]
        : [
            ...scheme.shadowRaised,
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ];

    final portCount = node.inputPorts.length > node.outputPorts.length
        ? node.inputPorts.length
        : node.outputPorts.length;
    final portsReservedHeight = portCount == 0
        ? 0.0
        : portCount * WorkflowNodeMetrics.portRowHeight + 10.0;
    final radius = BorderRadius.circular(AppRadius.lg);

    const totalWidth = WorkflowNodeMetrics.nodeWidth + WorkflowNodeMetrics.portHitPadding * 2;
    const inset = WorkflowNodeMetrics.portHitPadding;

    return SizedBox(
      width: totalWidth,
      height: WorkflowNodeMetrics.totalHeightFor(node.type),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Card ground & soft elevation (inset so protruding ports sit inside hit bounds).
          Positioned.fill(
            left: inset,
            right: inset,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isInactive ? scheme.surfaceContainerLow : scheme.surface,
                borderRadius: radius,
                boxShadow: shadows,
              ),
            ),
          ),
          // Clipped interior (header + reserved port space + body).
          Positioned.fill(
            left: inset,
            right: inset,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: ClipRRect(
                borderRadius: radius,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WorkflowNodeHeader(
                      node: node,
                      runState: runState,
                      dirty: dirty,
                      downstreamSkipped: downstreamSkipped,
                      onToggleEnabled: onToggleEnabled,
                      onPanStart: onHeaderPanStart,
                      onPanUpdate: onHeaderPanUpdate,
                      onPanEnd: onHeaderPanEnd,
                      onPanCancel: onHeaderPanCancel,
                    ),
                    if (portsReservedHeight > 0) SizedBox(height: portsReservedHeight),
                    Expanded(
                      child: ExcludeFocus(
                        excluding: isInactive,
                        child: IgnorePointer(
                          ignoring: isInactive,
                          child: Opacity(
                            opacity: isInactive ? 0.55 : 1.0,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpace.s10,
                                AppSpace.s4,
                                AppSpace.s10,
                                AppSpace.s10,
                              ),
                              child: WorkflowNodeBody(
                                node: node,
                                runState: runState,
                                modelLabel: modelLabel,
                                l10n: l10n,
                                isInactive: isInactive,
                                dirty: dirty,
                                pausedReviewDraft: pausedReviewDraft,
                                connectedInputPortIds: connectedInputPortIds,
                                onApprovePaused: isInactive ? null : onApprovePaused,
                                onRetryNode: isInactive ? null : onRetryNode,
                                onPickImage: isInactive ? null : onPickImage,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Overlay border so thickness changes never shift port positions.
          Positioned.fill(
            left: inset,
            right: inset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: borderColor, width: borderWidth),
                ),
              ),
            ),
          ),
          // Unclipped ports strip spanning full outer hit box so both halves of
          // every edge-straddling socket are fully interactive for wire dragging.
          if (node.inputPorts.isNotEmpty || node.outputPorts.isNotEmpty)
            Positioned(
              top: WorkflowNodeMetrics.headerHeight,
              left: 0,
              right: 0,
              child: Opacity(
                opacity: isInactive ? 0.65 : 1.0,
                child: _PortsStrip(
                  node: node,
                  connectedInputPortIds: connectedInputPortIds,
                  connectedOutputPortIds: connectedOutputPortIds,
                  highlightedInputPortId: highlightedInputPortId,
                  invalidInputPortId: invalidInputPortId,
                  onTap: onTap,
                  onOutputPortPanStart: onOutputPortPanStart,
                  onOutputPortPanUpdate: onOutputPortPanUpdate,
                  onOutputPortPanEnd: onOutputPortPanEnd,
                  onOutputPortPanCancel: onOutputPortPanCancel,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PortsStrip extends StatelessWidget {
  const _PortsStrip({
    required this.node,
    required this.connectedInputPortIds,
    required this.connectedOutputPortIds,
    required this.highlightedInputPortId,
    required this.invalidInputPortId,
    required this.onTap,
    required this.onOutputPortPanStart,
    required this.onOutputPortPanUpdate,
    required this.onOutputPortPanEnd,
    this.onOutputPortPanCancel,
  });

  final WorkflowNode node;
  final Set<String> connectedInputPortIds;
  final Set<String> connectedOutputPortIds;
  final String? highlightedInputPortId;
  final String? invalidInputPortId;
  final VoidCallback onTap;
  final void Function(WorkflowPortSpec port, DragStartDetails details) onOutputPortPanStart;
  final void Function(WorkflowPortSpec port, DragUpdateDetails details) onOutputPortPanUpdate;
  final void Function(WorkflowPortSpec port, DragEndDetails details) onOutputPortPanEnd;
  final void Function(WorkflowPortSpec port)? onOutputPortPanCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final inputs = node.inputPorts;
    final outputs = node.outputPorts;
    final rows = inputs.length > outputs.length ? inputs.length : outputs.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        WorkflowNodeMetrics.portHitPadding - 9,
        6,
        WorkflowNodeMetrics.portHitPadding - 9,
        4,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows; i++)
            SizedBox(
              height: WorkflowNodeMetrics.portRowHeight,
              child: Row(
                children: [
                  if (i < inputs.length)
                    Expanded(
                      child: IgnorePointer(
                        child: Row(
                          children: [
                            WorkflowPortAnchor(
                              portType: inputs[i].type,
                              connected: connectedInputPortIds.contains(inputs[i].id),
                              highlighted: highlightedInputPortId == inputs[i].id,
                              invalid: invalidInputPortId == inputs[i].id,
                            ),
                            Flexible(
                              child: Text(
                                workflowPortDisplayLabel(l10n, node.type, inputs[i]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  if (i < outputs.length)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IgnorePointer(
                          child: Text(
                            workflowPortDisplayLabel(l10n, node.type, outputs[i]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onTap,
                          onPanStart: (d) => onOutputPortPanStart(outputs[i], d),
                          onPanUpdate: (d) => onOutputPortPanUpdate(outputs[i], d),
                          onPanEnd: (d) => onOutputPortPanEnd(outputs[i], d),
                          onPanCancel: onOutputPortPanCancel == null
                              ? null
                              : () => onOutputPortPanCancel!(outputs[i]),
                          child: WorkflowPortAnchor(
                            portType: outputs[i].type,
                            connected: connectedOutputPortIds.contains(outputs[i].id),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
