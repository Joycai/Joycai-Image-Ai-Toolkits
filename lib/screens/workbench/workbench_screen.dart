import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_paths.dart';
import '../../core/app_shortcuts.dart';
import '../../core/app_theme.dart';
import '../../core/design_tokens.dart';
import '../../core/responsive.dart';
import '../../core/text_editing_focus.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_image.dart';
import '../../models/llm_model.dart';
import '../../models/prompt.dart';
import '../../services/assistant/assistant_kb_distill.dart';
import '../../services/assistant/knowledge_base_service.dart';
import '../../services/assistant/knowledge_base_starter.dart';
import '../../services/assistant/prompt_optimizer_agent.dart';
import '../../services/assistant/prompt_provenance.dart';
import '../../services/files/directory_access_service.dart';
import '../../services/tasks/task_queue_service.dart';
import '../../state/app_state.dart';
import '../../state/gallery_state.dart';
import '../../state/workbench_ui_state.dart';
import '../../widgets/models/model_edit_dialog.dart';
import '../../widgets/shell/app_destinations.dart';
import '../../widgets/tasks/app_run_console.dart';
import '../../widgets/ui/app_button.dart';
import '../../widgets/ui/app_dialog.dart';
import '../../widgets/ui/app_field_size.dart';
import '../../widgets/ui/app_snackbar.dart';
import '../../widgets/ui/listenable_selector.dart';
import '../../widgets/ui/searchable_picker.dart';
import '../batch/task_queue_screen.dart';
import '../prompts/widgets/prompt_dialogs.dart';
import 'assistant/optimizer_config_panel.dart';
import 'assistant/optimizer_left_panel.dart';
import 'assistant/prompt_optimizer_toolbar.dart';
import 'assistant/prompt_optimizer_view.dart';
import 'gallery.dart';
import 'image_processing/image_processing_workspace.dart';
import 'unified_sidebar.dart';
import 'widgets/compare/comparator_toolbar.dart';
import 'widgets/compare/comparator_view.dart';
import 'widgets/compare/metadata_inspector.dart';
import 'widgets/crop_resize/crop_resize_toolbar.dart';
import 'widgets/crop_resize/crop_resize_view.dart';
import 'widgets/gallery/gallery_selection_bar.dart';
import 'widgets/mask/drawing_canvas.dart';
import 'widgets/mask/mask_editor_toolbar.dart';
import 'widgets/mask/mask_editor_view.dart';
import 'widgets/video/video_config_panel.dart';
import 'widgets/video/video_gallery_area.dart';
import 'widgets/workbench_glass_toolbar.dart';
import 'workbench_config_panel.dart';
import 'workbench_layout.dart';

part 'assistant/assistant_actions.dart';
part 'assistant/assistant_history_sheet.dart';
part 'assistant/assistant_tab.dart';
part 'assistant/assistant_turns.dart';

class WorkbenchScreen extends StatefulWidget {
  const WorkbenchScreen({super.key});

  @override
  State<WorkbenchScreen> createState() => _WorkbenchScreenState();
}

class _WorkbenchScreenState extends State<WorkbenchScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AppState? _appState;
  WorkbenchUIState? _workbenchUIState;
  int _lastKnownTabIndex = WorkbenchTab.image;

  /// The gallery tab 画廊 returns to — image or video, whichever was open
  /// last. UI-only memory, deliberately not persisted: it answers "where was
  /// I a moment ago", and a relaunch restores the tab itself.
  ///
  /// Owned here rather than in the toolbar because `⌘⌥1` needs the same
  /// answer the strip's 画廊 item gives, and the two disagreeing is exactly
  /// the drift this round exists to remove. Handed down as
  /// [WorkbenchGlassToolbar.galleryTarget].
  int _lastGalleryTab = WorkbenchTab.image;

  StreamSubscription? _taskSubscription;

  // Mask Editor State
  final List<DrawingPath> _maskPaths = [];
  Color _maskSelectedColor = Colors.white;
  double _maskBrushSize = 20.0;
  double _maskOpacity = 1.0;
  bool _maskIsBinaryMode = false;
  final GlobalKey _maskRepaintKey = GlobalKey();

  /// Bumped whenever [_maskPaths] changes in a way only the canvas cares
  /// about, and where the pointer is.
  ///
  /// Both used to be plain fields updated through `setState`, and `setState`
  /// here rebuilds the *screen*: the top bar, the mask toolbar and the whole
  /// canvas subtree. `onHover` fires once per mouse move — 120 times a second
  /// on a fast display — so moving the pointer across the canvas rebuilt the
  /// entire workbench at pointer rate to move a brush-preview circle. The
  /// canvas subscribes to these instead and repaints on its own; the screen
  /// still rebuilds once per stroke, which is what the toolbar's undo/clear
  /// enablement needs and no more.
  final ValueNotifier<int> _maskRevision = ValueNotifier<int>(0);
  final ValueNotifier<Offset?> _maskMouse = ValueNotifier<Offset?>(null);

  // Prompt Optimizer State
  final TextEditingController _optInputCtrl = TextEditingController();

  /// Every refiner template in the library. `10g` picks from all of them —
  /// the tag-filtered subset the old two-dropdown form needed went with it.
  List<SystemPrompt> _optSysPrompts = [];
  bool _optIsLoadingData = true;
  KbStatus _kbStatus = KbStatus.notSet;
  String? _kbPath;
  KbWritePolicy _kbWritePolicy = KbWritePolicy.defaults;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appState == null) {
      _appState = Provider.of<AppState>(context, listen: false);
      _initTabController();

      _appState!.addListener(_onAppStateChanged);

      // Listen for manual data send from UI State
      _workbenchUIState = Provider.of<WorkbenchUIState>(context, listen: false);
      _workbenchUIState!.addListener(_onWorkbenchUIChanged);

      final taskService = Provider.of<TaskQueueService>(context, listen: false);
      _taskSubscription?.cancel();
      _taskSubscription = taskService.eventStream.listen(_onTaskEvent);

      _loadOptimizerData();
    }
  }

  void _onTaskEvent(TaskEvent event) {
    if (event.type != TaskEventType.imageResult || !mounted) return;
    final uiState = Provider.of<WorkbenchUIState>(context, listen: false);
    if (event.taskType == TaskType.videoGenerate) {
      uiState.setLastGeneratedVideoPath(event.data as String);
    }

    // Provenance hand-off #3, live half: a result of a task tagged with the
    // on-screen session gets its version into the badge map the moment it
    // lands — the stored half (refreshResultProvenance) covers restarts.
    //
    // Only a session that has staged a prompt version can own a tagged task
    // (the tag is written when an *applied* assistant prompt is generated
    // with), so skip the queue scan entirely for the common case — a plain
    // generation with no assistant loop engaged — rather than walking the
    // queue on every image result to discard the untagged task it finds.
    final session = uiState.optimizerSession;
    if (session.promptVersions == 0) return;
    final taskService = Provider.of<TaskQueueService>(context, listen: false);
    final task = taskService.queue.cast<TaskItem?>().firstWhere(
      (t) => t!.id == event.taskId,
      orElse: () => null,
    );
    if (task == null) return;
    if (task.parameters[PromptProvenance.sessionParamKey] != session.id) {
      return;
    }
    final version = PromptProvenance.decodeVersionParam(task.parameters);
    if (version != null) {
      uiState.recordResultProvenance(event.data as String, version);
    }
  }

  void _onWorkbenchUIChanged() {
    if (!mounted) return;
    final workbenchUIState = Provider.of<WorkbenchUIState>(context, listen: false);

    // If we have a fresh manual data transfer
    if (workbenchUIState.optimizerRoughPrompt.isNotEmpty) {
      setState(() {
        _optInputCtrl.text = workbenchUIState.optimizerRoughPrompt;
        // The images are used by the sidebar reference panel via Provider
      });
      // Reset the trigger in UI State to prevent overwriting on subsequent refreshes
      workbenchUIState.clearOptimizerTransfer();
    }

    // A turn staged outside this screen (the gallery card's feedback dialog).
    // The guards live in the runner, next to their snackbars — consuming the
    // latch here only decides *that* a turn was asked for.
    if (workbenchUIState.takeAssistantTurnRequest()) {
      _runRequestedAssistantTurn(workbenchUIState);
    }
  }

  // Optimizer Helpers
  Future<void> _refreshKbStatus() async {
    final kb = KnowledgeBaseService();
    final path = await kb.getRoot();
    final status = await kb.validate(path);
    final policy = await kb.getWritePolicy();
    if (mounted) {
      setState(() {
        _kbPath = path;
        _kbStatus = status;
        _kbWritePolicy = policy;
      });
    }
  }

  /// Persists a change to `10h`'s write switches, then re-reads so the panel
  /// shows what is actually stored rather than what was asked for.
  Future<void> _handleWritePolicyChanged(KbWritePolicy policy) async {
    setState(() => _kbWritePolicy = policy);
    await KnowledgeBaseService().setWritePolicy(policy);
  }

  Future<void> _loadOptimizerData() async {
    if (_appState == null) return;
    await _refreshKbStatus();
    try {
      final refinerPrompts = await _appState!.getSystemPrompts(type: 'refiner');

      if (mounted) {
        final wuiState = Provider.of<WorkbenchUIState>(context, listen: false);
        setState(() {
          _optSysPrompts = refinerPrompts;

          // Only set defaults on first load; preserve user's previous selections.
          if (wuiState.optSelectedModelDbId == null && _appState!.multimodalModels.isNotEmpty) {
            wuiState.setOptimizerModel(_appState!.multimodalModels.first.id);
          }
          if (wuiState.optSelectedSysPrompt == null && refinerPrompts.isNotEmpty) {
            wuiState.loadOptimizerPreset(refinerPrompts.first);
          } else {
            wuiState.syncOptimizerPresetKind(refinerPrompts);
          }
          _optIsLoadingData = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _optIsLoadingData = false);
    }
  }

  /// Writes `10g`'s edited system prompt back over the template it came from.
  ///
  /// The library is the only place a system prompt can be *kept*: the panel's
  /// text lives on [WorkbenchUIState], which is cleared when the app closes,
  /// so an edit the user wants to keep has nowhere else to go. Tags are passed
  /// through unchanged — this saves the wording, not the filing.
  Future<void> _handleSaveSysPromptTemplate(SystemPrompt template, String content) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await _appState!.updateSystemPrompt(
        template.id!,
        template.withContent(content),
        tagIds: [
          for (final t in template.tags)
            if (t.id != null) t.id!,
        ],
      );
      // Re-read rather than patch the local copy: the saved row is now what
      // "unsaved" is measured against, and a stale in-memory template would
      // leave the badge showing an edit that is already on disk.
      final refreshed = await _appState!.getSystemPrompts(type: 'refiner');
      if (!mounted) return;
      setState(() => _optSysPrompts = refreshed);
      AppSnackBar.success(context, l10n.optSysPromptSaved);
    } catch (e) {
      if (mounted) AppSnackBar.error(context, e.toString());
    }
  }

  /// Files [content] as a new refiner preset through the library's own
  /// dialog (`A3d 4b`), then loads whichever preset that created — so "save
  /// as" ends on the thing that was saved, not on the text it was copied from.
  Future<void> _handleSaveAsPreset(String content) async {
    final appState = _appState;
    if (appState == null) return;
    final l10n = AppLocalizations.of(context)!;
    final all = await appState.getSystemPrompts();
    final tags = await appState.getPromptTags();
    if (!mounted) return;
    final saved = await showSystemPromptEditDialog(
      context,
      l10n,
      systemPrompts: all,
      tags: tags,
      defaultType: 'refiner',
      initialContent: content,
      // The text was written for this kind; filed as the other it would be
      // framed wrongly the moment it was loaded back.
      initialOutputKind: context.read<WorkbenchUIState>().effectivePresetOutputKind,
    );
    if (!saved || !mounted) return;
    final known = {for (final p in _optSysPrompts) p.id};
    final refreshed = await appState.getSystemPrompts(type: 'refiner');
    if (!mounted) return;
    setState(() => _optSysPrompts = refreshed);
    // Nothing new in the refiner list means it was filed under another type.
    final created = refreshed.where((p) => !known.contains(p.id)).toList();
    if (created.length == 1) {
      context.read<WorkbenchUIState>().loadOptimizerPreset(created.single);
    }
  }

  void _onAppStateChanged() {
    if (!mounted || _appState == null) return;

    if (_appState!.workbenchTabIndex != _lastKnownTabIndex) {
      _lastKnownTabIndex = _appState!.workbenchTabIndex;
      final targetIndex = _lastKnownTabIndex.clamp(0, _tabController.length - 1);
      if (_tabController.index != targetIndex) {
        _tabController.index = targetIndex;
      }

      // Re-validate the knowledge base whenever the assistant tab is opened
      // (the user may have just changed the folder in Settings).
      if (_tabController.index == WorkbenchTab.assistant) _refreshKbStatus();
    }
  }

  // Mask Editor Helpers
  // Both go through setState as well as the revision: they change whether the
  // toolbar's undo and clear are enabled, which is drawn from this build.
  void _handleMaskUndo() => setState(() {
    if (_maskPaths.isNotEmpty) {
      _maskPaths.removeLast();
      _maskRevision.value++;
    }
  });

  void _handleMaskClear() => setState(() {
    _maskPaths.clear();
    _maskRevision.value++;
  });

  Future<void> _handleMaskSave({bool binary = false, bool selectAfterSave = true}) async {
    final workbenchUIState = Provider.of<WorkbenchUIState>(context, listen: false);
    final sourceImage = workbenchUIState.maskEditorSourceImage;
    if (sourceImage == null || _appState == null) return;

    final originalBinaryMode = _maskIsBinaryMode;
    if (binary != _maskIsBinaryMode) {
      setState(() => _maskIsBinaryMode = binary);
      // Wait for the frame that carries the mode flip — endOfFrame is the
      // actual thing being waited on; the 50ms this replaced was a guess at
      // it, and sat between the user's Save and any feedback.
      await WidgetsBinding.instance.endOfFrame;
    }

    try {
      final RenderRepaintBoundary? boundary =
          _maskRepaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      // Get image dimensions to maintain resolution
      final bytes = await File(sourceImage.path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;

      final double pixelRatio = img.width / boundary.size.width;
      final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final tempDir = await AppPaths.getTempDirectory();
      final maskDir = Directory(p.join(tempDir, 'joycai', 'masks'));
      if (!maskDir.existsSync()) maskDir.createSync(recursive: true);

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final prefix = binary ? 'mask_only' : 'mask';
      final fileName = '${prefix}_${p.basenameWithoutExtension(sourceImage.path)}_$timestamp.png';
      final filePath = p.join(maskDir.path, fileName);

      await File(filePath).writeAsBytes(pngBytes);

      if (Platform.isIOS) {
        try {
          await Gal.putImage(filePath);
        } catch (_) {}
      }

      final maskFile = await AppImage.fromPathAsync(filePath, name: fileName);
      _appState!.galleryState.addDroppedFiles([maskFile]);

      if (selectAfterSave) {
        _appState!.galleryState.toggleImageSelection(maskFile);
        _appState!.galleryState.setViewMode(GalleryViewMode.temp);
        _appState!.setWorkbenchTab(WorkbenchTab.image); // Return to gallery
      }

      if (mounted) {
        AppSnackBar.success(context, AppLocalizations.of(context)!.maskSaved);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context, AppLocalizations.of(context)!.maskSaveError(e.toString()));
      }
    } finally {
      if (binary != originalBinaryMode && mounted) {
        setState(() => _maskIsBinaryMode = originalBinaryMode);
      }
    }
  }

  void _initTabController() {
    if (_appState == null) return;
    _lastKnownTabIndex = _appState!.workbenchTabIndex.clamp(0, WorkbenchTab.count - 1);

    _tabController = TabController(
      length: WorkbenchTab.count,
      vsync: this,
      initialIndex: _lastKnownTabIndex,
    );

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_tabController.index != _lastKnownTabIndex) {
          // Let the synchronous AppState notification own post-switch
          // effects for both toolbar changes and external navigation.
          _appState!.setWorkbenchTab(_tabController.index);
        }
      }
    });
  }

  @override
  void dispose() {
    _optInputCtrl.dispose();
    _appState?.removeListener(_onAppStateChanged);
    _workbenchUIState?.removeListener(_onWorkbenchUIChanged);
    _taskSubscription?.cancel();
    _tabController.dispose();
    _maskRevision.dispose();
    _maskMouse.dispose();
    super.dispose();
  }

  /// The workbench's screen-level keys (L1).
  ///
  /// Nothing here touches a selection — those belong to the gallery's focus
  /// region ([Gallery]) — and nothing is claimed while a text field has the
  /// keyboard, which on this screen is most of the time: the prompt editor
  /// and the assistant's composer both live here.
  KeyEventResult _handleKeys(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    // The same gate `main.dart` puts on the app tier. This screen is the one
    // that also exists on a phone, so without it an iPad with an external
    // keyboard would answer keys the `⌘/` panel refuses to open and the
    // settings page does not list — working shortcuts nothing can discover.
    if (!AppShortcuts.registersShortcuts) return KeyEventResult.ignored;
    if (isTextEditingFocused()) return KeyEventResult.ignored;

    // The handler runs inside the layout, so the node's own context is the
    // one that can see `WorkbenchLayoutState` — the screen's cannot.
    final BuildContext ctx = node.context ?? context;
    final appState = Provider.of<AppState>(ctx, listen: false);
    final layout = Provider.of<WorkbenchLayoutState?>(ctx, listen: false);
    bool bound(String id) => AppShortcuts.byId(id).matches(event);

    if (bound(AppShortcutIds.refresh)) {
      appState.galleryState.refreshImages();
      return KeyEventResult.handled;
    }
    // `toggle`, not `open`: the drawer is reachable while it is itself open
    // — it lives in this Scaffold, under this handler — so an open-only key
    // is dead on the second press. The browser's narrow branch has always
    // toggled, and one chord must not mean two things on two screens.
    if (bound(AppShortcutIds.toggleLeftPanel)) {
      if (layout != null && layout.leftInDrawer) {
        layout.toggleLeftPanel();
      } else {
        appState.setSidebarExpanded(!appState.isSidebarExpanded);
      }
      return KeyEventResult.handled;
    }
    if (bound(AppShortcutIds.toggleConfigPanel)) {
      if (layout != null && layout.rightPanelDetached) {
        layout.toggleRightPanel();
      } else if (layout == null || layout.canShowRightPanel) {
        // Only where there is a column for the preference to govern. The
        // mask and crop tools have none, and the comparator's appears only
        // with its metadata switch on: there the key used to fall through to
        // here and flip a *persisted* preference nothing on screen reflects,
        // so the next visit to the gallery found its parameter column gone
        // with no press to blame it on. Same judgement the toolbar's `tune`
        // button already makes — `canShowRightPanel` is what it asks.
        appState.setConfigPanelExpanded(!appState.isConfigPanelExpanded);
      }
      return KeyEventResult.handled;
    }

    final tool = AppShortcuts.workbenchToolIndexFor(event);
    if (tool >= 0) {
      // Index 0 is 画廊, and 画廊 is two tabs. The strip's item has always
      // returned to whichever of image and video was open last, so the key
      // that stands for it must too: jumping to `image` outright dropped a
      // video session back into image mode — the mode segment flipped and
      // the video parameters went with it — for pressing "go to the gallery".
      appState.setWorkbenchTab(tool == 0 ? _lastGalleryTab : tool);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isNarrow = Responsive.isNarrow(context);

    // Determine content based on active tab
    Widget centerContent;
    Widget leftPanel = const UnifiedSidebar();
    bool showLeftPanel = appState.isSidebarExpanded;
    bool showRightPanel = !isNarrow;

    // Bare over the window backdrop unless a tab asks otherwise — see
    // [WorkbenchLayout.centerGround].
    Color? centerGround;

    // A tool tab's own controls, which live in the floating toolbar.
    Widget? toolControls;
    double toolControlsWidth = 0;

    switch (appState.workbenchTabIndex) {
      case WorkbenchTab.image: // Image Processing
        // The gallery scrolls under the floating toolbar and above the
        // selection bar (`A1 · 1a`), so it takes the whole column.
        centerContent = const Gallery();
        showRightPanel = !isNarrow; // Only show on desktop by default
      case WorkbenchTab.comparator: // Comparator
        // `A5`: the tool's controls sit in the glass bar's slot, so the images
        // take the whole column below it.
        centerContent = const ComparatorView();
        toolControls = const ComparatorToolbar();
        toolControlsWidth = ComparatorToolbar.preferredWidth(context);
        // The toolbar's metadata button switches this on desktop; on narrow
        // the panel is a drawer the same button opens instead.
        showRightPanel = !isNarrow && context.watch<WorkbenchUIState>().comparatorShowMetadata;
        showLeftPanel = false; // Auto-hide sidebar
      case WorkbenchTab.mask: // Mask Editor
        // `A6`: the brush, the colours and the saves sit in the glass bar's
        // slot, so the canvas takes the whole column below it.
        toolControls = MaskEditorToolbar(
          onUndo: _handleMaskUndo,
          onClear: _handleMaskClear,
          onSave: () => _handleMaskSave(selectAfterSave: false),
          onSaveMask: () => _handleMaskSave(binary: true, selectAfterSave: false),
          onColorChanged: (c) => setState(() => _maskSelectedColor = c),
          onBrushSizeChanged: (s) => setState(() => _maskBrushSize = s),
          onOpacityChanged: (o) => setState(() => _maskOpacity = o),
          onToggleBinary: () => setState(() => _maskIsBinaryMode = !_maskIsBinaryMode),
          selectedColor: _maskSelectedColor,
          brushSize: _maskBrushSize,
          opacity: _maskOpacity,
          isBinaryMode: _maskIsBinaryMode,
          hasPaths: _maskPaths.isNotEmpty,
        );
        toolControlsWidth = MaskEditorToolbar.preferredWidth(context);
        centerContent = MaskEditorView(
          paths: _maskPaths,
          revision: _maskRevision,
          selectedColor: _maskSelectedColor.withValues(alpha: _maskOpacity),
          brushSize: _maskBrushSize,
          isBinaryMode: _maskIsBinaryMode,
          repaintKey: _maskRepaintKey,
          mousePosition: _maskMouse,
          // No setState: the canvas listens to the notifier. This is the
          // callback that fires on every mouse move.
          onHover: (pos) => _maskMouse.value = pos,
          onPanStart: (pos) {
            _maskPaths.add(
              DrawingPath(
                points: [pos],
                color: _maskSelectedColor.withValues(alpha: _maskOpacity),
                strokeWidth: _maskBrushSize,
              ),
            );
            _maskRevision.value++;
            // Once per stroke, for the toolbar's `hasPaths`.
            setState(() {});
          },
          // Also no setState: a stroke is a drag, so this runs at
          // pointer rate for as long as the button is held.
          onPanUpdate: (pos) {
            _maskPaths.last.points.add(pos);
            _maskRevision.value++;
            _maskMouse.value = pos;
          },
        );
        showRightPanel = false;
        showLeftPanel = false;
      case WorkbenchTab.crop: // Crop & Resize
        // `A4`: the tool's controls sit in the glass bar's slot, so the canvas
        // takes the whole column below it.
        centerContent = const CropResizeView();
        toolControls = const CropResizeToolbar();
        toolControlsWidth = CropResizeToolbar.preferredWidth(context);
        showRightPanel = false;
        showLeftPanel = false;
      case WorkbenchTab.assistant: // Prompt Optimizer
        centerContent = _buildAssistantChat();
        // `10h` gives this column to the knowledge tree in maintenance mode
        // (`A3d 4e`: beside the references, not instead of them);
        // [OptimizerLeftPanel] owns that choice so the screen still hands the
        // layout one widget rather than rebuilding the decision.
        // The assistant's header lives in the floating glass toolbar
        // (`A3a 1a`), fed by the same session and queue the chat reads.
        toolControls = _buildAssistantToolControls();
        {
          final wuiNow = context.read<WorkbenchUIState>();
          final l10nNow = AppLocalizations.of(context)!;
          toolControlsWidth = PromptOptimizerToolbar.preferredWidth(
            context,
            // Selected, not read: the label names the preset, and picking
            // another one has to re-measure the slot it is drawn in.
            modeLabel: context.select<WorkbenchUIState, String>(
              (w) => _assistantBadgeLabel(l10nNow, w),
            ),
            pendingKbEdits: PromptOptimizerAgent.pendingKbEdits(wuiNow.optimizerSession).length,
          );
        }
        leftPanel = OptimizerLeftPanel(kbPath: _kbPath);
        showRightPanel = !isNarrow;
        // Reference images on the left, behind the toolbar's sidebar toggle
        // like the gallery's folders.
        showLeftPanel = appState.isSidebarExpanded;
        // The one centre column the spec gives a ground of its own: `10g`
        // draws the chat column `#F5F7FD`, a recess between the `#FAFBFF`
        // panels either side. Every other tab leaves the column bare.
        centerGround = Theme.of(context).colorScheme.surface;
      case WorkbenchTab.video: // Video Generation
        // The gallery with the last result's player over its bottom edge,
        // padded so the grid's last row clears it (`A2 · 1a`).
        centerContent = const VideoGalleryArea();
        showRightPanel = !isNarrow;
        showLeftPanel = appState.isSidebarExpanded;
      case WorkbenchTab.imageProcessing:
        centerContent = ImageProcessingWorkspace(
          state: appState.imageProcessingState,
          models: appState.imageProcessingModels,
          visionModels: appState.characterVisionModels,
        );
        showRightPanel = false;
        showLeftPanel = false;
      default:
        centerContent = Center(child: Text(AppLocalizations.of(context)!.comingSoon));
        showRightPanel = false;
        showLeftPanel = false;
    }

    final tab = appState.workbenchTabIndex;
    final isGalleryTab = WorkbenchTab.isGallery(tab);
    // Derived, not decided: the last gallery tab is whatever the tab index
    // last was while it was a gallery. Every tab change arrives through
    // `AppState`, which this build listens to, so this cannot fall behind.
    if (isGalleryTab) _lastGalleryTab = tab;
    // `A1` spec: on a phone the FAB gives way to the selection bar.
    //
    // Read behind the width check, and `&&` short-circuits, so on a desktop
    // window the dependency is never registered. It used to be: a screen that
    // does not draw a FAB at all rebuilt itself entirely — both panels, the
    // toolbar, the config panel and every visible card — whenever a selection
    // crossed between empty and not. `isNarrow` rather than `isMobile`
    // because WorkbenchLayout switches to the phone form on *content* width,
    // which trails the window by the width of the rail.
    final hasSelection =
        isNarrow && context.select<GalleryState, bool>((g) => g.selectedImages.isNotEmpty);

    // Context-aware FAB icon for mobile (null = no FAB for that tab)
    final IconData? fabIcon = switch (tab) {
      WorkbenchTab.image || WorkbenchTab.video => hasSelection ? null : Icons.tune,
      WorkbenchTab.comparator => Icons.info_outline,
      WorkbenchTab.assistant => Icons.auto_awesome_outlined,
      _ => null,
    };

    final l10n = AppLocalizations.of(context)!;

    return WorkbenchLayout(
      toolbarBuilder: (phone) => WorkbenchGlassToolbar(
        tabController: _tabController,
        phone: phone,
        galleryTarget: _lastGalleryTab,
        toolControls: toolControls,
        toolControlsWidth: toolControlsWidth,
      ),
      centerOverlay: tab == WorkbenchTab.video
          ? const VideoTabSelectionBar()
          : (isGalleryTab ? const GallerySelectionBar() : null),
      centerScrollsUnderToolbar: isGalleryTab,
      hasLeftPanel:
          tab == WorkbenchTab.image || tab == WorkbenchTab.video || tab == WorkbenchTab.assistant,
      hasRightPanel:
          tab != WorkbenchTab.mask &&
          tab != WorkbenchTab.crop &&
          tab != WorkbenchTab.imageProcessing,
      rightPanelTitle: isGalleryTab ? l10n.wbGenerationConfig : null,
      leftPanel: leftPanel,
      centerContent: centerContent,
      centerGround: centerGround,
      // Const where there is no controller to thread, which is both places the
      // layout draws the panel inline or in its drawer. This builder is
      // re-invoked from `_WorkbenchLayoutState.build` — so on every splitter
      // drag frame, and on every `AppState` notification through the enclosing
      // build — and a freshly allocated widget always forces the child to
      // rebuild, because `Widget` has no `==` and `Element.updateChild` can
      // only skip when the two are identical. A canonicalised const instance
      // is identical, so the panels' own `context.select` calls decide when
      // they rebuild instead of being overruled from above. `leftPanel` above
      // is const for the same reason.
      rightPanelBuilder: (scrollController) {
        switch (appState.workbenchTabIndex) {
          case WorkbenchTab.image:
            return scrollController == null
                ? const WorkbenchConfigPanel()
                : WorkbenchConfigPanel(scrollController: scrollController);
          case WorkbenchTab.comparator:
            return scrollController == null
                ? const MetadataInspector()
                : MetadataInspector(scrollController: scrollController);
          case WorkbenchTab.assistant:
            // Two listeners, both needed. The Consumer catches the picker
            // and mode changes: the enclosing build reads WorkbenchUIState
            // with listen: false, so without it nothing rebuilds this panel
            // when a segment is tapped — and a mode switch installs a *new*
            // session object, so the inner builder has to be re-created
            // against it. The ListenableBuilder catches what moves during a
            // turn: the cited files and the context usage.
            return _buildAssistantConfigPanel(scrollController, appState);
          case WorkbenchTab.video:
            // Const on the inline path, like cases 0 and 1 — see the note
            // above this builder. A freshly allocated widget is never
            // identical to the last one, so returning one unconditionally
            // forced the whole panel to rebuild on every splitter-drag frame
            // and every AppState notification.
            return scrollController == null
                ? const VideoConfigPanel()
                : VideoConfigPanel(scrollController: scrollController);
          default:
            return const SizedBox.shrink();
        }
      },
      bottomPanel: const AppRunConsole(onExpand: showTaskQueueSheet),
      onKeyEvent: _handleKeys,
      showLeftPanel: showLeftPanel,
      showRightPanel: showRightPanel && appState.isConfigPanelExpanded,
      // Without the preference: whether this tab has a parameter column to
      // offer back at all. The toolbar's `tune` button reads it so it does
      // not appear on the mask and crop tools, which have none.
      rightPanelAvailable: showRightPanel,
      fabIcon: fabIcon,
    );
  }
}
