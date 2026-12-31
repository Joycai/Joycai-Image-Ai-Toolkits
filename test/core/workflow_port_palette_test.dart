import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/workflow_port_palette.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  double luminance(Color c) {
    double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  double contrast(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
  }

  for (final (name, palette, panel) in [
    ('light', WorkflowPortPalette.light, const Color(0xFFFCFBF9)),
    ('dark', WorkflowPortPalette.dark, const Color(0xFF1F1F1C)),
  ]) {
    test('$name port palette clears WCAG contrast floors', () {
      for (final key in ['image', 'imageList', 'text', 'video', 'audio']) {
        final pair = palette.forKey(key);
        expect(
          contrast(pair.onContainer, pair.container),
          greaterThanOrEqualTo(4.5),
          reason: '$name $key label on container',
        );
        expect(
          contrast(pair.stroke, panel),
          greaterThanOrEqualTo(3.0),
          reason: '$name $key stroke on panel',
        );
      }
    });
  }
}
