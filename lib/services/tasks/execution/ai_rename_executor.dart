import 'dart:async';

import '../../../models/task_item.dart';
import '../ai_rename_agent.dart';
import 'task_execution_context.dart';

extension AiRenameExecutor on TaskAttempt {
  /// AI batch rename via a standard LLM tool-use agent loop.
  ///
  /// Two modes:
  ///  * `parameters['proposals']` present — the user already confirmed these
  ///    renames in the preview dialog; apply them directly without another
  ///    LLM round-trip.
  ///  * Otherwise — run [AiRenameAgent] (list_files / rename_file tools) to
  ///    collect proposals, then apply them.
  Future<void> executeAiRename() async {
    task.addLog('Start AI Batch Rename for ${task.imagePaths.length} files.');

    List<RenameProposal> proposals;

    final preConfirmed = task.parameters['proposals'];
    if (preConfirmed is List && preConfirmed.isNotEmpty) {
      proposals = preConfirmed
          .whereType<Map>()
          .map(
            (m) => RenameProposal(
              path: m['path']?.toString() ?? '',
              oldName: m['old_name']?.toString() ?? '',
              newName: m['new_name']?.toString() ?? '',
              // Only ever true because a person answered a conflict in the
              // review dialog; absent means the safe reading.
              overwrite: m['overwrite'] == true || m['overwrite'] == 'true',
            ),
          )
          .where((prop) => prop.path.isNotEmpty && prop.newName.isNotEmpty)
          .toList();
      task.addLog('Applying ${proposals.length} user-confirmed rename(s).');
    } else {
      final filesData = (task.parameters['filesData'] as List<dynamic>? ?? [])
          .map((e) => Map<String, String>.from(e as Map))
          .toList();

      proposals = await AiRenameAgent.collectProposals(
        llm: context.llm,
        modelIdentifier: task.modelDbId ?? task.modelId,
        filesData: filesData,
        systemPrompt: task.parameters['system_prompt'],
        instructions: task.parameters['instructions'],
        contextId: task.id,
        onLog: (msg) {
          if (cancelled()) return;
          task.addLog(msg);
          context.emit(task.id, TaskEventType.textChunk, msg);
          context.notify();
        },
        isCancelled: cancelled,
      );
      task.addLog('Agent staged ${proposals.length} rename proposal(s).');
    }

    if (cancelled()) return;

    final renamed = await AiRenameAgent.applyProposals(
      proposals,
      onLog: task.addLog,
      database: context.database,
    );

    task.addLog('AI Rename complete. $renamed file(s) renamed.');
  }
}
