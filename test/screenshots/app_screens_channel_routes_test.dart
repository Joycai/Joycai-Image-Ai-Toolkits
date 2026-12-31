// Screenshots of channels and routes (`D1f`): a multi-route channel in the
// rail, its route table, the model editor's three route states, and the
// merge review. See docs/ui-screenshot-harness.md.
//
//   flutter test test/screenshots/app_screens_channel_routes_test.dart

@Tags(<String>['screenshots'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/screens/models/models_screen.dart';
import 'package:joycai_image_ai_toolkits/screens/models/widgets/channel_edit_dialog.dart';
import 'package:joycai_image_ai_toolkits/screens/models/widgets/channel_route_table.dart';
import 'package:joycai_image_ai_toolkits/services/catalogue/route_switching.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_routes.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/platforms.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_edit_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../support/material_ui_finders.dart';
import 'harness/fixture_env.dart';
import 'harness/shoot.dart';
import 'harness/suite.dart';

void main() {
  late FixtureEnv env;
  setUpScreenSuite((FixtureEnv e) => env = e);

  ShotSize sized(String label) => kShotSizes.firstWhere((ShotSize s) => s.label == label);

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final Finder f = find.text(text);
    if (f.evaluate().isEmpty) return;
    await tester.tap(f.first, warnIfMissed: false);
    await settle(tester);
  }

  // 4a: the relay selected — rail sublines, header, route badges on cards,
  // and the merge prompt above the search.
  for (final Brightness brightness in const <Brightness>[Brightness.light, Brightness.dark]) {
    testWidgets('routes rail @ desktop ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.models,
        size: sized('desktop'),
        brightness: brightness,
        suffix: 'routesRail',
        after: (WidgetTester tester) => tapText(tester, 'NewAPI 中转'),
      );
    });
  }

  // 4c / 4g: the relay's route table.
  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('routes channel editor @ ${size.label} ${brightness.name}', (tester) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.models,
          size: size,
          brightness: brightness,
          suffix: 'routesChannelEdit',
          after: (tester) async {
            if (size.label == 'mobile') {
              await tapText(tester, '渠道管理');
              await tapText(tester, 'NewAPI 中转');
            } else {
              await tapText(tester, 'NewAPI 中转');
              await tester.tap(findTooltip('编辑').first);
              await settle(tester);
            }
            final dialog = tester.widget<ChannelEditDialog>(find.byType(ChannelEditDialog));
            if (dialog.channel?.displayName != 'NewAPI 中转' ||
                find.byType(ChannelRouteTable).evaluate().isEmpty) {
              throw StateError('Relay route editor did not open at ${size.label}');
            }
          },
        );
      });
    }
  }

  // 4d: ① on Chat, ② Responses tapped (never set up: the preview), ③ after
  // switching (a blank route).
  for (final (String state, String size) in const <(String, String)>[
    ('1', 'desktop'),
    ('2', 'desktop'),
    ('3', 'desktop'),
    ('1', 'mobile'),
  ]) {
    testWidgets('routes model editor $state @ $size', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.models,
        size: sized(size),
        brightness: Brightness.light,
        suffix: 'routesEditor$state',
        after: (WidgetTester tester) async {
          if (size != 'mobile') await tapText(tester, '渠道管理');
          await tapText(tester, 'NewAPI 中转');
          await tapText(tester, 'GPT-5.2');
          if (state == '1') return;
          await tapText(tester, 'Responses');
          if (state == '2') return;
          await tapText(tester, '切换');
        },
      );
    });
  }

  for (final size in kShotSizes) {
    for (final brightness in Brightness.values) {
      testWidgets('Responses session switch @ ${size.label} ${brightness.name}', (tester) async {
        await shoot(
          tester,
          env: env,
          screen: AppScreen.models,
          size: size,
          brightness: brightness,
          suffix: 'responsesSession',
          after: (tester) async {
            final state = AppState();
            final model = state.allModels.firstWhere((m) => m.modelId == 'gpt-5.2');
            final channel = state.allChannels.firstWhere((c) => c.id == model.channelId);
            final onResponses = RouteSwitching.switchRoute(
              model,
              RoutedChannel.routesOf(channel),
              RouteKind.responses,
            );
            final context = tester.element(find.byType(ModelsScreen));
            unawaited(
              showDialog<void>(
                context: context,
                useSafeArea: false,
                builder: (context) => ModelEditDialog(
                  l10n: AppLocalizations.of(context)!,
                  appState: state,
                  model: onResponses,
                ),
              ),
            );
            await settle(tester);
            final session = find.text('服务端会话');
            if (session.evaluate().isNotEmpty) await tester.ensureVisible(session.first);
          },
        );
      });
    }
  }

  // 4f: the merge review of the relay's two formats.
  for (final (String size, Brightness brightness) in const <(String, Brightness)>[
    ('desktop', Brightness.light),
    ('mobile', Brightness.light),
  ]) {
    testWidgets('routes merge review @ $size ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.models,
        size: sized(size),
        brightness: brightness,
        suffix: 'routesMerge',
        after: (WidgetTester tester) async {
          if (size == 'mobile') await tapText(tester, '渠道管理');
          final Finder review = find.text('查看');
          if (review.evaluate().isEmpty) return;
          // Real async: the review counts references in the database first.
          await actInRealAsync(tester, () => tester.tap(review.first, warnIfMissed: false));
        },
      );
    });
  }

  // 4b: the routes the wizard will create, each with what it carries beyond
  // the standard — Bailian's Chat and native routes send its web search.
  testWidgets('routes wizard plan @ desktop light', (WidgetTester tester) async {
    await shoot(
      tester,
      env: env,
      screen: AppScreen.models,
      size: sized('desktop'),
      brightness: Brightness.light,
      suffix: 'routesWizard',
      after: (WidgetTester tester) async {
        final Finder add = find.text('添加渠道');
        if (add.evaluate().isEmpty) return;
        await tester.tap(add.first, warnIfMissed: false);
        await settle(tester);
        await tester.enterText(
          find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)),
          '百炼',
        );
        await settle(tester);
        // Inside the dialog: the rail behind it names the same platform.
        Future<void> tapInDialog(String text) async {
          final Finder f = find.descendant(of: find.byType(Dialog), matching: find.text(text));
          if (f.evaluate().isEmpty) return;
          await tester.tap(f.first, warnIfMissed: false);
          await settle(tester);
        }

        await tapInDialog('阿里云百炼');
        await tapInDialog('下一步');
      },
    );
  });
}
