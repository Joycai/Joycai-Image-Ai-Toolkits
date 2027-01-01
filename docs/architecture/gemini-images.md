# Gemini image profiles and Vertex channels

Add [Nano Banana 2.1](../api/nano-banana-2.1.md) or
[Nano Banana 3](../api/nano-banana-3.md) to an existing Gemini channel by ID
or select it from the model list. Both use the existing Gemini provider and
schema. No database migration is required.

## Model selection and generation

- The [model classifier](../../lib/services/llm/model_family.dart) matches the
  final ID component case-insensitively, including `models/` and provider
  namespaces. The [image profiles](../../lib/services/llm/generation/profiles/gemini_profiles.dart)
  use `geminiImageV21` and `geminiImageV3`. Stable and preview Pro IDs share
  a profile. The older `gemini-3.1-pro-image` match is a compatibility alias.
- The shared schema enforces the 14-reference limit. Workbench forms,
  preferences, task snapshots and MCP schemas share the same parameters.
  Default selections omit the corresponding field. Image thinking controls
  are independent of chat reasoning. Flash supports `512` and selectable
  thinking levels. Pro uses automatic thinking.
- Native generation and editing support `generateContent` and
  `streamGenerateContent`. Internal `thought: true` images are filtered out,
  thought text stays in reasoning and usage metadata is preserved. The
  [Interactions route](../api/gemini-interactions.md) has its own payload.
- The 2.1 integration keeps `imageConfig` for compatibility with existing
  relays. Compatible chat sends `extra_body.google.thinking_config.thinking_level`
  without a competing `reasoning_effort`. Relay acceptance varies.
- The original 2.1 integration used no paid live provider requests. Check
  discovered limits and user settings when the model card and endpoint disagree.

## Catalogue and pricing

The [built-in catalogue](../../lib/services/catalogue/builtin_model_specs_data.dart)
sets both profiles to 131,072 input tokens and medium thinking. Output limits
are 32,768 for 2.1 and 65,536 for 3. Fee groups can override the presets.
Both list $1.50 per million input tokens, $7.50 per million text and thinking
output tokens and $30 per million image output tokens.

At these rates, the 3 profile's example image costs are $0.0336 for 1K
(1,120 tokens), $0.0504 for 2K (1,680), $0.1134 for 4K (3,780) and $0.3402
for 8K (11,340). The recorded 50% Batch pricing example uses $0.75, $3.75
and $15 per million respectively. It requires separate configuration.
See the [model sources](../api/nano-banana-3.md#sources) for pricing references.

## Nano Banana 3 request handling

- The `longRunning` profile gives single-image requests a five-minute guard
  for complex edits and large outputs. Leave `generationConfig.maxOutputTokens`
  unset for image generation.
- For transparent output, bypass optional reference JPEG compression to retain
  RGBA inputs. The form and payload builders reject transparent JPEG output
  (`transparentJpeg`). Compatible chat sends `background` inside `image_config`
  and `extra_body.google.image_config`, and format in
  `extra_body.google.response_format.image.mime_type`. Interactions omits the
  rejected top-level `response_modalities` field.
- The `upscale` selector takes 1–14 sources and a 2K, 4K or 8K target, locks
  the source ratio and omits the prompt. See [input bounds and native fields](../api/nano-banana-3.md#upscale)
  and [form validation](generation-parameters.md). The undocumented relay
  extension sends `upscale` in both `image_config.task` and
  `extra_body.google.image_config.task`. Live acceptance remains unverified.
- These workbench profiles accept image references. Video/PDF uploads,
  signed multi-turn editing, SVG layering and native binary mask editing are
  outside these forms. Search grounding would require attribution and Search
  entry-point display.

## Cutout, segmentation, and layer workspace

The dedicated processing screen accepts Nano Banana 3 on AI Studio `v1beta`
or Vertex global project endpoints via `generateContent` or pinned Interactions.
Compatible relays and Vertex Express are excluded. Requests use the existing
image schema and usage recording. See [decomposition tasks](image-decomposition.md)
for character parts, checkpoint persistence and candidate retention.

- A cutout or each named segmentation target uses one `background: transparent` PNG request. Optional cutout point markers are sent in a separate copy of the original, leaving the unmarked source intact.
- A decomposition requests one reconstructed opaque base and one transparent PNG per named foreground layer (3–6, in user-specified stacking order). A scoped rerun requests only that target again, from the same original; there is no native partial-layer rerun or reliance on multi-image response order. Whole-group and scoped reruns become candidates until explicitly adopted.
- App validation checks decode, actual alpha, and canvas proportions. Compatible results are resampled onto the source dimensions. The model is prompted to preserve framing and object placement, and exact pixel registration is unverified on real assets. Source images are stills up to 24 MP.
- Submitted work, saved steps, and candidates live in the [local task queue](image-decomposition.md) across navigation and app restarts. Form edits stay in the workspace until submission. Closing the review keeps the candidate. Export creates a separate PNG.
- A step rejected with `429` or a connection that demonstrably failed to open can retry up to twice, honoring a bounded `Retry-After`. When acceptance is unknown, a PNG is missing, or validation rejects a returned PNG, the app asks before resending that step. Existing outputs are reused when continuing.
- Live smoke test (2026-12-10): Vertex AI `global` Project Endpoint (`v1`, `generateContent`) passed cutout, two-target segmentation, three foreground layers plus an opaque reconstructed base, and scoped candidate adoption on a synthetic 640×480 image. The segmentation/layer/rerun pass sent 11 requests, with 7 valid PNG outputs and 4 `429 RESOURCE_EXHAUSTED` responses that recovered after backoff. AI Studio, Interactions, and alignment on real-world assets were outside that smoke test. The queue and its retry policy are verified with offline fixtures.

## Vertex channels

See [Vertex endpoints and live verification](../api/google-cloud-vertex.md)
for protocol differences and regional availability.

- Import the service account JSON into the channel key field for a project
  endpoint. The channel retains compact JSON in its existing credential field.
  Express uses an API key. Use a global project endpoint for Nano Banana 3.
- [GoogleServiceAccountAuth](../../lib/services/llm/google_service_account_auth.dart)
  uses the channel proxy and checks AI consent for `oauth2.googleapis.com`
  before token exchange. Tokens stay in memory, keyed by client email and
  private key ID. Requests reuse a token until five minutes before expiry.
- Both Generate Content and Interactions discover models from the Model Garden
  publisher list and supplement it with the built-in catalogue. Listing a model
  does not guarantee access.
- The [Veo adapter](../../lib/services/llm/protocols/gemini_veo_protocol.dart)
  supports inline video results. Omit `storageUri` because the app cannot
  download a Cloud Storage `gcsUri`.
