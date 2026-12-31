import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/design_tokens.dart';
import '../../../models/workflow/workflow_node.dart';
import '../../../state/workflow_state.dart';
import 'workflow_inspector_panel.dart';

/// The modal route owns its tab while the screen remembers it for wider layouts.
Future<void> showWorkflowMobileInspector(
  BuildContext context, {
  required int initialTab,
  required ValueChanged<int> onTabChanged,
  required void Function(BuildContext, WorkflowNode) onFocusNode,
  required ValueChanged<WorkflowState> onExportJson,
  required ValueChanged<WorkflowState> onImportJson,
}) {
  final scheme = Theme.of(context).colorScheme;
  var sheetTab = initialTab;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: scheme.scrim,
    elevation: 0,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.82,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        child: Material(
          color: scheme.surfaceContainerLow,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s10, bottom: AppSpace.s4),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              Expanded(
                child: StatefulBuilder(
                  builder: (sheetContext, setSheetState) => Consumer<WorkflowState>(
                    builder: (sheetContext, ws, _) => WorkflowInspectorPanel(
                      workflowState: ws,
                      overviewTab: sheetTab,
                      onOverviewTabChanged: (tab) {
                        setSheetState(() => sheetTab = tab);
                        onTabChanged(tab);
                      },
                      onFocusNode: (node) => onFocusNode(sheetContext, node),
                      onExportJson: () => onExportJson(ws),
                      onImportJson: () => onImportJson(ws),
                      onClose: () => Navigator.of(sheetContext).pop(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
