part of 'llm_service.dart';

/// Recording what a request cost — the usage row [LLMService] writes after
/// every billed response.
extension _UsageRecording on LLMService {
  /// [options] and [imageCount] feed spec billing: the request's output
  /// spec (size / quality / seconds) is read off the options — or off the
  /// provider's echo in [metadata] where there is one — and priced against
  /// the group's rate table; the units are the pictures the response
  /// carried, the seconds requested, or one per job. See [LLMService.specUsageFor].
  ///
  /// **Best-effort: never throws** (standard 06 §1). It runs after the
  /// provider has already generated — and billed — the output, so a locked
  /// database or a bad spec table must not turn a delivered image into a
  /// failed task, or lose an accepted video job's ticket before its id is
  /// persisted. The repository journals failed writes for replay; an unrecoverable
  /// persistence failure is explicitly logged without discarding the result.
  Future<void> _recordUsage(
    String modelId,
    LLMModelConfig config,
    Map<String, dynamic> metadata, {
    int? modelDbId,
    String? taskTag,
    Map<String, dynamic>? options,
    int imageCount = 0,
    String? rowId,
  }) async {
    try {
      await _writeUsageRow(
        modelId,
        config,
        metadata,
        modelDbId: modelDbId,
        taskTag: taskTag,
        options: options,
        imageCount: imageCount,
        rowId:
            rowId ??
            (metadata['dashscopeTaskId'] is String
                ? 'dashscope-image:${config.channelId}:${metadata['dashscopeTaskId']}'
                : null),
      );
    } catch (e) {
      _emitLog(
        'Accounting persistence failed for $modelId; recovery is required (the response is '
        'unaffected): $e',
        level: 'ERROR',
      );
    }
  }

  Future<void> _writeUsageRow(
    String modelId,
    LLMModelConfig config,
    Map<String, dynamic> metadata, {
    int? modelDbId,
    String? taskTag,
    Map<String, dynamic>? options,
    int imageCount = 0,
    String? rowId,
  }) async {
    final hostedImages =
        options?[responsesImageGenerationKey] == true &&
            _dispatcher.supportsResponsesImageGeneration(config)
        ? metadata[responsesHostedImagesKey]
        : null;
    final ownImageCount = hostedImages == null ? imageCount : 0;
    final spec = LLMService.specUsageFor(config, options, metadata, imageCount: ownImageCount);

    // Standardize metadata keys. Three spellings are in play: Google
    // (`promptTokenCount`), OpenAI chat (`prompt_tokens`) and the OpenAI
    // *Images* API (`input_tokens`) — gpt-image-1 reports only the third, so
    // reading the first two alone recorded every image generation as zero
    // tokens and only request-billed channels came out right.
    final promptTokens = _asTokenCount(
      metadata['promptTokenCount'] ?? metadata['prompt_tokens'] ?? metadata['input_tokens'],
    );
    final outputTokens = LLMService.outputTokensOf(metadata);
    final cacheTokens = _extractCacheTokens(metadata, promptTokens);

    final accounting = MediaAccounting.price(
      config.pricingSnapshot,
      {
        ...normalizeTokenUsage(
          metadata,
          imageOutput: metadata['image_token_output'] == true,
          hasGeneratedImages: ownImageCount > 0,
        ),
        'channel_id': config.channelId,
        'model_id': config.modelId,
        'protocol': config.wireProtocol ?? config.channelType,
        'images': billedImageCountOf(metadata) ?? (ownImageCount > 0 ? ownImageCount : null),
        'images_source': billedImageCountOf(metadata) == null ? 'estimated' : 'reported',
        'hosted_images': ?hostedImages,
        'input_images': inputImageCountOf(metadata),
        if (metadata['operation'] == 'submit') ...{
          'input_seconds': metadata['input_video_seconds'],
          'input_seconds_source': 'estimated',
        },
        for (final key in ['output_size', 'output_quality', 'output_seconds'])
          if (metadata.containsKey(key)) key: metadata[key],
      },
      pricingKnown: config.pricingKnown,
      options: options,
      video: metadata['operation'] == 'submit',
      pending: metadata['operation'] == 'submit',
    );
    final projection = accounting.tokenProjection;
    final sink = LLMService.usageSinkOverride ?? _db.recordTokenUsage;
    await sink(
      TokenUsage(
        accounting: accounting,
        // The tag makes delegated work distinguishable in the usage table
        // (e.g. `task_id LIKE 'subagent:%'`) — a sub-agent's spend should be
        // attributable to delegation, not blended into ordinary requests.
        taskId: rowId ?? '${taskTag ?? 'req'}_${const Uuid().v4()}',
        modelId: modelId,
        modelDbId: modelDbId,
        timestamp: DateTime.now(),
        // Both providers count cached tokens inside their prompt total, so the
        // cached part is subtracted out here — input_tokens and cache_tokens are
        // stored disjoint and sum back to the full input.
        inputTokens: config.billingMode == 'token'
            ? projection['input_tokens'] as int
            : promptTokens - cacheTokens,
        cacheTokens: config.billingMode == 'token'
            ? projection['cache_tokens'] as int
            : cacheTokens,
        outputTokens: config.billingMode == 'token'
            ? projection['output_tokens'] as int
            : outputTokens,
        inputPrice: config.billingMode == 'token'
            ? projection['input_price'] as double
            : config.inputFee,
        cachePrice: config.billingMode == 'token'
            ? projection['cache_price'] as double
            : config.effectiveCacheInputFee,
        outputPrice: config.billingMode == 'token'
            ? projection['output_price'] as double
            : config.outputFee,
        requestPrice: config.requestFee,
        billingMode: config.billingMode,
        // Null on token mode: the row then prices exactly as it did before
        // spec billing existed. A request-billed group writes the input three
        // alone when it charges for the images the request sent (`D2e`).
        spec: spec?.toBilling() ?? LLMService.requestInputBilling(config, metadata),
        // What the provider itself said the request cost, where its protocol
        // published one ([reportedCostKey]); it outranks every price above,
        // whatever the group's mode — see [TokenUsage.reportedCost].
        reportedCost: reportedCostOf(metadata),
      ),
    );
  }

  /// Cache-hit tokens from a usage payload: `cachedContentTokenCount` (Google),
  /// `prompt_tokens_details.cached_tokens` (OpenAI) or `cache_read_input_tokens`
  /// (Anthropic). Clamped to [promptTokens] so a malformed payload can never
  /// drive the uncached remainder negative.
  ///
  /// Anthropic's bucket is only comparable to the other two because its
  /// protocol already republished the *inclusive* prompt total as
  /// `prompt_tokens` — its own `input_tokens` excludes the cached part, so
  /// subtracting one from the other would count the cache twice.
  int _extractCacheTokens(Map<String, dynamic> metadata, int promptTokens) {
    final details = metadata['prompt_tokens_details'] ?? metadata['input_tokens_details'];
    final raw =
        metadata['cachedContentTokenCount'] ??
        metadata['cache_read_input_tokens'] ??
        (details is Map ? details['cached_tokens'] : null);
    return _asTokenCount(raw).clamp(0, promptTokens);
  }

  /// Token counts arrive as int, double or String depending on provider and
  /// transport; anything unparseable counts as zero.
  int _asTokenCount(dynamic value) {
    final count = value is num && value.isFinite
        ? value.toInt()
        : (value is String ? int.tryParse(value) : null);
    return (count == null || count < 0) ? 0 : count;
  }
}

String _missingUsageWarning(LLMModelConfig config) =>
    'The provider reported no token usage for ${config.modelId} on a '
    'token-billed channel; this request is recorded as 0 tokens although '
    'it was probably billed; accounting is incomplete.';

int _asTokenCountStatic(dynamic value) {
  final count = value is num && value.isFinite
      ? value.toInt()
      : (value is String ? int.tryParse(value) : null);
  return (count == null || count < 0) ? 0 : count;
}
