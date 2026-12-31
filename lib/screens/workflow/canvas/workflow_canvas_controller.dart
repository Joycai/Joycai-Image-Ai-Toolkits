import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';

/// Shared geometry constants for node cards and port anchors.
class WorkflowNodeMetrics {
  const WorkflowNodeMetrics._();

  static const double nodeWidth = 248;
  static const double portHitPadding = 12;
  static const double headerHeight = 42;
  static const double portRowHeight = 24;
  static const double portAnchorRadius = 7;

  static double bodyHeightFor(WorkflowNodeType type) => switch (type) {
    WorkflowNodeType.imageInput => 114,
    WorkflowNodeType.textInput => 82,
    WorkflowNodeType.promptMerge => 88,
    WorkflowNodeType.imageMux => 94,
    WorkflowNodeType.llmPrompt => 124,
    WorkflowNodeType.imageGenerate => 124,
    WorkflowNodeType.imageProcess => 126,
    WorkflowNodeType.outputPreview => 110,
  };

  static double totalHeightFor(WorkflowNodeType type) {
    final portCount = math.max(
      workflowInputPortsOf(type).length,
      workflowOutputPortsOf(type).length,
    );
    final portsHeight = portCount == 0 ? 0.0 : portCount * portRowHeight + 10.0;
    return headerHeight + portsHeight + bodyHeightFor(type);
  }

  /// World-space position of an input or output port anchor relative to the node's top-left.
  static Offset portLocalOffset(
    WorkflowNodeType type,
    String portId,
    WorkflowPortDirection direction,
  ) {
    final ports = direction == WorkflowPortDirection.input
        ? workflowInputPortsOf(type)
        : workflowOutputPortsOf(type);
    final index = ports.indexWhere((p) => p.id == portId);
    final rowIndex = index < 0 ? 0 : index;
    final y = headerHeight + 6.0 + rowIndex * portRowHeight + portRowHeight / 2;
    final x = direction == WorkflowPortDirection.input ? 0.0 : nodeWidth;
    return Offset(x, y);
  }
}

/// High-frequency wire-dragging state isolated via [ValueNotifier].
class WorkflowWireDraft {
  const WorkflowWireDraft({
    required this.sourceNodeId,
    required this.sourcePortId,
    required this.sourceType,
    required this.startWorld,
    required this.currentWorld,
    this.hoverNodeId,
    this.hoverPortId,
    this.isValidTarget = true,
    this.errorHint,
  });

  final String sourceNodeId;
  final String sourcePortId;
  final WorkflowPortType sourceType;
  final Offset startWorld;
  final Offset currentWorld;
  final String? hoverNodeId;
  final String? hoverPortId;
  final bool isValidTarget;
  final String? errorHint;
}

/// Controller holding high-frequency canvas pan/zoom/drag state outside
/// [WorkflowState] so pointer drags never rebuild the entire screen tree.
class WorkflowCanvasController {
  WorkflowCanvasController();

  final ValueNotifier<Offset> pan = ValueNotifier<Offset>(Offset.zero);
  final ValueNotifier<double> scale = ValueNotifier<double>(0.88);
  final ValueNotifier<({String nodeId, Offset delta})?> activeNodeDrag =
      ValueNotifier<({String nodeId, Offset delta})?>(null);
  final ValueNotifier<WorkflowWireDraft?> wireDraft = ValueNotifier<WorkflowWireDraft?>(null);
  final ValueNotifier<bool> showMinimap = ValueNotifier<bool>(false);
  Size viewportSize = Size.zero;

  static const double minScale = 0.3;
  static const double maxScale = 2.0;
  static const double _buttonZoomStep = 1.15;
  static const double _wheelZoomStep = 1.08;

  Offset screenToWorld(Offset screenPoint) => (screenPoint - pan.value) / scale.value;

  Offset worldToScreen(Offset worldPoint) => worldPoint * scale.value + pan.value;

  void setScaleAround(double nextScale, Offset focalScreen) {
    final clamped = nextScale.clamp(minScale, maxScale);
    if ((clamped - scale.value).abs() < 0.001) return;
    final focalWorld = screenToWorld(focalScreen);
    scale.value = clamped;
    pan.value = focalScreen - focalWorld * clamped;
  }

  void zoomIn(Size viewport) {
    setScaleAround(scale.value * _buttonZoomStep, viewport.center(Offset.zero));
  }

  void zoomOut(Size viewport) {
    setScaleAround(scale.value / _buttonZoomStep, viewport.center(Offset.zero));
  }

  void zoomFromScroll(double deltaY, Offset pointer) {
    if (deltaY == 0) return;
    final nextScale = deltaY > 0 ? scale.value / _wheelZoomStep : scale.value * _wheelZoomStep;
    setScaleAround(nextScale, pointer);
  }

  void panBy(Offset delta) {
    pan.value = pan.value + delta;
  }

  void centerOnNode(WorkflowNode node, Size viewport) {
    final nodeCenter = Offset(
      node.x + WorkflowNodeMetrics.nodeWidth / 2,
      node.y + WorkflowNodeMetrics.totalHeightFor(node.type) / 2,
    );
    pan.value = Offset(viewport.width / 2, viewport.height / 2) - nodeCenter * scale.value;
  }

  void fitToView(Size viewport, List<WorkflowNode> nodes) {
    if (nodes.isEmpty || viewport.isEmpty) {
      pan.value = Offset.zero;
      scale.value = 1.0;
      return;
    }
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    for (final node in nodes) {
      minX = math.min(minX, node.x);
      minY = math.min(minY, node.y);
      maxX = math.max(maxX, node.x + WorkflowNodeMetrics.nodeWidth);
      maxY = math.max(maxY, node.y + WorkflowNodeMetrics.totalHeightFor(node.type));
    }
    final contentW = math.max(1.0, maxX - minX);
    final contentH = math.max(1.0, maxY - minY);
    const padX = 56.0;
    const padTop = 76.0;
    const padBottom = 72.0;
    final availW = math.max(120.0, viewport.width - padX * 2);
    final availH = math.max(120.0, viewport.height - padTop - padBottom);
    final fitScale = math.min(availW / contentW, availH / contentH).clamp(minScale, 1.0);
    scale.value = fitScale;
    final centerWorld = Offset((minX + maxX) / 2, (minY + maxY) / 2);
    final centerScreen = Offset(viewport.width / 2, padTop + availH / 2);
    pan.value = centerScreen - centerWorld * fitScale;
  }

  void dispose() {
    pan.dispose();
    scale.dispose();
    activeNodeDrag.dispose();
    wireDraft.dispose();
    showMinimap.dispose();
  }
}
