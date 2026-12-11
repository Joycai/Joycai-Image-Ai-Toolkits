import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/google_service_account_auth.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_config_resolver.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_errors.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_model_config.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

import 'google_service_account_key_test.dart' show serviceAccountJson;

LLMModelConfig _config(String channelType, String apiKey) => LLMModelConfig(
  modelId: 'gemini-nano-banana-3',
  channelType: channelType,
  endpoint:
      'https://aiplatform.googleapis.com/v1beta1/projects/p/locations/global/publishers/google',
  apiKey: apiKey,
);

void main() {
  late DateTime now;
  late int mints;

  GoogleServiceAccountAuth build({Object? failWith}) {
    return GoogleServiceAccountAuth(
      clock: () => now,
      minter: (key, client) async {
        mints++;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        if (failWith != null) throw failWith;
        return (token: 'ya29.fake$mints', expiry: now.add(const Duration(hours: 1)));
      },
    );
  }

  setUp(() {
    now = DateTime.utc(2026, 12, 11, 12);
    mints = 0;
  });

  test('exchanges a service account key for an access token on a Vertex channel', () async {
    final auth = build();
    final out = await auth.authorize(_config(Vendors.googleCloudVertex, serviceAccountJson()));
    expect(out.apiKey, 'ya29.fake1');
    expect(out.endpoint, contains('aiplatform.googleapis.com'));
    expect(mints, 1);
  });

  test('leaves ordinary keys and tokens untouched', () async {
    final auth = build();
    final plain = _config(Vendors.googleCloudVertex, 'AQ.api-key');
    expect(identical(await auth.authorize(plain), plain), isTrue);
    final token = _config(Vendors.googleCloudVertex, 'ya29.abc');
    expect(identical(await auth.authorize(token), token), isTrue);
    expect(mints, 0);
  });

  test('leaves other vendors untouched even with a service account document', () async {
    final auth = build();
    final other = _config(Vendors.googleRest, serviceAccountJson());
    expect(identical(await auth.authorize(other), other), isTrue);
    expect(mints, 0);
  });

  test('caches the token and refreshes within five minutes of expiry', () async {
    final auth = build();
    final config = _config(Vendors.googleCloudVertex, serviceAccountJson());
    await auth.authorize(config);
    await auth.authorize(config);
    expect(mints, 1);

    now = now.add(const Duration(minutes: 54));
    expect((await auth.authorize(config)).apiKey, 'ya29.fake1');
    expect(mints, 1);

    now = now.add(const Duration(minutes: 2)); // 56 min: inside the 5 min margin
    expect((await auth.authorize(config)).apiKey, 'ya29.fake2');
    expect(mints, 2);
  });

  test('concurrent callers share one exchange', () async {
    final auth = build();
    final config = _config(Vendors.googleCloudVertex, serviceAccountJson());
    final results = await Future.wait([auth.authorize(config), auth.authorize(config)]);
    expect(mints, 1);
    expect(results.map((c) => c.apiKey).toSet(), {'ya29.fake1'});
  });

  test('an incomplete document is a configuration error', () async {
    final auth = build();
    final config = _config(Vendors.googleCloudVertex, serviceAccountJson(without: ['private_key']));
    await expectLater(
      auth.authorize(config),
      throwsA(
        isA<LLMConfigException>().having(
          (e) => e.kind,
          'kind',
          LLMConfigErrorKind.invalidCredentials,
        ),
      ),
    );
    expect(mints, 0);
  });

  test('exchange failure is a 401 that never echoes the private key', () async {
    final key = serviceAccountJson();
    final auth = build(
      failWith: Exception(
        'bad assertion -----BEGIN PRIVATE KEY-----\nFAKE\n-----END PRIVATE KEY-----',
      ),
    );
    await expectLater(
      auth.authorize(_config(Vendors.googleCloudVertex, key)),
      throwsA(
        isA<LLMApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', isNot(contains('FAKE')))
            .having((e) => e.message, 'message', contains('sa@demo-project')),
      ),
    );
    // A failed exchange is not cached: the next call tries again.
    await expectLater(
      auth.authorize(_config(Vendors.googleCloudVertex, key)),
      throwsA(isA<LLMApiException>()),
    );
    expect(mints, 2);
  });
}
