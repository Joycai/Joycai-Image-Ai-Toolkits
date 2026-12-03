# Local MCP media generation

The desktop app exposes configured image and video models through the same
MCP connection. Image tools cover ordinary generation and reference/edit
requests, plus layer decomposition and transparent-layer editing on compatible
Seedream models. The desktop app must be running.

## Connect

In Settings → Connectivity, choose a port (default 39287), optionally enter allowed
reference folders (one absolute path per line), and enable MCP.
Use `/a/b/*` for files directly in `/a/b`, or `/a/b/**` for files at any
depth below it. Plain `/a/b` retains recursive access for compatibility.
Only these trailing wildcard forms are supported, not general glob patterns.
Rules match canonical file locations, so symlinks cannot grant access outside
the selected scope. The base folder must exist when saving the setting. Copy the
connection configuration into a client that supports Streamable HTTP and custom
Authorization headers. The copied configuration includes a secret bearer token.
Rotating the token disconnects existing clients. Disabling the listener does not
cancel already accepted generation tasks.

The endpoint is `http://127.0.0.1:39287/mcp` with `Authorization: Bearer <token>`.
The `mcp_dart` adapter uses its stable protocol profile: 2026-07-28 discovery
and stateless calls, plus legacy initialization including 2025-11-25. The app uses
ordinary asynchronous tool handles; no MCP tasks extension is advertised. The SDK
owns protocol framing, schemas, lifecycle, headers and resource templates.

Local clients must send a Content-Length for POST requests; requests larger than
1 MiB, browser Origins, invalid hosts and missing/wrong credentials are rejected.
Only loopback is bound. There is no automatic remote exposure or stdio launcher.

On sandboxed macOS builds, an allowed-folder rule does not grant OS file access.
Saving an ungranted root opens a system directory picker; select the same folder
to authorize read-only access. Cancellation or selecting a different folder leaves
MCP settings unchanged. Grants persist as machine-local security-scoped bookmarks,
are restored after restart and do not enter JSON backups. A failed root reports a
folder error; save the settings again to reauthorize it. Reference input requires
both a restored OS grant and the existing canonical/wildcard rule; text-only work
can continue when a reference root is unavailable. See
[macOS App Sandbox](macos-sandbox.md) for lifecycle and validation boundaries. Both network client/server entitlements remain enabled for the listener
and outgoing generation requests.

## Agent workflow

1. `list_models` returns model-row IDs, names and readiness diagnostics. Set
   `mediaType` to `video` or `all` to discover video models. Omitting it returns
   the existing image list. IDs select one configured model/channel pair,
   including when provider model names repeat.
2. `get_model_schema` returns supported parameter keys, typed choices/defaults,
   reference limits and numeric pixel constraints. Do not assume every model has
   separate resolution, aspect-ratio and quality controls.
3. `generate_image` accepts `requestId`, `modelId`, `prompt`, optional `parameters`,
   `references` and `defaults` (`model`, the default, or `saved`). Example arguments:

   ```json
   {
     "requestId": "my-workflow-image-001",
     "modelId": 7,
     "prompt": "A blue bird in watercolor",
     "parameters": {"quality": {"kind": "choice", "value": "high"}},
     "references": [{"path": "/Users/me/References/bird.png"}]
   }
   ```

   This example is valid only if that model schema advertises the quality choice.
   Omit references for text-to-image. A reference can instead be
   `{"taskId":"previous-task-id","outputId":0}` for a registered MCP output.
   Parameter values use existing GenerationValue JSON: choice/size strings,
   integer/decimal numbers, booleans, or `{"kind":"unset"}` / `{"kind":"auto"}`.
   Overrides do not edit workbench drafts. Ordinary references resolve to editImage
   or subjectImage according to the existing wire contract; routing stays in the
   dispatcher, including image-edit API selection.

   If the selected model schema advertises `imageTask`, set it to the typed
   choice `layers` or `transparent`. Both modes take exactly one reference.
   For layer decomposition, omit the prompt for automatic splitting. Set
   `"imageSize": {"kind": "unset"}` to use the provider's automatic size.

   ```json
   {
     "requestId": "split-bird-001",
     "modelId": 7,
     "parameters": {"imageTask": {"kind": "choice", "value": "layers"}},
     "references": [{"path": "/Users/me/References/bird.png"}]
   }
   ```

   A split's outputs carry `layer` metadata when available. The shared
   `setId` identifies the decomposition, `zIndex: 0` is the base, and
   `boundingBox` is `[left, top, right, bottom]` in base-image pixels.
   Provider-supplied layer names and descriptions are included when present.
   For transparent editing, use `"imageTask": {"kind": "choice", "value":
   "transparent"}`, describe the edit in `prompt`, and supply an image with
   an alpha channel. To edit a split layer, pass the split task ID and that
   layer's `outputId` in `references`. Transparent edits output PNG.
4. Use `generate_video` with the same top-level arguments and the selected model's
   video parameters. Each reference has a role and either an allowed absolute
   path or an earlier MCP task's `taskId` and `outputId`. The model schema
   describes supported roles and limits. For example:

   ```json
   {
     "requestId": "my-workflow-video-001",
     "modelId": 12,
     "prompt": "The bird spreads its wings and flies away",
     "references": [{"role": "firstFrame", "taskId": "previous-task-id", "outputId": 0}]
   }
   ```

   Reference roles include `firstFrame`, `lastFrame`, `reference` (image),
   `referenceVideo`, `referenceAudio` and `sourceVideo`, depending on the
   model. Use `videoTask` with the typed choice `edit` or `extend` when
   advertised, and supply a source video. With `defaults: "saved"`, the
   request's mode and media determine which saved parameter values apply.
5. Poll `get_generation` with the returned `taskId`. Responses contain durable
   status, effective parameters, output paths/resource URIs, dimensions, MIME types,
   warnings and structured errors as applicable to the media. A failed generation is data in a successful
   status lookup. Invalid tool operations return `isError: true`.
6. `read_generation_image` returns a preview with a 1024px maximum edge, using
   PNG for decomposition and transparent edits to preserve alpha, and JPEG
   for ordinary images. Read the original
   with `preview: false`. Returned dimensions describe the returned image, including
   a resized preview. Original bytes are also readable through
   `joycai://generations/{taskId}/images/{outputId}` resources. No arbitrary file-read
   tool is provided. Missing/moved output files are explicitly unavailable.
7. `read_generation_video` returns base64 chunks from a saved video given its
   `taskId` and `outputId`. Decode each chunk individually and append the bytes
   in order. Start at `offset: 0` and pass `nextOffset` as the next offset when
   present. `length` defaults to 1 MiB and can be lowered.
8. `cancel_generation` retains completed outputs. Cancellation does not guarantee
   upstream cancellation or a refund. A disconnected client can reconnect and poll.

## Persistence and boundaries

`GenerationSubmissionService` is an injected service under `services/tasks/`.
`ImageMcpServer` under `services/mcp/` exposes it. `McpServerState`, owned by AppState,
controls startup after settings restoration. Services do not import state or UI.
The queue and its LLM facade use the same injected database, including usage writes.
Existing production singleton logging is preserved.

Schema v50 adds `tasks.task_error`, `tasks.warnings`, and `mcp_requests`.
The request-key/digest row and pending task are inserted in one transaction before
queue publication. Keys are shared by all authorized clients, so use globally
unique workflow IDs. Same key and arguments return the existing task; changed
arguments fail. Keys are retained for the database lifetime even after history
removal, so removal cannot trigger another paid generation. Only a deliberately
new request ID or an explicit retry in the app requests another generation.
No promise of exactly-once execution at an upstream provider is made.

The processing state is persisted before any provider call, so a failed write
cannot leave billed work marked pending for replay. Each delivered output is
persisted by the queue. Failure/cancellation retains saved paths. On restart,
video and DashScope async image jobs with a saved upstream operation ID resume
polling. Interrupted work without a resumable ID is marked failed, and pending
work resumes through the normal queue. `get_generation` reads stored tasks rather
than the limited in-memory history. Existing provider billing/retry rules remain
in LLMService.

References are checked against canonical allowed directories, validated and copied
into `mcp-inputs/<task-id>/` under the app data directory before acceptance. A saved
MCP output can be reused without adding its folder to the input allowlist. Inputs
are limited to 16 files per request. Image inputs allow 20 MiB each and 64
megapixels across all animation frames. Video inputs support MP4 and MOV up to
100 MiB each, and audio inputs support WAV and MP3 up to 20 MiB each. The selected
model can impose stricter limits. Frame rectangles must fit the
canvas before decoding; previews decode only the first frame. Replaced root
symlinks grant no new access, and missing roots do not block other approved roots
or registered outputs. The original read limit is also 20 MiB. Up to 16 acceptance calls
can wait; a queue containing 100 pending/running tasks refuses additional work.
Staged files remain local with task history; they are not included in backups.

MCP tokens, activation, allowed roots and port are local settings: export redacts
them and import preserves local values rather than accepting grants from a backup.
Task results expose sanitized error codes/messages, never channel credentials or
raw task logs. Provider errors expose stable summaries and HTTP status codes,
never upstream message bodies: providers can echo credentials in encodings that
a string redactor cannot reliably remove. Raw details remain in local task logs.

## Verification

Image model discovery and generation share the Workbench's dispatcher and typed
schema. The coverage tests exercise configured rows across the app's image
protocols. Available operations and reference limits depend on the selected
model and route.

The minimum `mcp_dart` version is 2.4.4. Version 2.4.3 used a base64-validation
regular expression that overflowed the Dart stack when serializing multi-megabyte
images or resource blobs, returning a JSON-RPC error after generation had succeeded.
A real 6.65 MiB PNG reproduced this on Windows. Keep the large-original regression
for both protocol profiles and both tool/resource reads; tiny preview fixtures do
not exercise this failure. Original bytes must remain unchanged, not downscaled to
hide a transport failure.

`test/services/mcp/image_mcp_server_test.dart` connects the real Dart SDK client to
the listener and a local fake provider. It covers both protocol generations,
text/image-edit requests, resource reads, reconnect/replay, invalid inputs,
cancellation, provider errors, partial streamed results and saved defaults.
Seedream coverage includes splitting without a prompt, reading layer placement
and alpha, and editing an overlay by its MCP output handle.
The video path covers job submission, polling, download, request replay and
chunked reads with a fake upstream.
Regression coverage also includes root symlink replacement, missing roots, image
frame budgets, preview dimensions, token revocation, host rejection and failed
processing-state writes before provider submission.
Persistence and lifecycle tests cover migration, atomic acceptance, interrupted
work, history removal, token rotation, backup redaction and port conflicts.
The connectivity screenshot matrix covers 390/834/1024/1440 light/dark. These are
macOS-hosted renders. Format, static analysis, 3,183 non-screenshot tests (9 skipped),
11 connectivity renders, 32 component-gallery renders and a macOS debug build
passed. Windows/Linux packaging and paid live providers require separate native
smoke tests.

Protocol references: [Streamable HTTP](https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/streamable-http)
and [tools](https://modelcontextprotocol.io/specification/2026-07-28/server/tools).
