import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app_semantic_colors.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_state.dart';
import '../../../widgets/shell/app_destinations.dart';

/// `1d`, last frame: the browser needs a desktop file system, so a phone or
/// tablet OS gets why, where to go instead, and a way to the workbench.
class BrowserMobileRestriction extends StatelessWidget {
  const BrowserMobileRestriction({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = context.semantic;
    final bodyStyle = textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      height: AppType.proseHeight,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: AppSize.touch,
                      height: AppSize.touch,
                      decoration: BoxDecoration(
                        color: semantic.warningContainer,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Icon(Icons.phonelink_off, size: 24, color: semantic.warning),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s16),
                  Text(
                    l10n.featureLimitedOnMobile,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    l10n.fileBrowserDesktopOnlyDesc,
                    textAlign: TextAlign.center,
                    style: bodyStyle,
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    Platform.isIOS ? l10n.fileBrowseriOSHint : l10n.fileBrowserAndroidHint,
                    textAlign: TextAlign.center,
                    style: bodyStyle,
                  ),
                  const SizedBox(height: AppSpace.s22),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSize.touch),
                    ),
                    onPressed: () =>
                        context.read<AppState>().navigateToScreen(AppDestination.workbench.index),
                    child: Text(l10n.goToWorkbench),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
