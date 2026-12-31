import '../generation/generation_request.dart';
import '../generation/generation_schema.dart';
import '../generation/generation_validator.dart';
import '../llm_types.dart';

/// Check the frozen request against the resolved schema before sending it.
Future<Map<String, dynamic>?> checkedGenerationOptions(
  LLMModelConfig config,
  GenerationSchema schema,
  List<LLMMessage> history,
  Map<String, dynamic>? options,
) async {
  final GenerationRequest? request;
  try {
    request = GenerationRequest.fromTask(options ?? const {});
  } on FormatException catch (error) {
    throw LLMApiException('Invalid queued generation request: ${error.message}. Nothing was sent.');
  }
  if (request != null &&
      (!request.matches(model: config.modelId, vendor: config.channelType, schema: schema) ||
          request.modelRowId != null && request.modelRowId != config.id ||
          request.channelRowId != null && request.channelRowId != config.channelId)) {
    throw LLMApiException(
      'The model, protocol or generation profile changed after this task was queued. Nothing was sent.',
    );
  }
  return validateGeneration(
    schema,
    history,
    options == null ? null : generationTaskOptions(options),
  );
}
