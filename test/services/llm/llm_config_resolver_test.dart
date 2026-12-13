import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/pricing_group.dart';
import 'package:joycai_image_ai_toolkits/models/spec_rate.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/channel_routes.dart';
import 'package:joycai_image_ai_toolkits/services/llm/channel_upload_config.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_config_resolver.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_service.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/model_routes.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/platforms.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();

  group('LLMConfigResolver (Integration-lite)', () {
    // Injected rather than the default service: these tests only need a
    // database of the right shape, and one they own outright cannot contend
    // with a neighbouring test file for the shared file's write lock.
    late DatabaseService db;

    setUp(() async => db = await openTestDatabase());
    tearDown(() async => closeTestDatabase(db));

    test('configuration read volume stays bounded across consecutive video polls', () async {
      final channel = await db.addChannel(
        LLMChannel(
          displayName: 'Relay',
          type: Vendors.openAIRest,
          endpoint: 'https://relay.example/v1',
          apiKey: 'test-key',
        ),
      );
      final feeGroups = [
        for (var i = 0; i < 40; i++) await db.addPricingGroup(PricingGroup(name: 'Group $i')),
      ];
      final models = [
        for (var i = 0; i < 200; i++)
          await db.addModel(
            LLMModel(
              modelId: 'mock-$i',
              modelName: 'Mock $i',
              tag: 'chat',
              channelId: channel,
              feeGroupId: feeGroups.last,
            ),
          ),
      ];
      await db.saveSetting('proxy_enabled', 'true');
      await db.saveSetting('proxy_url', 'http://proxy.example:8080');
      await db.saveSetting('proxy_username', 'test-user');
      await db.saveSetting('proxy_password', 'test-password');
      await db.saveSetting('generation_profile.${models.last}', '');
      await db.saveSetting('unrelated', 'ignored');

      final traced = _QueryTrace(await db.database);
      final tracedDb = DatabaseService.forDatabase(traced);
      final resolver = LLMConfigResolver(database: tracedDb);
      final config = await resolver.resolveConfig(models.last);
      expect(config.id, models.last);
      expect(config.generationProfile, isNull);
      expect(traced.rowCounts, [1, 1, 1, 4, 1]);

      final ticket = await LLMDispatcher().startLongRunning(
        config,
        const [],
        options: {'simulation': true},
      );
      traced.rowCounts.clear();
      final service = LLMService(database: tracedDb);
      for (var i = 0; i < 10; i++) {
        final poll = await service.checkOperation(
          modelIdentifier: models.last,
          operationName: ticket.name,
          operationSurface: ticket.surfaceId,
          origin: ticket.origin,
        );
        expect(poll.status['done'], isTrue);
      }
      expect(traced.rowCounts, hasLength(50));
      expect(traced.rowCounts.fold(0, (sum, rows) => sum + rows), 80);
    });

    test('the same resolver observes config changes and deletion immediately', () async {
      LLMChannel channel(String key) => LLMChannel(
        displayName: 'Relay',
        type: Vendors.openAIRest,
        endpoint: 'https://relay.example/v1',
        apiKey: key,
      );
      final channelId = await db.addChannel(channel('old-key'));
      final feeGroupId = await db.addPricingGroup(PricingGroup(name: 'Price', inputPrice: 1));
      final id = await db.addModel(
        LLMModel(
          modelId: 'test-custom',
          modelName: 'Custom',
          tag: 'chat',
          channelId: channelId,
          feeGroupId: feeGroupId,
        ),
      );
      final resolver = LLMConfigResolver(database: db);
      final initial = await resolver.resolveConfig(id);
      expect(initial.apiKey, 'old-key');
      expect(initial.inputFee, 1);
      expect(initial.proxyEnabled, isFalse);
      expect(initial.proxyPassword, isNull);

      await db.updateChannel(channelId, channel('new-key'));
      await db.updatePricingGroup(feeGroupId, PricingGroup(name: 'Price', inputPrice: 2));
      await db.saveSetting('proxy_enabled', 'true');
      await db.saveSetting('proxy_url', 'https://proxy.example');
      await db.saveSetting('proxy_username', 'user');
      await db.saveSetting('proxy_password', 'first-password');
      final updated = await resolver.resolveConfig(id);
      expect(updated.apiKey, 'new-key');
      expect(updated.inputFee, 2);
      expect(updated.proxyEnabled, isTrue);
      expect(updated.proxyUrl, 'https://proxy.example');
      expect(updated.proxyUsername, 'user');
      expect(updated.proxyPassword, 'first-password');

      await db.saveSetting('proxy_enabled', 'false');
      await db.saveSetting('proxy_password', 'second-password');
      await db.deletePricingGroup(feeGroupId);
      final disabled = await resolver.resolveConfig(id);
      expect(disabled.pricingKnown, isFalse);
      expect(disabled.proxyEnabled, isFalse);
      expect(disabled.proxyPassword, 'second-password');

      await db.deleteModel(id);
      await expectLater(
        resolver.resolveConfig(id),
        throwsA(
          isA<LLMConfigException>().having((e) => e.kind, 'kind', LLMConfigErrorKind.modelNotFound),
        ),
      );
    });

    test('independent upload credentials survive database normalization and resolution', () async {
      const endpoint = 'https://token-plan.cn-beijing.maas.aliyuncs.com/api/v1';
      final routes = ChannelRoutes.resolve('dashscope-native', endpoint, null).withUploadConfig(
        const ChannelUploadConfig(
          tokenPlan: true,
          endpoint: 'https://dashscope.aliyuncs.com/api/v1',
          apiKey: 'upload-only',
        ),
      );
      final id = await db.addChannel(
        LLMChannel(
          displayName: 'Plan',
          type: routes.primaryVendorId,
          endpoint: routes.primaryAddress,
          apiKey: 'plan-only',
          routes: routes.encode(),
        ),
      );
      final model = await db.addModel(
        LLMModel(modelId: 'wan3.0-video', modelName: 'Wan', tag: 'video', channelId: id),
      );
      final config = await LLMConfigResolver(database: db).resolveConfig(model);
      expect(config.apiKey, 'plan-only');
      expect(config.uploadConfig!.apiKey, 'upload-only');
      expect(config.uploadConfig!.tokenPlan, isTrue);
    });

    test('should resolve config from database', () async {
      // Setup mock data in the in-memory DB
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'Test Channel',
          type: 'openai-api',
          endpoint: 'https://test.com',
          apiKey: 'key-123',
        ),
      );

      final pricingGroupId = await db.addPricingGroup(
        PricingGroup(name: 'Test Pricing', billingMode: 'token', inputPrice: 0.5, outputPrice: 1.0),
      );

      final modelPk = await db.addModel(
        LLMModel(
          modelId: 'test-model-1',
          modelName: 'Test Model',
          tag: 'chat',
          channelId: channelId,
          feeGroupId: pricingGroupId,
        ),
      );

      final resolver = LLMConfigResolver(database: db);
      final config = await resolver.resolveConfig(modelPk);

      expect(config.modelId, 'test-model-1');
      expect(config.endpoint, 'https://test.com');
      expect(config.inputFee, 0.5);
      expect(config.outputFee, 1.0);
      // The group left the cache rate unset, so cache hits bill as plain input.
      expect(config.cacheInputFee, isNull);
      expect(config.effectiveCacheInputFee, 0.5);
    });

    test('the server-side session switch reaches the config on the Interactions route', () async {
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'Google',
          type: Vendors.googleRest,
          endpoint: 'https://generativelanguage.googleapis.com/v1beta',
          apiKey: 'k',
        ),
      );
      final modelPk = await db.addModel(
        LLMModel(
          modelId: 'gemini-4-neon',
          modelName: 'Neon',
          tag: 'chat',
          channelId: channelId,
          activeRoute: 'gemini-interactions',
          serverSession: true,
        ),
      );
      final config = await LLMConfigResolver(database: db).resolveConfig(modelPk);
      expect(config.wireProtocol, WireProtocol.geminiInteractions.id);
      expect(config.serverSession, isTrue);

      // Off is the default every other row keeps.
      final plainPk = await db.addModel(
        LLMModel(
          modelId: 'gemini-4-carbon',
          modelName: 'Carbon',
          tag: 'chat',
          channelId: channelId,
        ),
      );
      final plain = await LLMConfigResolver(database: db).resolveConfig(plainPk);
      expect(plain.serverSession, isFalse);
    });

    test('Responses storage requires a grant for the current endpoint and credential', () async {
      LLMChannel channel(String host, String credential) => LLMChannel(
        displayName: 'Relay',
        type: Vendors.openAIResponsesRest,
        endpoint: 'https://$host/v1',
        apiKey: credential,
      );
      final channelId = await db.addChannel(channel('first.example', 'key-one'));
      LLMModel model({String? grant, String? parkedGrant, bool interactions = false}) => LLMModel(
        modelId: 'gpt-5.5',
        modelName: 'GPT',
        tag: 'chat',
        channelId: channelId,
        serverSession: interactions,
        responsesSessionGrants: {RouteKind.responses.id: ?grant, RouteKind.chat.id: ?parkedGrant},
      );
      final modelId = await db.addModel(model(interactions: true));
      final resolver = LLMConfigResolver(database: db);
      expect((await resolver.resolveConfig(modelId)).serverSession, isFalse);
      final missingRoute = await db.addModel(
        LLMModel(
          modelId: 'fallback-candidate',
          modelName: 'Fallback candidate',
          tag: 'chat',
          channelId: channelId,
          activeRoute: RouteKind.geminiInteractions.id,
          serverSession: true,
        ),
      );
      await expectLater(
        resolver.resolveConfig(missingRoute),
        throwsA(
          isA<LLMConfigException>().having((e) => e.kind, 'kind', LLMConfigErrorKind.routeNotFound),
        ),
      );
      await db.deleteModel(missingRoute);
      final first = (await db.getChannel(channelId))!;
      final grant = RoutedChannel.forModel(first, model()).responsesGrantFor(first, model());
      expect(grant, isNotNull);
      await db.updateModel(modelId, model(parkedGrant: grant));
      expect((await resolver.resolveConfig(modelId)).serverSession, isFalse);
      await db.updateModel(modelId, model(grant: grant, parkedGrant: 'other-grant'));
      expect((await db.getModels()).single.responsesSessionGrants, {
        RouteKind.responses.id: grant,
        RouteKind.chat.id: 'other-grant',
      });
      expect((await resolver.resolveConfig(modelId)).serverSession, isTrue);
      await db.updateChannel(channelId, channel('first.example', 'key-one'));
      expect((await resolver.resolveConfig(modelId)).serverSession, isTrue);

      await db.updateChannel(channelId, channel('first.example', 'key-two'));
      expect((await resolver.resolveConfig(modelId)).serverSession, isFalse);
      await db.updateChannel(channelId, channel('second.example', 'key-one'));
      // Saving an editor that still held the old grant cannot restore the opt-in.
      await db.updateModel(modelId, model(grant: grant));
      expect((await resolver.resolveConfig(modelId)).serverSession, isFalse);

      await db.updateChannel(channelId, channel('first.example', 'key-one'));
      expect((await resolver.resolveConfig(modelId)).serverSession, isFalse);
      final restored = (await db.getChannel(channelId))!;
      expect(
        restored.responsesRevisionForRoute(RouteKind.responses.id),
        greaterThan(first.responsesRevisionForRoute(RouteKind.responses.id)),
      );
      final freshGrant = RoutedChannel.forModel(
        restored,
        model(),
      ).responsesGrantFor(restored, model());
      await db.updateModel(modelId, model(grant: freshGrant));
      expect((await resolver.resolveConfig(modelId)).serverSession, isTrue);
    });

    test('alternate base edits advance the connection revision without a Responses base', () async {
      final routes = ChannelRoutes.create(
        Platforms.byId(Platforms.newapi),
        'https://relay.example',
        [RouteKind.gemini, RouteKind.chat],
      );
      LLMChannel channel(String alternate) {
        final document = routes.withPath(RouteKind.chat, alternate);
        return LLMChannel(
          displayName: 'Relay',
          type: document.primaryVendorId,
          endpoint: document.primaryAddress,
          apiKey: 'key',
          routes: document.encode(),
        );
      }

      final channelId = await db.addChannel(channel('/alternate-a'));
      Future<int> revision(RouteKind route) async =>
          (await db.getChannel(channelId))!.responsesRevisionForRoute(route.id);
      final original = await revision(RouteKind.chat);
      final unrelated = await revision(RouteKind.gemini);
      await db.updateChannel(channelId, channel('/alternate-b'));
      expect(await revision(RouteKind.chat), original + 1);
      await db.updateChannel(channelId, channel('/alternate-a'));
      expect(await revision(RouteKind.chat), original + 2);
      expect(await revision(RouteKind.gemini), unrelated);
    });

    test('resolves a configured cache rate, keeping 0.0 distinct from unset', () async {
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'Cache Channel',
          type: 'openai-api',
          endpoint: 'https://cache.test',
          apiKey: 'key-cache',
        ),
      );

      final freeCacheGroup = await db.addPricingGroup(
        PricingGroup(
          name: 'Free Cache',
          billingMode: 'token',
          inputPrice: 2.0,
          cacheInputPrice: 0.0,
          outputPrice: 8.0,
        ),
      );
      final discountGroup = await db.addPricingGroup(
        PricingGroup(
          name: 'Discounted Cache',
          billingMode: 'token',
          inputPrice: 2.0,
          cacheInputPrice: 0.25,
          outputPrice: 8.0,
        ),
      );

      Future<void> expectCacheFee(int groupId, String modelId, double expected) async {
        final modelPk = await db.addModel(
          LLMModel(
            modelId: modelId,
            modelName: modelId,
            tag: 'chat',
            channelId: channelId,
            feeGroupId: groupId,
          ),
        );
        final config = await LLMConfigResolver(database: db).resolveConfig(modelPk);
        expect(config.effectiveCacheInputFee, expected);
      }

      // An explicit 0.0 must survive the round trip as a real free-cache rate
      // and not decay into "unset", which would bill it at the input price.
      await expectCacheFee(freeCacheGroup, 'free-cache-model', 0.0);
      await expectCacheFee(discountGroup, 'discount-cache-model', 0.25);
    });

    test('a spec group\'s input-image rate reaches the config', () async {
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'Ark',
          type: 'openai-api',
          endpoint: 'https://ark.test',
          apiKey: 'key-ark',
        ),
      );
      final groupId = await db.addPricingGroup(
        PricingGroup(
          name: 'Seedream pro',
          billingMode: 'spec',
          inputUnitPrice: 0.02,
          inputFreeUnits: 1,
        ),
      );
      final modelPk = await db.addModel(
        LLMModel(
          modelId: 'doubao-seedream-5-0-pro',
          modelName: 'Seedream pro',
          tag: 'image',
          channelId: channelId,
          feeGroupId: groupId,
        ),
      );

      final config = await LLMConfigResolver(database: db).resolveConfig(modelPk);

      expect(config.inputUnitFee, 0.02);
      expect(config.inputFreeUnits, 1);
    });

    test('a per-second and a request group\'s input-image rate reach the config; a token group\'s does not', () async {
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'xAI',
          type: 'xai-api',
          endpoint: 'https://api.x.ai/v1',
          apiKey: 'key-xai',
        ),
      );
      Future<LLMModelConfig> configOf(PricingGroup group) async {
        final groupId = await db.addPricingGroup(group);
        final modelPk = await db.addModel(
          LLMModel(
            modelId: 'grok-imagine-video-1.5-${group.name}',
            modelName: group.name,
            tag: 'video',
            channelId: channelId,
            feeGroupId: groupId,
          ),
        );
        return LLMConfigResolver(database: db).resolveConfig(modelPk);
      }

      final perSecond = await configOf(
        PricingGroup(
          name: 'sec',
          billingMode: 'spec',
          outputUnit: OutputUnit.second,
          inputUnitPrice: 0.01,
        ),
      );
      final perRequest = await configOf(
        PricingGroup(
          name: 'req',
          billingMode: 'request',
          requestPrice: 0.08,
          inputUnitPrice: 0.01,
          inputFreeUnits: 1,
        ),
      );
      final token = await configOf(
        PricingGroup(name: 'tok', billingMode: 'token', inputUnitPrice: 0.01),
      );

      expect(perSecond.inputUnitFee, 0.01);
      expect(perRequest.inputUnitFee, 0.01);
      expect(perRequest.inputFreeUnits, 1);
      expect(token.inputUnitFee, 0.0, reason: 'a token group never charges inputs');
      expect(token.inputFreeUnits, 0);
    });

    test('deleting a channel deletes its models without leaving orphans', () async {
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'Disposable Channel',
          type: 'openai-api-rest',
          endpoint: 'https://disposable.com/v1',
          apiKey: 'key-xyz',
        ),
      );
      await db.addModel(
        LLMModel(modelId: 'doomed-model', modelName: 'Doomed', tag: 'image', channelId: channelId),
      );

      expect((await db.getModels()).where((m) => m.channelId == channelId), isNotEmpty);

      await db.deleteChannel(channelId);

      final remaining = await db.getModels();
      // The model must be gone — not merely orphaned (channel_id == null), which
      // is what previously leaked a "ghost" channel into the workbench selector.
      expect(remaining.where((m) => m.modelId == 'doomed-model'), isEmpty);
      expect(remaining.where((m) => m.channelId == null), isEmpty);
    });

    test('a missing model is a typed config error, not a bare Exception', () async {
      await expectLater(
        LLMConfigResolver(database: db).resolveConfig(987654),
        throwsA(
          isA<LLMConfigException>().having((e) => e.kind, 'kind', LLMConfigErrorKind.modelNotFound),
        ),
      );
    });

    test('a keyed channel saved without a key fails before any request', () async {
      final channelId = await db.addChannel(
        LLMChannel(
          displayName: 'Keyless Relay',
          type: 'openai-api-rest',
          endpoint: 'https://keyless.test/v1',
          apiKey: '',
        ),
      );
      final modelPk = await db.addModel(
        LLMModel(modelId: 'keyless-model', modelName: 'Keyless', tag: 'chat', channelId: channelId),
      );
      await expectLater(
        LLMConfigResolver(database: db).resolveConfig(modelPk),
        throwsA(
          isA<LLMConfigException>()
              .having((e) => e.kind, 'kind', LLMConfigErrorKind.missingApiKey)
              .having((e) => e.message, 'message', contains('Keyless Relay')),
        ),
      );
    });
  });

  // B8: a channel saved without an API key used to send a keyless request and
  // surface the provider's bare 401. The resolver now refuses it up front with
  // a typed error naming the channel — except for vendors that declare they
  // work keyless (standard 11 §D39).
  group('LLMConfigResolver.requireApiKey', () {
    test('a keyed vendor with no key is a typed config error naming the channel', () {
      expect(
        () => LLMConfigResolver.requireApiKey(
          channelType: Vendors.openAIRest,
          apiKey: '',
          channelName: 'My Relay',
          modelId: 'gpt-4o',
        ),
        throwsA(
          isA<LLMConfigException>()
              .having((e) => e.kind, 'kind', LLMConfigErrorKind.missingApiKey)
              .having((e) => e.message, 'message', contains('My Relay')),
        ),
      );
    });

    test('a whitespace-only key counts as missing', () {
      expect(
        () => LLMConfigResolver.requireApiKey(
          channelType: Vendors.anthropicRest,
          apiKey: '   ',
          channelName: 'Claude',
          modelId: 'claude-sonnet-4-5',
        ),
        throwsA(isA<LLMConfigException>()),
      );
    });

    test('keyless local runtimes are allowed through', () {
      for (final type in [Vendors.ollama, Vendors.lmStudio, Vendors.minimaxH3Base]) {
        expect(
          () => LLMConfigResolver.requireApiKey(
            channelType: type,
            apiKey: '',
            channelName: 'local',
            modelId: 'llama3',
          ),
          returnsNormally,
          reason: type,
        );
      }
    });

    test('a present key passes', () {
      expect(
        () => LLMConfigResolver.requireApiKey(
          channelType: Vendors.openAIRest,
          apiKey: 'sk-x',
          channelName: 'c',
          modelId: 'm',
        ),
        returnsNormally,
      );
    });

    test('config errors are never retried', () {
      expect(
        LLMService.isRetryable(
          const LLMConfigException(LLMConfigErrorKind.missingApiKey, 'no key'),
        ),
        isFalse,
      );
    });
  });
}

class _QueryTrace implements Database {
  _QueryTrace(this._delegate);

  final Database _delegate;
  final rowCounts = <int>[];

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final result = await _delegate.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    rowCounts.add(result.length);
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
