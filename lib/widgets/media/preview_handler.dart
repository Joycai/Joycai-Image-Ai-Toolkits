import 'package:material_ui/material_ui.dart';

/// Strategy for previewing a single file type inside [MediaPreviewDialog].
///
/// To support a new file type, implement this interface and register it via
/// `PreviewRegistry.register`. Each handler is responsible for rendering both
/// the full-screen content (the page in the pager) and the small thumbnail
/// shown in the bottom strip.
abstract class PreviewHandler {
  /// Whether this handler can preview the file at [path] (usually an
  /// extension check).
  bool canHandle(String path);

  /// Builds the full-screen preview for [path].
  ///
  /// [isActive] is true only for the page currently shown in the pager, so
  /// handlers can lazily allocate heavy resources (e.g. video players) and
  /// release them when the page scrolls away.
  Widget buildContent(BuildContext context, {required String path, required bool isActive});

  /// Builds the small thumbnail shown in the bottom strip for [path].
  Widget buildThumbnail(BuildContext context, {required String path});
}
