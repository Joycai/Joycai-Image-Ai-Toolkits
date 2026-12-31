import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../l10n/app_localizations.dart';

/// "12s elapsed" — how long the turn now running has been going.
///
/// Its own widget with its own ticker so that the second hand costs a rebuild
/// of one `Text` rather than of the whole transcript. The session notifies
/// only when a step lands, which on a long knowledge read is tens of seconds
/// apart — a clock rebuilt on those notifications alone would sit frozen for
/// exactly as long as the user most wants to see it move.
class OptimizerElapsedLabel extends StatefulWidget {
  final DateTime? since;

  /// Defaults to mono 11 in the secondary ink.
  final TextStyle? style;

  const OptimizerElapsedLabel({super.key, required this.since, this.style});

  @override
  State<OptimizerElapsedLabel> createState() => _ElapsedLabelState();
}

class _ElapsedLabelState extends State<OptimizerElapsedLabel> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final since = widget.since;
    // Nothing rather than "0s" when the start is unknown — a restored session
    // that was left running has a clock with no zero point, and inventing one
    // would report a turn as having just begun when it has been going for
    // however long the app was closed.
    if (since == null) return const SizedBox.shrink();

    final seconds = DateTime.now().difference(since).inSeconds;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Text(
      seconds < 60
          ? l10n.optElapsedSeconds(seconds)
          : l10n.optElapsedMinutes(seconds ~/ 60, seconds % 60),
      maxLines: 1,
      style:
          widget.style ??
          theme.textTheme.labelSmall?.mono.copyWith(
            fontWeight: FontWeight.w400,
            color: theme.colorScheme.onSurfaceVariant,
          ),
    );
  }
}
