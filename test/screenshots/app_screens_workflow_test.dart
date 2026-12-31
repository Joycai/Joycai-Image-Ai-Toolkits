@Tags(<String>['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/core/constants.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_batch.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_port.dart';
import 'package:joycai_image_ai_toolkits/models/workflow/workflow_run.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/workflow/workflow_templates.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

import 'harness/fixture_env.dart';
import 'harness/shoot.dart';
import 'harness/suite.dart';

void main() {
  late FixtureEnv env;
  String? seededWorkflowId;
  setUpScreenSuite((FixtureEnv e) {
    env = e;
    seededWorkflowId = AppState().workflowState.activeWorkflow?.id;
  });

  Future<void> resetToSeededWorkflow() async {
    final db = DatabaseService();
    final state = AppState().workflowState;
    final all = await db.getWorkflows();
    for (final wf in all) {
      if (wf.id != seededWorkflowId) {
        await db.deleteWorkflow(wf.id);
      } else {
        for (final run in await db.getWorkflowRuns(wf.id, limit: 50)) {
          await db.deleteWorkflowRun(run.runId);
        }
      }
    }
    await state.load(models: AppState().allModels, channels: AppState().allChannels);
    if (state.activeWorkflow?.id == seededWorkflowId) {
      final doc = state.activeWorkflow!;
      final restored = doc.copyWith(
        name: 'Cosplay 双图合成',
        nodes: [for (final n in doc.nodes) n.copyWith(enabled: true)],
        batchConfig: WorkflowBatchConfig(),
      );
      await db.updateWorkflow(restored);
      await state.load(models: AppState().allModels, channels: AppState().allChannels);
    }
  }

  shootMatrix(() => env, const <AppScreen>[AppScreen.workflow]);

  for (final size in kShotSizes.take(kShotSizes.length - 1)) {
    testWidgets('workflow @ ${size.label} dark', (tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.workflow,
        size: size,
        brightness: Brightness.dark,
      );
    });
  }

  testWidgets('workflow @ desktop dark Orange accent', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.dark,
      accent: AppConstants.presetThemes['Orange'],
    );
  });

  testWidgets('workflow @ desktop light Orange accent', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes['Orange'],
      suffix: 'orange',
    );
  });

  testWidgets('workflow · mobile canvas @ mobile light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.first,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'mobileCanvas',
      after: (tester) async {
        await tester.tap(find.text('画布'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });

  testWidgets('workflow · switcher menu & unsaved @ desktop light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'switcherMenu',
      before: (_) async {
        final state = AppState().workflowState;
        final doc = state.activeWorkflow;
        if (doc != null) {
          state.renameWorkflow('${doc.name} v2');
        }
      },
      after: (tester) async {
        await tester.tap(find.byIcon(Icons.expand_more).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });

  testWidgets('workflow · pausedForReview @ desktop light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'pausedForReview',
      before: (_) async {
        await resetToSeededWorkflow();
        final state = AppState().workflowState;
        final doc = state.activeWorkflow;
        if (doc == null) return;
        final pausedRun = WorkflowRunDocument(
          runId: 'fixture-paused-run',
          workflowId: doc.id,
          workflowName: doc.name,
          status: WorkflowRunStatus.pausedForReview,
          nodeOrder: [for (final n in doc.nodes) n.id],
          nodes: {
            for (final n in doc.nodes)
              n.id: switch (n.id) {
                'n_img_1' || 'n_img_2' || 'n_text' => WorkflowNodeRunState(
                  nodeId: n.id,
                  status: WorkflowNodeStatus.completed,
                ),
                'n_llm' => const WorkflowNodeRunState(
                  nodeId: 'n_llm',
                  status: WorkflowNodeStatus.pausedForReview,
                  pausedPromptDraft: '将图 1 的角色面部特征与发型自然融入图 2 的服装和灯光，保留布料纹理与柔和逆光。',
                ),
                _ => WorkflowNodeRunState(nodeId: n.id, status: WorkflowNodeStatus.queued),
              },
          },
        );
        await DatabaseService().saveWorkflowRun(pausedRun);
        await state.load(models: AppState().allModels, channels: AppState().allChannels);
        state.selectNode('n_llm');
      },
    );
  });

  testWidgets('workflow · phase15 process template @ desktop light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'phase15Process',
      before: (_) async {
        final state = AppState().workflowState;
        final app = AppState();
        await state.createFromTemplate(
          WorkflowTemplateId.cosplaySynthesisAndProcess,
          labels: const WorkflowTemplateLabels(
            name: 'Cosplay 合成 + 抠图精修',
            description: '图片整理 -> LLM 审核 -> 生图 -> 抠图/放大 -> 对比输出。',
            imageInputCharacter: '图片输入 1 · 角色本体',
            imageInputCostume: '图片输入 2 · 服装/场景',
            textInputTask: '任务提示词',
            llmPromptTitle: 'LLM 提示词生成',
            imageGenATitle: '图片生成 A',
            imageGenBTitle: '图片生成 B',
            outputPreviewTitle: '结果输出',
            defaultCosplayInstruction: '将图 1 角色融入图 2 服装。',
            defaultBenchmarkInstruction: '电影感人像。',
            imageMuxTitle: '图片整理',
            imageProcessTitle: '图像处理 · 抠图',
          ),
          chatModels: app.chatModels,
          imageModels: app.imageModels,
        );
        state.selectNode('n_proc');
      },
    );
  });

  testWidgets('workflow · batch panel @ desktop light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'batchPanel',
      before: (_) async {
        await resetToSeededWorkflow();
        final state = AppState().workflowState;
        final doc = state.activeWorkflow;
        if (doc == null) return;
        final withBatch = doc.copyWith(
          batchConfig: WorkflowBatchConfig(
            variableNodeIds: const ['n_img_2'],
            rows: [
              WorkflowBatchRow(id: 'r1', label: '服装 A · 礼服'),
              WorkflowBatchRow(id: 'r2', label: '服装 B · 机能风'),
            ],
          ),
        );
        await DatabaseService().saveWorkflow(withBatch);
        await state.load(models: AppState().allModels, channels: AppState().allChannels);
        state.clearSelection();
      },
      after: (tester) async {
        await tester.tap(find.text('批处理 (2)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });

  testWidgets('workflow · gallery picker @ desktop light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'galleryPicker',
      before: (_) async {
        await resetToSeededWorkflow();
        AppState().workflowState.selectNode('n_img_1');
      },
      after: (tester) async {
        await runAsyncRethrowing(tester, () async {
          await tester.tap(find.text('从画廊选择').last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          final deadline = DateTime.now().add(const Duration(seconds: 5));
          while (imageCache.pendingImageCount > 0 && DateTime.now().isBefore(deadline)) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump();
          }
          await Future<void>.delayed(const Duration(milliseconds: 120));
          await tester.pump();
        });
      },
    );
  });

  testWidgets('workflow · gallery picker @ desktop dark', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.dark,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'galleryPicker',
      before: (_) async {
        await resetToSeededWorkflow();
        AppState().workflowState.selectNode('n_img_1');
      },
      after: (tester) async {
        await runAsyncRethrowing(tester, () async {
          await tester.tap(find.text('从画廊选择').last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          final deadline = DateTime.now().add(const Duration(seconds: 5));
          while (imageCache.pendingImageCount > 0 && DateTime.now().isBefore(deadline)) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump();
          }
          await Future<void>.delayed(const Duration(milliseconds: 120));
          await tester.pump();
        });
      },
    );
  });

  testWidgets('workflow · gallery picker @ mobile light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.first,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'galleryPickerMobile',
      before: (_) async {
        await resetToSeededWorkflow();
        AppState().workflowState.updateNodeConfig('n_img_1', {'imagePath': ''});
      },
      after: (tester) async {
        await runAsyncRethrowing(tester, () async {
          await tester.tap(find.text('从画廊选择').first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          final deadline = DateTime.now().add(const Duration(seconds: 5));
          while (imageCache.pendingImageCount > 0 && DateTime.now().isBefore(deadline)) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump();
          }
          await Future<void>.delayed(const Duration(milliseconds: 120));
          await tester.pump();
        });
      },
    );
  });

  testWidgets('workflow · enhancements (toggle, merge, groups) @ desktop light', (
    WidgetTester tester,
  ) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'enhancements',
      before: (_) async {
        await resetToSeededWorkflow();
        final state = AppState().workflowState;
        state.setNodeEnabled('n_llm', false);
        final merge = state.addNode(
          WorkflowNodeType.promptMerge,
          title: '提示词合并',
          x: 368,
          y: 230,
          config: const {'separatorMode': 'comma', 'inlinePromptA': '柔光棚拍', 'inlinePromptB': '电影感'},
        );
        if (merge != null) state.selectNode(merge.id);
      },
    );
  });

  testWidgets('workflow · enhancements (toggle, merge, groups) @ desktop dark', (
    WidgetTester tester,
  ) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.last,
      brightness: Brightness.dark,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'enhancements',
      before: (_) async {
        await resetToSeededWorkflow();
        final state = AppState().workflowState;
        state.setNodeEnabled('n_llm', false);
        final merge = state.addNode(
          WorkflowNodeType.promptMerge,
          title: '提示词合并',
          x: 368,
          y: 230,
          config: const {'separatorMode': 'comma', 'inlinePromptA': '柔光棚拍', 'inlinePromptB': '电影感'},
        );
        if (merge != null) state.selectNode(merge.id);
      },
    );
  });

  testWidgets('workflow · enhancements mobile @ mobile light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.workflow,
      size: kShotSizes.first,
      brightness: Brightness.light,
      accent: AppConstants.presetThemes[AppConstants.defaultThemeAccentKey],
      suffix: 'enhancementsMobile',
      before: (_) async {
        await resetToSeededWorkflow();
        AppState().workflowState.setNodeEnabled('n_img_1', false);
      },
    );
  });
}
