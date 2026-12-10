@Tags(['screenshots'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/core/app_theme.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/image_processing/image_processing_workspace.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_button.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../support/real_async.dart';
import 'harness/shoot.dart';

void main() {
  final cases = [
    for (final size in kShotSizes)
      for (final brightness in Brightness.values) (size, brightness, const Locale('zh')),
    (kShotSizes.first, Brightness.light, const Locale('ja')),
    (
      kShotSizes.first,
      Brightness.dark,
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    ),
  ];
  for (final (size, brightness, locale) in cases) {
    testWidgets('processing ${size.label} ${brightness.name} $locale', (tester) async {
      final state = ImageProcessingState(_PaintedImages());
      addTearDown(state.dispose);
      await state.addSource('studio-warm.png');
      await state.addSource('studio-cool.png');
      state.selectSource(state.sources.first);
      state.selectMode(ImageProcessingMode.layers);
      state.setName(0, '陶土花盆');
      state.setName(1, '弧形台灯');
      state.setName(2, '绿色叶片');
      await state.run(1);
      state.selectResult(3);
      tester.view.physicalSize = size.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(dropUnfinishedImageLoads);
      final theme = buildAppTheme(
        accent: AppConstants.presetThemes.values.first,
        brightness: brightness,
        fontFamily: 'NotoSansSC',
      );
      await runAsyncRethrowing(tester, () async {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              backgroundColor: theme.colorScheme.surfaceContainer,
              body: ImageProcessingWorkspace(
                state: state,
                models: const [
                  ImageProcessingModel(
                    id: 1,
                    model: 'Nano Banana 3',
                    channel: 'AI Studio',
                    modes: {ImageProcessingMode.layers},
                  ),
                  ImageProcessingModel(
                    id: 2,
                    model: 'Nano Banana 3',
                    channel: 'Vertex',
                    modes: {ImageProcessingMode.layers},
                  ),
                ],
              ),
            ),
          ),
        );
        await _settleImages(tester);
      });
      final l10n = AppLocalizations.of(tester.element(find.byType(ImageProcessingWorkspace)))!;
      final suffix = locale == const Locale('zh') ? '' : '_${locale.toLanguageTag()}';
      final shot = 'nb3_processing_${size.label}_${brightness.name}$suffix';
      await expectLater(find.byType(Scaffold), matchesGoldenFile('$shot.png'));
      if (size == kShotSizes.first) {
        await tester.tap(find.widgetWithText(AppButton, l10n.ipJumpConfig));
        await tester.pumpAndSettle();
        await expectLater(find.byType(Scaffold), matchesGoldenFile('${shot}_config.png'));
      }
      if (size == kShotSizes.first || size == kShotSizes.last) {
        final item = find.widgetWithText(AppButton, l10n.ipRerun);
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(AppButton, l10n.ipGenerateCandidate));
        await runAsyncRethrowing(tester, () => _settleImages(tester));
        await tester.pumpAndSettle();
        await expectLater(find.byType(AppDialog), matchesGoldenFile('${shot}_review.png'));
      }
    });
  }
}

// The paint evidence must include decoded pixels, not just placeholders.
Future<void> _settleImages(WidgetTester tester) async {
  final until = DateTime.now().add(const Duration(seconds: 2));
  do {
    await tester.pump();
    if (imageCache.pendingImageCount == 0) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  } while (DateTime.now().isBefore(until));
}

class _PaintedImages extends ImageProcessingService {
  _PaintedImages() : super(request: (_, _, _, _) => throw StateError('Screenshot fixture only'));

  var _calls = 0;

  @override
  Future<ImageProcessingSource> loadSource(String path) async => ImageProcessingSource(
    path: path,
    name: path,
    width: 600,
    height: 450,
    png: _art(0, all: true, cool: path.contains('cool')),
  );

  @override
  Future<Uint8List> process({
    required ImageProcessingSource source,
    required ImageProcessingTarget target,
    required int modelId,
    required bool Function() cancelled,
    String correction = '',
  }) async => _art(target.slot, candidate: ++_calls > 4);
}

Uint8List _art(int layer, {bool all = false, bool cool = false, bool candidate = false}) {
  final im = img.Image(width: 600, height: 450, numChannels: 4);
  void rect(int x1, int y1, int x2, int y2, int r, int g, int b) =>
      img.fillRect(im, x1: x1, y1: y1, x2: x2, y2: y2, color: img.ColorRgba8(r, g, b, 255));
  void oval(int x, int y, int w, int h, int r, int g, int b) {
    for (var dy = -h; dy <= h; dy++) {
      for (var dx = -w; dx <= w; dx++) {
        if (dx * dx / (w * w) + dy * dy / (h * h) <= 1) {
          im.setPixelRgba(x + dx, y + dy, r, g, b, 255);
        }
      }
    }
  }

  if (layer == 0 || all) {
    rect(0, 0, 599, 449, cool ? 164 : 219, cool ? 184 : 193, 161);
    rect(0, 345, 599, 449, 154, 110, 80);
    oval(325, 395, 228, 19, 101, 68, 52);
  }
  if (layer == 1 || all) {
    rect(146, 306, 257, 393, 171, 86, 53);
    oval(202, 305, 62, 15, 202, 114, 70);
    oval(202, 390, 56, 12, 171, 86, 53);
  }
  if (layer == 2 || all) {
    rect(411, 163, 419, 384, 64, 60, 50);
    oval(415, 385, 51, 9, 64, 60, 50);
    oval(416, 171, 73, 20, 233, 190, 98);
    oval(416, 151, 59, 30, 193, 145, 55);
  }
  if (layer == 3 || all) {
    rect(197, 168, 207, 302, 66, 102, 64);
    oval(158, 153, 59, 29, 67, 120, 79);
    oval(239, 204, 62, 28, 47, 101, 64);
    oval(150, 242, 49, 23, 83, 140, 77);
    if (candidate) oval(220, 115, 39, 26, 84, 145, 85);
  }
  return img.encodePng(im);
}
