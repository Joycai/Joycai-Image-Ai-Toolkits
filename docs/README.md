# Documentation

Four kinds of document live here, and the difference between them is the whole
filing system:

| Directory | What it is | Rots when |
|---|---|---|
| [`architecture/`](architecture/) | How a subsystem works **today** — invariants, accepted limits, rejected alternatives. Maintained alongside the code. | The code changes and the note doesn't. Read it before changing that subsystem. |
| [`api/`](api/) | **Protocol facts** about other people's APIs. "What the industry looks like", never "what this project chose". No `lib/` paths, on purpose. | A vendor changes their wire format. |
| [`ai-agent-playbook/`](ai-agent-playbook/) | A reusable spec for building a multi-provider AI layer and an agent runtime, distilled from another project. Written to be dropped into a new repo as a standard. | Rarely — it is about mechanisms, not versions. |
| [`plans/`](plans/) | One-shot construction specs. Deleted once executed; what survives goes into the ledger. | Immediately after landing — that is why they get retired. |

Anything that is a dated snapshot of the code (an audit with `file:line`
references, a phase-completion note, a conformance table) does not get a home
here. It goes stale within one refactor and is more misleading than absent —
request a fresh code review or security review instead.

---

Start with the [English README](../README.md) or [中文 README](../README_CN.md)
for features and setup, and [TESTING.md](../TESTING.md) for verification commands
and database/widget test helpers.

## Architecture notes

Required reading before touching the subsystem each one covers.

* **[LLM three-layer API stack](architecture/llm-three-layer.md)** — the
  protocol / vendor / model layering under `lib/services/llm/`, the single
  dispatcher routing table, the greppable hard-coding red-flag list, and the
  old→new path map for reading pre-refactor documents.
* **[Local MCP media generation](architecture/mcp-image-server.md)** — desktop connection,
  agent tools, reference/edit generation, replay protection and result persistence.
* **[Windows Store build](architecture/windows-store-build.md)** — isolated MSIX
  preparation, Partner Center identity inputs, package guards and provenance.
  [Storage/security validation](testing/windows-store-storage-security.md) records
  WIN-02/WIN-03 native tests and outstanding installed-package acceptance.
  [AI safety acceptance](testing/windows-store-ai-safety.md) records WIN-04 route
  dispositions, sharing/reporting checks and the production packaging blocker.
  [Submission materials](testing/windows-store-submission.md) contain WIN-05 listing
  drafts, privacy review, capability/reviewer notes and outstanding publisher inputs.
  [Release validation](testing/windows-store-release-validation.md) records WIN-06
  preparation artifact/dependency evidence and the deferred installed/WACK matrix.
* **[macOS App Sandbox](architecture/macos-sandbox.md)** — entitlement purposes,
  file authorization boundaries, remaining adaptations and native verification.
  [Isolated MAS-02 acceptance](testing/mas02-native-acceptance.md) records tested cases and limits.
  [MAS-07 distribution verification](testing/mas07-distribution-verification.md) records local store export and signing checks.
  [AI data sharing consent (MAS-04)](architecture/ai-data-sharing.md) defines the transport gate, local decisions, revocation and import boundaries.
  [MAS-04 signed native acceptance](testing/mas04-native-acceptance.md) records isolated consent, restart and MCP checks and their limits.
  [Content safety (MAS-05)](architecture/content-safety.md) records Gemini thresholds, warning-gated editing and reporting limits.
  [Credential protection (MAS-06 / WIN-03)](architecture/credential-protection.md) defines Keychain/DPAPI encryption, migration, failure recovery and signing requirements.
* **[Media usage and cost accounting](architecture/media-accounting.md)** — shared
  ordinary/Batch arithmetic, modality prices, submitted video pricing snapshots,
  incomplete evidence, atomic settlement and durable recovery.
* **[Generation parameters and forms](architecture/generation-parameters.md)** —
  typed schemas, native alias profiles, request/task compatibility, isolated drafts,
  validation and extensible image/video editors within the existing design system.
* **[Image decomposition tasks](architecture/image-decomposition.md)** documents
  cutout, segmentation, layer checkpoints, recovery, and candidate retention.
* **[Prompt Assistant context management](architecture/assistant-context.md)** —
  the elide/compact layers, the `context_window` tri-state, and how
  knowledge-base reads are budgeted and paged.
* **[Design tokens, multi-accent and liquid glass](architecture/design-tokens.md)** —
  where the tokens live, why the greys never follow the accent, the three
  forms the accent may take, the glass grades and their budget, and the
  deliberate divergences from the design spec.
* **[Codex UI design workflow](architecture/ui-design-workflow.md)** — how Codex
  continues UX/UI design in the same visual system, writes implementable briefs,
  and reviews real Flutter renders across sizes, themes and interaction states.
* **[Keyboard shortcuts](architecture/keyboard-shortcuts.md)** — the three
  tiers a key can be claimed at, why anything acting on a selection belongs to
  a focus region rather than to a screen, the text-field gate that has no
  exceptions, and the handful of ways all of this fails silently.

## API reference

[`api/README.md`](api/README.md) is the index: four protocol families, the
three orthogonal axes (family / deployment / compatibility layer), and a file
per topic — [tools](api/tools.md), [streaming](api/streaming.md),
[reasoning](api/reasoning.md), [usage](api/usage.md),
[structured output](api/structured.md), [Responses](api/responses.md) — plus
one per vendor whose wire is its own ([Qianwen/DashScope](api/qianwen-bailian.md),
[MiniMax](api/minimax.md), [Volcengine Ark / Seedream](api/volcengine-ark.md),
[Veo](api/veo.md), [Gemini](api/gemini-api.md),
[Google Cloud (Vertex AI)](api/google-cloud-vertex.md),
[Gemini images](api/google-api-standard.md),
[Nano Banana 2.1](api/nano-banana-2.1.md),
[Nano Banana 3](api/nano-banana-3.md),
[GPT Image 2 / 2.5](api/gpt-image-series.md)).

## AI agent playbook

[`ai-agent-playbook/README.md`](ai-agent-playbook/README.md) — five layers:
process (an [audit playbook](ai-agent-playbook/00-audit-playbook.md), two staged
roadmaps — [protocol](ai-agent-playbook/12-migration-roadmap.md) /
[agent](ai-agent-playbook/12b-agent-roadmap.md) — and the
[knowledge-ingestion protocol](ai-agent-playbook/30-knowledge-ingestion.md));
conclusion matrices ([platforms](ai-agent-playbook/20-platform-matrix.md),
[model × platform × face](ai-agent-playbook/22-model-capability-matrix.md),
[image / video / ASR](ai-agent-playbook/23-media-matrix.md),
[open questions](ai-agent-playbook/31-open-questions.md)); the prose itself
(protocol layer, all four families with Responses included; agent runtime,
sub-agents and long sessions; media generation and speech recognition); two
[pitfall catalogues](ai-agent-playbook/11-pitfalls.md) (protocol /
[agent](ai-agent-playbook/11b-agent-pitfalls.md)); and a
[changelog](ai-agent-playbook/CHANGELOG.md). It is a snapshot of two skills'
references — `ai-agent-architecture` (v2.1.0) and `agent-runtime-architecture`
(synced 2026-09-30); re-sync it from there rather than editing it here. Facts
this repo measures go into the skill first (per its ingestion protocol), then
come back with the next sync.

## Plans and the ledger

[`plans/README.md`](plans/README.md) — which rounds landed, where their
conclusions now live, and **what is still owed**, grouped by round: the
checks that need a real API key (each with its pass/fail criterion), the
deliberate departures from each design brief, and what the security round
chose not to encrypt and why.

## Codex project setup

[`../AGENTS.md`](../AGENTS.md) is the canonical project instruction file.
Repository skills live in [`../.agents/skills/`](../.agents/skills/), including the
project workflows for UI design, localization, task types, providers, versions, and builds.
Codex discovers these files; if migrated skills do not appear in an existing session,
start a fresh chat in this repository.

No project-specific Codex configuration is required by the current setup. Personal
model, sandbox, approval, and MCP preferences stay in the user's Codex configuration.
Claude's local command approvals are not portable Codex configuration; the ignored
`.claude/settings.local.json` and existing `.claude/worktrees/` remain local.
The external playbook source skills listed above are needed only for a requested
re-sync; the checked-in playbook remains readable without installing them.

## Tooling

* **[Windows accessibility validation](windows-accessibility-validation.md)** —
  production-runner probe, semantics regression evidence and outstanding native
  screen-reader acceptance for DESK-01.

* **[UI screenshot harness](ui-screenshot-harness.md)** — renders the real
  screens headlessly at four widths in light and dark, so a layout can be
  looked at instead of inferred. Not a regression gate.

* **Render-performance probe** (`test/screenshots/render_probe.dart`) — the
  same trick for cost instead of looks: mounts the real tree and reports what
  one state change rebuilds, what a whole gesture costs, how many glass layers
  a screen carries, and what an animation drags into its repaint. Run it by
  name, `flutter test test/screenshots/render_probe.dart`; it is deliberately
  not a `*_test.dart` file, so it stays out of CI. Read its header before the
  numbers — the widget counts are the signal, the milliseconds are not. The
  regressions it has already found are pinned by
  `test/screenshots/rebuild_scope_test.dart` and
  `test/core/render_performance_test.dart`.

* **GPU render bench** (`lib/bench/render_bench.dart`) — the raster/GPU side,
  inert unless `RBENCH=1`. Build profile, then drive the exe with
  `RBENCH_SCENE` (`blank`, `aurora-live`/`aurora`, `glass0`…`glass4`,
  `app-lightbox-legacy`/`app-lightbox`, …) at a fixed `RBENCH_SIZE`; it prints
  `FrameTiming` percentiles and a layer census. Three traps:
  * **`rasterDuration` does not see GPU time on Windows.** The app pins Skia on
    ANGLE (`windows/runner/main.cpp`, for video_player_win's DXGI textures),
    which executes asynchronously — a scene reading 0.9ms of raster was really
    11ms of GPU. Read `\GPU Engine(pid_<pid>*engtype_3d)\Running Time` instead.
  * **Check which adapter the process landed on.** The dev machine's display
    hangs off the integrated Radeon, and Windows puts the app there.
  * **Absolute numbers drift up to 2x between sessions** — always take before
    and after in one pass, which is what the `*-live` / `*-legacy` scene pairs
    exist for.

## Release notes

[`release_notes/`](release_notes/) contains historical notes for v1.1.0–v2.3.0
and a v4.30.0 note. See the full release history on
[GitHub Releases](https://github.com/Joycai/Joycai-Image-Ai-Toolkits/releases).
