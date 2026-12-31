import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/app_shortcuts.dart';
import 'package:joycai_image_ai_toolkits/core/app_theme.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/models/app_image.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/widgets/gallery/image_card_context_menu.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/gallery_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/glass/app_glass_menu.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_key_label.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../screenshots/harness/fixture_env.dart';
import '../../support/real_async.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureEnv env;
  late AppImage first;
  late AppImage second;
  late AppImage other;
  late AppImage video;
  setUpAll(() {
    env = installFixtureEnv(binding);
    AppImage create(String name) =>
        AppImage.fromFile(File(p.join(env.sourceDir.path, name))..createSync());
    first = create('first.png');
    second = create('second.png');
    other = create('other.png');
    video = create('video.mp4');
  });
  useRealAsyncAppState();
  tearDownAll(() => env.dispose());

  late AppState app;
  late GalleryState gallery;
  late AppLocalizations l10n;
  setUp(() {
    app = AppState();
    gallery = app.galleryState
      ..clearDroppedImages()
      ..clearImageSelection()
      ..setViewMode(GalleryViewMode.all);
  });

  Future<List<AppGlassMenuEntry>> open(WidgetTester tester, AppImage image) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: app),
          ChangeNotifierProvider.value(value: app.workbenchUIState),
        ],
        child: MaterialApp(
          theme: buildAppTheme(
            accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey]!,
            brightness: Brightness.light,
          ),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold));
    l10n = AppLocalizations.of(context)!;
    unawaited(showImageCardContextMenu(context, imageFile: image, position: const Offset(20, 20)));
    await tester.pumpAndSettle();
    expect(app.workbenchUIState.galleryMenuOpen, isTrue);
    return tester.widget<AppGlassMenu>(find.byType(AppGlassMenu)).entries;
  }

  Future<void> dismiss(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AppGlassMenu), findsNothing);
    expect(app.workbenchUIState.galleryMenuOpen, isFalse);
  }

  final deleteHint = AppKeyLabel.menuHint(AppShortcuts.byId(AppShortcutIds.delete))!;
  AppGlassMenuItem item(List<AppGlassMenuEntry> entries, String label) =>
      entries.whereType<AppGlassMenuItem>().singleWhere((entry) => entry.label == label);

  // workbench_shortcut_scope_test checks the actual single-file confirmation.
  // The badge must never advertise that action as a shortcut for a different target.
  testWidgets('only the sole selected card advertises Delete outside the workspace', (
    tester,
  ) async {
    gallery.toggleImageSelection(first);
    final selected = await open(tester, first);
    expect(item(selected, l10n.delete).trailing, deleteHint);
    expect(find.text(l10n.removeFromWorkspace), findsNothing);
    await dismiss(tester);

    gallery.toggleImageSelection(second);
    final outside = await open(tester, other);
    expect(item(outside, l10n.delete).trailing, isNull);
    expect(outside.whereType<AppGlassMenuGrid>(), hasLength(1));
    expect(item(outside, l10n.sendToSelection).isEnabled, isTrue);
    expect(item(outside, l10n.optResultFeedbackAction).isEnabled, isFalse);
    await tester.tap(find.text(l10n.sendToSelection));
    await tester.pumpAndSettle();
    expect(gallery.selectedImages, [first, second, other]);
    expect(app.workbenchUIState.galleryMenuOpen, isFalse);
  });

  testWidgets('multi-selection keeps quick actions and shares the selection count', (tester) async {
    gallery
      ..toggleImageSelection(first)
      ..toggleImageSelection(second);
    final entries = await open(tester, second);
    expect(entries.whereType<AppGlassMenuQuickBlock>(), hasLength(1));
    expect(entries.whereType<AppGlassMenuGrid>(), isEmpty);
    expect(find.text(l10n.optResultFeedbackAction), findsNothing);
    expect(find.text(l10n.wbImageProcessing), findsNothing);
    expect(item(entries, l10n.delete).trailing, isNull);
    await tester.tap(find.text(l10n.menuExportGroup));
    await tester.pumpAndSettle();
    expect(find.text(l10n.shareFiles(2)), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(app.workbenchUIState.galleryMenuOpen, isFalse);
    expect(gallery.selectedImages, [first, second]);
  });

  testWidgets('workspace removal drops selected references and preserves files', (tester) async {
    gallery
      ..addDroppedFiles([first, second, other])
      ..setViewMode(GalleryViewMode.temp)
      ..toggleImageSelection(first)
      ..toggleImageSelection(second);
    final entries = await open(tester, second);
    expect(item(entries, l10n.removeFromWorkspace).trailing, deleteHint);
    expect(item(entries, l10n.delete).trailing, isNull);
    await tester.tap(find.text(l10n.removeFromWorkspace));
    await tester.pumpAndSettle();
    expect(app.workbenchUIState.galleryMenuOpen, isFalse);
    expect(gallery.currentViewImages, [other]);
    expect(gallery.selectedImages, isEmpty);
    for (final image in [first, second, other]) {
      expect(File(image.path).existsSync(), isTrue);
    }
  });

  testWidgets('video keeps its own actions while image references are selected', (tester) async {
    gallery
      ..toggleImageSelection(first)
      ..toggleImageSelection(second);
    final entries = await open(tester, video);
    expect(entries.whereType<AppGlassMenuQuickBlock>(), isEmpty);
    expect(entries.whereType<AppGlassMenuGrid>(), isEmpty);
    expect(entries.whereType<AppGlassMenuItem>().map((entry) => entry.label), [
      l10n.openInPreview,
      l10n.menuEditVideo,
      l10n.menuExtendVideo,
      l10n.sendToVideoReferenceClips,
      l10n.menuFileGroup,
      l10n.menuExportGroup,
      l10n.delete,
    ]);
    expect(
      item(entries, l10n.openInPreview).trailing,
      AppKeyLabel.menuHint(AppShortcuts.byId(AppShortcutIds.preview)),
    );
    await dismiss(tester);
    expect(gallery.selectedImages, [first, second]);
  });
}
