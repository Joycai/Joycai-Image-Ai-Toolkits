import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../core/folder_outline_labels.dart';
import '../../../core/folder_outline_spy.dart';
import '../../../core/responsive.dart';
import '../../../state/file_browser_state.dart';
import '../../../widgets/files/folder_outline_bar.dart';

/// What the outline bar draws: the folder runs and which of them the last
/// scan could not read. Not the files, not the selection.
typedef _OutlineInputs = ({List<FolderSection> sections, Set<String> unreachable});

_OutlineInputs _outlineInputs(FileBrowserState s) =>
    (sections: s.folderSections, unreachable: s.unreachableDirectories);

/// The folder outline under the filter row (`A1b · 1d`): fixed chrome on the
/// column colour, up while the listing has more than one folder to index,
/// and folding away (M2) when it does not.
class BrowserOutline extends StatelessWidget {
  const BrowserOutline({
    super.key,
    required this.spy,
    required this.onJump,
    required this.onShowOnly,
    required this.onRemove,
    required this.onReveal,
    required this.onReAuthorize,
  });

  final FolderOutlineSpy spy;
  final ValueChanged<int> onJump;
  final ValueChanged<String> onShowOnly;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onReveal;
  final ValueChanged<String> onReAuthorize;

  @override
  Widget build(BuildContext context) {
    final inputs = context.select<FileBrowserState, _OutlineInputs>(_outlineInputs);
    final show = inputs.sections.length > 1;
    Widget child = const SizedBox(width: double.infinity, height: 0);
    if (show) {
      final paths = [for (final s in inputs.sections) s.path];
      final labels = folderOutlineLabels(paths);
      child = FolderOutlineBar(
        entries: [
          for (var i = 0; i < paths.length; i++)
            FolderOutlineEntry(
              path: paths[i],
              label: labels[i],
              count: inputs.sections[i].count,
              unreachable: inputs.unreachable.contains(paths[i]),
            ),
        ],
        currentIndex: spy.currentIndex,
        onJump: onJump,
        host: FolderOutlineHost.opaque,
        forceCollapsed: Responsive.isMobile(context),
        onShowOnly: onShowOnly,
        onRemove: onRemove,
        onReveal: onReveal,
        onReAuthorize: onReAuthorize,
      );
    }
    return ClipRect(
      child: AnimatedSize(
        duration: AppMotion.durationOf(context, AppMotion.state),
        curve: AppMotion.enter,
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}
