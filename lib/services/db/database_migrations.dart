import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseMigration {
  static Future<void> rejectDowngrade(Database db, int oldVersion, int newVersion) async {
    throw StateError('This database requires a newer application version.');
  }

  static Future<void> migrate(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _createV2Tables(db);
    if (oldVersion < 3) await _createV3Tables(db);
    if (oldVersion < 4) await _createV4Tables(db);
    if (oldVersion < 5) {
      await _addColumnIfNotExists(db, 'llm_models', 'input_fee', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'llm_models', 'output_fee', 'REAL DEFAULT 0.0');
    }
    if (oldVersion < 6) {
      final tableInfo = await db.rawQuery('PRAGMA table_info(tasks)');
      final bool hasModelId = tableInfo.any((column) => column['name'] == 'model_id');
      if (!hasModelId) {
        await db.execute('ALTER TABLE tasks ADD COLUMN model_id TEXT');
      }
    }
    if (oldVersion < 7) {
      await _addColumnIfNotExists(db, 'llm_models', 'billing_mode', "TEXT DEFAULT 'token'");
      await _addColumnIfNotExists(db, 'llm_models', 'request_fee', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'token_usage', 'request_count', 'INTEGER DEFAULT 1');
      await _addColumnIfNotExists(db, 'token_usage', 'request_price', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'token_usage', 'billing_mode', "TEXT DEFAULT 'token'");
    }
    if (oldVersion < 8) await _createV8Tables(db);
    if (oldVersion < 9) await _createV9Tables(db);
    if (oldVersion < 10) await _createV10Tables(db);
    if (oldVersion < 11) await _createV11Tables(db);
    if (oldVersion < 12) await _createV12Tables(db);
    if (oldVersion < 13) await _createV13Tables(db);
    if (oldVersion < 14) await _createV14Tables(db);
    if (oldVersion < 15) await _createV15Tables(db);
    if (oldVersion < 16) await _createV16Tables(db);
    if (oldVersion < 17) await _createV17Tables(db);
    if (oldVersion < 18) await _createV18Tables(db);
    if (oldVersion < 19) await _createV19Tables(db);
    if (oldVersion < 20) await _createV20Tables(db);
    if (oldVersion < 21) {
      // Handled by DatabaseService.syncPresets()
    }
    if (oldVersion < 22) await _createV22Tables(db);
    if (oldVersion < 23) {
      // Handled by DatabaseService.syncPresets()
    }
    if (oldVersion < 24) await _createV24Tables(db);
    if (oldVersion < 25) {
      // Purge models orphaned by the pre-v25 deleteChannel, which nulled
      // channel_id instead of deleting. Such rows can't resolve a channel and
      // polluted the workbench model selector.
      await db.delete('llm_models', where: 'channel_id IS NULL');
    }
    if (oldVersion < 26) await _createV26Tables(db);
    if (oldVersion < 27) await _createV27Tables(db);
    if (oldVersion < 28) await _createV28Tables(db);
    if (oldVersion < 29) await _createV29Tables(db);
    if (oldVersion < 30) await _createV30Tables(db);
    if (oldVersion < 31) await _createV31Tables(db);
    if (oldVersion < 32) await _createV32Tables(db);
    if (oldVersion < 33) await _createV33Tables(db);
    if (oldVersion < 34) await _createV34Tables(db);
    if (oldVersion < 35) await _createV35Columns(db);
    if (oldVersion < 36) await _createV36Columns(db);
    if (oldVersion < 37) await _createV37Columns(db);
    if (oldVersion < 38) await _createV38Columns(db);
    if (oldVersion < 39) await _createV39Columns(db);
    if (oldVersion < 40) await _migrateV40ThemeSeed(db);
    if (oldVersion < 41) await _createV41Columns(db);
    if (oldVersion < 42) await _createV42Columns(db);
    if (oldVersion < 43) await _createV43Columns(db);
    if (oldVersion < 44) await _createV44Columns(db);
    if (oldVersion < 45) await _createV45Columns(db);
    if (oldVersion < 46) await _createV46Tables(db);
    if (oldVersion < 47) await _createV47Columns(db);
    if (oldVersion < 48) await _createV48Columns(db);
    if (oldVersion < 49) await _createV49Columns(db);
    if (oldVersion < 50) await _createV50Tables(db);
    if (oldVersion < 51) await _createV51Columns(db);
    if (oldVersion < 52) await _createV52Columns(db);
    // v53 changes the credential storage format, not the SQL columns. On both
    // upgrade and fresh creation DatabaseService migrates/validates protected
    // values before publishing the connection. The version prevents older apps
    // from opening a database whose credentials they would mistake for API keys.
    // v54 adds Windows DPAPI envelopes. Again there are no SQL changes: the
    // format stamp enables explicit downgrade refusal in readers that enforce
    // it. Older readers without a downgrade handler must never receive this DB.
    // Bootstrap migration/validation remains in DatabaseService.
    if (oldVersion < 55) await _createV55Columns(db);
    if (oldVersion < 56) await _createV56Columns(db);
    if (oldVersion < 57) await _createV57Tables(db);
    if (oldVersion < 58) await _createV58Tables(db);
  }

  static Future<void> onCreate(Database db) async {
    await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
    await db.execute(
      'CREATE TABLE source_directories (path TEXT PRIMARY KEY, is_selected INTEGER DEFAULT 1)',
    );
    await db.execute(
      'CREATE TABLE tasks (id TEXT PRIMARY KEY, image_path TEXT, status TEXT, parameters TEXT, result_path TEXT, start_time TEXT, end_time TEXT, model_id TEXT, type TEXT DEFAULT "imageProcess", use_stream INTEGER DEFAULT 1)',
    );

    await _createV2Tables(db);
    await _createV3Tables(db);
    await _createV4Tables(db);
    await _createV8Tables(db);
    await _createV9Tables(db);
    await _createV10Tables(db);
    await _createV11Tables(db);
    await _createV12Tables(db);
    await _createV13Tables(db);
    await _createV14Tables(db);
    await _createV15Tables(db);
    await _createV16Tables(db);
    await _createV17Tables(db);
    await _createV18Tables(db);
    await _createV19Tables(db);
    await _createV20Tables(db);
    await _createV22Tables(db);
    await _createV24Tables(db);
    await _createV26Tables(db);
    await _createV27Tables(db);
    await _createV28Tables(db);
    await _createV29Tables(db);
    await _createV30Tables(db);
    await _createV31Tables(db);
    await _createV32Tables(db);
    await _createV33Tables(db);
    await _createV34Tables(db);
    await _createV35Columns(db);
    await _createV36Columns(db);
    await _createV37Columns(db);
    await _createV38Columns(db);
    await _createV39Columns(db);
    await _createV41Columns(db);
    await _createV42Columns(db);
    await _createV43Columns(db);
    await _createV44Columns(db);
    await _createV45Columns(db);
    await _createV46Tables(db);
    await _createV47Columns(db);
    await _createV48Columns(db);
    await _createV49Columns(db);
    await _createV50Tables(db);
    await _createV51Columns(db);
    await _createV52Columns(db);
    // v53 credential protection runs in DatabaseService before use (no SQL change).
    // v54 Windows envelopes use the same bootstrap boundary (no SQL change).
    await _createV55Columns(db);
    await _createV56Columns(db);
    await _createV57Tables(db);
    await _createV58Tables(db);
    // Presets are synchronized in DatabaseService
  }

  static Future<void> _createV57Tables(Database db) => db.execute(
    'CREATE TABLE IF NOT EXISTS assistant_media_cleanup (session_id TEXT PRIMARY KEY NOT NULL)',
  );

  static Future<void> _createV58Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS workflows (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        schema_version INTEGER NOT NULL DEFAULT 1,
        graph_json TEXT NOT NULL,
        viewport_json TEXT NOT NULL DEFAULT '{}',
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS workflow_runs (
        id TEXT PRIMARY KEY,
        workflow_id TEXT NOT NULL,
        task_id TEXT,
        status TEXT NOT NULL,
        run_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workflow_runs_workflow '
      'ON workflow_runs(workflow_id, created_at DESC)',
    );
  }

  static Future<void> _createV56Columns(Database db) async {
    if (await _tableExists(db, 'llm_channels')) {
      await _addColumnIfNotExists(db, 'llm_channels', 'responses_connection_revisions', 'TEXT');
    }
    if (await _tableExists(db, 'llm_models')) {
      await _addColumnIfNotExists(db, 'llm_models', 'responses_session_grants', 'TEXT');
    }
  }

  /// The Interactions server-side session switch (`llm_models.server_session`,
  /// v55): the model lets Google keep the conversation (`store: true` +
  /// `previous_interaction_id`) instead of the app replaying it. Off (0) for
  /// every existing row — the stateless request stays the default, and a
  /// route switch parks the value like the other per-route parameters.
  static Future<void> _createV55Columns(Database db) async {
    if (await _tableExists(db, 'llm_models')) {
      await _addColumnIfNotExists(db, 'llm_models', 'server_session', 'INTEGER DEFAULT 0');
    }
  }

  static Future<void> _createV52Columns(Database db) async {
    if (await _tableExists(db, 'fee_groups')) {
      await _addColumnIfNotExists(db, 'fee_groups', 'media_pricing', 'TEXT');
    }
    if (await _tableExists(db, 'token_usage')) {
      await _addColumnIfNotExists(db, 'token_usage', 'accounting', 'TEXT');
    }
    await db.execute(
      'CREATE TABLE IF NOT EXISTS usage_events (id TEXT PRIMARY KEY, payload TEXT NOT NULL)',
    );
  }

  static Future<void> _createV51Columns(Database db) async {
    if (await _tableExists(db, 'tasks')) {
      await _addColumnIfNotExists(db, 'tasks', 'execution_mode', "TEXT DEFAULT 'immediate'");
      await _addColumnIfNotExists(db, 'tasks', 'batch_state', 'TEXT');
    }
    if (await _tableExists(db, 'token_usage')) {
      await db.execute(
        "CREATE UNIQUE INDEX IF NOT EXISTS batch_usage_identity ON token_usage(task_id) WHERE task_id LIKE 'batch:%'",
      );
    }
  }

  static Future<void> _createV50Tables(Database db) async {
    if (await _tableExists(db, 'tasks')) {
      await _addColumnIfNotExists(db, 'tasks', 'task_error', 'TEXT');
      await _addColumnIfNotExists(db, 'tasks', 'warnings', 'TEXT');
    }
    // Deliberately no cascade: history removal must not permit a paid replay.
    await db.execute(
      'CREATE TABLE IF NOT EXISTS mcp_requests ('
      'request_key TEXT PRIMARY KEY, digest TEXT NOT NULL, task_id TEXT NOT NULL UNIQUE)',
    );
  }

  /// The provider's own figure for what a request cost (`reported_cost`, in
  /// dollars): xAI writes it into every image response (`cost_in_usd_ticks`,
  /// docs/api/usage.md §5), reference images included. A row that has one
  /// bills by it in place of everything the fee group's snapshot says — under
  /// every mode, so an xAI model left on the default token-billed group stops
  /// recording $0. The snapshot columns are still written beside it: the
  /// usage page shows the table's estimate against the provider's figure,
  /// and a gap between them is the sign the table is stale.
  ///
  /// NULL, no default: "not reported" must stay distinct from a reported
  /// zero, which only the provider gets to say. Every row that was there
  /// keeps pricing off its snapshot.
  static Future<void> _createV49Columns(Database db) async {
    if (await _tableExists(db, 'token_usage')) {
      await _addColumnIfNotExists(db, 'token_usage', 'reported_cost', 'REAL');
    }
  }

  /// Input-image billing — the input side of spec billing. xAI's Grok
  /// Imagine and Seedream 5.0 pro charge per reference image sent, on top of
  /// what the output costs; Seedream waives the first one of each request.
  ///
  /// On `fee_groups`: the price of one input image and how many of a
  /// request's are free. Two scalars, not a second rate table — no provider
  /// prices an input by its size. Read by spec mode only; existing groups
  /// get zeros and price exactly as before.
  ///
  /// On `token_usage`: the snapshot, under the v42 discipline — the
  /// *billable* count (free ones already taken off) and the unit price, so
  /// the row prices itself whatever the group says later — plus the count
  /// actually sent, which the usage page shows. Not derivable from the
  /// billable count (one free image sent and none sent both bill zero), and
  /// not a key of `output_spec`: a video settle rewrites that column whole.
  static Future<void> _createV48Columns(Database db) async {
    if (await _tableExists(db, 'fee_groups')) {
      await _addColumnIfNotExists(db, 'fee_groups', 'input_unit_price', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'fee_groups', 'input_free_units', 'INTEGER DEFAULT 0');
    }
    if (await _tableExists(db, 'token_usage')) {
      await _addColumnIfNotExists(db, 'token_usage', 'input_images', 'INTEGER DEFAULT 0');
      await _addColumnIfNotExists(db, 'token_usage', 'input_units', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'token_usage', 'input_unit_price', 'REAL DEFAULT 0.0');
    }
  }

  /// What a task preset hands back (`system_prompts.output_kind`, `A3e`):
  /// `prompt` or `analysis`, a `PresetOutputKind` name. Every row that was
  /// there becomes `prompt`, which is how all of them already behaved. Not
  /// derivable: nothing else records what the preset's author meant it for.
  static Future<void> _createV47Columns(Database db) async {
    if (await _tableExists(db, 'system_prompts')) {
      await _addColumnIfNotExists(
        db,
        'system_prompts',
        'output_kind',
        "TEXT NOT NULL DEFAULT 'prompt'",
      );
    }
  }

  /// Layer decompositions (`image_layers`): one row per saved file of a
  /// Seedream 5.0 pro decomposition — the base (`z_index` 0, no box) and
  /// each layer with where it sits on the base, in the base's pixels.
  ///
  /// Keyed by the file's path, like `source_directories`: the file is the
  /// thing a row describes, and a renamed or deleted file simply leaves an
  /// orphan row that readers filter out by existence. Not in the backup
  /// (paths are this machine's) and kept by `clearAllData`, for the reason
  /// `tasks` is. Nothing here is derivable from another table: the
  /// placement exists only in the response that produced the files.
  static Future<void> _createV46Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS image_layers (
        path TEXT PRIMARY KEY,
        set_id TEXT NOT NULL,
        z_index INTEGER NOT NULL,
        name TEXT,
        description TEXT,
        box_left INTEGER,
        box_top INTEGER,
        box_right INTEGER,
        box_bottom INTEGER,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_image_layers_set ON image_layers (set_id)');
  }

  /// Channel × route × model (2026-09): three embedded-document columns, all
  /// nullable and all read by a pure read-time migration
  /// (`services/llm/channel_routes.dart`), so the step writes no data.
  ///
  /// * `llm_channels.routes` — the channel's routes (host, one entry per
  ///   route kind, a write mark). NULL = derive them from `type`/`endpoint`,
  ///   which keep holding the primary route either way.
  /// * `llm_models.active_route` — the route a chat model rides. NULL =
  ///   read from its chat-face `wire_protocol`, else follow the primary.
  /// * `llm_models.route_params` — the per-route parameters parked for the
  ///   model's other routes; the flat columns hold the active route's.
  static Future<void> _createV45Columns(Database db) async {
    if (await _tableExists(db, 'llm_channels')) {
      await _addColumnIfNotExists(db, 'llm_channels', 'routes', 'TEXT');
    }
    if (await _tableExists(db, 'llm_models')) {
      await _addColumnIfNotExists(db, 'llm_models', 'active_route', 'TEXT');
      await _addColumnIfNotExists(db, 'llm_models', 'route_params', 'TEXT');
    }
  }

  /// Per-model output cap (`llm_models.max_output_tokens`, NULL = not set).
  ///
  /// Two states only: NULL means the request carries no cap (①②③ leave the
  /// field off and the host decides; ④ falls back to its built-in constant),
  /// and a positive number is sent as the wire's own spelling of it. No
  /// "unlimited" value: ④ must send a number, and on the other families
  /// "unlimited" *is* not sending one — NULL already says that. User
  /// configuration in the same vein as `context_window`, not a derivable
  /// copy, so it is a real column.
  static Future<void> _createV44Columns(Database db) async {
    // Guarded like v43: the migration tests drive partial databases through
    // later steps, and a fresh database creates the table before this runs.
    if (!await _tableExists(db, 'llm_models')) return;
    await _addColumnIfNotExists(db, 'llm_models', 'max_output_tokens', 'INTEGER');
  }

  /// The user's arrangement of the fee groups (`D2 · 1g`): `fee_groups.sort_order`,
  /// read wherever the groups are listed — the fee-group page, the model and
  /// channel editors' pickers. Backfilled from `id` so an upgraded database
  /// keeps the creation order it has always shown; the same convention as
  /// the channel rail's v36 column.
  static Future<void> _createV43Columns(Database db) async {
    if (!await _tableExists(db, 'fee_groups')) return;
    final added = await _addColumnIfNotExists(db, 'fee_groups', 'sort_order', 'INTEGER DEFAULT 0');
    if (added) await db.execute('UPDATE fee_groups SET sort_order = id');
  }

  /// Per-model reasoning intensity (`ReasoningEffort` name, NULL = default).
  /// Deliberately no data backfill from `enable_thinking`: the fallback lives
  /// in `LLMModelConfig.effectiveReasoningEffort`, so rows from any era —
  /// including backups restored from pre-v35 builds — keep their thinking
  /// behavior without a migration having to have seen them.
  static Future<void> _createV35Columns(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'reasoning_effort', 'TEXT');
  }

  /// Per-model wire-protocol selection (`WireProtocol.id` string, NULL =
  /// auto). Not a derivable copy of anything (the v32 lesson does not apply):
  /// it is user configuration in the same vein as `enable_thinking`, and a
  /// value stranded by a later channel-type change is ignored at resolve
  /// time rather than migrated.
  static Future<void> _createV36Columns(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'wire_protocol', 'TEXT');
  }

  /// User-defined channel order for the models screen's rail.
  ///
  /// Backfilled with `id` rather than left at the default, because the rail
  /// used to render whatever order `SELECT * FROM llm_channels` happened to
  /// return — rowid order in practice. Seeding the column with the id keeps
  /// that exact arrangement, so upgrading does not silently reshuffle a list
  /// the user has been reading by position for months. Sparse values are
  /// fine: only the relative order matters, and the first drag rewrites the
  /// whole column to 0..N-1.
  static Future<void> _createV37Columns(Database db) async {
    // Guarded on the table's existence, unlike the column steps above it:
    // those touch `llm_models`, which every database has had since v1, while
    // `llm_channels` only appears at v10 — and an ALTER against a table that
    // is not there yet throws rather than being skipped.
    if (!await _tableExists(db, 'llm_channels')) return;
    final added = await _addColumnIfNotExists(
      db,
      'llm_channels',
      'sort_order',
      'INTEGER DEFAULT 0',
    );
    if (added) await db.execute('UPDATE llm_channels SET sort_order = id');
  }

  /// Provenance of a video task's long-running operation: the upstream id and
  /// the wire surface (`WireProtocol.id` string) that issued it, written when
  /// the submit is accepted. Polling routes on the surface, so a channel
  /// re-pointed at another vendor mid-job keeps polling where the job
  /// actually runs. Not derivable from any other table (the v32 lesson does
  /// not apply): it records a historical fact — where the job *was*
  /// submitted — that the current channel row no longer proves. NULL on
  /// pre-v38 rows and non-video tasks; readers fall back to id-prefix
  /// routing.
  static Future<void> _createV38Columns(Database db) async {
    // Guarded like v37: every real database has had `tasks` since v1, but
    // `migrate` keys each step off `oldVersion` alone, so partial fixtures
    // (migration tests exercising one older step) reach this too — and an
    // ALTER against a missing table throws rather than being skipped.
    if (!await _tableExists(db, 'tasks')) return;
    await _addColumnIfNotExists(db, 'tasks', 'operation_name', 'TEXT');
    await _addColumnIfNotExists(db, 'tasks', 'operation_surface', 'TEXT');
  }

  /// `tasks.created_at` — when the task was queued, the task list's one sort
  /// key (`C1 11a`). Until now the list had only `start_time`, which a pending
  /// row does not have and a retry rewrites, so neither "newest first" nor a
  /// stable position across a restart was possible.
  ///
  /// Backfilled from what each row already recorded: `start_time` is the
  /// closest thing a finished task has to a creation time, `end_time` the
  /// next best, and a row with neither (a task that never ran) is stamped
  /// with the upgrade moment — local time, ISO-shaped, so it parses the same
  /// way the Dart-written values do.
  static Future<void> _createV39Columns(Database db) async {
    if (!await _tableExists(db, 'tasks')) return;
    await _addColumnIfNotExists(db, 'tasks', 'created_at', 'TEXT');
    await db.execute(
      'UPDATE tasks SET created_at = COALESCE(start_time, end_time, '
      "strftime('%Y-%m-%dT%H:%M:%S', 'now', 'localtime')) "
      'WHERE created_at IS NULL',
    );
  }

  /// A channel's default fee group (`llm_channels.default_fee_group_id`, NULL =
  /// none): the group a model added to the channel starts in.
  ///
  /// The column and nothing else — no channel had a default before, so there
  /// is nothing to carry over. Guarded like v37: `llm_channels` only appears
  /// at v10.
  static Future<void> _createV41Columns(Database db) async {
    if (!await _tableExists(db, 'llm_channels')) return;
    await _addColumnIfNotExists(db, 'llm_channels', 'default_fee_group_id', 'INTEGER');
  }

  /// Spec billing — the third `billing_mode`, for image and video models
  /// priced by resolution (and duration) rather than by token or by request.
  ///
  /// On `fee_groups`: the unit a request counts as (`image` / `second` /
  /// `clip`) and the rate table as JSON (`output_rates`, a list of
  /// `{size?, quality?, seconds?, price}` rows — read only through
  /// `SpecRate.decodeList`, never queried inside). Existing groups get the
  /// defaults and keep pricing exactly as before; their mode is unchanged.
  ///
  /// On `token_usage`: the snapshot a spec-billed request leaves behind —
  /// how many units it used, the unit price it matched, the unit, and the
  /// spec it was matched with (JSON, plus a `matched` flag so unpriced
  /// requests can be counted). Same discipline as the token and request
  /// columns: cost is computed at read time from the row's own snapshot, so
  /// editing the group never rewrites history. Rows written before this
  /// version have the defaults and price as they did.
  static Future<void> _createV42Columns(Database db) async {
    if (await _tableExists(db, 'fee_groups')) {
      await _addColumnIfNotExists(db, 'fee_groups', 'output_unit', "TEXT DEFAULT 'image'");
      await _addColumnIfNotExists(db, 'fee_groups', 'output_rates', 'TEXT');
    }
    if (await _tableExists(db, 'token_usage')) {
      await _addColumnIfNotExists(db, 'token_usage', 'output_units', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'token_usage', 'output_unit_price', 'REAL DEFAULT 0.0');
      await _addColumnIfNotExists(db, 'token_usage', 'output_unit', 'TEXT');
      await _addColumnIfNotExists(db, 'token_usage', 'output_spec', 'TEXT');
    }
  }

  /// The Material seeds the theme presets were named after, as the pre-pair
  /// app stored them in `theme_seed_color` (one ARGB int). Once the theme
  /// colour became a light/dark pair the presets stopped equalling these,
  /// so the one row is rewritten here, once, to the preset key the app now
  /// stores under `theme_accent`. This table exists only to do that: it is
  /// not the presets (see `AppConstants.presetThemes`), and app code never
  /// reads it.
  static const Map<int, String> _legacyThemeSeeds = {
    0xFF4A72E8: 'Blue',
    0xFF607D8B: 'BlueGrey',
    0xFF3F51B5: 'Indigo',
    0xFF009688: 'Teal',
    0xFF4CAF50: 'Green',
    0xFFFF9800: 'Orange',
    0xFF673AB7: 'DeepPurple',
    0xFFE91E63: 'Rose',
  };

  /// Rewrites `theme_seed_color` to `theme_accent` and drops the old row.
  /// An existing `theme_accent` wins (the user re-picked after upgrading);
  /// an unrecognised seed (a hand-edited row) is dropped rather than guessed
  /// at, which lands the user on the default — what the load path already
  /// did for it.
  static Future<void> _migrateV40ThemeSeed(Database db) async {
    if (!await _tableExists(db, 'settings')) return;
    final old = await db.query('settings', where: 'key = ?', whereArgs: ['theme_seed_color']);
    if (old.isEmpty) return;
    final current = await db.query('settings', where: 'key = ?', whereArgs: ['theme_accent']);
    final int? seed = int.tryParse(old.first['value'] as String? ?? '');
    final String? key = seed == null ? null : _legacyThemeSeeds[seed];
    if (current.isEmpty && key != null) {
      await db.insert('settings', {'key': 'theme_accent', 'value': key});
    }
    await db.delete('settings', where: 'key = ?', whereArgs: ['theme_seed_color']);
  }

  static Future<bool> _tableExists(Database db, String tableName) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [tableName],
    );
    return rows.isNotEmpty;
  }

  /// Knowledge sub-agent research notes, scoped to the assistant session that
  /// commissioned them. The delegate tool stores the sub-agent's full
  /// findings here and hands the model only a digest + note id; `read_note`
  /// pages the full text back on demand. Deleted together with the session
  /// (no FK — session deletion is manual, matching assistant_messages).
  static Future<void> _createV34Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS assistant_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        slug TEXT NOT NULL,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_assistant_notes_session '
      'ON assistant_notes (session_id, id)',
    );
  }

  /// Per-task logs, as a JSON array of already-timestamped lines.
  ///
  /// Before v31 `TaskItem.logs` lived only in memory, so the queue's reload
  /// from this table brought every task back with an empty log — including the
  /// failed ones, whose log is the only record of why they failed.
  static Future<void> _createV31Tables(Database db) async {
    await _addColumnIfNotExists(db, 'tasks', 'logs', 'TEXT');
  }

  /// Drops `llm_models.type`.
  ///
  /// The column was a copy of the serving provider type, derived from the
  /// channel's type whenever a model was saved — but nothing kept it in sync
  /// when the *channel's* type changed afterwards, leaving models routed to
  /// the wrong provider. The runtime now resolves
  /// Per-model opt-ins for the two ④-only extras: server-side thinking and
  /// the host's own web search. Both default off — each costs tokens (and, for
  /// search, reaches the network on the user's behalf), so neither may turn
  /// itself on. Stored per model rather than per channel because one channel
  /// serves models that support them and models that 400 on them.
  static Future<void> _createV33Tables(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'enable_thinking', 'INTEGER DEFAULT 0');
    await _addColumnIfNotExists(db, 'llm_models', 'enable_web_search', 'INTEGER DEFAULT 0');
  }

  /// `channel.type → vendor → protocol` on every request (see
  /// `services/llm/llm_dispatcher.dart`), so the stored copy is dropped
  /// entirely rather than repaired.
  ///
  /// SQLite's `ALTER TABLE ... DROP COLUMN` requires 3.35+, which not every
  /// supported platform ships, so this uses the portable rebuild-and-copy
  /// pattern. Column list = every `llm_models` column accumulated through
  /// v31, minus `type`.
  static Future<void> _createV32Tables(Database db) async {
    const keptColumns =
        'id, model_id, model_name, tag, is_paid, sort_order, '
        'input_fee, output_fee, billing_mode, request_fee, '
        'channel_id, fee_group_id, force_view_all_images, context_window, '
        'supports_stream, supports_standard, '
        'est_mean_ms, est_sd_ms, tasks_since_update';

    await db.execute('''
      CREATE TABLE llm_models_v32 (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        model_id TEXT NOT NULL,
        model_name TEXT NOT NULL,
        tag TEXT NOT NULL,
        is_paid INTEGER DEFAULT 0,
        sort_order INTEGER DEFAULT 0,
        input_fee REAL DEFAULT 0.0,
        output_fee REAL DEFAULT 0.0,
        billing_mode TEXT DEFAULT 'token',
        request_fee REAL DEFAULT 0.0,
        channel_id INTEGER REFERENCES llm_channels(id),
        fee_group_id INTEGER REFERENCES fee_groups(id),
        force_view_all_images INTEGER DEFAULT 0,
        context_window INTEGER,
        supports_stream INTEGER DEFAULT 1,
        supports_standard INTEGER DEFAULT 1,
        est_mean_ms REAL DEFAULT 0.0,
        est_sd_ms REAL DEFAULT 0.0,
        tasks_since_update INTEGER DEFAULT 0
      )
    ''');
    await db.execute(
      'INSERT INTO llm_models_v32 ($keptColumns) SELECT $keptColumns FROM llm_models',
    );
    await db.execute('DROP TABLE llm_models');
    await db.execute('ALTER TABLE llm_models_v32 RENAME TO llm_models');
  }

  /// Separate pricing for prompt-cache hits.
  ///
  /// `fee_groups.cache_input_price` is deliberately nullable with no default:
  /// NULL means "unset", which bills cache hits at the plain input price, and
  /// that must stay distinct from an explicit 0.0 (a free cache).
  ///
  /// On `token_usage`, `input_tokens` and `cache_tokens` are disjoint — the
  /// providers report cached tokens inside their prompt total, so the cached
  /// part is subtracted out at record time and the two columns sum to the full
  /// input. `cache_price` snapshots the resolved rate the same way
  /// `input_price` / `output_price` already do; NULL on pre-v30 rows, which
  /// all carry `cache_tokens = 0` and so cost nothing either way.
  static Future<void> _createV30Tables(Database db) async {
    await _addColumnIfNotExists(db, 'fee_groups', 'cache_input_price', 'REAL');
    await _addColumnIfNotExists(db, 'token_usage', 'cache_tokens', 'INTEGER DEFAULT 0');
    await _addColumnIfNotExists(db, 'token_usage', 'cache_price', 'REAL');
    await _addColumnIfNotExists(db, 'usage_checkpoints', 'total_cache_tokens', 'INTEGER DEFAULT 0');
  }

  /// Prompt-assistant conversations (sessions + raw LLM messages), so chats
  /// survive app restarts. Messages store attachments as file paths only and
  /// tool calls as JSON (incl. Gemini thought signatures). `compacted` rows
  /// were replaced by an `is_summary` row but are kept for full-history view.
  static Future<void> _createV29Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS assistant_sessions (
        id TEXT PRIMARY KEY,
        title TEXT,
        mode TEXT NOT NULL DEFAULT 'systemPrompt',
        ref_images TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS assistant_messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        seq INTEGER NOT NULL,
        message TEXT NOT NULL,
        compacted INTEGER NOT NULL DEFAULT 0,
        is_summary INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        UNIQUE(session_id, seq)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_assistant_messages_session '
      'ON assistant_messages (session_id, seq)',
    );
  }

  /// Recently submitted workbench prompts, kept per medium (image / video).
  ///
  /// Trimmed to the newest few rows per type on every write, so the index
  /// covers the only query this table serves: newest-first within a type.
  static Future<void> _createV28Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS prompt_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        content TEXT NOT NULL,
        used_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_prompt_history_type_used '
      'ON prompt_history (type, used_at DESC)',
    );
  }

  static Future<void> _createV27Tables(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'force_view_all_images', 'INTEGER DEFAULT 0');
  }

  static Future<void> _createV26Tables(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'context_window', 'INTEGER');
  }

  static Future<void> _createV24Tables(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'supports_stream', 'INTEGER DEFAULT 1');
    await _addColumnIfNotExists(db, 'llm_models', 'supports_standard', 'INTEGER DEFAULT 1');
    await _addColumnIfNotExists(db, 'tasks', 'use_stream', 'INTEGER DEFAULT 1');
  }

  static Future<void> _createV22Tables(Database db) async {
    await db.execute('''
      CREATE TABLE usage_checkpoints (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        total_input_tokens INTEGER DEFAULT 0,
        total_output_tokens INTEGER DEFAULT 0,
        total_request_count INTEGER DEFAULT 0,
        total_cost REAL DEFAULT 0.0,
        metadata TEXT -- JSON for group-based breakdown
      )
    ''');
  }

  static Future<void> _createV20Tables(Database db) async {
    // 1. Add sort_order to system_prompts and prompt_tags
    await _addColumnIfNotExists(db, 'system_prompts', 'sort_order', 'INTEGER DEFAULT 0');
    await _addColumnIfNotExists(db, 'prompt_tags', 'sort_order', 'INTEGER DEFAULT 0');

    // 2. Create junction table for system prompts
    await db.execute('''
      CREATE TABLE system_prompt_tag_refs (
        prompt_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (prompt_id, tag_id),
        FOREIGN KEY (prompt_id) REFERENCES system_prompts (id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES prompt_tags (id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createV19Tables(Database db) async {
    // 1. Create junction table
    await db.execute('''
      CREATE TABLE prompt_tag_refs (
        prompt_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (prompt_id, tag_id),
        FOREIGN KEY (prompt_id) REFERENCES prompts (id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES prompt_tags (id) ON DELETE CASCADE
      )
    ''');

    // 2. Migrate existing single tag data
    final prompts = await db.query('prompts', columns: ['id', 'tag_id']);
    for (final p in prompts) {
      final promptId = p['id'] as int?;
      final tagId = p['tag_id'] as int?;
      if (promptId != null && tagId != null) {
        await db.insert('prompt_tag_refs', {'prompt_id': promptId, 'tag_id': tagId});
      }
    }
  }

  static Future<void> _createV18Tables(Database db) async {
    await _addColumnIfNotExists(db, 'llm_models', 'est_mean_ms', 'REAL DEFAULT 0.0');
    await _addColumnIfNotExists(db, 'llm_models', 'est_sd_ms', 'REAL DEFAULT 0.0');
    await _addColumnIfNotExists(db, 'llm_models', 'tasks_since_update', 'INTEGER DEFAULT 0');
  }

  static Future<void> _createV17Tables(Database db) async {
    await db.execute('''
      CREATE TABLE downloader_cookies (
        host TEXT PRIMARY KEY,
        cookies TEXT NOT NULL,
        last_used TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createV16Tables(Database db) async {
    await _addColumnIfNotExists(db, 'tasks', 'type', "TEXT DEFAULT 'imageProcess'");
  }

  static Future<void> _createV15Tables(Database db) async {
    await _addColumnIfNotExists(db, 'prompts', 'is_markdown', 'INTEGER DEFAULT 0');
    await _addColumnIfNotExists(db, 'system_prompts', 'is_markdown', 'INTEGER DEFAULT 0');
  }

  static Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE llm_models (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        model_id TEXT NOT NULL,
        model_name TEXT NOT NULL,
        type TEXT NOT NULL,
        tag TEXT NOT NULL,
        is_paid INTEGER DEFAULT 0,
        sort_order INTEGER DEFAULT 0,
        input_fee REAL DEFAULT 0.0,
        output_fee REAL DEFAULT 0.0,
        billing_mode TEXT DEFAULT 'token',
        request_fee REAL DEFAULT 0.0
      )
    ''');
  }

  static Future<void> _createV3Tables(Database db) async {
    await db.execute('''
      CREATE TABLE prompts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        tag TEXT NOT NULL DEFAULT 'General',
        sort_order INTEGER DEFAULT 0
      )
    ''');
  }

  static Future<void> _createV4Tables(Database db) async {
    await db.execute('''
      CREATE TABLE token_usage (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id TEXT,
        model_id TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        input_tokens INTEGER DEFAULT 0,
        output_tokens INTEGER DEFAULT 0,
        input_price REAL DEFAULT 0.0,
        output_price REAL DEFAULT 0.0,
        request_count INTEGER DEFAULT 1,
        request_price REAL DEFAULT 0.0,
        billing_mode TEXT DEFAULT 'token'
      )
    ''');
  }

  static Future<void> _createV8Tables(Database db) async {
    await db.execute('''
      CREATE TABLE fee_groups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        billing_mode TEXT DEFAULT 'token',
        input_price REAL DEFAULT 0.0,
        output_price REAL DEFAULT 0.0,
        request_price REAL DEFAULT 0.0
      )
    ''');
    await db.execute(
      'ALTER TABLE llm_models ADD COLUMN fee_group_id INTEGER REFERENCES fee_groups(id)',
    );

    final allLlmModels = await db.query('llm_models');
    for (final llmModel in allLlmModels) {
      final name = '${llmModel['model_name']} Fee';
      final mode = llmModel['billing_mode'] as String? ?? 'token';
      final feeGroupId = await db.insert('fee_groups', {
        'name': name,
        'billing_mode': mode,
        'input_price': llmModel['input_fee'] ?? 0.0,
        'output_price': llmModel['output_fee'] ?? 0.0,
        'request_price': llmModel['request_fee'] ?? 0.0,
      });
      await db.update(
        'llm_models',
        {'fee_group_id': feeGroupId},
        where: 'id = ?',
        whereArgs: [llmModel['id']],
      );
    }
    await db.execute('ALTER TABLE tasks ADD COLUMN model_pk INTEGER');
  }

  static Future<void> _createV9Tables(Database db) async {
    await db.execute('ALTER TABLE token_usage ADD COLUMN model_pk INTEGER');
    final allUsageEntries = await db.query('token_usage');
    final allModels = await db.query('llm_models');
    for (final usageEntry in allUsageEntries) {
      final modelId = usageEntry['model_id'] as String;
      final matchingModel = allModels.cast<Map<String, dynamic>?>().firstWhere(
        (model) => model?['model_id'] == modelId,
        orElse: () => null,
      );
      if (matchingModel != null) {
        await db.update(
          'token_usage',
          {'model_pk': matchingModel['id']},
          where: 'id = ?',
          whereArgs: [usageEntry['id']],
        );
      }
    }
  }

  static Future<void> _createV10Tables(Database db) async {
    await db.execute('''
      CREATE TABLE llm_channels (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        display_name TEXT NOT NULL,
        endpoint TEXT NOT NULL,
        api_key TEXT NOT NULL,
        type TEXT NOT NULL,
        enable_discovery INTEGER DEFAULT 1,
        tag TEXT,
        tag_color INTEGER
      )
    ''');
    await db.execute(
      'ALTER TABLE llm_models ADD COLUMN channel_id INTEGER REFERENCES llm_channels(id)',
    );

    final settings = await db.query('settings');
    final Map<String, String> settingsMap = {
      for (final s in settings) s['key'] as String: s['value'] as String,
    };

    Future<int?> createChannel(String prefix, String defaultName, String type) async {
      final apiKey = settingsMap['${prefix}_apikey'];
      final endpoint = settingsMap['${prefix}_endpoint'];
      if (apiKey == null || apiKey.isEmpty) return null;
      return db.insert('llm_channels', {
        'display_name': defaultName,
        'endpoint':
            endpoint ??
            (type.contains('google')
                ? 'https://generativelanguage.googleapis.com'
                : 'https://api.openai.com/v1'),
        'api_key': apiKey,
        'type': type,
        'enable_discovery': 1,
        'tag': defaultName.split(' ').first,
        'tag_color': 0xFF607D8B,
      });
    }

    final googleFreeId = await createChannel(
      'google_free',
      'Google GenAI (Free)',
      'google-genai-rest',
    );
    final googlePaidId = await createChannel(
      'google_paid',
      'Google GenAI (Paid)',
      'google-genai-rest',
    );
    final openaiId = await createChannel('openai', 'OpenAI API', 'openai-api-rest');

    final models = await db.query('llm_models');
    for (final model in models) {
      int? channelId;
      final type = model['type'] as String;
      final isPaid = model['is_paid'] == 1;
      if (type == 'google-genai') {
        channelId = isPaid ? googlePaidId : googleFreeId;
      } else if (type == 'openai-api') {
        channelId = openaiId;
      }
      if (channelId != null) {
        await db.update(
          'llm_models',
          {'channel_id': channelId},
          where: 'id = ?',
          whereArgs: [model['id']],
        );
      }
    }
  }

  static Future<void> _createV14Tables(Database db) async {
    // 1. Create system_prompts table
    await db.execute('''
      CREATE TABLE system_prompts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        type TEXT NOT NULL
      )
    ''');

    // 2. Migrate existing "Refiner" prompts
    // Find the Refiner tag
    final refinerTag = await db.query(
      'prompt_tags',
      where: 'name = ?',
      whereArgs: ['Refiner'],
      limit: 1,
    );
    if (refinerTag.isNotEmpty) {
      final refinerTagId = refinerTag.first['id'] as int;

      // Get all prompts with this tag
      final refinerPrompts = await db.query(
        'prompts',
        where: 'tag_id = ?',
        whereArgs: [refinerTagId],
      );

      for (final p in refinerPrompts) {
        await db.insert('system_prompts', {
          'title': p['title'],
          'content': p['content'],
          'type': 'refiner',
        });
      }

      // Delete from prompts table
      await db.delete('prompts', where: 'tag_id = ?', whereArgs: [refinerTagId]);

      // Delete the system tag
      await db.delete('prompt_tags', where: 'id = ?', whereArgs: [refinerTagId]);
    }
  }

  static Future<void> _createV13Tables(Database db) async {
    // 1. Create prompt_tags table
    await db.execute('''
      CREATE TABLE prompt_tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color INTEGER,
        is_system INTEGER DEFAULT 0
      )
    ''');

    // 2. Add tag_id to prompts
    await db.execute('ALTER TABLE prompts ADD COLUMN tag_id INTEGER REFERENCES prompt_tags(id)');

    // 3. Migrate existing tags
    final allPrompts = await db.query('prompts');
    final Set<String> uniqueTags = allPrompts.map((p) => p['tag'] as String).toSet();

    // Ensure "General" and "Refiner" exist even if no prompts use them
    uniqueTags.add('General');
    uniqueTags.add('Refiner');

    final Map<String, int> tagMap = {};
    for (final tagName in uniqueTags) {
      final isRefiner = tagName == 'Refiner';
      final id = await db.insert('prompt_tags', {
        'name': tagName,
        'color': isRefiner ? 0xFF9C27B0 : 0xFF607D8B, // Purple for Refiner, BlueGrey for others
        'is_system': isRefiner ? 1 : 0,
      });
      tagMap[tagName] = id;
    }

    // 4. Update prompts with tag_id
    for (final p in allPrompts) {
      final tagName = p['tag'] as String;
      final tagId = tagMap[tagName];
      if (tagId != null) {
        await db.update('prompts', {'tag_id': tagId}, where: 'id = ?', whereArgs: [p['id']]);
      }
    }
  }

  static Future<void> _createV12Tables(Database db) async {
    await _addColumnIfNotExists(db, 'prompts', 'tag_color', 'INTEGER');
  }

  static Future<void> _createV11Tables(Database db) async {
    await _addColumnIfNotExists(db, 'tasks', 'channel_tag', 'TEXT');
    await _addColumnIfNotExists(db, 'tasks', 'channel_color', 'INTEGER');
  }

  /// Adds a column when the table lacks it. Returns true when the column was
  /// actually added, so a migration can seed the new column *only* on the
  /// upgrade that introduced it — re-running the backfill on every launch
  /// would overwrite whatever the user has arranged since.
  static Future<bool> _addColumnIfNotExists(
    Database db,
    String tableName,
    String columnName,
    String columnType,
  ) async {
    final tableInfo = await db.rawQuery('PRAGMA table_info($tableName)');
    final bool columnExists = tableInfo.any((column) => column['name'] == columnName);
    if (columnExists) return false;
    await db.execute('ALTER TABLE $tableName ADD COLUMN $columnName $columnType');
    return true;
  }
}
