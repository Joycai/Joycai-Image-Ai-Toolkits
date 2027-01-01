# Testing Strategy

Use Flutter 3.50.3, matching [CI](.github/workflows/flutter-ci.yml). Run commands
from the repository root after `flutter pub get`. If localization sources changed,
run `dart tool/merge_l10n.dart` successfully before `flutter gen-l10n`.

## Required checks

All three gates must pass after code changes and before committing:

```bash
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test -x screenshots
```

To apply formatting first, use `dart format lib test tool`. Analysis must report
`No issues found!`. CI runs formatting and analysis in one job and distributes
non-screenshot, non-golden test files across three parallel jobs. A separate
Ubuntu 24.04 job runs the component goldens.

For a focused check, name a file, for example:

```bash
flutter test test/source_layout_test.dart
```

Tests mirror their subjects under `test/core/`, `test/models/`, `test/services/`,
`test/state/`, `test/widgets/`, and `test/screens/`. Whole-app tests live in
`test/app/`; source audits live in `test/architecture/`. The source-layout test
enforces layer imports, domain folders, and design-system boundaries. See
[AGENTS.md](AGENTS.md) for the full architecture rules.

## Database and widget test helpers

Tests use `flutter_test`. Database tests use real SQLite through
`sqflite_common_ffi`, with isolated databases rather than a mocked SQL API.

- Initialize FFI with `sqfliteFfiInit()`, then use `openTestDatabase()` and
  `closeTestDatabase()` from [in_memory_database.dart](test/support/in_memory_database.dart).
  Inject the returned service through `database:` (states/services) or `db:`
  (repositories). It creates the current schema but does not seed shipped presets.
- Repositories accept the six storage operations in
  [RepositoryContext](lib/services/db/database_connection.dart). Both
  `DatabaseService` and the default connection implement that contract.
  Keep repository imports independent of the facade. Use
  [database_connection_test.dart](test/services/db/database_connection_test.dart)
  to check concurrent first access, the fake-clock hook and isolation from
  a separately injected database. Startup runs credential migration, preset
  sync, legacy cookie cleanup and image-layer indexing on the open handle
  before exposing it to callers.
- Keep database calls out of `testWidgets`' fake clock. The per-file
  [test configuration](test/flutter_test_config.dart) installs a rule that fails
  database access under that clock.
- For whole-app fixtures, initialize `AppState` in real async (`setUpAll` or
  `useRealAsyncAppState`). Use `pumpWidgetInRealAsync` / `inRealAsync` for mounting
  or actions that start database work, including the frame they request.
- Before asserting a write's outcome, use `inRealAsyncUntil` with an observable
  state condition. `databaseIdle` only waits for loads; it can return during a
  transaction. `runAsyncRethrowing` propagates failures from real async work.
  These helpers live in [real_async.dart](test/support/real_async.dart).

Set the widget test viewport for the layout being exercised. Tests do not share
a global 1920×1080 viewport; responsive coverage includes phone, tablet, and
desktop sizes.

## Visual and layout verification

The project uses a four-layer UI verification model:

1. **Static source guards** (`test/architecture/`): `design_token_scan_test.dart` ratchets raw `Color(0x...)`, `Colors.<named>`, `fontSize`, and `BorderRadius.circular(...)` literals in `lib/screens/` and `lib/widgets/`, while `test_hygiene_scan_test.dart` forbids `expect()` calls inside `@Tags(['screenshots'])` files so assertions are never silently skipped by CI.
2. **Component theme & overlay contracts**: `test/widgets/ui/design_system_theme_contract_test.dart` and `test/widgets/glass/glass_theme_contract_test.dart` assert neutral invariance, accent bindings across all 8 presets × light/dark, reduced-effects fallbacks, real `Tooltip`/`AppSnackBar`/`AppGlassMenu` overlays, and rendered WCAG AA contrast.
3. **[CI layout invariants](test/app/layout_invariants_test.dart)** check every destination in Chinese at 390, 834, 1024 and 1440 px in light mode and at 390 and 1440 px in dark mode. Separate cases cover selected screens in English, Windows compact density, mobile destination filtering and workbench tab IDs 0–5. The tests use real fonts and check for exceptions, clipped controls and more than four visible `BackdropFilter` layers.
4. **Component goldens & interactive/screenshot review**:
   - **Component goldens** run with `flutter test -t golden test/golden`. Expect seven tests with no skips. The four controls sheets cover Blue and Orange in light and dark themes. The three glass sheets cover light, dark and reduced effects. The harness loads the checked-in Noto Sans SC and Cascadia Mono fonts and the SDK's Material icons. All sheets use the same [1.5% pixel tolerance](test/support/tolerant_golden_comparator.dart).
   - **Baseline selection** depends on the host running the test. The controls use `test/golden/goldens/macos/` on macOS because text and icon rasterization differed from the Linux render by 1.88–1.89%. Other hosts use the Linux controls in `test/golden/goldens/`. All hosts share the glass sheets in that directory.
   - **Reviewing changes** starts with the master, test image and diff in `test/golden/failures/` or the Ubuntu job's `golden-failures` artifact. Check the SDK and fonts, then inspect layout, labels, icons and colors. For an intentional change, run `flutter test --update-goldens test/golden --plain-name 'controls golden'` on macOS and Ubuntu to refresh the controls for each host. Review the changed PNGs and rerun all seven tests without the update flag. Keep the shared glass baselines out of controls-only updates.
   - **Live previews & Desktop Catalog**: `@Preview` definitions in `lib/widgets/ui/ui_previews.dart` and `lib/widgets/glass/glass_previews.dart`, plus the standalone interactive catalog launched via `CATALOG=1` (`lib/bench/design_catalog.dart`).
   - **Full-screen screenshot harness** (`test/screenshots/`):

```bash
flutter test test/screenshots
flutter test --dart-define=STRICT_SCREENSHOTS=true test/screenshots/app_screens_workflow_test.dart
flutter test test/screenshots/component_gallery_test.dart
```

The [screenshot harness](docs/ui-screenshot-harness.md) writes PNGs to
`build/ui-screenshots/`. Review the console for layout exceptions. Tests using
`shoot()` can opt into failure after capture with `STRICT_SCREENSHOTS=true`.
The component gallery separately renders component and Markdown sheets for
each accent in both themes.

For a visual comparison, run `dart run tool/screenshot_diff.dart snapshot`
after rendering the baseline. After editing, rerender the same tests, run
`dart run tool/screenshot_diff.dart compare` and open
`build/ui-screenshots-diff/index.html`.

The `screenshots` tag excludes render-only tests from the normal gate.
These overwrite PNGs without checking pixel equality. Assertion-based tests
alongside them, such as `rebuild_scope_test.dart`, remain in the normal gate.

## Performance verification

```bash
flutter test test/screenshots/render_probe.dart
```

The render probe measures UI-tree rebuild/repaint scope. It is explicitly invoked
and is not a `*_test.dart` file. Existing regressions are covered by
`test/screenshots/rebuild_scope_test.dart` and `test/core/render_performance_test.dart`.
For GPU work, use `lib/bench/render_bench.dart` and read the platform-specific
measurement caveats in the [tooling notes](docs/README.md#tooling).

## Native and provider verification

Build on the target platform with its native toolchain, for example:

```bash
flutter build macos
```

Use `flutter build windows`, `flutter build linux`, `flutter build apk`, or
`flutter build ipa` on an appropriate host. The
[build workflow](.github/workflows/flutter-build.yml) records release dependencies
and packaging for Windows, macOS, Linux, and Android. A headless widget render
does not verify native integrations or paid provider behavior. Consult the
[validation records](docs/testing/README.md) for platform-specific evidence and
the [plan ledger](docs/plans/README.md) for outstanding live API and native checks.
