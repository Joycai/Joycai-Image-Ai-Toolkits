import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/pricing_group.dart';
import 'package:joycai_image_ai_toolkits/models/prompt.dart';
import 'package:joycai_image_ai_toolkits/models/spec_rate.dart';
import 'package:joycai_image_ai_toolkits/models/task_item.dart';
import 'package:joycai_image_ai_toolkits/models/token_usage.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_migrations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Covers the v30 upgrade (cache pricing) against a database shaped the way an
/// existing user's actually is — the columns are added by ALTER, not created
/// fresh, and the rows already in there have to keep pricing correctly.
void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  /// The `llm_models` table as it stood before v32, i.e. still carrying the
  /// redundant `type` column. Every fixture that calls `migrate` from below 32
  /// needs it, because the v32 step rebuilds this table.
  Future<void> createPreV32LlmModelsTable(Database db) async {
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
        request_fee REAL DEFAULT 0.0,
        channel_id INTEGER,
        fee_group_id INTEGER,
        force_view_all_images INTEGER DEFAULT 0,
        context_window INTEGER,
        supports_stream INTEGER DEFAULT 1,
        supports_standard INTEGER DEFAULT 1,
        est_mean_ms REAL DEFAULT 0.0,
        est_sd_ms REAL DEFAULT 0.0,
        tasks_since_update INTEGER DEFAULT 0
      )
    ''');
  }

  /// The `tasks` table as it stood before v31, i.e. without its logs column.
  ///
  /// Every fixture here needs it: `migrate` keys each step off `oldVersion`
  /// alone and ignores `newVersion`, so any migrate() call from below 31 runs
  /// the v31 step and touches this table.
  Future<void> createPreV31TasksTable(Database db) async {
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY, image_path TEXT, status TEXT, parameters TEXT,
        result_path TEXT, start_time TEXT, end_time TEXT, model_id TEXT,
        type TEXT DEFAULT 'imageProcess', use_stream INTEGER DEFAULT 1,
        model_pk INTEGER, channel_tag TEXT, channel_color INTEGER
      )
    ''');
  }

  /// A v29-shaped database: the pre-cache-pricing schema, built by hand because
  /// `onCreate` would otherwise hand us the current one and make the migration
  /// a no-op.
  Future<Database> openV29Db() async {
    final db = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 29),
    );
    await createPreV31TasksTable(db);
    await createPreV32LlmModelsTable(db);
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
    await db.execute('''
      CREATE TABLE usage_checkpoints (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        total_input_tokens INTEGER DEFAULT 0,
        total_output_tokens INTEGER DEFAULT 0,
        total_request_count INTEGER DEFAULT 0,
        total_cost REAL DEFAULT 0.0,
        metadata TEXT
      )
    ''');
    return db;
  }

  Future<Set<String>> columnsOf(Database db, String table) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    return info.map((c) => c['name'] as String).toSet();
  }

  test('v30 adds the cache columns to an existing database', () async {
    final db = await openV29Db();
    addTearDown(db.close);

    await DatabaseMigration.migrate(db, 29, 30);

    expect(await columnsOf(db, 'fee_groups'), contains('cache_input_price'));
    expect(await columnsOf(db, 'token_usage'), containsAll(['cache_tokens', 'cache_price']));
    expect(await columnsOf(db, 'usage_checkpoints'), contains('total_cache_tokens'));
  });

  test('pre-existing fee groups migrate to an unset (not free) cache rate', () async {
    final db = await openV29Db();
    addTearDown(db.close);
    await db.insert('fee_groups', {'name': 'Old Group', 'input_price': 3.0, 'output_price': 9.0});

    await DatabaseMigration.migrate(db, 29, 30);

    final group = PricingGroup.fromMap((await db.query('fee_groups')).single);
    // Null, not 0.0 — an untouched group must keep billing cache hits at the
    // input rate rather than silently making them free.
    expect(group.cacheInputPrice, isNull);
    expect(group.effectiveCacheInputPrice, 3.0);
  });

  test('usage rows recorded before the upgrade still price unchanged', () async {
    final db = await openV29Db();
    addTearDown(db.close);
    await db.insert('token_usage', {
      'model_id': 'gemini-2.5-pro',
      'timestamp': DateTime(2026, 1, 1).toIso8601String(),
      'input_tokens': 1000000,
      'output_tokens': 1000000,
      'input_price': 2.0,
      'output_price': 10.0,
      'billing_mode': 'token',
    });

    await DatabaseMigration.migrate(db, 29, 30);

    final row = (await db.query('token_usage')).single;
    expect(row['cache_tokens'], 0);
    expect(row['cache_price'], isNull);
    expect(TokenUsage.fromMap(row).cost, closeTo(12.0, 1e-9));
  });

  test('a fresh database is created with the cache columns', () async {
    final db = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 30,
        onCreate: (db, _) => DatabaseMigration.onCreate(db),
      ),
    );
    addTearDown(db.close);

    expect(await columnsOf(db, 'fee_groups'), contains('cache_input_price'));
    expect(await columnsOf(db, 'token_usage'), containsAll(['cache_tokens', 'cache_price']));
    expect(await columnsOf(db, 'usage_checkpoints'), contains('total_cache_tokens'));
  });

  /// A v30 database carrying only what the v31 upgrade touches.
  Future<Database> openV30TasksDb() async {
    final db = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 30),
    );
    await createPreV31TasksTable(db);
    await createPreV32LlmModelsTable(db);
    return db;
  }

  test('v38 adds the operation provenance columns to tasks', () async {
    final db = await openV30TasksDb();
    addTearDown(db.close);

    await DatabaseMigration.migrate(db, 37, 38);

    expect(await columnsOf(db, 'tasks'), containsAll(['operation_name', 'operation_surface']));

    // Pre-v38 rows read back with null provenance — the poll router treats
    // that as "fall back to the id-prefix guards", never as an error.
    await db.insert('tasks', {
      'id': 'pre-v38-task',
      'image_path': '[]',
      'status': 'processing',
      'parameters': '{}',
      'result_path': '[]',
      'model_id': 'sora-2',
    });
    final row = (await db.query('tasks')).single;
    expect(TaskItem.fromMap(row).operationSurface, isNull);

    // Re-running the step (upgrade/downgrade round trip) must be a no-op.
    await DatabaseMigration.migrate(db, 37, 38);
  });

  test('v39 adds tasks.created_at and backfills it from what each row has', () async {
    final db = await openV30TasksDb();
    addTearDown(db.close);

    // Three kinds of pre-v39 row: one that ran, one that only ever finished
    // (a restore-shaped oddity), and one still waiting with no clock at all.
    await db.insert('tasks', {
      'id': 'ran',
      'image_path': '[]',
      'status': 'completed',
      'parameters': '{}',
      'result_path': '[]',
      'start_time': '2026-09-01T10:00:00.000',
      'end_time': '2026-09-01T10:01:00.000',
    });
    await db.insert('tasks', {
      'id': 'ended-only',
      'image_path': '[]',
      'status': 'completed',
      'parameters': '{}',
      'result_path': '[]',
      'end_time': '2026-09-01T11:00:00.000',
    });
    await db.insert('tasks', {
      'id': 'waiting',
      'image_path': '[]',
      'status': 'pending',
      'parameters': '{}',
      'result_path': '[]',
    });

    final before = DateTime.now();
    await DatabaseMigration.migrate(db, 38, 39);

    expect(await columnsOf(db, 'tasks'), contains('created_at'));

    final rows = {
      for (final row in await db.query('tasks')) row['id'] as String: TaskItem.fromMap(row),
    };
    expect(rows['ran']!.createdAt, DateTime(2026, 9, 1, 10));
    expect(rows['ended-only']!.createdAt, DateTime(2026, 9, 1, 11));
    // Stamped with the upgrade moment, in local time, so it sorts as the
    // newest thing in the list rather than as 1970.
    final stamped = rows['waiting']!.createdAt;
    expect(stamped.isBefore(before.subtract(const Duration(minutes: 1))), isFalse);
    expect(stamped.isAfter(DateTime.now().add(const Duration(minutes: 1))), isFalse);

    // Re-running the step must neither throw nor restamp what is filled.
    await DatabaseMigration.migrate(db, 38, 39);
    final again = TaskItem.fromMap(
      (await db.query('tasks', where: 'id = ?', whereArgs: ['ran'])).single,
    );
    expect(again.createdAt, DateTime(2026, 9, 1, 10));
  });

  group('v40 rewrites the pre-pair theme seed to a preset key', () {
    Future<Database> settingsDb() async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
      return db;
    }

    Future<Map<String, String>> settingsOf(Database db) async => {
      for (final row in await db.query('settings')) row['key'] as String: row['value'] as String,
    };

    test('a recognised seed becomes its preset, and the old row goes', () async {
      final db = await settingsDb();
      // Colors.blueGrey, as the pre-pair picker stored it: an ARGB int.
      await db.insert('settings', {'key': 'theme_seed_color', 'value': '${0xFF607D8B}'});

      await DatabaseMigration.migrate(db, 39, 40);

      expect(await settingsOf(db), {'theme_accent': 'BlueGrey'});
    });

    test('an accent the user already re-picked wins over the seed', () async {
      final db = await settingsDb();
      await db.insert('settings', {'key': 'theme_seed_color', 'value': '${0xFF607D8B}'});
      await db.insert('settings', {'key': 'theme_accent', 'value': 'Rose'});

      await DatabaseMigration.migrate(db, 39, 40);

      expect(await settingsOf(db), {'theme_accent': 'Rose'});
    });

    test('an unrecognised seed is dropped, not guessed at', () async {
      final db = await settingsDb();
      await db.insert('settings', {'key': 'theme_seed_color', 'value': '${0xFF123456}'});

      await DatabaseMigration.migrate(db, 39, 40);

      expect(await settingsOf(db), isEmpty);
    });

    test('nothing to migrate is not an error, and the step is idempotent', () async {
      final db = await settingsDb();
      await DatabaseMigration.migrate(db, 39, 40);
      await db.insert('settings', {'key': 'theme_seed_color', 'value': '${0xFF4A72E8}'});
      await DatabaseMigration.migrate(db, 39, 40);
      await DatabaseMigration.migrate(db, 39, 40);

      expect(await settingsOf(db), {'theme_accent': 'Blue'});
    });
  });

  test('a fresh database is created with tasks.created_at', () async {
    final db = await factory.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await DatabaseMigration.onCreate(db);
    expect(await columnsOf(db, 'tasks'), contains('created_at'));
  });

  group('v41 gives channels a default fee group', () {
    /// `llm_channels` as it stood at v40.
    Future<Database> v40ChannelsDb() async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      await db.execute('''
        CREATE TABLE llm_channels (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          display_name TEXT NOT NULL,
          endpoint TEXT NOT NULL,
          api_key TEXT NOT NULL,
          type TEXT NOT NULL,
          enable_discovery INTEGER DEFAULT 1,
          tag TEXT,
          tag_color INTEGER,
          sort_order INTEGER DEFAULT 0
        )
      ''');
      return db;
    }

    test('an existing channel gains the column with no default, and keeps its row', () async {
      final db = await v40ChannelsDb();
      addTearDown(db.close);
      await db.insert('llm_channels', {
        'display_name': 'Mine',
        'endpoint': 'https://example.com/v1',
        'api_key': 'k',
        'type': 'openai-api-rest',
      });

      await DatabaseMigration.migrate(db, 40, 41);

      expect(await columnsOf(db, 'llm_channels'), contains('default_fee_group_id'));
      final row = (await db.query('llm_channels')).single;
      expect(row['display_name'], 'Mine');
      expect(row['default_fee_group_id'], isNull);
    });

    test('the step is idempotent', () async {
      final db = await v40ChannelsDb();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 40, 41);
      await DatabaseMigration.migrate(db, 40, 41);
      expect(await columnsOf(db, 'llm_channels'), contains('default_fee_group_id'));
    });

    test('a fresh database is created with the column', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'llm_channels'), contains('default_fee_group_id'));
    });
  });

  test('v31 adds the logs column to an existing database', () async {
    final db = await openV30TasksDb();
    addTearDown(db.close);

    await DatabaseMigration.migrate(db, 30, 31);

    expect(await columnsOf(db, 'tasks'), contains('logs'));
  });

  test('tasks recorded before the upgrade survive it with an empty log', () async {
    final db = await openV30TasksDb();
    addTearDown(db.close);
    await db.insert('tasks', {
      'id': 'old-task',
      'image_path': '["a.png"]',
      'status': 'failed',
      'parameters': '{}',
      'result_path': '[]',
      'model_id': 'gpt-image-2',
    });

    await DatabaseMigration.migrate(db, 30, 31);

    final row = (await db.query('tasks')).single;
    expect(row['logs'], isNull);
    // The row is still readable — a null log must not sink the queue reload.
    expect(TaskItem.fromMap(row).logs, isEmpty);
  });

  test('v32 drops llm_models.type and keeps every row intact', () async {
    final db = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 31),
    );
    addTearDown(db.close);
    await createPreV32LlmModelsTable(db);
    await db.insert('llm_models', {
      'model_id': 'gemini-3-pro-image',
      'model_name': 'Nano Banana Pro',
      'type': 'google-genai', // the stale copy being dropped
      'tag': 'image',
      'is_paid': 1,
      'sort_order': 3,
      'channel_id': 7,
      'fee_group_id': 2,
      'force_view_all_images': 1,
      'context_window': 1048576,
      'supports_stream': 0,
      'supports_standard': 1,
      'est_mean_ms': 1234.5,
      'tasks_since_update': 4,
    });

    await DatabaseMigration.migrate(db, 31, 32);

    final columns = await columnsOf(db, 'llm_models');
    expect(columns, isNot(contains('type')));
    expect(
      columns,
      containsAll([
        'model_id',
        'tag',
        'channel_id',
        'fee_group_id',
        'context_window',
        'supports_stream',
      ]),
    );

    final row = (await db.query('llm_models')).single;
    expect(row['model_id'], 'gemini-3-pro-image');
    expect(row['model_name'], 'Nano Banana Pro');
    expect(row['tag'], 'image');
    expect(row['is_paid'], 1);
    expect(row['sort_order'], 3);
    expect(row['channel_id'], 7);
    expect(row['fee_group_id'], 2);
    expect(row['force_view_all_images'], 1);
    expect(row['context_window'], 1048576);
    expect(row['supports_stream'], 0);
    expect(row['supports_standard'], 1);
    expect(row['est_mean_ms'], 1234.5);
    expect(row['tasks_since_update'], 4);
  });

  test('a task written after the upgrade reloads with its log', () async {
    final db = await openV30TasksDb();
    addTearDown(db.close);
    await DatabaseMigration.migrate(db, 30, 31);

    final task = TaskItem(id: 't1', imagePaths: [], modelId: 'm', parameters: {})
      ..addLog('Start processing')
      ..addLog('Error: quota exceeded');
    await db.insert('tasks', task.toMap());

    final reloaded = TaskItem.fromMap((await db.query('tasks')).single);
    expect(reloaded.logs, hasLength(2));
    expect(reloaded.logs.last, contains('quota exceeded'));
  });

  test('a fresh database is created with the logs column', () async {
    final db = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 31,
        onCreate: (db, _) => DatabaseMigration.onCreate(db),
      ),
    );
    addTearDown(db.close);

    expect(await columnsOf(db, 'tasks'), contains('logs'));
  });

  group('v42 adds spec billing', () {
    const groupColumns = ['output_unit', 'output_rates'];
    const usageColumns = ['output_units', 'output_unit_price', 'output_unit', 'output_spec'];

    test('existing groups gain the defaults and keep their mode and rates', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await db.insert('fee_groups', {
        'name': 'Old',
        'billing_mode': 'request',
        'request_price': 0.02,
      });

      await DatabaseMigration.migrate(db, 41, 42);

      expect(await columnsOf(db, 'fee_groups'), containsAll(groupColumns));
      final g = PricingGroup.fromMap((await db.query('fee_groups')).single);
      expect(g.billingMode, 'request');
      expect(g.requestPrice, 0.02);
      expect(g.outputUnit, OutputUnit.image);
      expect(g.outputRates, isEmpty);
    });

    test('usage rows recorded before the upgrade still price unchanged', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await db.insert('token_usage', {
        'model_id': 'm',
        'timestamp': '2026-01-01T00:00:00',
        'billing_mode': 'request',
        'request_count': 2,
        'request_price': 0.05,
      });

      await DatabaseMigration.migrate(db, 41, 42);

      expect(await columnsOf(db, 'token_usage'), containsAll(usageColumns));
      final row = (await db.query('token_usage')).single;
      expect(TokenUsage.fromMap(row).cost, closeTo(0.10, 1e-9));
      expect(row['output_units'], 0.0);
    });

    test('a spec-billed group and its usage round-trip through the new columns', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      // From 29, not 41: toMap writes every column a live group has, and
      // the v29 fixture lacks the cache-price one v30 adds.
      await DatabaseMigration.migrate(db, 29, 42);

      final id = await db.insert(
        'fee_groups',
        PricingGroup(
          name: 'Veo',
          billingMode: 'spec',
          outputUnit: OutputUnit.second,
          outputRates: const [
            SpecRate(size: '1080p', price: 0.30),
            SpecRate(price: 0.10),
          ],
        ).toMap(includeId: false),
      );
      final g = PricingGroup.fromMap(
        (await db.query('fee_groups', where: 'id = ?', whereArgs: [id])).single,
      );
      expect(g.outputUnit, OutputUnit.second);
      expect(g.outputRates.map((r) => r.price), [0.30, 0.10]);

      await db.insert('token_usage', {
        'model_id': 'veo',
        'timestamp': '2026-01-01T00:00:00',
        'billing_mode': 'spec',
        'output_units': 8.0,
        'output_unit_price': 0.30,
        'output_unit': 'second',
        'output_spec': '{"size":"1080p","seconds":8,"matched":true}',
      });
      final row = (await db.query('token_usage')).single;
      expect(TokenUsage.fromMap(row).cost, closeTo(2.40, 1e-9));
    });

    test('the step is idempotent', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 41, 42);
      await DatabaseMigration.migrate(db, 41, 42);
      expect(await columnsOf(db, 'fee_groups'), containsAll(groupColumns));
    });

    test('a fresh database is created with every column', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'fee_groups'), containsAll(groupColumns));
      expect(await columnsOf(db, 'token_usage'), containsAll(usageColumns));
    });
  });

  group('v48 adds input-image billing', () {
    const groupColumns = ['input_unit_price', 'input_free_units'];
    const usageColumns = ['input_images', 'input_units', 'input_unit_price'];

    test('existing groups charge nothing for inputs and keep their table', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 29, 47);
      await db.insert('fee_groups', {
        'name': 'Seedream',
        'billing_mode': 'spec',
        'output_unit': 'image',
        'output_rates': '[{"price":0.3}]',
      });

      await DatabaseMigration.migrate(db, 47, 48);
      await DatabaseMigration.migrate(db, 47, 48);

      expect(await columnsOf(db, 'fee_groups'), containsAll(groupColumns));
      final g = PricingGroup.fromMap((await db.query('fee_groups')).single);
      expect(g.inputUnitPrice, 0.0);
      expect(g.inputFreeUnits, 0);
      expect(g.chargesInputImages, isFalse);
      expect(g.outputRates.single.price, 0.3);
    });

    test('spec rows recorded before the upgrade price as they did', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 29, 47);
      await db.insert('token_usage', {
        'model_id': 'seedream',
        'timestamp': '2026-01-01T00:00:00',
        'billing_mode': 'spec',
        'output_units': 2.0,
        'output_unit_price': 0.3,
        'output_unit': 'image',
      });

      await DatabaseMigration.migrate(db, 47, 48);

      expect(await columnsOf(db, 'token_usage'), containsAll(usageColumns));
      final row = TokenUsage.fromMap((await db.query('token_usage')).single);
      expect(row.cost, closeTo(0.6, 1e-9));
      expect(row.spec!.inputImages, 0);
    });

    test('a group that charges for inputs and its usage round-trip', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'fee_groups'), containsAll(groupColumns));
      expect(await columnsOf(db, 'token_usage'), containsAll(usageColumns));

      await db.insert(
        'fee_groups',
        PricingGroup(
          name: 'Seedream pro',
          billingMode: 'spec',
          outputRates: const [SpecRate(price: 0.3)],
          inputUnitPrice: 0.02,
          inputFreeUnits: 1,
        ).toMap(includeId: false),
      );
      final g = PricingGroup.fromMap(
        (await db.query('fee_groups', where: 'name = ?', whereArgs: ['Seedream pro'])).single,
      );
      expect(g.inputUnitPrice, 0.02);
      expect(g.inputFreeUnits, 1);
      expect(g.chargesInputImages, isTrue);

      await db.insert(
        'token_usage',
        TokenUsage(
          modelId: 'seedream',
          timestamp: DateTime(2026, 9, 21),
          billingMode: 'spec',
          spec: const UsageSpecBilling(
            unit: OutputUnit.image,
            units: 1,
            unitPrice: 0.3,
            inputImages: 3,
            inputUnits: 2,
            inputUnitPrice: 0.02,
          ),
        ).toMap(),
      );
      final row = TokenUsage.fromMap((await db.query('token_usage')).single);
      expect(row.spec!.inputImages, 3);
      expect(row.cost, closeTo(0.34, 1e-9));
    });
  });

  group('v49 adds the provider-reported cost', () {
    test('rows recorded before the upgrade report nothing and price as they did', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 29, 48);
      await db.insert('token_usage', {
        'model_id': 'grok-imagine-image-2.0',
        'timestamp': '2026-09-01T00:00:00',
        'billing_mode': 'spec',
        'output_units': 1.0,
        'output_unit_price': 0.06,
        'output_unit': 'image',
      });

      await DatabaseMigration.migrate(db, 48, 49);
      await DatabaseMigration.migrate(db, 48, 49);

      expect(await columnsOf(db, 'token_usage'), contains('reported_cost'));
      final row = TokenUsage.fromMap((await db.query('token_usage')).single);
      expect(row.reportedCost, isNull);
      expect(row.cost, closeTo(0.06, 1e-9));
    });

    test('a reported cost round-trips beside the snapshot, and NULL stays NULL', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'token_usage'), contains('reported_cost'));

      await db.insert(
        'token_usage',
        TokenUsage(
          modelId: 'grok-imagine-image-2.0',
          timestamp: DateTime(2026, 9, 22),
          billingMode: 'spec',
          spec: const UsageSpecBilling(unit: OutputUnit.image, units: 1, unitPrice: 0.06),
          reportedCost: 0.07,
        ).toMap(),
      );
      await db.insert(
        'token_usage',
        TokenUsage(
          modelId: 'seedream',
          timestamp: DateTime(2026, 9, 22),
          billingMode: 'spec',
          spec: const UsageSpecBilling(unit: OutputUnit.image, units: 1, unitPrice: 0.3),
        ).toMap(),
      );
      final rows = (await db.query('token_usage', orderBy: 'id')).map(TokenUsage.fromMap).toList();
      expect(rows[0].reportedCost, 0.07);
      expect(rows[0].cost, closeTo(0.07, 1e-9));
      expect(rows[0].snapshotCost, closeTo(0.06, 1e-9));
      expect(rows[1].reportedCost, isNull);
      expect(rows[1].cost, closeTo(0.3, 1e-9));
    });
  });

  group('v43 adds the fee-group order', () {
    test('existing groups keep their creation order', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await db.insert('fee_groups', {'name': 'First', 'billing_mode': 'token'});
      await db.insert('fee_groups', {'name': 'Second', 'billing_mode': 'token'});

      await DatabaseMigration.migrate(db, 42, 43);

      expect(await columnsOf(db, 'fee_groups'), contains('sort_order'));
      // Backfilled from the id, so the upgraded list reads as it always did
      // rather than every row tying at the column default.
      final rows = await db.query('fee_groups', orderBy: 'sort_order ASC, id ASC');
      expect(rows.map((r) => r['name']), ['First', 'Second']);
      expect(rows.map((r) => r['sort_order']), rows.map((r) => r['id']));
    });

    test('the step is idempotent and does not reset an arranged order', () async {
      final db = await openV29Db();
      addTearDown(db.close);
      await db.insert('fee_groups', {'name': 'A', 'billing_mode': 'token'});
      await db.insert('fee_groups', {'name': 'B', 'billing_mode': 'token'});
      await DatabaseMigration.migrate(db, 42, 43);
      await db.update('fee_groups', {'sort_order': 0}, where: 'name = ?', whereArgs: ['B']);
      await db.update('fee_groups', {'sort_order': 1}, where: 'name = ?', whereArgs: ['A']);

      await DatabaseMigration.migrate(db, 42, 43);

      final rows = await db.query('fee_groups', orderBy: 'sort_order ASC');
      expect(rows.map((r) => r['name']), ['B', 'A']);
    });

    test('a fresh database is created with the column', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'fee_groups'), contains('sort_order'));
    });
  });

  group('v44 gives models an output cap', () {
    /// `llm_models` as a v43 database holds it: the v32 shape plus the
    /// columns v35–v39 added. Only the columns the step touches matter.
    Future<Database> v43ModelsDb() async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      await db.execute('''
        CREATE TABLE llm_models (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          model_id TEXT NOT NULL,
          model_name TEXT NOT NULL,
          tag TEXT NOT NULL,
          context_window INTEGER,
          wire_protocol TEXT
        )
      ''');
      return db;
    }

    test('an existing model gains the column unset, and keeps its row', () async {
      final db = await v43ModelsDb();
      addTearDown(db.close);
      await db.insert('llm_models', {
        'model_id': 'gpt-5.6',
        'model_name': 'GPT',
        'tag': 'chat',
        'context_window': 131072,
      });

      await DatabaseMigration.migrate(db, 43, 44);

      expect(await columnsOf(db, 'llm_models'), contains('max_output_tokens'));
      final row = (await db.query('llm_models')).single;
      expect(row['model_id'], 'gpt-5.6');
      expect(row['context_window'], 131072);
      // Unset, never a default: a cap nobody chose would be sent as a fact.
      expect(row['max_output_tokens'], isNull);
    });

    test('the step is idempotent and keeps a value already stored', () async {
      final db = await v43ModelsDb();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 43, 44);
      await db.insert('llm_models', {
        'model_id': 'claude-opus-5',
        'model_name': 'Claude',
        'tag': 'chat',
        'max_output_tokens': 65536,
      });

      await DatabaseMigration.migrate(db, 43, 44);

      final row = (await db.query('llm_models')).single;
      expect(row['max_output_tokens'], 65536);
    });

    test('a fresh database is created with the column', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'llm_models'), contains('max_output_tokens'));
    });
  });

  group('v55 gives models the server-side session switch', () {
    /// `llm_models` with only the columns the step touches.
    Future<Database> v54ModelsDb() async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      await db.execute('''
        CREATE TABLE llm_models (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          model_id TEXT NOT NULL,
          model_name TEXT NOT NULL,
          tag TEXT NOT NULL,
          wire_protocol TEXT
        )
      ''');
      return db;
    }

    test('an existing model gains the switch off, and keeps its row', () async {
      final db = await v54ModelsDb();
      addTearDown(db.close);
      await db.insert('llm_models', {
        'model_id': 'gemini-4-neon',
        'model_name': 'Neon',
        'tag': 'chat',
        'wire_protocol': 'gemini-interactions',
      });

      await DatabaseMigration.migrate(db, 54, 55);

      expect(await columnsOf(db, 'llm_models'), contains('server_session'));
      final row = (await db.query('llm_models')).single;
      expect(row['model_id'], 'gemini-4-neon');
      // Off for every existing row — the stateless request stays the default.
      expect(LLMModel.fromMap(row).serverSession, isFalse);
    });

    test('the step is idempotent and keeps a value already stored', () async {
      final db = await v54ModelsDb();
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 54, 55);
      await db.insert('llm_models', {
        'model_id': 'gemini-4-neon',
        'model_name': 'Neon',
        'tag': 'chat',
        'server_session': 1,
      });

      await DatabaseMigration.migrate(db, 54, 55);

      expect(LLMModel.fromMap((await db.query('llm_models')).single).serverSession, isTrue);
    });

    test('a fresh database is created with the column', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'llm_models'), contains('server_session'));
    });
  });

  group('v46 adds the layer table', () {
    test('an existing database gains an empty table, idempotently', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.migrate(db, 45, 46);
      await db.insert('image_layers', {
        'path': '/out/base.jpeg',
        'set_id': 's',
        'z_index': 0,
        'created_at': '2026-09-18T00:00:00',
      });
      await DatabaseMigration.migrate(db, 45, 46);
      expect(await db.query('image_layers'), hasLength(1));
      expect(
        await columnsOf(db, 'image_layers'),
        containsAll(['set_id', 'z_index', 'box_left', 'box_bottom']),
      );
    });

    test('a fresh database is created with the table', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(await columnsOf(db, 'image_layers'), contains('description'));
    });
  });

  group('v47 gives a task preset an output kind', () {
    test('every preset that was there hands back a prompt, idempotently', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await db.execute(
        'CREATE TABLE system_prompts (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, content TEXT NOT NULL, type TEXT NOT NULL)',
      );
      await db.insert('system_prompts', {'title': 'old', 'content': 'c', 'type': 'refiner'});
      await DatabaseMigration.migrate(db, 46, 47);
      await DatabaseMigration.migrate(db, 46, 47);
      expect((await db.query('system_prompts')).single['output_kind'], 'prompt');
    });

    test('a row written without the key — an older export — is a prompt', () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await DatabaseMigration.onCreate(db);
      expect(
        await columnsOf(db, 'system_prompts'),
        contains('output_kind'),
        reason: 'a fresh database has the column too',
      );
      await db.insert('system_prompts', {'title': 't', 'content': 'c', 'type': 'refiner'});
      final row = (await db.query('system_prompts', where: 'title = ?', whereArgs: ['t'])).single;
      expect(row['output_kind'], 'prompt');
      expect(SystemPrompt.fromMap(row).outputKind, PresetOutputKind.prompt);
    });
  });

  group('SystemPrompt.outputKind', () {
    SystemPrompt preset(String type, PresetOutputKind kind) =>
        SystemPrompt(title: 't', content: 'c', type: type, outputKind: kind);

    test('survives the map an export writes and an import reads', () {
      final map = preset(SystemPrompt.typeRefiner, PresetOutputKind.analysis).toMap();
      expect(map['output_kind'], 'analysis');
      expect(SystemPrompt.fromMap(map).outputKind, PresetOutputKind.analysis);
    });

    test('a value this build does not know reads as a prompt', () {
      final map = preset(SystemPrompt.typeRefiner, PresetOutputKind.prompt).toMap()
        ..['output_kind'] = 'table';
      expect(SystemPrompt.fromMap(map).outputKind, PresetOutputKind.prompt);
    });

    test('only a refiner preset has one', () {
      final rename = preset(SystemPrompt.typeRename, PresetOutputKind.analysis);
      expect(rename.outputKind, PresetOutputKind.prompt);
      expect(rename.toMap()['output_kind'], 'prompt');
    });
  });
}
