import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/files/directory_access_service.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_icon_button.dart';
import '../../../widgets/ui/app_segmented_control.dart';
import '../../../widgets/ui/app_text_field.dart';
import '../../../widgets/ui/dashed_border.dart';
import 'settings_layout.dart';

enum _McpFoldersView { list, text }

List<String> mcpFolderLines(String text) =>
    text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

/// Keeps the unfinished add form local. The parent owns the editable rules
/// because they are applied and synchronized together with the port.
class McpFolderEditor extends StatefulWidget {
  const McpFolderEditor({
    super.key,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.onPickFolder,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;
  final Future<String?> Function()? onPickFolder;

  @override
  State<McpFolderEditor> createState() => _McpFolderEditorState();
}

class _McpFolderEditorState extends State<McpFolderEditor> {
  final TextEditingController _newFolder = TextEditingController();
  _McpFoldersView _foldersView = _McpFoldersView.list;
  bool _addingFolder = false;
  bool _newFolderRecursive = true;

  @override
  void dispose() {
    _newFolder.dispose();
    super.dispose();
  }

  static bool _isDirectOnlyRule(String line) => line.endsWith('/*') && !line.endsWith('/**');

  Future<void> _pickNewFolder() async {
    final picked =
        await (widget.onPickFolder?.call() ??
            DirectoryAccessService.instance.pickDirectory(readOnly: true));
    if (!mounted || picked == null || picked.trim().isEmpty) return;
    _newFolder.text = picked.trim();
  }

  void _commitNewFolder() {
    var path = _newFolder.text.trim();
    if (path.isEmpty) return;
    if (!path.endsWith('/*') && !path.endsWith('/**')) {
      final clean = path.length > 1 && path.endsWith('/')
          ? path.substring(0, path.length - 1)
          : path;
      path = _newFolderRecursive ? '$clean/**' : '$clean/*';
    }
    final lines = mcpFolderLines(widget.controller.text);
    if (!lines.contains(path)) {
      lines.add(path);
      widget.controller.text = lines.join('\n');
      widget.onChanged();
    }
    setState(() {
      _newFolder.clear();
      _addingFolder = false;
    });
  }

  void _removeFolderAt(int index) {
    final lines = mcpFolderLines(widget.controller.text);
    if (index < 0 || index >= lines.length) return;
    lines.removeAt(index);
    widget.controller.text = lines.join('\n');
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final ready = widget.enabled;
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final lines = mcpFolderLines(widget.controller.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildToolbar(context),
        const SizedBox(height: AppSpace.s6),
        if (_foldersView == _McpFoldersView.list) ...[
          ClipRect(
            child: AnimatedSize(
              duration: AppMotion.sceneOf(context),
              curve: AppMotion.enter,
              alignment: Alignment.topCenter,
              child: !_addingFolder
                  ? const SizedBox(width: double.infinity, height: 0)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s6),
                      child: _AddFolderComposer(
                        controller: _newFolder,
                        recursive: _newFolderRecursive,
                        enabled: ready,
                        onRecursiveChanged: (v) => setState(() => _newFolderRecursive = v),
                        onPickFolder: _pickNewFolder,
                        onCancel: () => setState(() {
                          _addingFolder = false;
                          _newFolder.clear();
                        }),
                        onConfirm: _commitNewFolder,
                      ),
                    ),
            ),
          ),
          _buildRules(context, lines),
        ] else ...[
          SettingsFieldScope(
            enabled: ready,
            child: AppTextField(
              key: const Key('mcp-folders'),
              controller: widget.controller,
              enabled: ready,
              minLines: 3,
              maxLines: 5,
              hint: l10n.mcpFolderPathHint,
              style: textTheme.bodyMedium?.mono,
              onChanged: (_) => widget.onChanged(),
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            l10n.mcpFoldersHint,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: AppType.proseHeight,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildToolbar(BuildContext context) {
    final ready = widget.enabled;
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.s10,
      runSpacing: AppSpace.s6,
      children: [
        Text(
          l10n.mcpReferenceFolders,
          style: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w400,
            color: ready ? colorScheme.onSurfaceVariant : colorScheme.outline,
          ),
        ),
        Wrap(
          spacing: AppSpace.s6,
          runSpacing: AppSpace.s6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppSegmentedControl<_McpFoldersView>(
              key: const Key('mcp-folders-view'),
              value: _foldersView,
              compact: true,
              style: AppSegmentStyle.raised,
              track: AppSegmentTrack.outlined,
              segments: [
                AppSegment(value: _McpFoldersView.list, label: l10n.mcpFoldersViewList),
                AppSegment(value: _McpFoldersView.text, label: l10n.mcpFoldersViewText),
              ],
              onChanged: (next) => setState(() {
                _foldersView = next;
                if (next == _McpFoldersView.text) _addingFolder = false;
              }),
            ),
            if (_foldersView == _McpFoldersView.list)
              AppButton(
                key: const Key('mcp-add-folder-button'),
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                icon: Icons.add_rounded,
                label: l10n.mcpAddFolder,
                onPressed: ready ? () => setState(() => _addingFolder = !_addingFolder) : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRules(BuildContext context, List<String> lines) {
    final ready = widget.enabled;
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    if (lines.isEmpty) {
      return DashedBorder(
        color: colorScheme.outlineVariant,
        radius: AppRadius.control,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.folder_off_outlined, size: AppSize.iconMd, color: colorScheme.outline),
              const SizedBox(width: AppSpace.s6),
              Flexible(
                child: Text(
                  l10n.mcpFoldersEmpty,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: AppType.proseHeight,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (int i, String line) in lines.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpace.s6),
          _FolderRuleRow(
            index: i,
            line: line,
            directOnly: _isDirectOnlyRule(line),
            onRemove: ready ? () => _removeFolderAt(i) : null,
          ),
        ],
      ],
    );
  }
}

class _AddFolderComposer extends StatelessWidget {
  const _AddFolderComposer({
    required this.controller,
    required this.recursive,
    required this.enabled,
    required this.onRecursiveChanged,
    required this.onPickFolder,
    required this.onCancel,
    required this.onConfirm,
  });

  final TextEditingController controller;
  final bool recursive;
  final bool enabled;
  final ValueChanged<bool> onRecursiveChanged;
  final VoidCallback onPickFolder;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: SettingsFieldScope(
                    enabled: enabled,
                    child: AppTextField(
                      key: const Key('mcp-add-folder-input'),
                      controller: controller,
                      enabled: enabled,
                      hint: l10n.mcpFolderPathHint,
                      style: textTheme.bodySmall?.mono,
                      onSubmitted: (_) => onConfirm(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s6),
                AppIconButton(
                  key: const Key('mcp-browse-folder-button'),
                  icon: Icons.folder_open_outlined,
                  tooltip: l10n.mcpBrowseFolder,
                  onPressed: enabled ? onPickFolder : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s6),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s10,
              runSpacing: AppSpace.s6,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: enabled ? () => onRecursiveChanged(!recursive) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            key: const Key('mcp-add-folder-recursive'),
                            value: recursive,
                            onChanged: enabled ? (v) => onRecursiveChanged(v ?? true) : null,
                          ),
                        ),
                        const SizedBox(width: AppSpace.s6),
                        Text(l10n.mcpIncludeSubfolders, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      variant: AppButtonVariant.text,
                      size: AppButtonSize.compact,
                      label: l10n.cancel,
                      onPressed: onCancel,
                    ),
                    const SizedBox(width: AppSpace.s6),
                    AppButton(
                      key: const Key('mcp-confirm-add-folder'),
                      variant: AppButtonVariant.primary,
                      size: AppButtonSize.compact,
                      label: l10n.add,
                      onPressed: enabled ? onConfirm : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderRuleRow extends StatelessWidget {
  const _FolderRuleRow({
    required this.index,
    required this.line,
    required this.directOnly,
    required this.onRemove,
  });

  final int index;
  final String line;
  final bool directOnly;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s10, AppSpace.s6, AppSpace.s4, AppSpace.s6),
        child: Row(
          children: [
            Icon(Icons.folder_outlined, size: AppSize.iconMd, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Tooltip(
                message: line,
                child: Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.mono,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: directOnly ? colorScheme.surfaceContainerHighest : colorScheme.accentTint,
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
                child: Text(
                  directOnly ? l10n.mcpFolderDirectOnly : l10n.mcpFolderRecursive,
                  style: textTheme.labelSmall?.copyWith(
                    color: directOnly ? colorScheme.onSurfaceVariant : colorScheme.onAccentTint,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s4),
            AppIconButton(
              key: Key('mcp-remove-folder-$index'),
              outlined: false,
              size: AppSize.compact,
              icon: Icons.close_rounded,
              tooltip: l10n.mcpRemoveFolder,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
