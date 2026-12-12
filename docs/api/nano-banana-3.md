# Nano Banana 3

Verified against Google documentation on 2026-12-09. Stable model ID:
`gemini-nano-banana-3` (December 2026). Add it to an existing Google Gemini
channel, or fetch the channel's model list and select it. No new vendor,
wire protocol, or database migration is needed.

## Application support

- Automatically classified as an image model (`ModelFamily.geminiImage`,
  profile `geminiImageV3`), including `models/` and provider namespaces.
- Text-to-image and image editing through the existing `generateContent` /
  `streamGenerateContent` transport; OpenAI-compatible relay chat retains Gemini
  extensions (`extra_body.google`).
- Resolution: default (omit), `1K`, `2K`, `4K`, `8K`. No `512` option; upstream
  default is `1K`.
- Aspect ratio: default (omit), `1:1`, `2:3`, `3:2`, `3:4`, `4:3`, `4:5`,
  `5:4`, `9:16`, `16:9`, `21:9`, `1:4`, `4:1`, `1:8`, `8:1`.
- Thinking: default (omit), `minimal`, `medium`, `high`; upstream default is
  `medium`. Native requests use `generationConfig.thinkingConfig.thinkingLevel`
  (uppercase); compatible chat uses `extra_body.google.thinking_config.thinking_level`,
  without a competing `reasoning_effort`.
- Native alpha transparency (`background`): default (omit), `auto`, `opaque`,
  `transparent`. Native requests send `generationConfig.imageConfig.background`
  (`AUTO`, `OPAQUE`, `TRANSPARENT`), which requires the `v1beta` API version.
  Compatible chat sends `background` inside `image_config` and
  `extra_body.google.image_config`. When `background` is `transparent`, opt-in
  reference JPEG compression is bypassed so RGBA PNG inputs preserve alpha.
- Output format (`outputFormat`): default (omit), `png`, `jpeg`. Native
  requests send `generationConfig.responseFormat.image.mimeType` (`IMAGE_PNG`,
  `IMAGE_JPEG`); compatible chat sends
  `extra_body.google.response_format.image.mime_type`. Combining `transparent`
  with `jpeg` is rejected locally (`transparentJpeg`) and defensively in the
  payload builders, matching the upstream `400 INVALID_ARGUMENT` rule.
- At most 14 reference images, validated by the shared generation schema.
- `longRunning: true` lifts the request timeout guard to 5 minutes (300 s) for
  `4K`/`8K` and complex generation/editing tasks.
- Internal `thought: true` images are excluded from deliverables. Thought text
  remains reasoning; usage metadata is preserved.

## Google Cloud (Vertex AI)

- On Google Cloud (`aiplatform.googleapis.com`), `gemini-nano-banana-3` is served on the `global` location (`https://aiplatform.googleapis.com/v1/projects/{PROJECT_ID}/locations/global/publishers/google`). Express Mode endpoints (`/v1/publishers/google`) route to the project's default region and return `404 NOT_FOUND` if that region does not host the model; see [Google Cloud (Vertex AI)](google-cloud-vertex.md).
- Vertex AI uses `generationConfig.imageConfig.imageOutputOptions.mimeType` (`image/png` / `image/jpeg`) instead of AI Studio's `generationConfig.responseFormat`, alongside `imageConfig.background` (`AUTO`, `OPAQUE`, `TRANSPARENT`). Both fields are verified live on Vertex `v1`.

## Built-in model & official pricing preset

Registered in `BuiltinModelSpecs` (`gemini-nano-banana-3`, `131,072` input /
`65,536` output tokens, default reasoning `medium`, `generationProfile:
'geminiImageV3'`), available both as a model preset and as an Official API
pricing preset in the Fee Group editor:

- **Standard tier**: `$1.50` / 1M input tokens (text/image/video), `$7.50` / 1M
  text & thinking output tokens, `$30.00` / 1M image output tokens (1K 1,120
  tokens = `$0.0336`; 2K 1,680 tokens = `$0.0504`; 4K 3,780 tokens = `$0.113`;
  8K 11,340 tokens = `$0.3402`).
- **Batch tier** (50% discount, user-configurable if using Batch): `$0.75` / 1M
  input, `$3.75` / 1M text & thinking output, `$15.00` / 1M image output.

## Upscale (P3 first slice, 2026-12-10)

`imageConfig.task: UPSCALE` is exposed as the `upscale` image task on this
profile (workbench task selector, 1–14 sources, target tier 2K/4K/8K, ratio
locked to the source, no prompt). Spelling per wire: native
`generationConfig.imageConfig.task = 'UPSCALE'`; OpenAI-compat
`image_config.task` and `extra_body.google.image_config.task = 'upscale'`;
Interactions `generation_config.image_config.task = 'upscale'`. Google
documents both native wires: AI Studio `generateContent` uses `v1beta` and
`responseModalities: ["IMAGE"]`; Interactions takes image-only `input` parts and
sets the tier in `response_format.image_size`. Google does not document the
OpenAI-compatible relay extension. Live acceptance on the configured routes is
unverified.

Each input side must be 16–16,384 px, with at most 8,192 × 8,192 total pixels
and an aspect ratio from 1:8 to 8:1. An 8K target requires a 2K-tier source
(more than 2,048 patches of 32 × 32 px, or a long edge of at least 4,096 px).
For a smaller source, use the 2K result as the input for 8K. See
[`../architecture/generation-parameters.md`](../architecture/generation-parameters.md)
for the form/validation/snapshot rules.

## Cutout, segmentation, and layer workspace

The workbench's dedicated processing screen uses [Google's image-editing examples](https://aistudio.google.com/docs/image-generation?generate-content=true), not a new `imageConfig.task` value. It offers configured Nano Banana 3 models on native Google routes: AI Studio `v1beta` or Vertex global project endpoints, using `generateContent` or the pinned Interactions image wire. Undocumented compatible relays and Vertex Express are excluded. Requests use the existing image generation schema and usage recording.

- A cutout or each named segmentation target uses one `background: transparent` PNG request. Optional cutout point markers are sent in a separate copy of the original, leaving the unmarked source intact.
- A decomposition requests one reconstructed opaque base and one transparent PNG per named foreground layer (3–6, in user-specified stacking order). A scoped rerun requests only that target again, from the same original; there is no native partial-layer rerun or reliance on multi-image response order. Whole-group and scoped reruns become candidates until explicitly adopted.
- App validation checks decode, actual alpha, and canvas proportions. Compatible results are resampled onto the source dimensions. The model is prompted to preserve framing and object placement, and exact pixel registration is unverified on real assets. Source images are stills up to 24 MP.
- Submitted work, saved steps, and candidates live in the [local task queue](../architecture/image-decomposition.md) across navigation and app restarts. Form edits stay in the workspace until submission. Closing the review keeps the candidate. Export creates a separate PNG.
- A step rejected with `429` or a connection that demonstrably failed to open can retry up to twice, honoring a bounded `Retry-After`. When acceptance is unknown, a PNG is missing, or validation rejects a returned PNG, the app asks before resending that step. Existing outputs are reused when continuing.
- Live smoke test (2026-12-10): Vertex AI `global` Project Endpoint (`v1`, `generateContent`) passed cutout, two-target segmentation, three foreground layers plus an opaque reconstructed base, and scoped candidate adoption on a synthetic 640×480 image. The segmentation/layer/rerun pass sent 11 requests, with 7 valid PNG outputs and 4 `429 RESOURCE_EXHAUSTED` responses that recovered after backoff. AI Studio, Interactions, and alignment on real-world assets were outside that smoke test. The queue and its retry policy are verified with offline fixtures.

## Upstream capabilities outside this integration

Google also documents `imageConfig.task: SVG_LAYERING`, hard binary mask
editing (`Part.image_metadata.reference_type`), Google Web/Image Search
grounding, and video inputs. Those require dedicated task flows/UX and are not
exposed here. `generationConfig.maxOutputTokens` should remain unset on image
generation requests.

## Sources

- [Gemini Nano Banana 3 model](https://ai.google.dev/gemini-api/docs/models/gemini-nano-banana-3)
- [Image generation guide (generateContent)](https://ai.google.dev/gemini-api/docs/generate-content/image-generation)
- [Image generation guide (Interactions)](https://ai.google.dev/gemini-api/docs/image-generation)
- [Generate Content API reference](https://ai.google.dev/api/generate-content)
- [Gemini Developer API pricing](https://ai.google.dev/gemini-api/docs/pricing)
