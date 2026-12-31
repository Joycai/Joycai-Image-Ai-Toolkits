import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/mcp_server_state.dart';
import '../../../widgets/ui/app_icon_button.dart';
import '../../../widgets/ui/app_text_field.dart';
import 'settings_layout.dart';

class McpConnectionFields extends StatefulWidget {
  const McpConnectionFields({
    super.key,
    required this.server,
    required this.port,
    required this.isMobile,
    required this.ready,
    required this.copiedToken,
    required this.onPortChanged,
    required this.onCopyToken,
  });

  final McpServerState server;
  final TextEditingController port;
  final bool isMobile;
  final bool ready;
  final bool copiedToken;
  final VoidCallback onPortChanged;
  final VoidCallback onCopyToken;

  @override
  State<McpConnectionFields> createState() => _McpConnectionFieldsState();
}

class _McpConnectionFieldsState extends State<McpConnectionFields> {
  bool _tokenVisible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final ready = widget.ready;
    final server = widget.server;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = widget.isMobile || constraints.maxWidth < 420;
        final portField = SettingsField(
          label: l10n.port,
          enabled: ready,
          child: AppTextField(
            key: const Key('mcp-port'),
            controller: widget.port,
            enabled: ready,
            keyboardType: TextInputType.number,
            style: textTheme.bodyMedium?.mono,
            onChanged: (_) => widget.onPortChanged(),
          ),
        );
        final tokenField = _TokenField(
          label: l10n.mcpAccessToken,
          value: _tokenVisible ? server.token : server.maskedToken,
          visible: _tokenVisible,
          copied: widget.copiedToken,
          enabled: ready && server.token.isNotEmpty,
          onToggleVisibility: () => setState(() => _tokenVisible = !_tokenVisible),
          onCopy: widget.onCopyToken,
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              portField,
              const SizedBox(height: AppSpace.s10),
              tokenField,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 152, child: portField),
            const SizedBox(width: AppSpace.s10),
            Expanded(child: tokenField),
          ],
        );
      },
    );
  }
}

class _TokenField extends StatelessWidget {
  const _TokenField({
    required this.label,
    required this.value,
    required this.visible,
    required this.copied,
    required this.enabled,
    required this.onToggleVisibility,
    required this.onCopy,
  });

  final String label;
  final String value;
  final bool visible;
  final bool copied;
  final bool enabled;
  final VoidCallback onToggleVisibility;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w400,
            color: enabled ? colorScheme.onSurfaceVariant : colorScheme.outline,
          ),
        ),
        const SizedBox(height: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpace.s10, right: AppSpace.s4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      key: const Key('mcp-token-value'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.mono.copyWith(
                        color: enabled ? colorScheme.onSurface : colorScheme.outline,
                      ),
                    ),
                  ),
                  AppIconButton(
                    key: const Key('mcp-token-visibility'),
                    outlined: false,
                    size: AppSize.compact,
                    icon: visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    tooltip: visible ? l10n.mcpHideToken : l10n.mcpRevealToken,
                    onPressed: enabled ? onToggleVisibility : null,
                  ),
                  AppIconButton(
                    key: const Key('mcp-token-copy'),
                    outlined: false,
                    size: AppSize.compact,
                    icon: copied ? Icons.check_rounded : Icons.content_copy_rounded,
                    tooltip: l10n.mcpCopyToken,
                    onPressed: enabled ? onCopy : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
