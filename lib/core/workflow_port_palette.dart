import 'package:material_ui/material_ui.dart';

/// Dataflow port identity colours — one high-contrast set per brightness.
///
/// Kept independent of both [ThemeAccent] (selection/primary CTA) and
/// [AppSemanticColors] (success/warning/info/error) so port semantics never
/// collide with status badges or shift when the user changes theme accent.
///
/// Every `onContainer` clears WCAG AA (≥4.5:1) against its `container`, and
/// every `stroke` clears ≥3:1 against light/dark panels (`surface` and
/// `surfaceContainer`).
@immutable
class WorkflowPortColors {
  const WorkflowPortColors({
    required this.stroke,
    required this.container,
    required this.onContainer,
  });

  final Color stroke;
  final Color container;
  final Color onContainer;
}

@immutable
class WorkflowPortPalette {
  const WorkflowPortPalette({
    required this.image,
    required this.imageList,
    required this.text,
    required this.video,
    required this.audio,
  });

  final WorkflowPortColors image;
  final WorkflowPortColors imageList;
  final WorkflowPortColors text;
  final WorkflowPortColors video;
  final WorkflowPortColors audio;

  static const WorkflowPortPalette light = WorkflowPortPalette(
    image: WorkflowPortColors(
      stroke: Color(0xFF0E7A6D),
      container: Color(0xFFD6F1EC),
      onContainer: Color(0xFF084C44),
    ),
    imageList: WorkflowPortColors(
      stroke: Color(0xFF4355B9),
      container: Color(0xFFE0E5FA),
      onContainer: Color(0xFF25327E),
    ),
    text: WorkflowPortColors(
      stroke: Color(0xFF9A5B0A),
      container: Color(0xFFF7E9CF),
      onContainer: Color(0xFF5F3604),
    ),
    video: WorkflowPortColors(
      stroke: Color(0xFFA62E63),
      container: Color(0xFFF8DCE8),
      onContainer: Color(0xFF6B183D),
    ),
    audio: WorkflowPortColors(
      stroke: Color(0xFF2F6980),
      container: Color(0xFFD9ECF2),
      onContainer: Color(0xFF194151),
    ),
  );

  static const WorkflowPortPalette dark = WorkflowPortPalette(
    image: WorkflowPortColors(
      stroke: Color(0xFF44C7B5),
      container: Color(0xFF123632),
      onContainer: Color(0xFFA8EBE1),
    ),
    imageList: WorkflowPortColors(
      stroke: Color(0xFF8C9EFF),
      container: Color(0xFF1E264F),
      onContainer: Color(0xFFD2DAFF),
    ),
    text: WorkflowPortColors(
      stroke: Color(0xFFE8AD54),
      container: Color(0xFF3A2910),
      onContainer: Color(0xFFF8DBA9),
    ),
    video: WorkflowPortColors(
      stroke: Color(0xFFEB7AA9),
      container: Color(0xFF41182C),
      onContainer: Color(0xFFF9C8DD),
    ),
    audio: WorkflowPortColors(
      stroke: Color(0xFF6AB8D4),
      container: Color(0xFF13313D),
      onContainer: Color(0xFFBBE4F2),
    ),
  );

  static WorkflowPortPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  WorkflowPortColors forKey(String portTypeKey) => switch (portTypeKey) {
    'image' => image,
    'imageList' => imageList,
    'text' => text,
    'video' => video,
    'audio' => audio,
    _ => text,
  };
}
