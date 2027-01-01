# Generation parameters and forms

Image and video configuration share a typed schema and one workbench form. The
dispatcher remains the only route selector. `generationSchemaFor` resolves the
effective wire and serving capabilities; schemas never import the dispatcher.
The encoder target receives the same capabilities. Video wires sharing a model
family still have separate vocabularies: family equality is not wire compatibility.

## Declarations and extension

Model declarations are `generation/profiles/*_profiles.dart`, parts of
`model_capabilities.dart`. Classification stays in the existing layer-3 files.
`ModelCapabilities.profiles` is the complete registry used by generation schemas
and billing-condition vocabulary enumeration. `idRoutedTables` remains a legacy
classification/testing compatibility list, not a complete registry.

`GenerationParam` adapts existing `ParamSpec`, `ImageSizeRules`, pixel tables and
size vocabularies. Typed values distinguish unset, explicit upstream auto,
booleans, integers, decimals, choices and sizes. Legacy strings exist at the
preference/encoder boundary; they are not the versioned request's value types.
Required defaults such as MiniMax duration and DashScope audio are preserved.

`protocols/generation_contract.dart` declares wire input restrictions.
`GenerationSchema` composes these with model parameter and reference limits.
`GenerationProfiles.byWire` explicitly lists compatible native alias profiles;
it does not offer protocols or select an endpoint. Provider menus still narrow
the available wire in the dispatcher. A stored incompatible profile produces
a visible diagnostic and blocks initial submission. Unknown aliases keep the
existing conservative wire fallback, which is not verification of their actual
model capabilities. Chat aliases keep their existing descriptor and dialect;
they have no speculative profile overrides.

An alias profile is an optional `generation_profile.<model-row-id>` setting.
AppState caches it for UI; the injected database supplies it to the config resolver
and task snapshot writer. Model settings save the identity only. No schema
migration or persisted derived capability copy is needed.

To add a model version, extend its profile module, register its stable identity,
and update the permitted layer-3 matching rule. Reuse existing parameter types
and encoding where possible. Add a wire contract or encoder change only when
the wire differs. Test defaults, compatible routes, payloads and billing output.

## Draft, validation and media

Draft values survive model/operation switches. Effective requests exclude
inactive fields and visibly fix required fields. Seedream layers hide aspect
ratio and group count; transparent editing requires one source with an alpha
channel and fixes PNG. The source requirement is shown in the form and checked
against decoded bytes in an isolate before transport. Transparent source images
bypass optional JPEG compression, which would destroy their required alpha.

The video UI keeps conflicting inputs removable and shows localized reasons.
xAI Classic/Lite hide an empty last-frame slot; a previously selected unsupported last frame
stays visible for removal. Frames/reference exclusivity comes from the wire
declaration. Shared non-UI validation rejects conflicting, excessive, unreadable
and explicitly invalid inputs before paid submission. Protocol defensive checks
remain for direct protocol callers. Supported keys are checked against the
complete registry; undeclared generation parameters are not treated as metadata.

GPT Image 2/2.5 output compression is inactive for PNG and retained in the draft
for JPEG/WebP. Transparent JPEG is rejected with a localized diagnostic; PNG and
WebP remain selectable. These output controls apply to both generation and edits,
without requiring a transparent input image (the Seedream transparent operation
still has its separate alpha-source requirement). Older queued GPT snapshots may
omit the newly added output fields only when their effective values are defaults.

Dependencies are bounded operation and output-format rules, not arbitrary expressions; there is
no dependency graph to evaluate or cycle to schedule. General expression/JSON
form languages and speculative new media types are intentionally excluded.

## Task and preference compatibility

New image/video tasks contain `parameters.generation`, codec version 1:
prompt, operation, typed values, role-tagged media, model/channel row identities,
effective protocol, profile identity and schema version. Application metadata
(output path/prefix, compression, retries, provenance) stays outside this object.
`GenerationExecutionContext` holds runtime cancellation/abort controls and is
never serialized. Credentials resolve at execution time.

`generationTaskOptions` is a temporary compatibility view for encoders, billing
and task details. It is not persisted beside the snapshot. Nested intent owns
prompt/media/values; old flat tasks retain their old read path. Image execution
uses snapshot media rather than an independently editable generic path list.
New tasks queued by a legacy model-ID string resolve to a concrete stored row.

Before initial submission, model/channel row, vendor, protocol, profile and schema
must still match. Credentials and endpoint changes within that same contract
are compatible. Changed capabilities/configuration fail before a new request.
Accepted video jobs resume using persisted operation name/surface without
revalidation or resubmission. Settlement reads the request's compatibility view;
actual reported outputs, sent input counts and reported costs retain precedence.

`GenerationPreferences` namespaces drafts by model row (ID fallback for unsaved
models), channel, effective wire and operation. The mode selector is shared by
operations within that model/wire so switching back finds parked values. The key
prefix is a storage-codec namespace, not a capability-schema reset version.
Old family keys are read-only fallback seeds; new writes never overwrite them.
Invalid stored drafts remain stored while the form shows a supported default
with a localized explanation. JSON evolution uses existing settings/task columns.

## Form ownership and visual continuity

`screens/workbench/widgets/generation_params/` belongs to one feature, covering
both image and video. `GenerationParamPanel` builds field shells and conditional
states; `ParamPresentation` controls editor/span hints; `ParamEditorRegistry`
provides the reusable dropdown, segmented, slider and specialized size adapters.
Hosts may override presentation or one editor without copying either form.
Editors take typed values, labels and callbacks, with no model/provider/DB lookup.
Missing editors show a localized error. Keep registry coverage tests current.

The form reuses existing App controls, size picker, token spacing, theme, font
and glass settings. No new theme or shell primitive is introduced. Fixed fields
exclude pointer and keyboard interaction and expose disabled semantics. Stable
field keys preserve editor identity; narrow available widths stack paired fields.
Labels and diagnostics live in `GenerationParamTexts` and all four locale sources.
Where a spec offers both `not_set` and `auto`, the former is labeled **Default**
and the latter **Auto**, preserving both wire values without duplicate labels.

Review the real workbench harness plus `generation_params_shots_test.dart`, which
covers 390/834/1024/1440 widths, light/dark, four locales and all eight accent seeds.
The specimen captures complement real screens; neither desktop test proves
Android/iOS native navigation or live upstream support. Harnesses write PNGs
without pixel assertions; inspect images and printed exceptions. Behavior,
payload, persistence, routing and billing tests provide the regression gates.


## H3 reference media (2026-10-27)

The cloud H3 variants have separate profiles (H3, Highspeed, Lite, Max); explicit
unsupported values fail before transport. Max's expansion mode is nested under
`extra`. Wire contracts declare audio/video references, standalone last frames
and adaptive frame ratio. The shared panel receives actual media when deriving
fixed fields; fixed values come from the schema, not a hard-coded PNG assumption.

Version-1 snapshots accept the additive `referenceVideo` / `referenceAudio` media
roles. Compatibility options expose separate path arrays; image paths never
include these entries. New audio/video files remain in WorkbenchUIState across
model switches and are removable even on unsupported routes. Only the native
cloud MiniMax video wire advertises these inputs; SGLang and other wires reject
them. H3 media validation checks the outgoing (possibly image-compressed) files,
with local metadata probing and an exact final UTF-8 JSON size check. Invalid
media blocks the POST instead of silently being dropped. Existing accepted jobs
still resume without re-submission; old unsupported parameter snapshots fail
before a new paid request rather than changing the requested specification.


### Grok video versions (2026-10-27)

Native xAI schemas compose a model-specific video contract with the wire.
`grokImagineVideo` remains the 1.5 profile ID; Classic and Lite have separate
profiles, preserved by native route resolution and selectable for aliases.
Classic allows seven references at up to 10 seconds and 720p; Lite allows only
text or a first frame. 1.5 allows fourteen references, standalone last frames,
first/last frames, and first-frame plus reference combinations. Reference modes
(including last-frame pins) are limited to 720p. Text and single-first-frame
1.5/Lite requests allow 1080p. Invalid explicit combinations fail before POST,
including direct protocol callers. Native model restrictions do not override
the OpenAI-compatible relay wire contract. Accepted jobs still resume unchanged.
All encoded first/last/reference images contribute to submission input billing.
Source: https://docs.x.ai/developers/model-capabilities/video/overview and
https://docs.x.ai/developers/model-capabilities/video/generation (reviewed 2026-10-27).


### Video control primitives

Video actions use `AppButton` and `AppIconButton`; icon actions inside card
headers use the latter's borderless option, while settings and player actions
keep their outlined treatment. `PromptHistoryButton` exposes size and ink
through the same primitive. `AppSlider` owns the native slider implementation
and inherits the application's SliderTheme, keyboard and accessibility behavior;
parameter editors only pass range, divisions, value and callbacks. No separate
video control switch or provider-specific widget is introduced.

### Qwen editing contract (2026-11-03)

- Native Qwen 2.1 Pro/Turbo use the `dashscopeQwenImage21` profile with ten
  references; 2.0/3.0 retain three. Saved generic Qwen request snapshots remain
  compatible with the new profile, subject to current parameter validation.
- Modern Qwen sizes use integer pixels within the area/aspect bounds. Legacy
  edit-plus/max keep their per-edge bounds and 16-pixel grid.
- `ParamSpec.omitSizeWhenUnset` explicitly delegates modern Qwen defaults to
  the server. The size picker displays Auto and no assumed billing tier; an
  explicit tier still submits concrete dimensions. Legacy defaults remain
  separate. Contract evidence: `docs/api/qianwen-bailian.md` §4.1 / §8.

### Wan 2.7 recovery and sizes (2026-11-03)

Explicit ratio/tier choices always send pixels, including squares; only Follow reference sends a tier keyword. Integer edges retain the documented area/ratio bounds. Shared validation checks the actual reference bytes. Async image jobs persist ImageJob recovery data before polling, without credentials or media bytes. Recovery bypasses the original inputs and sends GET only, after checking the original endpoint/model. Terminal failures clear recovery; poll/download failures retain it. Usage rows are stable per accepted job.

### GPT Image 2.6 (2026-11-05)

The `openaiImage26` raster profile adds a segmented `complexity` control (low,
medium, high; default high) to the existing size/quality/output form. All four
locales use the shared label/option mapper, with no model branches in the UI.
The same typed choice survives drafts and queued snapshots and is encoded on
JSON generation and multipart edits. The former `openaiImage2` fallback snapshot
is compatible only with unchanged existing values and default new complexity.
See [GPT Image integration](gpt-image.md) for source evidence, compatibility assumptions
and the separate GIF/SVG/Batch limitations.

### Wan 3.0 video contract (2026-11-19)

The native DashScope video wire makes frames and reference images exclusive;
a last frame requires a first frame. The shared validator applies Wan's 20 MB,
JPEG/PNG/BMP/WebP, 240–8000 pixel edges, 1:8–8:1 ratio and no-PNG-alpha rules
to every image, including frames. The profile permits ten references and 21:9.
The IO-free video payload builder retains defensive media checks and encodes
watermark on/off as booleans, omitting the default not_set. Audio is explicit;
disabling it does not change the upstream price.

Version-1 queued DashScope video snapshots may omit additive watermark and seed
keys only when their effective values remain the declared defaults (`not_set`),
and videoTask only when its effective value remains `generate`.
Explicit mismatches still fail before submission. Accepted jobs retain their existing resume path.
MaaS workspace hosts infer DashScope with native paths derived independently of
the host. No schema migration is needed.

Phase 2 splits prompt presence from maximum length in the wire contract.
Native Wan accepts up to 20,000 Unicode code points and permits an empty prompt
with media; the shared validator still enforces supported media and image rules.
MiniMax keeps its required prompt and 7,000-code-point limit. The workbench uses
the same contract for media-only availability and checks length on submission,
showing a localized diagnostic instead of silently truncating the user's text.

The duration dropdown keeps the 5-second default and adds smart duration (-1)
to 2–30 seconds; the wire preserves -1. A bounded integer seed editor uses the
existing form controls: clearing restores not_set (omitted), while -1 or
0–2147483647 is sent as an integer. Values survive preferences and v1 snapshots;
explicit changes to queued intent still fail. These controls are declared only
on the native video profile, never inferred by the UI or imposed on relays.
OutputSpec already treats -1 as unknown duration; reported output seconds settle
usage normally. It never represents a negative billable duration.

WAN-09 remains unverified: frame ratio defaults to adaptive but stays editable
until a separately authorized live test establishes fixed-ratio behavior.
Phase 3 enables reference audio/video through the existing media roles and v1
snapshot codec; no DB migration or persisted upload URLs. Contract fields declare
per-kind and total counts (Wan 5/5/20; MiniMax unchanged at 3/3/12), minimum clip
length and per-kind duration budget for shared localized hints. The native Wan
wire validates bounded files and metadata before any upload: MP4/MOV ≤100 MB,
240–4096 px, aspect ≤8:1, ≥16 fps; WAV/MP3 ≤15 MB; clips 1–15 s and each kind's
sum ≤15 s. Input-video duration plus fixed output must be ≤30 s; -1 is left to
the upstream smart-duration policy. Images retain their existing validation.

Reference uploads use the existing consent/proxy-aware client, with an abortable
policy GET and multipart POST. Only the final synthesis body fires the paid
submission hook. Authorization goes only to the API, never the signed storage
host; redirects are disabled. All bytes are validated and copied privately before
upload, so later local file changes cannot replace validated data. Retry obtains
new temporary URLs; accepted jobs still resume by polling. Cleanup cannot discard
an accepted job ticket. Beijing and Singapore retain their region for upload;
unsupported official regions fail locally, custom gateways keep their own base.
Images-only submissions retain inline transport. Actual API acceptance is not
claimed by local mocks. file/link input remains a separate UI and contract design.
See the plan ledger and API §6.

### Cross-model video editing and extension (2026-11-19)

`GenerationOperation.editVideo` / `extendVideo` use the existing videoGenerate task
and v1 snapshot. `GenerationMediaRole.sourceVideo` / `LLMReferenceType.sourceVideo`
identify one source, independently of additional reference clips. VideoEditContract
and VideoExtendContract declare source kind, prompt requirement, permitted references,
aspect policy, smart/default duration, directions and duration semantics. UI consumes
these contracts; model selection and protocol routing remain in the dispatcher.
Native DashScope registers both; other protocols remain unsupported until declared.

`videoTask` (`generate/edit/extend`) is stored at `$base.mode`, like imageTask.
Other preferences remain operation-scoped. Edit/extend never read old family keys,
so a legacy text-video 5s value cannot override their -1 smart-duration default.
`effectiveVideoParams` calls schema.effective with the current operation; inactive
extendDirection cannot leak to generate/edit. Wan uses adaptive by default and allows
explicit ratios. Its fixed extension duration is total output, not added seconds.

WorkbenchUIState owns source selection and asynchronous, bounded source probing;
generation tokens reject stale completions after replacement, clear or disposal.
Metadata drives local diagnostics and combined input/output budgets. Source and
additional video probes are revalidated before upload. `videoGenerationMediaFor`
parks first/last frames outside editing/extension requests without losing selection.
Returning to generate parks the source. Snapshot copying includes sourceVideoPath;
execution never compresses audio/video or reports them as inputImages.

Result-player, gallery, full-preview and completed-task actions share
openVideoInTaskMode: persist the source, open the video panel and select a supported
operation. An unsupported current model is retained with a localized explanation;
there is no silent paid-model switch. Source, direction and operation remain visible
in task details. No new TaskType or database migration is involved.

Wan routes intent in the wire prompt: a pure, idempotent composer preserves explicit
Chinese/English edit/extend intent and otherwise prefixes the selected direction.
The workbench previews that prefix and offers insertion; original prompt/history
remain unchanged. Post-composition code-point limits are enforced. Usage settlement
prefers output_video_duration over aggregate duration, separately carries input
seconds and normalizes SR; old duration-only responses retain compatibility.

Live output semantics, English direction routing, smart-duration usage, non-adaptive
ratio and MOV audio-codec acceptance remain unverified. Probe memory can later be
reduced with random-access MP4 box reading. file/link remain a separate iteration.

### Nano Banana 3 upscale (P3 first slice, 2026-12-10)

`GenerationOperation.upscale` is the first NB3 operation, declared as an
`imageTask` choice (`generate` / `upscale`) on `geminiImageV3` only. It reuses
the Seedream task-mode machinery end to end; the lasting rules:

- **The task selector is a dropdown, full-row**, on every model that declares
  `imageTask` (`ParamPresentation.fullRowFor`), not Seedream's three-way
  segment: the operation list grows (cutout, layers, mask, SVG) past segment
  comfort. Design brief: `docs/plans/2026-12-nb3-operations-ui.md` §2.1.
- **Convergence is schema-driven**: `fieldState` hides `aspectRatio`,
  `thinkingLevel`/`imageThinking` and `maxImages` under upscale; the panel
  prints a locked-ratio caption (`generationUpscaleRatioLocked`) where the
  ratio control would be. `optionsFor` narrows `imageSize` to `2K/4K/8K`
  (1K would be a downscale, `not_set` the source's own size); `effective`
  corrects a parked value outside the narrowed offers into the operation
  default (`2K`), and the panel renders the same narrowed list and corrected
  value, so control and request cannot disagree.
- **A source is required, a prompt is neither required nor sent**:
  `upscaleSourceRequired` diagnostic when media is empty; `validatePrompt`
  returns nothing for upscale; `submitImageOutputs` blanks the prompt for
  upscale configs and records prompt history only when a submitted task used
  it. The workbench CTA disables with the missing-source sentence and the
  prompt card disappears when *every* enabled output is upscale (a mixed set
  keeps both requirements).
- **Wire spelling**: native `generationConfig.imageConfig.task = 'UPSCALE'`
  (uppercase enum like `background`), OpenAI-compat `image_config.task` /
  `extra_body.google.image_config.task = 'upscale'` (lowercase, sent twice
  like the ratio), Interactions `generation_config.image_config.task =
  'upscale'`. `generate` sends nothing, so pre-task requests stay
  byte-identical. Live acceptance unverified (no key).
- **Snapshots**: a task queued before the selector existed has no `imageTask`
  in its request values; the validator's missing-default whitelist now covers
  `imageTask` (default `generate`) beside the GPT/DashScope additive keys.
  Explicit changed values still fail the guard.
- **MCP**: `get_model_schema` advertises `upscale` with
  `imageTaskConstraints.upscale = {minReferenceCount: 1, maxReferenceCount:
  <profile limit>, promptRequired: false}`; the saved-draft family-seed
  exclusion and the empty-prompt exemption include upscale.

### Nano Banana 3 (2026-12-09)

The `geminiImageV3` profile (`gemini-nano-banana-3`) keeps the 14-ratio set,
14-reference ceiling, and `minimal`/`medium`/`high` thinking selector, adds `8K`
output (`1K`/`2K`/`4K`/`8K`, no `512px`), `longRunning: true` (5-minute guard),
native alpha `background` (`not_set`/`auto`/`opaque`/`transparent` →
`imageConfig.background` in uppercase on native `:generateContent`, snake_case
on OpenAI-compat `extra_body.google.image_config`), and `outputFormat`
(`not_set`/`png`/`jpeg` → `generationConfig.responseFormat.image.mimeType`
`IMAGE_PNG`/`IMAGE_JPEG`). Existing `transparentJpeg` schema/UI validation
rejects `background: 'transparent'` with `outputFormat: 'jpeg'`, and
`generationSourceNeedsAlpha` bypasses opt-in reference JPEG compression when
`background == 'transparent'`. Default (`not_set`) payloads remain unchanged.
See `docs/api/nano-banana-3.md` for official specs and pricing.
