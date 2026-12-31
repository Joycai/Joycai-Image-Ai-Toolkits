@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

import 'harness/fixture_env.dart';
import 'harness/shoot.dart';
import 'harness/suite.dart';

void main() {
  late FixtureEnv env;
  setUpScreenSuite((value) => env = value);
  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      for (final locale in [
        const Locale('zh'),
        if (size == kShotSizes.first) ...[
          const Locale('en'),
          const Locale('ja'),
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        ],
      ]) {
        testWidgets('workflow recovery ${size.label} ${brightness.name} $locale', (tester) async {
          final service = AppState().taskQueue;
          final original = service.queue;
          final run = WorkflowRunDocument(
            runId: 'run',
            workflowId: 'workflow',
            taskId: 'restored',
            workflowName: 'Studio',
          );
          final task = TaskItem(
            id: run.taskId!,
            type: TaskType.workflowRun,
            modelId: run.workflowName,
            imagePaths: [],
            parameters: {WorkflowRunDocument.taskKey: run.toJson()},
          );
          try {
            await shoot(
              tester,
              env: env,
              screen: AppScreen.tasks,
              size: size,
              brightness: brightness,
              locale: locale,
              suffix: 'workflowRecovery_${locale.toLanguageTag()}',
              before: (_) async => service.setQueueForTest([task], restored: true),
            );
          } finally {
            service.setQueueForTest(original);
          }
        });
      }
    }
  }
}
