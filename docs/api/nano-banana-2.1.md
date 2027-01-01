# Nano Banana 2.1

Verified against Google documentation on 2026-10-18. Stable model ID:
`gemini-nano-banana-2.1` (October 2026).

See [Gemini image profiles](../architecture/gemini-images.md) for model selection,
validation, relay behavior and integration limits.

## Image requests

- Resolution: default (omit), `1K`, `2K`, `4K`. No `512` option; upstream default is `1K`.
- Aspect ratio: default (omit), `1:1`, `2:3`, `3:2`, `3:4`, `4:3`, `4:5`,
  `5:4`, `9:16`, `16:9`, `21:9`, `1:4`, `4:1`, `1:8`, `8:1`.
- Up to 14 reference images.
- Thinking levels are `minimal`, `medium` (default) and `high`. Native
  `generateContent` uses uppercase `generationConfig.thinkingConfig.thinkingLevel`.
  The OpenAI-compatible extension is `extra_body.google.thinking_config.thinking_level`.
  Relay support varies.
- The API reference and SDK examples include `generationConfig.imageConfig`.
  Newer examples also use `responseFormat.image`.

## Comparison with previous models

| Model | Resolution options (plus unset) | Aspect ratios | Thinking control | Reference limit |
|---|---|---|---|---|
| `gemini-3.1-flash-image` | `512`, `1K`, `2K`, `4K` | 14, including extreme ratios | unset / minimal / high; default minimal | 14 |
| `gemini-3-pro-image` | `1K`, `2K`, `4K` | 10, including 21:9 | Automatic; no selectable level exposed | 14 |
| `gemini-nano-banana-2.1` | `1K`, `2K`, `4K` | 14 | unset / minimal / medium / high; default medium | 14 |

Flash uses `512` for half-K. Pro thinking runs automatically.

## Other capabilities and limits

Google also documents Web/Image Search grounding, video/PDF inputs and
conversational editing. The model does not support arbitrary function calling,
structured output, caching or URL context.

The model page reports 131,072 input / 32,768 output tokens. An official forum
report documents inconsistent live limits.

## Sources

- [Model capabilities and limits](https://ai.google.dev/gemini-api/docs/models/gemini-nano-banana-2.1)
- [Image generation guide](https://ai.google.dev/gemini-api/docs/image-generation)
- [Generate Content image guide](https://ai.google.dev/gemini-api/docs/generate-content/image-generation)
- [Generate Content API reference](https://ai.google.dev/api/generate-content)
- [OpenAI compatibility and thinking config](https://ai.google.dev/gemini-api/docs/openai)
- [Reported context-limit discrepancy](https://discuss.ai.google.dev/t/gemini-nano-banana-2-1-input-limit-the-model-card-says-1m-but-generatecontent-rejects-anything-above-65-536/187225)

- [Gemini 3.1 Flash Image model](https://ai.google.dev/gemini-api/docs/models/gemini-3.1-flash-image)
- [Gemini 3 Pro Image model](https://ai.google.dev/gemini-api/docs/models/gemini-3-pro-image)
