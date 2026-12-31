import '../llm_model_config.dart';
import '../model_family.dart';
import '../vendors/vendor_profile.dart';

/// Distinct settings supported by an already selected dialect. Null leaves the
/// option unset. Two settings with the same wire representation get one rung.
abstract final class ReasoningLevels {
  static const toggle = [null, ReasoningEffort.off, ReasoningEffort.medium];
  static const _intensities = [ReasoningEffort.low, ReasoningEffort.medium, ReasoningEffort.high];
  static const _extended = [null, ..._intensities, ReasoningEffort.max];
  static const full = [null, ReasoningEffort.off, ..._intensities, ReasoningEffort.max];

  static List<ReasoningEffort?> openAI(ThinkingDialect dialect) => switch (dialect) {
    ThinkingDialect.openaiEnableThinking || ThinkingDialect.openaiAdaptiveObject => toggle,
    _ => full,
  };

  static List<ReasoningEffort?> anthropic(ThinkingDialect dialect) => switch (dialect) {
    ThinkingDialect.anthropicAdaptive => _extended,
    ThinkingDialect.anthropicBudget ||
    ThinkingDialect.adaptive => const [null, ReasoningEffort.medium],
    ThinkingDialect.none ||
    ThinkingDialect.openaiThinkingObject ||
    ThinkingDialect.openaiEnableThinking ||
    ThinkingDialect.openaiAdaptiveObject => const [],
  };

  // Older generations map Max to High. Gemini 4 omits MINIMAL, and only
  // the XHIGH variant distinguishes Max from High.
  static List<ReasoningEffort?> gemini(GeminiThinkingGeneration generation) => switch (generation) {
    GeminiThinkingGeneration.none => const [],
    GeminiThinkingGeneration.level ||
    GeminiThinkingGeneration.budget => const [null, ReasoningEffort.off, ..._intensities],
    GeminiThinkingGeneration.levelNoMinimal => const [null, ..._intensities],
    GeminiThinkingGeneration.levelXhigh => _extended,
  };
}
