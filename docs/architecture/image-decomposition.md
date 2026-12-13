# Image decomposition tasks

The workbench submits cutout, segmentation, and layer decomposition as
`TaskType.imageDecomposition`. Each submission occupies one queue slot and
sends targets in order. Cutout generates one PNG, segmentation generates 2–8
PNGs, and decomposition generates an opaque base followed by 3–6 foreground
PNGs. A scoped candidate keeps the slot of its original target.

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
- Before each attempt, the queue stores the slot and attempt number. The
  service validates the response, writes a temporary PNG and renames it
  beside that temporary file. The queue records the final file and then
  publishes progress. Output names are relative to the application's
  `media/decomposition` directory and identify the task, slot and attempt.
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
