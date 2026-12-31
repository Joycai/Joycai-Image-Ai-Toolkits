import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/custom_accent.dart';
import '../core/safety_settings.dart';
import '../core/theme_accent.dart';
import '../core/thumbnail_fit.dart';
import '../core/workbench_tab.dart';
import '../l10n/app_localizations.dart';
import '../models/app_image.dart';
import '../models/image_output_config.dart';
import '../models/image_processing.dart';
import '../models/llm_channel.dart';
import '../models/llm_model.dart';
import '../models/pricing_group.dart';
import '../models/prompt.dart';
import '../models/prompt_history_entry.dart';
import '../models/spec_rate.dart';
import '../models/tag.dart';
import '../services/assistant/prompt_provenance.dart';
import '../services/catalogue/channel_merge.dart';
import '../services/catalogue/channel_merge_executor.dart';
import '../services/db/database_service.dart';
import '../services/files/persistent_media_service.dart';
import '../services/llm/generation/generation_preferences.dart';
import '../services/llm/generation/generation_profile_store.dart';
import '../services/llm/generation/generation_schema.dart';
import '../services/llm/gpt_image_timeout.dart';
import '../services/llm/llm_debug_logger.dart';
import '../services/llm/llm_dispatcher.dart';
import '../services/llm/llm_service.dart';
import '../services/llm/llm_types.dart';
import '../services/llm/model_capabilities.dart';
import '../services/llm/model_descriptor.dart';
import '../services/llm/model_family.dart';
import '../services/llm/model_routes.dart';
import '../services/llm/param_spec.dart';
import '../services/llm/protocols/dashscope_upload.dart';
import '../services/media/video_source_probe.dart';
import '../services/system/font_service.dart';
import '../services/system/notification_service.dart';
import '../services/system/ui_prefs.dart';
import '../services/tasks/task_queue_service.dart';
import 'downloader_state.dart';
import 'file_browser_state.dart';
import 'file_staging_state.dart';
import 'gallery_state.dart';
import 'image_processing_state.dart';
import 'log_state.dart';
import 'mcp_server_state.dart';
import 'model_list_state.dart';
import 'task_list_state.dart';
import 'workbench_ui_state.dart';
import 'workflow_state.dart';

part 'app_state_data.dart';
part 'app_state_workbench.dart';

class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal(DatabaseService());
  factory AppState() => _instance;
  @visibleForTesting
  factory AppState.forTesting(DatabaseService database, TaskQueueService queue) =>
      AppState._internal(database, queue: queue);

  /// The one place the database enters the state layer.
  ///
  /// Every sub-state and the task queue are handed *this* service rather than
  /// reaching for `DatabaseService()` themselves, so the app root decides what
  /// they read and a swap is one argument rather than ten. [AppState] itself
  /// stays a singleton on purpose (it is the root, and the whole app watches
  /// it); what a test needs to replace is the database under it, which every
  /// sub-state now takes on its own constructor.
  final DatabaseService _db;

  final TaskQueueService taskQueue;
  late final McpServerState mcpServer;
  final GalleryState galleryState;
  final DownloaderState downloaderState;
  final FileBrowserState fileBrowserState;

  /// The file browser's staging area. Separate from [fileBrowserState]
  /// because it deliberately outlives everything that state prunes: the
  /// selection is dropped on every refresh, filter and sort, and a list that
  /// survives those is the entire feature.
  final FileStagingState fileStagingState;
  final WorkbenchUIState workbenchUIState;
  late final ImageProcessingState imageProcessingState;
  late final WorkflowState workflowState;
  late final LLMLogListener _llmLogListener;
  final TaskListState taskListState;
  final ModelListState modelListState;

  /// Panel widths the screens persist. Built over the same [_db] as every
  /// sub-state, so a screen asks this instead of reaching for the singleton
  /// database from `initState` (see [UiPrefs]).
  final UiPrefs uiPrefs;

  /// Execution log. Pointedly absent from the listener wiring below: log lines
  /// arrive one per streamed chunk, and forwarding them here would rebuild
  /// every screen in the app for each one. See [LogState].
  final LogState logState = LogState();

  // Note what is *not* here: the sub-states above used to each do
  // `addListener(notifyListeners)`, so a change anywhere — a directory rescan,
  // a queue progress tick, a hover in the comparator — was re-broadcast to
  // every widget listening to AppState, which is most of them. That made the
  // whole app rebuild for events that concerned one panel. Each sub-state is
  // now its own provider and is watched directly by the widgets that draw it;
  // AppState notifies only for the settings and model data it owns itself.
  //
  // The rule this leaves behind: never read a sub-state's data through an
  // AppState listener. The proxy getters below (`galleryImages`,
  // `selectedImages`, `outputDirectory`, …) are for one-shot reads and actions
  // with `listen: false`; anything that has to rebuild when the value changes
  // must watch the owning notifier.
  AppState._internal(DatabaseService database, {TaskQueueService? queue})
    : _db = database,
      taskQueue = queue ?? TaskQueueService(database: database),
      galleryState = GalleryState(database: database),
      downloaderState = DownloaderState(database: database),
      fileBrowserState = FileBrowserState(database: database),
      fileStagingState = FileStagingState(database: database),
      workbenchUIState = WorkbenchUIState(database: database),
      taskListState = TaskListState(database: database),
      modelListState = ModelListState(database: database),
      uiPrefs = UiPrefs(database: database) {
    imageProcessingState = ImageProcessingState(taskQueue, database: database);
    workflowState = WorkflowState(taskQueue, database: database);
    mcpServer = McpServerState(queue: taskQueue, database: database);
    // Wire up logs
    galleryState.onLog = addLog;

    taskQueue.onTaskCompleted = (file) {
      galleryState.refreshImages();
    };

    taskQueue.onTaskFinished = (task) {
      if (task.type == TaskType.aiRename && task.status == TaskStatus.completed) {
        fileBrowserState.refresh();
      }

      if (!notificationsEnabled) return;

      final l10n = lookupAppLocalizations(locale ?? const Locale('en'));

      if (task.status == TaskStatus.completed) {
        logState.clearErrorFlag(); // A success clears the stale error indicator
        NotificationService().showNotification(
          title: l10n.taskCompletedNotification,
          body: l10n.taskCompletedBody(task.id.substring(0, 8)),
        );
      } else if (task.status == TaskStatus.failed) {
        NotificationService().showNotification(
          title: l10n.taskFailedNotification,
          body: l10n.taskFailedBody(task.id.substring(0, 8)),
        );
      }
    };

    taskQueue.onLogAdded = addLog;
    taskQueue.taskLocale = () => locale;

    // Added, not assigned: the service keeps a listener list so another
    // subscriber cannot silently replace the console sink.
    _llmLogListener = LLMService().addLogListener((msg, {level = 'INFO', contextId}) {
      addLog(msg, level: level, taskId: contextId);
    });

    // The staging destination follows the folder being browsed. Not a
    // rebroadcast (see the note above): one identity check per browser
    // notification, and staging notifies only when the destination moves.
    // [FileBrowserState] replaces `activeDirectories` on every change, so a
    // new list is the whole signal.
    var lastActive = fileBrowserState.activeDirectories;
    fileBrowserState.addListener(() {
      final active = fileBrowserState.activeDirectories;
      if (identical(active, lastActive)) return;
      fileStagingState.followActiveDirectories(lastActive, active);
      lastActive = active;
    });
  }

  bool settingsLoaded = false;
  bool setupCompleted = true;
  int concurrencyLimit = 2;
  int retryCount = 0;
  int gptImageTimeoutMinutes = GptImageTimeout.defaultMinutes;
  bool saveGenerationText = false;
  // Per-category Gemini safety thresholds (category → threshold), applied to
  // every image/video generation request. See [SafetySettings].
  Map<String, String> safetyThresholds = SafetySettings.defaults();
  bool notificationsEnabled = true;
  bool isConsoleExpanded = false;
  bool isSidebarExpanded = true;

  /// Whether the workbench's right-hand parameter column is showing inline.
  ///
  /// Separate from [isSidebarExpanded]: the two columns hold different things
  /// and `⇧⌘\` is a different key from `⌘\`. Only consulted on the tabs that
  /// have such a panel — the mask and crop tools have none, and a preference
  /// cannot conjure one.
  bool isConfigPanelExpanded = true;

  /// `A1 16a` draws the workbench's folder column at 236, and the number
  /// matters beyond the column: it was 400, which left the centre too narrow
  /// for the gallery toolbar to lay its controls out inline, so the toolbar's
  /// measured-drop pass folded them into a kebab at an ordinary window size.
  /// Only new installs see this — an existing width is restored from settings.
  double sidebarWidth = 220.0;
  double consoleHeight = 200.0;

  /// Kept in step with [LLMDebugLogger.enabled], which is what the protocols
  /// actually read — they must not import `lib/state/`. Write it through
  /// [setEnableApiDebug] (or [_syncApiDebug]) so the two never drift.
  bool enableApiDebug = false;
  // Skips the costliest cosmetic draws (backdrop blurs). Off by default so the
  // designed look stays; users on weak/integrated GPUs can trade it for frame
  // rate — measured at ~19ms/frame on an iGPU at 4K.
  bool reduceVisualEffects = false;

  /// How thumbnails fill their tile, in every grid that draws one — the
  /// gallery, the file browser and the assistant's reference panel. See
  /// [ThumbnailFit] for why the three share one setting instead of each
  /// keeping its own.
  ThumbnailFit thumbnailFit = ThumbnailFit.fit;

  // Navigation State
  int activeScreenIndex = 0;
  int workbenchTabIndex = WorkbenchTab.image;

  /// The kind of system template ([SystemPrompt.types]) the prompt library
  /// should open on, set by the navigation that sends the user there.
  ///
  /// One-shot, and deliberately not a notification: screens are mounted fresh
  /// on every navigation, so the library reads this once as it starts and
  /// clears it. Every navigation overwrites it, so a request nobody took
  /// cannot wait for the user's own next visit.
  String? _pendingSystemTemplateType;

  // Theme configuration
  ThemeMode themeMode = ThemeMode.system;
  // The design spec's own accent, as a light/dark pair. Only a default: the
  // accent is the user's to change in settings, and every accent in the app
  // is derived from whatever is here rather than from this literal.
  //
  // Persisted by preset *key* (`theme_accent`), not by colour, so a preset's
  // tuned dark half can move in a later version and follow the user. The
  // pre-pair setting (`theme_seed_color`, one ARGB int) was rewritten to a
  // key by the v40 database migration.
  ThemeAccent themeAccent = AppConstants.presetThemes[AppConstants.defaultThemeAccentKey]!;
  // The seed of a custom theme colour, or null while a preset is in use. A
  // custom colour is stored as `custom:#RRGGBB` under the same `theme_accent`
  // key and re-derived on load (see `CustomAccent`).
  Color? customThemeSeed;
  // Font family key. No font is bundled, so the default is the sentinel
  // [AppConstants.systemFontKey] ("use the platform font"); every other key is
  // an on-demand family from FontService.
  String fontFamily = AppConstants.systemFontKey;

  /// The value to feed into [ThemeData.fontFamily]. For the "system" choice
  /// this resolves to the platform's installed UI font (e.g. Microsoft YaHei),
  /// since a null family would fall back to the engine default rather than the
  /// real OS font. Otherwise it's the selected family name.
  String? get themeFontFamily =>
      fontFamily == AppConstants.systemFontKey ? FontService.systemFontFamily : fontFamily;

  // Language configuration
  Locale? locale;

  // Workbench configurations
  String? lastSelectedModelId;
  List<ImageOutputConfig> _imageOutputConfigs = const [];
  List<ImageOutputConfig> get imageOutputConfigs => _imageOutputConfigs;
  bool _hasPersistedImageOutputs = false;
  int _outputConfigSeq = 0;
  // Per-family image generation parameters, namespaced as "<family>.<paramKey>"
  // so that switching between e.g. nanoBanana and an OpenAI image model does
  // not clobber each other's remembered choices. Resolved through the model
  // capability specs (see [getImageParam] / [effectiveImageParams]).
  Map<String, String> _imageParamStore = {};
  // Bumped whenever an image param changes, so selectors can rebuild the
  // parameter controls without exposing the internal store.
  int imageParamsRevision = 0;
  // Per-family video-generation parameter store (parallel to imageParamStore).
  // Holds e.g. Sora's `seconds` / `videoQuality` under
  // `openaiVideo.seconds` / `openaiVideo.videoQuality`. Veo currently has no
  // capability-driven extras so it doesn't write here.
  Map<String, String> _videoParamStore = {};
  int videoParamsRevision = 0;
  String? lastVideoModelId;
  String lastPrompt = '';
  String lastVideoPrompt = '';

  /// The prompt most recently applied from the assistant, for
  /// generation-task provenance. In-memory by design (see the class doc);
  /// [AppStateWorkbench.submitTask] consults it, nothing rebuilds off it.
  AppliedAssistantPrompt? appliedAssistantPrompt;
  // Recently submitted prompts, newest first, capped per medium. Rewritten as
  // fresh lists by [loadPromptHistory] so selectors see the change.
  List<PromptHistoryEntry> imagePromptHistory = [];
  List<PromptHistoryEntry> videoPromptHistory = [];
  bool useStream = true;
  bool useImageBatch = false;
  void setUseImageBatch(bool value) {
    useImageBatch = value;
    notifyListeners();
  }

  bool supportsImageBatch(LLMModel? model) {
    if (model == null) return false;
    final channel = allChannels.where((c) => c.id == model.channelId).firstOrNull;
    if (channel == null) return false;
    final routed = RoutedChannel.forModel(channel, model);
    return !routed.missing &&
        LLMDispatcher.supportsImageBatch(
          channelType: routed.channelType,
          modelId: model.modelId,
          endpoint: routed.endpoint,
          tag: model.tag,
          wireProtocol: routed.wireProtocol,
        );
  }

  // Opt-in: recompress oversized (>3MB) reference/source images to JPEG
  // before sending, trading fidelity for smaller requests. Off by default so
  // existing behavior (original bytes reach the API) doesn't change silently.
  bool compressReferenceImages = false;
  bool isMarkdownWorkbench = true;

  // Data cache
  List<LLMModel> _models = [];
  List<LLMChannel> _channels = [];
  List<PricingGroup> _pricingGroups = [];

  // Derived views of [_models], computed once per data load rather than per
  // read. They used to be `_models.where(...).toList()` getters, which meant a
  // fresh list object on every call — and `context.select` compares with `==`,
  // which lists do not override. Every selector over one of these therefore
  // reported "changed" on every notification, so the panels that read them
  // rebuilt unconditionally and the selector bought nothing.
  List<LLMModel> _imageModels = const [];
  List<LLMModel> _chatModels = const [];
  List<LLMModel> _multimodalModels = const [];
  List<LLMModel> _videoModels = const [];
  List<LLMChannel> _imageChannels = const [];
  List<LLMChannel> _videoChannels = const [];

  List<LLMModel> get allModels => _models;
  List<LLMChannel> get allChannels => _channels;
  List<PricingGroup> get allPricingGroups => _pricingGroups;

  List<LLMModel> get imageModels => _imageModels;

  /// The channels serving at least one image / video model — the only ones
  /// worth offering in the corresponding panel's channel picker. See
  /// [_channelsServing] for why they live here rather than in a `build`.
  List<LLMChannel> get imageChannels => _imageChannels;
  List<LLMChannel> get videoChannels => _videoChannels;
  List<LLMModel> get chatModels => _chatModels;
  List<LLMModel> get multimodalModels => _multimodalModels;
  List<LLMModel> get videoModels => _videoModels;

  /// Replaces the model/channel/pricing cache and the views derived from it.
  ///
  /// The single place these are assigned, so the derived lists cannot drift out
  /// of sync with the data they summarise. [videoModels] depends on the
  /// channels as well as the models, which is why all three land together.
  void _cacheData({
    required List<LLMModel> models,
    required List<LLMChannel> channels,
    required List<PricingGroup> pricingGroups,
  }) {
    _models = models;
    _channels = channels;
    _pricingGroups = pricingGroups;

    _imageModels = models.where((m) => m.tag == ModelTag.image.value).toList(growable: false);
    _chatModels = models
        .where((m) => m.tag == ModelTag.chat.value || m.tag == ModelTag.multimodal.value)
        .toList(growable: false);
    _multimodalModels = models
        .where((m) => m.tag == ModelTag.multimodal.value)
        .toList(growable: false);
    _videoModels = models
        .where((m) => m.tag == ModelTag.video.value && _supportsVideoForType(m))
        .toList(growable: false);

    _imageChannels = _channelsServing(_imageModels, channels);
    _videoChannels = _channelsServing(_videoModels, channels);
    if (workflowState.loaded) {
      workflowState.updateModelCatalog(
        models: _models,
        channels: _channels,
        generationProfiles: _generationProfiles,
      );
    }
    if (!_hasPersistedImageOutputs && _imageOutputConfigs.isEmpty && _imageModels.isNotEmpty) {
      _seedDefaultImageOutputConfig();
    }
  }

  /// The channels that serve at least one model of the given kind.
  ///
  /// Derived here rather than in each panel's `build`, where both workbench
  /// panels were filtering [allChannels] with a nested `any` over the model
  /// list — O(channels × models) every frame to answer a question about a
  /// dozen rows. Computing it per load also keeps the list's *identity*
  /// stable, which is what lets `context.select` tell "unchanged" apart from
  /// "recomputed into an equal but different list".
  static List<LLMChannel> _channelsServing(List<LLMModel> models, List<LLMChannel> channels) {
    final served = <int?>{for (final m in models) m.channelId};
    return channels.where((c) => served.contains(c.id)).toList(growable: false);
  }

  /// Whether this (channel, model) pair can start a video job.
  ///
  /// Asks the dispatcher rather than re-deriving the rule. The copy that used
  /// to live here answered "the Anthropic family has no video surface", which
  /// stopped being true when a ④ vendor declared a native one: the model
  /// disappeared from the picker while the route behind it worked, and
  /// nothing said why. [LLMDispatcher.canRunVideoJob] mirrors
  /// `startLongRunning`'s branches, so the picker and the router cannot
  /// disagree again.
  bool _supportsVideoForType(LLMModel m) {
    final channel = _channels.cast<LLMChannel?>().firstWhere(
      (c) => c?.id == m.channelId,
      orElse: () => null,
    );
    if (channel == null) return false;
    final routed = RoutedChannel.forModel(channel, m);
    return LLMDispatcher().canRunVideoJob(
      LLMModelConfig(
        modelId: m.modelId,
        channelType: routed.channelType,
        endpoint: routed.endpoint,
        apiKey: channel.apiKey,
        tag: m.tag,
        wireProtocol: routed.wireProtocol,
        faceBases: routed.faceBases,
      ),
    );
  }

  /// The layer-3 facts for [m] as its channel serves it: family (the
  /// parameter-memory namespace) and capability table (the parameter panel).
  ///
  /// Use this, never `ModelCapabilities.forModel(m.modelId)`. The id alone
  /// does not know that a relay's `nano-banana-pro` is pinned to the Images
  /// API, so it hands the workbench an empty parameter panel for a model that
  /// has one — and writes its parameters under a namespace the request never
  /// reads.
  ///
  /// A model whose channel is gone answers for its id, which is all there is
  /// left to go on.
  ModelDescriptor descriptorForModel(LLMModel m) {
    final channel = _channels.cast<LLMChannel?>().firstWhere(
      (c) => c?.id == m.channelId,
      orElse: () => null,
    );
    if (channel == null) return ModelDescriptor.of(m.modelId);
    final routed = RoutedChannel.forModel(channel, m);
    return LLMDispatcher.descriptorFor(
      channelType: routed.channelType,
      modelId: m.modelId,
      tag: m.tag,
      wireProtocol: routed.wireProtocol,
    );
  }

  Map<int, String> _generationProfiles = {};
  String? generationProfileFor(int? modelId) => _generationProfiles[modelId];

  Future<void> setGenerationProfile(int modelId, String? profile) async {
    _generationProfiles = {..._generationProfiles}..remove(modelId);
    if (profile != null) _generationProfiles = {..._generationProfiles, modelId: profile};
    if (workflowState.loaded) {
      workflowState.updateModelCatalog(generationProfiles: _generationProfiles);
    }
    imageParamsRevision++;
    videoParamsRevision++;
    notify();
    await GenerationProfileStore.write(_db, modelId, profile);
  }

  GenerationSchema generationSchemaForModel(LLMModel m) {
    final channel = _channels.where((c) => c.id == m.channelId).firstOrNull;
    if (channel == null) {
      final caps = descriptorForModel(m).capabilities;
      return GenerationSchema(protocol: null, capabilities: caps, profileId: caps.profileId);
    }
    final routed = RoutedChannel.forModel(channel, m);
    return LLMDispatcher.generationSchemaFor(
      channelType: routed.channelType,
      modelId: m.modelId,
      tag: m.tag,
      wireProtocol: routed.wireProtocol,
      profile: generationProfileFor(m.id),
    );
  }

  /// Exact configured routes, not catalogue names or editable profile labels.
  List<ImageProcessingModel> get imageProcessingModels {
    final options = <ImageProcessingModel>[];
    final dispatcher = LLMDispatcher();
    for (final model in _imageModels) {
      final id = model.id;
      final channel = _channels.where((c) => c.id == model.channelId).firstOrNull;
      if (id == null || channel == null) continue;
      final route = RoutedChannel.forModel(channel, model);
      if (route.missing) continue;
      final modes = dispatcher.imageProcessingModes(
        LLMModelConfig(
          modelId: model.modelId,
          channelType: route.channelType,
          endpoint: route.endpoint,
          apiKey: channel.apiKey,
          tag: model.tag,
          wireProtocol: route.wireProtocol,
          faceBases: route.faceBases,
          generationProfile: generationProfileFor(id),
        ),
      );
      if (modes.isNotEmpty) {
        options.add(
          ImageProcessingModel(
            id: id,
            model: model.modelName.isEmpty ? model.modelId : model.modelName,
            channel: channel.displayName,
            modes: modes,
          ),
        );
      }
    }
    return options;
  }

  /// Multimodal chat models eligible for optional Stage 1 character analysis.
  List<CharacterVisionModel> get characterVisionModels {
    final options = <CharacterVisionModel>[];
    for (final model in _chatModels) {
      final id = model.id;
      final channel = _channels.where((c) => c.id == model.channelId).firstOrNull;
      if (id == null || channel == null) continue;
      final route = RoutedChannel.forModel(channel, model);
      if (route.missing) continue;
      final descriptor = LLMDispatcher.descriptorFor(
        channelType: route.channelType,
        modelId: model.modelId,
        tag: model.tag,
        wireProtocol: route.wireProtocol,
      );
      if (!descriptor.acceptsImageInput) continue;
      options.add(
        CharacterVisionModel(
          id: id,
          model: model.modelName.isEmpty ? model.modelId : model.modelName,
          channel: channel.displayName,
        ),
      );
    }
    return options;
  }

  bool isVideoCompatibleModel(int? modelDbId) {
    if (modelDbId == null) return false;
    final model = _models.cast<LLMModel?>().firstWhere(
      (m) => m?.id == modelDbId,
      orElse: () => null,
    );
    return model != null && _supportsVideoForType(model);
  }

  List<LLMModel> getModelsForChannel(int? channelId) {
    if (channelId == null) return [];
    return _models.where((m) => m.channelId == channelId).toList();
  }

  /// The fee group a new model on [channelId] starts in: the channel's
  /// default, while that group still exists.
  int? defaultFeeGroupFor(int? channelId) {
    if (channelId == null) return null;
    final channel = _channels.cast<LLMChannel?>().firstWhere(
      (c) => c?.id == channelId,
      orElse: () => null,
    );
    final groupId = channel?.defaultFeeGroupId;
    if (groupId == null) return null;
    return _pricingGroups.any((g) => g.id == groupId) ? groupId : null;
  }

  @override
  void dispose() {
    LLMService().removeLogListener(_llmLogListener);
    unawaited(mcpServer.shutdown());
    mcpServer.dispose();
    galleryState.dispose();
    imageProcessingState.dispose();
    workflowState.dispose();
    fileBrowserState.dispose();
    fileStagingState.dispose();
    logState.dispose();
    _sidebarWidthSaveTimer?.cancel();
    _consoleHeightSaveTimer?.cancel();
    _promptSaveTimer?.cancel();
    _videoPromptSaveTimer?.cancel();
    super.dispose();
  }

  // Proxies for Gallery State
  List<AppImage> get galleryImages => galleryState.galleryImages;
  List<AppImage> get processedImages => galleryState.processedImages;
  List<AppImage> get selectedImages => galleryState.selectedImages;
  bool isImageSelected(String path) => galleryState.isImageSelected(path);
  int selectionNumberOf(String path) => galleryState.selectionNumberOf(path);
  List<AppImage> get droppedImages => galleryState.droppedImages;

  String? get outputDirectory => galleryState.outputDirectory;
  String get imagePrefix => galleryState.imagePrefix;
  double get thumbnailSize => galleryState.thumbnailSize;
  List<String> get sourceDirectories => galleryState.sourceDirectories;
  List<String> get activeSourceDirectories => galleryState.activeSourceDirectories;

  Future<void> updateOutputDirectory(String path) => galleryState.updateOutputDirectory(path);
  Future<void> setImagePrefix(String prefix) => galleryState.setImagePrefix(prefix);
  void clearImageSelection() => galleryState.clearImageSelection();
  void toggleImageSelection(AppImage image) => galleryState.toggleImageSelection(image);
  Future<void> toggleDirectory(String path) => galleryState.toggleDirectory(path);
  Future<void> addBaseDirectory(String path) => galleryState.addBaseDirectory(path);
  Future<void> removeBaseDirectory(String path) => galleryState.removeBaseDirectory(path);
  void setThumbnailSize(double size) => galleryState.setThumbnailSize(size);
  Future<void> persistThumbnailSize() => galleryState.persistThumbnailSize();
  Future<void> refreshImages() => galleryState.refreshImages();
  void selectAllImages() => galleryState.selectAllImages();

  // Browser State Proxies
  Set<String> get unreachableBrowserDirectories => fileBrowserState.unreachableDirectories;

  Future<String?> getSetting(String key) => _db.getSetting(key);

  /// Writes one settings row. A pass-through like [getSetting] — no cache,
  /// no notification — for the keys nothing in memory holds (proxy, the
  /// assistant's defaults, "last used" choices). A key with a field here
  /// keeps its own setter, which is what updates that field.
  Future<void> saveSetting(String key, String value) => _db.saveSetting(key, value);

  Future<void> setSaveGenerationText(bool value) async {
    saveGenerationText = value;
    notify();
    await _db.saveSetting('save_generation_text', value.toString());
  }

  Future<void> loadSettings() async {
    addLog('Loading settings from database...');

    final setupVal = await _db.getSetting('setup_completed');
    setupCompleted = setupVal == 'true';

    final savedLimit = await _db.getSetting('concurrency_limit');
    if (savedLimit != null) {
      concurrencyLimit = int.tryParse(savedLimit) ?? 2;
      taskQueue.updateConcurrency(concurrencyLimit);
    }

    saveGenerationText = await _db.getSetting('save_generation_text') == 'true';

    final savedRetry = await _db.getSetting('retry_count');
    if (savedRetry != null) {
      retryCount = int.tryParse(savedRetry) ?? 0;
    }

    gptImageTimeoutMinutes = GptImageTimeout.normalize(
      await _db.getSetting(GptImageTimeout.settingKey),
    );

    safetyThresholds = SafetySettings.defaults();
    final savedSafety = await _db.getSetting('safety_thresholds');
    if (savedSafety != null && savedSafety.isNotEmpty) {
      try {
        safetyThresholds = SafetySettings.normalize(jsonDecode(savedSafety) as Map);
      } catch (_) {
        /* keep defaults on malformed data */
      }
    }

    await taskListState.load();
    await modelListState.load();

    notificationsEnabled = (await _db.getSetting('notifications_enabled') ?? 'true') == 'true';
    isConsoleExpanded = (await _db.getSetting('is_console_expanded') ?? 'false') == 'true';
    isSidebarExpanded = (await _db.getSetting('is_sidebar_expanded') ?? 'true') == 'true';
    isConfigPanelExpanded = (await _db.getSetting('is_config_panel_expanded') ?? 'true') == 'true';

    final savedConsoleHeight = await _db.getSetting('console_height');
    if (savedConsoleHeight != null) {
      consoleHeight = (double.tryParse(savedConsoleHeight) ?? 200.0).clamp(100.0, 600.0);
    }

    final savedSidebarWidth = await _db.getSetting('sidebar_width');
    if (savedSidebarWidth != null) {
      sidebarWidth = double.tryParse(savedSidebarWidth) ?? 220.0;
    }

    _syncApiDebug((await _db.getSetting('enable_api_debug') ?? 'false') == 'true');
    reduceVisualEffects = (await _db.getSetting('reduce_visual_effects') ?? 'false') == 'true';
    thumbnailFit = ThumbnailFit.fromString(await _db.getSetting('thumbnail_fit'));

    // Load theme mode
    final savedTheme = await _db.getSetting('theme_mode');
    if (savedTheme != null) {
      themeMode = ThemeMode.values.firstWhere(
        (e) => e.name == savedTheme,
        orElse: () => ThemeMode.system,
      );
    }

    // Stored by preset key. The pre-pair `theme_seed_color` row is rewritten
    // to this key by the v40 migration, so there is no fallback to read.
    final savedAccentKey = await _db.getSetting('theme_accent');
    final savedCustomSeed = CustomAccent.parseStorageValue(savedAccentKey);
    final savedAccent = savedAccentKey == null ? null : AppConstants.presetThemes[savedAccentKey];
    if (savedCustomSeed != null) {
      customThemeSeed = savedCustomSeed;
      themeAccent = CustomAccent.derive(savedCustomSeed).accent;
    } else if (savedAccent != null) {
      customThemeSeed = null;
      themeAccent = savedAccent;
    }

    fontFamily = await _db.getSetting('font_family') ?? AppConstants.systemFontKey;
    // Register an on-demand font up front if it was previously downloaded, so
    // the saved preference renders on launch. A saved family that is not on
    // disk (NotoSansSC from the releases that bundled it, or a cleared cache)
    // shows as the system font for this session instead of silently rendering
    // the engine default while the picker claims otherwise; the stored choice
    // is left alone, and picking it again offers the download.
    if (FontService.isDownloadable(fontFamily) &&
        !await FontService.instance.isDownloaded(fontFamily)) {
      fontFamily = AppConstants.systemFontKey;
    }
    await FontService.instance.ensureLoadedIfPresent(fontFamily);

    // Load locale
    final savedLocale = await _db.getSetting('locale');
    if (savedLocale != null && savedLocale.isNotEmpty) {
      if (savedLocale.contains('_')) {
        final parts = savedLocale.split('_');
        locale = Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]);
      } else {
        locale = Locale(savedLocale);
      }
    }

    lastSelectedModelId = await _db.getSetting('last_model_id');
    final profileModels = await _db.getModels();
    final profiles = <int, String>{};
    for (final model in profileModels) {
      final value = await GenerationProfileStore.read(_db, model.id);
      if (value != null && model.id != null) profiles[model.id!] = value;
    }
    _generationProfiles = profiles;
    await loadImageParams();
    await loadVideoParams();
    lastVideoModelId = await _db.getSetting('last_video_model_id');
    lastPrompt = await _db.getSetting('last_prompt') ?? '';
    lastVideoPrompt = await _db.getSetting('last_video_prompt') ?? '';
    useStream = (await _db.getSetting('workbench_use_stream') ?? 'true') == 'true';
    compressReferenceImages =
        (await _db.getSetting('workbench_compress_reference_images') ?? 'false') == 'true';

    final savedWorkbenchTab = await _db.getSetting('workbench_tab_index');
    if (savedWorkbenchTab != null) {
      workbenchTabIndex = (int.tryParse(savedWorkbenchTab) ?? WorkbenchTab.image).clamp(
        0,
        WorkbenchTab.count - 1,
      );
    }

    isMarkdownWorkbench = (await _db.getSetting('is_markdown_workbench') ?? 'true') == 'true';

    _cacheData(
      models: await _db.getModels(),
      channels: await _db.getChannels(),
      pricingGroups: await _db.getPricingGroups(),
    );
    await workflowState.load(
      models: _models,
      channels: _channels,
      generationProfiles: _generationProfiles,
      seedIfEmpty: false,
    );
    await loadImageOutputConfigs();

    await downloaderState.loadCookieHistory();
    await loadPromptHistory();

    await mcpServer.load();
    settingsLoaded = true;
    notifyListeners();
  }

  Future<void> completeSetup() async {
    setupCompleted = true;
    await _db.saveSetting('setup_completed', 'true');
    notifyListeners();
  }

  /// The app-wide entry point for logging, kept here because every producer
  /// already reaches for [AppState]. It does not notify: the line goes to
  /// [logState], which is what the console and the run bar listen to.
  void addLog(String message, {String level = 'INFO', String? taskId}) {
    logState.add(message, level: level, taskId: taskId);
  }

  /// Forwards to the protected [notifyListeners] so the `part of` extensions
  /// ([AppStateData], [AppStateWorkbench]) can trigger rebuilds.
  void notify() => notifyListeners();

  Future<void> setConcurrency(int limit) async {
    concurrencyLimit = limit;
    taskQueue.updateConcurrency(limit);
    await _db.saveSetting('concurrency_limit', limit.toString());
    addLog('Concurrency limit set to $limit');
    notifyListeners();
  }

  Future<void> setRetryCount(int count) async {
    retryCount = count;
    await _db.saveSetting('retry_count', count.toString());
    addLog('Retry count set to $count');
    notifyListeners();
  }

  Future<void> setGptImageTimeoutMinutes(int minutes) async {
    gptImageTimeoutMinutes = GptImageTimeout.normalize(minutes);
    await _db.saveSetting(GptImageTimeout.settingKey, '$gptImageTimeoutMinutes');
    notifyListeners();
  }

  Future<void> setSafetyThreshold(String category, String threshold) async {
    safetyThresholds = SafetySettings.normalize({...safetyThresholds, category: threshold});
    await _db.saveSetting('safety_thresholds', jsonEncode(safetyThresholds));
    addLog('Safety settings: ${SafetySettings.describe(safetyThresholds)}');
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _db.saveSetting('theme_mode', mode.name);
    notifyListeners();
  }

  /// Picks a theme colour by its [AppConstants.presetThemes] key.
  ///
  /// Keyed rather than valued on purpose: the stored preference has to
  /// survive a preset being retuned, which a stored hex would not.
  Future<void> setThemeAccent(String presetKey) async {
    final ThemeAccent? accent = AppConstants.presetThemes[presetKey];
    if (accent == null) return;
    themeAccent = accent;
    customThemeSeed = null;
    await _db.saveSetting('theme_accent', presetKey);
    notifyListeners();
  }

  /// Picks a custom theme colour: the pair is derived from [seed] by
  /// `CustomAccent.derive`, and the seed (not the pair) is what is stored.
  Future<void> setCustomThemeAccent(Color seed) async {
    final derived = CustomAccent.derive(seed);
    themeAccent = derived.accent;
    customThemeSeed = derived.seed;
    await _db.saveSetting('theme_accent', CustomAccent.storageValue(derived.seed));
    notifyListeners();
  }

  Future<void> setFontFamily(String family) async {
    fontFamily = family;
    await _db.saveSetting('font_family', family);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    notificationsEnabled = value;
    await _db.saveSetting('notifications_enabled', value.toString());
    notifyListeners();
  }

  Future<void> setConsoleExpanded(bool value) async {
    isConsoleExpanded = value;
    await _db.saveSetting('is_console_expanded', value.toString());
    notifyListeners();
  }

  Future<void> setSidebarExpanded(bool value) async {
    isSidebarExpanded = value;
    notifyListeners();
    await _db.saveSetting('is_sidebar_expanded', value.toString());
  }

  Future<void> setConfigPanelExpanded(bool value) async {
    isConfigPanelExpanded = value;
    notifyListeners();
    await _db.saveSetting('is_config_panel_expanded', value.toString());
  }

  Timer? _consoleHeightSaveTimer;

  Future<void> setConsoleHeight(double height) async {
    consoleHeight = height.clamp(100.0, 600.0);
    _consoleHeightSaveTimer?.cancel();
    _consoleHeightSaveTimer = Timer(const Duration(milliseconds: 500), () async {
      await _db.saveSetting('console_height', consoleHeight.toString());
    });
  }

  Timer? _sidebarWidthSaveTimer;

  // Draft-prompt write debouncers. Fields rather than locals inside the
  // extension because Dart extensions cannot declare state; see
  // [AppStateWorkbench.setPromptDraft] for why the writes are deferred at all.
  Timer? _promptSaveTimer;
  Timer? _videoPromptSaveTimer;

  Future<void> setSidebarWidth(double width) async {
    // Keep in sync with WorkbenchLayout's drag clamp (200–500) — the wider
    // save range used to snap a 250px sidebar back to 280 on restart.
    sidebarWidth = width.clamp(200.0, 500.0);
    notifyListeners();

    _sidebarWidthSaveTimer?.cancel();
    _sidebarWidthSaveTimer = Timer(const Duration(milliseconds: 500), () async {
      await _db.saveSetting('sidebar_width', sidebarWidth.toString());
    });
  }

  /// [systemTemplateType] asks the prompt library to open on its system
  /// templates filtered to that type; it means nothing to another screen.
  void navigateToScreen(int index, {String? systemTemplateType}) {
    activeScreenIndex = index;
    _pendingSystemTemplateType = systemTemplateType;
    notifyListeners();
  }

  /// The pending request, which this clears.
  String? takeSystemTemplateRequest() {
    final type = _pendingSystemTemplateType;
    _pendingSystemTemplateType = null;
    return type;
  }

  void setWorkbenchTab(int index) {
    workbenchTabIndex = index.clamp(0, WorkbenchTab.count - 1);
    _db.saveSetting('workbench_tab_index', workbenchTabIndex.toString());
    notifyListeners();
  }

  Future<void> setLocale(Locale? newLocale) async {
    locale = newLocale;
    String localeStr = '';
    if (newLocale != null) {
      localeStr = newLocale.languageCode;
      if (newLocale.scriptCode != null) {
        localeStr += '_${newLocale.scriptCode}';
      }
    }
    await _db.saveSetting('locale', localeStr);
    notifyListeners();
  }

  Future<void> setThumbnailFit(ThumbnailFit value) async {
    if (thumbnailFit == value) return;
    thumbnailFit = value;
    await _db.saveSetting('thumbnail_fit', value.name);
    notifyListeners();
  }

  Future<void> setReduceVisualEffects(bool value) async {
    reduceVisualEffects = value;
    await _db.saveSetting('reduce_visual_effects', value.toString());
    notifyListeners();
  }

  /// Sets the flag and the logger's copy of it together.
  void _syncApiDebug(bool value) {
    enableApiDebug = value;
    LLMDebugLogger.enabled = value;
  }

  Future<void> setEnableApiDebug(bool value) async {
    _syncApiDebug(value);
    await _db.saveSetting('enable_api_debug', value.toString());
    notifyListeners();
  }
}
