import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../services/workflow/workflow_validator.dart';
import 'workflow_canvas_controller.dart';
import 'workflow_canvas_painters.dart';

({WorkflowNode node, WorkflowPortSpec port, bool valid, String? reason})? hitTestInputPort(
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

String? hitTestEdgeId(Offset worldPoint, WorkflowDocument doc, double scale) {
  final threshold =
      10.0 / scale.clamp(WorkflowCanvasController.minScale, WorkflowCanvasController.maxScale);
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
