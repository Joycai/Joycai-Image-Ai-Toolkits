import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

void main() {
  group('Google Cloud vendor and a service account document as key', () {
    const doc = '{"type":"service_account","private_key":"SECRET","client_email":"a@b"}';
    const endpoint =
        'https://aiplatform.googleapis.com/v1/projects/p/locations/global/publishers/google';

    test('never puts the document on the wire', () {
      final vendor = Vendors.byId(Vendors.googleCloudVertex);
      final headers = vendor.headers(doc, endpoint);
      expect(headers.keys, ['Content-Type']);
      expect(vendor.downloadHeaders(doc), isEmpty);
    });

    test('a minted token still goes out as Bearer', () {
      final vendor = Vendors.byId(Vendors.googleCloudVertex);
      expect(vendor.headers('ya29.x', endpoint)['Authorization'], 'Bearer ya29.x');
    });
  });

  group('VendorProfile.headers (Gemini family auth)', () {
    const key = 'AIza-test-key';

    test('always sends the API key in x-goog-api-key', () {
      final headers = Vendors.byId(Vendors.googleRest)
          .headers(key, 'https://generativelanguage.googleapis.com/v1beta');
      expect(headers['x-goog-api-key'], key);
      expect(headers['Content-Type'], 'application/json');
    });

    test('official Google host never receives Authorization: Bearer (the 401 cause)', () {
      // Regression: google-genai-rest pointed at the official endpoint used to
      // also send `Authorization: Bearer <key>`, which Google rejects with 401.
      final headers = Vendors.byId(Vendors.googleRest)
          .headers(key, 'https://generativelanguage.googleapis.com/v1beta');
      expect(headers.containsKey('Authorization'), isFalse);
      expect(headers['x-goog-api-key'], key);
    });

    test('official-google-genai-api vendor never sends Authorization', () {
      final headers = Vendors.byId(Vendors.officialGoogle)
          .headers(key, 'https://generativelanguage.googleapis.com/v1beta');
      expect(headers.containsKey('Authorization'), isFalse);
      expect(headers['x-goog-api-key'], key);
    });

    test('third-party relay still receives bearer token for compatibility', () {
      final headers = Vendors.byId(Vendors.googleRest)
          .headers(key, 'https://api.yyds168.net/v1beta');
      expect(headers['Authorization'], 'Bearer $key');
      expect(headers['x-goog-api-key'], key);
    });

    test('any *.googleapis.com host is treated as official', () {
      final headers = Vendors.byId(Vendors.googleRest)
          .headers(key, 'https://us-central1-aiplatform.googleapis.com/v1');
      expect(headers.containsKey('Authorization'), isFalse);
    });

    test('newapi-gemini uses bearer token only (no x-goog-api-key)', () {
      // New API's Gemini format authenticates like OpenAI and rejects the
      // x-goog-api-key header; it must receive Authorization: Bearer alone.
      final headers = Vendors.byId(Vendors.newApiGemini)
          .headers(key, 'https://my-newapi-host.com/v1beta');
      expect(headers['Authorization'], 'Bearer $key');
      expect(headers.containsKey('x-goog-api-key'), isFalse);
      expect(headers['Content-Type'], 'application/json');
    });
  });

  group('VendorProfile.decorateUrl (Gemini family key parameter)', () {
    const key = 'AIza-test-key';

    test('adds key query parameter matching Google docs', () {
      final url = Vendors.byId(Vendors.officialGoogle).decorateUrl(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent',
        ),
        key,
      );
      expect(url.queryParameters['key'], key);
      expect(url.path, endsWith(':generateContent'));
    });

    test('preserves existing query parameters (e.g. alt=sse for streaming)', () {
      final url = Vendors.byId(Vendors.officialGoogle).decorateUrl(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/m:streamGenerateContent?alt=sse',
        ),
        key,
      );
      expect(url.queryParameters['alt'], 'sse');
      expect(url.queryParameters['key'], key);
    });

    test('leaves the URL untouched when the key is empty', () {
      final original = Uri.parse('https://example.com/v1beta/models');
      expect(Vendors.byId(Vendors.officialGoogle).decorateUrl(original, ''), original);
    });

    test('newapi-gemini never leaks the key into the query string', () {
      final original = Uri.parse('https://my-newapi-host.com/v1beta/models');
      final url = Vendors.byId(Vendors.newApiGemini).decorateUrl(original, key);
      expect(url.queryParameters.containsKey('key'), isFalse);
      expect(url, original);
    });

    test('openai vendors never put the key in the query string', () {
      final original = Uri.parse('https://api.openai.com/v1/models');
      expect(Vendors.byId(Vendors.openAIRest).decorateUrl(original, key), original);
    });
  });
}
