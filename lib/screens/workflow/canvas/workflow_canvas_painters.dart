import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../core/workflow_port_palette.dart';
import '../../../models/workflow/workflow_edge.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import 'workflow_canvas_controller.dart';

/// Subtle dot-grid canvas ground matching the warm-stone design system.
class WorkflowGridPainter extends CustomPainter {
  const WorkflowGridPainter({required this.pan, required this.scale, required this.dotColor});

  final Offset pan;
  final double scale;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final step = 28.0 * scale;
    if (step < 8) return;
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    final startX = pan.dx % step;
    final startY = pan.dy % step;
    final radius = (1.1 * scale).clamp(0.8, 1.8);
    for (double x = startX; x < size.width; x += step) {
      for (double y = startY; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(WorkflowGridPainter oldDelegate) =>
      oldDelegate.pan != pan || oldDelegate.scale != scale || oldDelegate.dotColor != dotColor;
}

/// Paints cubic bezier dataflow edges, selection highlights, fan-in order
/// badges (`[1]`, `[2]`), and the live drag-to-connect wire draft.
class WorkflowEdgesPainter extends CustomPainter {
  const WorkflowEdgesPainter({
    required this.nodes,
    required this.edges,
    required this.selectedEdgeId,
    required this.activeDrag,
    required this.wireDraft,
    required this.run,
    required this.pan,
    required this.scale,
    required this.palette,
    required this.primaryColor,
    required this.errorColor,
    required this.surfaceColor,
    required this.onSurfaceColor,
    required this.mutedEdgeColor,
    required this.badgeTextStyle,
    this.skippedNodeIds = const {},
    this.pulsePhase = 0,
  });

  static const double minBezierHandle = 52.0;

  final List<WorkflowNode> nodes;
  final List<WorkflowEdge> edges;
  final String? selectedEdgeId;
  final ({String nodeId, Offset delta})? activeDrag;
  final WorkflowWireDraft? wireDraft;
  final WorkflowRunDocument? run;
  final Offset pan;
  final double scale;
  final WorkflowPortPalette palette;
  final Color primaryColor;
  final Color errorColor;
  final Color surfaceColor;
  final Color onSurfaceColor;
  final Color mutedEdgeColor;
  final TextStyle badgeTextStyle;
  final Set<String> skippedNodeIds;
  final double pulsePhase;

  Offset _nodePosition(WorkflowNode node) {
    if (activeDrag != null && activeDrag!.nodeId == node.id) {
      return Offset(node.x, node.y) + activeDrag!.delta;
    }
    return Offset(node.x, node.y);
  }

  Path _buildBezier(Offset from, Offset to) {
    final dx = math.max(minBezierHandle, (to.dx - from.dx).abs() * 0.45);
    return Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(from.dx + dx, from.dy, to.dx - dx, to.dy, to.dx, to.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(pan.dx, pan.dy);
    canvas.scale(scale);

    final byId = {for (final n in nodes) n.id: n};

    // Pre-count incoming edges per (targetNodeId, targetPortId) so multi-input
    // ports show [1], [2] badges when 2+ wires fan in.
    final incomingCounts = <String, int>{};
    for (final edge in edges) {
      final key = '${edge.targetNodeId}::${edge.targetPortId}';
      incomingCounts[key] = (incomingCounts[key] ?? 0) + 1;
    }

    for (final edge in edges) {
      final src = byId[edge.sourceNodeId];
      final dst = byId[edge.targetNodeId];
      if (src == null || dst == null) continue;
      final from =
          _nodePosition(src) +
          WorkflowNodeMetrics.portLocalOffset(
            src.type,
            edge.sourcePortId,
            WorkflowPortDirection.output,
          );
      final to =
          _nodePosition(dst) +
          WorkflowNodeMetrics.portLocalOffset(
            dst.type,
            edge.targetPortId,
            WorkflowPortDirection.input,
          );
      final srcPort = workflowPortById(src.type, edge.sourcePortId, WorkflowPortDirection.output);
      final isSkippedEdge = skippedNodeIds.contains(src.id) || skippedNodeIds.contains(dst.id);
      final isSelected = selectedEdgeId == edge.id;
      final color = isSelected
          ? primaryColor
          : isSkippedEdge
          ? mutedEdgeColor
          : palette.forKey(srcPort?.type.name ?? 'text').stroke;
      final dstRunning =
          !isSkippedEdge && run?.stateOf(dst.id).status == WorkflowNodeStatus.running;
      final strokeW = isSelected ? 3.2 : (isSkippedEdge ? 1.6 : (dstRunning ? 2.6 : 2.1));

      final path = _buildBezier(from, to);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round;

      if (dstRunning) {
        for (final metric in path.computeMetrics()) {
          final len = metric.length;
          const dash = 8.0;
          const gap = 6.0;
          final shift = (pulsePhase * (dash + gap)) % (dash + gap);
          double dist = -shift;
          while (dist < len) {
            final start = dist.clamp(0.0, len);
            final end = (dist + dash).clamp(0.0, len);
            if (end > start) {
              canvas.drawPath(metric.extractPath(start, end), paint);
            }
            dist += dash + gap;
          }
        }
      } else if (isSkippedEdge && !isSelected) {
        for (final metric in path.computeMetrics()) {
          double dist = 0;
          const dash = 5.0;
          const gap = 5.0;
          while (dist < metric.length) {
            canvas.drawPath(metric.extractPath(dist, math.min(dist + dash, metric.length)), paint);
            dist += dash + gap;
          }
        }
      } else {
        canvas.drawPath(path, paint);
      }

      // Draw fan-in order badge along the curve (t = 0.72) where wires are
      // separated and clear of sibling port diamonds below `imageList`.
      final key = '${edge.targetNodeId}::${edge.targetPortId}';
      if ((incomingCounts[key] ?? 0) > 1) {
        final metrics = path.computeMetrics().toList();
        if (metrics.isNotEmpty) {
          final metric = metrics.first;
          final tangent = metric.getTangentForOffset(metric.length * 0.72);
          final badgeCenter =
              tangent?.position ?? Offset(to.dx - 52, (from.dy + to.dy) * 0.25 + to.dy * 0.75);
          final badgeRect = RRect.fromRectAndRadius(
            Rect.fromCenter(center: badgeCenter, width: 18, height: 15),
            const Radius.circular(AppRadius.xs),
          );
          canvas.drawRRect(badgeRect.inflate(1.5), Paint()..color = surfaceColor);
          canvas.drawRRect(badgeRect, Paint()..color = surfaceColor);
          canvas.drawRRect(
            badgeRect,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
          final painter = TextPainter(
            text: TextSpan(
              text: '${edge.order + 1}',
              style: badgeTextStyle.copyWith(
                color: isSkippedEdge && !isSelected ? mutedEdgeColor : onSurfaceColor,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, badgeCenter - Offset(painter.width / 2, painter.height / 2));
          painter.dispose();
        }
      }
    }

    // Active drag-to-connect wire draft.
    final draft = wireDraft;
    if (draft != null) {
      final color = draft.isValidTarget ? palette.forKey(draft.sourceType.name).stroke : errorColor;
      final path = _buildBezier(draft.startWorld, draft.currentWorld);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final metric in path.computeMetrics()) {
        double dist = 0;
        const dash = 7.0;
        const gap = 5.0;
        while (dist < metric.length) {
          canvas.drawPath(metric.extractPath(dist, math.min(dist + dash, metric.length)), paint);
          dist += dash + gap;
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(WorkflowEdgesPainter oldDelegate) =>
      oldDelegate.nodes != nodes ||
      oldDelegate.edges != edges ||
      oldDelegate.selectedEdgeId != selectedEdgeId ||
      oldDelegate.activeDrag != activeDrag ||
      oldDelegate.wireDraft != wireDraft ||
      oldDelegate.run != run ||
      oldDelegate.pan != pan ||
      oldDelegate.scale != scale ||
      oldDelegate.pulsePhase != pulsePhase ||
      oldDelegate.palette != palette ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.errorColor != errorColor ||
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.onSurfaceColor != onSurfaceColor ||
      oldDelegate.mutedEdgeColor != mutedEdgeColor ||
      oldDelegate.badgeTextStyle != badgeTextStyle ||
      !setEquals(oldDelegate.skippedNodeIds, skippedNodeIds);
}
