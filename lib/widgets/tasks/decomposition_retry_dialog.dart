import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../ui/app_button.dart';
import '../ui/app_dialog.dart';

Future<bool> confirmDecompositionResend(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        animationStyle: appDialogAnimation(context),
        builder: (context) => AppDialog(
          title: l10n.ipRetryRemaining,
          content: Text(l10n.ipResendCost),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            AppButton(
              label: l10n.ipConfirmResend,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ) ??
      false;
}
