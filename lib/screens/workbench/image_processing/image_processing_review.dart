part of 'image_processing_workspace.dart';

class _ProcessingReview extends StatefulWidget {
  const _ProcessingReview({required this.state, required this.modelId});

  final ImageProcessingState state;
  final int modelId;

  @override
  State<_ProcessingReview> createState() => _ProcessingReviewState();
}

class _ProcessingReviewState extends State<_ProcessingReview> {
  int? _selection;
  String _correction = '';

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final current = {for (final result in state.draft.results) result.target.slot: result};
        final candidate = {for (final result in state.candidates) result.target.slot: result};
        final slots = switch (state.reviewSlot) {
          final index? => [index],
          null => <int>{...current.keys, ...candidate.keys}.toList(),
        };
        final slot = slots.contains(_selection) ? _selection : slots.firstOrNull;
        final before = current[slot];
        final after = candidate[slot];
        return AppDialog(
          title: l10n.ipReview,
          subtitle: state.reviewSlot == null || before == null
              ? null
              : _resultName(l10n, before.target),
          maxWidth: 770,
          maxHeight: 660,
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProcessingMessage(l10n.ipReviewScope),
              if (slots.length > 1) ...[
                const SizedBox(height: AppSpace.s10),
                AppDropdown<int>(
                  value: slot,
                  label: l10n.ipResult,
                  items: [
                    for (final i in slots)
                      AppDropdownItem(
                        value: i,
                        label: _resultName(l10n, (candidate[i] ?? current[i])!.target),
                      ),
                  ],
                  onChanged: (i) => setState(() => _selection = i),
                ),
              ],
              const SizedBox(height: AppSpace.s10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _ProcessingFrame(
                      key: ValueKey((slot, before)),
                      label: before == null
                          ? l10n.ipCurrent
                          : '${l10n.ipCurrent} · v${before.version}',
                      emptyLabel: '—',
                      source: state.source,
                      images: [if (before != null) before.png],
                      checkerboard: true,
                      zoomable: true,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s10),
                  Expanded(
                    child: _ProcessingFrame(
                      key: ValueKey((slot, after)),
                      label: after == null
                          ? l10n.ipCandidate
                          : '${l10n.ipCandidate} · v${after.version}',
                      emptyLabel: candidate.isEmpty ? l10n.ipNoCandidate : '—',
                      source: state.source,
                      images: [if (after != null) after.png],
                      checkerboard: true,
                      zoomable: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s10),
              _ProcessingField(
                value: _correction,
                label: l10n.ipCorrection,
                lines: 2,
                enabled: !state.busy,
                onChanged: (text) => _correction = text,
              ),
              if (state.busy) ...[
                const SizedBox(height: AppSpace.s10),
                _ProcessingProgress(state: state),
              ],
              if (state.error case final error?) ...[
                const SizedBox(height: AppSpace.s10),
                _ProcessingMessage(_errorLabel(l10n, error), error: true),
              ],
            ],
          ),
          actionsOverride: Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpace.s6,
            runSpacing: AppSpace.s6,
            children: [
              AppButton(
                label: l10n.close,
                variant: AppButtonVariant.secondary,
                onPressed: () {
                  state.dismissReview();
                  Navigator.of(context).pop();
                },
              ),
              if (state.busy)
                AppButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.secondary,
                  onPressed: state.cancelRun,
                )
              else ...[
                AppButton(
                  label: l10n.ipGenerateCandidate,
                  variant: candidate.isEmpty
                      ? AppButtonVariant.primary
                      : AppButtonVariant.secondary,
                  onPressed: () => unawaited(state.run(widget.modelId, correction: _correction)),
                ),
                if (candidate.isNotEmpty)
                  AppButton(
                    label: l10n.ipAdopt,
                    onPressed: () {
                      state.adopt();
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
