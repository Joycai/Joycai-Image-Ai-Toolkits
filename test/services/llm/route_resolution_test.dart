import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/channel_routes.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_config_resolver.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_routes.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/platforms.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/channel_provider_presets.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/private_data_dir.dart';

/// One request as the server saw it.
typedef Seen = ({String method, String url, String auth, String body});

/// A loopback server that records every request and answers 500, so a
/// dispatcher call sends exactly one request and then fails.
class Recorder {
  late HttpServer server;
  final List<Seen> seen = [];

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final body = await utf8.decoder.bind(req).join();
      seen.add((
        method: req.method,
        url: req.uri.toString(),
        auth:
            '${req.headers.value('authorization')}|${req.headers.value('x-api-key')}|${req.headers.value('x-goog-api-key')}',
        body: body,
      ));
      req.response.statusCode = 500;
      req.response.write('{"error":{"message":"recorded"}}');
      await req.response.close();
    });
  }

  String get host => 'http://127.0.0.1:${server.port}';

  /// Sends one chat turn for [config] and returns what reached the server.
  Future<Seen> chat(LLMModelConfig config) async {
    seen.clear();
    try {
      await LLMDispatcher().generate(config, [LLMMessage(role: LLMRole.user, content: 'hi')]);
    } catch (_) {
      // The 500 is the point.
    }
    expect(seen, hasLength(1), reason: '${config.channelType} ${config.endpoint}');
    return seen.single;
  }

  Future<Seen> send(LLMModelConfig config, List<LLMMessage> history) async {
    seen.clear();
    try {
      await LLMDispatcher().generate(config, history);
    } catch (_) {}
    expect(seen, hasLength(1));
    return seen.single;
  }

  Future<Seen> discover(LLMModelConfig config) async {
    seen.clear();
    try {
      await LLMDispatcher().discoverModels(config);
    } catch (_) {}
    expect(seen, isNotEmpty);
    return seen.first;
  }
}

/// The config every request was built from before routes existed.
LLMModelConfig legacyConfig(String type, String endpoint, String modelId, String? pin) =>
    LLMModelConfig(
      modelId: modelId,
      channelType: type,
      endpoint: endpoint,
      apiKey: 'k',
      tag: 'chat',
      wireProtocol: pin,
    );

/// The config the resolver builds now, through the model's route.
LLMModelConfig routedConfig(LLMChannel channel, LLMModel model) {
  final routed = RoutedChannel.forModel(channel, model);
  expect(routed.missing, isFalse);
  return LLMModelConfig(
    modelId: model.modelId,
    channelType: routed.channelType,
    endpoint: routed.endpoint,
    apiKey: channel.apiKey,
    tag: model.tag,
    wireProtocol: routed.wireProtocol,
    faceBases: routed.faceBases,
  );
}

LLMModel chat(String modelId, {String? pin, String? route}) => LLMModel(
  id: 1,
  modelId: modelId,
  modelName: modelId,
  tag: 'chat',
  wireProtocol: pin,
  activeRoute: route,
);

void main() {
  final rec = Recorder();
  setUpAll(() async {
    // flutter_test answers every real request with a 400 of its own.
    HttpOverrides.global = null;
    await rec.start();
  });
  tearDownAll(() => rec.server.close(force: true));

  test('protocol menu and persisted selection agree with the dispatched request', () async {
    const chat = 'gemini-4-neon';
    const image = 'gemini-nano-banana-3';
    const vertex = '/v1beta1/projects/p/locations/eu';
    const interactions = WireProtocol.geminiInteractions;
    const interactionsImage = WireProtocol.geminiInteractionsImage;
    for (final (vendor, model, base, pin, auto, path, payload) in [
      (
        Vendors.googleRest,
        chat,
        '/v1beta',
        null,
        WireProtocol.geminiChat,
        '/v1beta/models/$chat:generateContent',
        'contents',
      ),
      (
        Vendors.googleRest,
        chat,
        '/v1beta',
        interactions,
        WireProtocol.geminiChat,
        '/alternate/interactions',
        'input',
      ),
      (
        Vendors.officialGoogle,
        image,
        '/v1beta',
        interactionsImage,
        WireProtocol.chatImage,
        '/alternate/interactions',
        'input',
      ),
      (
        Vendors.googleRest,
        image,
        '/v1beta',
        interactions,
        WireProtocol.chatImage,
        '/v1beta/models/$image:generateContent',
        'contents',
      ),
      (
        Vendors.newApiGemini,
        chat,
        '/relay/v1beta',
        interactions,
        WireProtocol.geminiChat,
        '/relay/v1beta/models/$chat:generateContent',
        'contents',
      ),
      (
        Vendors.googleCloudVertex,
        chat,
        '$vertex/publishers/google',
        interactions,
        WireProtocol.geminiChat,
        '$vertex/interactions',
        'input',
      ),
      (
        Vendors.newApiOpenAIResponses,
        'gpt-5.6-sol',
        '/relay/v1',
        null,
        WireProtocol.openaiResponses,
        '/relay/v1/responses',
        'input',
      ),
      (
        Vendors.newApiOpenAIResponses,
        'gpt-5.6-sol',
        '/relay/v1',
        WireProtocol.openaiChat,
        WireProtocol.openaiResponses,
        '/relay/v1/chat/completions',
        'messages',
      ),
    ]) {
      final tag = model == image ? 'image' : 'chat';
      final config = LLMModelConfig(
        channelType: vendor,
        modelId: model,
        tag: tag,
        endpoint: '${rec.host}$base',
        apiKey: 'test',
        wireProtocol: pin?.id,
        faceBases: {if (vendor != Vendors.googleCloudVertex) interactions: '${rec.host}/alternate'},
      );
      final menu = LLMDispatcher.protocolMenu(vendor, model, tag: tag);
      expect(menu.auto, auto, reason: '$vendor $model');
      final effective = menu.options.contains(pin) ? pin : menu.auto;
      expect(
        LLMDispatcher.usesGeminiInteractions(
          channelType: vendor,
          modelId: model,
          tag: tag,
          wireProtocol: pin?.id,
        ),
        effective == interactions || effective == interactionsImage,
      );
      final request = await rec.chat(config);
      expect(Uri.parse(request.url).path, path, reason: '$vendor $model ${pin?.id}');
      expect(jsonDecode(request.body), contains(payload));
    }
  });

  test('Vertex Interactions rejects Express and single-region URLs before sending', () async {
    for (final path in [
      '/v1beta1/publishers/google',
      '/v1beta1/projects/p/locations/us-central1/publishers/google',
    ]) {
      rec.seen.clear();
      final config = legacyConfig(
        Vendors.googleCloudVertex,
        '${rec.host}$path',
        'gemini-4-neon',
        WireProtocol.geminiInteractions.id,
      );
      final history = [LLMMessage(role: LLMRole.user, content: 'hi')];
      await expectLater(LLMDispatcher().generate(config, history), throwsA(isA<LLMApiException>()));
      await expectLater(
        LLMDispatcher().generateStream(config, history).toList(),
        throwsA(isA<LLMApiException>()),
      );
      expect(rec.seen, isEmpty);
    }
  });

  test('promoting Vertex Interactions preserves media and discovery endpoints', () async {
    const classic = '/v1beta1/projects/p/locations/global/publishers/google';
    final routes = ChannelRoutes.legacy(
      Vendors.googleCloudVertex,
      '${rec.host}$classic',
    ).withPrimary(RouteKind.geminiInteractions);
    final channel = LLMChannel(
      displayName: 'Vertex',
      endpoint: routes.primaryAddress,
      apiKey: 'k',
      type: routes.primaryVendorId,
      routes: routes.encode(),
    );
    final media = RoutedChannel.forModel(
      channel,
      LLMModel(modelId: 'gemini-nano-banana-3', modelName: 'NB3', tag: 'image'),
    );
    expect(media.endpoint, '${rec.host}$classic');
    final request = await rec.discover(
      LLMModelConfig(
        modelId: 'discovery',
        channelType: channel.type,
        endpoint: channel.endpoint,
        apiKey: channel.apiKey,
        faceBases: routes.faceBases,
      ),
    );
    // Vertex lists from the host-level Model Garden path whatever the
    // channel's project address (the project-scoped `/models` is a 404).
    expect(request.url, '/v1beta1/publishers/google/models');
  });

  group('every legacy (channel, pin) sends the same request through routes', () {
    test('each preset at its own path, each chat face', () async {
      var checked = 0;
      for (final p in kChannelProviderPresets) {
        final variants = p.hasVariants
            ? [for (final v in p.variants) (v.channelType, v.defaultEndpoint, v.endpointSuffix)]
            : [(p.channelType, p.defaultEndpoint, p.endpointSuffix)];
        for (final (type, preset, suffix) in variants) {
          if (type == Vendors.midjourneyProxy) continue;
          final path = preset == null ? suffix : ChannelRoutes.splitHost(preset).$2;
          final endpoint = '${rec.host}$path';
          final channel = LLMChannel(
            displayName: p.id,
            endpoint: endpoint,
            apiKey: 'k',
            type: type,
          );
          final modelId = type.startsWith('dashscope') ? 'qwen-plus' : 'test-model';
          for (final face in Vendors.byId(type).menuFor(Surface.chat)) {
            // Interactions on a Vertex **Express** endpoint is refused before
            // sending (no project to build the address from), so it sends no
            // request and is not part of this "every face sends one"
            // invariant. The project variant above exercises it for real.
            if (face == WireProtocol.geminiInteractions &&
                endpoint.endsWith('/publishers/google') &&
                !endpoint.contains('/projects/')) {
              continue;
            }
            for (final pin in {null, face.id}) {
              if (pin == null && face != Vendors.byId(type).menuFor(Surface.chat).first) {
                continue;
              }
              final before = await rec.chat(legacyConfig(type, endpoint, modelId, pin));
              final after = await rec.chat(routedConfig(channel, chat(modelId, pin: pin)));
              expect(after, before, reason: '$type pin=$pin');
              checked++;
            }
          }
        }
      }
      expect(checked, greaterThan(25));
    });

    test('discovery on every preset lists from the same address', () async {
      for (final p in kChannelProviderPresets) {
        final type = p.channelType;
        if (type == Vendors.midjourneyProxy) continue;
        final path = p.defaultEndpoint == null
            ? p.endpointSuffix
            : ChannelRoutes.splitHost(p.defaultEndpoint!).$2;
        final endpoint = '${rec.host}$path';
        final channel = LLMChannel(displayName: p.id, endpoint: endpoint, apiKey: 'k', type: type);
        final routed = RoutedChannel.primary(channel);
        final before = await rec.discover(
          LLMModelConfig(modelId: 'discovery', channelType: type, endpoint: endpoint, apiKey: 'k'),
        );
        final after = await rec.discover(
          LLMModelConfig(
            modelId: 'discovery',
            channelType: routed.channelType,
            endpoint: routed.endpoint,
            apiKey: 'k',
            faceBases: routed.faceBases,
          ),
        );
        expect(after, before, reason: type);
      }
    });
  });

  group('a merged relay channel', () {
    late LLMChannel channel;
    setUp(() {
      final routes = ChannelRoutes.create(Platforms.byId(Platforms.newapi), rec.host, [
        RouteKind.chat,
        RouteKind.responses,
        RouteKind.anthropic,
        RouteKind.gemini,
      ]);
      channel = LLMChannel(
        displayName: 'relay',
        endpoint: routes.primaryAddress,
        apiKey: 'k',
        type: routes.primaryVendorId,
        routes: routes.encode(),
      );
    });

    test('each route sends what its own legacy channel sent', () async {
      const legacy = {
        RouteKind.chat: (Vendors.newApiOpenAI, '/v1'),
        RouteKind.responses: (Vendors.newApiOpenAIResponses, '/v1'),
        RouteKind.anthropic: (Vendors.newApiAnthropic, '/v1'),
        RouteKind.gemini: (Vendors.newApiGemini, '/v1beta'),
      };
      for (final MapEntry(key: kind, value: (type, path)) in legacy.entries) {
        final modelId = kind == RouteKind.gemini ? 'gemini-2.5-flash' : 'claude-sonnet-5';
        final before = await rec.chat(legacyConfig(type, '${rec.host}$path', modelId, null));
        final after = await rec.chat(routedConfig(channel, chat(modelId, route: kind.id)));
        expect(after, before, reason: kind.id);
      }
    });

    test('a path the user set is honored for chat and for discovery', () async {
      final routes = RoutedChannel.routesOf(channel)
          .withPath(RouteKind.gemini, '${rec.host}/g/v1beta')
          .withPath(RouteKind.chat, '/api/v1');
      final moved = LLMChannel(
        displayName: 'relay',
        endpoint: routes.primaryAddress,
        apiKey: 'k',
        type: routes.primaryVendorId,
        routes: routes.encode(),
      );
      final g = await rec.chat(routedConfig(moved, chat('gemini-2.5-flash', route: 'gemini')));
      expect(Uri.parse(g.url).path, startsWith('/g/v1beta/models/gemini-2.5-flash'));
      final c = await rec.chat(routedConfig(moved, chat('gpt-5.2')));
      expect(Uri.parse(c.url).path, '/api/v1/chat/completions');
    });
  });

  group('crossing routes mid-conversation', () {
    // Standard 03 §5: replay carriers are protocol-shaped, so a model that
    // moved route reads the old route's carriers as a different model would.
    late LLMChannel channel;
    setUp(() {
      final routes = ChannelRoutes.create(Platforms.byId(Platforms.newapi), rec.host, [
        RouteKind.chat,
        RouteKind.anthropic,
        RouteKind.responses,
      ]);
      channel = LLMChannel(
        displayName: 'relay',
        endpoint: routes.primaryAddress,
        apiKey: 'k',
        type: routes.primaryVendorId,
        routes: routes.encode(),
      );
    });

    const modelId = 'claude-sonnet-5';

    test('an Anthropic thinking block is not sent over Chat Completions', () async {
      final history = [
        LLMMessage(role: LLMRole.user, content: 'hi'),
        LLMMessage(
          role: LLMRole.assistant,
          content: 'hello',
          reasoningContent: 'SECRET-THOUGHT',
          reasoningSignature: 'SIG-123',
          rawThinkingBlocks: [
            {'type': 'thinking', 'thinking': 'SECRET-THOUGHT', 'signature': 'SIG-123'},
          ],
          rawThinkingModelId: modelId,
        ),
        LLMMessage(role: LLMRole.user, content: 'again'),
      ];
      final onChat = await rec.send(routedConfig(channel, chat(modelId, route: 'chat')), history);
      expect(onChat.body, isNot(contains('SIG-123')));
      expect(onChat.body, isNot(contains('SECRET-THOUGHT')));
      final onResponses = await rec.send(
        routedConfig(channel, chat(modelId, route: 'responses')),
        history,
      );
      expect(onResponses.body, isNot(contains('SIG-123')));
    });

    test('a Chat Completions reasoning field is not sent over Anthropic', () async {
      final history = [
        LLMMessage(role: LLMRole.user, content: 'hi'),
        LLMMessage(
          role: LLMRole.assistant,
          content: 'hello',
          reasoningContent: 'SECRET-THOUGHT',
          reasoningFieldName: 'reasoning_content',
          rawThinkingModelId: modelId,
        ),
        LLMMessage(role: LLMRole.user, content: 'again'),
      ];
      final onAnthropic = await rec.send(
        routedConfig(channel, chat(modelId, route: 'anthropic')),
        history,
      );
      expect(onAnthropic.body, isNot(contains('reasoning_content')));
      expect(onAnthropic.body, isNot(contains('SECRET-THOUGHT')));
    });
  });

  group('LLMConfigResolver', () {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    usePrivateDataDir('joycai_route_resolution_test');

    test('resolves the model route, and refuses a route that is gone', () async {
      final db = DatabaseService();
      final routes = ChannelRoutes.create(
        Platforms.byId(Platforms.newapi),
        'https://relay.example.com',
        [RouteKind.chat, RouteKind.gemini],
      );
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'relay',
          type: routes.primaryVendorId,
          endpoint: routes.primaryAddress,
          apiKey: 'k',
          routes: routes.encode(),
        ),
      );
      final onGemini = await db.addModel(
        LLMModel(
          modelId: 'gemini-2.5-flash',
          modelName: 'g',
          tag: 'chat',
          channelId: channelId,
          activeRoute: 'gemini',
        ),
      );
      final onAnthropic = await db.addModel(
        LLMModel(
          modelId: 'claude-sonnet-5',
          modelName: 'c',
          tag: 'chat',
          channelId: channelId,
          activeRoute: 'anthropic',
        ),
      );

      final config = await LLMConfigResolver().resolveConfig(onGemini);
      expect(config.channelType, Vendors.newApiGemini);
      expect(config.endpoint, 'https://relay.example.com/v1beta');
      expect(config.faceBases[WireProtocol.openaiChat], 'https://relay.example.com/v1');

      await expectLater(
        LLMConfigResolver().resolveConfig(onAnthropic),
        throwsA(
          isA<LLMConfigException>().having((e) => e.kind, 'kind', LLMConfigErrorKind.routeNotFound),
        ),
      );
    });
  });
}
