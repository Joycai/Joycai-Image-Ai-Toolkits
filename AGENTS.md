# AGENTS.md

Cross-platform Flutter desktop/mobile app for AI image and video generation, built
around a multi-vendor LLM layer, for artists and designers working with AI media.

**Version:** 4.34.0 · **Dart SDK:** ^3.14.3 · **Tested on Flutter:** 3.50.3 (CI pins `stable` 3.50.3)

## Codex workflow

This file is the canonical repository guidance. Project skills are installed locally
in `.agents/skills/` following [the installation guide](docs/skills.md).
Use `joycai-ui-design`, `joycai-l10n`, `joycai-add-task-type`,
`joycai-add-llm-provider`, `bump-version`, or `update-build-count` for their
respective workflows. The Dart/Flutter skills in the same directory are reusable
guidance; this repository's architecture rules and verification gates apply to them.

Use `codex/` for new branches. Preserve existing `.claude/worktrees/` checkouts and
local settings: they can contain independent work and detached commits.
Long-term decisions belong in the architecture notes and plan ledgers linked below.
The external source skills for the AI-agent playbook are named in `docs/README.md`;
report their absence if a re-sync is requested and they are unavailable.

## Key Commands

```text
flutter pub get                                    # install dependencies
dart tool/merge_l10n.dart                           # merge l10n sources (after editing .arb files)
flutter gen-l10n                                   # generate l10n only after the merge succeeds
flutter run                                        # run the app
dart format lib test tool                          # gate 0 — page width 100, set in analysis_options.yaml
flutter analyze                                    # gate 1 — must print "No issues found!"
flutter test -x screenshots                        # gate 2 — everything but the screenshot harness
flutter test -t golden test/golden                  # component goldens (four controls and three glass sheets)
flutter build macos                                # or windows / linux / apk / ipa
flutter test test/screenshots                      # render every screen to build/ui-screenshots/*.png
dart run tool/architecture_metrics.dart            # file and library sizes, estimated method sizes, dependency cycles
dart run tool/screenshot_diff.dart compare         # HTML diff report after snapshot + re-render
flutter test test/screenshots/component_gallery_test.dart  # every component, 8 theme seeds × light/dark
flutter test test/screenshots/render_probe.dart    # UI-thread rebuild/repaint cost (not in CI)
```

**All three gates must be green after every code change, before any commit.** CI
(`.github/workflows/flutter-ci.yml`) runs format (`--set-exit-if-changed`) then analyze
in one job and shards the non-screenshot/non-golden tests across three runners.
The dedicated Ubuntu job runs all seven component goldens. Only the four controls
sheets use separate macOS baselines (see [TESTING.md](TESTING.md)).
A commit that only reformats goes into `.git-blame-ignore-revs`. The `screenshots` tag
(`dart_test.yaml`) marks harness files that write PNGs and assert nothing (enforced by
`test/architecture/test_hygiene_scan_test.dart`);
`rebuild_scope_test.dart` sits beside them but asserts, so it stays in the gate. `CATALOG=1`
launches the standalone interactive design catalog (`lib/bench/design_catalog.dart`).

## Project Map

`lib/` — each top-level folder is a layer (see *Layering* below).

```
main.dart          MultiProvider root → MyApp → AppWindowFrame → MainNavigationScreen
core/              Responsive breakpoints, AppConstants/enums, AppPaths, file utils, design_tokens,
                     (incl. AppDock, the phone dock's size), app_theme, app_semantic_colors, theme_accent,
                     app_shortcuts (the one keyboard-shortcut table), workbench_tab (stable tab IDs)
l10n/              generated (`app_localizations*.dart` — never edit; sources are l10n/src/<lang>/<module>.arb)
                     plus hand-written `localizations_delegates.dart` (for `material_ui`/`cupertino_ui`)
models/            LLMModel, LLMChannel, PricingGroup, Prompt/SystemPrompt (+ PresetOutputKind), PromptTag, PromptHistoryEntry,
                     TaskItem (+ TaskType, TaskEvent), TokenUsage (one billed request; owns its
                     cost arithmetic) + UsageCheckpoint, AppImage, BrowserFile, LogEntry,
                     ImageLayer (a saved Seedream layer decomposition), workflow/ (graph, batch and run documents)
services/          all business logic, in domain folders only:
  llm/               the API stack — llm_service (facade) · llm_dispatcher (the ONLY routing table) ·
                       execution/ (request preflight, retry waits, streaming, video operations) ·
                       protocols/ (layer 1, wire formats) · vendors/ (layer 2, VendorProfile registry,
                       ProtocolFamily; platforms = PlatformProfile + RouteKind) · model_descriptor +
                       model_family (layer 3, the only place model-id sniffing is allowed) ·
                       context_budget (sole reader of a context window) · channel_routes (a channel's
                       routes, v45 document) · model_routes (RouteParams, RoutedChannel = the channel
                       as one model sees it) · endpoint (URL normalization) · llm_response_replay (tool loops)
  db/                DatabaseService facade · database_connection (DatabaseConnection owns SQLite,
                       settings and credentials. Repositories take RepositoryContext via db: and
                       default to the shared connection. DatabaseService implements that interface
                       so callers can inject the same test or production database.) ·
                       database_migrations (onCreate + onUpgrade in lockstep) ·
                       repositories/ (model, prompt, task, usage, assistant session/note, cookie,
                       image_layer, workflow) · backup/ (format, export, restore, catalogue ID remapping,
                       prompt and workflow import)
  tasks/             task_queue_service (dispatch, concurrency, Stream<TaskEvent>, ETA) ·
                       execution/ (TaskExecutionContext, TaskAttempt and individual executors) ·
                       workflow_tasks (queue adapter) · recovery/ (cancellation and restart policy) ·
                       task_list_ordering ·
                       ai_rename_agent · ai_rename_review (neither deletes a file the run placed)
  workflow/          workflow_validator · workflow_signature · workflow_inputs · workflow_model_resolver ·
                       workflow_process_policy · execution/ (DAG and batch scheduling, node handlers,
                       immutable run transitions) · workflow_node_runner (provider and filesystem I/O)
  privacy/           ai_consent_service takes AiConsentStore from main before restoring queued work
  assistant/         Prompt Assistant — prompt_optimizer_agent facade · execution/ (turn policy,
                       runner and request) · prompt_optimizer_session (history repair and session
                       actions as parts) · assistant_context_window · context/ (compaction) ·
                       assistant_toolset · assistant_tool_calls · tools/ (delegation and notes) ·
                       persistence/ (session and images) · sub_agent_runner · knowledge_base_* ·
                       prompt_provenance
  catalogue/         what backs the models page (ordering, id uniqueness, context/output scales,
                       route_switching, channel_merge + its executor) — not llm/
  files/ media/ system/ billing/   filesystem ops · image/video/scraping · host adapters +
                       ui_prefs (the panel widths screens persist) · spec billing
state/             ChangeNotifier singletons: AppState (app_state{,_data,_workbench}.dart), GalleryState,
                     FileBrowserState, FileStagingState, DownloaderState, ModelListState,
                     WorkbenchUIState, TaskListState, LogState, ImageProcessingState,
                     WorkflowState (WorkflowEditor, WorkflowRunController, WorkflowReviewDrafts)
widgets/           shared UI, in domain folders only:
  ui/ glass/ drag/   the design system — app_* controls, generic inputs, drawing primitives,
                       listenable_selector (a Selector for a plain Listenable)
  shell/             nav chrome: window frame, top bar, phone dock, destinations, shell_cover, baked_backdrop
  media/             shared preview dialog and handlers
  models/ tasks/ settings/ files/ dialogs/
screens/           workbench · workflow · browser · batch · downloader · prompts · settings · metrics · models · wizard
bench/             render_bench.dart — GPU benchmark, inert unless RBENCH=1
```

Protocol files are named `<family>_<surface>_protocol.dart` (openai chat/responses/images/videos,
xai, gemini chat/interactions/imagen/veo, anthropic, dashscope, minimax, midjourney, ark images); shared `*_payload`,
`openai_chat_parsing`, `streaming_tool_calls`, `inline_think` and `chat_image_extraction` are
reused across families. The anthropic protocol is split over seven `anthropic_*` files —
mapped in the LLM architecture note.

**Task types** (`TaskType`): `imageProcess` · `imageDownload` · `promptRefine` · `aiRename` · `videoGenerate` · `imageDecomposition` · `workflowRun`
**Protocol families** (`ProtocolFamily`): `openai` · `gemini` · `anthropic` · `midjourney` · `dashscope`

Workflow checkpoints carry the same run in `tasks.parameters` and `workflow_runs`. Use
`TaskRepository.saveTask` to commit both together. Keep draft batch values in the editor and
submit only `WorkflowBatchConfig.resolveRows` output. Existing queued tasks use their frozen rows.

## Read Before You Touch

Each note records invariants that fail silently when broken, and alternatives already
tried and rejected.

| Touching… | Read first |
|---|---|
| designing, reviewing or improving UX/UI | [docs/architecture/ui-design-workflow.md](docs/architecture/ui-design-workflow.md) and the `joycai-ui-design` skill — Codex continues the existing visual system, from brief through rendered review |
| anything under `lib/services/llm/` | [docs/architecture/llm-three-layer.md](docs/architecture/llm-three-layer.md) — layering, routing table, greppable red-flag list |
| `services/assistant/` (esp. `assistant_context_window.dart`), `context_budget.dart`, `knowledge_base_service.dart` | [docs/architecture/assistant-context.md](docs/architecture/assistant-context.md) — elide/compact layers, `context_window` tri-state, knowledge paging |
| `design_tokens.dart`, `app_semantic_colors.dart`, `app_theme.dart`, any accent/status colour in `widgets/` | [docs/architecture/design-tokens.md](docs/architecture/design-tokens.md) — one spec blue → 8 seeds, `onAccentTint`, alpha ladder, colours that must *not* follow the seed |
| `core/app_shortcuts.dart`, `widgets/ui/focus_pane.dart`, any `onKeyEvent` in a screen | [docs/architecture/keyboard-shortcuts.md](docs/architecture/keyboard-shortcuts.md) — the three tiers, why selection keys belong to a focus region, and the handful of things that fail silently |
| proposing a new round of work | [docs/plans/README.md](docs/plans/README.md) (executed rounds, **what is still owed**) and [plans/README.md](plans/README.md) (animation plans, and effects ruled deliberate — do not "fix" those). Check the ledger before reopening work. Completed plans are usually deleted, with selected evidence retained in `docs/plans/archive/` |

[docs/README.md](docs/README.md) indexes the rest: protocol facts (`docs/api/`), the
AI-agent playbook, and the tooling (screenshot harness, render probe, GPU bench).

## Development Rules

### Layering

`lib/` directories are ranked; a file may import its own directory plus anything of
strictly **lower** rank — never sideways, never up:

`core`, `l10n` (0) → `models` (1) → `services` (2) → `state` (3) → `widgets` (4) → `screens` (5) → `bench` (6) → `main.dart` (7)

- A service may not read `AppState` — pass the value in, or park it beside the thing that
  needs it (`LLMDebugLogger.enabled`). A shared widget may not import a screen — inject
  the dependency (`AppRunConsole`'s `onExpand`).
- **`widgets/` and `services/` keep nothing in their root.** Every file sits in a domain
  folder. And `lib/widgets/` means *more than one feature uses it*: a widget that only
  one screen reaches, directly or through other widgets, belongs under that screen
  (the design system is exempt; `main.dart` counts as the shell, not a screen; `bench`
  is not a feature, so a widget only it and one screen reach is still that screen's).
- **The design system (`widgets/{ui,glass,drag}`) imports only `core`, `l10n` and
  itself.** When a primitive seems to need something higher, either it is not a
  primitive or the dependency belongs lower (the dock's size became `AppDock` in
  `core/design_tokens.dart` so `AppSnackbar` could clear it).
- **Business logic belongs in `lib/services/`**, not in widgets or screens.
- **LLM layering:** no model-id sniffing outside `model_family.dart`/`model_descriptor.dart`;
  no `vendor.id`/channel-type string comparisons outside `vendors/` and `llm_dispatcher.dart`;
  every routing branch lives in `llm_dispatcher.dart`.

`test/source_layout_test.dart` enforces the import rules (ranks, no cycles, empty roots,
no single-screen widget in `widgets/`, Flutter-free models — how a model looks is a widget-layer extension, `widgets/files/file_visuals.dart` —
the design-system boundary, no relative import climbing out of `lib/`, and that `test/`
mirrors this layout with nothing loose in its own root — bar this test and
`flutter_test_config.dart`, which flutter_test only finds there — or in `test/services/`,
`test/widgets/` or `test/screens/`) and prints the offending file and line. A genuinely
new layer or folder means changing that test on purpose.

A test file goes where its subject lives: `test/<layer>/` and `test/services|widgets|screens/<domain>/`
mirror the matching `lib/` folder. Classify by what the test actually exercises, not its
file name. `test/app/` takes whole-app/navigation tests with no single screen (including
`layout_invariants_test.dart`); `test/architecture/` takes repo-wide audits that read source
rather than exercise one module; `test/golden/` holds deterministic component golden tests.

### State and data

- Use the existing state classes; never a `StatefulWidget` for shared or persistent data.
- **Hand out a new list/object before `notifyListeners()` — never mutate in place.**
  List identity is the only signal a `select` has; `rebuild_scope_test.dart` pins this.
  `TaskQueueService.queue` goes further and is a new unmodifiable list on *every*
  notification: a `TaskItem` is mutable, so a change of status leaves nothing in the
  list to compare (`state_list_identity_test.dart`). Tests seed it with `setQueueForTest`.
- **Take the database, don't fetch it.** Every state class, repository and
  DB-reading service has an optional `DatabaseService` on its constructor
  (`database:` on a state or service, `db:` on a repository) defaulting to the
  singleton; `AppState` hands its own down to every sub-state and to the task
  queue. Keep new ones that way, and in tests inject `openTestDatabase()`
  (`test/support/in_memory_database.dart`) instead of reaching for the real
  file through `usePrivateDataDir`. **The UI layer never constructs one:** a
  screen or widget reads a state's cached field, calls a state method (which
  refreshes what it cached), owns a screen controller that takes `database:`
  (`UsageController`), or calls a service (`FileRenameService`). No
  `DatabaseService()` / `XxxRepository()` in `screens/` or `widgets/` except as
  a constructor's `_db = database ?? DatabaseService()` initializer default —
  `test/architecture/ui_database_access_scan_test.dart` scans for it.
- **No database call under `testWidgets`' fake clock** — `test/support/fake_async_database_rule.dart`
  fails any test that reads `DatabaseService.database` under it, with the call's stack
  (a `Database` fetched earlier and *used* under it gets past — don't hold one).
  Build `AppState()` in `setUpAll`, and put an action that reaches the database *together
  with the frame it asks for* in real async; the helpers are in `test/support/real_async.dart`.
  Before asserting, wait on a state (`inRealAsyncUntil`) — never on a number of pumps or
  a sleep; `databaseIdle` lets loads land before a frame, and can return mid-transaction.
  A bare `tester.runAsync` swallows what its body throws — use `runAsyncRethrowing`.
- **A column with a writer of its own is never written by a whole-row `update…`.**
  `sort_order` (`update…Order`) and a model's ETA trio (`updateModelEstimation`) are
  stripped in the repository, so an editor saving the row it opened cannot undo a
  reorder or an estimate that landed since. A column with no such writer
  (`prompt_tags.is_system`) is the editor's to carry over from that row.
  `test/services/db/edit_keeps_unedited_columns_test.dart` pins both halves.
- All user data goes through `DatabaseService` and the repositories. Never persist a column
  derivable from another table (the deleted `llm_models.type` — see the v32 migration).
  Every schema change needs an `onUpgrade` step **and** the matching `onCreate` call.

### UI

- **Design continuity:** use `joycai-ui-design` for UX/UI work. Preserve the warm-stone
  neutrals, paired accents, token scales and control-layer glass in the design-token
  note. Codex owns new design briefs and implementation reviews; historical Claude
  Design frame IDs remain provenance. Do not require the old design service for new work.
- **Responsive:** every change must work on Mobile (<600px), Tablet (<1000px) and Desktop
  (≥1000px) via `Responsive`/`ResponsiveBuilder` (`lib/core/responsive.dart`). File Browser
  and Downloader are hidden on mobile *platforms* (`desktopOnly` in
  `widgets/shell/app_destinations.dart`) — a platform gate, not a width gate, so both still
  render in a narrow desktop window.
- **See, don't infer:** run the screenshot harness and open `build/ui-screenshots/` — real
  screens with seeded data at 390 / 834 / 1024 / 1440, light and dark. Overflows are printed,
  not asserted ([docs/ui-screenshot-harness.md](docs/ui-screenshot-harness.md)). For accent
  or status colour use `component_gallery_test.dart` — the only way to see whether a colour
  rule survives a seed change; `shoot()` also takes an `accent` for a whole screen.
- **Render performance — measure, don't reason, and know which thread you measure.**
  UI thread: `render_probe.dart`; its findings are pinned by `rebuild_scope_test.dart` and
  `test/core/render_performance_test.dart`. GPU: `lib/bench/render_bench.dart` — read its traps in
  [docs/README.md](docs/README.md#tooling) first (on Windows `rasterDuration` misses GPU time;
  numbers drift 2x between sessions, so take before and after in one pass).
  Already stopped: the window ground is one baked image (`widgets/shell/baked_backdrop.dart`),
  and a settled full-screen cover stops the shell under it (`widgets/shell/shell_cover.dart`).
  Both are pinned by tests that assert the mechanism, never a frame time.

### Shell

Detect the host OS before running shell commands — no Unix commands on Windows, no
PowerShell on macOS/Linux, no trial-and-error retries. On Windows PowerShell,
run dependent commands separately and check `$LASTEXITCODE` before continuing;
a semicolon does not stop after a failed command. Adapt Bash examples to the host
shell, including `&&` chains and backslash line continuations.

## Localization

Languages: `en`, `zh`, `zh_Hant`, `ja` — **update all four together** (the `joycai-l10n`
skill has the checklist).

1. Edit `lib/l10n/src/<lang>/<module>.arb`. **Never** edit `lib/l10n/app_*.arb` — generated.
2. Run `dart tool/merge_l10n.dart`; after it succeeds, run `flutter gen-l10n`.

## Extension Patterns

- **New task type** (skill: `joycai-add-task-type`): add a `TaskType` value in
  `lib/models/task_item.dart`. For an ordinary task, implement an extension on `TaskAttempt`
  under `lib/services/tasks/execution/` (see `download_executor.dart`), export it from
  `task_executors.dart` and dispatch it in `_executeOrdinaryTask()` in `task_queue_service.dart`.
  Use the attempt's cancellation probe and injected context. The queue owns scheduling and
  terminal status persistence. `addTask()` needs no change.
- **New LLM vendor** (OpenAI/Gemini-compatible; skill: `joycai-add-llm-provider`): add a
  `VendorProfile` in `lib/services/llm/vendors/vendors.dart` → add a preset in
  `widgets/models/channel_provider_presets.dart` (the one catalogue the add-channel rail,
  preset overlay and first-run all read).
- **New wire protocol:** implement `lib/services/llm/protocols/protocol.dart` → add a
  `WireProtocol` value (and a `ProtocolFamily` only if the auth/discovery shape is genuinely
  new) → extend the switches in `llm_dispatcher.dart`.
