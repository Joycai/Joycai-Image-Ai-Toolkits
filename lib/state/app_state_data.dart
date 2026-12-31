part of 'app_state.dart';

/// Database-backed CRUD for prompts, tags, models, channels and pricing groups.
///
/// Split out of [AppState] as a `part of` extension so the core state file keeps
/// to app lifecycle and in-memory state. Notifications route through [AppState.notify]
/// because `notifyListeners` is protected to the class.
extension AppStateData on AppState {
  // Prompt Tags Methods
  Future<List<PromptTag>> getPromptTags() => _db.getPromptTags();
  Future<int> addPromptTag(PromptTag tag) async {
    final id = await _db.addPromptTag(tag);
    notify();
    return id;
  }

  Future<void> updatePromptTag(int id, PromptTag tag) async {
    await _db.updatePromptTag(id, tag);
    notify();
  }

  Future<void> deletePromptTag(int id) async {
    await _db.deletePromptTag(id);
    notify();
  }

  Future<void> updateTagOrder(List<int> ids) => _db.updateTagOrder(ids);

  // Prompts Methods
  Future<List<Prompt>> getPrompts() => _db.getPrompts();
  Future<int> addPrompt(Prompt prompt, {List<int>? tagIds}) async {
    final id = await _db.addPrompt(prompt, tagIds: tagIds);
    notify();
    return id;
  }

  Future<void> updatePrompt(int id, Prompt prompt, {List<int>? tagIds}) async {
    await _db.updatePrompt(id, prompt, tagIds: tagIds);
    notify();
  }

  Future<void> deletePrompt(int id) async {
    await _db.deletePrompt(id);
    notify();
  }

  Future<void> updatePromptOrder(List<int> ids) => _db.updatePromptOrder(ids);

  Future<void> deletePrompts(List<int> ids) async {
    await _db.deletePrompts(ids);
    notify();
  }

  Future<void> updatePromptsTags(List<int> promptIds, List<int> tagIds) async {
    await _db.updatePromptsTags(promptIds, tagIds);
    notify();
  }

  // Prompt History Methods
  Future<void> loadPromptHistory() async {
    imagePromptHistory = await _db.getPromptHistory(PromptHistoryType.image);
    videoPromptHistory = await _db.getPromptHistory(PromptHistoryType.video);
    notify();
  }

  /// Record a submitted prompt and refresh the in-memory lists so the pickers
  /// in both config panels pick it up without a reload.
  Future<void> recordPromptHistory(PromptHistoryType type, String content) async {
    await _db.addPromptHistory(type, content);
    await loadPromptHistory();
  }

  Future<void> clearPromptHistory(PromptHistoryType type) async {
    await _db.clearPromptHistory(type);
    await loadPromptHistory();
  }

  // System Prompts Methods
  Future<List<SystemPrompt>> getSystemPrompts({String? type}) => _db.getSystemPrompts(type: type);
  Future<int> addSystemPrompt(SystemPrompt prompt, {List<int>? tagIds}) async {
    final id = await _db.addSystemPrompt(prompt, tagIds: tagIds);
    notify();
    return id;
  }

  Future<void> updateSystemPrompt(int id, SystemPrompt prompt, {List<int>? tagIds}) async {
    await _db.updateSystemPrompt(id, prompt, tagIds: tagIds);
    notify();
  }

  Future<void> deleteSystemPrompt(int id) async {
    await _db.deleteSystemPrompt(id);
    notify();
  }

  Future<void> deleteSystemPrompts(List<int> ids) async {
    await _db.deleteSystemPrompts(ids);
    notify();
  }

  Future<void> updateSystemPromptsTags(List<int> promptIds, List<int> tagIds) async {
    await _db.updateSystemPromptsTags(promptIds, tagIds);
    notify();
  }

  Future<void> updateSystemPromptOrder(List<int> ids) => _db.updateSystemPromptOrder(ids);

  Future<void> importPromptData(Map<String, dynamic> data, {bool replace = false}) async {
    await _db.importPromptData(data, replace: replace);
    notify();
  }

  // Backup & Restore

  /// The whole database as a backup file's contents, secrets redacted.
  Future<Map<String, dynamic>> exportBackup({
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
  }) => _db.getAllDataRaw(
    includePrompts: includePrompts,
    includeUsage: includeUsage,
    includeDirectories: includeDirectories,
  );

  /// Restores [data] and reloads every state that caches something a backup
  /// carries: the settings and model data here, the output and source
  /// directories in the gallery, the browser's view prefs. The one path the
  /// settings page and the setup wizard both take, so the two cannot disagree
  /// about what needs reloading — the wizard's own copy once left the gallery
  /// on the pre-import directories until a restart.
  Future<void> restoreBackup(
    Map<String, dynamic> data, {
    bool includePrompts = true,
    bool includeUsage = true,
    bool includeDirectories = true,
  }) async {
    await _db.restoreBackup(
      data,
      includePrompts: includePrompts,
      includeUsage: includeUsage,
      includeDirectories: includeDirectories,
    );
    await _reloadAfterBulkWrite();
  }

  /// Empties the tables [DatabaseService.clearAllData] covers — settings,
  /// channels, models, fee groups, usage, source directories, prompts and
  /// tags. Everything else (tasks, cookies, layer rows, assistant sessions,
  /// prompt history) stays. Then reloads the same states a restore does.
  Future<void> resetAllSettings() async {
    await _db.resetAllSettings();
    await _reloadAfterBulkWrite();
  }

  /// Where the database file lives, for the settings page to show.
  Future<String> databasePath() => _db.getDatabasePath();

  /// After a write that replaced whole tables. [loadSettings] notifies at its
  /// end and refreshes the model cache; the two sub-states notify themselves.
  Future<void> _reloadAfterBulkWrite() async {
    await loadSettings();
    await galleryState.reloadSettings();
    await fileBrowserState.reloadSettings();
  }

  // Model, Channel & Pricing Group Management
  Future<void> refreshDataCache() async {
    _cacheData(
      models: await _db.getModels(),
      channels: await _db.getChannels(),
      pricingGroups: await _db.getPricingGroups(),
    );
    notify();
  }

  Future<int> addChannel(LLMChannel channel) async {
    final id = await _db.addChannel(channel);
    await refreshDataCache();
    return id;
  }

  Future<void> updateChannel(int id, LLMChannel channel) async {
    await _db.updateChannel(id, channel);
    await refreshDataCache();
  }

  Future<void> deleteChannel(int id) async {
    await _db.deleteChannel(id);
    await refreshDataCache();
  }

  /// Merges channels as [plan] says, once the user has confirmed its
  /// preview. The stored selections are rewritten by the executor; the ones
  /// held in memory here follow the same map, so the workbench does not
  /// fall back to "no model" for a model that merely changed id.
  Future<void> mergeChannels(MergePlan plan, {ChannelMergeExecutor? executor}) async {
    await (executor ?? ChannelMergeExecutor(DatabaseMergeStore(database: _db))).run(plan);
    String? remap(String? stored) {
      final to = plan.idMap[int.tryParse(stored ?? '')];
      return to == null ? stored : '$to';
    }

    lastSelectedModelId = remap(lastSelectedModelId);
    lastVideoModelId = remap(lastVideoModelId);
    var remappedOutputs = false;
    final nextOutputs = <ImageOutputConfig>[
      for (final config in _imageOutputConfigs)
        if (config.modelDbId != null && plan.idMap[config.modelDbId!] != null)
          (() {
            remappedOutputs = true;
            return config.copyWith(modelDbId: plan.idMap[config.modelDbId!]);
          })()
        else
          config,
    ];
    if (remappedOutputs) {
      _imageOutputConfigs = List.unmodifiable(nextOutputs);
      await _db.saveSetting(
        _imageOutputsSettingKey,
        jsonEncode([for (final c in _imageOutputConfigs) c.toJson()]),
      );
    }
    final optimizer = plan.idMap[workbenchUIState.optSelectedModelDbId];
    if (optimizer != null) workbenchUIState.setOptimizerModel(optimizer);
    final downloader = plan.idMap[downloaderState.selectedModelDbId];
    if (downloader != null) downloaderState.setState(selectedModelDbId: downloader);
    final workflows = await _db.getWorkflows();
    var workflowsChanged = false;
    for (final wf in workflows) {
      var changed = false;
      final nextNodes = [
        for (final node in wf.nodes)
          if (node.modelDbId != null && plan.idMap[node.modelDbId!] != null)
            (() {
              changed = true;
              return node.withConfigPatch({'modelDbId': plan.idMap[node.modelDbId!]});
            })()
          else
            node,
      ];
      if (changed) {
        workflowsChanged = true;
        await _db.updateWorkflow(wf.copyWith(nodes: nextNodes, updatedAt: DateTime.now()));
      }
    }
    await refreshDataCache();
    if (workflowsChanged) {
      await workflowState.load(
        models: allModels,
        channels: allChannels,
        generationProfiles: _generationProfiles,
      );
    }
  }

  /// Moves one channel within the rail. [newIndex] is the destination *after*
  /// the row is lifted out — the convention of `onReorderItem`, which does
  /// that adjustment for the caller (the older `onReorder` did not, and every
  /// call site had to remember to subtract one when moving down).
  ///
  /// Optimistic: the in-memory list is reordered and published first, because
  /// the row is already under the user's finger and waiting for a database
  /// round-trip would drop it back to its old slot for a frame. A failed
  /// write reloads from storage, undoing the optimistic move, and returns
  /// false so the caller can say so.
  ///
  /// Returns true when the arrangement is stored — including the no-op case
  /// where the row was dropped back where it started, which writes nothing.
  Future<bool> reorderChannels(int oldIndex, int newIndex) async {
    final reordered = [...allChannels];
    if (oldIndex == newIndex ||
        oldIndex < 0 ||
        oldIndex >= reordered.length ||
        newIndex < 0 ||
        newIndex >= reordered.length) {
      return true;
    }

    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    _cacheData(models: allModels, channels: reordered, pricingGroups: allPricingGroups);
    notify();

    try {
      await _db.updateChannelOrder([
        for (final c in reordered)
          if (c.id != null) c.id!,
      ]);
      return true;
    } catch (_) {
      await refreshDataCache();
      return false;
    }
  }

  Future<int> addModel(LLMModel model) async {
    final id = await _db.addModel(model);
    await refreshDataCache();
    return id;
  }

  Future<void> updateModel(int id, LLMModel model) async {
    await _db.updateModel(id, model);
    await refreshDataCache();
  }

  Future<void> deleteModel(int id) async {
    await _db.deleteModel(id);
    await refreshDataCache();
  }

  Future<void> updateModelOrder(List<int> ids) async {
    await _db.updateModelOrder(ids);
    await refreshDataCache();
  }

  // Pricing Group Management
  Future<int> addPricingGroup(PricingGroup group) async {
    final id = await _db.addPricingGroup(group);
    await refreshDataCache();
    return id;
  }

  Future<void> updatePricingGroup(int id, PricingGroup group) async {
    await _db.updatePricingGroup(id, group);
    await refreshDataCache();
  }

  Future<void> deletePricingGroup(int id) async {
    await _db.deletePricingGroup(id);
    await refreshDataCache();
  }

  /// Moves the group at [oldIndex] to [newIndex] (`D2 · 1g`), the same
  /// contract as [reorderChannels]: optimistic, index already adjusted for
  /// the lifted row, a failed write reloading from storage.
  Future<bool> reorderPricingGroups(int oldIndex, int newIndex) async {
    final reordered = [...allPricingGroups];
    if (oldIndex == newIndex ||
        oldIndex < 0 ||
        oldIndex >= reordered.length ||
        newIndex < 0 ||
        newIndex >= reordered.length) {
      return true;
    }

    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    _cacheData(models: allModels, channels: allChannels, pricingGroups: reordered);
    notify();

    try {
      await _db.updatePricingGroupOrder([
        for (final g in reordered)
          if (g.id != null) g.id!,
      ]);
      return true;
    } catch (_) {
      await refreshDataCache();
      return false;
    }
  }
}
