import 'package:material_ui/material_ui.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../models/workflow/workflow_run.dart';
import '../../../services/workflow/workflow_process_policy.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dropdown.dart';
import '../../../widgets/ui/app_field_size.dart';
import '../../../widgets/ui/app_labelled_field.dart';

void syncWorkflowField(TextEditingController ctrl, String nextText) {
  if (ctrl.text == nextText) return;
  final sel = ctrl.selection;
  final offset = sel.isValid ? sel.baseOffset.clamp(0, nextText.length) : nextText.length;
  ctrl.value = TextEditingValue(
    text: nextText,
    selection: TextSelection.collapsed(offset: offset),
  );
}

/// Surface-on-column card matching `WorkbenchConfigPanel`'s right column cards.
class WorkflowInspectorCard extends StatelessWidget {
  const WorkflowInspectorCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: Padding(padding: const EdgeInsets.all(AppSpace.s10), child: child),
      ),
    );
  }
}

class WorkflowErrorBanner extends StatelessWidget {
  const WorkflowErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: AppSize.iconMd, color: scheme.error),
          const SizedBox(width: AppSpace.s6),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class WorkflowModelDropdownField extends StatelessWidget {
  const WorkflowModelDropdownField({
    super.key,
    required this.label,
    required this.models,
    required this.selectedDbId,
    required this.l10n,
    required this.onChanged,
    required this.onGoToModels,
    this.emptyHint,
  });

  final String label;
  final List<LLMModel> models;
  final int? selectedDbId;
  final AppLocalizations l10n;
  final ValueChanged<LLMModel> onChanged;
  final VoidCallback onGoToModels;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    if (models.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpace.s10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                emptyHint ?? l10n.workflowNoModelsHint,
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            AppButton(
              label: l10n.workflowGoToModels,
              variant: AppButtonVariant.text,
              size: AppButtonSize.compact,
              onPressed: onGoToModels,
            ),
          ],
        ),
      );
    }

    final validValue = models.any((m) => m.id == selectedDbId) ? selectedDbId : null;
    return AppLabelledField(
      size: AppFieldSize.regular,
      label: label,
      child: AppDropdown<int>(
        size: AppFieldSize.regular,
        value: validValue,
        hint: label,
        items: [
          for (final m in models)
            if (m.id != null)
              AppDropdownItem(
                value: m.id!,
                label: m.modelName.isNotEmpty ? m.modelName : m.modelId,
              ),
        ],
        onChanged: (id) {
          if (id == null) return;
          final match = models.cast<LLMModel?>().firstWhere((m) => m?.id == id, orElse: () => null);
          if (match != null) onChanged(match);
        },
      ),
    );
  }
}

enum InspectorField {
  title,
  text,
  systemPrompt,
  role,
  alias,
  reviewDraft,
  processSubject,
  processSubjects,
  processCorrection,
  customSep,
  inlinePromptA,
  inlinePromptB,
}

/// Controllers live with a keyed inspector, including while its list scrolls
/// off-screen. Only fields used by the current node are allocated.
class WorkflowInspectorFields {
  final _controllers = <InspectorField, TextEditingController>{};
  String? _lastDraft;
  (String?, int?, int?, WorkflowNodeStatus?)? _lastRun;

  TextEditingController operator [](InspectorField field) => _controllers[field]!;

  void sync(WorkflowNode node, WorkflowState state) {
    void bind(InspectorField field, String text) {
      final ctrl = _controllers.putIfAbsent(field, () => TextEditingController(text: text));
      syncWorkflowField(ctrl, text);
    }

    bind(InspectorField.title, node.title);
    switch (node.type) {
      case WorkflowNodeType.textInput:
        bind(InspectorField.text, node.text);
      case WorkflowNodeType.imageInput:
        bind(InspectorField.role, node.roleLabel);
      case WorkflowNodeType.promptMerge:
        bind(InspectorField.customSep, node.promptMergeCustomSeparator);
        bind(InspectorField.inlinePromptA, node.inlinePromptA);
        bind(InspectorField.inlinePromptB, node.inlinePromptB);
      case WorkflowNodeType.imageGenerate:
        bind(InspectorField.alias, node.alias);
      case WorkflowNodeType.imageProcess:
        bind(InspectorField.processSubject, node.processSubject);
        bind(InspectorField.processCorrection, node.processCorrection);
        final subjects = node.processSubjects.join('\n');
        final current = _controllers[InspectorField.processSubjects];
        if (current == null ||
            WorkflowProcessPolicy.parseProcessSubjects(const [], current.text).join('\n') !=
                subjects) {
          bind(InspectorField.processSubjects, subjects);
        }
      case WorkflowNodeType.llmPrompt:
        bind(InspectorField.systemPrompt, node.systemPrompt);
        final run = state.activeRun;
        final result = run?.stateOf(node.id);
        final key = (run?.runId, run?.activeBatchIndex, result?.attempt, result?.status);
        final paused =
            node.enabled &&
            !state.skippedNodeIds.contains(node.id) &&
            result?.status == WorkflowNodeStatus.pausedForReview;
        final draft = node.lockOverride && node.config.containsKey('manualPromptOverride')
            ? node.manualPromptOverride
            : paused
            ? state.pausedReviewDraftFor(node.id) ?? result?.pausedPromptDraft ?? ''
            : result?.artifact?.text ?? '';
        if (key != _lastRun || draft != _lastDraft) {
          _lastRun = key;
          _lastDraft = draft;
          bind(InspectorField.reviewDraft, draft);
        }
      case WorkflowNodeType.outputPreview || WorkflowNodeType.imageMux:
        break;
    }
  }

  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
  }
}

class WorkflowInspection {
  const WorkflowInspection(this.workflow, this.node, this.workflowState, this.fields);
  final WorkflowDocument workflow;
  final WorkflowNode node;
  final WorkflowState workflowState;
  final WorkflowInspectorFields fields;
}
