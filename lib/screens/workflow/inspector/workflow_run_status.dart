import '../../../l10n/app_localizations.dart';
import '../../../models/workflow/workflow_run.dart';

/// Localized label for a [WorkflowRunStatus] value.
String workflowRunStatusLabel(AppLocalizations l10n, WorkflowRunStatus status) => switch (status) {
  WorkflowRunStatus.pending => l10n.workflowStatusQueued,
  WorkflowRunStatus.running => l10n.workflowStatusRunning,
  WorkflowRunStatus.pausedForReview => l10n.workflowStatusPausedForReview,
  WorkflowRunStatus.completed => l10n.workflowStatusCompleted,
  WorkflowRunStatus.partialFailed => l10n.workflowRunStatusPartialFailed,
  WorkflowRunStatus.failed => l10n.workflowStatusFailed,
  WorkflowRunStatus.cancelled => l10n.workflowStatusCancelled,
};
