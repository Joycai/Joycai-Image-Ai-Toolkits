part of '../model_edit_dialog.dart';

/// Token budget card combining Context Window and Max Output.
extension _ContextSection on _ModelEditDialogState {
  Widget _tokenBudgetSection(BuildContext context) {
    final l10n = widget.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _caption(l10n.tokenBudget),
        const SizedBox(height: AppSpace.s6),
        ModelEditCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModelContextFields(l10n: l10n, draft: _tokens, scope: _scope(), onChanged: _rebuild),
              if (_isChatGroup) ...[
                const SizedBox(height: AppSpace.s10),
                const Divider(height: 1),
                const SizedBox(height: AppSpace.s10),
                _outputCapContent(context),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
