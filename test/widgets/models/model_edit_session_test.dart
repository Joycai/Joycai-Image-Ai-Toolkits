import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/app_route_badge.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_edit_controls.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_edit_dialog.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_switch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/private_data_dir.dart';
import '../../support/real_async.dart';

/// The server-side session switch is off by default, saved per route and
/// restored when the model comes
/// back to the route it was set on.
void main() {
  usePrivateDataDir('joycai_model_edit_session_test');

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  /// A Google AI Studio channel and one Gemini 4 chat model on the route
  /// named by [route] (null = follow the primary, generateContent).
  Future<(AppState, LLMModel)> seed(
    WidgetTester tester, {
    String? route,
    String modelId = 'gemini-4-neon',
    String tag = 'chat',
    String? pin,
    bool session = false,
    String channelType = Vendors.googleRest,
  }) async {
    return runAsyncRethrowing(tester, () async {
      final state = AppState();
      await state.refreshDataCache();
      for (final m in [...state.allModels]) {
        await state.deleteModel(m.id!);
      }
      for (final c in [...state.allChannels]) {
        await state.deleteChannel(c.id!);
      }
      final channelId = await state.addChannel(
        LLMChannel(
          displayName: 'Google',
          type: channelType,
          endpoint: channelType == Vendors.googleRest
              ? 'https://generativelanguage.googleapis.com/v1beta'
              : 'https://api.openai.com/v1',
          apiKey: 'k',
        ),
      );
      final id = await state.addModel(
        LLMModel(
          modelId: modelId,
          modelName: modelId,
          tag: tag,
          channelId: channelId,
          activeRoute: route,
          wireProtocol: pin,
          serverSession: session,
        ),
      );
      return (state, state.allModels.firstWhere((m) => m.id == id));
    });
  }

  Future<void> pump(WidgetTester tester, AppState state, LLMModel model) async {
    tester.view.physicalSize = const Size(1400, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: ModelEditDialog(
              l10n: AppLocalizations.of(context)!,
              appState: state,
              model: model,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final sessionRow = find.byWidgetPredicate(
    (w) => w is ModelEditToggleRow && w.title == 'Server-side sessions',
  );

  Finder strip(String label) =>
      find.byWidgetPredicate((w) => w is AppRouteBadge && w.label == label && w.onTap != null);

  Future<LLMModel> save(
    WidgetTester tester,
    AppState state,
    LLMModel model, {
    required bool Function() until,
  }) async {
    await inRealAsyncUntil(tester, () => tester.tap(find.text('Save').last), until: until);
    await tester.pumpAndSettle();
    return runAsyncRethrowing(tester, () async {
      await state.refreshDataCache();
      return state.allModels.firstWhere((m) => m.id == model.id);
    });
  }

  testWidgets('the switch shows on the Interactions route, off by default, and saves', (
    tester,
  ) async {
    final (state, model) = await seed(tester, route: 'gemini-interactions');
    await pump(tester, state, model);

    expect(sessionRow, findsOneWidget);
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isFalse);

    // The behavior card sits at the bottom of the request column.
    await tester.ensureVisible(sessionRow);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: sessionRow, matching: find.byType(AppSwitch)));
    await tester.pumpAndSettle();
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isTrue);

    final saved = await save(
      tester,
      state,
      model,
      until: () => state.allModels.any((m) => m.id == model.id && m.serverSession),
    );
    expect(saved.serverSession, isTrue);

    // Reopens as it was stored.
    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester, state, saved);
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isTrue);
  });

  testWidgets('the switch is absent on generateContent and on a relay', (tester) async {
    final (state, model) = await seed(tester);
    await pump(tester, state, model);
    expect(sessionRow, findsNothing);
  });

  testWidgets('Responses shows provider-specific text and saves the opt-in', (tester) async {
    final (state, model) = await seed(
      tester,
      modelId: 'gpt-5.5',
      channelType: Vendors.openAIResponsesRest,
    );
    await pump(tester, state, model);
    expect(sessionRow, findsOneWidget);
    final row = tester.widget<ModelEditToggleRow>(sessionRow);
    expect(row.value, isFalse);
    expect(row.description, contains('Allow this provider'));
    await tester.ensureVisible(sessionRow);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: sessionRow, matching: find.byType(AppSwitch)));
    await tester.pumpAndSettle();
    final saved = await save(
      tester,
      state,
      model,
      until: () =>
          state.allModels.any((m) => m.id == model.id && m.responsesSessionGrants.isNotEmpty),
    );
    expect(saved.serverSession, isFalse);
    expect(saved.responsesSessionGrants.keys, ['responses']);
    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester, state, saved);
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await runAsyncRethrowing(
      tester,
      () => state.updateChannel(
        saved.channelId!,
        LLMChannel(
          displayName: 'Replacement',
          type: Vendors.openAIResponsesRest,
          endpoint: 'https://replacement.example/v1',
          apiKey: 'k',
        ),
      ),
    );
    await pump(tester, state, saved);
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isFalse);
  });

  testWidgets('switching routes parks the value and restores it on the way back', (tester) async {
    final (state, model) = await seed(tester, route: 'gemini-interactions', session: true);
    await pump(tester, state, model);
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isTrue);

    await tester.tap(strip('Gemini'));
    await tester.pumpAndSettle();
    // The preview names the change; confirming moves off the wire, and the
    // row goes with it.
    expect(find.text('Server-side sessions'), findsWidgets);
    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(sessionRow, findsNothing);

    // Interactions is parked now — tapping it switches at once, value back.
    await tester.tap(strip('Interactions'));
    await tester.pumpAndSettle();
    expect(tester.widget<ModelEditToggleRow>(sessionRow).value, isTrue);

    final saved = await save(
      tester,
      state,
      model,
      until: () => state.allModels.any(
        (m) => m.id == model.id && m.serverSession && (m.routeParams?.contains('gemini') ?? false),
      ),
    );
    expect(saved.serverSession, isTrue);
    expect(saved.activeRoute, 'gemini-interactions');
  });

  testWidgets('an image model pinned to Interactions image gets the switch', (tester) async {
    final (state, model) = await seed(
      tester,
      modelId: 'gemini-nano-banana-3',
      tag: 'image',
      pin: WireProtocol.geminiInteractionsImage.id,
    );
    await pump(tester, state, model);
    expect(sessionRow, findsOneWidget);

    await tester.ensureVisible(sessionRow);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: sessionRow, matching: find.byType(AppSwitch)));
    await tester.pumpAndSettle();
    final saved = await save(
      tester,
      state,
      model,
      until: () => state.allModels.any((m) => m.id == model.id && m.serverSession),
    );
    expect(saved.serverSession, isTrue);
  });
}
