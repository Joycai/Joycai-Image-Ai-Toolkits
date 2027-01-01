# UI Screenshot Harness

Renders the real app, headlessly, at several window sizes and writes PNGs you
can look at. It exists so an agent (or anyone without the app in front of them)
can debug layout instead of guessing from source.

```bash
flutter test test/screenshots
```

```bash
flutter test test/screenshots --plain-name workbench
```

```bash
flutter test --dart-define=STRICT_SCREENSHOTS=true test/screenshots/app_screens_workflow_test.dart
flutter test test/screenshots/component_gallery_test.dart
```

## What gets rendered

[`shootMatrix()`](../test/screenshots/harness/suite.dart) renders each desktop
destination at 390, 834, 1024 and 1440 px in light mode and at 1440 px in dark
mode. The [screen list and sizes](../test/screenshots/harness/shoot.dart) cover
the workbench, workflow canvas, file browser, tasks, downloader, prompts, models,
usage and settings. Individual suites add variants such as the
[workflow canvas](../test/screenshots/app_screens_workflow_test.dart) in dark
mode at the other widths, batch editing and review.

Look in `build/ui-screenshots/` for
`<screen>_<size>_<brightness>[_<accent>][_<suffix>].png`. The
[component gallery](../test/screenshots/component_gallery_test.dart) writes
separate `gallery_*.png` and `markdown_*.png` sheets for each preset accent
in both themes.

The screenshot comparator overwrites PNGs and accepts pixel differences. CI
checks [layout invariants](../test/app/layout_invariants_test.dart) and
[component goldens](../test/golden/) separately. The `screenshots` tag keeps
render-only tests out of the normal gate. Naming the directory also runs
assertion-based tests that live alongside them.

**Check the console for layout errors.** By default, `shoot()` logs exceptions
caught during pumping and writes the PNG. With
`--dart-define=STRICT_SCREENSHOTS=true`, it fails after writing the PNG if it
caught any exceptions. This flag applies to `shoot()`. The component gallery
calls `matchesGoldenFile` directly.

```
[prompts_tablet_light] exception during pump: A RenderFlex overflowed by 113 pixels on the right.
```

Use `dart run tool/screenshot_diff.dart snapshot` before UI edits and
`dart run tool/screenshot_diff.dart compare` after rerendering the same suite to generate
`build/ui-screenshots-diff/index.html` with side-by-side baseline/current/diff
views. Retire one-off `*_shots_test.dart` files once their checks are absorbed
into `test/app/layout_invariants_test.dart` or widget contract tests.

## Fixture setup

Each screen suite renders the desktop widget tree with SQLite data and local
image files. [`setUpScreenSuite()`](../test/screenshots/harness/suite.dart)
gives each test file its own temporary directory and database so suites can run
in parallel. Add a new shot to the suite for its area after the base matrix.

## File map

| File | Responsibility |
|---|---|
| `test/screenshots/flutter_test_config.dart` | Loads real fonts; installs the always-overwrite golden comparator; disables the debug banner |
| `test/screenshots/fonts/` | NotoSansSC (all UI text, aliased to the OS family names) and Cascadia Mono (every name in the mono stack, OFL text beside it) — why each is needed is in `_loadFonts` |
| `test/screenshots/app_screens_*_test.dart` | The screen × size matrix and each area's state variants, one file per area |
| `test/screenshots/harness/suite.dart` | Per-file fixture setup, `shootMatrix()` and `settle()` |
| `test/screenshots/harness/fixture_env.dart` | Temp directory tree, sqflite ffi, path_provider and plugin channel mocks |
| `test/screenshots/harness/fixture_seed.dart` | Database rows and generated PNG fixtures |
| `test/screenshots/harness/shoot.dart` | `shoot()`, the `AppScreen` enum and `kShotSizes` |
| `test/screenshots/component_gallery_test.dart` | Component and Markdown sheets for every accent in both themes |

## Extending it

**A new size** — add to `kShotSizes` in `harness/shoot.dart`.

**A different accent** — `shoot(..., accent: AppConstants.presetThemes['Rose'])`.
The accent name goes into the filename, so two accents never overwrite each
other's PNG. For accent or status colour changes, review both gallery sheets
under all preset accents in light and dark modes.

**A variant** (a tab, an open dialog, a different view mode) — add a
`testWidgets` with `suffix:` plus one of the hooks. `before` runs after the
singleton is configured but before the first pump, for state a screen reads on
mount; `after` runs on the settled tree, for taps. `before` runs in real async
(so it may write a file or a persisted setting, and must not call `runAsync`
itself); `after` runs under the fake clock.

Use the [stable tab IDs](../lib/core/workbench_tab.dart) when selecting a tool.

```dart
testWidgets('workbench @ desktop, comparator tab', (WidgetTester tester) async {
  await shoot(
    tester,
    env: env,
    screen: AppScreen.workbench,
    size: kShotSizes.last,
    suffix: 'comparator',
    before: (_) async => AppState().setWorkbenchTab(WorkbenchTab.comparator),
  );
});
```

Pick the hook by what the screen does on mount, not by what is convenient.
Seeding a gallery selection in `before` looks like it works — the count is
right — and then photographs as empty, because the workbench rescans on mount
and the scan rebuilds the `AppImage` list the selection was made against. That
kind of state belongs in `after`. The `_workbenchTabs` table in
`app_screens_workbench_tabs_test.dart` carries a `seedOnSettled` flag for exactly this.

**Workbench tools.** The matrix starts on image generation.
[`_workbenchTabs`](../test/screenshots/app_screens_workbench_tabs_test.dart)
adds selection, comparison, mask, crop, assistant and video states. The
[image processing workspace](../test/screenshots/image_processing_workspace_test.dart)
has a separate fixture with simulated layer results.

**Locale.** `shoot()` defaults to `zh`. Pass `locale: const Locale('ja')` and a
distinct suffix to preserve both renders.

**Seed data.** Extend [`seedFixtures()`](../test/screenshots/harness/fixture_seed.dart)
and its area-specific seeders before creating `AppState()`.

## Constraints worth knowing before you change it

**`flutter_test_config.dart` must stay in `test/screenshots/`.** flutter_tools
walks up from the test file's own directory and takes the first hit. At `test/`
it would apply to all the other test files, changing their text metrics — and
several of them assert on layout and overflow. (`test/` has one of its own, which
installs the database rule and a test consent store. The screenshot configuration
shadows it and installs both as well.)

**Setup order is load-bearing.** `installFixtureEnv` must run before the first
`AppState()` call: `AppState` is a singleton whose `GalleryState` /
`FileBrowserState` / `TaskQueueService` fields each fire an async database read
from their constructors, so the DB path is chosen before you can await anything.
Seeding must precede `loadSettings()`.

**Seed `setup_completed`.** Without that row `AppState.loadSettings` sets
`setupCompleted = false` and `_checkFirstRun` pushes `SetupWizard` over
everything — every shot becomes the wizard.

**Never seed `concurrency_limit`.** `loadSettings` only calls
`taskQueue.updateConcurrency` when the row exists, and that path reaches
`_attemptNextExecution()`, which would fire real LLM requests for the seeded
pending tasks.

**Simulate a running task after startup.** During queue restoration,
[`cleanupStuckTasks()`](../lib/services/db/repositories/task_repository.dart)
moves interrupted Batch submissions to `awaitingRemote`. Video and asynchronous
DashScope image tasks with saved operation IDs return to `pending`, as do
interrupted image decomposition tasks. Workflow runs have their own
[checkpoint recovery](architecture/workflow-recovery.md). Remaining
`processing` rows become `failed`.

For a running card, `markOneTaskRunning()` changes a pending task in memory
after loading and calls `refreshQueue()` to notify listeners without executing
work. To replace the unmodifiable queue, use `setQueueForTest()`. The
[workflow recovery fixture](../test/screenshots/workflow_recovery_screens_test.dart)
uses `restored: true` to show a pending workflow awaiting confirmation.

**Async work needs `runAsync`.** The `compute()` isolates behind the gallery and
browser scans make no progress inside the fake-async zone. The first scan
happens in `setUpAll` (real async); inside a test everything async goes through
`tester.runAsync` — by way of the helpers in the next paragraph, not bare.
`FileImage` decoding is asynchronous too, which is why `shoot` precaches every
fixture image before the final pump — skip that and every thumbnail captures
blank.

**No database call under the fake clock — enforced.** Both
`flutter_test_config.dart` files install
`test/support/fake_async_database_rule.dart`, which fails any test in which
`DatabaseService.database` was read under `testWidgets`' fake clock, with the
stack of the call. Such a call is a race with the runner's disk (it read as
Linux-only CI flakes for a while), and one still in flight when the test ends
holds sqflite's lock for every test after it. In an `after` hook or a test
body, put the action that reaches the database *and the frame it asks for* —
the pump is what mounts a panel that loads on mount — inside real async:
`actInRealAsync` here, `inRealAsync` / `inRealAsyncUntil` /
`pumpWidgetInRealAsync` / `useRealAsyncAppState` in
`test/support/real_async.dart`. For assertions, use `inRealAsyncUntil` with an observable state.
`databaseIdle` can return during a transaction. A bare `tester.runAsync` swallows what its body throws — a
finder that matched nothing becomes a line of log and a wrong picture — so use
those helpers, or `runAsyncRethrowing`; `mountApp` runs `before` through it.

**An image load must not outlive its test.** The image cache is process-wide,
and a load started by a pump outside `runAsync` belongs to that test's
fake-async zone. When the test ends nothing flushes that zone again, so the
load stays pending for good — and the next `precacheImage` of the same path is
handed the same completer and never returns. That hung `render_probe.dart` from
its second test on. `mountApp` calls `dropUnfinishedImageLoads()` on the way in
and registers it as a teardown; a harness file that precaches without going
through `mountApp` relies on the teardown of the test before it. The warm-up
also bounds each image at 10 real seconds and throws `WarmUpStalled` with the
path, because an unbounded wait does not fail a test, it hangs the process until
CI's job timeout. `test/app/mount_app_unfinished_image_load_test.dart` pins all of it.

**Mobile size and platform are independent.** On desktop, a 390 px window
still offers File Browser and Downloader. To exercise Android/iOS destination
filtering, set [`AppDestination.debugIsMobilePlatformOverride`](../lib/widgets/shell/app_destinations.dart)
to `true` and reset it in `finally`, as shown in the
[layout tests](../test/app/layout_invariants_test.dart).

**Timestamps are anchored to the real clock.** `kSeedNow` is `DateTime.now()`,
deliberately: the task list and usage screens render relative times, so a pinned
date drifts out of the present and renders as nonsense. Only the usage row
distribution is deterministic (a seeded LCG).

## Escape hatch: higher resolution

Captures are 1× — a 1440×900 window produces a 1440×900 PNG, which is about the
largest an agent can read without downsampling. If you ever need 2×,
`captureImage` is exported from `package:flutter_test` and can replace
`matchesGoldenFile` with a hand-rolled `toImage(pixelRatio: 2.0)` + write. It
was left out on purpose: `matchesGoldenFile` already handles the repaint-boundary
walk, the `runAsync` wrapping and the PNG encode correctly.
