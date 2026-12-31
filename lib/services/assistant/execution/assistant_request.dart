import '../../db/database_service.dart';
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';

/// The request [PromptOptimizerAgent] makes, as tests replace it — see
/// [AssistantRequest.debugRequestOverride].
typedef AgentRequestFn = Future<LLMResponse> Function(
  List<LLMMessage> messages,
  List<LLMTool>? tools,
  Map<String, dynamic> options,
);

abstract final class AssistantRequest {
  /// Replaces every model request the agent makes — the turn loop's and
  /// compaction's — so the loop's invariants can be pinned without a network.
  /// Null in production.
  static AgentRequestFn? debugRequestOverride;

  static Future<LLMResponse> send({
    required dynamic modelIdentifier,
    required List<LLMMessage> messages,
    List<LLMTool>? tools,
    String? contextId,
    required Map<String, dynamic> options,
    required bool useStream,
    bool Function()? isCancelled,
    void Function(int chars)? onToolArgumentChars,
    DatabaseService? database,
  }) {
    final override = debugRequestOverride;
    if (override != null) return override(messages, tools, options);
    return LLMService(database: database).request(
      modelIdentifier: modelIdentifier,
      messages: messages,
      tools: tools,
      contextId: contextId,
      options: options,
      useStream: useStream,
      isCancelled: isCancelled,
      onToolArgumentChars: onToolArgumentChars,
    );
  }
}
