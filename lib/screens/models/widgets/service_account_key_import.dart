import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/llm/vendors/google_service_account_key.dart';
import '../../../services/llm/vendors/vendors.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_snackbar.dart';

/// "Import service account JSON" for a Google Cloud channel's key field.
///
/// Picks the JSON key file downloaded from IAM and hands it back compacted to
/// one line, ready to be stored as the channel's API key; the app exchanges
/// it for an access token at request time.
class ServiceAccountKeyImport extends StatelessWidget {
  final String channelType;
  final void Function(GoogleServiceAccountKey key) onImported;

  const ServiceAccountKeyImport({super.key, required this.channelType, required this.onImported});

  /// Whether a channel of [channelType] can use a service-account key.
  static bool appliesTo(String channelType) =>
      Vendors.byId(channelType).auth == AuthScheme.googleCloud;

  /// The key field's helper when [apiKey] holds a valid service account, else null.
  static String? helperFor(AppLocalizations l10n, String apiKey) {
    final key = GoogleServiceAccountKey.tryParse(apiKey);
    if (key == null) return null;
    return l10n.serviceAccountLoaded(key.clientEmail, key.projectId.isEmpty ? '—' : key.projectId);
  }

  Future<void> _pick(BuildContext context, AppLocalizations l10n) async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (picked == null) return;
    GoogleServiceAccountKey? key;
    try {
      key = GoogleServiceAccountKey.tryParse(utf8.decode(await picked.readAsBytes()));
    } on FormatException {
      key = null;
    }
    if (!context.mounted) return;
    if (key == null) {
      AppSnackBar.error(context, l10n.serviceAccountInvalid);
      return;
    }
    onImported(key);
  }

  @override
  Widget build(BuildContext context) {
    if (!appliesTo(channelType)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppButton(
        label: l10n.serviceAccountImport,
        icon: Icons.upload_file,
        variant: AppButtonVariant.secondary,
        size: AppButtonSize.compact,
        onPressed: () => _pick(context, l10n),
      ),
    );
  }
}
