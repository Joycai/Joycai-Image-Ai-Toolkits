import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/image_processing.dart';
import '../../../services/tasks/task_queue_service.dart' show DecompositionFailure;
import '../../../state/image_processing_state.dart';
import '../../../widgets/tasks/decomposition_retry_dialog.dart';
import '../../../widgets/ui/app_card.dart';
import '../../../widgets/ui/app_text_field.dart';

class ProcessingField extends StatefulWidget {
  const ProcessingField({
    super.key,
    required this.value,
    this.label,
    this.hint,
    this.lines = 1,
    required this.enabled,
    required this.onChanged,
  });

  final String value;
  final String? label;
  final String? hint;
  final int lines;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<ProcessingField> createState() => _ProcessingFieldState();
}

class _ProcessingFieldState extends State<ProcessingField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(ProcessingField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    label: widget.label,
    hint: widget.hint,
    maxLines: widget.lines,
    enabled: widget.enabled,
    inputFormatters: [LengthLimitingTextInputFormatter(1000)],
    onChanged: widget.onChanged,
  );
}

class ProcessingPanel extends StatelessWidget {
  const ProcessingPanel({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    outlined: true,
    padding: const EdgeInsets.all(AppSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        for (final child in children) ...[const SizedBox(height: AppSpace.s10), child],
      ],
    ),
  );
}

class ProcessingMessage extends StatelessWidget {
  const ProcessingMessage(this.text, {super.key, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: error,
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: error ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class ProcessingProgress extends StatelessWidget {
  const ProcessingProgress({super.key, required this.state});
  final ImageProcessingState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final active = state.queued ? const <ImageProcessingTarget>[] : state.activeTargets;
    final activeLabel = active.map((target) => processingResultName(l10n, target)).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: state.total > 0 ? state.completed / state.total : null),
        const SizedBox(height: AppSpace.s6),
        Semantics(
          liveRegion: true,
          child: ProcessingMessage(
            state.queued ? l10n.pendingTasks : l10n.ipRunProgress(state.completed, state.total),
          ),
        ),
        if (activeLabel.isNotEmpty) ProcessingMessage(activeLabel),
      ],
    );
  }
}

String characterPartRoleLabel(AppLocalizations l10n, String? role, {required String fallback}) =>
    switch (role) {
      'clean_source' => l10n.ipPartCleanSource,
      'back_hair' => l10n.ipPartBackHair,
      'twin_tail_l' => l10n.ipPartTwinTailL,
      'twin_tail_r' => l10n.ipPartTwinTailR,
      'body' => l10n.ipPartBody,
      'head_base' => l10n.ipPartHeadBase,
      'eye_l' => l10n.ipPartEyeL,
      'eye_r' => l10n.ipPartEyeR,
      'eye_closed' => l10n.ipPartEyeClosed,
      'eyebrows' => l10n.ipPartEyebrows,
      'mouth' => l10n.ipPartMouth,
      'mouth_open' => l10n.ipPartMouthOpen,
      'front_hair' => l10n.ipPartFrontHair,
      _ => fallback,
    };

String processingResultName(AppLocalizations l10n, ImageProcessingTarget target) =>
    target.isBackground
    ? l10n.ipBackground
    : characterPartRoleLabel(l10n, target.role, fallback: target.subject);

String processingErrorLabel(AppLocalizations l10n, Object error) => switch (error) {
  ImageProcessingFailure.invalidSource => l10n.ipBadSource,
  ImageProcessingFailure.invalidImage => l10n.ipBadOutput,
  ImageProcessingFailure.invalidAlpha => l10n.ipBadAlpha,
  ImageProcessingFailure.misaligned => l10n.ipBadAlignment,
  DecompositionFailure(code: 'invalidImage') => l10n.ipBadOutput,
  DecompositionFailure(code: 'invalidAlpha') => l10n.ipBadAlpha,
  DecompositionFailure(code: 'misaligned') => l10n.ipBadAlignment,
  DecompositionFailure(code: 'inputChanged' || 'inputUnavailable') => l10n.ipInputChanged,
  DecompositionFailure(code: 'outputMissing') => l10n.ipOutputMissing,
  DecompositionFailure(code: 'outcomeUnknown' || 'confirmationRequired') => l10n.ipResendCost,
  DecompositionFailure(code: 'baseChanged') => l10n.ipBaseChanged,
  DecompositionFailure(code: 'rateLimited') => l10n.ipRateLimited,
  DecompositionFailure(code: 'configurationChanged' || 'providerAuthentication') =>
    l10n.ipRouteChanged,
  DecompositionFailure(code: 'alreadyRunning') => l10n.ipAlreadyRunning,
  _ => l10n.ipFailed,
};

Future<void> retryProcessing(BuildContext context, ImageProcessingState state) async {
  final id = state.retryTaskId;
  await state.retry();
  if (!context.mounted || state.retryTaskId != id) return;
  if (state.error case DecompositionFailure(code: 'confirmationRequired')) {
    if (await confirmDecompositionResend(context) && state.retryTaskId == id) {
      await state.retry(confirmResend: true);
    }
  }
}
