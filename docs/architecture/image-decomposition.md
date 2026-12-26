# Image decomposition tasks

The workbench submits cutout, segmentation, layer decomposition, and character
part decomposition as `TaskType.imageDecomposition`. Each submission occupies one queue slot and can process parts sequentially or
with bounded per-task concurrency (`1–3`, default `2` for `characterParts` and
`1` for all other modes and single-part reruns). Cutout generates one PNG, segmentation
generates 2–8 PNGs, decomposition generates an opaque base followed by 3–6
foreground PNGs, and character parts (`characterParts`, document version 2, with
version 1 history still readable) optionally isolate a clean transparent source
at slot 0 followed by 1–16 transparent RGBA character parts ordered by `zIndex`
(supporting `1K`/`2K`, optional differential parts that skip on failure instead
of failing the whole group, and KomaRig `v1`-compatible `landmarks` and rig
metadata). A scoped candidate keeps the slot of its original target, and a
single-part character rerun reuses the adopted ancestor's clean source when
present.

## Durable request and checkpoints

- The generation snapshot holds the original media reference and model,
  channel, protocol, profile and schema identities. The workspace document
  adds the source and route fingerprints, mode, ordered targets, pins,
  correction, and base task ID. It contains file references and metadata.
  At execution, the same source pixels and effective route must be
  available. Keys can rotate on that route. Relinking verifies the new path
  against the saved source fingerprint.
- The document version defines how target instructions are turned into model
  requests. Any incompatible change to that interpretation needs a version
  update that can still read old history safely.
- Before each attempt, the queue stores the slot and attempt number using a
  serialized in-task checkpoint chain so concurrent workers never overwrite each
  other's step transitions. The service validates the response, writes a
  temporary PNG and renames it beside that temporary file. The queue records the
  final file and then publishes progress. Output names are relative to the
  application's `media/decomposition` directory and identify the task, slot
  and attempt.
- In `characterParts`, any Stage 0 background-isolation step (`isPreprocess`)
  runs serially as a barrier before concurrent part workers launch. If a
  worker hits a retryable `429` or pre-acceptance connection failure, a shared
  cooldown gate pauses all workers before dispatching new `sending` checkpoints
  until the backoff window clears. On a fatal required-part failure, workers stop
  dispatching new slots while letting already-in-flight paid responses finish
  saving their checkpoints cleanly.
- In `characterParts`, each saved non-preprocess layer runs through
  `LayerQualityValidator` in a background isolate to check RGB alignment MAE on
  `extract` parts, enclosed interior transparent holes via border flood-fill on
  `amodal` parts, centroid drift against `landmarks` only when
  `landmarksDetected` is true, and composite silhouette coverage against
  transparent clean sources (`compositeCoverage < 0.85`). All QA flags and
  metrics are persisted as advisory metadata without blocking completion,
  confirmation, or adoption, and surface guided single-part retry hints in the
  workbench.
- Optionally before running `characterParts`, `CharacterAnalysisService` sends
  a downscaled character preview to a selected multimodal chat model to infer
  `hasTwinTails`, `hasLongBackHair`, and clamped 14-point `CharacterLandmarks`
  (falling back safely to bust defaults on parse failure). When detected,
  `landmarksDetected = true` enables Phase 3 facial centroid drift QA.
- `DecompositionExportService` exports finished `characterParts` stacks into a
  `komarig/v1` directory (`parts/<z>_<role>.png`, `source.png`, and
  `rig.model.json` with `landmarks`, computed `pivot`, `bounds`, and rig
  attributes) and registers them in `ImageLayerRepository`. Both `layers` and
  `characterParts` results can open directly in `LayerCanvasPage`, which reads
  dimensions from the first transparent overlay when no base image exists.
- On restart the queue reconciles files before opening a connection. A
  complete PNG from an interrupted save can finish its checkpoint locally.
  A send with no recoverable PNG requires confirmation before another
  request. Missing outputs are reconciled by slot. Fully saved jobs can
  finish their bookkeeping without the original file or model credentials.
- Retry and cancellation use the same queue entry in the workbench and task
  list. The queue serializes retry, resume and removal by task ID and waits
  for the existing execution and its final save before rechecking task state.
  Cancellation belongs to the specific execution. Actions for other task IDs
  can proceed independently. Rejected rate
  limits and connections that failed before acceptance use the LLM retry delay
  and cancellation helpers. The queue increments the durable attempt for each
  actual resend. Usage keys include task ID, slot and attempt. The LLM
  accounting journal deduplicates replay.

## Versions and retention

The first successful group becomes the initial result. A rerun remains a
candidate until explicitly adopted. A scoped adoption replaces one slot.
Adoption compares the candidate's recorded base with the current version, and
requires every candidate output. The workbench resolves results through the
adopted task and its ancestors, including tasks outside the recent history
window.

Removing a card from the task list hides any version or open candidate the
workspace still needs. Explicitly discarding a candidate releases its
generated files. Startup cleanup handles abandoned temporary files and
superseded attempts in the app-managed directory. User images and exported
PNGs are outside this cleanup, and workspace outputs stay outside the ordinary
gallery's result scan.

See [the Nano Banana 3 protocol notes](../api/nano-banana-3.md#cutout-segmentation-and-layer-workspace)
for supported routes and model response constraints.
