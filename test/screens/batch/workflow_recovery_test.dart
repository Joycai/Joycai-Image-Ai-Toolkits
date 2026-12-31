import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/screens/batch/task_queue_card.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';
import '../../support/real_async.dart';

void main() {
  sqfliteFfiInit();
  late DatabaseService db;
  late TaskQueueService queue;

  setUpAll(() async {
    db = await openTestDatabase();
    final run = WorkflowRunDocument(
      runId: 'run',
      workflowId: 'workflow',
      taskId: 'restored',
      workflowName: 'Studio',
    );
    await db.saveTask(
      TaskItem(
        id: run.taskId!,
        type: TaskType.workflowRun,
        modelId: run.workflowName,
        imagePaths: [],
        parameters: {WorkflowRunDocument.taskKey: run.toJson()},
      ),
    );
    queue = TaskQueueService(database: db);
    await queue.ready;
    queue.updateConcurrency(0);
  });

  tearDownAll(() async {
    queue.dispose();
    await closeTestDatabase(db);
  });

  testWidgets('a restored card warns about charges and releases only on explicit confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: queue,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: Consumer<TaskQueueService>(
              builder: (context, service, _) => TaskQueueCard(
                task: service.queue.single,
                position: 0,
                expanded: false,
                onToggle: () {},
                statusColumnWidth: 0,
                compact: true,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('may incur charges'), findsOneWidget);
    expect(queue.workflowHeld('restored'), isTrue);
    await inRealAsyncUntil(
      tester,
      () => tester.tap(find.text('Confirm and continue')),
      until: () => !queue.workflowHeld('restored'),
    );
    expect(find.text('Confirm and continue'), findsNothing);
    expect(queue.queue.single.status, TaskStatus.pending);
  });
}
