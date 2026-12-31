// Screenshots of the model editor: its layout bands, the new-model form, the
// protocol selector and the relay states. See docs/ui-screenshot-harness.md.
//
//   flutter test test/screenshots
//   flutter test test/screenshots/app_screens_model_editor_test.dart

@Tags(<String>['screenshots'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/state/app_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_edit_controls/model_edit_menu_field.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_edit_dialog.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_protocol_section.dart';
import 'package:material_ui/material_ui.dart';

import 'harness/fixture_env.dart';
import 'harness/shoot.dart';
import 'harness/suite.dart';

void main() {
  late FixtureEnv env;
  setUpScreenSuite((FixtureEnv e) => env = e);

  // The model editor (spec D2 13a / 13b / 13c). One dialog in two layouts —
  // a single column below 1100 and two panes with a summary card above it —
  // decided by the window, so it takes one shot per band. `newModel` is 13b:
  // the empty form, whose footer states why Save is unavailable.
  //
  // GPT-5 Chat rather than whichever model the screen opens on: it is the
  // fixture's only OpenAI-format model, and the reasoning-effort field — the
  // one control the protocol family adds or removes — exists nowhere else.
  for (final (String sizeLabel, bool newModel, Brightness brightness)
      in const <(String, bool, Brightness)>[
        ('desktop', false, Brightness.light),
        ('desktop', false, Brightness.dark),
        ('desktop', true, Brightness.light),
        ('ipad', false, Brightness.light),
        ('ipad', false, Brightness.dark),
        ('tablet', false, Brightness.light),
        ('tablet', false, Brightness.dark),
        ('mobile', false, Brightness.dark),
        ('mobile', false, Brightness.light),
      ]) {
    testWidgets('modelEditor @ $sizeLabel ${brightness.name}${newModel ? ' new' : ''}', (
      WidgetTester tester,
    ) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.models,
        size: kShotSizes.firstWhere((ShotSize s) => s.label == sizeLabel),
        brightness: brightness,
        suffix: newModel ? 'editorNew' : 'editor',
        after: (WidgetTester tester) async {
          await _openEditor(tester, '中转 · OpenAI 兼容', newModel ? null : 'gpt-5-chat');
        },
      );
    });
  }

  // The protocol selector (spec D2 18a state ③): the one dialog state the
  // GPT-5 shot cannot show, because only the DashScope fixture channel has a
  // menu longer than one entry. wan2.7-image is seeded pinned to the async
  // task, so this frame carries the selector, the dimmed streaming toggle
  // and the queue note in one shot.
  for (final Brightness brightness in const <Brightness>[Brightness.light, Brightness.dark]) {
    testWidgets('modelEditor protocol @ desktop ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.models,
        size: kShotSizes.firstWhere((ShotSize s) => s.label == 'desktop'),
        brightness: brightness,
        suffix: 'editorProtocol',
        after: (WidgetTester tester) async {
          await _openEditor(tester, '阿里云百炼', 'wan2.7-image');
        },
      );
    });
  }

  // P2: the server-side session switch exists only on the Interactions wire.
  // Open the Google chat model, move it to the Interactions route (the strip
  // previews, then confirms), and photograph the behavior card carrying the
  // switch — desktop both brightnesses, mobile for the narrow column.
  for (final (String sizeLabel, Brightness brightness) in const <(String, Brightness)>[
    ('desktop', Brightness.light),
    ('desktop', Brightness.dark),
    ('mobile', Brightness.light),
    ('mobile', Brightness.dark),
  ]) {
    testWidgets('modelEditor session @ $sizeLabel ${brightness.name}', (WidgetTester tester) async {
      await shoot(
        tester,
        env: env,
        screen: AppScreen.models,
        size: kShotSizes.firstWhere((ShotSize s) => s.label == sizeLabel),
        brightness: brightness,
        suffix: 'editorSession',
        after: (WidgetTester tester) async {
          await _openEditor(tester, 'Google AI Studio', 'gemini-2.5-flash');
          // Route labels also occur behind the modal barrier.
          Finder inEditor(String label) =>
              find.descendant(of: find.byType(ModelEditDialog), matching: find.text(label)).first;
          for (final label in ['互动接口', '切换']) {
            final action = inEditor(label);
            // The phone's fixed glass bar covers a top-aligned route badge.
            await Scrollable.ensureVisible(tester.element(action), alignment: 0.5);
            await settle(tester);
            await tester.tap(action.hitTestable());
            await settle(tester);
          }
          await tester.ensureVisible(inEditor('服务端会话'));
          await settle(tester);
        },
      );
    });
  }

  // Spec D2a: the relay states of the same editor. Each shot opens one seeded
  // model — see fixture_seed for why each exists — and photographs it at the
  // sizes and brightnesses its frame is about.
  for (final _EditorShot shot in _editorShots) {
    for (final String sizeLabel in shot.sizes) {
      for (final Brightness brightness in shot.brightnesses) {
        testWidgets('modelEditor ${shot.suffix} @ $sizeLabel ${brightness.name}', (
          WidgetTester tester,
        ) async {
          await shoot(
            tester,
            env: env,
            screen: AppScreen.models,
            size: kShotSizes.firstWhere((ShotSize s) => s.label == sizeLabel),
            brightness: brightness,
            suffix: shot.suffix,
            after: (WidgetTester tester) async {
              await _openEditor(tester, shot.channel, shot.modelId);
              if (sizeLabel == 'mobile') {
                final section = find.byType(ModelProtocolSection);
                await Scrollable.ensureVisible(tester.element(section), alignment: 0.5);
                await settle(tester);
              }
              if (shot.suffix == 'editorGeminiNative') {
                final section = find.byType(ModelProtocolSection);
                final field = find.descendant(
                  of: section,
                  matching: find.byType(ModelEditMenuField<String>),
                );
                await Scrollable.ensureVisible(tester.element(field), alignment: 0.5);
                await settle(tester);
                await tester.tap(field);
                await settle(tester);
              }
            },
          );
        });
      }
    }
  }
}

/// A phone channel header is just text in a lazy list. Tapping it by label
/// can hit the floating dock instead. Open the same route as ModelsScreen,
/// selecting by channel and ID because names and IDs can both repeat.
Future<void> _openEditor(WidgetTester tester, String channelName, String? modelId) async {
  final state = AppState();
  final channel = state.allChannels.singleWhere((c) => c.displayName == channelName);
  final model = modelId == null
      ? null
      : state.allModels.singleWhere((m) => m.channelId == channel.id && m.modelId == modelId);
  final context = tester.element(find.byType(Scaffold).first);
  await actInRealAsync(tester, () async {
    unawaited(
      showDialog<void>(
        context: context,
        useSafeArea: false,
        builder: (context) => ModelEditDialog(
          l10n: AppLocalizations.of(context)!,
          appState: state,
          model: model,
          preChannelId: model == null ? channel.id : null,
        ),
      ),
    );
  });
  // A missing or mismatched editor is a broken fixture, not a usable PNG.
  tester.element(
    find.byWidgetPredicate(
      (widget) =>
          widget is ModelEditDialog &&
          widget.model == model &&
          (model != null || widget.preChannelId == channel.id),
    ),
  );
}

/// One D2a editor frame: which seeded model to open, from which channel.
class _EditorShot {
  const _EditorShot(
    this.suffix,
    this.channel,
    this.modelId, {
    this.sizes = const <String>['desktop'],
    this.brightnesses = const <Brightness>[Brightness.light],
  });

  final String suffix;
  final String channel;
  final String modelId;
  final List<String> sizes;
  final List<Brightness> brightnesses;
}

const List<_EditorShot> _editorShots = <_EditorShot>[
  _EditorShot(
    'editorGeminiNative',
    '中转 · OpenAI 兼容',
    'nano-banana-pro',
    sizes: ['mobile', 'tablet', 'ipad', 'desktop'],
    brightnesses: [Brightness.light, Brightness.dark],
  ),
  // 20b / 20i / 20j: unrecognized image model on auto — the unrecognized
  // sentence and the neutral parameter row.
  _EditorShot(
    'editorRelayAuto',
    '中转 · OpenAI 兼容',
    'nano-banana-pro',
    sizes: <String>['desktop', 'mobile'],
    brightnesses: <Brightness>[Brightness.light, Brightness.dark],
  ),
  // 20c / 20i / 20j: pinned to the Images API — tinted field and row, the
  // ignored streaming toggle, 「改回自动」.
  _EditorShot(
    'editorRelayPinned',
    '中转 · OpenAI 兼容',
    'img-fast',
    sizes: <String>['desktop', 'mobile'],
    brightnesses: <Brightness>[Brightness.light, Brightness.dark],
  ),
  // 20d: one route for an unrecognized video model — the read-only line.
  _EditorShot('editorRelayVideo', '中转 · OpenAI 兼容', 'my-sora'),
  // 20e: a video model on a channel with no video endpoint — the notice.
  _EditorShot('editorNoSurface', 'Claude 格式中转', 'my-video'),
];
