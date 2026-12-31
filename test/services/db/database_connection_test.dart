import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_connection.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/cookie_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/fake_async_database_rule.dart';
import '../../support/in_memory_database.dart';
import '../../support/private_data_dir.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  usePrivateDataDir('joycai_database_connection_test');

  test('repository-first and facade startup share one connection and access hook', () async {
    final before = databaseAccesses;
    final handles = await Future.wait([RepositoryContext().database, DatabaseService().database]);
    expect(handles.last, same(handles.first));
    expect(databaseAccesses - before, 2);

    final injected = await openTestDatabase();
    addTearDown(() => closeTestDatabase(injected));
    expect(await injected.database, isNot(same(handles.first)));
    expect(await injected.usageJournalDirectory, isNull);
    final start = databaseAccesses;
    await CookieRepository().setRetention(CookieRetention.week);
    await CookieRepository(db: injected).setRetention(CookieRetention.untilCleared);
    expect(databaseAccesses - start, 2);
    expect(
      await DatabaseService().getSetting(CookieRepository.retentionKey),
      CookieRetention.week.id,
    );
    expect(
      await injected.getSetting(CookieRepository.retentionKey),
      CookieRetention.untilCleared.id,
    );
  });
}
