import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/models/image_processing.dart';
import 'package:joycai_image_ai_toolkits/screens/workbench/image_processing/image_processing_workspace.dart';
import 'package:joycai_image_ai_toolkits/services/media/image_processing_workspace_service.dart';
import 'package:joycai_image_ai_toolkits/state/image_processing_state.dart';
import 'package:joycai_image_ai_toolkits/widgets/ui/app_button.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late ImageProcessingState state;
  final pixels = img.encodePng(img.Image(width: 4, height: 3));
  const models = [
    ImageProcessingModel(
      id: 1,
      model: 'Nano Banana 3',
      channel: 'Studio',
      modes: {ImageProcessingMode.cutout, ImageProcessingMode.layers},
    ),
    ImageProcessingModel(
      id: 2,
      model: 'Nano Banana 3',
      channel: 'Vertex',
      modes: {ImageProcessingMode.cutout},
    ),
  ];

  setUp(() async {
    state = ImageProcessingState(_Stub(pixels));
    await state.addSource('sample.png');
  });
  tearDown(() => state.dispose());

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
          body: ImageProcessingWorkspace(state: state, models: options),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(AppButton, label);

  testWidgets('model selection and a rejected candidate never change the current image', (
    tester,
  ) async {
    state.setName(0, 'Plant');
    await mount(tester, models);
    expect(find.text('Nano Banana 3 · Studio'), findsOneWidget);
    await tester.tap(find.text('Nano Banana 3 · Studio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nano Banana 3 · Vertex').last);
    await tester.pumpAndSettle();
    expect(state.chosenModel, 2);
    await tester.tap(find.text('Layers'));
    await tester.pumpAndSettle();
    expect(find.text('Nano Banana 3 · Studio'), findsOneWidget);
    expect(find.text('Nano Banana 3 · Vertex'), findsNothing);
    await tester.tap(find.text('Segment'));
    await tester.pumpAndSettle();
    expect(find.text('No compatible model'), findsOneWidget);
    await tester.tap(find.text('Cutout'));
    await tester.pumpAndSettle();
    expect(find.text('Nano Banana 3 · Vertex'), findsOneWidget);
    await tester.tap(button('Start processing'));
    await tester.pumpAndSettle();
    expect(state.draft.results.single.version, 1);
    await tester.tap(button('Rerun item'));
    await tester.pumpAndSettle();
    expect(find.text('Compare versions'), findsOneWidget);
    await tester.tap(button('Generate candidate'));
    await tester.pumpAndSettle();
    expect(state.candidates.single.version, 2);
    expect(state.draft.results.single.version, 1);
    await tester.tap(button('Close'));
    await tester.pumpAndSettle();
    expect(state.draft.results.single.version, 1);
    expect(state.candidates, isEmpty);
    await tester.tap(button('Rerun item'));
    await tester.pumpAndSettle();
    await tester.tap(button('Generate candidate'));
    await tester.pumpAndSettle();
    await tester.tap(button('Adopt candidate'));
    await tester.pumpAndSettle();
    expect(state.draft.results.single.version, 2);
  });

  testWidgets('no compatible model leaves results viewable but blocks reruns', (tester) async {
    state.setName(0, 'Plant');
    await state.run(1);
    await mount(tester, []);
    expect(find.text('No compatible model'), findsOneWidget);
    expect(tester.widget<AppButton>(button('Rerun item')).onPressed, isNull);
    expect(tester.widget<AppButton>(button('Rerun all')).onPressed, isNull);
    expect(tester.widget<AppButton>(button('Save PNG')).onPressed, isNotNull);
  });
}

class _Stub extends ImageProcessingService {
  _Stub(this.bytes)
    : super(request: (_, _, _, _) => throw StateError('Unexpected network request'));
  final Uint8List bytes;

  @override
  Future<ImageProcessingSource> loadSource(String path) async =>
      ImageProcessingSource(path: path, name: path, width: 4, height: 3, png: bytes);

  @override
  Future<Uint8List> process({
    required ImageProcessingSource source,
    required ImageProcessingTarget target,
    required int modelId,
    required bool Function() cancelled,
    String correction = '',
  }) async => bytes;
}
