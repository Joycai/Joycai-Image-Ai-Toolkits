# Nano Banana 3

Verified against Google documentation on 2026-12-09. Stable model ID:
`gemini-nano-banana-3` (December 2026).

See [Gemini image profiles](../architecture/gemini-images.md) for model selection,
pricing presets, validation and relay behavior.

## Image requests

- Resolution: default (omit), `1K`, `2K`, `4K`, `8K`. No `512` option; upstream
  default is `1K`.
- Aspect ratio: default (omit), `1:1`, `2:3`, `3:2`, `3:4`, `4:3`, `4:5`,
  `5:4`, `9:16`, `16:9`, `21:9`, `1:4`, `4:1`, `1:8`, `8:1`.
- Up to 14 reference images.
- Thinking levels are `minimal`, `medium` (default) and `high`. Native
  `generateContent` uses uppercase `generationConfig.thinkingConfig.thinkingLevel`.
- AI Studio `v1beta` supports `generationConfig.imageConfig.background`
  (`AUTO`, `OPAQUE`, `TRANSPARENT`). The documented format field is
  `generationConfig.responseFormat.image.mimeType` (`IMAGE_PNG`, `IMAGE_JPEG`).
  Transparent JPEG requests are invalid (`400 INVALID_ARGUMENT`). Live AI Studio
  format acceptance remains unverified.

## Google Cloud (Vertex AI)

- On Google Cloud (`aiplatform.googleapis.com`), `gemini-nano-banana-3` is served on the `global` location (`https://aiplatform.googleapis.com/v1/projects/{PROJECT_ID}/locations/global/publishers/google`). Express Mode endpoints (`/v1/publishers/google`) route to the project's default region and return `404 NOT_FOUND` if that region does not host the model; see [Google Cloud (Vertex AI)](google-cloud-vertex.md).
- Vertex AI uses `generationConfig.imageConfig.imageOutputOptions.mimeType` (`image/png` / `image/jpeg`) instead of AI Studio's `generationConfig.responseFormat`, alongside `imageConfig.background` (`AUTO`, `OPAQUE`, `TRANSPARENT`). Both fields are verified live on Vertex `v1`.

## Upscale

AI Studio `v1beta` uses `generationConfig.imageConfig.task = 'UPSCALE'` with
`responseModalities: ["IMAGE"]`. Interactions uses
`generation_config.image_config.task = 'upscale'`, image-only `input` parts and
`response_format.image_size`. Google does not document an OpenAI-compatible
relay extension. Live acceptance of upscale remains unverified.

Each input side must be 16–16,384 px, with at most 8,192 × 8,192 total pixels
and an aspect ratio from 1:8 to 8:1. An 8K target requires a 2K-tier source
(more than 2,048 patches of 32 × 32 px, or a long edge of at least 4,096 px).
For a smaller source, use the 2K result as the input for 8K.

## Cutout, segmentation, and layer workspace

[Google’s editing examples](https://aistudio.google.com/docs/image-generation?generate-content=true)
use image generation with a prompt and reference image. Transparent PNG output
can isolate a subject. These operations do not require a new `imageConfig.task`
value. See the [workspace and verification results](../architecture/gemini-images.md#cutout-segmentation-and-layer-workspace)
for request sequencing, retries and the synthetic-image smoke test.

## Other capabilities

Google also documents `imageConfig.task: SVG_LAYERING`, hard binary mask
editing (`Part.image_metadata.reference_type`), Google Web/Image Search
grounding and video inputs.

## Sources

- [Gemini Nano Banana 3 model](https://ai.google.dev/gemini-api/docs/models/gemini-nano-banana-3)
- [Image generation guide (generateContent)](https://ai.google.dev/gemini-api/docs/generate-content/image-generation)
- [Image generation guide (Interactions)](https://ai.google.dev/gemini-api/docs/image-generation)
- [Generate Content API reference](https://ai.google.dev/api/generate-content)
- [Gemini Developer API pricing](https://ai.google.dev/gemini-api/docs/pricing)
