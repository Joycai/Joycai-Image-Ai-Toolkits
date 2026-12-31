import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/llm/vendors/vendor_profile.dart';
import '../../ui/app_disclosure_chevron.dart';
import '../model_edit_controls.dart';
import '../wire_protocol_labels.dart';

/// The editor keeps the expansion and both selections across model kind changes.
class ModelTransportSection extends StatelessWidget {
  const ModelTransportSection({
    super.key,
    required this.l10n,
    required this.ignoredBy,
    required this.asyncPinned,
    required this.supportsStream,
    required this.supportsStandard,
    required this.expanded,
    required this.onToggle,
    required this.onStreamChanged,
    required this.onStandardChanged,
  });

  final AppLocalizations l10n;
  final WireProtocol? ignoredBy;
  final bool asyncPinned;
  final bool supportsStream;
  final bool supportsStandard;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<bool> onStreamChanged;
  final ValueChanged<bool> onStandardChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ignoredBy = this.ignoredBy;
    final streamState = ignoredBy != null
        ? l10n.transportStreamIgnoredShort
        : (supportsStream ? l10n.reasoningEffortOn : l10n.reasoningEffortOff);
    final standardState = supportsStandard ? l10n.reasoningEffortOn : l10n.reasoningEffortOff;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModelEditCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                expanded: expanded,
                label: l10n.transportCompatibility,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s10,
                        vertical: AppSpace.s10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.transportCompatibility,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.s6),
                          Flexible(
                            child: Text(
                              l10n.transportSummary(streamState, standardState),
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.mono.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.s6),
                          AppDisclosureChevron(
                            open: expanded,
                            size: AppSize.iconMd,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: AppMotion.durationOf(context, AppMotion.reveal),
                curve: AppMotion.enter,
                alignment: Alignment.topCenter,
                child: !expanded
                    ? const SizedBox(width: double.infinity)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s10,
                              vertical: AppSpace.s4,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // With a non-streaming route pinned the toggle
                                // is inert: the value is preserved, not
                                // rewritten — switch back to auto and it comes
                                // back untouched.
                                ModelEditToggleRow(
                                  title: l10n.supportsStreaming,
                                  tooltip: l10n.supportsStreamingDesc,
                                  value: supportsStream,
                                  dimmed: ignoredBy != null,
                                  onChanged: ignoredBy != null ? null : onStreamChanged,
                                ),
                                const Divider(height: 1),
                                ModelEditToggleRow(
                                  title: l10n.supportsStandardRequest,
                                  tooltip: l10n.supportsStandardRequestDesc,
                                  value: supportsStandard,
                                  onChanged: onStandardChanged,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: AppMotion.durationOf(context, AppMotion.reveal),
          curve: AppMotion.enter,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // `1d`: a statement of fact, not an error.
              if (ignoredBy != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s6),
                  child: ModelEditNotice(
                    tone: ModelEditTone.info,
                    text: l10n.protocolStreamIgnored(wireProtocolLabel(l10n, ignoredBy)),
                  ),
                ),
              if (asyncPinned)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s6),
                  child: ModelEditNotice(
                    tone: ModelEditTone.info,
                    text: l10n.protocolAsyncQueueNote,
                  ),
                ),
              const SizedBox(width: double.infinity),
            ],
          ),
        ),
      ],
    );
  }
}
