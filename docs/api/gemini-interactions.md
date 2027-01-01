# Gemini Interactions API — protocol facts

> Wire facts for Google's **Interactions API**, the current interface beside
> the classic `:generateContent` (③). How the app uses them (and which ones
> fail silently) is in
> [`../architecture/llm-three-layer.md`](../architecture/llm-three-layer.md).
> The classic Gemini wire: [`google-api-standard.md`](google-api-standard.md);
> the four-family overview: [`landscape.md`](landscape.md).

Sources, read 2026-12 from the official documentation snapshots
(`ai.google.dev/gemini-api/docs/interactions`, the Interactions API reference,
`docs/thinking`, `docs/image-generation`, `docs/function-calling`, and the
Gemini 4 Neon model page). Facts marked **unverified** have not been confirmed
against a live endpoint.

## 1. Endpoint and transport

| Deployment | Address | Auth |
| --- | --- | --- |
| AI Studio (Developer API) | `POST https://generativelanguage.googleapis.com/v1beta/interactions` | `x-goog-api-key` |
| Vertex AI (project) | `POST https://aiplatform.googleapis.com/v1/projects/{P}/locations/{global\|us\|eu}/interactions` | Project credentials; API-key support unverified |
| Vertex AI **Express** | **not supported** — no project to scope the address | — |

- Streaming is the same address with `?alt=sse` and `"stream": true` in the
  body. Single-region Vertex locations are not supported for Interactions;
  use `global`, `us`, or `eu`.
- The official REST examples all send `Api-Revision: 2026-05-20`. Whether the
  header is *required* (vs. selecting a revision) is **unverified**.
- The Vertex project address is the classic `…/publishers/google` endpoint
  with the trailing `/publishers/google` stripped. An Express endpoint
  (`…/v1/publishers/google`, no `/projects/`) cannot be derived into one.

## 2. Request body

Every structural key is **snake_case** — unlike `generateContent`'s camelCase.

| Field | Fact |
| --- | --- |
| `model` | The model id (string). |
| `input` | `string` \| `Content[]` \| `Step[]`. The conversation, replayed in full when stateless. |
| `system_instruction` | A plain string (not a Content array). |
| `tools` | `[{type: "function", name, description, parameters}]`. Resend on every request. |
| `generation_config` | `thinking_level` (lowercase), `thinking_summaries` (`"auto"`), `max_output_tokens`, `image_config`, `stream_function_call_arguments`, `tool_choice`, `seed`, `stop_sequences`. |
| `response_format` | A single `ResponseFormat` or an array. Image: `{type: "image", aspect_ratio, image_size, background, mime_type}`. |
| `safety_settings` | `[{type, threshold}]`, both lowercase (see §6). |
| `store` | `false` for stateless (the client owns history). `true` + `previous_interaction_id` for server-side sessions. |
| `stream` | `true` for SSE. |
| `continuation_token` | Set on the next request to resume a `requires_continuation` decode. |

### Thinking levels (Gemini 4)

`generation_config.thinking_level` is **lowercase**: `minimal`, `low`,
`medium`, `high`, `xhigh`. Per model:

- **Neon / Hydrogen**: `low`, `medium`, `high` (default), `xhigh`. `minimal`
  is rejected with an error.
- **Carbon / Argon**: `low`, `medium` (default), `high`. No `minimal`, no
  `xhigh`.

`thinking_summaries: "auto"` asks for thought summaries; the signatures the
replay needs arrive whether or not summaries do. `max_output_tokens` caps
**combined** thinking and output tokens.

### Image output

`response_format: {type: "image", ...}`:

- `aspect_ratio` (e.g. `"16:9"`), `image_size` (e.g. `"2K"`).
- `background`: `auto`, `opaque`, `transparent`. `transparent` + `mime_type:
  "image/jpeg"` → `INVALID_ARGUMENT` (JPEG has no alpha).
- `mime_type`: `image/png` or `image/jpeg`.
- The official examples send `response_format` **alone**; whether
  `response_modalities` may travel alongside a single image `response_format`
  is **unverified** on AI Studio. [Vertex rejected the extra field](google-cloud-vertex.md)
  in the December 2026 test.

## 3. Steps (the conversation unit)

A turn is an ordered list of **steps**, not candidate parts:

| Step | Shape |
| --- | --- |
| `user_input` | `{type, content: Content[]}` — the client's own input. |
| `thought` | `{type, signature, summary: Content[]}` — model reasoning. |
| `model_output` | `{type, content: Content[]}` — the model's answer. |
| `function_call` | `{type, id, name, arguments: object}` — arguments is an **object**, not a JSON string. |
| `function_result` | `{type, call_id, name, result}` — `result` is a string, object, or Content[]. |

Content blocks are typed: `{type: "text", text}`, `{type: "image", data,
uri, mime_type}`, etc.

### Stateless replay (`store: false`)

The next request's `input` must carry, in order:

1. the initial `user_input` step(s);
2. **all** of the previous turn's model steps **verbatim** — `thought`
   (including its `signature`), `function_call`, `model_output`;
3. the `function_result` step(s) answering the calls;
4. the new `user_input`.

Thought blocks must be resent exactly as received; removing or modifying them
breaks the signature the backend validates. Built-in-tool steps
(`tool_search_call` / `tool_search_result`, `processing_call` /
`processing_result`) carry their own signatures and must also be resent
unchanged. When switching models mid-session, the previous model's thought
blocks are still resent (the backend manages compatibility).

### Server-side sessions (`store: true`)

`store: true` asks the server to keep the interaction. The next request sets
`previous_interaction_id` to the stored interaction's `id` and sends only the
steps produced since it (new `user_input` / `function_result`); the server
appends them to the stored conversation. `system_instruction` and `tools` are
still sent on every request. The app's anchor rule, the rewrite-drop invariant
and the one-shot 400/404 fallback are in
[`../architecture/llm-three-layer.md`](../architecture/llm-three-layer.md) §③′
item 9.

**Unverified** (no live key): whether an interaction stored under one API
key/project can be continued under another; how long stored interactions live; whether a
`requires_action` interaction (stopped to call tools) continues with
`function_result` steps the same way a `completed` one does.

## 4. SSE events

Each event is a JSON object with an `event_type`:

| Event | Payload |
| --- | --- |
| `interaction.created` | `interaction: {id, status, model, ...}` |
| `interaction.status_update` | `status`, optional `continuation_token`, optional `usage` |
| `step.start` | `index` (0-based), `step` (initial shape, e.g. `{type: "model_output"}` or a `function_call`'s `name`/`id`) |
| `step.delta` | `index`, `delta` (typed, see below) |
| `step.stop` | `index`, optional cumulative `usage` |
| `interaction.completed` | `interaction: {id, status, model, usage}` — the final usage settles here |
| `error` | `error: {code, message}` |

Delta types: `text {text}`, `thought_summary {content: Content}`,
`thought_signature {signature}`, `arguments_delta {arguments: string}`,
`image {data, uri, mime_type}`. A `function_call`'s arguments arrive as
`arguments_delta` string fragments and are valid JSON only once concatenated;
assemble per step index and decode at `step.stop`.

### Status vocabulary

`in_progress`, `requires_action` (stopped to call tools), `completed`,
`failed`, `cancelled`, `incomplete` (hit max tokens), `requires_continuation`
(decode stopped at a checkpoint; resume with `continuation_token`).

## 5. Usage

`usage` fields: `total_input_tokens`, `total_output_tokens`,
`total_thought_tokens`, `total_tokens`, `total_cached_tokens`,
`initial_input_tokens`, and `*_by_modality` breakdowns
(`[{modality, tokens}]`, lowercase modality names).

**`total_output_tokens` excludes thought tokens.** Verified against the
official SSE trace arithmetic: input 62 + output 171 + thought 297 = total
530. The billable output is `total_output_tokens + total_thought_tokens`
(the same split `generateContent` reports as `candidatesTokenCount` +
`thoughtsTokenCount`).

## 6. Safety settings

`safety_settings: [{type, threshold}]`:

- `type` is the harm category lowercase without the `HARM_CATEGORY_` prefix:
  `harassment`, `hate_speech`, `sexually_explicit`, `dangerous_content`,
  `jailbreak`.
- `threshold`: `block_low_and_above`, `block_medium_and_above`,
  `block_only_high`, `off`. There is **no** `block_none` — the classic wire's
  `BLOCK_NONE` and `OFF` both map to `off`.

## 7. Timeouts

Gemini 4 thinking can take several minutes before the first token. Google's
model pages say to use background execution or set HTTP client timeouts to
**at least 15 minutes** on the synchronous surface.

## 8. Still unverified (no live key)

- `Api-Revision` header necessity (present in every official example).
- Whether a Vertex project endpoint accepts an Express-style API key.
  The [December 11 Vertex test](google-cloud-vertex.md) succeeded with a
  service account on the global project endpoint.
- AI Studio behavior for `response_modalities` alongside a single image
  `response_format`. Vertex rejected the top-level field in that test.
- AI Studio `generationConfig.responseFormat.image.mimeType` (the
  `generateContent`-side image MIME control) — needs an AI Studio key.
- Server-side sessions: id scope across keys/projects, stored-interaction
  lifetime, and continuing a `requires_action` interaction (§3).
