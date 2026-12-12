import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/main.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/image_processing/image_processing_workspace.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/image_decomposition_fixture.dart';
import '../../support/in_memory_database.dart';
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

  Future<void> mount(WidgetTester tester, List<ImageProcessingModel> options) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: app,
            builder: (_, _) =>
                app.activeScreenIndex == 0 &&
                    app.workbenchTabIndex == AppConstants.workbenchImageProcessingTab
                ? ImageProcessingWorkspace(state: state, models: options)
                : const SizedBox(),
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
        app.navigateToScreen(2);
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
}

Future<void> inRealAsyncState(bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!ready()) {
    if (DateTime.now().isAfter(deadline)) fail('Workspace state did not update');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
