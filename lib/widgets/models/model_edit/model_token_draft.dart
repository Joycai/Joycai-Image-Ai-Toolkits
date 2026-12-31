import 'package:material_ui/material_ui.dart';

import '../../../services/catalogue/context_window_scale.dart';
import '../../../services/catalogue/output_cap_scale.dart';
import '../../../services/llm/context_budget.dart';

/// Editor-owned token fields. The context is shared by the model, while
/// switching routes replaces the output cap (including its validation state).
final class ModelTokenDraft {
  ModelTokenDraft({
    required int? contextWindow,
    required int? outputCap,
    required VoidCallback onNormalized,
  }) : contextMode = ContextBudget.modeOf(contextWindow),
       contextCtrl = TextEditingController(
         text: contextWindow != null && contextWindow > 0 ? '$contextWindow' : '',
       ) {
    loadOutputCap(outputCap);
    contextFocus.addListener(() {
      if (!contextFocus.hasFocus) _normalize(contextCtrl, contextTokens, onNormalized);
    });
    outputCapFocus.addListener(() {
      if (!outputCapFocus.hasFocus) _normalize(outputCapCtrl, outputCapTokens, onNormalized);
    });
  }

  final TextEditingController contextCtrl;
  final contextFocus = FocusNode();
  ContextWindowMode contextMode;
  bool contextTouched = false;

  final outputCapCtrl = TextEditingController();
  final outputCapFocus = FocusNode();
  late bool outputCapSpecified;
  bool outputCapTouched = false;

  void loadOutputCap(int? cap) {
    outputCapSpecified = cap != null && cap > 0;
    outputCapCtrl.text = outputCapSpecified ? '$cap' : '';
    outputCapTouched = false;
  }

  int? get contextTokens => ContextWindowScale.parse(contextCtrl.text);
  int? get outputCapTokens => OutputCapScale.parse(outputCapCtrl.text);
  bool get contextValid => contextMode != ContextWindowMode.specified || (contextTokens ?? 0) > 0;
  bool get outputCapValid => !outputCapSpecified || (outputCapTokens ?? 0) > 0;

  /// Unset, unlimited and specified are distinct even when no text is entered.
  int? get storedContext =>
      contextValid ? ContextBudget.store(contextMode, contextTokens ?? 0) : null;
  int? get storedOutputCap => outputCapValid && outputCapSpecified ? outputCapTokens : null;

  // On blur, expand shorthand (128k → 131072) without changing invalid input.
  static void _normalize(TextEditingController controller, int? tokens, VoidCallback onNormalized) {
    if (tokens == null || controller.text == '$tokens') return;
    controller.text = '$tokens';
    onNormalized();
  }

  void dispose() {
    contextCtrl.dispose();
    contextFocus.dispose();
    outputCapCtrl.dispose();
    outputCapFocus.dispose();
  }
}
