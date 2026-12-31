import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/context_budget.dart';
import 'package:joycai_image_ai_toolkits/widgets/models/model_edit/model_token_draft.dart';

void main() {
  test('only a specified context requires a valid token count', () {
    final draft = ModelTokenDraft(contextWindow: null, outputCap: null, onNormalized: () {});
    addTearDown(draft.dispose);
    expect(draft.contextValid, isTrue);
    expect(draft.storedContext, isNull);

    draft.contextMode = ContextWindowMode.specified;
    expect(draft.contextValid, isFalse);
    expect(draft.storedContext, isNull);
    draft.contextCtrl.text = '128k';
    expect(draft.storedContext, 131072);

    draft.contextMode = ContextWindowMode.unlimited;
    expect(draft.storedContext, 0);
    draft.contextMode = ContextWindowMode.unset;
    expect(draft.storedContext, isNull);
  });

  test('changing route clears an invalid cap but retains the model-wide context', () {
    final draft = ModelTokenDraft(contextWindow: 8192, outputCap: 4096, onNormalized: () {});
    addTearDown(draft.dispose);
    expect(draft.storedOutputCap, 4096);
    draft.outputCapCtrl.clear();
    draft.outputCapTouched = true;
    draft.contextCtrl.text = '16k';
    expect(draft.outputCapValid, isFalse);

    draft.loadOutputCap(null);
    expect(draft.outputCapTouched, isFalse);
    expect(draft.outputCapSpecified, isFalse);
    expect(draft.outputCapValid, isTrue);
    expect(draft.storedOutputCap, isNull);
    draft.loadOutputCap(2048);
    expect(draft.outputCapCtrl.text, '2048');
    expect(draft.storedOutputCap, 2048);
    expect(draft.storedContext, 16384);
  });
}
