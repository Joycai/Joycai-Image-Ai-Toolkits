import 'image_preview_handler.dart';
import 'preview_handler.dart';
import 'video_preview_handler.dart';

/// Resolves the [PreviewHandler] responsible for a given file.
///
/// Handlers are tried in registration order; the first whose [canHandle]
/// returns true wins. [ImagePreviewHandler] is registered last and acts as the
/// fallback for anything no other handler claims.
class PreviewRegistry {
  PreviewRegistry._();

  static final List<PreviewHandler> _handlers = [
    VideoPreviewHandler(),
    // Keep the image handler last: it is the default fallback.
    ImagePreviewHandler(),
  ];

  static final ImagePreviewHandler _fallback = ImagePreviewHandler();

  /// Registers an additional [handler]. Inserted before the image fallback so
  /// it takes precedence over the default but after any earlier handlers.
  static void register(PreviewHandler handler) {
    _handlers.insert(_handlers.length - 1, handler);
  }

  /// Returns the handler for [path], or the image fallback if none matches.
  static PreviewHandler resolve(String path) {
    for (final handler in _handlers) {
      if (handler.canHandle(path)) return handler;
    }
    return _fallback;
  }
}
