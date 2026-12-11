import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/l10n/app_localizations.dart';
import 'package:joycai_image_ai_toolkits/l10n/localizations_delegates.dart';
import 'package:joycai_image_ai_toolkits/screens/models/widgets/vertex_credential_panel.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/google_service_account_key.dart';
import 'package:material_ui/material_ui.dart';

/// `vertex-channel-dialog` prototype: Express key vs service account, with the
/// imported credential previewed and every secret masked.
void main() {
  const secretKey = 'SUPERSECRETPRIVATEKEYBODY0123456789';
  final doc = jsonEncode({
    'type': 'service_account',
    'project_id': 'gen-lang-client-0758577997',
    'private_key_id': '3fcfed08a77c9b1d2e4f5a6b7c8d9e0f1a2b3c4d',
    'private_key': '-----BEGIN PRIVATE KEY-----\n$secretKey\n-----END PRIVATE KEY-----\n',
    'client_email': 'vertex-runner@gen-lang-client-0758577997.iam.gserviceaccount.com',
  });

  group('GoogleServiceAccountKey masks', () {
    final key = GoogleServiceAccountKey.tryParse(doc)!;

    test('hide the middle of every identifier and never the private key', () {
      expect(key.maskedEmail, startsWith('ver•••••@'));
      expect(key.maskedEmail, isNot(contains('runner')));
      expect(key.maskedProjectId, 'gen-lang••••••••7997');
      expect(key.maskedPrivateKeyId, '3fcf••••••••3c4d');
      for (final shown in [key.maskedEmail, key.maskedProjectId, key.maskedPrivateKeyId]) {
        expect(shown, isNot(contains(secretKey)));
      }
    });

    test('describe the document without exposing the key', () {
      expect(key.privateKeyPemValid, isTrue);
      expect(key.emailIsIamServiceAccount, isTrue);
      expect(key.tokenUriIsGoogle, isTrue);
      expect(key.tokenUri, 'https://oauth2.googleapis.com/token');
      expect(key.universeDomain, 'googleapis.com');
    });

    test('a key without its PEM envelope is flagged', () {
      final bad = GoogleServiceAccountKey.tryParse(
        jsonEncode({...jsonDecode(doc) as Map, 'private_key': 'not-a-pem'}),
      )!;
      expect(bad.privateKeyPemValid, isFalse);
    });
  });

  group('VertexCredentialPanel', () {
    Future<TextEditingController> pump(WidgetTester tester, String initial) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      final controller = TextEditingController(text: initial);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: VertexCredentialPanel(keyController: controller, onChanged: () {}),
            ),
          ),
        ),
      );
      return controller;
    }

    testWidgets('an empty key opens on Express and says how the key was read', (tester) async {
      await pump(tester, 'AQ.Ab8RN6K3demo');
      expect(find.textContaining('Express credential'), findsOneWidget);
      expect(find.text('Express key (AQ.)'), findsOneWidget);
      expect(find.text('Imported credential'), findsNothing);
    });

    testWidgets('a stored service account opens on the masked preview', (tester) async {
      await pump(tester, doc);
      expect(find.text('Imported credential'), findsOneWidget);
      expect(
        find.text('ver•••••@gen-lang-client-0758577997.iam.gserviceaccount.com'),
        findsOneWidget,
      );
      expect(find.textContaining('vertex-runner'), findsNothing);
      expect(find.textContaining(secretKey), findsNothing);

      // Showing is per field and reversible.
      await tester.tap(find.text('Show').at(1));
      await tester.pump();
      expect(find.textContaining('vertex-runner'), findsOneWidget);
    });

    testWidgets('switching modes keeps what each side held', (tester) async {
      final controller = await pump(tester, doc);
      await tester.tap(find.text('Express · API key'));
      await tester.pump();
      expect(controller.text, isEmpty);
      controller.text = 'AIzaSyDemo';
      await tester.tap(find.text('Service account · OAuth'));
      await tester.pump();
      expect(controller.text, doc);
      await tester.tap(find.text('Express · API key'));
      await tester.pump();
      expect(controller.text, 'AIzaSyDemo');
    });

    testWidgets('removing the credential returns to the import prompt', (tester) async {
      final controller = await pump(tester, doc);
      await tester.tap(find.text('Remove'));
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(find.text('Choose JSON file…'), findsOneWidget);
    });
  });
}
