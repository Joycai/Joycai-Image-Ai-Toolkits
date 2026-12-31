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
import '../../../state/app_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_snackbar.dart';
import '../nodes/workflow_node_card.dart';
import '../widgets/workflow_floating_bars.dart';
import '../widgets/workflow_gallery_picker.dart';
import 'workflow_canvas_controller.dart';
import 'workflow_canvas_hit_test.dart';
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

/// Captured once per document build, outside the animation and gesture listener.
class _CanvasGraph {
  _CanvasGraph(this.workflow, this.run, this.skippedNodeIds, this.allModels) {
    if (workflow != null) {
      for (final edge in workflow!.edges) {
        (connectedOutputsByNode[edge.sourceNodeId] ??= <String>{}).add(edge.sourcePortId);
        (connectedInputsByNode[edge.targetNodeId] ??= <String>{}).add(edge.targetPortId);
      }
    }
  }

  final WorkflowDocument? workflow;
  final WorkflowRunDocument? run;
  final Set<String> skippedNodeIds;
  final List<LLMModel> allModels;
  final connectedInputsByNode = <String, Set<String>>{};
  final connectedOutputsByNode = <String, Set<String>>{};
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

  Offset _globalToWorld(Offset globalPosition) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return widget.controller.screenToWorld(globalPosition);
    return widget.controller.screenToWorld(box.globalToLocal(globalPosition));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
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
    final graph = _CanvasGraph(workflow, run, skippedNodeIds, allModels);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _lastSize = viewport;
        widget.controller.viewportSize = viewport;
        _fitWorkflow(workflow, viewport);

        return ClipRect(
          key: _canvasKey,
          child: ColoredBox(
            color: scheme.surfaceContainer,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _gestureSurface(graph),
                if (workflow != null && workflow.nodes.isEmpty) _emptyState(context, scheme, l10n),
                _wireHint(scheme),
                _zoomBar(workflow, bottomOffset),
                _minimap(workflow, scheme, bottomOffset, viewport.width >= 520),
              ],
            ),
          ),
        );
      },
    );
  }

  void _fitWorkflow(WorkflowDocument? workflow, Size viewport) {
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
  }

  Widget _gestureSurface(_CanvasGraph graph) {
    final workflow = graph.workflow;
    return Listener(
      onPointerSignal: (event) {
        if (event is PointerScrollEvent) {
          widget.controller.zoomFromScroll(event.scrollDelta.dy, event.localPosition);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          if (workflow != null) {
            final hitEdge = hitTestEdgeId(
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
          builder: (context, _) => _buildGraph(context, graph),
        ),
      ),
    );
  }

  Widget _buildGraph(BuildContext context, _CanvasGraph graph) {
    final workflow = graph.workflow;
    final scheme = Theme.of(context).colorScheme;
    final portPalette = WorkflowPortPalette.of(context);
    final pan = widget.controller.pan.value;
    final scale = widget.controller.scale.value;
    final rawDrag = widget.controller.activeNodeDrag.value;
    final drag = rawDrag != null && workflow?.nodeById(rawDrag.nodeId) != null ? rawDrag : null;
    final rawDraft = widget.controller.wireDraft.value;
    final draft = rawDraft != null && workflow?.nodeById(rawDraft.sourceNodeId) != null
        ? rawDraft
        : null;
    if ((rawDrag != null && drag == null) || (rawDraft != null && draft == null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _clearStaleGestures());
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
              run: graph.run,
              pan: pan,
              scale: scale,
              palette: portPalette,
              primaryColor: scheme.primary,
              errorColor: scheme.error,
              surfaceColor: scheme.surface,
              onSurfaceColor: scheme.onSurface,
              mutedEdgeColor: scheme.outlineVariant,
              skippedNodeIds: graph.skippedNodeIds,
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
              top: (node.y + (drag?.nodeId == node.id ? drag!.delta.dy : 0)) * scale + pan.dy,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topLeft,
                child: _nodeCard(context, graph, workflow, node, draft),
              ),
            ),
      ],
    );
  }

  void _clearStaleGestures() {
    if (!mounted) return;
    final curDrag = widget.controller.activeNodeDrag.value;
    if (curDrag != null && widget.workflowState.activeWorkflow?.nodeById(curDrag.nodeId) == null) {
      widget.controller.activeNodeDrag.value = null;
    }
    final curDraft = widget.controller.wireDraft.value;
    if (curDraft != null &&
        widget.workflowState.activeWorkflow?.nodeById(curDraft.sourceNodeId) == null) {
      widget.controller.wireDraft.value = null;
    }
  }

  Widget _nodeCard(
    BuildContext context,
    _CanvasGraph graph,
    WorkflowDocument workflow,
    WorkflowNode node,
    WorkflowWireDraft? draft,
  ) {
    final runState = graph.run?.stateOf(node.id) ?? WorkflowNodeRunState(nodeId: node.id);
    final hover = draft?.hoverNodeId == node.id ? draft : null;
    return WorkflowNodeCard(
      node: node,
      selected: widget.workflowState.selectedNodeId == node.id,
      dirty: widget.workflowState.dirtyNodeIds.contains(node.id),
      downstreamSkipped: node.enabled && graph.skippedNodeIds.contains(node.id),
      onToggleEnabled: (enabled) => widget.workflowState.setNodeEnabled(node.id, enabled),
      runState: runState,
      pausedReviewDraft: runState.status == WorkflowNodeStatus.pausedForReview
          ? widget.workflowState.resolvedPausedPromptFor(node, runState)
          : null,
      issues: widget.workflowState.validation?.issuesForNode(node.id) ?? const [],
      modelLabel: _modelLabelFor(node, graph.allModels),
      connectedInputPortIds: graph.connectedInputsByNode[node.id] ?? const {},
      connectedOutputPortIds: graph.connectedOutputsByNode[node.id] ?? const {},
      highlightedInputPortId: hover != null && hover.isValidTarget ? hover.hoverPortId : null,
      invalidInputPortId: hover != null && !hover.isValidTarget ? hover.hoverPortId : null,
      onTap: () => widget.workflowState.selectNode(node.id),
      onHeaderPanStart: (details) => _startDrag(node, details.globalPosition),
      onHeaderPanUpdate: (details) => _updateDrag(node, details.globalPosition),
      onHeaderPanEnd: (_) => _endDrag(node),
      onHeaderPanCancel: () {
        if (widget.controller.activeNodeDrag.value?.nodeId == node.id) {
          widget.controller.activeNodeDrag.value = null;
        }
      },
      onOutputPortPanStart: (port, details) =>
          _moveWire(workflow, node, port, details.globalPosition, starting: true),
      onOutputPortPanUpdate: (port, details) =>
          _moveWire(workflow, node, port, details.globalPosition, starting: false),
      onOutputPortPanEnd: (_, _) => _connectWire(),
      onOutputPortPanCancel: (_) {
        widget.controller.wireDraft.value = null;
      },
      onApprovePaused: () =>
          _runAction(context, () => widget.workflowState.resumePausedNode(node.id)),
      onPickImage: node.type == WorkflowNodeType.imageInput
          ? () => _pickImage(context, workflow, node)
          : null,
      onRetryNode: widget.workflowState.isRunActive || widget.workflowState.isPausedForReview
          ? null
          : () => _runAction(context, () => widget.workflowState.runNodeOnly(node.id)),
    );
  }

  void _startDrag(WorkflowNode node, Offset globalPosition) {
    widget.workflowState.selectNode(node.id);
    _nodeDragStartWorld = _globalToWorld(globalPosition);
    widget.controller.activeNodeDrag.value = (nodeId: node.id, delta: Offset.zero);
  }

  void _updateDrag(WorkflowNode node, Offset globalPosition) {
    final current = widget.controller.activeNodeDrag.value;
    if (current == null || current.nodeId != node.id) {
      return;
    }
    final worldNow = _globalToWorld(globalPosition);
    widget.controller.activeNodeDrag.value = (
      nodeId: node.id,
      delta: worldNow - _nodeDragStartWorld,
    );
  }

  void _endDrag(WorkflowNode node) {
    final current = widget.controller.activeNodeDrag.value;
    widget.controller.activeNodeDrag.value = null;
    if (current != null && current.nodeId == node.id && current.delta != Offset.zero) {
      widget.workflowState.moveNode(node.id, node.x + current.delta.dx, node.y + current.delta.dy);
    }
  }

  void _moveWire(
    WorkflowDocument workflow,
    WorkflowNode node,
    WorkflowPortSpec port,
    Offset globalPosition, {
    required bool starting,
  }) {
    final previous = starting ? null : widget.controller.wireDraft.value;
    if (!starting && previous == null) return;
    final start =
        previous?.startWorld ??
        Offset(node.x, node.y) +
            WorkflowNodeMetrics.portLocalOffset(node.type, port.id, WorkflowPortDirection.output);
    final currentWorld = _globalToWorld(globalPosition);
    final hit = hitTestInputPort(
      currentWorld,
      workflow,
      node.id,
      port.type,
      AppLocalizations.of(context)!,
    );
    widget.controller.wireDraft.value = WorkflowWireDraft(
      sourceNodeId: previous?.sourceNodeId ?? node.id,
      sourcePortId: previous?.sourcePortId ?? port.id,
      sourceType: previous?.sourceType ?? port.type,
      startWorld: start,
      currentWorld: currentWorld,
      hoverNodeId: hit?.node.id,
      hoverPortId: hit?.port.id,
      isValidTarget: hit?.valid ?? true,
      errorHint: hit?.reason,
    );
  }

  void _connectWire() {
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
  }

  Future<void> _runAction(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (context.mounted) {
        AppSnackBar.error(context, error.toString());
      }
    }
  }

  Future<void> _pickImage(
    BuildContext context,
    WorkflowDocument workflow,
    WorkflowNode node,
  ) async {
    widget.workflowState.selectNode(node.id);
    final capturedWorkflowId = workflow.id;
    final picked = await showWorkflowGalleryImagePicker(
      context,
      initialPath: node.imagePath.isEmpty ? null : node.imagePath,
    );
    if (picked != null &&
        picked.isNotEmpty &&
        mounted &&
        widget.workflowState.activeWorkflow?.id == capturedWorkflowId &&
        widget.workflowState.activeWorkflow?.nodeById(node.id) != null) {
      widget.workflowState.updateNodeConfig(node.id, {'imagePath': picked});
    }
  }

  Widget _emptyState(BuildContext context, ColorScheme scheme, AppLocalizations l10n) => Center(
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
          Text(l10n.workflowEmptyTitle, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.workflowEmptyDesc,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    ),
  );

  Widget _wireHint(ColorScheme scheme) => ValueListenableBuilder<WorkflowWireDraft?>(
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
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s4),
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
  );

  Widget _zoomBar(WorkflowDocument? workflow, double bottomOffset) => Positioned(
    bottom: bottomOffset,
    left: AppSpace.s16,
    child: WorkflowZoomBar(
      controller: widget.controller,
      onZoomIn: () => widget.controller.zoomIn(_lastSize),
      onZoomOut: () => widget.controller.zoomOut(_lastSize),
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
  );

  Widget _minimap(
    WorkflowDocument? workflow,
    ColorScheme scheme,
    double bottomOffset,
    bool canShowMinimap,
  ) => ValueListenableBuilder<bool>(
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
  );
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
