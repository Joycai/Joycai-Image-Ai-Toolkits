import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/mcp_server_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_snackbar.dart';

import 'mcp_connection_fields.dart';
import 'mcp_folder_editor.dart';
import 'mcp_server_status.dart';
import 'settings_layout.dart';

enum _Copied { endpoint, token, config }

/// MCP server settings card with live status dashboard, token reveal/copy,
/// dual-view allowed folder list/text editor, and guarded action footer.
class McpSettingsBlock extends StatefulWidget {
  const McpSettingsBlock({
    super.key,
    required this.server,
    this.isMobile = false,
    this.onPickFolder,
  });

  final McpServerState server;
  final bool isMobile;
  final Future<String?> Function()? onPickFolder;

  @override
  State<McpSettingsBlock> createState() => _McpSettingsBlockState();
}

class _McpSettingsBlockState extends State<McpSettingsBlock> {
  final TextEditingController _port = TextEditingController();
  final TextEditingController _folders = TextEditingController();

  late String _lastSyncedPort;
  late String _lastSyncedFolders;

  _Copied? _copied;

  @override
  void initState() {
    super.initState();
    _syncFromServer(force: true);
    widget.server.addListener(_onServerChanged);
  }

  @override
  void didUpdateWidget(McpSettingsBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.server != widget.server) {
      oldWidget.server.removeListener(_onServerChanged);
      _syncFromServer(force: true);
      widget.server.addListener(_onServerChanged);
    }
  }

  @override
  void dispose() {
    widget.server.removeListener(_onServerChanged);
    _port.dispose();
    _folders.dispose();
    super.dispose();
  }

  void _syncFromServer({bool force = false}) {
    final serverPort = '${widget.server.port}';
    final serverFolders = widget.server.roots.join('\n');
    if (force) {
      _lastSyncedPort = serverPort;
      _lastSyncedFolders = serverFolders;
      _port.text = serverPort;
      _folders.text = serverFolders;
      return;
    }
    if (_port.text == _lastSyncedPort && serverPort != _lastSyncedPort) {
      _port.text = serverPort;
      _lastSyncedPort = serverPort;
    }
    if (_folders.text == _lastSyncedFolders && serverFolders != _lastSyncedFolders) {
      _folders.text = serverFolders;
      _lastSyncedFolders = serverFolders;
    }
  }

  void _onServerChanged() {
    if (!mounted) return;
    _syncFromServer();
    setState(() {});
  }

  bool get _isDirty =>
      _port.text.trim() != '${widget.server.port}' ||
      mcpFolderLines(_folders.text).join('\n') != widget.server.roots.join('\n');

  String get _previewEndpoint {
    final parsed = int.tryParse(_port.text.trim());
    if (parsed != null && parsed >= 1024 && parsed <= 65535) {
      return 'http://127.0.0.1:$parsed/mcp';
    }
    return widget.server.endpoint;
  }

  Future<void> _copy(_Copied target, String value, [String? message]) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    setState(() => _copied = target);
    if (message != null) AppSnackBar.success(context, message);
  }

  Future<void> _apply() async {
    setState(() => _copied = null);
    await widget.server.configure(
      enable: widget.server.enabled,
      portText: _port.text,
      folders: _folders.text,
    );
    if (!mounted) return;
    if (widget.server.errorCode == null) {
      _syncFromServer(force: true);
      setState(() {});
    }
  }

  Future<void> _confirmRotateToken(AppLocalizations l10n) async {
    final theme = Theme.of(context);
    final confirmed = await AppDialog.show<bool>(
      context,
      title: l10n.mcpRotateTokenConfirmTitle,
      icon: Icons.refresh_rounded,
      iconColor: theme.colorScheme.error,
      maxWidth: 440,
      content: Text(
        l10n.mcpRotateTokenConfirmBody,
        style: theme.textTheme.bodyMedium?.copyWith(height: AppType.proseHeight),
      ),
      actions: [
        AppButton(
          variant: AppButtonVariant.text,
          autofocus: true,
          label: l10n.cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AppButton(
          key: const Key('mcp-confirm-rotate-token'),
          variant: AppButtonVariant.destructive,
          label: l10n.mcpRotateToken,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    if (_copied != _Copied.endpoint) setState(() => _copied = null);
    await widget.server.rotateToken();
    if (!mounted) return;
    if (widget.server.errorCode == null) {
      AppSnackBar.success(context, l10n.mcpTokenRotated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = widget.server;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final ready = server.supported && server.loaded && !server.busy;
    final error = switch (server.errorCode) {
      'port' => l10n.mcpInvalidPort,
      'folder' => l10n.mcpInvalidFolder,
      'bind' => l10n.mcpPortBusy,
      null => null,
      _ => l10n.mcpSettingsError,
    };

    return SettingsBlock(
      caption: l10n.mcpServerSettings,
      child: Material(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            McpServerToggle(
              server: server,
              dirty: _isDirty,
              onChanged: ready
                  ? (value) => value
                        ? server.configure(
                            enable: value,
                            portText: _port.text,
                            folders: _folders.text,
                          )
                        : server.disable()
                  : null,
            ),
            if (server.supported) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(AppSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    McpStatusBar(
                      server: server,
                      endpoint: _previewEndpoint,
                      isMobile: widget.isMobile,
                      copied: _copied == _Copied.endpoint,
                      onCopy: ready
                          ? () => _copy(_Copied.endpoint, _previewEndpoint, l10n.mcpEndpointCopied)
                          : null,
                    ),
                    const SizedBox(height: AppSpace.s16),
                    McpConnectionFields(
                      server: server,
                      port: _port,
                      isMobile: widget.isMobile,
                      ready: ready,
                      copiedToken: _copied == _Copied.token,
                      onCopyToken: () => _copy(_Copied.token, server.token, l10n.mcpTokenCopied),
                      onPortChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: AppSpace.s16),
                    McpFolderEditor(
                      controller: _folders,
                      enabled: ready,
                      onPickFolder: widget.onPickFolder,
                      onChanged: () => setState(() {}),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: AppSpace.s10),
                      _McpNotice.error(error),
                    ],
                    const SizedBox(height: AppSpace.s16),
                    _McpNotice.credentials(l10n.mcpCredentialNote),
                  ],
                ),
              ),
              const Divider(height: 1),
              _buildActions(context, ready),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, bool ready) {
    final server = widget.server;
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: colorScheme.surface),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final applyBtn = AppButton(
              label: l10n.mcpApply,
              size: AppButtonSize.compact,
              loading: server.busy,
              onPressed: ready ? _apply : null,
            );
            final copyBtn = AppButton(
              label: _copied == _Copied.config ? l10n.mcpCopied : l10n.mcpCopyConfiguration,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.compact,
              onPressed: ready ? () => _copy(_Copied.config, server.clientConfiguration) : null,
            );
            final rotateBtn = AppButton(
              key: const Key('mcp-rotate-token'),
              label: l10n.mcpRotateToken,
              variant: AppButtonVariant.destructiveText,
              size: AppButtonSize.compact,
              icon: Icons.refresh_rounded,
              onPressed: ready ? () => _confirmRotateToken(l10n) : null,
            );

            return SizedBox(
              width: constraints.maxWidth,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpace.s10,
                runSpacing: AppSpace.s6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: AppSpace.s10,
                    runSpacing: AppSpace.s6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [applyBtn, copyBtn],
                  ),
                  rotateBtn,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _McpNotice extends StatelessWidget {
  const _McpNotice.error(this.message) : isError = true, super(key: const Key('mcp-error-banner'));
  const _McpNotice.credentials(this.message) : isError = false;

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = context.semantic;
    final foreground = isError ? colors.onErrorContainer : semantic.onWarningContainer;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isError ? colors.errorContainer : semantic.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: isError ? Border.all(color: colors.error) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.shield_outlined,
              size: AppSize.iconMd,
              color: foreground,
            ),
            const SizedBox(width: AppSpace.s6),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: foreground,
                  height: AppType.proseHeight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
