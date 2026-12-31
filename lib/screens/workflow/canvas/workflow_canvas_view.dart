import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../core/responsive.dart';
import '../../../core/workflow_port_palette.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_model_resolver.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/app_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../nodes/workflow_node_card.dart';
import '../widgets/workflow_floating_bars.dart';
import '../widgets/workflow_gallery_picker.dart';
import 'workflow_canvas_controller.dart';
import 'workflow_canvas_painters.dart';

/// Infinite interactive DAG canvas with dot grid, cubic bezier wires,
/// drag-to-connect port validation, node dragging, minimap, and bottom zoom bar.
class WorkflowCanvasView extends StatefulWidget {
  const WorkflowCanvasView({
    super.key,
    required this.workflowState,
    required this.controller,
    this.topOverlayClearance = WorkflowGlassToolbar.clearance,
  });

  final WorkflowState workflowState;
  final WorkflowCanvasController controller;

  /// Top clearance reserved for an overlaid floating toolbar (0 on mobile).
  final double topOverlayClearance;

  @override
  State<WorkflowCanvasView> createState() => _WorkflowCanvasViewState();
}

class _WorkflowCanvasViewState extends State<WorkflowCanvasView>
    with SingleTickerProviderStateMixin {
  String? _fittedWorkflowId;
  Size _lastSize = Size.zero;
  final GlobalKey _canvasKey = GlobalKey();
  Offset _nodeDragStartWorld = Offset.zero;
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: AppMotion.breath,
  );

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _syncPulse(BuildContext context, bool anyRunning) {
    final allow = anyRunning && AppMotion.breathes(context);
    if (allow && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat();
    } else if (!allow && _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0;
    }
  }

  String? _modelLabelFor(WorkflowNode node, List<LLMModel> allModels) {
    final model = resolveWorkflowModel(node, allModels);
    if (model != null) return model.modelName.isNotEmpty ? model.modelName : model.modelId;
    return node.modelIdFallback.isNotEmpty ? node.modelIdFallback : null;
  }

  ({WorkflowNode node, WorkflowPortSpec port, bool valid, String? reason})? _hitTestInputPort(
    Offset worldPoint,
    WorkflowDocument doc,
    String sourceNodeId,
    WorkflowPortType sourceType,
    AppLocalizations l10n,
  ) {
    const hitRadius = 26.0;
    const hitRadiusSq = hitRadius * hitRadius;
    WorkflowNode? bestNode;
    WorkflowPortSpec? bestPort;
    var bestDistSq = hitRadiusSq;
    for (final node in doc.nodes) {
      for (final port in node.inputPorts) {
        final anchor =
            Offset(node.x, node.y) +
            WorkflowNodeMetrics.portLocalOffset(node.type, port.id, WorkflowPortDirection.input);
        final dx = worldPoint.dx - anchor.dx;
        final dy = worldPoint.dy - anchor.dy;
        final distSq = dx * dx + dy * dy;
        if (distSq <= bestDistSq) {
          bestDistSq = distSq;
          bestNode = node;
          bestPort = port;
        }
      }
    }
    if (bestNode == null || bestPort == null) return null;
    if (bestNode.id == sourceNodeId ||
        WorkflowValidator.wouldCreateCycle(doc, sourceNodeId, bestNode.id)) {
      return (node: bestNode, port: bestPort, valid: false, reason: l10n.workflowPortCycleError);
    }
    if (!isWorkflowPortCompatible(sourceType, bestPort.type)) {
      return (node: bestNode, port: bestPort, valid: false, reason: l10n.workflowPortIncompatible);
    }
    return (node: bestNode, port: bestPort, valid: true, reason: null);
  }

  Offset _globalToWorld(Offset globalPosition) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return widget.controller.screenToWorld(globalPosition);
    return widget.controller.screenToWorld(box.globalToLocal(globalPosition));
  }

  double _pointToSegmentDistanceSq(Offset p, Offset a, Offset b) {
    final abx = b.dx - a.dx;
    final aby = b.dy - a.dy;
    final lenSq = abx * abx + aby * aby;
    if (lenSq <= 0.0001) {
      final dx = p.dx - a.dx;
      final dy = p.dy - a.dy;
      return dx * dx + dy * dy;
    }
    final t = (((p.dx - a.dx) * abx + (p.dy - a.dy) * aby) / lenSq).clamp(0.0, 1.0);
    final cx = a.dx + abx * t;
    final cy = a.dy + aby * t;
    final dx = p.dx - cx;
    final dy = p.dy - cy;
    return dx * dx + dy * dy;
  }

  String? _hitTestEdgeId(Offset worldPoint, WorkflowDocument doc, double scale) {
    final threshold = 10.0 / scale.clamp(0.3, 2.0);
    final thresholdSq = threshold * threshold;
    for (final edge in doc.edges.reversed) {
      final src = doc.nodeById(edge.sourceNodeId);
      final dst = doc.nodeById(edge.targetNodeId);
      if (src == null || dst == null) continue;
      final p0 =
          Offset(src.x, src.y) +
          WorkflowNodeMetrics.portLocalOffset(
            src.type,
            edge.sourcePortId,
            WorkflowPortDirection.output,
          );
      final p3 =
          Offset(dst.x, dst.y) +
          WorkflowNodeMetrics.portLocalOffset(
            dst.type,
            edge.targetPortId,
            WorkflowPortDirection.input,
          );
      final dx = math.max(WorkflowEdgesPainter.minBezierHandle, (p3.dx - p0.dx).abs() * 0.45);
      final p1 = Offset(p0.dx + dx, p0.dy);
      final p2 = Offset(p3.dx - dx, p3.dy);
      Offset prev = p0;
      for (var i = 1; i <= 24; i++) {
        final t = i / 24.0;
        final u = 1.0 - t;
        final curr = Offset(
          u * u * u * p0.dx + 3 * u * u * t * p1.dx + 3 * u * t * t * p2.dx + t * t * t * p3.dx,
          u * u * u * p0.dy + 3 * u * u * t * p1.dy + 3 * u * t * t * p2.dy + t * t * t * p3.dy,
        );
        if (_pointToSegmentDistanceSq(worldPoint, prev, curr) <= thresholdSq) {
          return edge.id;
        }
        prev = curr;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final portPalette = WorkflowPortPalette.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomOffset = Responsive.isMobile(context)
        ? AppDock.clearanceOf(context)
        : (bottomInset > 0 ? bottomInset + AppSpace.s10 : AppSpace.s16);
    final workflow = widget.workflowState.activeWorkflow;
    final run = widget.workflowState.activeRun;
    final skippedNodeIds = widget.workflowState.skippedNodeIds;
    final allModels = context.select<AppState, List<LLMModel>>((s) => s.allModels);
    final anyRunning =
        run?.nodes.values.any((n) => n.status == WorkflowNodeStatus.running) ?? false;
    _syncPulse(context, anyRunning);

    final connectedInputsByNode = <String, Set<String>>{};
    final connectedOutputsByNode = <String, Set<String>>{};
    if (workflow != null) {
      for (final edge in workflow.edges) {
        (connectedOutputsByNode[edge.sourceNodeId] ??= <String>{}).add(edge.sourcePortId);
        (connectedInputsByNode[edge.targetNodeId] ??= <String>{}).add(edge.targetPortId);
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _lastSize = viewport;
        widget.controller.viewportSize = viewport;
        final canShowMinimap = viewport.width >= 520;
        if (workflow != null &&
            workflow.id != _fittedWorkflowId &&
            viewport.width > 0 &&
            viewport.height > 0) {
          _fittedWorkflowId = workflow.id;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            widget.controller.activeNodeDrag.value = null;
            widget.controller.wireDraft.value = null;
            widget.controller.fitToView(viewport, workflow.nodes);
          });
        }

        return ClipRect(
          key: _canvasKey,
          child: ColoredBox(
            color: scheme.surfaceContainer,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Background gesture surface for wheel zoom & pan.
                Listener(
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      final factor = event.scrollDelta.dy > 0 ? 0.92 : 1.08;
                      widget.controller.setScaleAround(
                        widget.controller.scale.value * factor,
                        event.localPosition,
                      );
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      if (workflow != null) {
                        final hitEdge = _hitTestEdgeId(
                          widget.controller.screenToWorld(details.localPosition),
                          workflow,
                          widget.controller.scale.value,
                        );
                        if (hitEdge != null) {
                          widget.workflowState.selectEdge(hitEdge);
                          return;
                        }
                      }
                      widget.workflowState.clearSelection();
                    },
                    onPanUpdate: (details) => widget.controller.panBy(details.delta),
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        widget.controller.pan,
                        widget.controller.scale,
                        widget.controller.activeNodeDrag,
                        widget.controller.wireDraft,
                        _pulseCtrl,
                      ]),
                      builder: (context, _) {
                        final pan = widget.controller.pan.value;
                        final scale = widget.controller.scale.value;
                        final rawDrag = widget.controller.activeNodeDrag.value;
                        final drag = rawDrag != null && workflow?.nodeById(rawDrag.nodeId) != null
                            ? rawDrag
                            : null;
                        final rawDraft = widget.controller.wireDraft.value;
                        final draft =
                            rawDraft != null && workflow?.nodeById(rawDraft.sourceNodeId) != null
                            ? rawDraft
                            : null;
                        if ((rawDrag != null && drag == null) ||
                            (rawDraft != null && draft == null)) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            final curDrag = widget.controller.activeNodeDrag.value;
                            if (curDrag != null &&
                                widget.workflowState.activeWorkflow?.nodeById(curDrag.nodeId) ==
                                    null) {
                              widget.controller.activeNodeDrag.value = null;
                            }
                            final curDraft = widget.controller.wireDraft.value;
                            if (curDraft != null &&
                                widget.workflowState.activeWorkflow?.nodeById(
                                      curDraft.sourceNodeId,
                                    ) ==
                                    null) {
                              widget.controller.wireDraft.value = null;
                            }
                          });
                        }

                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            CustomPaint(
                              painter: WorkflowGridPainter(
                                pan: pan,
                                scale: scale,
                                dotColor: scheme.outlineVariant.withValues(alpha: 0.7),
                              ),
                            ),
                            if (workflow != null)
                              CustomPaint(
                                painter: WorkflowEdgesPainter(
                                  nodes: workflow.nodes,
                                  edges: workflow.edges,
                                  selectedEdgeId: widget.workflowState.selectedEdgeId,
                                  activeDrag: drag,
                                  wireDraft: draft,
                                  run: run,
                                  pan: pan,
                                  scale: scale,
                                  palette: portPalette,
                                  primaryColor: scheme.primary,
                                  errorColor: scheme.error,
                                  surfaceColor: scheme.surface,
                                  onSurfaceColor: scheme.onSurface,
                                  mutedEdgeColor: scheme.outlineVariant,
                                  skippedNodeIds: skippedNodeIds,
                                  badgeTextStyle: Theme.of(context).textTheme.labelSmall!
                                      .copyWith(fontWeight: FontWeight.w700),
                                  pulsePhase: _pulseCtrl.value,
                                ),
                              ),
                            if (workflow != null)
                              for (final node in workflow.nodes)
                                Positioned(
                                  left:
                                      (node.x +
                                              (drag?.nodeId == node.id ? drag!.delta.dx : 0) -
                                              WorkflowNodeMetrics.portHitPadding) *
                                          scale +
                                      pan.dx,
                                  top:
                                      (node.y + (drag?.nodeId == node.id ? drag!.delta.dy : 0)) *
                                          scale +
                                      pan.dy,
                                  child: Transform.scale(
                                    scale: scale,
                                    alignment: Alignment.topLeft,
                                    child: WorkflowNodeCard(
                                      node: node,
                                      selected: widget.workflowState.selectedNodeId == node.id,
                                      dirty: widget.workflowState.dirtyNodeIds.contains(node.id),
                                      downstreamSkipped:
                                          node.enabled && skippedNodeIds.contains(node.id),
                                      onToggleEnabled: (enabled) =>
                                          widget.workflowState.setNodeEnabled(node.id, enabled),
                                      runState:
                                          run?.stateOf(node.id) ??
                                          WorkflowNodeRunState(nodeId: node.id),
                                      pausedReviewDraft:
                                          run?.stateOf(node.id).status ==
                                              WorkflowNodeStatus.pausedForReview
                                          ? widget.workflowState.resolvedPausedPromptFor(
                                              node,
                                              run!.stateOf(node.id),
                                            )
                                          : null,
                                      issues:
                                          widget.workflowState.validation?.issuesForNode(node.id) ??
                                          const [],
                                      modelLabel: _modelLabelFor(node, allModels),
                                      connectedInputPortIds:
                                          connectedInputsByNode[node.id] ?? const {},
                                      connectedOutputPortIds:
                                          connectedOutputsByNode[node.id] ?? const {},
                                      highlightedInputPortId:
                                          draft != null &&
                                              draft.hoverNodeId == node.id &&
                                              draft.isValidTarget
                                          ? draft.hoverPortId
                                          : null,
                                      invalidInputPortId:
                                          draft != null &&
                                              draft.hoverNodeId == node.id &&
                                              !draft.isValidTarget
                                          ? draft.hoverPortId
                                          : null,
                                      onTap: () => widget.workflowState.selectNode(node.id),
                                      onHeaderPanStart: (details) {
                                        widget.workflowState.selectNode(node.id);
                                        _nodeDragStartWorld = _globalToWorld(
                                          details.globalPosition,
                                        );
                                        widget.controller.activeNodeDrag.value = (
                                          nodeId: node.id,
                                          delta: Offset.zero,
                                        );
                                      },
                                      onHeaderPanUpdate: (details) {
                                        final current = widget.controller.activeNodeDrag.value;
                                        if (current == null || current.nodeId != node.id) {
                                          return;
                                        }
                                        final worldNow = _globalToWorld(details.globalPosition);
                                        widget.controller.activeNodeDrag.value = (
                                          nodeId: node.id,
                                          delta: worldNow - _nodeDragStartWorld,
                                        );
                                      },
                                      onHeaderPanEnd: (_) {
                                        final current = widget.controller.activeNodeDrag.value;
                                        widget.controller.activeNodeDrag.value = null;
                                        if (current != null &&
                                            current.nodeId == node.id &&
                                            current.delta != Offset.zero) {
                                          widget.workflowState.moveNode(
                                            node.id,
                                            node.x + current.delta.dx,
                                            node.y + current.delta.dy,
                                          );
                                        }
                                      },
                                      onHeaderPanCancel: () {
                                        if (widget.controller.activeNodeDrag.value?.nodeId ==
                                            node.id) {
                                          widget.controller.activeNodeDrag.value = null;
                                        }
                                      },
                                      onOutputPortPanStart: (port, details) {
                                        final start =
                                            Offset(node.x, node.y) +
                                            WorkflowNodeMetrics.portLocalOffset(
                                              node.type,
                                              port.id,
                                              WorkflowPortDirection.output,
                                            );
                                        final currentWorld = _globalToWorld(details.globalPosition);
                                        final hit = _hitTestInputPort(
                                          currentWorld,
                                          workflow,
                                          node.id,
                                          port.type,
                                          l10n,
                                        );
                                        widget.controller.wireDraft.value = WorkflowWireDraft(
                                          sourceNodeId: node.id,
                                          sourcePortId: port.id,
                                          sourceType: port.type,
                                          startWorld: start,
                                          currentWorld: currentWorld,
                                          hoverNodeId: hit?.node.id,
                                          hoverPortId: hit?.port.id,
                                          isValidTarget: hit?.valid ?? true,
                                          errorHint: hit?.reason,
                                        );
                                      },
                                      onOutputPortPanUpdate: (port, details) {
                                        final prev = widget.controller.wireDraft.value;
                                        if (prev == null) return;
                                        final nextWorld = _globalToWorld(details.globalPosition);
                                        final hit = _hitTestInputPort(
                                          nextWorld,
                                          workflow,
                                          node.id,
                                          port.type,
                                          l10n,
                                        );
                                        widget.controller.wireDraft.value = WorkflowWireDraft(
                                          sourceNodeId: prev.sourceNodeId,
                                          sourcePortId: prev.sourcePortId,
                                          sourceType: prev.sourceType,
                                          startWorld: prev.startWorld,
                                          currentWorld: nextWorld,
                                          hoverNodeId: hit?.node.id,
                                          hoverPortId: hit?.port.id,
                                          isValidTarget: hit?.valid ?? true,
                                          errorHint: hit?.reason,
                                        );
                                      },
                                      onOutputPortPanEnd: (port, _) {
                                        final draftEnd = widget.controller.wireDraft.value;
                                        widget.controller.wireDraft.value = null;
                                        if (draftEnd != null &&
                                            draftEnd.hoverNodeId != null &&
                                            draftEnd.hoverPortId != null &&
                                            draftEnd.isValidTarget) {
                                          widget.workflowState.connectPorts(
                                            sourceNodeId: draftEnd.sourceNodeId,
                                            sourcePortId: draftEnd.sourcePortId,
                                            targetNodeId: draftEnd.hoverNodeId!,
                                            targetPortId: draftEnd.hoverPortId!,
                                          );
                                        }
                                      },
                                      onOutputPortPanCancel: (_) {
                                        widget.controller.wireDraft.value = null;
                                      },
                                      onApprovePaused: () async {
                                        try {
                                          await widget.workflowState.resumePausedNode(node.id);
                                        } catch (error) {
                                          if (context.mounted) {
                                            AppSnackBar.error(context, error.toString());
                                          }
                                        }
                                      },
                                      onPickImage: node.type == WorkflowNodeType.imageInput
                                          ? () async {
                                              widget.workflowState.selectNode(node.id);
                                              final capturedWorkflowId = workflow.id;
                                              final picked = await showWorkflowGalleryImagePicker(
                                                context,
                                                initialPath: node.imagePath.isEmpty
                                                    ? null
                                                    : node.imagePath,
                                              );
                                              if (picked != null &&
                                                  picked.isNotEmpty &&
                                                  mounted &&
                                                  widget.workflowState.activeWorkflow?.id ==
                                                      capturedWorkflowId &&
                                                  widget.workflowState.activeWorkflow?.nodeById(
                                                        node.id,
                                                      ) !=
                                                      null) {
                                                widget.workflowState.updateNodeConfig(node.id, {
                                                  'imagePath': picked,
                                                });
                                              }
                                            }
                                          : null,
                                      onRetryNode:
                                          widget.workflowState.isRunActive ||
                                              widget.workflowState.isPausedForReview
                                          ? null
                                          : () async {
                                              try {
                                                await widget.workflowState.runNodeOnly(node.id);
                                              } catch (error) {
                                                if (context.mounted) {
                                                  AppSnackBar.error(context, error.toString());
                                                }
                                              }
                                            },
                                    ),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // Empty state card when workflow has no nodes.
                if (workflow != null && workflow.nodes.isEmpty)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpace.s22),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.account_tree_outlined, size: 32, color: scheme.outline),
                          const SizedBox(height: AppSpace.s10),
                          Text(
                            l10n.workflowEmptyTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            l10n.workflowEmptyDesc,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Live wire-rejection tooltip pill.
                ValueListenableBuilder<WorkflowWireDraft?>(
                  valueListenable: widget.controller.wireDraft,
                  builder: (context, draft, _) {
                    final hint = draft?.errorHint;
                    if (hint == null || hint.isEmpty) return const SizedBox.shrink();
                    return Positioned(
                      top: widget.topOverlayClearance + AppSpace.s6,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s10,
                            vertical: AppSpace.s4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.errorContainer,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            hint,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: scheme.onErrorContainer),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Bottom floating G2 zoom bar (#2).
                Positioned(
                  bottom: bottomOffset,
                  left: AppSpace.s16,
                  child: WorkflowZoomBar(
                    controller: widget.controller,
                    onZoomIn: () => widget.controller.zoomBy(1.15, _lastSize),
                    onZoomOut: () => widget.controller.zoomBy(0.87, _lastSize),
                    onFitView: () {
                      if (workflow != null) {
                        widget.controller.fitToView(_lastSize, workflow.nodes);
                      }
                    },
                    onAutoLayout: () {
                      widget.workflowState.autoLayout();
                      final updated = widget.workflowState.activeWorkflow;
                      if (updated != null) {
                        widget.controller.fitToView(_lastSize, updated.nodes);
                      }
                    },
                  ),
                ),

                // Optional opaque minimap overlay.
                ValueListenableBuilder<bool>(
                  valueListenable: widget.controller.showMinimap,
                  builder: (context, shown, _) {
                    if (!canShowMinimap || !shown || workflow == null || workflow.nodes.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Positioned(
                      right: AppSpace.s16,
                      bottom: bottomOffset,
                      child: Container(
                        width: 156,
                        height: 100,
                        padding: const EdgeInsets.all(AppSpace.s6),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(AppRadius.control),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: CustomPaint(
                          painter: _MinimapPainter(
                            nodes: workflow.nodes,
                            selectedNodeId: widget.workflowState.selectedNodeId,
                            nodeColor: scheme.outline,
                            selectedColor: scheme.primary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MinimapPainter extends CustomPainter {
  const _MinimapPainter({
    required this.nodes,
    required this.selectedNodeId,
    required this.nodeColor,
    required this.selectedColor,
  });

  final List<WorkflowNode> nodes;
  final String? selectedNodeId;
  final Color nodeColor;
  final Color selectedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    for (final n in nodes) {
      minX = math.min(minX, n.x);
      minY = math.min(minY, n.y);
      maxX = math.max(maxX, n.x + WorkflowNodeMetrics.nodeWidth);
      maxY = math.max(maxY, n.y + WorkflowNodeMetrics.totalHeightFor(n.type));
    }
    final cw = math.max(1.0, maxX - minX);
    final ch = math.max(1.0, maxY - minY);
    final s = math.min(size.width / cw, size.height / ch);
    final ox = (size.width - cw * s) / 2;
    final oy = (size.height - ch * s) / 2;
    for (final n in nodes) {
      final rect = Rect.fromLTWH(
        ox + (n.x - minX) * s,
        oy + (n.y - minY) * s,
        math.max(6, WorkflowNodeMetrics.nodeWidth * s),
        math.max(4, WorkflowNodeMetrics.totalHeightFor(n.type) * s),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.xs / 2)),
        Paint()..color = n.id == selectedNodeId ? selectedColor : nodeColor,
      );
    }
  }

  @override
  bool shouldRepaint(_MinimapPainter oldDelegate) =>
      oldDelegate.nodes != nodes ||
      oldDelegate.selectedNodeId != selectedNodeId ||
      oldDelegate.nodeColor != nodeColor ||
      oldDelegate.selectedColor != selectedColor;
}
