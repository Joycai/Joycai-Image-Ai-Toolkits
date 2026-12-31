part of 'image_processing_workspace.dart';

class _ProcessingReview extends StatefulWidget {
  const _ProcessingReview({required this.state, required this.modelId});

  final ImageProcessingState state;
  final int? modelId;

  @override
  State<_ProcessingReview> createState() => _ProcessingReviewState();
}

class _ProcessingReviewState extends State<_ProcessingReview> {
  int? _selection;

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
              : processingResultName(l10n, before.target),
          maxWidth: 770,
          maxHeight: 660,
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProcessingMessage(l10n.ipReviewScope),
              if (slots.length > 1) ...[
                const SizedBox(height: AppSpace.s10),
                AppDropdown<int>(
                  value: slot,
                  label: l10n.ipResult,
                  items: [
                    for (final i in slots)
                      AppDropdownItem(
                        value: i,
                        label: processingResultName(l10n, (candidate[i] ?? current[i])!.target),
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
              if (after?.quality case final q?) ...[
                const SizedBox(height: AppSpace.s10),
                if (q.hasWarnings)
                  _QualityBanner(messages: _qualityMessages(l10n, q))
                else if (before?.quality?.hasWarnings ?? false)
                  const _QualityBanner(messages: [], isSuccess: true),
              ] else if (before?.quality case final q? when q.hasWarnings) ...[
                const SizedBox(height: AppSpace.s10),
                _QualityBanner(messages: _qualityMessages(l10n, q)),
              ],
              const SizedBox(height: AppSpace.s10),
              ProcessingField(
                value: state.correction,
                label: l10n.ipCorrection,
                lines: 2,
                enabled:
                    !state.busy &&
                    widget.modelId != null &&
                    (!state.hasCandidate || state.canRetry),
                onChanged: state.setCorrection,
              ),
              if (state.busy) ...[
                const SizedBox(height: AppSpace.s10),
                ProcessingProgress(state: state),
              ],
              if (state.error case final error?) ...[
                const SizedBox(height: AppSpace.s10),
                ProcessingMessage(processingErrorLabel(l10n, error), error: true),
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
                onPressed: () => Navigator.of(context).pop(),
              ),
              if (state.busy)
                AppButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.secondary,
                  onPressed: state.cancelRun,
                )
              else ...[
                if (state.hasCandidate)
                  AppButton(
                    label: l10n.ipDiscardCandidate,
                    variant: AppButtonVariant.secondary,
                    onPressed: () async {
                      await state.discard();
                      if (context.mounted && !state.reviewing) Navigator.of(context).pop();
                    },
                  ),
                if (state.canRetry)
                  AppButton(
                    label: l10n.ipRetryRemaining,
                    onPressed: state.sourceAvailable || state.completed == state.total
                        ? () => retryProcessing(context, state)
                        : null,
                  ),
                if (widget.modelId case final model?)
                  if (!state.hasCandidate || state.canRetry)
                    AppButton(
                      label: state.canRetry ? l10n.ipRestart : l10n.ipGenerateCandidate,
                      variant: state.canRetry
                          ? AppButtonVariant.secondary
                          : AppButtonVariant.primary,
                      onPressed: () => state.run(model, restart: state.canRetry),
                    ),
                if (state.canAdopt)
                  AppButton(
                    label: l10n.ipAdopt,
                    onPressed: () async {
                      await state.adopt();
                      if (context.mounted && !state.reviewing) Navigator.of(context).pop();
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
