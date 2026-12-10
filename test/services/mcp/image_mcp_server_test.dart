import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:joycai_image_ai_toolkits/models/llm_channel.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/task_repository.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_preferences.dart';
import 'package:joycai_image_ai_toolkits/services/llm/generation/generation_schema.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';
import 'package:joycai_image_ai_toolkits/services/mcp/image_mcp_server.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/generation_submission_service.dart';
import 'package:joycai_image_ai_toolkits/services/tasks/task_queue_service.dart';
import 'package:mcp_dart/mcp_dart.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late DatabaseService db;
  late TaskQueueService queue;
  late Directory files;
  late HttpServer provider;
  late ImageMcpServer server;
  late GenerationSubmissionService generation;
  late McpClient client;
  late int channel;
  late int modelId;
  final png = img.encodePng(img.Image(width: 3, height: 2));
  final layerPng = img.encodePng(
    img.Image(width: 2, height: 2, numChannels: 4)..setPixelRgba(0, 0, 230, 40, 40, 120),
  );
  const videoBytes = [0, 0, 0, 12, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6f, 0x6d];
  var calls = <String>[];
  var bodies = <String>[];
  var upstreamStatus = 200;
  var partialFailure = false;
  Completer<void>? hold;
  Completer<void>? videoDownloadsReady;
  var videoDownloads = 0;

  Future<McpClient> connect({McpProtocol protocol = McpProtocol.stable}) async {
    final client = McpClient(
      const Implementation(name: 'test-agent', version: '1'),
      options: McpClientOptions(protocol: protocol),
    );
    await client.connect(
      StreamableHttpClientTransport(
        Uri.parse('http://127.0.0.1:${server.port}/mcp'),
        opts: const StreamableHttpClientTransportOptions(
          requestInit: {
            'headers': {'Authorization': 'Bearer test-token'},
          },
        ),
      ),
    );
    return client;
  }

  Future<CallToolResult> call(String name, [Map<String, dynamic> args = const {}]) =>
      client.callTool(CallToolRequest(name: name, arguments: args));

  Future<Map<String, dynamic>> finish(String id) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      final result = (await call('get_generation', {'taskId': id})).structuredContent!;
      if (!['pending', 'processing'].contains(result['status'])) return result;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    throw StateError('Generation did not reach a terminal state');
  }

  setUp(() async {
    HttpOverrides.global = null;
    db = await openTestDatabase();
    files = await Directory.systemTemp.createTemp('joycai_mcp_test_');
    files = Directory(await files.resolveSymbolicLinks());
    calls = [];
    bodies = [];
    upstreamStatus = 200;
    hold = null;
    videoDownloadsReady = null;
    videoDownloads = 0;
    partialFailure = false;
    provider = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    provider.listen((request) async {
      if (request.uri.path.startsWith('/v1/videos')) {
        calls.add(request.uri.path);
        if (request.uri.path.endsWith('/content')) {
          request.response.headers.contentType = ContentType('video', 'mp4');
          request.response.add(videoBytes);
          if (videoDownloadsReady case final ready?) {
            final upstreamId = request.uri.pathSegments[2];
            request.response.add([upstreamId.endsWith('_first') ? 1 : 2]);
            if (++videoDownloads == 2) ready.complete();
            await ready.future;
          }
        } else {
          var upstreamId = 'video_fixture';
          if (request.method == 'POST') {
            bodies.add(await const Utf8Decoder(allowMalformed: true).bind(request).join());
            if (videoDownloadsReady != null) {
              upstreamId = bodies.last.contains('First clip') ? 'video_first' : 'video_second';
            }
          }
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({'id': upstreamId, if (request.method == 'GET') 'status': 'completed'}),
          );
        }
        await request.response.close();
        return;
      }
      if (request.method == 'GET') {
        request.response.headers.contentType = ContentType('image', 'png');
        request.response.add(png);
        await request.response.close();
        return;
      }

      calls.add(request.uri.path);
      bodies.add(await const Utf8Decoder(allowMalformed: true).bind(request).join());

      if (request.uri.path == '/api/v3/images/generations' && !partialFailure) {
        final payload = jsonDecode(bodies.last) as Map;
        final data = payload['layer_decomposition'] == true
            ? [
                {
                  'b64_json': base64Encode(layerPng),
                  'z_index': 2,
                  'name': 'Bird',
                  'description': 'Foreground bird',
                  'bounding_box': {
                    'absolute': [1, 0, 3, 2],
                  },
                },
                {'b64_json': base64Encode(png), 'z_index': 0},
              ]
            : [
                {'b64_json': base64Encode(layerPng)},
              ];
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'data': data}));
        await request.response.close();
        return;
      }

      if (partialFailure) {
        request.response.headers.contentType = ContentType('text', 'event-stream');
        request.response.write(
          'data: ${jsonEncode({'type': 'image_generation.partial_succeeded', 'image_index': 0, 'url': 'http://127.0.0.1:${provider.port}/output.png'})}\n\n',
        );
        request.response.write(
          'data: ${jsonEncode({
            'error': {'code': 'InternalServiceError', 'message': 'late failure'},
          })}\n\n',
        );
        await request.response.close();
        return;
      }
      await hold?.future;
      request.response.statusCode = upstreamStatus;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(
          upstreamStatus == 200
              ? {
                  'data': [
                    {'b64_json': base64Encode(png)},
                  ],
                }
              : {
                  'error': {
                    'message':
                        'Rejected secret-provider-key https://upstream.test?key=secret '
                        '${base64Encode(utf8.encode('secret-provider-key'))}',
                  },
                },
        ),
      );
      await request.response.close();
    });
    await db.saveSetting('output_directory', files.path);
    await db.saveSetting('workbench_use_stream', 'false');
    channel = await db.addChannel(
      LLMChannel(
        displayName: 'Fake provider',
        endpoint: 'http://127.0.0.1:${provider.port}/v1',
        apiKey: 'secret-provider-key',
        type: 'openai-api-rest',
      ),
    );
    modelId = await db.addModel(
      LLMModel(modelId: 'gpt-image-1', modelName: 'Image model', tag: 'image', channelId: channel),
    );
    queue = TaskQueueService(database: db);
    await queue.ready;
    generation = GenerationSubmissionService(
      queue: queue,
      database: db,
      allowedRoots: () => [files.path],
      stagingRoot: '${files.path}/staged',
    );
    server = ImageMcpServer(generation: generation);
    await server.start(port: 0, token: 'test-token');
    client = await connect();
  });

  test('video discovery, first frame, durable replay and chunked output through MCP', () async {
    final outputDirectory = await Directory(p.join(files.path, 'video-results')).create();
    final outputAlias = await Link(p.join(files.path, 'output-alias')).create(outputDirectory.path);
    addTearDown(outputAlias.delete);
    await db.saveSetting('output_directory', outputAlias.path);
    final videoId = await db.addModel(
      LLMModel(modelId: 'sora-2', modelName: 'Video model', tag: 'video', channelId: channel),
    );
    final videoModels = await call('list_models', {'mediaType': 'video'});
    expect(
      (videoModels.structuredContent!['models'] as List).single,
      containsPair('modelId', videoId),
    );
    final images = await call('list_models');
    expect((images.structuredContent!['models'] as List).single, containsPair('modelId', modelId));
    final schema = await call('get_model_schema', {'modelId': videoId});
    expect(schema.structuredContent!['operations'], containsAll(['text-to-video', 'first-frame']));
    final frame = await File(p.join(files.path, 'first.png')).writeAsBytes(png);
    final args = {
      'requestId': 'video-first-frame',
      'modelId': videoId,
      'prompt': 'Animate the scene',
      'references': [
        {'role': 'firstFrame', 'path': frame.path},
      ],
    };
    final invalid = await call('generate_video', {
      ...args,
      'references': [
        {'role': 'lastFrame', 'path': frame.path},
      ],
    });
    expect(invalid.isError, true);
    expect(invalid.structuredContent!['error'], containsPair('code', 'unsupportedLastFrame'));
    expect(calls, isEmpty);

    final submitted = await call('generate_video', args);
    expect(submitted.isError, false, reason: '${submitted.content}');
    final id = submitted.structuredContent!['taskId'] as String;
    final result = await finish(id);
    expect(result['status'], 'completed', reason: '$result');
    expect(result['operation'], 'firstFrame');
    final stagedFrame = (await TaskRepository(db: db).getTask(id))!.imagePaths.single;
    expect(stagedFrame, isNot(frame.path));
    expect(await File(stagedFrame).readAsBytes(), png);
    expect(calls, ['/v1/videos', '/v1/videos/video_fixture', '/v1/videos/video_fixture/content']);
    expect(bodies.single, contains('name="input_reference"'));
    final videoOutput = (result['outputs'] as List).single as Map;
    expect(videoOutput['mimeType'], 'video/mp4');
    expect(videoOutput['available'], true);
    expect(p.dirname(videoOutput['path'] as String), outputDirectory.path);
    expect((await call('generate_video', args)).structuredContent!['taskId'], id);
    expect(
      (await call(
        'generate_image',
        Map.of(args)..remove('references'),
      )).structuredContent!['error'],
      containsPair('code', 'requestConflict'),
    );
    expect(calls.where((path) => path == '/v1/videos'), hasLength(1));

    final output = {'taskId': id, 'outputId': 0};
    final first = (await call('read_generation_video', {
      ...output,
      'length': 5,
    })).structuredContent!;
    expect(first['nextOffset'], 5);
    final rest = (await call('read_generation_video', {...output, 'offset': 5})).structuredContent!;
    expect(rest, isNot(contains('nextOffset')));
    expect([
      ...base64Decode(first['data'] as String),
      ...base64Decode(rest['data'] as String),
    ], videoBytes);
    expect(
      (await call('read_generation_image', output)).structuredContent!['error'],
      containsPair('code', 'wrongMediaType'),
    );
  });

  test('image discovery retains configured models across the image protocol families', () async {
    const representatives = [
      (Vendors.openAIRest, 'gpt-image-2', null),
      (Vendors.openAIRest, 'relay-image-alias', WireProtocol.openaiImages),
      (Vendors.newApiOpenAI, 'gemini-2.5-flash-image', WireProtocol.chatImage),
      (Vendors.newApiOpenAIResponses, 'gpt-image-2', WireProtocol.chatImage),
      (Vendors.googleRest, 'gemini-2.5-flash-image', WireProtocol.geminiImage),
      (Vendors.googleRest, 'imagen-4.0-generate-001', null),
      (Vendors.xaiApi, 'grok-imagine-image', null),
      (Vendors.dashscopeNative, 'qwen-image-3.0', null),
      (Vendors.dashscopeNative, 'wan2.7-image-pro', WireProtocol.dashscopeImagesAsync),
      (Vendors.dashscopeNative, 'z-image-turbo', null),
      (Vendors.volcengineArk, 'doubao-seedream-5.0-pro', null),
      (Vendors.minimax, 'image-01', null),
      (Vendors.midjourneyProxy, 'midjourney', null),
      (Vendors.midjourneyProxy, 'custom-image-alias', null),
    ];
    final expected = <int, String>{};
    for (final (vendor, name, protocol) in representatives) {
      final channel = await db.addChannel(
        LLMChannel(
          displayName: vendor,
          endpoint: 'http://127.0.0.1:${provider.port}/v1',
          apiKey: 'secret-provider-key',
          type: vendor,
        ),
      );
      final id = await db.addModel(
        LLMModel(
          modelId: name,
          modelName: name,
          tag: 'image',
          channelId: channel,
          wireProtocol: protocol?.id,
        ),
      );
      expected[id] = name;
    }
    final list = (await call('list_models')).structuredContent!['models'] as List;
    for (final entry in expected.entries) {
      final row = list.whereType<Map>().singleWhere((row) => row['modelId'] == entry.key);
      expect(row['ready'], true, reason: '${entry.value}: $row');
      final schema = await call('get_model_schema', {'modelId': entry.key});
      expect(
        schema.structuredContent!['operations'],
        contains('text-to-image'),
        reason: entry.value,
      );
    }
    expect(calls, isEmpty);
  });

  test('concurrent video jobs keep their own output bytes and paths', () async {
    final ready = videoDownloadsReady = Completer<void>();
    addTearDown(() {
      if (!ready.isCompleted) ready.complete();
    });
    queue.updateConcurrency(2);
    final videoId = await db.addModel(
      LLMModel(modelId: 'sora-2', modelName: 'Video model', tag: 'video', channelId: channel),
    );
    final submitted = await Future.wait([
      for (final prompt in ['First clip', 'Second clip'])
        call('generate_video', {'requestId': prompt, 'modelId': videoId, 'prompt': prompt}),
    ]);
    final paths = <String>{};
    for (final (index, response) in submitted.indexed) {
      expect(response.isError, false, reason: '${response.content}');
      final id = response.structuredContent!['taskId'] as String;
      final result = await finish(id);
      expect(result['status'], 'completed', reason: '$result');
      final output = (result['outputs'] as List).single as Map;
      final path = output['path'] as String;
      expect(paths.add(path), true, reason: 'Each task needs its own output file');
      expect(await File(path).readAsBytes(), [...videoBytes, index + 1]);
      final read = await call('read_generation_video', {'taskId': id, 'outputId': 0});
      expect(base64Decode(read.structuredContent!['data'] as String), [...videoBytes, index + 1]);
    }
  });

  test('NB3 advertises upscale with its source and prompt constraints', () async {
    final google = await db.addChannel(
      LLMChannel(
        displayName: 'Google',
        endpoint: 'https://generativelanguage.googleapis.com/v1beta',
        apiKey: 'test-key',
        type: Vendors.officialGoogle,
      ),
    );
    final nb3 = await db.addModel(
      LLMModel(modelId: 'gemini-nano-banana-3', modelName: 'NB3', tag: 'image', channelId: google),
    );
    final schema = (await call('get_model_schema', {'modelId': nb3})).structuredContent!;
    expect(schema['operations'], contains('upscale'));
    final constraints = (schema['imageTaskConstraints'] as Map)['upscale'] as Map;
    expect(constraints['minReferenceCount'], 1);
    expect(constraints['maxReferenceCount'], 14);
    expect(constraints['promptRequired'], false);
  });

  test('NB3 upscale drops an MCP prompt before snapshotting the task', () async {
    final google = await db.addChannel(
      LLMChannel(
        displayName: 'Google',
        endpoint: 'http://127.0.0.1:${provider.port}/v1beta',
        apiKey: 'test-key',
        type: Vendors.officialGoogle,
      ),
    );
    final nb3 = await db.addModel(
      LLMModel(modelId: 'gemini-nano-banana-3', modelName: 'NB3', tag: 'image', channelId: google),
    );
    final source = await File(p.join(files.path, 'source.png')).writeAsBytes(png);
    final submitted = await call('generate_image', {
      'requestId': 'upscale',
      'modelId': nb3,
      'prompt': 'An unused prompt',
      'parameters': {
        'imageTask': {'kind': 'choice', 'value': 'upscale'},
      },
      'references': [
        {'path': source.path},
      ],
    });
    expect(submitted.isError, false, reason: '${submitted.content}');
    final id = submitted.structuredContent!['taskId'] as String;
    await finish(id);
    expect(bodies.single, isNot(contains('An unused prompt')));
  });

  test('Seedream decomposes a source and edits a returned transparent layer over MCP', () async {
    final ark = await db.addChannel(
      LLMChannel(
        displayName: 'Ark',
        endpoint: 'http://127.0.0.1:${provider.port}/api/v3',
        apiKey: 'test-key',
        type: Vendors.volcengineArk,
      ),
    );
    final pro = await db.addModel(
      LLMModel(modelId: 'doubao-seedream-5.0-pro', modelName: 'Pro', tag: 'image', channelId: ark),
    );
    final schema = (await call('get_model_schema', {'modelId': pro})).structuredContent!;
    expect(schema['operations'], containsAll(['layers', 'transparent']));
    final modes = (schema['parameters'] as List).whereType<Map>().singleWhere(
      (p) => p['key'] == 'imageTask',
    );
    expect(modes['choices'], contains(equals({'kind': 'choice', 'value': 'transparent'})));
    final source = await File(p.join(files.path, 'source.png')).writeAsBytes(png);
    const layers = {
      'imageTask': {'kind': 'choice', 'value': 'layers'},
    };
    const edit = {
      'imageTask': {'kind': 'choice', 'value': 'transparent'},
    };
    final split = {
      'requestId': 'split',
      'modelId': pro,
      'parameters': layers,
      'references': [
        {'path': source.path},
      ],
    };
    for (final (args, error) in [
      (Map.of(split)..remove('references'), 'singleSourceRequired'),
      ({...split, 'modelId': modelId}, 'invalidParameter'),
      ({...split, 'prompt': 'Recolor', 'parameters': edit}, 'alphaSourceRequired'),
      ({...split, 'parameters': edit}, 'promptRequired'),
    ]) {
      final invalid = await call('generate_image', args);
      expect(invalid.structuredContent!['error'], containsPair('code', error));
    }
    expect(calls, isEmpty);

    final started = await call('generate_image', split);
    expect(started.isError, false, reason: '${started.content}');
    final taskId = started.structuredContent!['taskId'] as String;
    final decomposed = await finish(taskId);
    expect(decomposed['status'], 'completed', reason: '$decomposed');
    expect(decomposed['operation'], 'layers');
    expect(jsonDecode(bodies.first), containsPair('layer_decomposition', true));
    expect(jsonDecode(bodies.first), isNot(contains('prompt')));

    final [base as Map, bird as Map] = decomposed['outputs'] as List;
    expect(base['layer'], containsPair('isBase', true));
    expect(bird['layer'], containsPair('zIndex', 2));
    expect(bird['layer'], containsPair('boundingBox', equals([1, 0, 3, 2])));
    expect(bird['layer'], containsPair('name', 'Bird'));
    expect(bird['layer']['setId'], base['layer']['setId']);
    final reference = {'taskId': taskId, 'outputId': bird['outputId']};
    final preview = await call('read_generation_image', reference);
    final image = preview.content.whereType<ImageContent>().single;
    expect(image.mimeType, 'image/png');
    expect(img.decodePng(base64Decode(image.data))!.getPixel(0, 0).a, 120);

    final edited = await call('generate_image', {
      'requestId': 'edit-layer',
      'modelId': pro,
      'prompt': 'Make the bird blue',
      'parameters': edit,
      'references': [reference],
    });
    expect(edited.isError, false, reason: '${edited.content}');
    final output = await finish(edited.structuredContent!['taskId'] as String);
    expect(output['status'], 'completed', reason: '$output');
    expect(output['operation'], 'transparent');
    final sent = jsonDecode(bodies.last) as Map;
    expect(sent['background'], 'transparent');
    expect(sent['output_format'], 'png');
    expect(sent['image'], 'data:image/png;base64,${base64Encode(layerPng)}');
    final original = await call('read_generation_image', {
      'taskId': output['taskId'],
      'outputId': 0,
      'preview': false,
    });
    expect(base64Decode(original.content.whereType<ImageContent>().single.data), layerPng);
    expect((await call('generate_image', split)).structuredContent!['taskId'], taskId);
    expect(calls, ['/api/v3/images/generations', '/api/v3/images/generations']);
  });

  tearDown(() async {
    if (hold != null && !hold!.isCompleted) hold!.complete();
    for (final task in queue.queue) {
      await queue.cancelTask(task.id);
    }
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (queue.runningCount > 0 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await client.close();
    await server.stop();
    queue.dispose();
    await provider.close(force: true);
    // Flush queued SQLite writes before closing the injected connection.
    await (await db.database).rawQuery('SELECT 1');
    await closeTestDatabase(db);
    await files.delete(recursive: true);
  });

  test(
    'real MCP discovery, text generation, polling, image/resource reads and reconnect',
    () async {
      final tools = await client.listTools();
      expect(
        tools.tools.map((t) => t.name),
        containsAll(['generate_image', 'get_generation', 'read_generation_image']),
      );
      final models = await call('list_models');
      expect(jsonEncode(models.structuredContent), isNot(contains('secret-provider-key')));
      final schema = await call('get_model_schema', {'modelId': modelId});
      expect(schema.structuredContent!['parameters'], isNotEmpty);
      final args = {
        'requestId': 'text-1',
        'modelId': modelId,
        'prompt': 'A blue bird',
        'parameters': {
          'quality': {'kind': 'choice', 'value': 'high'},
        },
      };
      final submitted = await call('generate_image', args);
      expect(submitted.isError, false, reason: '${submitted.content}');
      final id = submitted.structuredContent!['taskId'] as String;
      final result = await finish(id);
      expect(result['status'], 'completed', reason: '$result');
      expect(calls, ['/v1/images/generations']);
      expect(jsonDecode(bodies.single)['quality'], 'high');
      final output = (result['outputs'] as List).single as Map;
      expect(await File(output['path'] as String).readAsBytes(), png);
      final read = await call('read_generation_image', {'taskId': id, 'outputId': 0});
      expect(read.content.whereType<ImageContent>().single.mimeType, 'image/jpeg');
      Future<void> checkOriginal() async {
        final original = await call('read_generation_image', {
          'taskId': id,
          'outputId': 0,
          'preview': false,
        });
        expect(original.isError, false);
        final image = original.content.whereType<ImageContent>().single;
        expect(image.mimeType, 'image/png');
        expect(base64Decode(image.data), png);
        expect(original.structuredContent, {
          'taskId': id,
          'outputId': 0,
          'width': 3,
          'height': 2,
          'mimeType': 'image/png',
          'preview': false,
        });
      }

      await checkOriginal();
      final resource = await client.readResource(ReadResourceRequest(uri: output['uri'] as String));
      expect(base64Decode((resource.contents.single as BlobResourceContents).blob), png);
      await client.close();
      client = await connect(protocol: McpProtocol.legacy);
      await checkOriginal();
      final duplicate = await call('generate_image', args);
      expect(duplicate.structuredContent!['taskId'], id);
      expect(calls.length, 1);
      final conflict = await call('generate_image', {...args, 'prompt': 'Different'});
      expect(conflict.structuredContent!['error']['code'], 'requestConflict');
      await queue.removeTask(id);
      final removed = await call('generate_image', args);
      expect(removed.isError, true);
      expect(calls.length, 1, reason: 'Deleting history must not buy another generation');
    },
  );

  test(
    'multi-megabyte originals survive tool and resource serialization in both protocols',
    () async {
      final submitted = await call('generate_image', {
        'requestId': 'large-original',
        'modelId': modelId,
        'prompt': 'A blue bird',
      });
      final id = submitted.structuredContent!['taskId'] as String;
      final result = await finish(id);
      final output = (result['outputs'] as List).single as Map;
      // Uncompressed PNG keeps this deterministic and large without a binary fixture.
      // mcp_dart 2.4.3 overflowed its base64-validation regexp on real 6.65 MiB PNGs.
      final largePng = img.encodePng(img.Image(width: 1536, height: 1536), level: 0);
      expect(largePng.length, greaterThan(6 * 1024 * 1024));
      await File(output['path'] as String).writeAsBytes(largePng);
      final encoded = base64Encode(largePng);
      for (final protocol in [McpProtocol.stable, McpProtocol.legacy]) {
        await client.close();
        client = await connect(protocol: protocol);
        final original = await call('read_generation_image', {
          'taskId': id,
          'outputId': 0,
          'preview': false,
        });
        expect(original.isError, false);
        final image = original.content.whereType<ImageContent>().single;
        expect(image.mimeType, 'image/png');
        expect(image.data == encoded, isTrue, reason: 'Original bytes must be preserved');
        final resource = await client.readResource(
          ReadResourceRequest(uri: output['uri'] as String),
        );
        expect((resource.contents.single as BlobResourceContents).blob == encoded, isTrue);
      }
    },
  );

  test('reference input uses image edits and immutable staged bytes', () async {
    final source = File('${files.path}/reference.png');
    await source.writeAsBytes(png);
    final submitted = await call('generate_image', {
      'requestId': 'edit-1',
      'modelId': modelId,
      'prompt': 'Make the bird red',
      'references': [
        {'path': source.path},
      ],
    });
    expect(submitted.isError, false, reason: '${submitted.content}');
    final id = submitted.structuredContent!['taskId'] as String;
    final task = await generation.task(id);
    expect(task.imagePaths.single, isNot(source.path));
    expect(await File(task.imagePaths.single).readAsBytes(), png);
    await source.delete();
    final result = await finish(id);
    expect(result['status'], 'completed', reason: '$result');
    expect(calls, ['/v1/images/edits']);
    expect(result['operation'], 'editImage');
  });

  test(
    'invalid parameters, video and outside/symlink references fail before provider call',
    () async {
      final invalid = await call('generate_image', {
        'requestId': 'bad-1',
        'modelId': modelId,
        'prompt': 'test',
        'parameters': {
          'invented': {'kind': 'choice', 'value': 'high'},
        },
      });
      expect(invalid.structuredContent!['error']['code'], 'invalidParameter');
      final outside = await File(
        p.join(files.parent.path, 'mcp-outside-${p.basename(files.path)}.png'),
      ).writeAsBytes(png);
      addTearDown(outside.delete);
      await Link('${files.path}/escape.png').create(outside.path);
      final denied = await call('generate_image', {
        'requestId': 'bad-2',
        'modelId': modelId,
        'prompt': 'test',
        'references': [
          {'path': '${files.path}/escape.png'},
        ],
      });
      expect(denied.structuredContent!['error']['code'], 'referenceNotAllowed');
      final original = (await db.getModels()).single;
      final video = await db.addModel(
        LLMModel(
          modelId: 'sora-2',
          modelName: 'Video',
          tag: 'video',
          channelId: original.channelId,
        ),
      );
      final rejected = await call('generate_image', {
        'requestId': 'video',
        'modelId': video,
        'prompt': 'test',
      });
      expect(rejected.structuredContent!['error']['code'], 'unsupportedModel');
      expect(calls, isEmpty);
    },
  );

  test('provider errors are durable and do not disclose credentials', () async {
    upstreamStatus = 401;
    final response = await call('generate_image', {
      'requestId': 'error-1',
      'modelId': modelId,
      'prompt': 'test',
    });
    final id = response.structuredContent!['taskId'] as String;
    final failed = await finish(id);
    expect(failed['status'], 'failed');
    expect(failed['error']['code'], 'providerAuthentication');
    expect(failed['error']['upstreamStatus'], 401);
    expect(jsonEncode(failed), isNot(contains('secret-provider-key')));
    expect((await TaskRepository(db: db).getTask(id))!.error, failed['error']);
  });

  test('provider details stay local rather than exposing echoed credentials', () async {
    upstreamStatus = 400;
    final response = await call('generate_image', {
      'requestId': 'bad-provider',
      'modelId': modelId,
      'prompt': 'draw',
    });
    final result = await finish(response.structuredContent!['taskId'] as String);
    expect(result['error']['details'], isNull);
    expect(result['error']['code'], 'providerError');
    expect(result['error']['upstreamStatus'], 400);
    expect(jsonEncode(result['error']), isNot(contains('secret-provider-key')));
    expect(jsonEncode(result['error']), isNot(contains('https://upstream.test')));
    expect(
      jsonEncode(result['error']),
      isNot(contains(base64Encode(utf8.encode('secret-provider-key')))),
    );
  });

  test('failed processing persistence never reaches the paid provider', () async {
    await (await db.database).execute("""
      CREATE TRIGGER reject_processing BEFORE UPDATE ON tasks
      WHEN NEW.status = 'processing'
      BEGIN SELECT RAISE(FAIL, 'simulated storage failure'); END
    """);
    // saveTask uses INSERT OR REPLACE, so cover that path as well.
    await (await db.database).execute("""
      CREATE TRIGGER reject_processing_insert BEFORE INSERT ON tasks
      WHEN NEW.status = 'processing'
      BEGIN SELECT RAISE(FAIL, 'simulated storage failure'); END
    """);
    final result = await call('generate_image', {
      'requestId': 'storage-failure',
      'modelId': modelId,
      'prompt': 'draw',
    });
    final failed = await finish(result.structuredContent!['taskId'] as String);
    expect(failed['status'], 'failed');
    expect(calls, isEmpty);
  });

  test('preview metadata matches the actual returned image', () async {
    final result = await call('generate_image', {
      'requestId': 'preview-size',
      'modelId': modelId,
      'prompt': 'draw',
    });
    final id = result.structuredContent!['taskId'] as String;
    final done = await finish(id);
    await File(done['outputs'][0]['path'] as String)
        .writeAsBytes(img.encodePng(img.Image(width: 2048, height: 1024)));
    final preview = await call('read_generation_image', {'taskId': id, 'outputId': 0});
    final decoded = img.decodeJpg(
      base64Decode(preview.content.whereType<ImageContent>().single.data),
    )!;
    expect(preview.structuredContent!['width'], decoded.width);
    expect(preview.structuredContent!['height'], decoded.height);
    expect(decoded.width, 1024);
    expect(decoded.height, 512);
  });

  test('concurrent duplicates produce one paid request; cancellation retains handle', () async {
    hold = Completer<void>();
    final args = {'requestId': 'concurrent', 'modelId': modelId, 'prompt': 'test'};
    final results = await Future.wait([call('generate_image', args), call('generate_image', args)]);
    final id = results.first.structuredContent!['taskId'] as String;
    expect(results.last.structuredContent!['taskId'], id);
    final cancelled = await call('cancel_generation', {'taskId': id});
    expect(cancelled.structuredContent!['status'], 'cancelled');
    hold!.complete();
    expect(calls.length, lessThanOrEqualTo(1));
  });

  test('partial streamed output and error remain retrievable after service recreation', () async {
    partialFailure = true;
    await db.saveSetting('workbench_use_stream', 'true');
    final channelId = await db.addChannel(
      LLMChannel(
        displayName: 'Ark',
        endpoint: 'http://127.0.0.1:${provider.port}/api/v3',
        apiKey: 'k',
        type: Vendors.volcengineArk,
      ),
    );
    final seedream = await db.addModel(
      LLMModel(
        modelId: 'doubao-seedream-5.0-lite',
        modelName: 'Seedream',
        tag: 'image',
        channelId: channelId,
      ),
    );
    final response = await call('generate_image', {
      'requestId': 'partial',
      'modelId': seedream,
      'prompt': 'draw',
    });
    final id = response.structuredContent!['taskId'] as String;
    final failed = await finish(id);
    expect(failed['status'], 'failed');
    expect(failed['outputs'], hasLength(1));
    expect(failed['error'], isNotNull);
    final restored = GenerationSubmissionService(
      queue: queue,
      database: db,
      allowedRoots: () => [],
    );
    final result = await restored.status(id);
    expect(result['outputs'], failed['outputs']);
    expect(result['error'], failed['error']);
    expect((await call('read_generation_image', {'taskId': id, 'outputId': 0})).isError, false);
  });

  test('saved defaults are snapshotted and overrides do not change preferences', () async {
    final model = (await db.getModels()).single;
    final schema = await generation.modelSchema(modelId);
    expect(schema['operations'], contains('reference/edit'));
    // Read the resolved wire from the accepted task, then park a preference under that scope.
    final first = await generation.submit({
      'requestId': 'defaults-first',
      'modelId': modelId,
      'prompt': 'draw',
    });
    await finish(first['taskId'] as String);
    final storedTask = await generation.task(first['taskId'] as String);
    final request = storedTask.parameters['generation'] as Map;
    final actualBase = GenerationPreferences.base(
      model: modelId,
      channel: model.channelId,
      protocol: request['protocolId'] as String?,
    );
    final saved = jsonEncode({
      GenerationPreferences.key(actualBase, GenerationOperation.textImage, 'quality'): 'high',
    });
    await db.saveSetting('workbench_image_params', saved);
    final next = await generation.submit({
      'requestId': 'defaults-saved',
      'modelId': modelId,
      'prompt': 'draw',
      'defaults': 'saved',
    });
    expect(next['parameters']['quality'], {'kind': 'choice', 'value': 'high'});
    await finish(next['taskId'] as String);
    expect(await db.getSetting('workbench_image_params'), saved);
  });

  test('empty credentials cannot start a listener', () async {
    final other = ImageMcpServer(generation: generation);
    await expectLater(other.start(port: 0, token: ''), throwsArgumentError);
    expect(other.port, isNull);
  });

  test('HTTP rejects missing authentication, browser origins and oversized bodies', () async {
    final http = HttpClient();
    addTearDown(() => http.close(force: true));
    final uri = Uri.parse('http://127.0.0.1:${server.port}/mcp');
    final unauth = await http.postUrl(uri);
    unauth.write('{}');
    expect((await unauth.close()).statusCode, 403);
    final oversized = await http.postUrl(uri);
    oversized.headers.set('Authorization', 'Bearer test-token');
    oversized.contentLength = 1024 * 1024 + 1;
    oversized.add(List.filled(1024 * 1024 + 1, 32));
    expect((await oversized.close()).statusCode, 403);
    final wrongHost = await http.postUrl(uri);
    wrongHost.headers.set('Authorization', 'Bearer test-token');
    wrongHost.headers.set('Host', 'attacker.invalid');
    wrongHost.write('{}');
    expect((await wrongHost.close()).statusCode, 403);
    final origin = await http.postUrl(uri);
    origin.headers.set('Authorization', 'Bearer test-token');
    origin.headers.set('Origin', 'https://attacker.invalid');
    origin.write('{}');
    expect((await origin.close()).statusCode, 403);
  });
}
