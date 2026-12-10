// Screenshots of the workbench: the screen matrix, the image panel with a
// selection live, a card's context menu, and both model cards open. The other tabs are in
// app_screens_workbench_tabs_test.dart. See docs/ui-screenshot-harness.md.
//
//   flutter test test/screenshots
//   flutter test test/screenshots/app_screens_workbench_test.dart

@Tags(<String>['screenshots'])
library;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/models/image_output_config.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/widgets/config/generation_settings_dialog.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/widgets/gallery/image_card.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/widgets/size_picker/size_field.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/workbench_layout.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/glass/app_glass_menu.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_dropdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'harness/fixture_env.dart';
import 'harness/fixture_seed.dart';
import 'harness/shoot.dart';
import 'harness/suite.dart';

void seedOutputForModel(String modelId) {
  final app = AppState();
  app.lastSelectedModelId = modelId;
  final model = app.imageModels
      .where((m) => m.modelId == modelId || m.id.toString() == modelId)
      .firstOrNull;
  if (model != null) {
    app.setImageOutputConfigsForTest([
      ImageOutputConfig(
        id: 'shot_$modelId',
        modelDbId: model.id,
        modelIdFallback: model.modelId,
        params: app.defaultOutputParamsForModel(model),
      ),
    ]);
  }
}

void main() {
  late FixtureEnv env;
  setUpScreenSuite((FixtureEnv e) => env = e);

  shootMatrix(() => env, const <AppScreen>[AppScreen.workbench]);

  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('generation settings ${size.label} ${brightness.name}', (tester) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.workbench,
          size: size,
          brightness: brightness,
          suffix: 'generationSettings',
          after: (tester) async {
            unawaited(showGenerationSettingsDialog(tester.element(find.byType(ImageCard).first)));
            await settle(tester);
          },
        );
      });
    }
  }

  for (final locale in [
    const Locale('en'),
    const Locale('ja'),
    const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ]) {
    testWidgets('generation settings enabled ${locale.toLanguageTag()}', (tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workbench,
        size: kShotSizes.first,
        locale: locale,
        suffix: 'generationSettings_${locale.toLanguageTag()}',
        accent: AppConstants.presetThemes['Orange'],
        before: (_) async => AppState().setSaveGenerationText(false),
        after: (tester) async {
          unawaited(showGenerationSettingsDialog(tester.element(find.byType(ImageCard).first)));
          await settle(tester);
          final toggle = find.descendant(
            of: find.byKey(const ValueKey('save_generation_text_row')),
            matching: find.byType(Switch),
          );
          await actInRealAsync(tester, () async {
            await tester.tap(toggle);
          });
        },
      );
    });
  }

  // The image workbench with a selection live (spec A1 16a). Tab 0's own
  // matrix shot only ever catches the empty state, and the right column is a
  // different panel with images picked: the strip of thumbnails, the model
  // section and the action bar's count all appear only then.
  for (final Brightness brightness in Brightness.values) {
    testWidgets('workbench · selection @ desktop ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workbench,
        size: kShotSizes.last,
        brightness: brightness,
        suffix: 'selection',
        // `16a` draws the console collapsed. Left expanded it eats half the
        // window, and the config panel — the whole point of this shot — is
        // then photographed at a height it never has in the design.
        before: (_) async {
          // Tab 0 explicitly: the workbench tab is app state, so whichever
          // tab the previous test in this file left selected is the one this
          // would otherwise photograph — the dark pass was shooting the video
          // panel under the name of the image one.
          AppState().setWorkbenchTab(0);
          AppState().isConsoleExpanded = false;
        },
        // Seeded on the *settled* tree, not before mount: the selection lives
        // on GalleryState's view list, and which images that holds depends on
        // the folder scan having finished. Cleared first because
        // [seedImageSelection] toggles — the second brightness would otherwise
        // deselect what the first picked and shoot "已选择 0 项".
        after: (WidgetTester tester) async {
          AppState().clearImageSelection();
          seedImageSelection(AppState());
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
        },
      );
    });
  }

  // A card's context menu (`A1 · 2a`): the quick block, the 「设为」 grid, the
  // two submenu rows and the destructive tail — with 「文件 ▸」 opened, so the
  // submenu's placement beside the panel, level with its row, is on film.
  Finder menuItem(String label) =>
      find.descendant(of: find.byType(AppGlassMenu), matching: find.text(label));

  for (final Brightness brightness in Brightness.values) {
    testWidgets('workbench · contextMenu @ desktop ${brightness.name}', (
      WidgetTester tester,
    ) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workbench,
        size: kShotSizes.last,
        brightness: brightness,
        suffix: 'contextMenu',
        before: (_) async {
          AppState().setWorkbenchTab(0);
          AppState().isConsoleExpanded = false;
          AppState().clearImageSelection();
        },
        after: (WidgetTester tester) async {
          await tester.tap(find.byType(ImageCard).first, buttons: kSecondaryButton);
          await settle(tester);
          await tester.tap(menuItem('文件'));
          await settle(tester);
        },
      );
    });
  }

  // The same panel with the model card open — `16a` draws it that way, and
  // the two pickers plus the parameter rows under them are the only place in
  // the app the channel/model pair is drawn side by side, so a collapsed card
  // photographs none of what that frame settles. Same for `A6`'s video card.
  for (final _ModelCardShot card in const <_ModelCardShot>[
    _ModelCardShot(tab: 0, suffix: 'modelCard'),
    _ModelCardShot(tab: 5, suffix: 'videoModelCard'),
  ]) {
    for (final Brightness brightness in Brightness.values) {
      testWidgets('workbench · ${card.suffix} @ desktop ${brightness.name}', (
        WidgetTester tester,
      ) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.workbench,
          size: kShotSizes.last,
          brightness: brightness,
          suffix: card.suffix,
          before: (_) async {
            AppState().setWorkbenchTab(card.tab);
            AppState().isConsoleExpanded = false;
          },
          after: (WidgetTester tester) async {
            if (card.tab == 0) {
              AppState().clearImageSelection();
              seedImageSelection(AppState());
              for (int p = 0; p < 5; p++) {
                await tester.pump(const Duration(milliseconds: 120));
              }
              await tester.tap(find.byIcon(Icons.tune_outlined).first);
            } else {
              await tester.tap(find.text('模型选择').last);
            }
            for (int p = 0; p < 5; p++) {
              await tester.pump(const Duration(milliseconds: 120));
            }
          },
        );
      });
    }
  }
  for (final (modelId, suffix) in [
    ('gpt-image-2.5-flare', 'gptImageOutput'),
    ('gpt-image-2.6-flare', 'gptImage26'),
    ('gemini-nano-banana-2.1', 'nanoBanana21'),
    ('gemini-3.1-flash-image', 'nanoBanana2'),
    ('gemini-3-pro-image', 'nanoBananaPro'),
  ]) {
    for (final size in kShotSizes) {
      for (final brightness in Brightness.values) {
        testWidgets('$modelId ${size.label} ${brightness.name}', (tester) async {
          await shoot(
            tester,
            env: env,
            screen: AppScreen.workbench,
            size: size,
            brightness: brightness,
            suffix: suffix,
            before: (_) async {
              AppState().setWorkbenchTab(0);
              AppState().clearImageSelection();
              AppState().isConsoleExpanded = false;
              seedOutputForModel(modelId);
            },
            after: (tester) async {
              final layout = tester
                  .element(find.byType(ImageCard).first)
                  .read<WorkbenchLayoutState>();
              if (layout.rightPanelDetached) {
                await actInRealAsync(tester, () async {
                  layout.openRightPanel();
                });
              }
              await settle(tester);
              await tester.ensureVisible(find.byIcon(Icons.tune_outlined).first);
              await settle(tester);
              await tester.tap(find.byIcon(Icons.tune_outlined).first);
              await settle(tester);
              if (modelId.startsWith('gpt-image-')) {
                await actInRealAsync(tester, () async {
                  for (final (key, value) in [
                    ('background', 'transparent'),
                    ('outputFormat', 'webp'),
                  ]) {
                    final dropdown = tester.widget<AppDropdown<String>>(
                      find.descendant(
                        of: find.byKey(ValueKey(key)),
                        matching: find.byType(AppDropdown<String>),
                      ),
                    );
                    dropdown.onChanged!(value);
                  }
                });
                await settle(tester);
              }
              await tester.ensureVisible(
                find
                    .text(
                      modelId == 'gpt-image-2.6-flare'
                          ? '构图复杂度'
                          : modelId.startsWith('gpt-image-')
                          ? '输出压缩（0–100）'
                          : modelId == 'gemini-3-pro-image'
                          ? '尺寸'
                          : '图像思考强度',
                    )
                    .last,
              );
              await settle(tester);
            },
          );
        });
      }
    }
  }

  // P3 first slice: NB3's upscale task in the real config panel. The prompt
  // card gives way to the selection card; without a source the CTA is
  // disabled and says what is missing, with one it enables. The dialog shot
  // shows the converged parameter form and the locked-ratio caption.
  for (final (String suffix, bool ready, bool dialog, List<String> sizes)
      in const <(String, bool, bool, List<String>)>[
        ('nb3UpscaleEmpty', false, false, ['mobile', 'tablet', 'ipad', 'desktop']),
        ('nb3UpscaleReady', true, false, ['mobile', 'desktop']),
        ('nb3UpscaleDialog', false, true, ['desktop']),
      ]) {
    for (final sizeLabel in sizes) {
      for (final brightness
          in dialog
              ? Brightness.values
              : (sizeLabel == 'desktop' ? Brightness.values : [Brightness.light])) {
        testWidgets('NB3 upscale $suffix $sizeLabel ${brightness.name}', (tester) async {
          await shoot(
            tester,
            env: env,
            screen: AppScreen.workbench,
            size: kShotSizes.firstWhere((s) => s.label == sizeLabel),
            brightness: brightness,
            suffix: suffix,
            before: (_) async {
              AppState().setWorkbenchTab(0);
              AppState().clearImageSelection();
              AppState().isConsoleExpanded = false;
              seedOutputForModel('gemini-nano-banana-3');
              final app = AppState();
              final config = app.imageOutputConfigs.single;
              app.setImageOutputConfigsForTest([
                config.copyWith(params: {...config.params, 'imageTask': 'upscale'}),
              ]);
              if (ready) seedImageSelection(app, count: 1);
            },
            after: (tester) async {
              final layout = tester
                  .element(find.byType(ImageCard).first)
                  .read<WorkbenchLayoutState>();
              if (layout.rightPanelDetached) {
                await actInRealAsync(tester, () async {
                  layout.openRightPanel();
                });
              }
              await settle(tester);
              if (dialog) {
                await tester.ensureVisible(find.byIcon(Icons.tune_outlined).first);
                await settle(tester);
                await tester.tap(find.byIcon(Icons.tune_outlined).first);
                await settle(tester);
                await tester.ensureVisible(find.text('放大').last);
                await settle(tester);
              }
            },
          );
        });
      }
    }
  }

  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('Qwen edit size ${size.label} ${brightness.name}', (tester) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.workbench,
          size: size,
          brightness: brightness,
          suffix: 'qwenEditSize',
          before: (_) async {
            AppState().setWorkbenchTab(0);
            AppState().isConsoleExpanded = false;
            seedOutputForModel('qwen-image-2.1-pro');
          },
          after: (tester) async {
            AppState().clearImageSelection();
            seedImageSelection(AppState());
            final layout = tester
                .element(find.byType(ImageCard).first)
                .read<WorkbenchLayoutState>();
            if (layout.rightPanelDetached) {
              await actInRealAsync(tester, () async => layout.openRightPanel());
            }
            await settle(tester);
            await tester.ensureVisible(find.byIcon(Icons.tune_outlined).first);
            await settle(tester);
            await tester.ensureVisible(find.byIcon(Icons.tune_outlined).first);
            await settle(tester);
            await tester.tap(find.byIcon(Icons.tune_outlined).first);
            await settle(tester);
            await tester.ensureVisible(find.byType(SizeField));
            await tester.tap(find.byType(SizeField));
            await settle(tester);
          },
        );
      });
    }
  }

  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('Wan reference size ${size.label} ${brightness.name}', (tester) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.workbench,
          size: size,
          brightness: brightness,
          suffix: 'wanReferenceSize',
          before: (_) async {
            AppState().setWorkbenchTab(0);
            AppState().isConsoleExpanded = false;
            seedOutputForModel('wan2.7-image');
          },
          after: (tester) async {
            AppState().clearImageSelection();
            seedImageSelection(AppState());
            final layout = tester
                .element(find.byType(ImageCard).first)
                .read<WorkbenchLayoutState>();
            if (layout.rightPanelDetached) {
              await actInRealAsync(tester, () async => layout.openRightPanel());
            }
            await settle(tester);
            await tester.ensureVisible(find.byIcon(Icons.tune_outlined).first);
            await settle(tester);
            await tester.ensureVisible(find.byIcon(Icons.tune_outlined).first);
            await settle(tester);
            await tester.tap(find.byIcon(Icons.tune_outlined).first);
            await settle(tester);
            await tester.ensureVisible(find.byType(SizeField));
            await tester.tap(find.byType(SizeField));
            await settle(tester);
            await Scrollable.ensureVisible(
              tester.element(find.text('跟随参考图').last),
              alignment: 0.35,
            );
            await actInRealAsync(tester, () async {
              await tester.tap(find.text('跟随参考图').last);
              await settle(tester);
            });
          },
        );
      });
    }
  }

  // D1e 3c: the model card on Seedream — each generation grows only the
  // controls its table declares.
  for (final (String modelId, String suffix, Brightness brightness)
      in const <(String, String, Brightness)>[
        ('doubao-seedream-5-0-pro-260628', 'seedreamPro', Brightness.light),
        ('doubao-seedream-5-0-pro-260628', 'seedreamPro', Brightness.dark),
        ('doubao-seedream-5.0-lite', 'seedreamLite', Brightness.light),
      ]) {
    testWidgets('workbench · $suffix @ desktop ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workbench,
        // Taller than the desktop shot: six controls outgrow a 900 px
        // window's card, and the card scrolls rather than showing them.
        size: const ShotSize('desktop', Size(1440, 1300)),
        brightness: brightness,
        suffix: suffix,
        before: (_) async {
          AppState().setWorkbenchTab(0);
          AppState().isConsoleExpanded = false;
          seedOutputForModel(modelId);
        },
        after: (WidgetTester tester) async {
          AppState().clearImageSelection();
          seedImageSelection(AppState());
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
          await tester.tap(find.byIcon(Icons.tune_outlined).first);
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
        },
      );
    });
  }

  // A1f 4a–4c: grok-imagine-image-2.0's ratio · quality · three-tier size on
  // the model card — ratio beside quality, the size track on its own row —
  // and the first generation's two controls beside it. English is the shot
  // that matters for fit: "Medium" is the widest label a half-cell holds.
  for (final (String modelId, String suffix, Brightness brightness, Locale locale)
      in const <(String, String, Brightness, Locale)>[
        ('grok-imagine-image-2.0', 'xaiImage2', Brightness.light, Locale('zh')),
        ('grok-imagine-image-2.0', 'xaiImage2', Brightness.dark, Locale('zh')),
        ('grok-imagine-image-2.0', 'xaiImage2En', Brightness.light, Locale('en')),
        ('grok-imagine-image', 'xaiImage1', Brightness.light, Locale('zh')),
      ]) {
    testWidgets('workbench · $suffix @ desktop ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workbench,
        size: const ShotSize('desktop', Size(1440, 1100)),
        brightness: brightness,
        locale: locale,
        suffix: suffix,
        before: (_) async {
          AppState().setWorkbenchTab(0);
          AppState().isConsoleExpanded = false;
          seedOutputForModel(modelId);
        },
        after: (WidgetTester tester) async {
          AppState().clearImageSelection();
          seedImageSelection(AppState());
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
          await tester.tap(find.byIcon(Icons.tune_outlined).first);
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
        },
      );
    });
  }

  // A1c 30b: the size popover in the real right panel — anchored on the
  // field's right edge and spilling left over the gallery, on wan2.7-image.
  for (final (ShotSize size, Brightness brightness) in <(ShotSize, Brightness)>[
    (const ShotSize('desktop', Size(1440, 1100)), Brightness.light),
    (const ShotSize('desktop', Size(1440, 1100)), Brightness.dark),
    (const ShotSize('ipad', Size(1024, 900)), Brightness.light),
  ]) {
    testWidgets('workbench · sizePicker @ ${size.label} ${brightness.name}', (
      WidgetTester tester,
    ) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workbench,
        size: size,
        brightness: brightness,
        suffix: 'sizePicker',
        before: (_) async {
          AppState().setWorkbenchTab(0);
          AppState().isConsoleExpanded = false;
          seedOutputForModel('wan2.7-image');
        },
        after: (WidgetTester tester) async {
          AppState().clearImageSelection();
          seedImageSelection(AppState());
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
          await tester.tap(find.byIcon(Icons.tune_outlined).first);
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
          await tester.tap(find.byType(SizeField));
          for (int p = 0; p < 5; p++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
        },
      );
    });
  }

  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('workbench · multiOutputs @ ${size.label} ${brightness.name}', (tester) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.workbench,
          size: size,
          brightness: brightness,
          suffix: 'multiOutputs',
          before: (_) async {
            final app = AppState();
            app.setWorkbenchTab(0);
            app.isConsoleExpanded = false;
            final gpt = app.imageModels.firstWhere((m) => m.modelId == 'gpt-image-2.6-flare');
            final gemini = app.imageModels.firstWhere((m) => m.modelId == 'gemini-nano-banana-2.1');
            final seedream = app.imageModels.firstWhere(
              (m) => m.modelId == 'doubao-seedream-5-0-pro-260628',
            );
            app.setImageOutputConfigsForTest([
              ImageOutputConfig(
                id: 'multi_1',
                modelDbId: gpt.id,
                modelIdFallback: gpt.modelId,
                alias: '高清透明',
                params: const {'size': '1024x1536', 'quality': 'high', 'background': 'transparent'},
              ),
              ImageOutputConfig(
                id: 'multi_2',
                modelDbId: gemini.id,
                modelIdFallback: gemini.modelId,
                alias: '快速对比',
                params: const {'aspectRatio': '3:4'},
              ),
              ImageOutputConfig(
                id: 'multi_3',
                modelDbId: seedream.id,
                modelIdFallback: seedream.modelId,
                enabled: false,
                alias: '备选方案',
              ),
            ]);
          },
          after: (tester) async {
            AppState().clearImageSelection();
            seedImageSelection(AppState());
            final layout = tester
                .element(find.byType(ImageCard).first)
                .read<WorkbenchLayoutState>();
            if (layout.rightPanelDetached) {
              await actInRealAsync(tester, () async => layout.openRightPanel());
            }
            await settle(tester);
          },
        );
      });
    }
  }
}

class _ModelCardShot {
  const _ModelCardShot({required this.tab, required this.suffix});

  final int tab;
  final String suffix;
}
