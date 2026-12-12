@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/app_theme.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/models/image_decomposition_task_data.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/screens/batch/task_queue_card.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/in_memory_database.dart';
import '../support/real_async.dart';
import 'harness/shoot.dart';

void main() {
  sqfliteFfiInit();
  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('decomposition task cards at ${size.label} ${brightness.name}', (tester) async {
        await runAsyncRethrowing(tester, () async {
          final db = await openTestDatabase();
          final queue = TaskQueueService(database: db);
          final app = AppState.forTesting(db, queue);
          await queue.ready;
          await databaseIdle();
          addTearDown(() async {
            app.dispose();
            queue.dispose();
            await closeTestDatabase(db);
          });
          tester.view.physicalSize = size.size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final theme = buildAppTheme(
            accent: AppConstants.presetThemes.values.first,
            brightness: brightness,
            fontFamily: 'NotoSansSC',
          );
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AppState>.value(value: app),
                ChangeNotifierProvider<TaskQueueService>.value(value: queue),
              ],
              child: MaterialApp(
                theme: theme,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('zh'),
                home: Scaffold(
                  body: Builder(
                    builder: (context) => ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final status in [
                          TaskStatus.processing,
                          TaskStatus.failed,
                          TaskStatus.completed,
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: TaskQueueCard(
                              task: _task(status),
                              position: 0,
                              expanded: size.size.width >= 600 || status == TaskStatus.failed,
                              onToggle: () {},
                              statusColumnWidth: taskStatusColumnWidth(context),
                              compact: size.size.width < 600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        });
        await tester.pump(const Duration(milliseconds: 300));
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('nb3_tasks_${size.label}_${brightness.name}.png'),
        );
      });
    }
  }
}

TaskItem _task(TaskStatus status) {
  final data = ImageDecompositionTaskData(
    workspaceId: 'a' * 64,
    sourceDigest: 'b' * 64,
    routeDigest: 'c' * 64,
    mode: ImageProcessingMode.segment,
    sourceName: 'studio-reference.png',
    width: 600,
    height: 450,
    baseId: 'original',
    targets: [
      ImageProcessingTarget(slot: 0, subject: '陶土花盆'),
      ImageProcessingTarget(slot: 1, subject: '弧形台灯'),
    ],
    steps: [
      const DecompositionStep(
        0,
        status: DecompositionStepStatus.saved,
        attempt: 1,
        output: '0.png',
      ),
      switch (status) {
        TaskStatus.completed => const DecompositionStep(
          1,
          status: DecompositionStepStatus.saved,
          attempt: 1,
          output: '1.png',
        ),
        TaskStatus.failed => const DecompositionStep(
          1,
          status: DecompositionStepStatus.failed,
          attempt: 1,
          error: 'providerAuthentication',
        ),
        _ => const DecompositionStep(1, status: DecompositionStepStatus.sending, attempt: 1),
      },
    ],
  );
  return TaskItem(
    id: 'task-${status.name}',
    type: TaskType.imageDecomposition,
    imagePaths: [],
    modelId: 'Nano Banana 3',
    channelTag: 'AI Studio',
    parameters: {ImageDecompositionTaskData.key: data.toJson()},
    status: status,
    progress: data.completed / data.steps.length,
    logs: [
      if (status == TaskStatus.failed) 'Error: Image processing failed (providerAuthentication).',
    ],
  );
}
