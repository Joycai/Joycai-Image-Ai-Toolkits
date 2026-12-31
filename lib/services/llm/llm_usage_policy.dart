import '../../models/token_usage.dart';
import '../billing/spec_billing.dart';
import 'llm_types.dart';
import 'output_spec.dart';

/// Pure usage interpretation shared by request, stream and deferred settlement.
abstract final class LLMUsagePolicy {
  static String missingUsageWarning(LLMModelConfig config) =>
      'The provider reported no token usage for ${config.modelId} on a '
      'token-billed channel; this request is recorded as 0 tokens although '
      'it was probably billed; accounting is incomplete.';

  /// Whether a response on a **token-billed** route reported no usage at all
  /// — no prompt count and no output count.
  ///
  /// Such a call is recorded (when it is recorded at all) as a row of zeros,
  /// which on the metrics page is indistinguishable from a genuinely free
  /// request (pitfalls 11 §A8). Many local runtimes and relays simply omit
  /// `usage`; the cost is real either way. Request- and spec-billed groups
  /// price something other than tokens, so an absent usage payload is not a
  /// gap there. Warned, never thrown — and no schema change: the row stays
  /// as it is.
  static bool usageMissing(LLMModelConfig config, Map<String, dynamic> metadata) =>
      config.billingMode == 'token' &&
      promptTokensOf(metadata) == null &&
      outputTokensOf(metadata) == 0;

  /// The spec-billing snapshot for one request, or null when [config]'s fee
  /// group is not spec-billed. Pure, so the three recording paths (request,
  /// stream, long-running submit) can be pinned by one test each without a
  /// database.
  static SpecUsage? specUsageFor(
    LLMModelConfig config,
    Map<String, dynamic>? options,
    Map<String, dynamic> metadata, {
    required int imageCount,
  }) {
    if (config.billingMode != specBillingMode) return null;
    return SpecUsage.price(
      unit: config.outputUnit,
      rates: config.outputRates,
      spec: OutputSpec.from(options, metadata: metadata),
      // The provider's own count of what it charged, where it gives one,
      // over the pictures that reached us ([billedImageCountKey]).
      imageCount: billedImageCountOf(metadata) ?? imageCount,
      inputImageCount: inputImageCountOf(metadata),
      inputUnitPrice: config.inputUnitFee,
      inputFreeUnits: config.inputFreeUnits,
    );
  }

  /// The input side of a request-billed group's usage row (`D2e`): the
  /// reference images the request sent, priced at the group's input rate
  /// with its free ones off — or null when [config] is not request-billed,
  /// charges no inputs, or the request sent none, so the row reads exactly
  /// as a request-billed row always has. A request-billed group charges its
  /// request whatever came back, so its inputs count as delivered.
  static UsageSpecBilling? requestInputBilling(
    LLMModelConfig config,
    Map<String, dynamic> metadata,
  ) {
    if (config.billingMode != 'request') return null;
    return SpecUsage.inputsOnly(
      inputImageCount: inputImageCountOf(metadata),
      inputUnitPrice: config.inputUnitFee,
      inputFreeUnits: config.inputFreeUnits,
    );
  }

  /// Output tokens a response reported, in the comparable "everything the
  /// model emitted" sense.
  ///
  /// ①, ② and ④ already count thinking inside `completion_tokens` /
  /// `output_tokens` (`*_details.reasoning_tokens` is a breakdown, not an
  /// addition). ③ does not: `candidatesTokenCount` is the answer alone and
  /// the thinking sits beside it in `thoughtsTokenCount` — so reading the
  /// former alone recorded a "think 5k, answer 500" request as 500, dropping
  /// exactly the expensive part. The two are summed here, and only here, so
  /// the metrics page and the billing agree with the invoice. Public like
  /// [promptTokensOf]: the assistant reads it to say where a reply was cut.
  static int outputTokensOf(Map<String, dynamic> metadata) {
    final counted =
        metadata['candidatesTokenCount'] ??
        metadata['completion_tokens'] ??
        metadata['output_tokens'];
    var total = asTokenCount(counted);
    if (metadata.containsKey('candidatesTokenCount') ||
        metadata.containsKey('thoughtsTokenCount')) {
      total += asTokenCount(metadata['thoughtsTokenCount']);
    }
    return total;
  }

  /// Prompt tokens a response reported, or null when the provider did not
  /// report any.
  ///
  /// Absent must stay distinguishable from zero: `usage` is optional in the
  /// OpenAI-compatible response and llama.cpp, LM Studio and various proxies
  /// omit it. A caller that read "not reported" as "zero tokens" would
  /// conclude the context is empty on exactly the small local models that
  /// overflow first, so this returns null and lets them fall back.
  static int? promptTokensOf(Map<String, dynamic> metadata) {
    final raw =
        metadata['promptTokenCount'] ?? metadata['prompt_tokens'] ?? metadata['input_tokens'];
    if (raw == null) return null;
    final count = raw is num ? raw.toInt() : int.tryParse(raw.toString());
    return (count == null || count <= 0) ? null : count;
  }

  /// Token counts arrive as int, double or String depending on provider and
  /// transport; anything unparseable counts as zero.
  static int asTokenCount(dynamic value) {
    final count = value is num && value.isFinite
        ? value.toInt()
        : (value is String ? int.tryParse(value) : null);
    return (count == null || count < 0) ? 0 : count;
  }
}
