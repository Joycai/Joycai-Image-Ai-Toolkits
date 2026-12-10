import 'dart:convert';

import 'package:mcp_dart/mcp_dart.dart';

import '../tasks/generation_submission_error.dart';
import '../tasks/generation_submission_service.dart';

/// The SDK owns protocol negotiation and transport; the app owns every tool's
/// business rules. Task handles are ordinary tool results, not MCP task extensions.
class ImageMcpServer {
  ImageMcpServer({required this.generation});
  final GenerationSubmissionService generation;
  StreamableMcpServer? _transport;
  int? get port => _transport?.boundPort;

  Future<void> start({required int port, required String token}) async {
    if (_transport != null) throw StateError('MCP server already running');
    if (token.trim().isEmpty) throw ArgumentError('MCP requires a nonempty bearer token');
    final server = StreamableMcpServer(
      serverFactory: (_) => createServer(),
      host: '127.0.0.1',
      port: port,
      path: '/mcp',
      enableJsonResponse: true,
      allowedHosts: const {'127.0.0.1', 'localhost'},
      // Browser clients are not enabled in stage one. Authentication below
      // also rejects every Origin, including the SDK's loopback default.
      allowedOrigins: const {},
      authenticator: (request) {
        if (request.headers.value('origin') != null) return false;
        if (request.method == 'POST' &&
            (request.contentLength < 0 || request.contentLength > 1024 * 1024)) {
          return false;
        }
        return _sameSecret(request.headers.value('authorization') ?? '', 'Bearer $token');
      },
    );
    await server.start();
    _transport = server;
  }

  Future<void> stop() async {
    final transport = _transport;
    _transport = null;
    await transport?.stop();
  }

  static bool _sameSecret(String a, String b) {
    var difference = a.length ^ b.length;
    for (var i = 0; i < b.length; i++) {
      difference |= (i < a.length ? a.codeUnitAt(i) : 0) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }

  McpServer createServer() {
    final server = McpServer(
      const Implementation(name: 'joycai-images', version: '1.0.0'),
      options: const McpServerOptions(protocol: McpProtocol.stable),
    );
    void tool(
      String name,
      String description,
      Map<String, dynamic> properties,
      List<String> required,
      Future<Map<String, dynamic>> Function(Map<String, dynamic>) run, {
      bool readOnly = true,
      bool image = false,
    }) {
      server.registerTool(
        name,
        description: description,
        inputSchema: ToolInputSchema.fromJson({
          'type': 'object',
          'properties': properties,
          'required': required,
          'additionalProperties': false,
        }),
        annotations: ToolAnnotations(
          readOnlyHint: readOnly,
          destructiveHint: false,
          idempotentHint: true,
          openWorldHint: !readOnly,
        ),
        callback: (args, extra) async {
          try {
            final result = await run(args);
            if (image) {
              final data = result.remove('data') as String;
              return CallToolResult(
                structuredContent: result,
                content: [
                  TextContent(text: jsonEncode(result)),
                  ImageContent(data: data, mimeType: result['mimeType'] as String),
                ],
              );
            }
            return CallToolResult.fromStructuredContent(result);
          } on GenerationSubmissionError catch (e) {
            return _failure(e);
          } catch (_) {
            return _failure(
              const GenerationSubmissionError(
                'operationFailed',
                'The operation could not be completed. Check application settings and retry the same requestId.',
              ),
            );
          }
        },
      );
    }

    const task = {'type': 'string', 'minLength': 1, 'maxLength': 128};
    const model = {'type': 'integer', 'minimum': 1};
    tool(
      'list_models',
      'List configured generation models by modelId. Omit mediaType for image models.',
      {
        'mediaType': {
          'type': 'string',
          'enum': ['image', 'video', 'all'],
          'default': 'image',
        },
      },
      [],
      (args) => generation.listModels(
        mediaType: args['mediaType'] == 'all' ? null : args['mediaType'] as String? ?? 'image',
      ),
    );
    tool(
      'get_model_schema',
      'Discover generation operations, typed parameters, defaults and reference constraints.',
      {'modelId': model},
      ['modelId'],
      (args) => generation.modelSchema(args['modelId'] as int),
    );
    tool(
      'generate_image',
      'Queue image generation, editing or an advertised imageTask mode. This can incur provider charges. '
          'Inspect get_model_schema first. Reuse requestId for retries; poll get_generation for results. '
          'Parameters are request-local.',
      {
        'requestId': task,
        'modelId': model,
        'prompt': {
          'type': 'string',
          'maxLength': 32000,
          'description': 'Required except for layer decomposition and upscale.',
        },
        'defaults': {
          'type': 'string',
          'enum': ['model', 'saved'],
          'default': 'model',
        },
        'parameters': {
          'type': 'object',
          'description':
              'Map schema keys to typed values, e.g. {"quality":{"kind":"choice","value":"high"}}.',
        },
        'references': {
          'type': 'array',
          'maxItems': 16,
          'items': {
            'oneOf': [
              {
                'type': 'object',
                'properties': {
                  'path': {'type': 'string'},
                },
                'required': ['path'],
                'additionalProperties': false,
              },
              {
                'type': 'object',
                'properties': {
                  'taskId': task,
                  'outputId': {'type': 'integer', 'minimum': 0},
                },
                'required': ['taskId', 'outputId'],
                'additionalProperties': false,
              },
            ],
          },
        },
      },
      ['requestId', 'modelId'],
      generation.submit,
      readOnly: false,
    );
    tool(
      'generate_video',
      'Queue video through a configured model. Inspect get_model_schema for input roles and '
          'parameters. Provider charges may apply. Reuse requestId for retries and poll get_generation.',
      {
        'requestId': task,
        'modelId': model,
        'prompt': {'type': 'string', 'maxLength': 32000},
        'defaults': {
          'type': 'string',
          'enum': ['model', 'saved'],
          'default': 'model',
        },
        'parameters': {
          'type': 'object',
          'description': 'Typed values from the model schema. Use videoTask for edit or extend.',
        },
        'references': {
          'type': 'array',
          'maxItems': 16,
          'items': {
            'type': 'object',
            'properties': {
              'role': {
                'type': 'string',
                'enum': [
                  'firstFrame',
                  'lastFrame',
                  'reference',
                  'sourceVideo',
                  'referenceVideo',
                  'referenceAudio',
                ],
              },
              'path': {'type': 'string'},
              'taskId': task,
              'outputId': {'type': 'integer', 'minimum': 0},
            },
            'required': ['role'],
            'oneOf': [
              {
                'required': ['path'],
              },
              {
                'required': ['taskId', 'outputId'],
              },
            ],
            'additionalProperties': false,
          },
        },
      },
      ['requestId', 'modelId', 'prompt'],
      (args) => generation.submit(args, video: true),
      readOnly: false,
    );
    tool(
      'get_generation',
      'Poll a durable generation. Failed or cancelled tasks may still contain usable outputs.',
      {'taskId': task},
      ['taskId'],
      (args) => generation.status(args['taskId'] as String),
    );
    tool(
      'cancel_generation',
      'Stop queued or running generation. Retains saved outputs; does not guarantee a provider refund.',
      {'taskId': task},
      ['taskId'],
      (args) => generation.cancel(args['taskId'] as String),
      readOnly: false,
    );
    tool(
      'read_generation_image',
      'Read a registered output. Defaults to a 1024px preview with alpha preserved for layer '
          'operations. Set preview=false for original bytes up to 20 MiB.',
      {
        'taskId': task,
        'outputId': {'type': 'integer', 'minimum': 0},
        'preview': {'type': 'boolean', 'default': true},
      },
      ['taskId', 'outputId'],
      (args) => generation.readImage(
        args['taskId'] as String,
        args['outputId'] as int,
        preview: args['preview'] as bool? ?? true,
      ),
      image: true,
    );
    tool(
      'read_generation_video',
      'Read a registered video in base64 chunks. Pass nextOffset as offset until it is absent.',
      {
        'taskId': task,
        'outputId': {'type': 'integer', 'minimum': 0},
        'offset': {'type': 'integer', 'minimum': 0, 'default': 0},
        'length': {'type': 'integer', 'minimum': 1, 'maximum': 1048576, 'default': 1048576},
      },
      ['taskId', 'outputId'],
      (args) => generation.readVideo(
        args['taskId'] as String,
        args['outputId'] as int,
        offset: args['offset'] as int? ?? 0,
        length: args['length'] as int? ?? 1048576,
      ),
    );
    server.registerResourceTemplate(
      'generated-image',
      ResourceTemplateRegistration(
        'joycai://generations/{taskId}/images/{outputId}',
        listCallback: null,
      ),
      (description: 'Original image output from an MCP generation.', mimeType: null),
      (uri, variables, extra) async {
        try {
          final segments = uri.pathSegments;
          final result = await generation.readImage(
            segments[0],
            int.parse(segments[2]),
            preview: false,
          );
          return ReadResourceResult(
            contents: [
              BlobResourceContents(
                uri: uri.toString(),
                blob: result['data'] as String,
                mimeType: result['mimeType'] as String,
              ),
            ],
          );
        } on GenerationSubmissionError catch (e) {
          throw McpError(ErrorCode.invalidParams.value, e.message);
        } catch (_) {
          throw McpError(ErrorCode.internalError.value, 'The output image could not be read.');
        }
      },
    );
    return server;
  }

  static CallToolResult _failure(GenerationSubmissionError error) => CallToolResult(
    isError: true,
    structuredContent: {'error': error.toJson()},
    content: [
      TextContent(text: jsonEncode({'error': error.toJson()})),
    ],
  );
}
