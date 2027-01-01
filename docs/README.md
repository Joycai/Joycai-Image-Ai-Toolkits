# Documentation

Start with the [English README](../README.md) or [中文 README](../README_CN.md)
for features and setup. See [TESTING.md](../TESTING.md) for verification commands
and database/widget test helpers.

| Directory | Contents | Maintenance |
|---|---|---|
| [Architecture](architecture/) | Current application behavior, invariants and trade-offs | Update alongside implementation changes. |
| [API reference](api/README.md) | Vendor protocols and compatibility | Recheck against upstream specifications when the wire format changes. |
| [AI agent playbook](ai-agent-playbook/README.md) | Reusable provider and agent guidance | Sync from the source skills described below. |
| [Plans and ledger](plans/README.md) | Work in progress, outstanding verification and historical decisions | Record outcomes in the ledger and retire completed plans. |
| [Testing and validation](testing/README.md) | Platform acceptance, accessibility and release evidence | Check the build and environment before applying a result to a later version. |
| [Release notes](release_notes/) | Selected historical releases | Use [GitHub Releases](https://github.com/Joycai/Joycai-Image-Ai-Toolkits/releases) for the published release history. |

## Architecture notes

Required reading before touching the subsystem each one covers.

* **[LLM three-layer API stack](architecture/llm-three-layer.md)** — the
  protocol / vendor / model layering under `lib/services/llm/`, the single
  dispatcher routing table, the greppable hard-coding red-flag list, and the
  old→new path map for reading pre-refactor documents.
* **[Media adapters](architecture/media-adapters.md)** — MiniMax, DashScope
  and Ark routing, validation and transport decisions.
* **[Gemini images](architecture/gemini-images.md)** — Nano Banana model
  profiles and Vertex integration.
* **[GPT Image](architecture/gpt-image.md)** — application support, streaming
  previews, Batch submission and recovery.
* **[Workflow cancellation and recovery](architecture/workflow-recovery.md)** —
  cancellation markers, persisted checkpoints and confirmation before resuming
  queued workflows after restart.
* **[Local MCP media generation](architecture/mcp-image-server.md)** — desktop connection,
  image and video tools, reference inputs, replay protection and result persistence.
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
  [MAS-06 verification](testing/mas06-credential-protection.md) records the credential tests and their limits.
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

The [API index](api/README.md) covers four protocol families and the
[protocol landscape](api/landscape.md) across deployments and compatibility layers.

* **Shared topics** — [tools](api/tools.md), [streaming](api/streaming.md),
  [reasoning](api/reasoning.md), [usage](api/usage.md) and
  [structured output](api/structured.md).
* **OpenAI** — [Responses](api/responses.md) and
  [GPT Image 2 / 2.5 / 2.6](api/gpt-image-series.md).
* **Google** — [Gemini](api/gemini-api.md), [Interactions](api/gemini-interactions.md),
  [Vertex AI](api/google-cloud-vertex.md), [Gemini images](api/google-api-standard.md),
  [Nano Banana 2.1](api/nano-banana-2.1.md), [Nano Banana 3](api/nano-banana-3.md)
  and [Veo](api/veo.md).
* **Other providers** — [Qianwen/DashScope](api/qianwen-bailian.md),
  [MiniMax](api/minimax.md) and [Volcengine Ark / Seedream](api/volcengine-ark.md).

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
chose not to encrypt and why. The [animation ledger](../plans/README.md)
tracks animation decisions and outstanding checks separately.

## Codex project setup

[`../AGENTS.md`](../AGENTS.md) is the canonical project instruction file.
See the [skill inventory and installation guide](skills.md) for the six Joycai
workflows and optional Dart and Flutter skills. Codex discovers local installs in
`.agents/skills/`. Start a fresh chat after installation.

No project-specific Codex configuration is required by the current setup. Personal
model, sandbox, approval, and MCP preferences stay in the user's Codex configuration.
Claude's local command approvals are not portable Codex configuration; the ignored
`.claude/settings.local.json` and existing `.claude/worktrees/` remain local.
The external playbook source skills listed above are needed only for a requested
re-sync; the checked-in playbook remains readable without installing them.

## Tooling

Run `python3 build_script/check_docs.py` from the repository root after staging
new documents. CI checks tracked Markdown inline links and heading fragments,
index coverage, release and SDK metadata, and the task names in both READMEs.
It also checks explicit Dart paths in root guides, architecture notes, this
index and the screenshot guide. Historical records may refer to retired files.
The check runs offline. Verify vendor claims and external links separately.

* **[Testing and validation index](testing/README.md)** — platform acceptance,
  [custom controls](custom-controls-accessibility-audit.md),
  [gallery keyboard navigation](gallery-keyboard-validation.md),
  [browser keyboard navigation](browser-keyboard-validation.md) and
  [macOS menus](macos-menu-validation.md).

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

[GitHub Releases](https://github.com/Joycai/Joycai-Image-Ai-Toolkits/releases)
is the canonical history of published releases. The [local archive](release_notes/)
contains selected notes from v1.1.0 through v2.3.0 and
[v4.30.0](release_notes/RELEASE_NOTES_v4.30.0.md).
