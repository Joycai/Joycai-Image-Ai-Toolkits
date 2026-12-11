import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/llm/vendors/google_service_account_key.dart';
import '../../../services/llm/vendors/vendors.dart';
import '../../../widgets/models/channel_form_sections/channel_badges.dart';
import '../../../widgets/models/channel_form_sections/channel_field.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';

/// Which credential a Google Cloud (Vertex) channel authenticates with.
enum VertexCredentialMode {
  /// A single API key (Express Mode or a standard GCP key).
  express,

  /// A service-account JSON exchanged for short-lived OAuth tokens.
  serviceAccount;

  /// What [apiKey] already says: a JSON document is a service account,
  /// anything else (including nothing yet) is an Express key.
  static VertexCredentialMode of(String apiKey) =>
      GoogleServiceAccountKey.looks(apiKey) ? serviceAccount : express;
}

/// The credential block of a Vertex channel: pick Express or service account,
/// then see the matching form. A service account shows what was imported with
/// every secret masked — the private key is never rendered at all.
///
/// The channel still stores one string in its API key column; this widget only
/// decides how that string is entered and previewed ([keyController] is the
/// channel's key controller).
class VertexCredentialPanel extends StatefulWidget {
  const VertexCredentialPanel({
    super.key,
    required this.keyController,
    required this.onChanged,
    this.onServiceAccountImported,
    this.location,
    this.onLocationChanged,
    this.onTest,
    this.testing = false,
    this.keyHelper,
  });

  final TextEditingController keyController;

  /// The credential changed — the caller drops probe results that no longer apply.
  final VoidCallback onChanged;

  /// A service account was imported or pasted — the caller may adopt its project.
  final void Function(GoogleServiceAccountKey key)? onServiceAccountImported;

  /// The Vertex region the channel's addresses name (`global` by default) and
  /// the callback for a new choice. Both null hides the selector.
  final String? location;
  final ValueChanged<String>? onLocationChanged;

  /// Runs the channel's connection test (sign, exchange, list models).
  final VoidCallback? onTest;
  final bool testing;

  /// Overrides the Express key's note (a multi-route channel says the key is shared).
  final String? keyHelper;

  /// Whether a channel of [channelType] authenticates this way.
  static bool appliesTo(String channelType) =>
      Vendors.byId(channelType).auth == AuthScheme.googleCloud;

  @override
  State<VertexCredentialPanel> createState() => _VertexCredentialPanelState();
}

class _VertexCredentialPanelState extends State<VertexCredentialPanel> {
  late VertexCredentialMode _mode = VertexCredentialMode.of(widget.keyController.text);

  /// The value the other mode held when the user switched away, so toggling
  /// back is not destructive.
  String _stashedExpress = '';
  String _stashedServiceAccount = '';

  final Set<String> _revealed = {};
  final TextEditingController _pasteCtrl = TextEditingController();
  bool _pasteOpen = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.keyController.addListener(_onKeyText);
  }

  @override
  void didUpdateWidget(VertexCredentialPanel old) {
    super.didUpdateWidget(old);
    if (old.keyController != widget.keyController) {
      old.keyController.removeListener(_onKeyText);
      widget.keyController.addListener(_onKeyText);
    }
  }

  @override
  void dispose() {
    widget.keyController.removeListener(_onKeyText);
    _pasteCtrl.dispose();
    super.dispose();
  }

  // The dialog can set the key from outside (a preset switch); follow it.
  void _onKeyText() {
    final text = widget.keyController.text;
    if (text.trim().isNotEmpty && VertexCredentialMode.of(text) != _mode) {
      setState(() => _mode = VertexCredentialMode.of(text));
    } else if (mounted) {
      setState(() {});
    }
  }

  GoogleServiceAccountKey? get _key => GoogleServiceAccountKey.tryParse(widget.keyController.text);

  void _select(VertexCredentialMode mode) {
    if (mode == _mode) return;
    final ctrl = widget.keyController;
    setState(() {
      if (_mode == VertexCredentialMode.express) {
        _stashedExpress = ctrl.text;
      } else {
        _stashedServiceAccount = ctrl.text;
      }
      _mode = mode;
      _error = null;
      _pasteOpen = false;
      ctrl.text = mode == VertexCredentialMode.express ? _stashedExpress : _stashedServiceAccount;
    });
    widget.onChanged();
  }

  void _adopt(String raw, AppLocalizations l10n) {
    GoogleServiceAccountKey? key;
    try {
      key = GoogleServiceAccountKey.tryParse(raw);
    } on FormatException {
      key = null;
    }
    if (key == null) {
      String? reason;
      try {
        final decoded = jsonDecode(raw.trim());
        if (decoded is Map && decoded['type'] != 'service_account') {
          reason = l10n.vertexSaWrongType;
        }
      } on FormatException {
        // not JSON at all
      }
      setState(() => _error = reason ?? l10n.serviceAccountInvalid);
      return;
    }
    setState(() {
      _error = null;
      _pasteOpen = false;
      _pasteCtrl.clear();
      _revealed.clear();
      widget.keyController.text = key!.compactJson;
    });
    widget.onServiceAccountImported?.call(key);
    widget.onChanged();
  }

  Future<void> _pick(AppLocalizations l10n) async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (picked == null || !mounted) return;
    String raw;
    try {
      raw = utf8.decode(await picked.readAsBytes());
    } on FormatException {
      setState(() => _error = l10n.serviceAccountInvalid);
      return;
    }
    if (mounted) _adopt(raw, l10n);
  }

  void _remove() {
    setState(() {
      widget.keyController.clear();
      _error = null;
      _revealed.clear();
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelSectionLabel(l10n.vertexAuthTitle),
        _buildModeCards(l10n),
        const SizedBox(height: AppSpace.s16),
        if (_mode == VertexCredentialMode.express)
          _buildExpress(l10n)
        else
          _buildServiceAccount(l10n),
      ],
    );
  }

  // --- Mode cards --------------------------------------------------------------

  Widget _buildModeCards(AppLocalizations l10n) {
    final express = _ModeCard(
      icon: Icons.vpn_key_outlined,
      title: l10n.vertexAuthExpress,
      description: l10n.vertexAuthExpressDesc,
      selected: _mode == VertexCredentialMode.express,
      onTap: () => _select(VertexCredentialMode.express),
      facts: [
        (l10n.vertexFactNoProject, ChannelBadgeTone.neutral),
        (l10n.vertexFactRegionByKey, ChannelBadgeTone.warning),
        (l10n.vertexFactNoInteractions, ChannelBadgeTone.neutral),
      ],
    );
    final account = _ModeCard(
      icon: Icons.admin_panel_settings_outlined,
      title: l10n.vertexAuthSa,
      description: l10n.vertexAuthSaDesc,
      selected: _mode == VertexCredentialMode.serviceAccount,
      onTap: () => _select(VertexCredentialMode.serviceAccount),
      facts: [
        (l10n.vertexFactProjectEndpoint, ChannelBadgeTone.info),
        (l10n.vertexFactGlobalRegional, ChannelBadgeTone.info),
        (l10n.vertexFactInteractions, ChannelBadgeTone.info),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              express,
              const SizedBox(height: AppSpace.s10),
              account,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: express),
              const SizedBox(width: AppSpace.s10),
              Expanded(child: account),
            ],
          ),
        );
      },
    );
  }

  // --- Express -----------------------------------------------------------------

  Widget _buildExpress(AppLocalizations l10n) {
    final key = widget.keyController.text.trim();
    final (String label, ChannelBadgeTone tone)? format = key.isEmpty
        ? null
        : key.startsWith('AQ.')
        ? (l10n.vertexKeyFormatExpress, ChannelBadgeTone.info)
        : key.startsWith('AIza')
        ? (l10n.vertexKeyFormatGcp, ChannelBadgeTone.info)
        : key.startsWith('{')
        ? (l10n.vertexKeyFormatJson, ChannelBadgeTone.warning)
        : (l10n.vertexKeyFormatOther, ChannelBadgeTone.warning);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelLabelledField(
          label: '${l10n.vertexExpressSection} · ${l10n.apiKey}',
          helper: widget.keyHelper ?? l10n.apiKeyStorageNotice,
          child: ChannelField(
            controller: widget.keyController,
            mono: true,
            obscurable: true,
            onChanged: (_) => widget.onChanged(),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Wrap(
          spacing: AppSpace.s6,
          runSpacing: AppSpace.s4,
          children: [
            if (format != null) ChannelBadge(format.$1, tone: format.$2),
            if (key.isNotEmpty) ...[
              ChannelBadge(l10n.vertexKeyChars(key.length)),
              if (!key.startsWith('{'))
                ChannelBadge(GoogleServiceAccountKey.maskMiddle(key, 4, 3), mono: true),
            ],
            ChannelBadge(l10n.vertexKeyHeader, mono: true),
          ],
        ),
        const SizedBox(height: AppSpace.s10),
        ChannelNoteStrip(l10n.vertexExpressRegionWarning, icon: Icons.warning_amber_rounded),
      ],
    );
  }

  // --- Service account -----------------------------------------------------------

  Widget _buildServiceAccount(AppLocalizations l10n) {
    final key = _key;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelFieldLabel(l10n.vertexSaSection),
        const SizedBox(height: AppSpace.s4),
        if (key == null) _buildDrop(l10n) else _buildPreview(l10n, key),
        if (key != null && widget.location != null && widget.onLocationChanged != null) ...[
          const SizedBox(height: AppSpace.s16),
          _buildRegion(l10n, key),
        ],
        if (_error != null) ...[const SizedBox(height: AppSpace.s10), _ErrorStrip(_error!)],
      ],
    );
  }

  Widget _buildRegion(AppLocalizations l10n, GoogleServiceAccountKey key) {
    final current = widget.location!;
    final locations = [...kVertexLocations, if (!kVertexLocations.contains(current)) current];
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChannelFieldLabel(l10n.vertexRegionLabel),
        const SizedBox(height: AppSpace.s4),
        AppDropdown<String>(
          value: current,
          size: AppFieldSize.regular,
          items: [
            for (final loc in locations)
              AppDropdownItem(
                value: loc,
                label: loc == 'global' ? l10n.vertexRegionGlobalDefault : loc,
              ),
          ],
          onChanged: (v) {
            if (v != null && v != current) widget.onLocationChanged!(v);
          },
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          key.projectId.isEmpty ? l10n.vertexRegionNoProject : l10n.vertexRegionHint,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildDrop(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.description_outlined, size: AppSize.iconLg, color: colorScheme.outline),
          const SizedBox(height: AppSpace.s6),
          Text(
            l10n.vertexSaDropTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.vertexSaDropNote,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w400,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpace.s10,
            runSpacing: AppSpace.s6,
            children: [
              AppButton(
                label: l10n.vertexSaPick,
                icon: Icons.upload_file,
                size: AppButtonSize.compact,
                onPressed: () => _pick(l10n),
              ),
              AppButton(
                label: l10n.vertexSaPaste,
                icon: Icons.content_paste,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                onPressed: () => setState(() => _pasteOpen = !_pasteOpen),
              ),
            ],
          ),
          if (_pasteOpen) ...[
            const SizedBox(height: AppSpace.s10),
            TextField(
              controller: _pasteCtrl,
              minLines: 5,
              maxLines: 8,
              style: (theme.textTheme.bodySmall ?? const TextStyle()).mono,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: colorScheme.surface,
                hintText: '{"type": "service_account", …}',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppButton(
                label: l10n.vertexSaParse,
                size: AppButtonSize.compact,
                onPressed: () => _adopt(_pasteCtrl.text, l10n),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPreview(AppLocalizations l10n, GoogleServiceAccountKey key) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.semantic;

    Widget masked(String id, String full, String hidden) {
      final shown = _revealed.contains(id);
      return Row(
        children: [
          Expanded(
            child: SelectableText(
              shown ? full : hidden,
              style: (theme.textTheme.bodySmall ?? const TextStyle()).mono.copyWith(
                color: shown ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          AppButton(
            label: shown ? l10n.vertexSaHide : l10n.vertexSaShow,
            variant: AppButtonVariant.text,
            size: AppButtonSize.compact,
            onPressed: () => setState(() => shown ? _revealed.remove(id) : _revealed.add(id)),
          ),
        ],
      );
    }

    Widget plain(String text, {Widget? trailing}) => Row(
      children: [
        Expanded(
          child: SelectableText(text, style: (theme.textTheme.bodySmall ?? const TextStyle()).mono),
        ),
        ?trailing,
      ],
    );

    Widget kv(String k, Widget v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              k,
              style: theme.textTheme.labelMedium?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(child: v),
        ],
      ),
    );

    Widget check(IconData icon, Color ink, String title, [String? sub]) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSize.iconMd, color: ink),
          const SizedBox(width: AppSpace.s6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodySmall),
                if (sub != null)
                  Text(
                    sub,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    Widget ok(String t, [String? s]) => check(Icons.check_circle, semantic.success, t, s);
    Widget warn(String t, [String? s]) => check(Icons.error_outline, semantic.warning, t, s);
    Widget bad(String t, [String? s]) => check(Icons.cancel, colorScheme.error, t, s);

    final hairline = Divider(height: 1, color: colorScheme.outlineVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s10 + 4,
                  vertical: AppSpace.s6,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      size: AppSize.iconMd,
                      color: colorScheme.accentText,
                    ),
                    const SizedBox(width: AppSpace.s6),
                    Flexible(
                      child: Text(
                        l10n.vertexSaImported,
                        style: theme.textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s6),
                    const ChannelBadge('service_account', tone: ChannelBadgeTone.info, mono: true),
                    const Spacer(),
                    AppButton(
                      label: l10n.vertexSaReimport,
                      variant: AppButtonVariant.text,
                      size: AppButtonSize.compact,
                      onPressed: () => _pick(l10n),
                    ),
                    AppButton(
                      label: l10n.vertexSaRemove,
                      variant: AppButtonVariant.destructiveText,
                      size: AppButtonSize.compact,
                      onPressed: _remove,
                    ),
                  ],
                ),
              ),
              hairline,
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s10 + 4,
                  vertical: AppSpace.s6,
                ),
                child: Column(
                  children: [
                    kv(l10n.vertexSaType, plain('service_account')),
                    kv(
                      l10n.vertexSaProject,
                      key.projectId.isEmpty
                          ? plain('—')
                          : masked('project', key.projectId, key.maskedProjectId),
                    ),
                    kv(l10n.vertexSaEmail, masked('email', key.clientEmail, key.maskedEmail)),
                    kv(
                      l10n.vertexSaKeyId,
                      masked('keyId', key.privateKeyId, key.maskedPrivateKeyId),
                    ),
                    kv(
                      l10n.vertexSaPrivateKey,
                      Row(
                        children: [
                          Text(
                            '••••••••••••••••',
                            style: (theme.textTheme.bodySmall ?? const TextStyle()).mono.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: AppSpace.s6),
                          Flexible(
                            child: ChannelBadge(
                              l10n.vertexSaPrivateKeySummary(key.privateKeyBytes),
                            ),
                          ),
                        ],
                      ),
                    ),
                    kv(l10n.vertexSaTokenUri, plain(key.tokenUri)),
                    kv(l10n.vertexSaUniverse, plain(key.universeDomain)),
                    kv(l10n.vertexSaScope, plain('https://www.googleapis.com/auth/cloud-platform')),
                  ],
                ),
              ),
              hairline,
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s10 + 4,
                  vertical: AppSpace.s6 + 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ok(
                      l10n.vertexSaCheckFields,
                      'project_id · client_email · private_key_id · private_key',
                    ),
                    if (key.privateKeyPemValid)
                      ok(l10n.vertexSaCheckPem)
                    else
                      bad(l10n.vertexSaCheckPemBad),
                    if (key.emailIsIamServiceAccount)
                      ok(l10n.vertexSaCheckEmail)
                    else
                      warn(l10n.vertexSaCheckEmailWarn),
                    if (key.tokenUriIsGoogle)
                      ok(l10n.vertexSaCheckTokenUri)
                    else
                      warn(l10n.vertexSaCheckTokenUriWarn),
                    check(
                      Icons.radio_button_unchecked,
                      colorScheme.outline,
                      l10n.vertexSaCheckExchange,
                      l10n.vertexSaCheckExchangeHint,
                    ),
                  ],
                ),
              ),
              if (widget.onTest != null) ...[
                hairline,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s10 + 4,
                    vertical: AppSpace.s6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.vertexSaNotVerified,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w400,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      AppButton(
                        label: l10n.vertexSaTest,
                        icon: Icons.network_check,
                        variant: AppButtonVariant.secondary,
                        accentLabel: true,
                        size: AppButtonSize.compact,
                        loading: widget.testing,
                        onPressed: widget.onTest,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, size: AppSize.iconSm, color: colorScheme.outline),
            const SizedBox(width: AppSpace.s4),
            Expanded(
              child: Text(
                l10n.vertexSaPrivacy,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A selectable credential-type card: title, one line of what it is, and the
/// facts that differ between the two.
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    required this.facts,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;
  final List<(String, ChannelBadgeTone)> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: selected ? colorScheme.accentTint : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(AppSpace.s10 + 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: selected ? colorScheme.primary : colorScheme.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: AppSize.iconLg,
                      color: selected ? colorScheme.accentText : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpace.s6),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      size: AppSize.iconMd,
                      color: selected ? colorScheme.primary : colorScheme.outline,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpace.s6),
                Wrap(
                  spacing: AppSpace.s4,
                  runSpacing: AppSpace.s4,
                  children: [
                    for (final f in facts) ChannelBadge(f.$1, tone: f.$2, onTint: selected),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorStrip extends StatelessWidget {
  const _ErrorStrip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s6 + 2),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cancel, size: AppSize.iconMd, color: colorScheme.onErrorContainer),
          const SizedBox(width: AppSpace.s6 + 2),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
