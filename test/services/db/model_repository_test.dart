import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/models/llm_model.dart';
import 'package:joycai_image_ai_toolkits/models/pricing_group.dart';
import 'package:joycai_image_ai_toolkits/services/db/database_service.dart';
import 'package:joycai_image_ai_toolkits/services/db/repositories/model_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/in_memory_database.dart';

void main() {
  sqfliteFfiInit();

  late DatabaseService db;
  late ModelRepository repository;

  setUp(() async {
    db = await openTestDatabase();
    repository = ModelRepository(db: db);
  });
  tearDown(() => closeTestDatabase(db));

  test('legacy IDs match the first catalogue row, including ties and reordering', () async {
    LLMModel model(String modelId, String name) =>
        LLMModel(modelId: modelId, modelName: name, tag: 'chat');

    final first = await repository.addModel(model('shared', 'First'));
    final second = await repository.addModel(model('shared', 'Second'));
    final differentCase = await repository.addModel(model('Shared', 'Uppercase'));

    expect((await repository.getModelByLegacyId('shared'))?.id, first);
    expect((await repository.getModelByLegacyId('Shared'))?.id, differentCase);
    expect(await repository.getModelByLegacyId('SHARED'), isNull);
    expect((await repository.getModel(second))?.modelName, 'Second');
    expect(await repository.getModel(0), isNull);

    await repository.updateModelOrder([differentCase, second, first]);
    expect((await repository.getModelByLegacyId('shared'))?.id, second);
    await repository.deleteModel(second);
    expect((await repository.getModelByLegacyId('shared'))?.id, first);
  });

  test('pricing group lookup follows its primary key across edits and reordering', () async {
    final first = await repository.addPricingGroup(PricingGroup(name: 'First', inputPrice: 3));
    final second = await repository.addPricingGroup(PricingGroup(name: 'Second', inputPrice: 4));
    await repository.updatePricingGroupOrder([second, first]);
    expect((await repository.getPricingGroup(first))?.inputPrice, 3);
    await repository.updatePricingGroup(first, PricingGroup(name: 'Edited', inputPrice: 2));
    expect((await repository.getPricingGroup(first))?.inputPrice, 2);
    await repository.deletePricingGroup(first);
    expect(await repository.getPricingGroup(first), isNull);
  });
}
