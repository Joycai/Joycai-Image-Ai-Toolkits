import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/llm_model.dart';
import '../../../models/workflow/workflow_graph.dart';
import '../../../models/workflow/workflow_port.dart';
import '../../../services/workflow/workflow_codec.dart';
import '../../../services/workflow/workflow_templates.dart';
import '../../../services/workflow/workflow_validator.dart';
import '../../../state/app_state.dart';
import '../../../state/workflow_state.dart';
import '../../../widgets/glass/app_glass_menu.dart';
import '../../../widgets/ui/app_button.dart';
import '../../../widgets/ui/app_dialog.dart';
import '../../../widgets/ui/app_snackbar.dart';

/// Builds localized template metadata for [id].
WorkflowTemplateLabels workflowTemplateLabelsFor(AppLocalizations l10n, WorkflowTemplateId id) {
  final name = switch (id) {
    WorkflowTemplateId.cosplayDualSynthesis => l10n.workflowTemplateCosplay,
    WorkflowTemplateId.cosplaySynthesisAndProcess => l10n.workflowTemplateCosplayProcess,
    WorkflowTemplateId.multiModelBenchmark => l10n.workflowTemplateBenchmark,
    WorkflowTemplateId.blank => l10n.workflowTemplateBlank,
  };
  final desc = switch (id) {
    WorkflowTemplateId.cosplayDualSynthesis => l10n.workflowTemplateCosplayDesc,
    WorkflowTemplateId.cosplaySynthesisAndProcess => l10n.workflowTemplateCosplayProcessDesc,
    WorkflowTemplateId.multiModelBenchmark => l10n.workflowTemplateBenchmarkDesc,
    WorkflowTemplateId.blank => l10n.workflowTemplateBlankDesc,
  };
  return WorkflowTemplateLabels(
    name: name,
    description: desc,
    imageInputCharacter: '${l10n.workflowNodeImageInput} 1 · ${l10n.workflowRoleCharacter}',
    imageInputCostume: '${l10n.workflowNodeImageInput} 2 · ${l10n.workflowRoleCostume}',
    textInputTask: l10n.workflowNodeTextInput,
    llmPromptTitle: l10n.workflowNodeLlmPrompt,
    imageGenATitle: '${l10n.workflowNodeImageGenerate} A',
    imageGenBTitle: '${l10n.workflowNodeImageGenerate} B',
    outputPreviewTitle: l10n.workflowNodeOutputPreview,
    defaultCosplayInstruction: l10n.workflowDefaultCosplayInstruction,
    defaultBenchmarkInstruction: l10n.workflowDefaultBenchmarkInstruction,
    imageMuxTitle: l10n.workflowNodeImageMux,
    imageProcessTitle: '${l10n.workflowNodeImageProcess} · ${l10n.workflowProcessOpCutout}',
  );
}

/// Filters image models whose current channel route supports cutout processing.
List<LLMModel> resolveWorkflowProcessModels(AppState appState) => [
  for (final model in appState.imageModels)
    if (appState.allChannels.any(
      (ch) =>
          ch.id == model.channelId &&
          WorkflowValidator.supportsImageProcessOperation(
            model: model,
            channel: ch,
            operation: WorkflowImageProcessOperation.cutout,
            generationProfile: appState.generationProfileFor(model.id),
          ),
    ))
      model,
];

/// Opens an [AppGlassMenu] aligned to the left edge of [anchor], 4px below it.
Future<void> showAppGlassMenuAlignedStart(
  BuildContext anchor, {
  required List<AppGlassMenuEntry> entries,
  double width = 260,
}) {
  final box = anchor.findRenderObject() as RenderBox?;
  final position = (box == null || !box.hasSize)
      ? Offset.zero
      : box.localToGlobal(Offset(0, box.size.height + AppSpace.s4));
  return showAppGlassMenu(
    anchor,
    position: position,
    entries: entries,
    width: width,
    anchor: Alignment.topLeft,
  );
}

/// Opens a rename dialog pre-populated with [initialName].
Future<String?> showWorkflowRenameDialog(BuildContext context, {required String initialName}) {
  return showDialog<String>(
    context: context,
    animationStyle: appDialogAnimation(context),
    builder: (ctx) => _WorkflowRenameDialog(initialName: initialName),
  );
}

class _WorkflowRenameDialog extends StatefulWidget {
  const _WorkflowRenameDialog({required this.initialName});

  final String initialName;

  @override
  State<_WorkflowRenameDialog> createState() => _WorkflowRenameDialogState();
}

class _WorkflowRenameDialogState extends State<_WorkflowRenameDialog> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.initialName)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initialName.length);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _ctrl.text.trim();
    if (trimmed.isNotEmpty) Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppDialog(
      title: l10n.workflowRenameTitle,
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: l10n.workflowRenameHint),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _ctrl,
          builder: (context, value, _) => AppButton(
            label: l10n.confirm,
            variant: AppButtonVariant.primary,
            onPressed: value.text.trim().isEmpty ? null : _submit,
          ),
        ),
      ],
    );
  }
}

/// Confirms deleting [workflowName] (Cancel takes autofocus per design rules).
Future<bool> confirmDeleteWorkflowDialog(
  BuildContext context, {
  required String workflowName,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    animationStyle: appDialogAnimation(context),
    builder: (ctx) => AppDialog(
      title: l10n.workflowDeleteConfirmTitle,
      content: Text(l10n.workflowDeleteConfirmNamed(workflowName)),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.text,
          autofocus: true,
          onPressed: () => Navigator.pop(ctx, false),
        ),
        AppButton(
          label: l10n.delete,
          variant: AppButtonVariant.destructive,
          onPressed: () => Navigator.pop(ctx, true),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Creates a new workflow from [id] and selects it.
Future<void> performCreateFromTemplate(
  BuildContext context,
  WorkflowState ws,
  WorkflowTemplateId id, {
  VoidCallback? onSwitched,
}) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  final appState = context.read<AppState>();
  try {
    await ws.createFromTemplate(
      id,
      labels: workflowTemplateLabelsFor(l10n, id),
      chatModels: appState.chatModels,
      imageModels: appState.imageModels,
      imageProcessModels: resolveWorkflowProcessModels(appState),
    );
    if (!context.mounted) return;
    onSwitched?.call();
  } catch (error) {
    if (!context.mounted) return;
    AppSnackBar.error(context, error.toString());
  }
}

/// Prompts for a new name and persists the rename for [doc].
Future<void> performRenameWorkflowDialog(
  BuildContext context,
  WorkflowState ws,
  WorkflowDocument doc,
) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  final nextName = await showWorkflowRenameDialog(context, initialName: doc.name);
  if (nextName == null || nextName == doc.name || !context.mounted) return;
  try {
    final ok = await ws.renameWorkflowById(doc.id, nextName, persist: true);
    if (!ok || !context.mounted) return;
    AppSnackBar.success(context, l10n.workflowRenamed);
  } catch (error) {
    if (!context.mounted) return;
    AppSnackBar.error(context, error.toString());
  }
}

/// Duplicates [doc], selects the copy, and shows a confirmation snackbar.
Future<void> performDuplicateWorkflow(
  BuildContext context,
  WorkflowState ws,
  WorkflowDocument doc, {
  VoidCallback? onSwitched,
}) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  try {
    final copy = await ws.duplicateWorkflow(doc.id, copyNameBuilder: l10n.workflowCopyName);
    if (copy == null || !context.mounted) return;
    AppSnackBar.success(context, l10n.workflowDuplicated);
    onSwitched?.call();
  } catch (error) {
    if (!context.mounted) return;
    AppSnackBar.error(context, error.toString());
  }
}

/// Confirms and deletes [doc]; resets to a clean blank workflow if it was the last one.
Future<void> performDeleteWorkflow(
  BuildContext context,
  WorkflowState ws,
  WorkflowDocument doc, {
  VoidCallback? onSwitched,
}) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  final wasActive = ws.activeWorkflow?.id == doc.id;
  final confirmed = await confirmDeleteWorkflowDialog(context, workflowName: doc.name);
  if (!confirmed || !context.mounted) return;
  try {
    final resetToBlank = await ws.deleteWorkflow(
      doc.id,
      blankLabels: workflowTemplateLabelsFor(l10n, WorkflowTemplateId.blank),
    );
    if (!context.mounted) return;
    if (resetToBlank) {
      AppSnackBar.info(context, l10n.workflowDeletedResetBlank);
    } else {
      AppSnackBar.success(context, l10n.workflowDeleted);
    }
    if (wasActive || resetToBlank) {
      onSwitched?.call();
    }
  } catch (error) {
    if (!context.mounted) return;
    AppSnackBar.error(context, error.toString());
  }
}

/// Copies a sanitized JSON export of [doc] to the clipboard.
Future<void> performExportWorkflowDoc(BuildContext context, WorkflowDocument doc) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  try {
    final json = WorkflowCodec.exportSanitizedJson(doc);
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    AppSnackBar.success(context, l10n.workflowExportedNotice);
  } catch (error) {
    if (!context.mounted) return;
    AppSnackBar.error(context, error.toString());
  }
}

List<AppGlassMenuEntry> _templateEntries(
  BuildContext hostContext,
  AppLocalizations l10n,
  WorkflowState workflowState, {
  VoidCallback? onWorkflowSwitched,
}) {
  const nonBlank = [
    WorkflowTemplateId.cosplayDualSynthesis,
    WorkflowTemplateId.cosplaySynthesisAndProcess,
    WorkflowTemplateId.multiModelBenchmark,
  ];
  return [
    for (final id in nonBlank)
      AppGlassMenuItem(
        icon: switch (id) {
          WorkflowTemplateId.cosplayDualSynthesis => Icons.auto_awesome_mosaic_outlined,
          WorkflowTemplateId.cosplaySynthesisAndProcess => Icons.layers_outlined,
          _ => Icons.compare_outlined,
        },
        label: workflowTemplateLabelsFor(l10n, id).name,
        onSelected: () => performCreateFromTemplate(
          hostContext,
          workflowState,
          id,
          onSwitched: onWorkflowSwitched,
        ),
      ),
  ];
}

/// Opens the `+ New Workflow` glass menu under [anchor].
Future<void> showWorkflowNewMenu(
  BuildContext anchor, {
  required WorkflowState workflowState,
  BuildContext? hostContext,
  VoidCallback? onImportJson,
  VoidCallback? onWorkflowSwitched,
  bool alignEnd = false,
}) {
  final targetCtx = hostContext ?? anchor;
  final l10n = AppLocalizations.of(targetCtx)!;
  final entries = <AppGlassMenuEntry>[
    AppGlassMenuItem(
      icon: Icons.note_add_outlined,
      label: l10n.workflowNewBlank,
      onSelected: () => performCreateFromTemplate(
        targetCtx,
        workflowState,
        WorkflowTemplateId.blank,
        onSwitched: onWorkflowSwitched,
      ),
    ),
    const AppGlassMenuDivider(),
    AppGlassMenuHeading(l10n.workflowNewFromTemplate),
    ..._templateEntries(targetCtx, l10n, workflowState, onWorkflowSwitched: onWorkflowSwitched),
    if (onImportJson != null) ...[
      const AppGlassMenuDivider(),
      AppGlassMenuItem(
        icon: Icons.download_outlined,
        label: l10n.workflowImportJson,
        onSelected: onImportJson,
      ),
    ],
  ];
  if (alignEnd) {
    return showAppGlassMenuBelow(anchor, entries: entries, width: 256);
  }
  return showAppGlassMenuAlignedStart(anchor, entries: entries, width: 256);
}

/// Opens the Workflow Switcher glass menu under [anchor].
Future<void> showWorkflowSwitcherMenu(
  BuildContext anchor, {
  required WorkflowState workflowState,
  required VoidCallback onImportJson,
  BuildContext? hostContext,
  VoidCallback? onWorkflowSwitched,
  bool phone = false,
}) {
  final targetCtx = hostContext ?? anchor;
  final l10n = AppLocalizations.of(targetCtx)!;
  final active = workflowState.activeWorkflow;
  final activeId = active?.id;
  final templates = _templateEntries(
    targetCtx,
    l10n,
    workflowState,
    onWorkflowSwitched: onWorkflowSwitched,
  );

  final entries = <AppGlassMenuEntry>[
    AppGlassMenuHeading(l10n.workflowSavedWorkflows),
    for (final doc in workflowState.workflows)
      AppGlassMenuItem(
        checked: doc.id == activeId,
        radio: true,
        label: doc.name,
        trailing: '${doc.nodes.length}',
        onSelected: () async {
          try {
            await workflowState.selectWorkflow(doc.id);
            if (!targetCtx.mounted) return;
            onWorkflowSwitched?.call();
          } catch (error) {
            if (!targetCtx.mounted) return;
            AppSnackBar.error(targetCtx, error.toString());
          }
        },
      ),
    const AppGlassMenuDivider(),
    AppGlassMenuItem(
      icon: Icons.note_add_outlined,
      label: l10n.workflowNewBlank,
      onSelected: () => performCreateFromTemplate(
        targetCtx,
        workflowState,
        WorkflowTemplateId.blank,
        onSwitched: onWorkflowSwitched,
      ),
    ),
    if (phone) ...[
      AppGlassMenuHeading(l10n.workflowNewFromTemplate),
      ...templates,
    ] else
      AppGlassMenuItem(
        icon: Icons.dashboard_customize_outlined,
        label: l10n.workflowNewFromTemplate,
        children: templates,
      ),
    if (active != null) ...[
      const AppGlassMenuDivider(),
      AppGlassMenuItem(
        icon: Icons.edit_outlined,
        label: l10n.workflowRename,
        onSelected: () => performRenameWorkflowDialog(targetCtx, workflowState, active),
      ),
      AppGlassMenuItem(
        icon: Icons.content_copy_outlined,
        label: l10n.workflowDuplicate,
        onSelected: () => performDuplicateWorkflow(
          targetCtx,
          workflowState,
          active,
          onSwitched: onWorkflowSwitched,
        ),
      ),
      AppGlassMenuItem(
        icon: Icons.upload_outlined,
        label: l10n.workflowExportJson,
        onSelected: () => performExportWorkflowDoc(targetCtx, active),
      ),
      AppGlassMenuItem(
        icon: Icons.download_outlined,
        label: l10n.workflowImportJson,
        onSelected: onImportJson,
      ),
      const AppGlassMenuDivider(),
      AppGlassMenuItem(
        icon: Icons.delete_outline,
        label: l10n.workflowDeleteCurrent,
        danger: true,
        onSelected: () =>
            performDeleteWorkflow(targetCtx, workflowState, active, onSwitched: onWorkflowSwitched),
      ),
    ],
  ];

  return showAppGlassMenuAlignedStart(anchor, entries: entries, width: phone ? 276 : 264);
}
