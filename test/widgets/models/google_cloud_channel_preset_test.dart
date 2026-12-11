import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/platforms.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/channel_provider_presets.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/channel_provider_row.dart';

void main() {
  const express = 'https://aiplatform.googleapis.com/v1beta1/publishers/google';
  const projectGlobal =
      'https://aiplatform.googleapis.com/v1beta1/projects/PROJECT_ID/locations/global/publishers/google';
  const projectRegional =
      'https://us-central1-aiplatform.googleapis.com/v1beta1/projects/my-proj/locations/us-central1/publishers/google';

  test('appended last after volcengine-ark, preserving existing palette indices', () {
    expect(kChannelProviderPresets.last.id, 'google-cloud');
    final before = kChannelProviderPresets[kChannelProviderPresets.length - 2];
    expect(before.id, 'volcengine-ark');
    expect(
      channelPresetIdentityColor(before),
      isNot(channelPresetIdentityColor(kChannelProviderPresets.last)),
    );
  });

  test('exposes express and project variants under one channel type', () {
    final preset = presetForChannelType(Vendors.googleCloudVertex, endpoint: express);
    expect(preset?.id, 'google-cloud');
    expect(preset!.group, ChannelProviderGroup.vendor);
    expect([for (final v in preset.variants) v.id], ['express', 'project']);
    expect(preset.variants.every((v) => v.channelType == Vendors.googleCloudVertex), isTrue);
    expect([for (final v in preset.variants) v.defaultEndpoint], [express, projectGlobal]);
    expect(channelPresetVariantsAreRoutes(preset), isFalse);
  });

  test('variantForChannelType resolves express, exact project, and custom regional project', () {
    final preset = presetForChannelType(Vendors.googleCloudVertex)!;
    expect(
      variantForChannelType(preset, Vendors.googleCloudVertex, endpoint: express)?.id,
      'express',
    );
    expect(
      variantForChannelType(preset, Vendors.googleCloudVertex, endpoint: '$express/')?.id,
      'express',
    );
    expect(
      variantForChannelType(preset, Vendors.googleCloudVertex, endpoint: projectGlobal)?.id,
      'project',
    );
    expect(
      variantForChannelType(preset, Vendors.googleCloudVertex, endpoint: projectRegional)?.id,
      'project',
    );
  });

  test('search aliases cover GCP, Vertex AI, and Chinese terms', () {
    final preset = kChannelProviderPresets.last;
    expect(preset.searchAliases, containsAll(['gcp', 'vertex', 'aiplatform', '谷歌云']));
  });

  test('planned routes resolve to google-cloud platform with gemini primary', () {
    final preset = kChannelProviderPresets.last;
    final routes = plannedChannelRoutes(preset, Vendors.googleCloudVertex, express);
    expect(routes.platform.id, Platforms.googleCloud);
    // Interactions is planned beside generateContent; on an Express endpoint
    // it is refused at request time (no project to build its address from).
    expect(routes.kinds, [RouteKind.gemini, RouteKind.geminiInteractions]);
    expect(routes.primaryAddress, express);
  });
}
