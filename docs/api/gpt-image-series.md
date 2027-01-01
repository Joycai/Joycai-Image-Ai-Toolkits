# GPT Image 2, 2.5 and 2.6 protocol reference

For request validation, previews, relay handling, timeouts and recovery, see
[GPT Image integration](../architecture/gpt-image.md). The model table records
the October 2026 snapshot. The November 2.6 update follows below.

## Model IDs

| Model | Stable ID | Snapshot | Quality options |
|---|---|---|---|
| GPT Image 2 | `gpt-image-2` | `gpt-image-2-2026-04-21` | auto, low, medium, high |
| GPT Image 2.5 Flare | `gpt-image-2.5-flare` | `gpt-image-2.5-flare-2026-09-08` | auto, low, medium, high, xhigh, max |
| GPT Image 2.5 Sunburst | `gpt-image-2.5-sunburst` | `gpt-image-2.5-sunburst-2026-09-08` | auto, low, medium, high, xhigh, max |

Use the variant's full ID: OpenAI's catalog does not list a bare `gpt-image-2.5` model.

## Generation and editing

- Text-to-image: JSON `POST /images/generations`.
- Reference-image editing: multipart `POST /images/edits`, with one `image` or
  multiple `image[]` parts; up to 16 reference images.
- `size` accepts automatic or explicit dimensions. The default quality is `auto`.
- Custom sizes: both edges divisible by 16, longest edge at most 3840,
  aspect ratio between 1:3 and 3:1, and 655,360–8,294,400 total pixels.
  OpenAI describes resolutions above 2560x1440 as experimental.
- `background` accepts `auto`, `opaque` or `transparent`. Transparency requires
  PNG or WebP and remains a preview capability on GPT Image 2.
- `output_format` accepts `png` (default), `jpeg` or `webp`. For JPEG and WebP,
  `output_compression` ranges from 0 to 100 and defaults to 100.
- GPT Image 2 uses high input fidelity automatically.
- Optional fields include `moderation` (auto/low), `n` (1–10), and an edit `mask`.

## Streaming

With `stream: true`, `partial_images` takes a count from 0 to 3.
The `image_generation` and `image_edit` event families distinguish
`partial_image` previews from `completed` results. Some compatible gateways
also carry an Images response (`data[].url` or `data[].b64_json`) inside SSE.
See [relay handling](../architecture/gpt-image.md#images-results-inside-sse-2026-11-04).

## Asynchronous Batch images (2026-10-26)

Upload JSONL to Files with `purpose=batch`. Each request includes a `custom_id`
for matching output. Submit the input file to `/batches` with a `24h` window.
Generation uses `/v1/images/generations`. Edits use JSON at `/v1/images/edits`
with inline data URLs. Batch has no stream or partial previews.
See [submission and recovery](../architecture/gpt-image.md#asynchronous-batch-images-2026-10-26).

Sources: [Batch guide](https://developers.openai.com/api/docs/guides/batch),
[pricing](https://developers.openai.com/api/docs/pricing),
[JSON image edits](https://developers.openai.com/api/reference/resources/images/methods/edit).

## GPT Image 2.6 raster parameters (2026-11-05)

`gpt-image-2.6-flare` and `gpt-image-2.6-sunburst` accept `complexity`
independently of quality. Values are `low`, `medium` and `high` (default).
The November reference still named 2.5 in the detailed size and reference
limits. See [2.6 compatibility assumptions](../architecture/gpt-image.md#gpt-image-26-raster-parameters-2026-11-05).
SVG disables streaming. The guide and API reference disagree on the animated
GIF frame limit (2–64 versus 2–16).

## Official sources

- [Image generation guide](https://developers.openai.com/api/docs/guides/image-generation)
- [Generate image API reference](https://developers.openai.com/api/reference/resources/images/methods/generate)
- [Edit image API reference (multipart)](https://developers.openai.com/api/reference/python/resources/images/methods/edit)
- [Edit image API reference (JSON)](https://developers.openai.com/api/reference/resources/images/methods/edit)

Sources checked on 2026-11-05:
- https://developers.openai.com/api/docs/guides/image-generation#GPT-Image-2.6
- https://developers.openai.com/api/reference/resources/images/methods/generate
- https://developers.openai.com/api/reference/resources/images/methods/edit
