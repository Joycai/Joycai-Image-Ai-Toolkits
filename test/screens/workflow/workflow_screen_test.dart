import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/widgets/workflow_pipeline_view.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/workflow_screen.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/gallery_state.dart';
import 'package:joycai_image_ai_toolkits/state/workflow_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';
import '../../support/private_data_dir.dart';
import '../../support/real_async.dart';

void main() {
  usePrivateDataDir('joycai_workflow_screen_test');

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late DatabaseService db;
  late TaskQueueService queue;
  late AppState app;

  setUp(() async {
    db = await openTestDatabase();
    queue = TaskQueueService(database: db, preserveTaskInputs: false);
    await queue.ready;
    app = AppState.forTesting(db, queue);
    await app.galleryState.settingsLoaded;
    await app.workflowState.load();
    await databaseIdle();
  });

  tearDown(() async {
    await databaseIdle();
    app.dispose();
    queue.dispose();
    await closeTestDatabase(db);
  });

  Future<void> pumpWorkflow(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await runAsyncRethrowing(tester, () async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: app),
            ChangeNotifierProvider<TaskQueueService>.value(value: queue),
            ChangeNotifierProvider<GalleryState>.value(value: app.galleryState),
            ChangeNotifierProvider<WorkflowState>.value(value: app.workflowState),
          ],
          child: const MaterialApp(
            locale: Locale('zh'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WorkflowScreen(),
          ),
        ),
      );
      await databaseIdle();
    });
    await tester.pumpAndSettle();
  }

  testWidgets('desktop renders 3-pane workflow canvas with starter nodes', (tester) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    expect(tester.takeException(), isNull);
    expect(find.text('LLM 提示词生成'), findsWidgets);
    expect(find.byType(WorkflowPipelineView), findsNothing);
  });

  testWidgets('mobile defaults to vertical Pipeline Card View and toggles to Canvas', (
    tester,
  ) async {
    await pumpWorkflow(tester, const Size(390, 844));
    expect(tester.takeException(), isNull);
    expect(find.byType(WorkflowPipelineView), findsOneWidget);

    await tester.tap(find.text('画布'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkflowPipelineView), findsNothing);
  });

  testWidgets('inspector reorders imageList bindings and guards Delete while editing text', (
    tester,
  ) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    final initialCount = app.workflowState.activeWorkflow!.nodes.length;

    // Select LLM node via state and verify upstream bindings appear with reorder arrows.
    app.workflowState.selectNode('n_llm');
    await tester.pumpAndSettle();

    final beforeOrder = app.workflowState.activeWorkflow!
        .incomingEdges('n_llm', portId: 'images')
        .map((e) => e.sourceNodeId)
        .toList();
    expect(beforeOrder, ['n_img_1', 'n_img_2']);

    final downButton = find.byIcon(Icons.arrow_downward).first;
    await tester.ensureVisible(downButton);
    await tester.tap(downButton);
    await tester.pumpAndSettle();

    final afterOrder = app.workflowState.activeWorkflow!
        .incomingEdges('n_llm', portId: 'images')
        .map((e) => e.sourceNodeId)
        .toList();
    expect(afterOrder, ['n_img_2', 'n_img_1']);

    // Focus a text field inside the inspector and press Delete: node must survive.
    final titleField = find.byType(EditableText).first;
    await tester.tap(titleField);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    expect(app.workflowState.activeWorkflow!.nodes.length, initialCount);
  });

  testWidgets('overview switches to Batch panel and adds variable rows', (tester) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    app.workflowState.clearSelection();
    await tester.pumpAndSettle();

    await tester.tap(find.text('批处理'));
    await tester.pumpAndSettle();
    expect(find.text('变量节点'), findsOneWidget);

    await tester.tap(find.text('添加一行'));
    await tester.pumpAndSettle();
    expect(app.workflowState.activeWorkflow!.batchConfig.rows, hasLength(1));
  });

  testWidgets('mobile pipeline shows batch entry when empty and opens reactive bottom sheet', (
    tester,
  ) async {
    await pumpWorkflow(tester, const Size(390, 844));
    expect(find.text('批处理'), findsOneWidget);

    await tester.tap(find.text('批处理'));
    await tester.pumpAndSettle();
    expect(find.text('添加一行'), findsOneWidget);

    await tester.tap(find.text('添加一行'));
    await tester.pumpAndSettle();
    expect(app.workflowState.activeWorkflow!.batchConfig.rows, hasLength(1));
    // Verify the bottom sheet rebuilt reactively with the new row count label.
    expect(find.textContaining('批处理 (1)'), findsWidgets);
  });

  testWidgets('desktop canvas can select node placed past initial viewport width', (tester) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    // Output Comparison is the rightmost node on starter template (x > viewport width).
    expect(app.workflowState.selectedNodeId, isNot('n_out'));
    await tester.tap(find.text('Output Comparison'));
    await tester.pumpAndSettle();
    expect(app.workflowState.selectedNodeId, 'n_out');
  });

  testWidgets('overview workflow name preserves trailing space while typing', (tester) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    app.workflowState.clearSelection();
    await tester.pumpAndSettle();

    final nameField = find.byType(EditableText).first;
    await tester.enterText(nameField, 'My Workflow ');
    await tester.pump();
    final ctrl = tester.widget<EditableText>(nameField).controller;
    expect(ctrl.text, 'My Workflow ');
  });
}
