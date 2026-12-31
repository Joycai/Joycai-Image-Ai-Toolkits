import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/models/app_image.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/widgets/workflow_floating_bars.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/widgets/workflow_pipeline_view.dart';
import 'package:joycai_image_ai_toolkits/screens/workflow/workflow_screen.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/workflow_repository.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/state/gallery_state.dart';
import 'package:joycai_image_ai_toolkits/state/workflow_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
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

  testWidgets('top bar inline rename commits on Enter and cancels on Escape', (tester) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    final originalId = app.workflowState.activeWorkflow!.id;
    final originalName = app.workflowState.activeWorkflow!.name;
    final toolbar = find.byType(WorkflowGlassToolbar);

    // Enter inline rename mode via edit icon button and press Escape.
    await tester.tap(find.descendant(of: toolbar, matching: find.byIcon(Icons.edit_outlined)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: toolbar, matching: find.byType(EditableText)),
      'Cancelled Name',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(app.workflowState.activeWorkflow!.name, originalName);

    // Enter inline rename again and submit Enter -> persisted to DB.
    await tester.tap(find.descendant(of: toolbar, matching: find.byIcon(Icons.edit_outlined)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: toolbar, matching: find.byType(EditableText)),
      '我的全新流程',
    );
    await inRealAsyncUntil(
      tester,
      () => tester.testTextInput.receiveAction(TextInputAction.done),
      until: () =>
          app.workflowState.activeWorkflow!.name == '我的全新流程' &&
          !app.workflowState.hasUnsavedChanges,
    );
    await tester.pumpAndSettle();
    expect(app.workflowState.activeWorkflow!.name, '我的全新流程');
    expect(app.workflowState.hasUnsavedChanges, isFalse);
    final repo = WorkflowRepository(db: db);
    final persisted = await runAsyncRethrowing(tester, () => repo.getWorkflow(originalId));
    expect(persisted!.name, '我的全新流程');
  });

  testWidgets('desktop toolbar switcher creates blank, duplicates, and deletes last to blank', (
    tester,
  ) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    final origName = app.workflowState.activeWorkflow!.name;
    final toolbar = find.byType(WorkflowGlassToolbar);
    final switcherArrow = find.descendant(of: toolbar, matching: find.byIcon(Icons.expand_more));

    // Open Switcher menu and duplicate active workflow in real async so
    // `showAppGlassMenu`'s post-pop `action?.call()` runs outside fake async.
    await runAsyncRethrowing(tester, () async {
      await tester.tap(switcherArrow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('复制副本'));
      final deadline = DateTime.now().add(realAsyncGiveUp);
      while (app.workflowState.workflows.length != 2) {
        await tester.pump(const Duration(milliseconds: 30));
        if (DateTime.now().isAfter(deadline)) fail('duplicate did not finish');
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await databaseIdle();
    });
    expect(app.workflowState.workflows, hasLength(2));
    expect(app.workflowState.activeWorkflow!.name, '$origName (副本)');

    // Delete duplicated workflow -> back to 1.
    await runAsyncRethrowing(tester, () async {
      await tester.tap(switcherArrow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除流程'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除'));
      final deadline = DateTime.now().add(realAsyncGiveUp);
      while (app.workflowState.workflows.length != 1) {
        await tester.pump(const Duration(milliseconds: 30));
        if (DateTime.now().isAfter(deadline)) fail('delete duplicated did not finish');
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await databaseIdle();
    });
    expect(app.workflowState.workflows, hasLength(1));

    // Delete last remaining workflow -> auto-creates blank workflow with notice.
    await runAsyncRethrowing(tester, () async {
      await tester.tap(switcherArrow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除流程'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除'));
      final deadline = DateTime.now().add(realAsyncGiveUp);
      while (app.workflowState.activeWorkflow!.nodes.isNotEmpty) {
        await tester.pump(const Duration(milliseconds: 30));
        if (DateTime.now().isAfter(deadline)) fail('delete last did not reset to blank');
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await databaseIdle();
    });
    await tester.pumpAndSettle();
    expect(app.workflowState.workflows, hasLength(1));
    expect(app.workflowState.activeWorkflow!.nodes, isEmpty);
    expect(find.text('已删除最后一个流程，并自动创建了空白流程'), findsOneWidget);
  });

  testWidgets('desktop toolbar toggles side panels and reflects save state', (tester) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    final toolbar = find.byType(WorkflowGlassToolbar);
    expect(find.text('节点'), findsOneWidget);

    // Dirty edit enables Save; tapping Save clears dirty state.
    app.workflowState.renameWorkflow('Unsaved Name');
    await tester.pumpAndSettle();
    expect(app.workflowState.hasUnsavedChanges, isTrue);
    expect(find.descendant(of: toolbar, matching: find.text('保存')), findsOneWidget);
    await inRealAsyncUntil(
      tester,
      () => tester.tap(find.descendant(of: toolbar, matching: find.text('保存'))),
      until: () => !app.workflowState.hasUnsavedChanges,
    );
    await tester.pumpAndSettle();
    expect(app.workflowState.hasUnsavedChanges, isFalse);
    expect(find.descendant(of: toolbar, matching: find.text('已保存')), findsOneWidget);

    // Collapse and restore left palette.
    await tester.tap(find.descendant(of: toolbar, matching: find.byIcon(Icons.menu_open)));
    await tester.pumpAndSettle();
    expect(find.text('节点'), findsNothing);
    await tester.tap(find.descendant(of: toolbar, matching: find.byIcon(Icons.menu)));
    await tester.pumpAndSettle();
    expect(find.text('节点'), findsOneWidget);
  });

  testWidgets('mobile canvas mode uses a single glass top bar', (tester) async {
    await pumpWorkflow(tester, const Size(390, 844));
    expect(find.byType(WorkflowGlassToolbar), findsOneWidget);

    await tester.tap(find.text('画布'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkflowGlassToolbar), findsOneWidget);
    expect(find.byType(WorkflowPipelineView), findsNothing);
  });

  testWidgets('switcher creates blank workflow and cancels inline rename on switch', (
    tester,
  ) async {
    await pumpWorkflow(tester, const Size(1440, 900));
    final toolbar = find.byType(WorkflowGlassToolbar);
    final switcherArrow = find.descendant(of: toolbar, matching: find.byIcon(Icons.expand_more));
    final firstId = app.workflowState.activeWorkflow!.id;
    final firstName = app.workflowState.activeWorkflow!.name;

    await tester.tap(find.descendant(of: toolbar, matching: find.byIcon(Icons.edit_outlined)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: toolbar, matching: find.byType(EditableText)),
      'Draft Should Not Leak',
    );
    await runAsyncRethrowing(tester, () async {
      await app.workflowState.createFromTemplate(WorkflowTemplateId.blank);
      await tester.pumpAndSettle();
      await databaseIdle();
    });
    expect(app.workflowState.workflows, hasLength(2));
    expect(app.workflowState.activeWorkflow!.id, isNot(firstId));
    expect(app.workflowState.activeWorkflow!.name, isNot('Draft Should Not Leak'));
    expect(app.workflowState.workflows.firstWhere((w) => w.id == firstId).name, firstName);

    // Verify switcher menu also creates a blank workflow directly.
    await runAsyncRethrowing(tester, () async {
      await tester.tap(switcherArrow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('新建空白流程'));
      final deadline = DateTime.now().add(realAsyncGiveUp);
      while (app.workflowState.workflows.length != 3) {
        await tester.pump(const Duration(milliseconds: 30));
        if (DateTime.now().isAfter(deadline)) fail('create blank did not finish');
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await databaseIdle();
    });
    expect(app.workflowState.workflows, hasLength(3));
    expect(app.workflowState.activeWorkflow!.nodes, isEmpty);
  });

  group('Workflow Gallery Image Picker', () {
    late Directory tempImgDir;
    late File imgA;
    late File imgB;

    // Minimal valid 1x1 PNG bytes.
    const pngBytes = <int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0x9C,
      0x63,
      0xF8,
      0xCF,
      0xC0,
      0x00,
      0x00,
      0x03,
      0x01,
      0x01,
      0x00,
      0x18,
      0xDD,
      0x8D,
      0xB0,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ];

    setUp(() {
      tempImgDir = Directory.systemTemp.createTempSync('joycai_wf_gallery_test_');
      imgA = File(p.join(tempImgDir.path, 'hero_portrait.png'))..writeAsBytesSync(pngBytes);
      imgB = File(p.join(tempImgDir.path, 'knight_armor.png'))..writeAsBytesSync(pngBytes);
      app.galleryState.addDroppedFiles([AppImage.fromFile(imgA), AppImage.fromFile(imgB)]);
    });

    tearDown(() {
      if (tempImgDir.existsSync()) tempImgDir.deleteSync(recursive: true);
    });

    testWidgets('inspector picks image from gallery without mutating GalleryState selection', (
      tester,
    ) async {
      await pumpWorkflow(tester, const Size(1440, 900));
      final origViewMode = app.galleryState.viewMode;
      expect(app.galleryState.selectedImages, isEmpty);

      app.workflowState.selectNode('n_img_1');
      await tester.pumpAndSettle();

      // Open Gallery Picker from inspector button.
      await tester.tap(find.text('从画廊选择').last);
      await tester.pumpAndSettle();
      expect(find.text('从画廊选择图片'), findsOneWidget);

      // Smart initial tab jumps to Temp Workspace where our seeded images live.
      expect(find.text('hero_portrait.png'), findsOneWidget);
      expect(find.text('knight_armor.png'), findsOneWidget);

      // Filter via search field.
      final searchField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == '按文件名或目录筛选…',
      );
      await tester.enterText(searchField, 'knight');
      await tester.pumpAndSettle();
      expect(find.text('hero_portrait.png'), findsNothing);
      expect(find.text('knight_armor.png'), findsOneWidget);

      // Select tile and confirm.
      await tester.tap(find.text('knight_armor.png'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('使用此图片'));
      await tester.pumpAndSettle();

      expect(app.workflowState.activeWorkflow!.nodeById('n_img_1')!.imagePath, imgB.path);
      expect(app.galleryState.viewMode, origViewMode);
      expect(app.galleryState.selectedImages, isEmpty);

      // Clear image restores empty placeholder.
      await tester.tap(find.byTooltip('清除图片'));
      await tester.pumpAndSettle();
      expect(app.workflowState.activeWorkflow!.nodeById('n_img_1')!.imagePath, isEmpty);
    });

    testWidgets('batch panel adds multiple images from gallery picker', (tester) async {
      await pumpWorkflow(tester, const Size(1440, 900));
      app.workflowState.clearSelection();
      await tester.pumpAndSettle();

      await tester.tap(find.text('批处理'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('批量添加图片'));
      await tester.pumpAndSettle();
      expect(find.text('从画廊批量添加图片'), findsOneWidget);

      await tester.tap(find.text('hero_portrait.png'));
      await tester.tap(find.text('knight_armor.png'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('添加 2 张图片'));
      await tester.pumpAndSettle();

      final rows = app.workflowState.activeWorkflow!.batchConfig.rows;
      expect(rows, hasLength(2));
      expect(rows[0].values.values, contains(imgA.path));
      expect(rows[1].values.values, contains(imgB.path));
    });

    testWidgets('mobile pipeline opens bottom-sheet gallery picker for image input', (
      tester,
    ) async {
      await pumpWorkflow(tester, const Size(390, 844));
      expect(find.byType(WorkflowPipelineView), findsOneWidget);

      await tester.tap(find.text('从画廊选择').first);
      await tester.pumpAndSettle();
      expect(find.text('从画廊选择图片'), findsOneWidget);

      await tester.tap(find.text('hero_portrait.png'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('使用此图片'));
      await tester.pumpAndSettle();

      expect(app.workflowState.activeWorkflow!.nodeById('n_img_1')!.imagePath, imgA.path);
    });
  });

  testWidgets('narrow tablet toolbar degrades cleanly with validation issues', (tester) async {
    await pumpWorkflow(tester, const Size(700, 900));
    expect(tester.takeException(), isNull);
    expect(find.byType(WorkflowGlassToolbar), findsOneWidget);
  });
}
