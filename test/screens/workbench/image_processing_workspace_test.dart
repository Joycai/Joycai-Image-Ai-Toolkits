import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/main.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/image_processing/image_processing_workspace.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/widgets/layers/layer_canvas_page.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/media/character_analysis_service.dart';
import 'package:joycai_image_ai_toolkits/services/media/layer_quality_validator.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';
import 'package:joycai_image_ai_toolkits/state/workbench_ui_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/shell/app_destinations.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/image_decomposition_fixture.dart';
import '../../support/in_memory_database.dart';
import '../../support/material_ui_finders.dart';
import '../../support/private_data_dir.dart';
import '../../support/real_async.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  // The real shell also initializes its legacy Knowledge Base singleton.
  // Image processing and all queue assertions use the injected in-memory DB.
  usePrivateDataDir('nb3-workbench-shell-');
  late ImageDecompositionFixture fixture;
  late Directory root;
  late DatabaseService db;
  late TaskQueueService queue;
  late AppState app;
  late ImageProcessingState state;
  late List<ImageProcessingModel> models;

  setUp(() async {
    db = await openTestDatabase();
    root = await Directory.systemTemp.createTemp('decomposition-workbench-');
    fixture = await ImageDecompositionFixture.create(db, root);
    queue = fixture.createQueue();
    app = AppState.forTesting(db, queue);
    state = app.imageProcessingState;
    app.navigateToScreen(0);
    app.setWorkbenchTab(AppConstants.workbenchImageProcessingTab);
    await state.addSource(fixture.sourcePath);
    state.setName(0, 'Plant');
    models = [
      ImageProcessingModel(
        id: fixture.modelId,
        model: 'Nano Banana 3',
        channel: 'Studio',
        modes: {ImageProcessingMode.cutout, ImageProcessingMode.layers},
      ),
    ];
    await databaseIdle();
  });
  tearDown(() async {
    await state.viewReady;
    await databaseIdle();
    app.dispose();
    queue.dispose();
    await closeTestDatabase(db);
    await root.delete(recursive: true);
  });

  Future<void> mount(
    WidgetTester tester,
    List<ImageProcessingModel> options, {
    List<CharacterVisionModel> visionModels = const [],
    ImageProcessingState? customState,
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final activeState = customState ?? state;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => WorkbenchUIState(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: app,
              builder: (_, _) =>
                  app.activeScreenIndex == 0 &&
                      app.workbenchTabIndex == AppConstants.workbenchImageProcessingTab
                  ? ImageProcessingWorkspace(
                      state: activeState,
                      models: options,
                      visionModels: visionModels,
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(AppButton, label);

  Future<void> finished() async {
    await waitForDecomposition(queue, state.taskId!, TaskStatus.completed);
    await state.viewReady;
  }

  testWidgets('the compact settings shortcut follows the same draft across resizes', (
    tester,
  ) async {
    await mount(tester, models);
    final shortcut = button('Processing settings ↓');
    expect(shortcut, findsNothing);
    final field = find.byType(EditableText);
    await tester.enterText(field, 'Blue orchid');
    await tester.pumpAndSettle();
    final controller = tester.widget<EditableText>(field).controller;
    expect(state.draft.names.single, 'Blue orchid');

    tester.view.physicalSize = const Size(390, 650);
    await tester.pumpAndSettle();
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(field.hitTestable(), findsOneWidget);
    expect(tester.widget<EditableText>(field).controller, same(controller));

    tester.view.physicalSize = const Size(1440, 1000);
    await tester.pumpAndSettle();
    expect(shortcut, findsNothing);
    expect(tester.widget<EditableText>(field).controller, same(controller));
    expect(controller.text, 'Blue orchid');
  });

  testWidgets(
    'leaving the workbench twice keeps one task running and renders its result on return',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await runAsyncRethrowing(tester, () async {
        await app.refreshDataCache();
        app.locale = const Locale('en');
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: app),
              ChangeNotifierProvider.value(value: queue),
              ChangeNotifierProvider.value(value: app.workbenchUIState),
              ChangeNotifierProvider.value(value: app.taskListState),
              ChangeNotifierProvider.value(value: app.modelListState),
              ChangeNotifierProvider.value(value: app.fileBrowserState),
              ChangeNotifierProvider.value(value: app.fileStagingState),
              ChangeNotifierProvider.value(value: app.galleryState),
              ChangeNotifierProvider.value(value: app.downloaderState),
              ChangeNotifierProvider.value(value: app.logState),
            ],
            child: const MyApp(version: '0.0.0'),
          ),
        );
        await databaseIdle();
        await tester.pump();
        final release = Completer<void>();
        fixture.service.onProcess = (_) => release.future;
        await tester.tap(button('Start processing'));
        await inRealAsyncState(() => fixture.service.calls.isNotEmpty || state.error != null);
        expect(state.error, isNull);
        final id = state.taskId;
        app.setWorkbenchTab(0);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ImageProcessingWorkspace), findsNothing);
        app.setWorkbenchTab(AppConstants.workbenchImageProcessingTab);
        await tester.pump();
        app.navigateToScreen(AppDestination.tasks.index);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ImageProcessingWorkspace), findsNothing);
        expect(fixture.service.calls.single.cancelled(), isFalse);
        release.complete();
        await finished();
        app.navigateToScreen(0);
        await tester.pump();
        expect(state.taskId, id);
      });
      await tester.pumpAndSettle();
      expect(button('Save PNG'), findsOneWidget);
      expect(fixture.service.slots, [0]);
    },
  );

  testWidgets('closing review preserves the candidate and adopting it changes just the result', (
    tester,
  ) async {
    await runAsyncRethrowing(tester, () async {
      await state.run(fixture.modelId);
      await finished();
    });
    await mount(tester, models);
    await tester.tap(button('Rerun item'));
    await tester.pumpAndSettle();
    expect(find.text('Compare versions'), findsOneWidget);
    await runAsyncRethrowing(tester, () async {
      await tester.tap(button('Generate candidate'));
      await databaseIdle();
      await inRealAsyncState(() => state.hasCandidate);
      await finished();
      await tester.pump();
    });
    await tester.pumpAndSettle();
    expect(state.candidates.single.version, 2);
    expect(state.draft.results.single.version, 1);
    await tester.tap(button('Close'));
    await tester.pumpAndSettle();
    expect(state.candidates.single.version, 2);
    await tester.tap(button('Review candidate'));
    await tester.pumpAndSettle();
    await runAsyncRethrowing(tester, () async {
      await tester.tap(button('Adopt candidate'));
      await inRealAsyncState(() => state.draft.results.single.version == 2);
      await tester.pump();
    });
    await tester.pumpAndSettle();
    expect(state.candidates, isEmpty);
  });

  testWidgets('no compatible model leaves results viewable but blocks reruns', (tester) async {
    await runAsyncRethrowing(tester, () async {
      await state.run(fixture.modelId);
      await finished();
    });
    await mount(tester, []);
    expect(find.text('No compatible model'), findsOneWidget);
    expect(tester.widget<AppButton>(button('Rerun item')).onPressed, isNull);
    expect(tester.widget<AppButton>(button('Rerun all')).onPressed, isNull);
    expect(tester.widget<AppButton>(button('Save PNG')).onPressed, isNotNull);
  });

  testWidgets('characterParts mode runs preset decomposition, toggles visibility, and fits 390px', (
    tester,
  ) async {
    final charModels = [
      ImageProcessingModel(
        id: fixture.modelId,
        model: 'Nano Banana 3',
        channel: 'Studio',
        modes: {
          ImageProcessingMode.cutout,
          ImageProcessingMode.layers,
          ImageProcessingMode.characterParts,
        },
      ),
    ];
    await runAsyncRethrowing(tester, () async {
      state.selectMode(ImageProcessingMode.characterParts);
      state.setCharacterPreset(CharacterPartPreset.light);
      state.setIncludeExpressions(false);
      state.setRemoveBgFirst(false);
      await state.viewReady;
      await databaseIdle();
    });
    await mount(tester, charModels);

    expect(find.text('Split preset'), findsOneWidget);
    expect(find.text('Output resolution'), findsOneWidget);
    expect(find.text('Concurrency'), findsOneWidget);
    expect(find.text('Back hair'), findsOneWidget);
    expect(find.text('Will send 4 model requests (up to 2 in parallel).'), findsOneWidget);

    await runAsyncRethrowing(tester, () async {
      state.setCharacterConcurrency(1);
    });
    await tester.pumpAndSettle();
    expect(find.text('Will send 4 model requests sequentially.'), findsOneWidget);

    await runAsyncRethrowing(tester, () async {
      state.setCharacterConcurrency(2);
    });
    await tester.pumpAndSettle();
    expect(find.text('Will send 4 model requests (up to 2 in parallel).'), findsOneWidget);

    final releaseFirstTwo = Completer<void>();
    addTearDown(() {
      if (!releaseFirstTwo.isCompleted) releaseFirstTwo.complete();
    });
    var activeCount = 0;
    fixture.service.onProcess = (target) async {
      if (target.slot == 0 || target.slot == 1) {
        activeCount++;
        await releaseFirstTwo.future;
      }
    };

    await tester.ensureVisible(button('Start processing'));
    await tester.pumpAndSettle();
    await runAsyncRethrowing(tester, () async {
      await tester.tap(button('Start processing'));
      await inRealAsyncState(
        () => (state.taskId != null && activeCount == 2) || state.error != null,
      );
      expect(state.error, isNull);
      await state.viewReady;
      await tester.pump();
    });
    await tester.pump();
    expect(find.text('Back hair · Body / outfit'), findsOneWidget);

    await runAsyncRethrowing(tester, () async {
      releaseFirstTwo.complete();
      await finished();
      await tester.pump();
    });
    await tester.pumpAndSettle();

    expect(state.draft.results, hasLength(4));
    // Non-composite mode renders the selected result image (not empty state) and hides eye toggles.
    expect(find.text('Run processing to preview and save results here.'), findsNothing);
    final resultPreviewFrame = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Result' && (w.properties.image ?? false),
    );
    expect(find.descendant(of: resultPreviewFrame, matching: find.byType(Image)), findsOneWidget);
    expect(findTooltip('Toggle layer visibility'), findsNothing);

    await tester.ensureVisible(button('Composite'));
    await tester.pumpAndSettle();
    await tester.tap(button('Composite'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.bySemanticsLabel('Composite'), matching: find.byType(Image)),
      findsNWidgets(4),
    );
    final visButton = findTooltip('Toggle layer visibility').first;
    await tester.ensureVisible(visButton);
    await tester.pumpAndSettle();
    await tester.tap(visButton);
    await tester.pumpAndSettle();
    expect(state.draft.hiddenSlots, hasLength(1));
    expect(
      find.descendant(of: find.bySemanticsLabel('Composite'), matching: find.byType(Image)),
      findsNWidgets(3),
    );

    // Narrow mobile layout (390px) switches mode selector to dropdown without overflow.
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA warning badges and Guided retry prefill review correction cleanly', (
    tester,
  ) async {
    final charModels = [
      ImageProcessingModel(
        id: fixture.modelId,
        model: 'Nano Banana 3',
        channel: 'Studio',
        modes: {ImageProcessingMode.characterParts},
      ),
    ];
    final src64 = img.Image(width: 64, height: 64, numChannels: 4);
    img.fillRect(src64, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(210, 80, 60, 255));
    final hollow = img.Image(width: 64, height: 64, numChannels: 4);
    img.fillRect(hollow, x1: 12, y1: 12, x2: 51, y2: 51, color: img.ColorRgba8(210, 80, 60, 255));
    img.fillRect(
      hollow,
      x1: 22,
      y1: 22,
      x2: 41,
      y2: 41,
      color: img.ColorRgba8(0, 0, 0, 0),
      alphaBlend: false,
    );
    final qaPath = p.join(root.path, 'widget_qa64.png');
    File(qaPath).writeAsBytesSync(img.encodePng(src64));
    final hollowPng = img.encodePng(hollow);

    await runAsyncRethrowing(tester, () async {
      await state.addSource(qaPath);
      state.selectMode(ImageProcessingMode.characterParts);
      state.setCharacterPreset(CharacterPartPreset.light);
      state.setIncludeExpressions(false);
      for (var i = 1; i < state.draft.characterParts.length; i++) {
        state.toggleCharacterPart(i);
      }
      fixture.service.onResult = (_) => hollowPng;
      await state.run(fixture.modelId);
      await finished();
    });

    await mount(tester, charModels);
    expect(find.text('Quality warning'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Enclosed transparent hole detected'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Composite layers cover only'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsAtLeastNWidgets(2));

    final guided = button('Guided retry');
    expect(guided, findsOneWidget);
    await tester.ensureVisible(guided);
    await tester.pumpAndSettle();
    await tester.tap(guided);
    await tester.pumpAndSettle();

    expect(find.text('Compare versions'), findsOneWidget);
    final expectedHint = LayerQualityValidator.guidedRetryHintFor(
      state.draft.results.single.quality!,
    );
    expect(state.correction, expectedHint);
    expect(find.text(expectedHint), findsOneWidget);

    await tester.tap(button('Close'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'characterParts shows landmark detection, KomaRig export, and opens LayerCanvasPage',
    (tester) async {
      final charModels = [
        ImageProcessingModel(
          id: fixture.modelId,
          model: 'Nano Banana 3',
          channel: 'Studio',
          modes: {ImageProcessingMode.characterParts},
        ),
      ];
      const visionModels = [CharacterVisionModel(id: 88, model: 'Gemini Flash', channel: 'Studio')];
      final analyzedState = ImageProcessingState(
        queue,
        database: db,
        characterAnalysis: CharacterAnalysisService(
          request: (_, _) async => jsonEncode({
            'hasTwinTails': false,
            'hasLongBackHair': true,
            'landmarks': {
              'leftEye': {'x': 0.42, 'y': 0.36, 'w': 0.08, 'h': 0.05},
              'rightEye': {'x': 0.58, 'y': 0.36, 'w': 0.08, 'h': 0.05},
            },
          }),
        ),
      );
      addTearDown(() async {
        await analyzedState.viewReady;
        analyzedState.dispose();
      });

      await runAsyncRethrowing(tester, () async {
        await analyzedState.addSource(fixture.sourcePath);
        analyzedState.selectMode(ImageProcessingMode.characterParts);
        analyzedState.setCharacterPreset(CharacterPartPreset.light);
        analyzedState.setIncludeExpressions(false);
        analyzedState.setRemoveBgFirst(false);
        await analyzedState.viewReady;
        await databaseIdle();
      });

      await mount(tester, charModels, visionModels: visionModels, customState: analyzedState);
      expect(find.text('Analysis model (optional)'), findsOneWidget);
      final detectBtn = button('Detect features & landmarks');
      expect(detectBtn, findsOneWidget);

      await tester.ensureVisible(detectBtn);
      await tester.pumpAndSettle();
      await runAsyncRethrowing(tester, () async {
        await tester.tap(detectBtn);
        await inRealAsyncState(() => analyzedState.draft.landmarksDetected);
      });
      await tester.pumpAndSettle();
      expect(find.text('Landmarks detected; facial position QA enabled.'), findsAtLeastNWidgets(1));

      await tester.ensureVisible(button('Start processing'));
      await tester.pumpAndSettle();
      await runAsyncRethrowing(tester, () async {
        await tester.tap(button('Start processing'));
        await inRealAsyncState(() => analyzedState.taskId != null);
        await waitForDecomposition(queue, analyzedState.taskId!, TaskStatus.completed);
        await analyzedState.viewReady;
      });
      await tester.pumpAndSettle();

      expect(button('Export KomaRig bundle'), findsOneWidget);
      final canvasBtn = button('Layer canvas');
      expect(canvasBtn, findsOneWidget);

      await tester.ensureVisible(canvasBtn);
      await tester.pumpAndSettle();
      await runAsyncRethrowing(tester, () async {
        await tester.tap(canvasBtn);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.byType(LayerCanvasPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> inRealAsyncState(bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!ready()) {
    if (DateTime.now().isAfter(deadline)) fail('Workspace state did not update');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
