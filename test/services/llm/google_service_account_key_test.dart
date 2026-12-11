import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/google_service_account_key.dart';

String serviceAccountJson({
  Map<String, Object?> overrides = const {},
  List<String> without = const [],
}) {
  final doc = <String, Object?>{
    'type': 'service_account',
    'project_id': 'demo-project',
    'private_key_id': 'abc123',
    'private_key': '-----BEGIN PRIVATE KEY-----\nFAKE\n-----END PRIVATE KEY-----\n',
    'client_email': 'sa@demo-project.iam.gserviceaccount.com',
    ...overrides,
  };
  for (final k in without) {
    doc.remove(k);
  }
  return const JsonEncoder.withIndent('  ').convert(doc);
}

void main() {
  group('GoogleServiceAccountKey', () {
    test('parses a complete key', () {
      final key = GoogleServiceAccountKey.tryParse(serviceAccountJson())!;
      expect(key.clientEmail, 'sa@demo-project.iam.gserviceaccount.com');
      expect(key.privateKeyId, 'abc123');
      expect(key.projectId, 'demo-project');
      expect(key.cacheKey, 'sa@demo-project.iam.gserviceaccount.com|abc123');
      // Compact form is one line and round-trips.
      expect(key.compactJson.contains('\n'), isFalse);
      expect(GoogleServiceAccountKey.tryParse(key.compactJson), isNotNull);
    });

    test('missing project_id is allowed', () {
      final key = GoogleServiceAccountKey.tryParse(serviceAccountJson(without: ['project_id']));
      expect(key, isNotNull);
      expect(key!.projectId, '');
    });

    test('rejects incomplete or foreign documents', () {
      expect(
        GoogleServiceAccountKey.tryParse(serviceAccountJson(without: ['private_key'])),
        isNull,
      );
      expect(
        GoogleServiceAccountKey.tryParse(serviceAccountJson(without: ['client_email'])),
        isNull,
      );
      expect(
        GoogleServiceAccountKey.tryParse(serviceAccountJson(without: ['private_key_id'])),
        isNull,
      );
      expect(
        GoogleServiceAccountKey.tryParse(
          serviceAccountJson(overrides: {'type': 'authorized_user'}),
        ),
        isNull,
      );
      expect(GoogleServiceAccountKey.tryParse('not json'), isNull);
      expect(GoogleServiceAccountKey.tryParse('ya29.token'), isNull);
      expect(GoogleServiceAccountKey.tryParse('AIza-key'), isNull);
      expect(GoogleServiceAccountKey.tryParse('[1,2]'), isNull);
    });

    test('looks() recognises a document, valid or not', () {
      expect(GoogleServiceAccountKey.looks(serviceAccountJson()), isTrue);
      expect(GoogleServiceAccountKey.looks(serviceAccountJson(without: ['private_key'])), isTrue);
      expect(GoogleServiceAccountKey.looks('  ${serviceAccountJson()}'), isTrue);
      expect(GoogleServiceAccountKey.looks('{"client_email":"a@b","private_key":"x"}'), isTrue);
      expect(GoogleServiceAccountKey.looks('ya29.token'), isFalse);
      expect(GoogleServiceAccountKey.looks('AIza-key'), isFalse);
      expect(GoogleServiceAccountKey.looks(''), isFalse);
    });
  });
}
