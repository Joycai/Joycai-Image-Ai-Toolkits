import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/mcp_server_state.dart';
import '../../../widgets/ui/app_breathing_dot.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_switch.dart';

class McpServerToggle extends StatelessWidget {
  const McpServerToggle({
    super.key,
    required this.server,
    required this.dirty,
    required this.onChanged,
  });

  final McpServerState server;
  final bool dirty;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: AppSpace.s6,
                    runSpacing: AppSpace.s4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.enableMcpServer,
                        style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                      ),
                      if (dirty && server.supported) _UnsavedBadge(label: l10n.mcpUnsavedChanges),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    server.supported ? l10n.mcpLocalDescription : l10n.mcpDesktopOnly,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: AppType.proseHeight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s10),
            AppSwitch(
              key: const Key('mcp-enabled-switch'),
              value: server.enabled,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _UnsavedBadge extends StatelessWidget {
  const _UnsavedBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semantic;
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: semantic.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: 2),
        child: Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: semantic.onWarningContainer),
        ),
      ),
    );
  }
}

class McpStatusBar extends StatelessWidget {
  const McpStatusBar({
    super.key,
    required this.server,
    required this.endpoint,
    required this.isMobile,
    required this.copied,
    required this.onCopy,
  });

  final McpServerState server;
  final String endpoint;
  final bool isMobile;
  final bool copied;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = context.semantic;
    final l10n = AppLocalizations.of(context)!;

    final Color pillBg;
    final Color pillFg;
    final Color dotColor;
    final bool breathing;
    final String statusLabel;

    if (server.busy) {
      pillBg = colorScheme.accentTint;
      pillFg = colorScheme.onAccentTint;
      dotColor = colorScheme.primary;
      breathing = true;
      statusLabel = l10n.mcpChanging;
    } else if (server.running) {
      pillBg = semantic.successContainer;
      pillFg = semantic.onSuccessContainer;
      dotColor = semantic.success;
      breathing = true;
      statusLabel = l10n.mcpRunning;
    } else {
      pillBg = colorScheme.surfaceContainerHighest;
      pillFg = colorScheme.onSurfaceVariant;
      dotColor = colorScheme.outline;
      breathing = false;
      statusLabel = l10n.mcpStopped;
    }

    final pill = DecoratedBox(
      decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBreathingDot(color: dotColor, size: 7, breathing: breathing),
            const SizedBox(width: AppSpace.s6),
            Text(
              statusLabel,
              style: textTheme.labelSmall?.copyWith(color: pillFg, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );

    final endpointText = Tooltip(
      message: endpoint,
      child: Text(
        endpoint,
        key: const Key('mcp-endpoint-url'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodySmall?.mono.copyWith(
          color: server.running ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
        ),
      ),
    );

    final copyButton = AppButton(
      key: const Key('mcp-copy-endpoint'),
      variant: AppButtonVariant.secondary,
      size: AppButtonSize.compact,
      icon: copied ? Icons.check_rounded : Icons.content_copy_rounded,
      label: copied ? l10n.mcpCopied : l10n.mcpCopyEndpoint,
      onPressed: onCopy,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = isMobile || constraints.maxWidth < 460;
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: constraints.maxWidth,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpace.s6,
                      runSpacing: AppSpace.s6,
                      children: [pill, copyButton],
                    ),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  endpointText,
                ],
              );
            }
            return Row(
              children: [
                pill,
                const SizedBox(width: AppSpace.s10),
                Expanded(child: endpointText),
                const SizedBox(width: AppSpace.s10),
                copyButton,
              ],
            );
          },
        ),
      ),
    );
  }
}
