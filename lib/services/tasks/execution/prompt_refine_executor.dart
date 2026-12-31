import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../models/llm_model.dart';
import '../../../models/prompt.dart';
import '../../../models/task_item.dart';
import '../../assistant/knowledge_base_service.dart';
import '../../assistant/prompt_optimizer_agent.dart';
import '../../llm/generation/generation_execution_context.dart';
import '../../llm/llm_service.dart';
import '../../llm/llm_types.dart';
import '../../llm/model_descriptor.dart';
import '../generation_task_data.dart';
import 'task_execution_context.dart';

extension PromptRefineExecutor on TaskAttempt {
  /// Prompt refinement.
  ///
  /// Two modes:
  ///  * `parameters['sessionId']` present — one turn of the interactive
  ///    [PromptOptimizerAgent]; the conversation lives in the in-memory
  ///    session, images are attached on demand via tool calls.
  ///  * Otherwise — legacy one-shot refinement (kept for tasks restored from
  ///    the database).
  Future<void> executePromptRefine() async {
    final sessionId = task.parameters['sessionId'] as String?;
    if (sessionId != null) {
      final session = PromptOptimizerAgent.sessions[sessionId];
      if (session == null) {
        throw Exception(
          'Optimizer session is no longer available '
          '(it does not survive an app restart). Start a new conversation.',
        );
      }

      task.addLog(
        'Start assistant agent turn (${task.imagePaths.length} reference images, mode: ${session.mode.name}).',
      );

      // Per-model agent settings, resolved in one lookup: force viewing every
      // reference image, and the context window that budgets the turn.
      bool forceViewAll = false;
      bool acceptsImageInput = true;
      int? contextWindow;
      if (task.modelDbId != null) {
        final models = await context.database.getModels();
        final model = models.cast<LLMModel?>().firstWhere(
          (m) => m?.id == task.modelDbId,
          orElse: () => null,
        );
        forceViewAll = model?.forceViewAllImages ?? false;
        contextWindow = model?.contextWindow;
        if (model != null) {
          // Layer-3 read: text-only models must not be offered image tools.
          acceptsImageInput = ModelDescriptor.of(model.modelId).acceptsImageInput;
        }
      }

      final contextRatio =
          double.tryParse(
            await context.database.getSetting(PromptOptimizerAgent.contextRatioSettingKey) ?? '',
          ) ??
          PromptOptimizerAgent.defaultContextRatio;

      // Knowledge sub-agent opt-in (Settings, default off). Read here and
      // passed down so the agent stays free of app-state coupling.
      var kbSubAgentEnabled =
          (await context.database.getSetting(PromptOptimizerAgent.kbSubAgentSettingKey) ??
              'false') ==
          'true';

      // Dedicated sub-agent model binding: absent = follow the session's
      // model. "Enabled" is not "available" (the playbook's double-loss
      // trap): a binding pointing at a deleted model disables delegation for
      // this turn — with a log naming the fix — rather than silently running
      // the sub-agent on a model the user deliberately routed away from.
      dynamic kbSubAgentModel;
      int? kbSubAgentWindow;
      // Whether the *effective* sub-agent model can see images decides the
      // draft kind's availability — following the session means inheriting
      // the session model's answer.
      var kbSubAgentAcceptsImages = acceptsImageInput;
      if (kbSubAgentEnabled) {
        final boundRaw = await context.database.getSetting(
          PromptOptimizerAgent.kbSubAgentModelSettingKey,
        );
        final boundId = int.tryParse(boundRaw ?? '');
        if (boundId != null) {
          final all = await context.database.getModels();
          final bound = all.cast<LLMModel?>().firstWhere(
            (m) => m?.id == boundId,
            orElse: () => null,
          );
          if (bound == null) {
            kbSubAgentEnabled = false;
            task.addLog(
              'Knowledge sub-agent model binding no longer exists — '
              'delegation disabled for this turn. Re-pick the model in '
              'Settings.',
            );
          } else {
            kbSubAgentModel = bound.id;
            kbSubAgentWindow = bound.contextWindow;
            kbSubAgentAcceptsImages = ModelDescriptor.of(bound.modelId).acceptsImageInput;
          }
        }
      }

      // Knowledge mode: resolve and validate the knowledge base, and pre-read
      // its entry file (the file map) for injection into the system prompt.
      String? knowledgeRoot;
      String? knowledgeEntry;
      if (session.usesKnowledgeBase) {
        final kb = KnowledgeBaseService(database: context.database);
        knowledgeRoot = await kb.getRoot();
        final status = await kb.validate(knowledgeRoot);
        if (status != KbStatus.ok) {
          throw Exception(
            'Knowledge base unavailable ($status). '
            'Configure its folder in Settings before using knowledge mode.',
          );
        }
        knowledgeEntry = kb.readEntry(knowledgeRoot!);
        task.addLog('Knowledge base: $knowledgeRoot');
      }

      await PromptOptimizerAgent.runTurn(
        session: session,
        modelIdentifier: task.modelDbId ?? task.modelId,
        systemPrompt: task.parameters['systemPrompt'],
        outputKind: PresetOutputKind.parse(task.parameters['outputKind']),
        forceViewAllImages: forceViewAll,
        acceptsImageInput: acceptsImageInput,
        supportsHostedImages: await LLMService(database: context.database)
            .supportsResponsesImageGeneration(task.modelDbId ?? task.modelId),
        knowledgeRoot: knowledgeRoot,
        knowledgeEntryContent: knowledgeEntry,
        referenceImages: task.imagePaths
            .map((path) => {'path': path, 'name': p.basename(path)})
            .toList(),
        contextId: task.id,
        contextWindow: contextWindow,
        contextRatio: contextRatio,
        kbSubAgentEnabled: kbSubAgentEnabled,
        kbSubAgentModelIdentifier: kbSubAgentModel,
        kbSubAgentContextWindow: kbSubAgentWindow,
        kbSubAgentAcceptsImages: kbSubAgentAcceptsImages,
        onLog: (msg) {
          if (cancelled()) return;
          task.addLog(msg);
          context.notify();
        },
        isCancelled: cancelled,
        database: context.database,
      );

      if (cancelled()) return;
      if (session.refinedPrompt != null) {
        task.parameters['refinedPrompt'] = session.refinedPrompt;
      }
      task.addLog('Optimizer agent turn finished.');
      return;
    }

    task.addLog('Start prompt refinement.');

    final messages = <LLMMessage>[];
    if (task.parameters['systemPrompt'] != null) {
      messages.add(LLMMessage(role: LLMRole.system, content: task.parameters['systemPrompt']));
    }

    final attachments = task.imagePaths
        .map((path) => LLMAttachment.fromFile(File(path), context.mimeTypeForPath(path)))
        .toList();

    messages.add(
      LLMMessage(
        role: LLMRole.user,
        content: task.parameters['roughPrompt'] ?? '',
        attachments: attachments,
      ),
    );

    String resultText = '';
    final actualUseStream = await context.shouldUseStream(task);
    final requestOptions = <String, dynamic>{
      ...task.generationOptions,
      ...GenerationExecutionContext(isCancelled: cancelled).legacyOptions,
    };

    if (actualUseStream) {
      final stream = context.llm.requestStream(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        contextId: task.id,
        options: requestOptions,
      );

      await for (final chunk in stream) {
        if (cancelled()) break;
        if (chunk.textPart != null) {
          resultText += chunk.textPart!;
          context.emit(task.id, TaskEventType.textChunk, chunk.textPart);
          context.notify();
        }
      }
    } else {
      final response = await context.llm.request(
        modelIdentifier: task.modelDbId ?? task.modelId,
        messages: messages,
        options: requestOptions,
        useStream: false,
        isCancelled: cancelled,
      );
      resultText = response.text;
      if (cancelled()) return;
      context.emit(task.id, TaskEventType.textChunk, resultText);
    }

    if (cancelled()) return;

    task.parameters['refinedPrompt'] = resultText;
    task.addLog('Refinement complete.');
  }
}
