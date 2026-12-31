// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get fileBrowser => '文件浏览器';

  @override
  String get rename => '重命名';

  @override
  String get renameFile => '重命名文件';

  @override
  String get newFilename => '新文件名';

  @override
  String get renameSuccess => '重命名成功';

  @override
  String renameFailed(String error) {
    return '重命名失败: $error';
  }

  @override
  String get renameHintKeys => 'Enter 确认 · Esc 取消';

  @override
  String get renameExtensionLocked => '扩展名';

  @override
  String get renameExtensionUnlock => '解锁以修改扩展名';

  @override
  String get renameExtensionRelock => '锁定扩展名';

  @override
  String renameConflict(String name) {
    return '该文件夹已有 $name';
  }

  @override
  String renameTooLong(int max) {
    return '名称超过 $max 个字符';
  }

  @override
  String get fileAlreadyExists => '同名文件已存在';

  @override
  String get noFilesFound => '未找到文件';

  @override
  String get sortBy => '排序方式';

  @override
  String get sortName => '文件名';

  @override
  String get sortDate => '修改时间';

  @override
  String get sortType => '文件类型';

  @override
  String get sortAsc => '升序';

  @override
  String get sortDesc => '降序';

  @override
  String get catAll => '全部';

  @override
  String get catImages => '图片';

  @override
  String get catVideos => '视频';

  @override
  String get catAudio => '音频';

  @override
  String get catText => '文本';

  @override
  String get catOthers => '其他';

  @override
  String get openWithSystemDefault => '使用系统默认程序打开';

  @override
  String get aiBatchRename => 'AI 批量重命名';

  @override
  String get generateSuggestions => '生成建议';

  @override
  String get searchFilesHint => '搜索文件名…';

  @override
  String get deselectAllDirectories => '取消全部目录选择';

  @override
  String get aiRenameInstructionsHint => '例如：保留原扩展名、转换为拼音…';

  @override
  String get noTemplateSelected => '未选择模板';

  @override
  String get selectTemplateFirst => '请先选择一个重命名模板。';

  @override
  String get addToSelection => '添加到选中列表';

  @override
  String get removeFromSelection => '从选中列表移除';

  @override
  String imagesSelected(int count) {
    return '已选 $count 项';
  }

  @override
  String get featureLimitedOnMobile => '功能受限于移动端';

  @override
  String get fileBrowserDesktopOnlyDesc => '由于操作系统沙盒限制，高级文件浏览器和批量重命名功能仅在桌面版本上可用。';

  @override
  String get fileBrowseriOSHint => '请使用系统文件 App 来管理您的生成图像。';

  @override
  String get fileBrowserAndroidHint => '请使用设备的文件管理器来整理文件。';

  @override
  String get stagingArea => '暂存区';

  @override
  String get addToStaging => '加入暂存区';

  @override
  String get removeFromStaging => '从暂存区移除';

  @override
  String get stagedBadge => '已暂存';

  @override
  String get clearStaging => '清空';

  @override
  String get stagingEmptyTitle => '暂存区是空的';

  @override
  String get stagingEmptyDesc => '选中文件后点「加入暂存区」，把要搬运的文件先记在这里 —— 只做标记，不移动任何文件。切换目录、筛选或重启应用都不会丢。';

  @override
  String get stagingTarget => '目标目录';

  @override
  String get stagingNoTarget => '未指定';

  @override
  String get stagingTargetHint => '在左栏勾选要浏览的文件夹，它就会成为目标目录；也可以在文件夹上右键「移动 / 复制到此」，或把文件直接拖到文件夹上。';

  @override
  String stagingRestored(int count) {
    return '已从上次会话恢复 $count 项';
  }

  @override
  String get stagingSameAsTarget => '与目标相同 · 执行时跳过';

  @override
  String get stagingMissing => '已失效';

  @override
  String stagingClearMissing(int count) {
    return '清理失效项 ($count)';
  }

  @override
  String get moveHere => '移动到此';

  @override
  String get copyHere => '复制到此';

  @override
  String moveCountHere(int count) {
    return '移动 $count 项到此';
  }

  @override
  String copyCountHere(int count) {
    return '复制 $count 项到此';
  }

  @override
  String stagingItemsCount(int count) {
    return '$count 项';
  }

  @override
  String stagingMissingCount(int count) {
    return '$count 项失效';
  }

  @override
  String stagingAtTargetCount(int count) {
    return '$count 项已在目标目录（将跳过）';
  }

  @override
  String get onlyThisDirectory => '仅看此目录';

  @override
  String get pasteNoDestination => '请先指定目标目录';

  @override
  String get pasteDestinationGone => '目标目录已不存在';

  @override
  String get pasteNothingToDo => '没有可搬运的文件';

  @override
  String get conflictsTitle => '同名冲突';

  @override
  String get conflictSkip => '跳过';

  @override
  String get conflictOverwrite => '覆盖';

  @override
  String get conflictRename => '自动改名';

  @override
  String get conflictReasonExists => '目标目录中已存在';

  @override
  String get conflictReasonDuplicate => '另一个暂存文件同名';

  @override
  String get conflictReasonSameLocation => '已在此目录中';

  @override
  String get conflictReasonMissing => '源文件已不存在';

  @override
  String pasteProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String get pasteCancelledTitle => '搬运已取消';

  @override
  String pasteSucceededCount(int count) {
    return '成功 $count 项';
  }

  @override
  String pasteSkippedCount(int count) {
    return '跳过 $count 项';
  }

  @override
  String pasteFailedCount(int count) {
    return '失败 $count 项';
  }

  @override
  String renameSubtitleFiles(int files, int dirs) {
    return '$files 个文件 · 来自 $dirs 个目录';
  }

  @override
  String get renameSectionModel => '模型';

  @override
  String get renameSectionTemplate => '命名模板';

  @override
  String get renameSectionInstructions => '补充指令';

  @override
  String renameBatchEstimate(int files, int size, int batches) {
    return '$files 个文件 · 每批 $size · 预计 $batches 批';
  }

  @override
  String get renameStopGenerating => '中断生成';

  @override
  String get renameRegenerate => '重新生成';

  @override
  String get renameFilterAll => '全部';

  @override
  String get renameFilterConflicts => '冲突';

  @override
  String get renameFilterSkipped => '已跳过';

  @override
  String get renameNextConflict => '下一个冲突';

  @override
  String get renameEmptyTitle => '还没有建议';

  @override
  String renameEmptyDesc(int files, int batches, int size) {
    return '在左侧选好模型与命名模板后点「生成建议」。$files 个文件将按每批 $size 个分 $batches 批提交，生成过程中即可开始逐项审阅。';
  }

  @override
  String get renameGenerating => '正在生成建议';

  @override
  String renameBatchProgress(int batch, int total, int done, int files) {
    return '第 $batch / $total 批 · 已产出 $done / $files 条';
  }

  @override
  String get renameStop => '中断';

  @override
  String renameProducedHint(int count) {
    return '已产出 $count 条 · 生成完成前可先审阅，不能应用';
  }

  @override
  String renameSuggestionsCount(int count) {
    return '$count 条建议';
  }

  @override
  String renameSkippedCount(int count) {
    return '已跳过 $count';
  }

  @override
  String renameConflictsPending(int count) {
    return '$count 个冲突待处理 · 未决冲突不会被应用';
  }

  @override
  String renameApplyCount(int count) {
    return '应用 $count 项重命名';
  }

  @override
  String renameApplyShort(int count) {
    return '应用 $count 项';
  }

  @override
  String get renameDuplicateBadge => '重名';

  @override
  String get renameSkippedBadge => '已跳过';

  @override
  String get renameRenamedBadge => '已改名';

  @override
  String get renameActionSkip => '跳过';

  @override
  String get renameActionEdit => '就地改名';

  @override
  String get renameActionUndo => '撤销跳过';

  @override
  String get renameConflictAutoRename => '改名';

  @override
  String get renameOverwriteDuplicateHint => '这个名字是列表里另一行要用的——磁盘上还没有这个文件，没有东西可覆盖。请给其中一行改名或跳过。';

  @override
  String get renameNoModelsTitle => '没有可用的语言模型';

  @override
  String get renameNoModelsDesc => '批量重命名需要一个对话模型来阅读图片并生成名字。请先在「模型与渠道」里配置至少一个可用渠道。';

  @override
  String get renameGoToSettings => '前往设置';

  @override
  String renameBatchFailedDesc(int kept, int missing) {
    return '已产出的 $kept 条建议已保留，未生成的 $missing 个文件可单独重试';
  }

  @override
  String get renameRetryBatch => '重试此批';

  @override
  String get renameEditConfig => '编辑配置';

  @override
  String get renameTemplateLabel => '模板';

  @override
  String pasteMovingCount(int count) {
    return '正在移动 $count 项';
  }

  @override
  String pasteCopyingCount(int count) {
    return '正在复制 $count 项';
  }

  @override
  String pasteRoute(String from_, String to) {
    return '$from_ → $to';
  }

  @override
  String get pasteCrossVolumeTag => '跨磁盘';

  @override
  String pasteCurrentFile(String name) {
    return '正在复制 $name';
  }

  @override
  String get pasteRollbackNote => '跨磁盘移动按「复制 + 删除」执行；取消时正在复制中的那份副本会被删除，其源文件保持不动。';

  @override
  String get pasteRunInBackground => '后台运行';

  @override
  String get pasteMoveDone => '移动完成';

  @override
  String get pasteCopyDone => '复制完成';

  @override
  String pasteElapsed(int count, String time) {
    return '$count 项 · 用时 $time';
  }

  @override
  String get pasteStatSucceeded => '成功';

  @override
  String get pasteStatSkipped => '跳过（与目标相同）';

  @override
  String get pasteStatFailed => '失败';

  @override
  String get pasteRetry => '重试';

  @override
  String pasteKeptInStaging(int kept, int moved) {
    return '失败与跳过的 $kept 项仍保留在暂存区，成功的 $moved 项已自动移出。';
  }

  @override
  String get pasteExportLog => '导出日志';

  @override
  String pasteLogSaved(String path) {
    return '日志已保存到 $path';
  }

  @override
  String conflictsSubtitle(int count, int total, String folder) {
    return '$count / $total 项与目标 $folder 重名';
  }

  @override
  String get conflictsIntro => '逐项选择处理方式；也可以勾选下方「对剩余项应用」。';

  @override
  String get conflictPending => '待定';

  @override
  String get conflictOverwriteWarning => '目标文件将被替换，不可撤销';

  @override
  String conflictApplyRestCount(int count) {
    return '对剩余 $count 项应用同一选择';
  }

  @override
  String get conflictApplyAndContinue => '应用并继续';

  @override
  String get showInSystem => '在系统中显示';

  @override
  String get newSubfolder => '新建子文件夹';

  @override
  String get newFolderDefaultName => '新建文件夹';

  @override
  String get moveFolderTo => '移动到…';

  @override
  String get rootCannotMove => '根目录不能移动';

  @override
  String get deleteFolderTitle => '删除文件夹？';

  @override
  String get trashFolderTitle => '移到回收站？';

  @override
  String get deleteFolderEmptyDesc => '这个文件夹是空的，删除后无法撤销。';

  @override
  String get trashFolderEmptyDesc => '这个文件夹是空的，删除后可从系统回收站找回。';

  @override
  String get deleteIrreversibleNote => '此操作无法撤销';

  @override
  String get trashRestorableNote => '可从系统回收站找回';

  @override
  String get inventorySubfolders => '子文件夹';

  @override
  String get inventoryFiles => '文件';

  @override
  String get inventorySize => '大小';

  @override
  String get inventoryCounting => '正在盘点…';

  @override
  String deleteFolderCount(int count) {
    return '删除 $count 项';
  }

  @override
  String trashFolderCount(int count) {
    return '移到回收站 · $count 项';
  }

  @override
  String get trashFileTitle => '移到回收站？';

  @override
  String trashFilesTitle(int count) {
    return '将 $count 个文件移到回收站？';
  }

  @override
  String get deleteFileTitle => '永久删除？';

  @override
  String deleteFilesTitle(int count) {
    return '永久删除 $count 个文件？';
  }

  @override
  String deleteFromFolders(int count) {
    return '来自 $count 个文件夹';
  }

  @override
  String deleteMoreFiles(int count) {
    return '还有 $count 个';
  }

  @override
  String deleteTotalSize(String size) {
    return '共 $size';
  }

  @override
  String trashFileCount(int count) {
    return '移到回收站 · $count 个';
  }

  @override
  String deleteFileCount(int count) {
    return '永久删除 $count 个';
  }

  @override
  String deleteFiles(int count) {
    return '删除 $count 个文件';
  }

  @override
  String fileTrashed(String name) {
    return '已将 $name 移到回收站';
  }

  @override
  String filesTrashed(int count) {
    return '已将 $count 个文件移到回收站';
  }

  @override
  String fileDeleted(String name) {
    return '已删除 $name';
  }

  @override
  String filesDeleted(int count) {
    return '已删除 $count 个文件';
  }

  @override
  String filesDeletePartial(int done, int failed, String error) {
    return '已删除 $done 个，$failed 个失败：$error';
  }

  @override
  String get folderNameEmpty => '名称不能为空';

  @override
  String folderNameIllegalChars(String chars) {
    return '名称不能包含 $chars';
  }

  @override
  String get folderNameReserved => '这是系统保留名';

  @override
  String get folderNameExists => '已有同名文件夹';

  @override
  String get folderPathRegistered => '该路径已在列表中';

  @override
  String get moveFolderIntoSelf => '文件夹不能移动到自身内部';

  @override
  String get moveFolderSameParent => '文件夹已在该位置';

  @override
  String get moveFolderTargetExists => '目标位置已有同名项';

  @override
  String dragMoveFolderHint(String name) {
    return '移动「$name」';
  }

  @override
  String dragCopyFolderHint(String name) {
    return '复制「$name」';
  }

  @override
  String folderMovingTitle(String name) {
    return '正在移动文件夹 $name';
  }

  @override
  String folderCopyingTitle(String name) {
    return '正在复制文件夹 $name';
  }

  @override
  String folderTransferItems(int count) {
    return '$count 项';
  }

  @override
  String get folderMoveCrossVolumeNote => '不同磁盘 · 先复制再删除，源目录会在全部到达后才移除，取消不会丢失任何内容。';

  @override
  String get folderMoveCancelledTitle => '已取消移动';

  @override
  String get folderCopyCancelledTitle => '已取消复制';

  @override
  String folderTransferStoppedAt(int done, int total) {
    return '在 $done / $total 项处停止';
  }

  @override
  String get folderMoveStatCopied => '已复制到目标';

  @override
  String get folderMoveStatPending => '未开始';

  @override
  String get folderMoveStatSourceKept => '源目录保留';

  @override
  String get folderMoveCancelledDesc => '源目录完整保留，未删除任何文件。已复制到目标的项保留在目标位置，可稍后重新拖动，同名项会逐项处理。';

  @override
  String get showDestinationInSystem => '在系统中显示目标';

  @override
  String get gotIt => '知道了';

  @override
  String folderCreated(String name) {
    return '已创建 $name';
  }

  @override
  String folderRenamed(String name) {
    return '已重命名为 $name';
  }

  @override
  String folderDeleted(String name) {
    return '已删除 $name';
  }

  @override
  String folderTrashed(String name) {
    return '已将 $name 移到回收站';
  }

  @override
  String folderMoved(String name, String target) {
    return '已移动 $name 到 $target';
  }

  @override
  String folderCopied(String name, String target) {
    return '已复制 $name 到 $target';
  }

  @override
  String folderOpFailed(String error) {
    return '操作失败：$error';
  }

  @override
  String get browserViewGrid => '网格';

  @override
  String get browserViewList => '列表';

  @override
  String get browserSearchEscHint => 'Esc 清空';

  @override
  String get browserNoFilesHint => '换一个筛选或清空搜索';

  @override
  String browserFoldersCount(int count) {
    return '$count 个文件夹';
  }

  @override
  String browserScanningCount(int count) {
    return '正在扫描 $count 个文件…';
  }

  @override
  String get browserDragFootnote => '拖到文件夹上 = 移动 · 按住 Ctrl 改为复制';

  @override
  String get stagingDropHint => '拖文件到左列文件夹 = 加入暂存';

  @override
  String renameBatchFailedTitle(int batch) {
    return '第 $batch 批失败';
  }

  @override
  String get conflictIncoming => '写入';

  @override
  String get conflictAlreadyThere => '已存在';

  @override
  String conflictUndecidedCount(int count) {
    return '$count 项未决定';
  }

  @override
  String get browserGroupByFolder => '按文件夹分组';

  @override
  String get browserGroupByFolderHint => '勾选 2 个以上目录时生效；开启后按组内排序';

  @override
  String get appTitle => 'Joycai Image AI 工具集';

  @override
  String get save => '保存';

  @override
  String get update => '更新';

  @override
  String get cancel => '取消';

  @override
  String get close => '关闭';

  @override
  String get minimizeWindow => '最小化';

  @override
  String get maximizeWindow => '最大化';

  @override
  String get restoreWindow => '向下还原';

  @override
  String get closeWindow => '关闭';

  @override
  String get expandEditor => '放大编辑';

  @override
  String get collapseEditor => '收起';

  @override
  String get editorSplitView => '分栏';

  @override
  String get editorSourceText => '源文本';

  @override
  String get editorOriginal => '原文';

  @override
  String get editorCopyAll => '复制全文';

  @override
  String get editorCopied => '已复制';

  @override
  String get editorReadOnly => '只读';

  @override
  String get editorDone => '完成';

  @override
  String editorCount(int chars, int lines) {
    return '$chars 字 · $lines 行';
  }

  @override
  String get editorKeyHint => 'Esc 收起 · Tab 缩进';

  @override
  String get back => '返回';

  @override
  String get next => '下一步';

  @override
  String get finish => '完成';

  @override
  String get exit => '退出';

  @override
  String get add => '添加';

  @override
  String get edit => '编辑';

  @override
  String get delete => '删除';

  @override
  String get remove => '移除';

  @override
  String get clear => '清空';

  @override
  String get refresh => '刷新';

  @override
  String get preview => '预览';

  @override
  String get share => '分享';

  @override
  String get status => '状态';

  @override
  String get started => '开始时间';

  @override
  String get finished => '结束时间';

  @override
  String get config => '配置';

  @override
  String get logs => '日志';

  @override
  String get copy => '复制';

  @override
  String get copyFilename => '复制文件名';

  @override
  String get openInFolder => '在文件夹中打开';

  @override
  String get openInPreview => '在预览中打开';

  @override
  String copiedToClipboard(String text) {
    return '已复制: $text';
  }

  @override
  String copiedFilenames(int count) {
    return '已复制 $count 个文件名';
  }

  @override
  String selectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String shareFiles(int count) {
    return '分享选中的项 ($count)';
  }

  @override
  String get comingSoon => '敬请期待';

  @override
  String get viewAll => '查看全部';

  @override
  String get white => '白色';

  @override
  String get black => '黑色';

  @override
  String get red => '红色';

  @override
  String get green => '绿色';

  @override
  String get refine => '优化';

  @override
  String get apply => '应用';

  @override
  String get metadata => '元数据';

  @override
  String get filterPrompts => '过滤提示词...';

  @override
  String shareFailed(String error) {
    return '分享失败: $error';
  }

  @override
  String get more => '更多';

  @override
  String get confirm => '确认';

  @override
  String get moreSheetDesktopOnlyNote => '文件浏览器与图片下载器仅在桌面 / 平板提供。';

  @override
  String get consoleIdle => '空闲';

  @override
  String consoleFailedCount(int count) {
    return '$count 个失败';
  }

  @override
  String get logSearchHint => '筛选日志…';

  @override
  String get logLevelError => '错误';

  @override
  String get logLevelRunning => '运行';

  @override
  String get logLevelSuccess => '成功';

  @override
  String get goToSettings => '去设置';

  @override
  String get actionImport => '导入';

  @override
  String get actionExport => '导出';

  @override
  String get actionOpen => '打开';

  @override
  String get actionClear => '清理';

  @override
  String get actionRun => '运行';

  @override
  String get actionChange => '更改';

  @override
  String get experimental => '实验性';

  @override
  String dropAtPosition(int position) {
    return '放到第 $position 位';
  }

  @override
  String get dropAtEnd => '放到最后';

  @override
  String reorderPositionOf(int position, int count) {
    return '第 $position 位，共 $count 位';
  }

  @override
  String get reorderOffFiltered => '列表已筛选，暂时不能拖动排序；用行尾菜单的「上移 / 下移」';

  @override
  String get dragKeepToScroll => '继续拖动以滚动';

  @override
  String get dropRelease => '松手放入';

  @override
  String get dropFirstFrame => '拖入首帧';

  @override
  String get dropLastFrame => '拖入尾帧';

  @override
  String get dropSetAsFirstFrame => '已放入首帧';

  @override
  String get dropSetAsLastFrame => '已放入尾帧';

  @override
  String dropAddedToReferences(int count, int max) {
    return '已加入参考图 · $count / $max';
  }

  @override
  String get dropImagesOnly => '只接受图片';

  @override
  String dropReferenceLimit(int count) {
    return '参考图最多 $count 张';
  }

  @override
  String get galleryDropSystemHint => '也可以从系统窗口拖文件进来';

  @override
  String dropMoveTo(String name) {
    return '移动到 $name';
  }

  @override
  String dropCopyTo(String name) {
    return '复制到 $name';
  }

  @override
  String dropCopyItemsTo(int count, String name) {
    return '复制 $count 项到 $name';
  }

  @override
  String dragMoveItems(int count) {
    return '移动 $count 项';
  }

  @override
  String dragCopyItems(int count) {
    return '复制 $count 项';
  }

  @override
  String get dropRejectIntoItself => '不能移动到它自己的子文件夹里';

  @override
  String get dropRejectSameFolder => '已经在这个文件夹里';

  @override
  String get dropRejectRoot => '根目录不能接收文件';

  @override
  String get dropRejectReadOnly => '这个文件夹是只读的';

  @override
  String dropAddedToReferencesUnlimited(int count) {
    return '已加入参考图 · $count';
  }

  @override
  String get dropReplacesFrame => '替换当前帧';

  @override
  String get dropRejectNameTaken => '这里已有同名文件夹';

  @override
  String get browserDragFootnoteMac => '拖到文件夹上 = 移动 · 按住 ⌥ 改为复制';

  @override
  String get folderOutlineLabel => '目录导航';

  @override
  String get folderOutlineShowOnly => '只看这个文件夹';

  @override
  String get folderOutlineRemove => '从视图移除';

  @override
  String get folderOutlineReveal => '在目录树中定位';

  @override
  String get folderOutlineReauthorize => '重新授权';

  @override
  String folderOutlineFilesCount(int count) {
    return '$count 个文件';
  }

  @override
  String get resizePane => '调整面板大小';

  @override
  String get moveDividerLeft => '向左移动分隔条';

  @override
  String get moveDividerRight => '向右移动分隔条';

  @override
  String get moveDividerUp => '向上移动分隔条';

  @override
  String get moveDividerDown => '向下移动分隔条';

  @override
  String get downloader => '下载器';

  @override
  String get imageDownloader => '图像下载器';

  @override
  String get url => '地址';

  @override
  String get prefix => '前缀';

  @override
  String get websiteUrl => '网站地址';

  @override
  String get websiteUrlHint => 'https://example.com';

  @override
  String get whatToFind => '寻找什么？';

  @override
  String get whatToFindHint => '例如：所有商品详情图';

  @override
  String get analysisModel => '分析模型';

  @override
  String get advancedOptions => '高级选项';

  @override
  String get analyzing => '正在分析...';

  @override
  String get urlRequired => '请输入有效的网站 URL。';

  @override
  String get requirementRequired => '请输入您想要查找的图片描述（需求）。';

  @override
  String get manualHtmlRequired => '手动模式下请先粘贴 HTML 内容。';

  @override
  String get findImages => '寻找图像';

  @override
  String get noImagesDiscovered => '尚未发现图像。';

  @override
  String get addToQueue => '添加到下载队列';

  @override
  String addedToQueue(int count) {
    return '已将 $count 张图像添加到下载队列。';
  }

  @override
  String get setOutputDirFirst => '请先在设置中设置输出目录。';

  @override
  String get cookiesHint => 'Cookie (原始或 Netscape 格式)';

  @override
  String get selectImagesToDownload => '选择要下载的图像';

  @override
  String get importCookieFile => '导入 Cookie 文件';

  @override
  String get cookieFileInvalid => '不支持的 Cookie 文件格式。请使用 Netscape 格式或原始文本。';

  @override
  String cookieImportSuccess(int count) {
    return '成功导入 $count 条 Cookie。';
  }

  @override
  String get saveOriginHtml => '保存原始 HTML';

  @override
  String htmlSavedTo(String path) {
    return 'HTML 已保存至: $path';
  }

  @override
  String get manualHtmlMode => '手动 HTML 模式';

  @override
  String get cookieHistory => 'Cookie 历史';

  @override
  String get noCookieHistory => '未保存 Cookie 历史';

  @override
  String get pasteFromClipboard => '从剪贴板粘贴';

  @override
  String get openRawImage => '打开原始图像';

  @override
  String downloaderFoundSelected(int found, int selected) {
    return '发现 $found 张 · 已选 $selected 张';
  }

  @override
  String get guideStep1Title => '1 · 输入网址';

  @override
  String get guideStep1Desc => '粘贴图库或文章页面链接';

  @override
  String get guideStep2Title => '2 · 描述需求';

  @override
  String get guideStep2Desc => '告诉 AI 要寻找的图像';

  @override
  String get guideStep3Title => '3 · 挑选下载';

  @override
  String get guideStep3Desc => '批量选择并加入任务队列';

  @override
  String get copyLogs => '复制日志';

  @override
  String downloaderFoundCount(int count) {
    return '找到 $count 张';
  }

  @override
  String get downloaderAdvancedSubtitle => '只对这一屏的下载生效';

  @override
  String get copyImageUrl => '复制图片地址';

  @override
  String get manualHtmlEmptyTitle => '还没有粘贴 HTML';

  @override
  String get manualHtmlEmptyDesc => '在浏览器里「查看源代码」全选复制，然后点上面的粘贴。';

  @override
  String get cookieHistoryUse => '使用';

  @override
  String get cookieRetention => '记住 Cookie';

  @override
  String get cookieRetentionOff => '不记住';

  @override
  String get cookieRetentionWeek => '7 天';

  @override
  String get cookieRetentionMonth => '30 天';

  @override
  String get cookieRetentionForever => '直到清除';

  @override
  String get cookieRetentionNote => '以明文保存在本机，不会写入备份。选「不记住」会立即清除已记住的。';

  @override
  String get cookieHistoryForget => '移除';

  @override
  String get cookieHistoryClearAll => '全部清除';

  @override
  String cookieHistoryPairs(int count) {
    return '$count 对';
  }

  @override
  String get cookieHistoryEmptyDesc => '粘贴过的 Cookie 会记在这里，方便下次同一站点复用。';

  @override
  String get generationAudio => '音频';

  @override
  String get generationInvalidParameter => '此设置已不再有效，请选择支持的值。';

  @override
  String get generationUnsupportedLastFrame => '此请求不支持尾帧，请移除后继续。';

  @override
  String get generationMissingFirstFrame => '使用尾帧前请先添加首帧。';

  @override
  String get generationConflictingMedia => '请选择首尾帧或参考素材，移除冲突的输入。';

  @override
  String get generationSingleSource => '此模式需要且只能使用一张源图。';

  @override
  String get generationUpscaleSource => '放大需要至少一张原图。';

  @override
  String get generationUpscaleRatioLocked => '放大保持原图宽高比，只需选择目标分辨率。';

  @override
  String get generationMediaLimit => '此请求的输入或输出素材数量超出限制。';

  @override
  String get generationDuplicateFrame => '每个帧位置只能使用一张图片。';

  @override
  String get generationFixedPng => '透明输出必须使用 PNG。';

  @override
  String get generationStoredReset => '此处无法使用已保存的值，将使用显示的默认值。';

  @override
  String get generationUnreadableMedia => '无法读取输入文件，请重新选择。';

  @override
  String get generationProfile => '生成能力配置';

  @override
  String get generationProfileAuto => '自动配置';

  @override
  String get generationOptionDefault => '默认';

  @override
  String get generationIncompatibleProfile => '生成配置不适用于当前接口。请在模型设置中选择自动或兼容的配置。';

  @override
  String get generationMissingEditor => '此参数没有可用的编辑控件。';

  @override
  String get generationLayersRatioInactive => '图层分解不使用宽高比。';

  @override
  String get generationTransparentSource => '透明编辑需要一张带透明通道的原图。';

  @override
  String get generationReferenceMedia => '参考视频／音频';

  @override
  String get generationAddReferenceVideo => '添加视频';

  @override
  String get generationAddReferenceAudio => '添加音频';

  @override
  String get generationUnsupportedReferenceMedia => '此模型不支持视频／音频参考，请移除后继续。';

  @override
  String get generationVideoPromptLength => '请输入非空提示词，最多 7000 个字符。';

  @override
  String get generationFrameRatio => '输出比例由首尾帧图片决定。';

  @override
  String get paramPromptExpansionMode => '提示词扩写';

  @override
  String get promptExpansionDisabled => '关闭';

  @override
  String get promptExpansionBalanced => '均衡';

  @override
  String get promptExpansionQuality => '质量优先';

  @override
  String get generationPromptRequired => '请输入提示词或添加支持的参考素材。';

  @override
  String generationPromptTooLong(int count) {
    return '提示词最多允许 $count 个字符。';
  }

  @override
  String get generationSeed => '随机种子';

  @override
  String get generationRandomSeed => '随机（留空）';

  @override
  String get generationSmartDuration => '智能时长';

  @override
  String generationReferenceMediaLimits(
    int images,
    int videos,
    int audios,
    int total,
    int min,
    int seconds,
  ) {
    return '最多 $images 张图片、$videos 段视频、$audios 段音频，合计最多 $total 个文件。每段 $min–$seconds 秒；视频和音频各自总时长不超过 $seconds 秒。';
  }

  @override
  String get generationReferenceUploadHint =>
      '音视频参考使用临时云端上传（48 小时）。视频：MP4/MOV，≤100 MB，240–4096 px，≥16 fps。音频：WAV/MP3，≤15 MB。输入视频与输出合计 ≤30 秒。';

  @override
  String get paramVideoTask => '视频任务';

  @override
  String get paramExtendDirection => '延长方向';

  @override
  String get videoTaskGenerate => '生成';

  @override
  String get videoTaskEdit => '编辑';

  @override
  String get videoTaskExtend => '延长';

  @override
  String get extendDirectionBackward => '向后';

  @override
  String get extendDirectionForward => '向前';

  @override
  String get extendDirectionBidirectional => '双向';

  @override
  String get generationSourceVideoRequired => '请选择一个源视频。';

  @override
  String get generationUnsupportedVideoEdit => '当前通道不支持视频编辑。';

  @override
  String get generationUnsupportedVideoExtend => '当前通道不支持视频延长。';

  @override
  String get generationVideoDurationBudgetExceeded => '输入视频与固定输出时长之和超过预算，请缩短输出或改用智能时长。';

  @override
  String get generationUploadRegionUnsupported => '当前地域不支持临时上传，请选择北京或新加坡通道。';

  @override
  String get generationSourceVideoProbing => '正在读取视频元数据…';

  @override
  String get generationSourceVideoTooLarge => '视频超过 100 MB 输入上限。';

  @override
  String get generationSourceVideoDuration => '每段视频须为 1–15 秒，所有输入视频合计不超过 15 秒。';

  @override
  String get generationSourceVideoFormat => '请使用 MP4/MOV，边长 240–4096 px、比例不超过 8:1、帧率至少 16 fps。';

  @override
  String get usageTokenBreakdown => 'Token 构成';

  @override
  String get usageTotalTokens => '总 Token';

  @override
  String get usage => '用量';

  @override
  String get tokenUsageMetrics => 'Token 使用统计';

  @override
  String get clearAllUsage => '清除所有使用数据？';

  @override
  String get clearUsageWarning => '这将永久从数据库中删除所有 Token 使用记录。';

  @override
  String get rangeLabel => '范围: ';

  @override
  String get today => '今天';

  @override
  String get lastWeek => '最近一周';

  @override
  String get lastMonth => '最近一月';

  @override
  String get thisYear => '今年';

  @override
  String get inputTokens => '输入 Token';

  @override
  String get cachedInputTokens => '缓存输入';

  @override
  String get specBilled => '按规格';

  @override
  String get outputTokens => '输出 Token';

  @override
  String get cacheHitRate => '缓存命中率';

  @override
  String get cacheHitRateHint => '命中缓存的输入 Token 占全部输入 Token 的比例';

  @override
  String get estimatedCost => '预估成本';

  @override
  String clearDataForModel(String modelId) {
    return '清除 $modelId 的数据？';
  }

  @override
  String clearModelDataWarning(String modelId) {
    return '这将删除与模型“$modelId”相关的所有使用记录。';
  }

  @override
  String get clearModelData => '清除模型数据';

  @override
  String get usageByGroup => '按费率组统计';

  @override
  String get usageColumnDetail => '明细';

  @override
  String get usageColumnTime => '时间';

  @override
  String get usageColumnCost => '成本';

  @override
  String get yesterday => '昨天';

  @override
  String usageRecordCount(int count) {
    return '$count 条';
  }

  @override
  String usageItemCount(int count) {
    return '$count 项';
  }

  @override
  String get noUsageInRange => '所选时间范围内没有用量数据。';

  @override
  String get loadMore => '加载更多';

  @override
  String get invalidPriceValue => '请输入有效的非负数字';

  @override
  String get usageLoadingRecords => '正在汇总用量记录…';

  @override
  String get noUsageInRangeHint => '换一个区间，或先跑一个任务。';

  @override
  String usageLoadMoreStatus(int pageSize, int shown, int total) {
    return '每页 $pageSize · 已显示 $shown / $total';
  }

  @override
  String usageUnitsImage(String n) {
    return '$n 张';
  }

  @override
  String usageUnitsSecond(String n) {
    return '$n 秒';
  }

  @override
  String usageUnitsClip(String n) {
    return '$n 条';
  }

  @override
  String usageRequests(int n) {
    return '$n 次';
  }

  @override
  String get usageSpecColumn => '规格';

  @override
  String usageSpecInputImages(int n) {
    return '输入 $n 张';
  }

  @override
  String usageInputSentCount(int n) {
    return '$n 张';
  }

  @override
  String usageInputFreeCount(int n) {
    return '$n 张免费';
  }

  @override
  String get usageOutputAmount => '输出金额';

  @override
  String get usageInputAmount => '输入金额';

  @override
  String usageUnmatched(int n) {
    return '$n 次请求未匹配任何档位，按 0 计';
  }

  @override
  String get usageGoFixRates => '去补档位';

  @override
  String get usageUnitPrice => '单价';

  @override
  String get usageReportedCost => '上游报价';

  @override
  String get usageTableEstimate => '档位估算';

  @override
  String get usageIncomplete => '费用不完整';

  @override
  String get usagePending => '待确认计费';

  @override
  String get usageAccountingNote => '估算合计仅包含已知费用项；不完整或待确认记录不代表实扣金额。';

  @override
  String get models => '模型';

  @override
  String get feeManagement => '费用管理';

  @override
  String get modelsTab => '模型管理';

  @override
  String get channelsTab => '渠道管理';

  @override
  String get addChannel => '添加渠道';

  @override
  String get editChannel => '编辑渠道';

  @override
  String get basicInfo => '基本信息';

  @override
  String get configuration => '配置信息';

  @override
  String get tagAndAppearance => '标签与外观';

  @override
  String get billing => '计费设置';

  @override
  String get channelType => '渠道类型';

  @override
  String get probeChannel => '测试连接';

  @override
  String get probeOk => '连接成功且鉴权通过';

  @override
  String get probeModels => '个模型';

  @override
  String get probeConnectedNoModels => '已连通——该端点没有模型列表，部分中转属正常情况。';

  @override
  String get probeAuthFailed => '端点有响应，但拒绝了 API 密钥。';

  @override
  String get probeNotAnApi => '该地址返回的不是本 API（可能是网页）——请检查 Base URL。';

  @override
  String get probeUnreachable => '端点无响应';

  @override
  String get probeNotSupported => '该渠道类型不支持连接测试。';

  @override
  String get enableDiscovery => '启用模型检索';

  @override
  String get filterModels => '过滤模型...';

  @override
  String get tagColor => '标签颜色';

  @override
  String deleteChannelConfirm(String name) {
    return '确定要删除渠道“$name”吗？其下的关联模型也会一并删除。';
  }

  @override
  String get modelManager => '模型管理';

  @override
  String get name => '名称';

  @override
  String get addModel => '添加模型';

  @override
  String get editModel => '编辑模型';

  @override
  String get noModelsConfigured => '未配置模型';

  @override
  String countModels(int count) {
    return '$count 个模型';
  }

  @override
  String get deleteModel => '删除模型';

  @override
  String get deleteModelConfirmTitle => '删除模型？';

  @override
  String deleteModelConfirmMessage(String name) {
    return '确定要删除“$name”吗？';
  }

  @override
  String get modelIdLabel => '模型 ID';

  @override
  String get displayName => '显示名称';

  @override
  String get type => '类型';

  @override
  String get tag => '标签';

  @override
  String get billingMode => '计费模式';

  @override
  String get perToken => '按 token';

  @override
  String get perRequest => '按次';

  @override
  String get requestCount => '请求次数';

  @override
  String get requests => '请求数';

  @override
  String get feeGroups => '费率组';

  @override
  String get feeGroup => '费率组';

  @override
  String get channels => '渠道';

  @override
  String get channel => '渠道';

  @override
  String get noFeeGroup => '无费率组';

  @override
  String get inputPrice => '输入价格 (\$/M Tokens)';

  @override
  String get cacheInputPrice => '输入价格·命中缓存 (\$/M Tokens)';

  @override
  String get cacheInputPriceHint => '留空则缓存命中按“输入价格”计费';

  @override
  String get requestPriceHint => '按每次成功请求计费，与 Token 用量无关。';

  @override
  String get cachePriceFollowsInput => '缓存命中按“输入价格”计费';

  @override
  String get outputPrice => '输出价格 (\$/M Tokens)';

  @override
  String get requestPrice => '请求价格 (\$/次)';

  @override
  String get priceLabelInput => '输入';

  @override
  String get priceLabelCache => '缓存';

  @override
  String get priceLabelOutput => '输出';

  @override
  String get priceLabelRequest => '请求';

  @override
  String get addFeeGroup => '添加费率组';

  @override
  String get editFeeGroup => '编辑费率组';

  @override
  String deleteFeeGroupConfirm(String name) {
    return '删除费率组“$name”？';
  }

  @override
  String get groupName => '分组名称';

  @override
  String get fetchModels => '获取模型';

  @override
  String get discoveringModels => '正在发现模型...';

  @override
  String get selectModelsToAdd => '选择要添加的模型';

  @override
  String get searchModels => '搜索模型名称或 ID...';

  @override
  String modelsDiscovered(int count) {
    return '发现 $count 个模型';
  }

  @override
  String addSelected(int count) {
    return '添加所选 ($count)';
  }

  @override
  String get alreadyAdded => '已添加';

  @override
  String get noNewModelsFound => '未发现新模型。';

  @override
  String fetchFailed(String error) {
    return '获取模型失败: $error';
  }

  @override
  String get stepProvider => '选择提供商';

  @override
  String get protocolOpenAIDesc => '标准 OpenAI REST API 兼容接口';

  @override
  String get protocolGoogleDesc => 'Google Gemini 官方 REST API';

  @override
  String get protocolMidjourney => 'Midjourney 代理';

  @override
  String get protocolMidjourneyDesc => 'midjourney-proxy / NewAPI 的 /mj/* 协议';

  @override
  String get protocolAnthropicDesc => 'Claude 原生 /v1/messages 接口';

  @override
  String get midjourneyEndpointHint => '填写主机根地址（如 https://your-newapi.com），/mj/* 路径将自动补全。';

  @override
  String get providerDashScopeDesc =>
      'dashscope.aliyuncs.com/compatible-mode · OpenAI 形状请求 · 千问对话 + qwen-image / 万相原生出图 + 万相视频';

  @override
  String get providerDashScopeCompat => '阿里云百炼（OpenAI 兼容）';

  @override
  String get providerVolcengineArk => '火山方舟';

  @override
  String get providerGoogleCloud => 'Google Cloud (Vertex AI)';

  @override
  String get providerDashScopeNative => '阿里云百炼（DashScope 原生）';

  @override
  String get providerDashScopeNativeDesc =>
      'dashscope.aliyuncs.com/api/v1 · 阿里云自有请求格式 · qwen-audio 只能走这条';

  @override
  String get providerCustom => '自定义提供商';

  @override
  String get providerCustomDesc => '自建或第三方 API 服务商';

  @override
  String get stepConnection => '连接与密钥';

  @override
  String get moreColors => '更多颜色';

  @override
  String get protocolXai => 'xAI (Grok) API';

  @override
  String get providerXaiOfficialDesc => 'api.x.ai · Grok 聊天 + 原生 Imagine 视频';

  @override
  String get providerNewApiOpenAI => 'New API（OpenAI 格式）';

  @override
  String get providerNewApiOpenAIResponses => 'New API（OpenAI Responses 格式）';

  @override
  String get providerNewApiGemini => 'New API（Gemini 格式）';

  @override
  String get providerNewApiDesc => 'New API 中转 · Bearer 令牌鉴权';

  @override
  String get providerNewApiAnthropic => 'New API（Anthropic 格式）';

  @override
  String get providerMiniMaxAnthropic => 'MiniMax（Anthropic 格式）';

  @override
  String get providerMiniMaxDesc => 'OpenAI 兼容 /v1 端点';

  @override
  String get providerVolcengineArkDesc => 'Seedream 生图 · 豆包对话';

  @override
  String get providerGoogleCloudDesc => 'aiplatform.googleapis.com · Express / 项目端点';

  @override
  String get newApiBaseUrl => 'New API 基础地址';

  @override
  String get newApiBaseHint => '填写 New API 主机地址，版本路径将自动补全';

  @override
  String get openaiV1Hint => '提示：OpenAI 兼容接口通常以 \'/v1\' 结尾';

  @override
  String get googleV1BetaHint => '提示：Google GenAI 接口通常以 \'/v1beta\' 结尾';

  @override
  String get anthropicV1Hint => '提示：Anthropic 接口通常以 \'/v1\' 结尾';

  @override
  String get dashscopeApiV1Hint => '提示：DashScope 原生接口以 \'/api/v1\' 结尾';

  @override
  String get apiKeyStorageNotice => '密钥以明文保存在本机的应用数据库中，只受系统账户的文件权限保护；不会写入备份，只发送给该服务商。';

  @override
  String get serviceAccountImport => '导入服务账号 JSON';

  @override
  String serviceAccountLoaded(String email, String project) {
    return '服务账号 $email · 项目 $project，访问令牌自动签发。';
  }

  @override
  String get serviceAccountInvalid => '该文件不是 Google Cloud 服务账号密钥。';

  @override
  String get vertexAuthTitle => '认证方式';

  @override
  String get vertexAuthExpress => 'Express · API 密钥';

  @override
  String get vertexAuthExpressDesc => '一把密钥即可使用,无需项目,适合快速试用。';

  @override
  String get vertexAuthSa => '服务账号 · OAuth';

  @override
  String get vertexAuthSaDesc => '导入服务账号 JSON,自动签发短期令牌。';

  @override
  String get vertexFactNoProject => '无需项目 ID';

  @override
  String get vertexFactRegionByKey => '区域由密钥决定';

  @override
  String get vertexFactNoInteractions => '不支持 Interactions';

  @override
  String get vertexFactProjectEndpoint => '项目端点';

  @override
  String get vertexFactGlobalRegional => 'global / 区域';

  @override
  String get vertexFactInteractions => '支持 Interactions';

  @override
  String get vertexExpressSection => 'Express 凭据';

  @override
  String get vertexKeyFormatExpress => 'Express 密钥(AQ.)';

  @override
  String get vertexKeyFormatGcp => 'GCP API 密钥(AIza…)';

  @override
  String get vertexKeyFormatJson => '这是 JSON,请改用「服务账号」';

  @override
  String get vertexKeyFormatOther => '格式不常见';

  @override
  String vertexKeyChars(int n) {
    return '$n 个字符';
  }

  @override
  String get vertexKeyHeader => '请求头 x-goog-api-key';

  @override
  String get vertexExpressRegionWarning =>
      'Express 会把请求路由到密钥的默认区域(如 asia-southeast1)。仅在 global 提供的模型(如 gemini-nano-banana-3)会返回 404,需要这些模型请改用服务账号。';

  @override
  String get vertexSaSection => '服务账号凭据';

  @override
  String get vertexRegionLabel => '区域';

  @override
  String get vertexRegionGlobalDefault => 'global(默认)';

  @override
  String get vertexRegionHint =>
      '项目 ID 自动从 JSON 读取并写入所有地址;区域会同时改变主机和路径。最新模型(如 gemini-nano-banana-3)只在 global 提供;Interactions 仅支持 global、us、eu。';

  @override
  String get vertexRegionNoProject => '该密钥没有 project_id,无法自动填写地址,请手动编辑线路路径。';

  @override
  String get vertexSaDropTitle => '选择服务账号 JSON 文件';

  @override
  String get vertexSaDropNote => '仅在本机解析。私钥只用于签名,不会显示,也不会上传。';

  @override
  String get vertexSaPick => '选择 JSON 文件…';

  @override
  String get vertexSaPaste => '粘贴 JSON';

  @override
  String get vertexSaParse => '解析';

  @override
  String get vertexSaImported => '已导入的凭据';

  @override
  String get vertexSaReimport => '重新导入';

  @override
  String get vertexSaRemove => '移除';

  @override
  String get vertexSaShow => '显示';

  @override
  String get vertexSaHide => '隐藏';

  @override
  String get vertexSaType => '类型';

  @override
  String get vertexSaProject => '项目 ID';

  @override
  String get vertexSaEmail => '服务账号邮箱';

  @override
  String get vertexSaKeyId => '私钥 ID';

  @override
  String get vertexSaPrivateKey => '私钥';

  @override
  String get vertexSaTokenUri => '令牌地址';

  @override
  String get vertexSaUniverse => 'Universe';

  @override
  String get vertexSaScope => '授权范围';

  @override
  String vertexSaPrivateKeySummary(int n) {
    return 'RSA · 约 $n 字节';
  }

  @override
  String get vertexSaCheckFields => '必需字段齐全';

  @override
  String get vertexSaCheckPem => '私钥 PEM 结构有效';

  @override
  String get vertexSaCheckPemBad => '私钥 PEM 结构无效';

  @override
  String get vertexSaCheckEmail => '邮箱属于 IAM 服务账号';

  @override
  String get vertexSaCheckEmailWarn => '邮箱不是 *.iam.gserviceaccount.com';

  @override
  String get vertexSaCheckTokenUri => '令牌地址为 Google 官方';

  @override
  String get vertexSaCheckTokenUriWarn => '令牌地址不是 Google 域名';

  @override
  String get vertexSaCheckExchange => '令牌交换';

  @override
  String get vertexSaCheckExchangeHint => '点击「测试连接」,在本机签名并向 oauth2.googleapis.com 换取令牌。';

  @override
  String get vertexSaPrivacy => '预览已隐去敏感信息。完整 JSON 压缩后保存在本机数据库(API 密钥字段)。';

  @override
  String get vertexSaWrongType => '「type」应为 service_account,这可能是 OAuth 客户端或用户凭据文件。';

  @override
  String get vertexSaTest => '测试连接';

  @override
  String get vertexSaNotVerified => '尚未验证';

  @override
  String get nameHint => '例如：生产环境 API';

  @override
  String get enableDiscoveryDesc => '自动从端点获取可用模型列表';

  @override
  String get tagHint => '例如：GPT4, 核心, 等';

  @override
  String get previewReady => '准备好添加此渠道了吗？';

  @override
  String get feeGroupDesc => '定义模型的计费标准，以便准确计算使用成本。';

  @override
  String get noFeeGroups => '尚未创建费率组';

  @override
  String feeGroupModelCount(int count) {
    return '$count 个模型';
  }

  @override
  String get feeGroupUnused => '没有模型在使用';

  @override
  String get model => '模型';

  @override
  String modelsAndChannelsCount(int models, int channels) {
    return '$models 个模型 · $channels 个频道';
  }

  @override
  String get deselectAll => '取消全选';

  @override
  String get capabilities => '能力';

  @override
  String get capabilityStreamingShort => '流式';

  @override
  String get capabilityStandardShort => '标准请求';

  @override
  String get supportsStreaming => '支持流式传输';

  @override
  String get supportsStreamingDesc => '如果模型支持服务器推送事件（SSE）请启用';

  @override
  String get supportsStandardRequest => '支持标准请求';

  @override
  String get supportsStandardRequestDesc => '启用标准 JSON/REST 请求';

  @override
  String get contextWindow => '上下文大小';

  @override
  String get contextUnset => '未设置';

  @override
  String get contextUnsetDesc => '使用保守默认值——不确定模型真实上限时选这个。';

  @override
  String get contextSpecify => '指定大小';

  @override
  String get contextUnlimited => '不限制';

  @override
  String get contextUnlimitedDesc => '一次性发送所有候选图片，且不按窗口大小限制提示词助手。';

  @override
  String get contextMax => '最大上下文';

  @override
  String contextTokens(String size) {
    return '$size tokens';
  }

  @override
  String get contextWindowHint => '用于每次请求的图片分批，以及提示词助手读取知识库与摘要的预算。';

  @override
  String get contextSliderHint =>
      '九档 8k–1M。拖动靠近任一档即吸附；点刻度标签直达该档；输入框接受 128k / 1m 简写，↑↓ 走相邻档、⇧↑↓ 只跳主档。以手填为准，非整档的数按比例停在两档之间。';

  @override
  String get contextTokensUnit => 'tokens';

  @override
  String get outputCap => '最大输出';

  @override
  String get outputCapAuto => '自动';

  @override
  String get outputCapSpecify => '指定上限';

  @override
  String get outputCapAutoDesc =>
      '不发送上限，由服务端决定。中转站的默认值常为 4k–8k，而提示词助手的一次交付约 6–8k tokens——回复被截断时请改为指定上限。';

  @override
  String get outputCapAutoAnthropicDesc =>
      'Anthropic 格式必须携带上限，未指定时发送 8192。思考与正文共用它——开启推理后建议指定 32k 以上。';

  @override
  String get outputCapSpecifyDesc =>
      '随每次请求发送，思考与正文共用。低于 8k 时提示词助手很可能被截断；Claude 与 GPT-5 系可到 64k–128k。';

  @override
  String get outputCapSliderHint => '六档 4k–128k。输入框接受 64k 简写，←→ 走相邻档；以手填为准。';

  @override
  String get outputCapSpecifyInvalid => '请填正整数；留空或 0 无法保存。';

  @override
  String outputCapExceedsWindow(String window) {
    return '不小于上下文大小（$window tokens）。超出上下文的部分不会生效：托管端点会拒绝请求，本地运行时会静默截短。可以保存，但请核对两个数字。';
  }

  @override
  String outputCapDefault(String size) {
    return '默认 $size';
  }

  @override
  String outputCapChip(String size) {
    return '输出 $size';
  }

  @override
  String get outputCapThinkingHint => '该模型已开启推理，思考 token 先于正文计入此上限——请在正文所需之上留出余量。';

  @override
  String outputCapStarvesThinking(String min) {
    return '低于 $min tokens 时，Anthropic 格式的模型放不下思考预算，请求会静默地不带思考发出。';
  }

  @override
  String get contextPresets => '档位';

  @override
  String contextStatusPreset(String label) {
    return '= $label · 整档';
  }

  @override
  String contextStatusBetween(String lo, String hi) {
    return '≈ $lo–$hi';
  }

  @override
  String contextStatusBelow(String label) {
    return '< $label';
  }

  @override
  String contextStatusAbove(String label) {
    return '> $label';
  }

  @override
  String get forceViewAllImages => '查看全部参考图';

  @override
  String get forceViewAllImagesDesc => '代理必须查看所有参考图后才能提交结果，推荐为本地小模型开启。';

  @override
  String get reasoningEffort => '推理强度';

  @override
  String get reasoningEffortDesc =>
      '模型作答前的思考强度。默认＝不发送任何字段（由端点自行决定）；其他档位会消耗输出 token。适用于 OpenAI 与 Anthropic 格式渠道。Anthropic 格式渠道上，Claude 4.6 及更新的模型以 output_config.effort 下发档位；「最高」只有最新一代模型接受，若 400 报文点名该档位，请降一档。';

  @override
  String get reasoningEffortDefault => '默认（不发送）';

  @override
  String get reasoningEffortOff => '关闭';

  @override
  String get reasoningEffortLow => '低';

  @override
  String get reasoningEffortMedium => '中';

  @override
  String get reasoningEffortHigh => '高';

  @override
  String get reasoningEffortMax => '最高';

  @override
  String get reasoningEffortDefaultShort => '默认';

  @override
  String get reasoningEffortOn => '开启';

  @override
  String get enableThinking => '深度思考';

  @override
  String get enableThinkingDesc => '让模型先推理再作答。会消耗输出 token，仅 Anthropic 格式渠道支持。';

  @override
  String get enableWebSearch => '服务端联网搜索';

  @override
  String get enableWebSearchDesc => '允许服务商在作答过程中自行搜索网页。按额外 token 计费，并会代你抓取网页。';

  @override
  String get serverSession => '服务端会话';

  @override
  String get responsesServerSessionDesc => '允许当前服务商保存并续接对话。关闭后由应用重发本地历史，服务端已有记录会保留。兼容服务需支持此功能。';

  @override
  String get responsesServerSessionUnsupported => '当前服务商不支持服务端会话。请在模型编辑中关闭「服务端会话」后重试。';

  @override
  String get serverSessionDesc => '让 Google 在其服务器上保存并续接这段对话的历史。关闭时由应用自存历史，每次请求完整重放。';

  @override
  String get enableWebSearchTracelessHint => '此协议下搜索是无痕的：不返回来源或角标，也无从判断是否真的搜索过。';

  @override
  String get noProviderMatch => '没有匹配的提供商';

  @override
  String get apiKeyRequired => '该提供商需要密钥才能添加渠道';

  @override
  String get endpointRequired => '请填写接口地址';

  @override
  String get probeRetry => '重试';

  @override
  String get customColor => '自定义颜色';

  @override
  String get channelListPreview => '列表预览';

  @override
  String get pickerNoMatches => '没有匹配项';

  @override
  String pickerMatchCount(int count) {
    return '显示 $count 项';
  }

  @override
  String get selectAChannel => '选择渠道';

  @override
  String get searchChannels => '搜索渠道名称或标签...';

  @override
  String get kindChat => '对话';

  @override
  String get kindImage => '图像';

  @override
  String get kindVideo => '视频';

  @override
  String get kindMultimodal => '多模态';

  @override
  String reasoningChip(String level) {
    return '推理·$level';
  }

  @override
  String get webSearchChip => '联网';

  @override
  String get viewAllImagesChip => '看全部参考图';

  @override
  String countGroups(int count) {
    return '$count 组';
  }

  @override
  String get providerGroupVendor => '厂商';

  @override
  String get providerGroupVendorHint => '官方直连 · 地址已预填';

  @override
  String get providerGroupRelay => '中转站';

  @override
  String get providerGroupRelayHint => '协议已知 · 地址自填';

  @override
  String get providerGroupCustom => '自定义';

  @override
  String get providerGroupCustomHint => '地址自填 + 显式选协议';

  @override
  String get providerGroupLocal => '本地';

  @override
  String get providerGroupLocalHint => '默认 localhost';

  @override
  String get providerNeedKeyOnly => '仅填密钥';

  @override
  String get providerNeedEndpoint => '需填地址';

  @override
  String get providerNeedKeyless => '免密钥';

  @override
  String get providerCustomOpenAIDesc => '任何提供 OpenAI 对话接口的服务';

  @override
  String get providerCustomGoogleDesc => '任何提供 Google GenAI 接口的服务';

  @override
  String get providerCustomAnthropicDesc => '任何提供 Anthropic Messages 接口的服务';

  @override
  String get variantTitleGoogle => '接入方式';

  @override
  String get variantTitleMiniMax => '接入面';

  @override
  String get variantTitleNewApi => '接口格式';

  @override
  String get variantTitleGeneric => '接入方式';

  @override
  String get variantTitleOpenAI => '对话接口';

  @override
  String get variantTitleGoogleCloud => '接入模式';

  @override
  String get variantHintGoogle => 'Google 同一批模型提供两种接入方式，切换会改写下面的接口地址。';

  @override
  String get variantHintOpenAI => '地址和密钥不变，只决定这个渠道下对话模型默认走哪个接口；单个模型仍可在模型编辑里改。';

  @override
  String get variantHintMiniMax => 'MiniMax 同时提供两套接口，选一套即可，之后仍可改。';

  @override
  String get variantHintArk => '两种密钥不通用：套餐密钥只认 /api/plan/v3，按量密钥只认 /api/v3。切换只改写地址。';

  @override
  String get variantHintNewApi => 'host 由你填，尾段跟着你选的格式走。';

  @override
  String get variantHintGeneric => '切换会改写下面的接口地址。';

  @override
  String get variantHintGoogleCloud =>
      'Express 模式只需 Google Cloud API Key，无需项目 ID。项目端点请将地址中的 PROJECT_ID（以及按需的区域和主机名）替换为实际值，同时支持 GCP API Key 与 OAuth 访问令牌（ya29.*）。Express 会路由到项目的默认区域；仅在 global 提供的模型（如 Nano Banana 3）在该处会返回 404，请改用项目端点并保留 locations/global。';

  @override
  String get variantGoogleNative => 'GenAI 原生协议';

  @override
  String get variantGoogleOpenAI => 'OpenAI 兼容面';

  @override
  String get variantMiniMaxOpenAI => 'OpenAI 面';

  @override
  String get variantArkPayg => '按量付费';

  @override
  String get variantArkPlan => '订阅套餐';

  @override
  String get variantGoogleCloudExpress => 'Express 模式（API Key）';

  @override
  String get variantGoogleCloudProject => '项目端点（Project / 区域）';

  @override
  String get variantMiniMaxAnthropic => 'Anthropic 面';

  @override
  String get variantOpenAIChat => 'Chat Completions';

  @override
  String get variantOpenAIResponses => 'Responses';

  @override
  String get variantNewApiOpenAI => 'OpenAI 格式';

  @override
  String get variantNewApiOpenAIResponses => 'OpenAI Responses 格式';

  @override
  String get variantNewApiGemini => 'Gemini 格式';

  @override
  String get variantNewApiAnthropic => 'Anthropic 格式';

  @override
  String get channelPresetLabel => '供应商预设';

  @override
  String get changePreset => '更换预设';

  @override
  String get presetUnmatched => '未匹配预设';

  @override
  String get presetUnmatchedHint => '这条渠道用的是旧版本创建的类型，已不在预设列表里。保持不动即可继续使用；点「更换预设」会覆盖下面的字段。';

  @override
  String get presetEndpointModified => '地址已改过';

  @override
  String get restorePresetEndpoint => '恢复预设值';

  @override
  String get changePresetOverlayHint => '选中会用预设值覆盖接口协议与地址（密钥、名称、标签不动）。';

  @override
  String get protocolField => '接口协议';

  @override
  String get deprecatedLabel => '已废弃';

  @override
  String get apiKeyOptional => '可选';

  @override
  String get apiKeyLocalPlaceholder => '本地服务通常不需要';

  @override
  String get apiKeyLocalNote => '留空即可。如果你给本地服务加了反向代理鉴权，在这里填对应的密钥。';

  @override
  String get searchProvidersAlias => '搜索供应商，或试试「千问」';

  @override
  String providerCountSummary(int count, int groups) {
    return '$count 个供应商 · $groups 组';
  }

  @override
  String providerVariantCount(int count) {
    return '$count 种接入';
  }

  @override
  String get requestMethod => '请求方式';

  @override
  String get interfaceProtocol => '接口协议';

  @override
  String get protocolAuto => '自动';

  @override
  String protocolAutoResolved(String name) {
    return '自动 · 当前解析为「$name」';
  }

  @override
  String get protocolAutoHelper => '跟随渠道与模型类型，换渠道或改类型后自动重解析。';

  @override
  String protocolStaleHelper(String name) {
    return '原选择「$name」在当前供应商下不可用，已回到自动。';
  }

  @override
  String get protocolOpenAICompat => 'OpenAI 兼容';

  @override
  String get protocolOpenAIResponses => 'OpenAI Responses';

  @override
  String get protocolOpenAIResponsesDesc => 'OpenAI 的新接口，同一地址与密钥。工具调用之间保留模型的推理。';

  @override
  String get reasoningEffortResponsesHint =>
      '以 reasoning.effort 发送。Grok 4.5 与 4.6 无法关闭推理，选「关闭」会被拒绝；所有 Grok 都不接受「最高」。报 400 并点名档位时请换一档。';

  @override
  String get protocolAnthropicCompat => 'Anthropic 兼容';

  @override
  String get protocolDashScopeNative => 'DashScope 原生';

  @override
  String get protocolDashScopeNativeDesc => '阿里云自有请求格式，qwen-audio 只能走这条';

  @override
  String get protocolImageSync => '同步生成';

  @override
  String get protocolImageSyncDesc => '一次请求直接返回图片';

  @override
  String get protocolImageAsync => '异步任务';

  @override
  String get protocolImageAsyncDesc => '提交后轮询结果，生成中可取消';

  @override
  String get protocolChatImage => '对话出图';

  @override
  String get protocolChatImageDesc => '图片随对话回复返回，多数中转站用这种方式';

  @override
  String get protocolImagesApiDesc => 'OpenAI 图像接口，gpt-image 系列';

  @override
  String get protocolImagenDesc => 'Google 独立生图接口';

  @override
  String get protocolVideosApiDesc => 'OpenAI 视频任务接口（Sora 形态）';

  @override
  String get protocolVeoDesc => 'Google 视频任务接口';

  @override
  String get protocolXaiImages => 'xAI 图像';

  @override
  String get protocolXaiVideos => 'xAI 视频';

  @override
  String get protocolMinimaxImages => 'MiniMax 图像';

  @override
  String get protocolArkImages => '火山方舟图像';

  @override
  String get protocolArkImagesDesc => 'Seedream 的原生出图接口，参考图随 JSON 一起发送';

  @override
  String get protocolMinimaxVideo => 'MiniMax 视频';

  @override
  String protocolAutoMenuDesc(String name) {
    return '跟随渠道与模型类型，当前解析为「$name」';
  }

  @override
  String protocolUnrecognizedAuto(String name) {
    return '未识别此模型 ID，按渠道默认方式发送。如果中转站用的是「$name」，请手动选择。';
  }

  @override
  String protocolUnrecognizedSingle(String name) {
    return '未识别此模型 ID，参数按「$name」默认。';
  }

  @override
  String get protocolParamsLabel => '参数';

  @override
  String get protocolParamsNone => '无专属参数，只有提示词与参考图';

  @override
  String get protocolParamReferenceLimit => '参考图上限';

  @override
  String protocolSendVia(String name) {
    return '按「$name」发送';
  }

  @override
  String get protocolOnlyOneWay => '· 此渠道只有这一种方式';

  @override
  String protocolNoSurface(String format, String kind) {
    return '此渠道是 $format 格式，没有$kind接口。模型可以保存，但工作台里不会出现。';
  }

  @override
  String protocolChatImageUnlikely(String format) {
    return '$format 格式本身基本不出图，能否成功取决于中转站。';
  }

  @override
  String protocolStaleKindHelper(String kind, String name) {
    return '类型已改为「$kind」，原选择「$name」不再适用，已回到自动。';
  }

  @override
  String protocolStreamIgnored(String name) {
    return '「$name」不使用流式传输，此项已忽略';
  }

  @override
  String get protocolAutoSuffix => '· 自动';

  @override
  String get protocolBackToAuto => '改回自动';

  @override
  String get protocolVideoTask => '异步视频任务';

  @override
  String get protocolAsyncQueueNote => '提交后进入任务队列轮询，生成中可取消。';

  @override
  String get protocolPinStale => '点单已失效';

  @override
  String protocolStaleTooltip(String name) {
    return '原选择「$name」不可用，正在按自动运行。';
  }

  @override
  String get channelReorderHandleTooltip => '拖动调整顺序';

  @override
  String get channelOrderSaveFailed => '顺序未能保存，已恢复原顺序';

  @override
  String wizardStepCounter(int current, int total) {
    return '步骤 $current / $total';
  }

  @override
  String get wizardStepsAdaptNote => '选择供应商后，步骤会按它的接入方式增减';

  @override
  String providerNoMatchHint(String query) {
    return '「$query」不在列表里。用「自定义」组手填端点即可，协议选 OpenAI 兼容。';
  }

  @override
  String get providerUseCustom => '用自定义添加';

  @override
  String get probeSkippableNote => '可跳过；下一步仍可填名称与标签';

  @override
  String endpointPresetValue(String endpoint) {
    return '预设值为 $endpoint';
  }

  @override
  String get variantResultLabel => '结果';

  @override
  String get probeOkNext => '可以直接开启模型发现';

  @override
  String get probeNoModelsNext => '端点可用、密钥有效，但模型列表为空。手动添加一个 Model ID 即可用。';

  @override
  String get probeAuthFailedNext => '检查是否复制完整、是否过期。';

  @override
  String get probeNotAnApiNext => '返回了 HTML 页面。多半填了控制台地址，API 端点通常以 /v1 或 /v1beta 结尾。';

  @override
  String get probeUnreachableNext => 'DNS 解析失败或超时。检查网址、代理设置与网络。';

  @override
  String get probeUpstreamError => '端点有响应，但暂时拒绝请求';

  @override
  String get probeUpstreamErrorNext => '被限流（429）或服务端出错（5xx）。网址与密钥看起来没问题，稍后再试。';

  @override
  String get probeNotSupportedNext => '该协议没有模型列表接口，只能提交任务后才知道是否可用。';

  @override
  String get previewEmptyKeyNote => '暂未填写密钥，之后可在编辑渠道里补。';

  @override
  String get presetShortHint => '一键填充端点与协议';

  @override
  String get deleteChannel => '删除渠道';

  @override
  String get discoveryOffEffect => '关掉后「获取模型」按钮在这个渠道上禁用';

  @override
  String get protocolUnavailable => '不可用';

  @override
  String get modelIdRequiredTitle => 'Model ID 不能为空';

  @override
  String get modelIdRequiredDesc => '这是唯一的必填项；名称留空会用 ID 当显示名。';

  @override
  String get contextSpecifyInvalid => '请输入正整数；留空或 0 无法保存。';

  @override
  String get addModelSubtitle => '手动添加时只有 ID 是必填';

  @override
  String get addModelIdHelper => '留空会阻止保存；名称留空则用 ID 当显示名。';

  @override
  String get addModelDefaultsNote => '协议、上下文窗口、能力开关都保持 Auto / 默认；先添加，跑通一次再按需固定。';

  @override
  String get modelNameOptionalHint => '可留空';

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String get channelReorderFootnote => '悬停显示把手 · 拖动重排 · 右键或 Alt+↑/↓ 同效';

  @override
  String get noModelsConfiguredHint => '用「获取模型」自动发现，或手动添加一个。';

  @override
  String get addModelManually => '手动添加';

  @override
  String get selectAChannelHint => '左侧选一个渠道，这里显示它的模型。';

  @override
  String noModelsMatchQuery(String query) {
    return '「$query」没有匹配到模型';
  }

  @override
  String get noFeeGroupsHint => '建一个组，再把模型指过去';

  @override
  String get noNewModelsFoundHint => '该渠道返回的模型都已在列表里';

  @override
  String get discoveryCapabilitiesNote => '发现的模型只带 ID 与类型；能力、上下文窗口与费用组需要逐个编辑。';

  @override
  String deleteChannelTitle(String name) {
    return '删除渠道「$name」？';
  }

  @override
  String deleteChannelModelsNote(int count) {
    return '连带 $count 个模型';
  }

  @override
  String get deleteChannelBody => '工作台里正在引用这些模型的配置会变成「未选择模型」，已提交的任务不受影响。用量记录按模型名保留。';

  @override
  String get newFeeGroup => '新建组';

  @override
  String get cachePriceBlankPlaceholder => '留空 = 同输入价';

  @override
  String get fetchFailedTitle => '连接失败';

  @override
  String get channelDefaultFeeGroup => '默认费率组';

  @override
  String get channelDefaultFeeGroupHint => '这个渠道新加的模型默认归到这个组';

  @override
  String get modelIdTakenTitle => '该渠道下已有同名 Model ID';

  @override
  String get modelIdTakenDesc => '同一个渠道里 ID 必须唯一。改 ID，或去编辑已存在的那一条。';

  @override
  String get perSpec => '按规格';

  @override
  String get specUnitImage => '按张';

  @override
  String get specUnitSecond => '按秒';

  @override
  String get specUnitClip => '按条';

  @override
  String get specUnitSuffixImage => '/张';

  @override
  String get specUnitSuffixSecond => '/秒';

  @override
  String get specUnitSuffixClip => '/条';

  @override
  String get specUnitNoteImage => '1 张 = 1 单位';

  @override
  String get specUnitNoteSecond => '1 秒 = 1 单位';

  @override
  String get specUnitNoteClip => '1 条 = 1 单位';

  @override
  String get specUnitLabel => '单位';

  @override
  String get specDimSize => '尺寸 / 分辨率';

  @override
  String get specDimQuality => '质量';

  @override
  String get specDimSeconds => '时长（秒）';

  @override
  String get specAnyValue => '任意';

  @override
  String get specGroupImageSizes => '图片尺寸';

  @override
  String get specGroupVideoRes => '视频分辨率';

  @override
  String get specOtherRates => '其他规格';

  @override
  String get specOtherRatesSub => '未列出的尺寸 · 质量 · 时长';

  @override
  String get specInputTitle => '输入图';

  @override
  String get specInputSub => '每次请求发出的参考图';

  @override
  String get specInputSubVideo => '首帧 / 尾帧 / 参考图';

  @override
  String get specInputFreeHint => '免费张数';

  @override
  String get specInputFreeSuffix => '张免费';

  @override
  String get specInputFreeOnlyHint => '只填了免费张数——没有单价就不收输入费，这一项不起作用。';

  @override
  String get specInputPriceInvalid => '输入图单价不是有效的非负数字，保存前改正。';

  @override
  String feeGroupInputSummary(String price) {
    return '输入 $price/张';
  }

  @override
  String feeGroupInputFree(int n) {
    return '首 $n 张免费';
  }

  @override
  String get specAddRate => '添加档位';

  @override
  String get specCustomValue => '自定义…';

  @override
  String get specCustomHint => '大小写会归一（2k → 2K）';

  @override
  String specPriceLabel(String suffix) {
    return '单价 \$$suffix';
  }

  @override
  String get specPricePlaceholder => '填单价';

  @override
  String get specPriorityRule => '条件留空即「任意」；命中多行时，条件填得越多越优先。';

  @override
  String specPriceMissing(int n) {
    return '第 $n 行还没填单价，保存前补上。';
  }

  @override
  String specDuplicateRow(int a, int b, String cond) {
    return '第 $a、$b 行条件相同（$cond），删掉一行或改条件。';
  }

  @override
  String get specOtherBlankHint => '未覆盖规格将标记为费用不完整，直到补充单价。';

  @override
  String get specOnlyOtherHint => '只有「其他规格」一档时，效果与「按次」相同。';

  @override
  String get specSwitchToRequest => '改用按次';

  @override
  String specSummary(String unit, int n, String min, String max) {
    return '$unit · $n 档 · $min–$max';
  }

  @override
  String specSummaryEmpty(String unit) {
    return '$unit · 0 档';
  }

  @override
  String get specOtherZero => '其他规格未定价';

  @override
  String get modelCardBilling => '计费';

  @override
  String get specUnitSuffixRequest => '/次';

  @override
  String get filterFeeGroups => '筛选费率组…';

  @override
  String get reorderFeeGroups => '排序';

  @override
  String get feeGroupPickTitle => '选一组来编辑';

  @override
  String get feeGroupPickText => '点组卡或它的编辑按钮，编辑卡在这里打开；「新建组」也在这里。';

  @override
  String get feeGroupReorderTitle => '拖动左侧把手调整顺序';

  @override
  String get feeGroupReorderText => '顺序同步到模型与渠道编辑框的费率组下拉。松手即保存。';

  @override
  String get feeGroupReorderNote => '筛选中不能排序；松手即保存顺序。';

  @override
  String get feeGroupReorderHint => '长按组卡拖动；松手即保存顺序。';

  @override
  String get deleteGroup => '删除组';

  @override
  String deleteFeeGroupInUse(int count) {
    return '$count 个模型将变为无费率组。';
  }

  @override
  String get editGroupTitle => '编辑组';

  @override
  String get feeGroupNamePlaceholder => '给这组起个名字';

  @override
  String get tokenPriceHint => '按百万 Token 计价；文本缓存留空使用文本输入价。图像 Token 单价在下方配置。';

  @override
  String get discardChangesTitle => '放弃未保存的改动？';

  @override
  String get discardChangesBody => '切到另一组会丢掉这里的改动。';

  @override
  String get discard => '放弃';

  @override
  String get modelsUsingGroup => '使用它的模型';

  @override
  String get sortModels => '排序';

  @override
  String get modelSortDefault => '默认顺序';

  @override
  String get modelSortDefaultHint => '渠道获取或手动排列的顺序';

  @override
  String get modelSortName => '名称';

  @override
  String get modelSortKind => '类型';

  @override
  String get modelSortAdded => '添加时间';

  @override
  String get sortAscending => '升序';

  @override
  String get sortDescending => '降序';

  @override
  String modelSortTooltip(String key, String direction) {
    return '排序：$key · $direction';
  }

  @override
  String get modelGroupByChannel => '按渠道分组';

  @override
  String get modelGroupByChannelHint => '关掉后所有渠道的模型排成一列';

  @override
  String get routeGeminiInteractions => '互动接口';

  @override
  String get protocolGeminiInteractions => 'Gemini · 互动接口';

  @override
  String get routeDashScopeShort => '百炼';

  @override
  String get routeDashScopeFull => '百炼原生';

  @override
  String get routeSectionTitle => '线路';

  @override
  String get routeScopeModel => '模型';

  @override
  String routeScopeThisRoute(String route) {
    return '本线路 · $route';
  }

  @override
  String get routePrimarySuffix => '主线路';

  @override
  String channelMergeBannerTitle(int count) {
    return '$count 组渠道可以合并';
  }

  @override
  String get channelMergeBannerReason => '同一平台、同一主机、同一把密钥，只是协议不同';

  @override
  String get channelMergeBannerAction => '查看';

  @override
  String get mergeDialogTitle => '合并渠道';

  @override
  String mergeDialogProgress(int index, int total, String platform, String host) {
    return '$index / $total 组 · $platform · $host';
  }

  @override
  String get mergeKeep => '保留';

  @override
  String get mergeAbsorb => '并入后删除';

  @override
  String get mergeRoutesAfter => '合并后的线路';

  @override
  String get mergeRouteAdded => '并入';

  @override
  String mergeReferencesNote(String what, String channel) {
    return '$what会改指向保留下来的模型。同名合一的模型保留「$channel」里那一个的名字、费率组与上下文设置。';
  }

  @override
  String mergeReferencesNone(String channel) {
    return '没有任何保存的选择或记录指向被并掉的模型。同名合一的模型保留「$channel」里那一个的名字、费率组与上下文设置。';
  }

  @override
  String mergeRefSelections(int count) {
    return '$count 处已选的模型';
  }

  @override
  String mergeRefRecords(int count) {
    return '$count 条用量记录';
  }

  @override
  String mergeRefLinks(int count) {
    return '$count 个助手对话里的模型链接';
  }

  @override
  String get mergeRefSeparator => '、';

  @override
  String get mergeRefLast => '与 ';

  @override
  String mergeModelJoin(String route) {
    return '同名合一 · $route 线路的参数并入';
  }

  @override
  String get mergeModelJoinMedia => '同名合一';

  @override
  String mergeModelMove(String route) {
    return '搬过来 · 钉在 $route 线路';
  }

  @override
  String get mergeIrreversible => '合并不能撤销。两个渠道判定为同一把密钥是在本机内存里比较的，密钥本身不显示、不记录。';

  @override
  String get mergeSkip => '跳过这一组';

  @override
  String get mergeConfirm => '合并';

  @override
  String get mergeDone => '渠道已合并';

  @override
  String get routeHost => '主机';

  @override
  String get routeHostHint => '只填到主机与端口。每条线路的路径在下面。';

  @override
  String get routeTableCaption => '每个协议至多一条 · 第一条为主线路';

  @override
  String routePathDefault(String path) {
    return '默认 $path';
  }

  @override
  String routePathEdited(String path) {
    return '已改 · 默认 $path';
  }

  @override
  String get routePathOwnHost => '独立主机';

  @override
  String routePathHostItself(String path) {
    return '主机本身 · 默认 $path';
  }

  @override
  String get routePathHostItselfHint => '（主机本身）';

  @override
  String get routeUseHostItself => '用主机本身';

  @override
  String get routeRestoreDefault => '恢复默认';

  @override
  String get routeOfficialLocked => '官方地址，已锁定';

  @override
  String get routeTest => '测这一条线路';

  @override
  String get routeMakePrimary => '设为主线路';

  @override
  String get routeIsPrimary => '已是主线路';

  @override
  String get routeRemove => '关掉这条线路';

  @override
  String routeEnable(String route) {
    return '启用 $route 线路';
  }

  @override
  String routeInUse(int count) {
    return '$count 个模型在用，不能关';
  }

  @override
  String get routeOnlyOne => '渠道至少要有一条线路';

  @override
  String routePinnedSnack(int count, String route) {
    return '$count 个模型保持在 $route';
  }

  @override
  String routeMovedSnack(int count, String route) {
    return '$count 个模型改走 $route：原线路已移除';
  }

  @override
  String get routesToCreate => '将建立的线路';

  @override
  String get routeFeatureWebSearch => '联网';

  @override
  String get routeFeaturePromptCache => '提示缓存';

  @override
  String get routesToCreateHint => '建好后可在渠道编辑里关掉不用的';

  @override
  String get routeKeyShared => '一把密钥，所有线路共用';

  @override
  String routeWizardNote(String route) {
    return '新模型默认走主线路（$route）。某个模型要走别的线路，在模型编辑顶部的线路条里切，参数各自独立。';
  }

  @override
  String routeSwitchTitle(String route) {
    return '切到 $route · 这些参数会变';
  }

  @override
  String get routeSwitchUnset => '未设置 · 不发';

  @override
  String routeSwitchNote(String route) {
    return '$route 上的参数会留在 $route 名下，切回来原样恢复。联网搜索是模型的授权，不随线路变。';
  }

  @override
  String get routeSwitchConfirm => '切换';

  @override
  String get routeWebSearchPerRoute => '各线路';

  @override
  String get routeWebSearchNotSent => '当前线路不发联网搜索。开关保持开启，切到能发的线路时生效。';

  @override
  String get routeWebSearchSends => '这条线路会发出';

  @override
  String get routeWebSearchCannot => '这条线路发不出';

  @override
  String get routeWebSearchUntested => '会发出，但还没在这个平台上实测过';

  @override
  String get routeWebSearchUntestedNote => '当前线路会发出联网搜索，但这个平台是否照做还没实测过。回复里看不出搜索过的话，换到实测过的线路。';

  @override
  String get platformDashScope => '阿里云百炼';

  @override
  String get platformCustom => '自定义';

  @override
  String get routePrimaryCantRemove => '主线路不能关，先把别的线路设为主线路';

  @override
  String get routeEnableShort => '启用';

  @override
  String mergeFailed(String error) {
    return '合并失败，未做任何改动：$error';
  }

  @override
  String get mediaTokenPrices => '图像 Token 单价';

  @override
  String get mediaPriceUnknown => '留空表示未知，0 表示免费。文本使用上方输入和输出单价。';

  @override
  String get mediaImageInput => '图像输入';

  @override
  String get mediaImageCache => '图像缓存输入';

  @override
  String get mediaImageOutput => '图像输出';

  @override
  String get mediaVideoInput => '输入视频 · 美元/秒';

  @override
  String get mediaVideoPriceHint => '输入视频按输出分辨率和质量匹配单价；未配置的档位标记为费用不完整。';

  @override
  String get channelTokenPlan => '使用 Token Plan';

  @override
  String get channelTokenPlanHint => '生成与轮询使用渠道密钥，本地素材使用独立的上传凭证。';

  @override
  String get channelUploadEndpoint => '素材上传地址';

  @override
  String get channelUploadKey => '素材上传 API 密钥';

  @override
  String get channelUploadAccountHint =>
      '请使用北京地域的普通百炼密钥上传文件。相同内容会复用已有文件，并刷新下载链接。上传文件保留在你的账号中供复用，任务完成后可在文件管理中删除。';

  @override
  String get channelUploadRequired => '请填写独立上传 API 密钥及有效的非 Token Plan HTTPS 地址。';

  @override
  String get modelPresetLabel => '内置模型参数';

  @override
  String modelPresetMatched(String name) {
    return '已匹配：$name';
  }

  @override
  String modelPresetApplied(String name) {
    return '已套用：$name';
  }

  @override
  String get modelPresetNone => '未自动匹配到内置模型，可手动选择要套用的模型参数';

  @override
  String get modelPresetApply => '套用';

  @override
  String get modelPresetChoose => '选择预设';

  @override
  String get modelPresetPickerTitle => '选择内置模型参数';

  @override
  String get modelPresetSearchHint => '搜索模型名、ID 或厂商…';

  @override
  String get modelPresetThinkingTag => '支持思考';

  @override
  String get modelPresetDefaultPricingNote => '未选择计费组时，将自动按官方 API 默认定价计费。';

  @override
  String get feeGroupLoadOfficialPreset => '套用官方定价';

  @override
  String get feeGroupPresetPickerTitle => '官方 API 定价预设';

  @override
  String get modelDefaultPricingShort => '官方默认计费';

  @override
  String modelPresetReferencePrice(String price) {
    return '官方默认参考价：$price';
  }

  @override
  String get tokenBudget => 'Token 预算';

  @override
  String get behaviorAndExtensions => '行为与扩展';

  @override
  String get supportsMultimodalInput => '支持图像/视频输入（多模态）';

  @override
  String get supportsMultimodalInputDesc => '开启后归类为多模态模型，可用于提示词助手看图与 AI 重命名。';

  @override
  String get reasoningEffortNotSupportedShort => '当前模型与协议不支持推理参数';

  @override
  String get transportCompatibility => '传输兼容';

  @override
  String get transportStreamIgnoredShort => '已忽略';

  @override
  String transportSummary(String stream, String standard) {
    return '流式 $stream · 标准 $standard';
  }

  @override
  String get mediaModelChatControlsHiddenNote => '图像与视频模型不涉及对话上下文窗口、代理读图与文本推理阶梯，已自动隐藏无关设置。';

  @override
  String get prompts => '提示词';

  @override
  String get promptLibrary => '提示词库';

  @override
  String get newPrompt => '新建提示词';

  @override
  String get editPrompt => '编辑提示词';

  @override
  String get noPromptsSaved => '未保存提示词';

  @override
  String get createFirstPrompt => '创建第一个提示词';

  @override
  String get deletePromptConfirmTitle => '删除提示词？';

  @override
  String deletePromptConfirmMessage(String title) {
    return '确定要删除“$title”吗？';
  }

  @override
  String get title => '标题';

  @override
  String get tagCategory => '标签 (分类)';

  @override
  String get promptContent => '提示词内容';

  @override
  String get userPrompts => '用户提示词';

  @override
  String get refinerPrompts => '优化器提示词';

  @override
  String get systemTemplates => '系统模板';

  @override
  String get templateType => '模板用途';

  @override
  String get typeRename => '批量重命名';

  @override
  String get typeRefiner => '提示词优化';

  @override
  String get categoriesTab => '分类管理';

  @override
  String get addCategory => '添加分类';

  @override
  String get editCategory => '编辑分类';

  @override
  String get library => '提示词库';

  @override
  String get refiner => '优化器';

  @override
  String get selectionMode => '选择模式';

  @override
  String nSelected(int count) {
    return '已选择 $count 项';
  }

  @override
  String get categorize => '归类';

  @override
  String get bulkCategorize => '批量归类';

  @override
  String get selectCategoriesToApply => '选择要应用到所选提示词的分类：';

  @override
  String deleteNPromptsConfirm(int count) {
    return '删除 $count 个提示词？';
  }

  @override
  String get actionCannotBeUndone => '此操作无法撤销。';

  @override
  String deleteCategoryConfirmMessage(String name) {
    return '删除分类“$name”？其中的提示词将移至 General。';
  }

  @override
  String get moveToTop => '移到顶部';

  @override
  String get moveToBottom => '移到底部';

  @override
  String get addSystemTemplateHint => '在此添加用于优化器或批量重命名的系统模板。';

  @override
  String importFailed(String error) {
    return '导入失败：$error';
  }

  @override
  String get newTemplate => '新建模板';

  @override
  String get reorderDisabledWhileFiltered => '筛选或搜索时无法拖动排序';

  @override
  String get matchModeLabel => '匹配';

  @override
  String get matchAny => '任一';

  @override
  String get matchAllTags => '全部';

  @override
  String promptFilterSummary(int count, int matches) {
    return '$count 个分类筛选中 · 匹配 $matches 条';
  }

  @override
  String get promptEditorSubtitle => '保存后可在工作台右栏一键应用';

  @override
  String get categoryColorHint => '颜色只用来区分类别';

  @override
  String promptCount(int count) {
    return '$count 条提示词';
  }

  @override
  String get categoryDeleteNote => '删除分类时，它下面的提示词会落回 General，不会被删除。';

  @override
  String importFileSummary(String file, int count) {
    return '$file · $count 条';
  }

  @override
  String importMergeDetail(int current) {
    return '保留现有 $current 条，追加不重复的';
  }

  @override
  String importReplaceDetail(int current, int count) {
    return '删除现有 $current 条，只保留文件里的 $count 条';
  }

  @override
  String get promptLibraryEmptyHint => '把工作台里用顺手的提示词存下来，下次一键套用。';

  @override
  String get colorPresets => '预设';

  @override
  String get presetOutput => '产出';

  @override
  String get presetOutputPrompt => '提示词';

  @override
  String get presetOutputAnalysis => '分析文本';

  @override
  String get presetOutputAnalysisShort => '分析';

  @override
  String get presetOutputPromptHelp => '助手把结果做成提示词卡交付，带版本，可一键应用到工作台。';

  @override
  String get presetOutputAnalysisHelp => '助手按这条预设规定的结构直接在对话里回答，结果可复制。你明确要的时候，它仍然可以另给一条提示词。';

  @override
  String get settings => '设置';

  @override
  String get appearance => '外观';

  @override
  String get connectivity => '连接设置';

  @override
  String get application => '应用设置';

  @override
  String get proxySettings => '代理设置';

  @override
  String get enableProxy => '启用全局代理';

  @override
  String get proxyUrl => '代理地址 (host:port)';

  @override
  String get proxyUsername => '代理用户名 (可选)';

  @override
  String get proxyPassword => '代理密码 (可选)';

  @override
  String get language => '语言';

  @override
  String get themeAuto => '跟随系统';

  @override
  String get themeLight => '浅色模式';

  @override
  String get themeDark => '深色模式';

  @override
  String get themeColor => '主题色';

  @override
  String get themeColorHintCards =>
      '每张卡左半是亮色模式、右半是暗色模式，里面的按钮、开关、选中行都用该模式实际会画出的那个色号。两个色号各自校准过：亮色偏深保白字可读，暗色偏亮偏饱和，压在主色上的字改用同色相深墨。';

  @override
  String get themeColorHintDots => '每套主题色含亮色 / 暗色两个经过校准的色号：亮色模式用较深的那一个，暗色模式换成较亮、较饱和的那一个。长按色块可看色号。';

  @override
  String themeColorPair(String light, String dark) {
    return '亮 $light · 暗 $dark';
  }

  @override
  String get themeColorCustom => '自定义…';

  @override
  String get font => '字体';

  @override
  String get fontSystem => '系统默认';

  @override
  String get fontDownloadTitle => '下载字体';

  @override
  String get fontDownloadPrompt => '该字体未随应用打包，首次使用前需要下载一次。';

  @override
  String get fontDownloadAction => '下载';

  @override
  String get fontDownloading => '正在下载字体…';

  @override
  String get fontDownloadFailed => '字体下载失败，请检查网络后重试。';

  @override
  String get renderingGpu => '渲染 GPU';

  @override
  String get renderingGpuUnavailable => '无法获取';

  @override
  String get openGraphicsSettings => 'Windows 图形设置';

  @override
  String get reduceVisualEffects => '减少视觉效果';

  @override
  String get reduceVisualEffectsDesc => '关闭模糊效果，在核显或低性能 GPU 上获得更流畅的体验。';

  @override
  String get endpointUrl => '接口地址';

  @override
  String get apiKey => 'API 密钥';

  @override
  String get outputDirectory => '输出目录';

  @override
  String get notSet => '未设置';

  @override
  String get dataManagement => '数据管理';

  @override
  String get exportSettings => '导出设置';

  @override
  String get importSettings => '导入设置';

  @override
  String get openAppDataDirectory => '打开应用数据目录';

  @override
  String get mcpServerSettings => 'MCP 服务器设置';

  @override
  String get enableMcpServer => '启用 MCP 服务器';

  @override
  String get port => '端口';

  @override
  String get resetAllSettings => '重置所有设置';

  @override
  String get confirmReset => '重置所有设置？';

  @override
  String get resetWarning => '这将删除所有配置、模型和已添加的文件夹。此操作无法撤销。';

  @override
  String get resetEverything => '全部重置';

  @override
  String get settingsExported => '设置导出成功';

  @override
  String get settingsImported => '设置导入成功';

  @override
  String get exportOptions => '导出选项';

  @override
  String get includeDirectories => '包含目录配置';

  @override
  String get includeDirectoriesDesc => '工作台/浏览器目录及输出路径';

  @override
  String get includePrompts => '包含提示词';

  @override
  String get includePromptsDesc => '用户及系统提示词库';

  @override
  String get includeUsage => '包含用量统计';

  @override
  String get includeUsageDesc => 'API Token 消耗历史';

  @override
  String get exportNow => '立即导出';

  @override
  String get importOptions => '导入选项';

  @override
  String get notInBackup => '备份文件中不包含此项';

  @override
  String get importSettingsConfirm => '这将替换您当前所有的模型、渠道和分类。\n\n注意：提示词库不受此导入影响。请在提示词页面管理提示词数据。';

  @override
  String get importAndReplace => '导入并替换';

  @override
  String get importErrorPromptsOnly => '这是提示词库导出文件，不是完整备份。请在提示词页面导入。';

  @override
  String get importErrorNotABackup => '该文件不是有效的备份文件。请选择通过“导出设置”生成的文件。';

  @override
  String get importErrorNewerSchema => '该备份由更高版本的应用创建。请先升级应用后再导入。';

  @override
  String get importMode => '导入模式';

  @override
  String get merge => '合并';

  @override
  String get replaceAll => '全部替换';

  @override
  String get portableMode => '便携模式';

  @override
  String get portableModeDesc => '在应用程序文件夹中存储数据库和缓存 (需要重启)';

  @override
  String get restartRequired => '需要重启';

  @override
  String get restartMessage => '必须重启应用程序以应用对数据存储位置的更改。';

  @override
  String get enableNotifications => '启用系统通知';

  @override
  String get runSetupWizard => '运行设置向导';

  @override
  String get clearTempFiles => '清理临时文件';

  @override
  String get clearCookieHistory => '清除 Cookie 历史';

  @override
  String get clearCookieHistoryNote => '下载器记住的网站 Cookie';

  @override
  String get clearCookieHistoryConfirm => '清除下载器记住的所有网站 Cookie？已加入队列的下载不受影响。';

  @override
  String get cookieHistoryCleared => 'Cookie 历史已清除。';

  @override
  String get clearTempFilesConfirmTitle => '清理临时文件？';

  @override
  String clearTempFilesConfirmMessage(String size) {
    return '将删除 $size 的蒙版、裁剪副本、下载器缓存与视频缩略图。临时工作区中指向这些文件的条目会一并移除；你自己文件夹中的文件不受影响。';
  }

  @override
  String tempFilesCleared(String size) {
    return '已释放 $size。';
  }

  @override
  String get enableApiDebug => '开启 API 调试日志';

  @override
  String get apiDebugDesc => '将原始 API 请求和响应记录到文件中以便排查问题。警告：API 密钥等敏感数据可能会被记录。';

  @override
  String get openLogFolder => '打开日志目录';

  @override
  String get iosOutputRecommend => '建议：在 iOS 上保持默认。生成的图片可在“文件”App 中查看。';

  @override
  String get knowledgeBaseFolder => '知识库文件夹';

  @override
  String get kbOpenFolder => '打开文件夹';

  @override
  String get kbInvalidDir => '文件夹不存在';

  @override
  String get kbMissingEntry => '文件夹中缺少入口文件 README.md';

  @override
  String get assistantContextRatio => '助手摘要阈值';

  @override
  String get assistantContextRatioDesc => '提示词助手在上下文占用达到模型窗口的该比例时自动摘要对话，腾出空间继续工作。仅对已设置上下文大小的模型生效。';

  @override
  String get kbSubAgent => '知识库子代理';

  @override
  String get kbSubAgentDesc => '允许助手把知识库检索交给子代理，在独立上下文中通读文件，保持主对话轻量。实验性功能。';

  @override
  String get kbSubAgentModel => '子代理模型';

  @override
  String get kbSubAgentModelFollow => '跟随会话模型';

  @override
  String get kbSubAgentModelMissing => '绑定的模型已不存在——在重新选择之前，委托功能将被停用。';

  @override
  String get assistantRetention => '助手会话保留数量';

  @override
  String get assistantRetentionDesc => '超出数量的较旧提示词助手会话将被自动删除';

  @override
  String get about => '关于';

  @override
  String aboutVersion(Object version) {
    return '版本 $version';
  }

  @override
  String get aboutGithubRepo => 'GitHub 仓库';

  @override
  String get aboutViewSource => '查看源代码与发布版本';

  @override
  String get aboutPrivacyPolicy => '隐私政策';

  @override
  String get aboutPrivacyPolicyNote => '了解数据的使用、存储与共享方式';

  @override
  String get aboutLicense => '许可协议';

  @override
  String aboutCopyright(Object year, Object holder) {
    return '版权所有 © $year $holder，基于 MIT 许可协议发布。';
  }

  @override
  String aboutVersionBuild(Object version, Object build) {
    return '版本 $version · 构建 $build';
  }

  @override
  String get aboutChangelog => '更新日志';

  @override
  String get aboutChangelogNote => '每个版本的发布说明';

  @override
  String get aboutThirdParty => '第三方许可';

  @override
  String get aboutThirdPartyNote => '本应用所使用的开源组件';

  @override
  String get aboutFeedback => '反馈问题';

  @override
  String get aboutFeedbackNote => '提交前请附上下方的运行信息和日志片段';

  @override
  String get aboutActionOpen => '打开';

  @override
  String get aboutActionView => '查看';

  @override
  String get aboutRuntime => '运行信息';

  @override
  String get aboutRuntimeHint => '报问题时把这块整段复制进 issue。';

  @override
  String get aboutRuntimeCopied => '运行信息已复制';

  @override
  String get aboutMetaVersion => '版本';

  @override
  String get aboutMetaEngine => '引擎';

  @override
  String get aboutMetaPlatform => '平台';

  @override
  String get aboutMetaDataDir => '数据目录';

  @override
  String get aboutModelNotice => '本应用不附带任何模型权重；生成内容的权属与合规责任由各渠道服务条款约定。';

  @override
  String get themeMode => '主题模式';

  @override
  String get visualEffects => '效果';

  @override
  String get settingsGroupNotifications => '通知与日志';

  @override
  String get settingsGroupDirectories => '目录';

  @override
  String get settingsGroupAssistant => '助手';

  @override
  String get customAccentTitle => '自定义主题色';

  @override
  String get customAccentHint => '拖动色环或粘贴 hex 值';

  @override
  String get customAccentDerived => '推出的一对';

  @override
  String get customAccentPassed => '白字可用，主按钮保持白字。';

  @override
  String get customAccentInkFallback => '白字压不住，主按钮改用同色相深墨字。';

  @override
  String get customAccentFailed => '该颜色无法满足对比度要求。';

  @override
  String get fontFollowSystem => '跟随操作系统';

  @override
  String get fontNotDownloaded => '未下载';

  @override
  String get fontDownloadedOffline => '已下载 · 可离线使用';

  @override
  String get languageFollowSystem => '跟随系统语言';

  @override
  String get exportSettingsNote => '可选目录配置 / 提示词 / 用量记录；不含 API 密钥';

  @override
  String get clearTempFilesNote => '蒙版 · 裁剪副本 · 下载器缓存 · 视频缩略图';

  @override
  String get resetAllSettingsNote => '回到首次运行状态';

  @override
  String get resetIrreversible => '这一步不可撤销';

  @override
  String get proxyAppliesToAll => '对所有渠道请求生效';

  @override
  String get notificationsDesc => '任务完成或失败时弹出系统通知';

  @override
  String get mcpServerDesc => '让外部工具通过 MCP 调用本机能力';

  @override
  String get mcpComingSoon => '即将推出（当前版本未实现）';

  @override
  String get mcpLocalDescription => '允许本机 Agent 在应用运行时使用已配置的模型生成图像和视频。可能产生供应商费用。';

  @override
  String get mcpDesktopOnly => 'MCP 服务仅支持桌面平台。';

  @override
  String get mcpRunning => '运行中';

  @override
  String get mcpStopped => '已停止';

  @override
  String get mcpChanging => '正在更新服务…';

  @override
  String get mcpInvalidPort => '请输入 1024 至 65535 之间的端口。';

  @override
  String get mcpInvalidFolder => '每行必须是已存在文件夹的绝对路径。';

  @override
  String get mcpPortBusy => '无法启动服务，请选择可用端口后重新应用。';

  @override
  String get mcpSettingsError => '无法更新 MCP 设置，请重试。';

  @override
  String get mcpReferenceFolders => '允许读取的参考素材文件夹';

  @override
  String get mcpFoldersHint => '每行一个绝对路径。/folder/* 仅允许直接文件；/folder/** 或 /folder 包含子文件夹。留空则禁止本地文件。';

  @override
  String get mcpCredentialNote => '连接配置包含私密访问令牌，请仅提供给可信 Agent。更换令牌会断开现有客户端。';

  @override
  String get mcpApply => '应用设置';

  @override
  String get mcpCopyConfiguration => '复制连接配置';

  @override
  String get mcpCopied => '已复制';

  @override
  String get mcpRotateToken => '更换访问令牌';

  @override
  String get mcpTaskOrigin => '外部 Agent · MCP';

  @override
  String get gptImageGenerationSettings => '图像生成';

  @override
  String get gptImageTimeout => 'GPT Image 超时';

  @override
  String get gptImageTimeoutDesc => '超过此时长会提示响应较慢，但仍继续等待并保存迟到的结果，直到你取消。对新请求生效。';

  @override
  String gptImageTimeoutMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get aiConsentTitle => 'AI 数据共享';

  @override
  String get aiConsentRecipient => '实际接收方';

  @override
  String aiConsentConfiguredService(String address) {
    return '配置的服务：$address';
  }

  @override
  String aiConsentProxy(String address) {
    return '代理：$address';
  }

  @override
  String get aiConsentData =>
      '根据所用功能，请求可能包含提示词与对话历史、选定图片与蒙版、视频与音频、文件名与本地路径、知识库片段和工具结果。API Key 用于身份验证；接收方还会获得 IP 地址等网络信息。';

  @override
  String get aiConsentPurpose =>
      '该服务用于生成内容、助手、提示词优化和 AI 重命名，包括批量、重试、恢复的任务和 MCP 发起的请求。发现模型、查询任务状态与获取结果也会连接该服务。';

  @override
  String get aiConsentConsequences =>
      '允许后，本次安装将记住对该服务及接收方的授权。自定义地址和中转由地址的实际运营者处理，不一定是模型厂商，并适用其数据保留与训练政策。可在“设置 → 关于”撤回授权以阻止后续请求；已经发送的数据无法收回。';

  @override
  String get aiConsentDecline => '拒绝';

  @override
  String get aiConsentAllow => '允许共享';

  @override
  String get aiConsentManageNote =>
      '撤回会阻止后续 AI 请求，无法收回已发送的数据。“下次询问”仅允许再次弹出授权提示；已停止的任务需手动重试。授权不会随备份或整库迁移导入。';

  @override
  String get aiConsentEmpty => '尚无 AI 数据共享决定。首次连接前会请求授权。';

  @override
  String get aiConsentAllowed => '已允许';

  @override
  String get aiConsentBlocked => '已阻止';

  @override
  String get aiConsentRevoke => '撤回';

  @override
  String get aiConsentAskAgain => '下次询问';

  @override
  String get aiConsentSaveFailed => '无法保存决定，本次运行中仍会阻止请求。请在退出前重试。';

  @override
  String get aiConsentBlockedError => 'AI 数据共享已阻止。请在“设置 → 关于”检查授权，然后重试。';

  @override
  String get safetySettingsStoreDesc =>
      '仅支持这些参数的 Gemini 接口会使用下列阈值。此版本最低为中等过滤，旧任务参数也受此下限约束。Veo/Imagen 及其他服务按各自政策处理，无法在此验证其过滤效果。';

  @override
  String get safetyUnlockTitle => '解锁调整';

  @override
  String get safetyUnlockWarning =>
      '降低过滤强度可能使你接触有害或露骨内容。这些选项不能保证结果安全，也不会改变其他服务的政策。请理解影响后再确认；解锁不会改变当前值或重试任务。';

  @override
  String get safetyUnlockConfirm => '我已理解，解锁';

  @override
  String get contentSafetyReport => '反馈内容问题';

  @override
  String get contentSafetyReportNote =>
      '如生成内容存在有害问题，请联系 Joycai：joycai@joycai.cn，说明问题、应用版本及服务/模型。请勿发送 API Key、私人文件或违法影像。应用不会自动附加或发送任何内容。';

  @override
  String get contentSafetyEmail => '撰写邮件';

  @override
  String get contentSafetyCopyEmail => '复制邮箱';

  @override
  String get contentSafetyEmailCopied => '邮箱已复制';

  @override
  String get contentSafetyEmailFailed => '无法打开邮件应用，请复制邮箱后手动发送反馈。';

  @override
  String get macFullDiskAccess => '完全磁盘访问';

  @override
  String get macFullDiskAccessDescription => '访问目录仍需通过系统选择框授权。如果已授权目录被 macOS 隐私保护拦截，可按需开启完全磁盘访问。';

  @override
  String get macFullDiskAccessHelp => '查看授权说明';

  @override
  String get macFullDiskAccessInstructions =>
      '在「系统设置 → 隐私与安全性 → 完全磁盘访问权限」中添加本应用并开启，按系统提示重新打开应用。此权限允许访问隐私保护的数据，但不会关闭 App Sandbox，也不能代替目录授权。';

  @override
  String get macOpenSystemSettings => '打开系统设置';

  @override
  String get macPrivacySettingsOpenFailed => '无法打开系统设置，请手动前往「隐私与安全性 → 完全磁盘访问权限」。';

  @override
  String get macAuthorizedFolders => '已授权目录';

  @override
  String get macAuthorizedFoldersDesc => '查看或撤销此应用已保存的 macOS 文件夹访问权限。仅从功能配置中移除路径不会自动撤销系统权限。';

  @override
  String get macManageAuthorizedFolders => '管理权限';

  @override
  String get macNoAuthorizedFolders => '当前没有已保存的外部目录权限。';

  @override
  String get macAuthorizedFolderReadOnly => '只读';

  @override
  String get macRevokeFolderAccess => '撤销';

  @override
  String get macRevokeAllFolderAccess => '全部撤销';

  @override
  String get macAuthorizedFoldersLoadFailed => '无法读取已保存的目录权限。';

  @override
  String get macAuthorizedFoldersRevokeFailed => '无法撤销目录权限。';

  @override
  String get macAuthorizedFolderRevoked => '已撤销目录权限';

  @override
  String get macAuthorizedFoldersRevokedAll => '已撤销全部目录权限';

  @override
  String get proxyStatusEnabled => '已启用';

  @override
  String get proxyStatusDisabled => '已关闭';

  @override
  String get proxyOptionalTag => '可选';

  @override
  String get proxyTestConnection => '测试连通性';

  @override
  String get proxyTesting => '测试中…';

  @override
  String proxyTestSuccess(int ms) {
    return '代理连通正常 · $ms ms';
  }

  @override
  String get proxyTestInvalidAddress => '请输入有效的 host:port 代理地址。';

  @override
  String get proxyTestTimedOut => '连接超时，请检查代理服务是否运行。';

  @override
  String get proxyTestRefused => '代理端口拒绝连接。';

  @override
  String get proxyTestFailed => '无法连接到代理服务器。';

  @override
  String get mcpUnsavedChanges => '有未应用修改';

  @override
  String get mcpCopyEndpoint => '复制端点';

  @override
  String get mcpAccessToken => '访问令牌';

  @override
  String get mcpRevealToken => '显示令牌';

  @override
  String get mcpHideToken => '隐藏令牌';

  @override
  String get mcpCopyToken => '复制令牌';

  @override
  String get mcpTokenCopied => '访问令牌已复制';

  @override
  String get mcpEndpointCopied => '端点地址已复制';

  @override
  String get mcpFoldersViewList => '列表';

  @override
  String get mcpFoldersViewText => '纯文本';

  @override
  String get mcpAddFolder => '添加目录';

  @override
  String get mcpBrowseFolder => '选择文件夹';

  @override
  String get mcpFolderPathHint => '/path/to/references';

  @override
  String get mcpIncludeSubfolders => '包含子目录 (/**)';

  @override
  String get mcpFolderRecursive => '含子目录';

  @override
  String get mcpFolderDirectOnly => '仅当前目录';

  @override
  String get mcpFoldersEmpty => '暂无允许的文件夹。留空时，外部 Agent 无法读取本地参考素材。';

  @override
  String get mcpRemoveFolder => '移除目录';

  @override
  String get mcpRotateTokenConfirmTitle => '更换访问令牌？';

  @override
  String get mcpRotateTokenConfirmBody => '当前正在使用旧令牌的 MCP 客户端将立即断开连接，需要更新为新的连接配置。';

  @override
  String get mcpTokenRotated => '访问令牌已更换';

  @override
  String get shortcutGridMove => '移动并选中项目';

  @override
  String get shortcutGridExtend => '扩展项目选区';

  @override
  String get shortcutGridFocus => '仅移动项目焦点';

  @override
  String get shortcutGridToggle => '切换焦点项目的选择状态';

  @override
  String get shortcutNavigateToDestination => '切到第 1…9 个页面';

  @override
  String get shortcutShowShortcutPanel => '快捷键面板';

  @override
  String get shortcutOpenSettings => '设置';

  @override
  String get shortcutFocusSearch => '搜索文件';

  @override
  String get shortcutRefresh => '刷新';

  @override
  String get shortcutToggleLeftPanel => '显示 / 隐藏 目录栏';

  @override
  String get shortcutToggleStaging => '显示 / 隐藏 暂存栏';

  @override
  String get shortcutToggleConfigPanel => '显示 / 隐藏 参数栏';

  @override
  String get shortcutExitSearch => '退出搜索';

  @override
  String get shortcutSelectWorkbenchTool => '切换工具';

  @override
  String get shortcutPreview => '打开预览';

  @override
  String get shortcutRename => '重命名';

  @override
  String get shortcutDelete => '删除';

  @override
  String get shortcutRenameFolder => '重命名文件夹';

  @override
  String get shortcutDeleteFolder => '删除文件夹';

  @override
  String get shortcutSelectAll => '全选';

  @override
  String get shortcutClearSelection => '清空选区';

  @override
  String get shortcutCopyFileName => '复制文件名';

  @override
  String get shortcutRevealInFileManager => '在文件夹中显示';

  @override
  String get shortcutOpenWithSystem => '用默认应用打开';

  @override
  String get shortcutNewSubfolder => '新建子文件夹';

  @override
  String get shortcutsTitle => '键盘快捷键';

  @override
  String get shortcutsGroupGlobal => '全局';

  @override
  String get shortcutsGroupScreen => '当前页面';

  @override
  String get shortcutsGroupFiles => '文件操作';

  @override
  String get shortcutsPaneTree => '目录树';

  @override
  String get shortcutsPaneGrid => '文件网格';

  @override
  String get shortcutsPaneGallery => '画廊';

  @override
  String get shortcutsPaneStaging => '暂存栏';

  @override
  String get shortcutsPaneCanvas => '流程画布';

  @override
  String get shortcutWorkflowRun => '运行流程';

  @override
  String get shortcutWorkflowSave => '保存流程';

  @override
  String get shortcutWorkflowFitView => '适配画布';

  @override
  String get shortcutWorkflowAutoLayout => '自动整理节点';

  @override
  String get shortcutWorkflowUndo => '撤销流程编辑';

  @override
  String get shortcutWorkflowRedo => '重做流程编辑';

  @override
  String get shortcutWorkflowDeleteSelection => '删除选中节点或连线';

  @override
  String get shortcutWorkflowClearSelection => '取消选中或放弃连线';

  @override
  String shortcutsActiveRegion(String region) {
    return '活动区：$region';
  }

  @override
  String get shortcutsInactiveRegion => '当前不活动';

  @override
  String get shortcutsActiveRegionNote => '这一组只作用于活动区，也就是上面点名的那一块。点某个区即可把键盘交给它——正在听键的那个区，选中项画成强调色。';

  @override
  String get shortcutsClose => '关闭';

  @override
  String get shortcutsCustomise => '自定义键位';

  @override
  String get shortcutsCustomiseLater => '第二期';

  @override
  String get shortcutNextPane => '聚焦下一个可见栏';

  @override
  String get shortcutPreviousPane => '聚焦上一个可见栏';

  @override
  String get nativeMenuApp => 'Joycai Image AI Toolkits';

  @override
  String get nativeMenuAbout => '关于 Joycai Image AI Toolkits';

  @override
  String get nativeMenuSettings => '设置…';

  @override
  String get nativeMenuServices => '服务';

  @override
  String get nativeMenuHide => '隐藏 Joycai Image AI Toolkits';

  @override
  String get nativeMenuHideOthers => '隐藏其他';

  @override
  String get nativeMenuShowAll => '全部显示';

  @override
  String get nativeMenuQuit => '退出 Joycai Image AI Toolkits';

  @override
  String get nativeMenuEdit => '编辑';

  @override
  String get nativeMenuUndo => '撤销';

  @override
  String get nativeMenuRedo => '重做';

  @override
  String get nativeMenuCut => '剪切';

  @override
  String get nativeMenuCopy => '复制';

  @override
  String get nativeMenuPaste => '粘贴';

  @override
  String get nativeMenuPasteStyle => '粘贴并匹配样式';

  @override
  String get nativeMenuDelete => '删除';

  @override
  String get nativeMenuSelectAll => '全选';

  @override
  String get nativeMenuFind => '查找';

  @override
  String get nativeMenuFindPanel => '查找…';

  @override
  String get nativeMenuReplace => '查找并替换…';

  @override
  String get nativeMenuFindNext => '查找下一个';

  @override
  String get nativeMenuFindPrevious => '查找上一个';

  @override
  String get nativeMenuFindSelection => '使用所选内容查找';

  @override
  String get nativeMenuJumpSelection => '跳到所选内容';

  @override
  String get nativeMenuSpelling => '拼写和语法';

  @override
  String get nativeMenuShowSpelling => '显示拼写和语法';

  @override
  String get nativeMenuCheckDocument => '立即检查文稿';

  @override
  String get nativeMenuCheckTyping => '键入时检查拼写';

  @override
  String get nativeMenuCheckGrammar => '随拼写检查语法';

  @override
  String get nativeMenuCorrectSpelling => '自动纠正拼写';

  @override
  String get nativeMenuSubstitutions => '替换';

  @override
  String get nativeMenuShowSubstitutions => '显示替换';

  @override
  String get nativeMenuSmartCopy => '智能拷贝/粘贴';

  @override
  String get nativeMenuSmartQuotes => '智能引号';

  @override
  String get nativeMenuSmartDashes => '智能破折号';

  @override
  String get nativeMenuSmartLinks => '智能链接';

  @override
  String get nativeMenuDataDetectors => '数据检测器';

  @override
  String get nativeMenuTextReplacement => '文本替换';

  @override
  String get nativeMenuTransformations => '转换';

  @override
  String get nativeMenuUpperCase => '转换为大写';

  @override
  String get nativeMenuLowerCase => '转换为小写';

  @override
  String get nativeMenuCapitalize => '首字母大写';

  @override
  String get nativeMenuSpeech => '语音';

  @override
  String get nativeMenuStartSpeaking => '开始朗读';

  @override
  String get nativeMenuStopSpeaking => '停止朗读';

  @override
  String get nativeMenuView => '显示';

  @override
  String get nativeMenuFullScreen => '进入全屏幕';

  @override
  String get nativeMenuWindow => '窗口';

  @override
  String get nativeMenuMinimize => '最小化';

  @override
  String get nativeMenuZoom => '缩放';

  @override
  String get nativeMenuBringFront => '前置全部窗口';

  @override
  String get nativeMenuHelp => '帮助';

  @override
  String get workflowRestartHold => '此工作流在上次退出时仍在等待。继续执行可能产生费用。';

  @override
  String get workflowConfirmResume => '确认继续';

  @override
  String get taskCancellationSaveFailed => '无法保存取消状态，请检查任务列表和可用存储空间。';

  @override
  String get workflowRecoveryBlocked => '取消状态尚未保存，请检查存储空间后重新取消。';

  @override
  String get workflowResumeFailed => '无法恢复工作流，请检查存储空间后重试。';

  @override
  String get videoJobOriginMissing => '此视频任务未保存提交地址。任务编号已保留，但无法核实原服务。';

  @override
  String get videoJobOriginInvalid => '此视频任务的提交记录无效。若已保存任务编号，会将其保留以便恢复。';

  @override
  String get videoJobOriginChanged => '此视频任务的原模型或服务已变更或不可用。请恢复原配置后继续任务。';

  @override
  String get tasks => '任务';

  @override
  String get taskQueueManager => '任务队列管理';

  @override
  String get noTasksInQueue => '队列中没有任务';

  @override
  String get submitTaskFromWorkbench => '从工作台提交任务后在此处查看。';

  @override
  String taskId(String id) {
    return '任务 ID: $id';
  }

  @override
  String get pendingTasks => '待处理';

  @override
  String get processingTasks => '执行中';

  @override
  String get completedTasks => '已完成';

  @override
  String get failedTasks => '失败';

  @override
  String get clearCompleted => '清除已完成';

  @override
  String get clearAll => '清除全部';

  @override
  String get cancelAllPending => '取消所有等待中';

  @override
  String get cancelTask => '取消任务';

  @override
  String get removeFromList => '从列表中移除';

  @override
  String get images => '图像';

  @override
  String filesCount(int count) {
    return '$count 个文件';
  }

  @override
  String runningCount(int count) {
    return '$count 个正在运行';
  }

  @override
  String plannedCount(int count) {
    return '$count 个已计划';
  }

  @override
  String get taskCompletedNotification => '任务已完成';

  @override
  String get taskFailedNotification => '任务失败';

  @override
  String taskCompletedBody(String id) {
    return '任务 $id 已成功完成。';
  }

  @override
  String taskFailedBody(String id) {
    return '任务 $id 运行失败。';
  }

  @override
  String get queueSettings => '队列设置';

  @override
  String concurrencyLimit(int limit) {
    return '并发限制: $limit';
  }

  @override
  String taskTotalCount(int count) {
    return '共 $count 个任务';
  }

  @override
  String get filterAll => '全部';

  @override
  String get retryTask => '重试';

  @override
  String get resumeVideoJob => '继续原任务';

  @override
  String queuedPosition(int position) {
    return '排队第 $position 位';
  }

  @override
  String tookDuration(String duration) {
    return '用时 $duration';
  }

  @override
  String retryCount(int count) {
    return '重试次数: $count';
  }

  @override
  String get viewTaskLog => '查看日志';

  @override
  String get taskLogTitle => '任务日志';

  @override
  String get taskLogLive => '实时';

  @override
  String get noTaskLog => '该任务没有日志记录。';

  @override
  String get noTaskLogHint => '本次更新之前运行的任务不会保存日志。';

  @override
  String get taskLogCopied => '日志已复制到剪贴板';

  @override
  String get copyPrompt => '复制提示词';

  @override
  String taskLogLineCount(int count) {
    return '$count 行';
  }

  @override
  String get goToWorkbench => '前往工作台';

  @override
  String get copyAll => '复制全部';

  @override
  String get copiedAll => '已复制到剪贴板';

  @override
  String get noLogsYet => '这个任务还没有日志';

  @override
  String get sourceFiles => '源文件';

  @override
  String get requestParameters => '请求参数';

  @override
  String get outputPaths => '产物路径';

  @override
  String get copyError => '复制报错';

  @override
  String taskTotalShort(int count) {
    return '共 $count';
  }

  @override
  String get statusShortRunning => '执行';

  @override
  String get statusShortPending => '待';

  @override
  String get statusShortDone => '完成';

  @override
  String get statusShortFailed => '失败';

  @override
  String get sortNewestFirst => '最新在前';

  @override
  String get sortOldestFirst => '最早在前';

  @override
  String get sortSection => '排序';

  @override
  String get pinActiveTasks => '执行中与待处理置顶';

  @override
  String get restByCreatedTime => '其余按创建时间';

  @override
  String get createdAt => '创建';

  @override
  String get cancelledByUser => '已取消 · 手动';

  @override
  String get noRunningTasks => '没有执行中的任务';

  @override
  String get noPendingTasks => '没有待处理的任务';

  @override
  String get noCompletedTasks => '没有已完成的任务';

  @override
  String get noFailedTasks => '没有失败的任务';

  @override
  String filteredEmptyHint(int count) {
    return '当前筛选下没有任务，其余 $count 个任务未受影响。';
  }

  @override
  String get viewAllTasks => '查看全部';

  @override
  String get durationLabel => '用时';

  @override
  String get clearAllTasksTitle => '清除全部任务？';

  @override
  String clearAllRunningNote(int count) {
    return '包含 $count 个正在运行的任务';
  }

  @override
  String get clearAllKeepsFiles => '运行中的任务不受影响。已生成的文件保留在输出目录里，只是队列里的记录被清空。';

  @override
  String get taskNoOutputsFailed => '本次没有产物——任务在写入前就失败了';

  @override
  String get noTaskLogCancelledHint => '任务在开始执行前被取消，所以没有留下日志。';

  @override
  String get imageGenerationPreview => '生成预览 · 尚未保存';

  @override
  String get batchSubmit => '异步提交';

  @override
  String get batchSubmitHint => 'OpenAI Batch 费率 · 最长 24 小时 · 无实时预览，重开应用可取回结果。';

  @override
  String get batchWaiting => '云端处理中';

  @override
  String get batchRefresh => '刷新异步任务';

  @override
  String get batchRefreshAll => '刷新全部异步任务';

  @override
  String get batchModeAll => '全部方式';

  @override
  String get batchModeImmediate => '即时';

  @override
  String get batchModeAsync => '异步';

  @override
  String get batchCancelling => '正在取消远端任务';

  @override
  String get batchAttention => '需要处理 · 刷新以重试';

  @override
  String get batchRetrieving => '正在取回结果';

  @override
  String get batchLastRefresh => '上次刷新';

  @override
  String get batchProtected => '未结束的异步任务将被保留。';

  @override
  String get batchRetry => '重新生成（新请求）';

  @override
  String get batchStatusAttention => '需要处理';

  @override
  String get setupWizardTitle => '欢迎设置向导';

  @override
  String get welcomeMessage => '欢迎使用 Joycai 图像 AI 工具箱！让我们开始设置吧。';

  @override
  String get getStarted => '开始';

  @override
  String get stepStorage => '存储';

  @override
  String get setupCompleteMessage => '设置完成！尽情创作吧。';

  @override
  String get skip => '跳过';

  @override
  String get storageLocationDesc => '选择生成图像的保存位置。';

  @override
  String get addChannelOptional => '添加您的第一个 AI 渠道（可选）。';

  @override
  String get configureModelOptional => '为新渠道配置一个模型（可选）。';

  @override
  String get filenamePrefix => '文件名前缀';

  @override
  String get installationImportTitle => '迁入旧版数据';

  @override
  String get installationImportDescription =>
      '迁入渠道、密钥、提示词、历史、助手会话和私有素材。请选择包含 joycai_workbench.db 的旧数据文件夹，通常位于 Library/Application Support/cn.joycai.joycaiImageAiToolkits。外部目录需要重新授权。';

  @override
  String get installationImportSelect => '选择旧数据文件夹';

  @override
  String get installationImportAcknowledge =>
      '我已退出旧版，并会保持关闭。切换到迁入的数据，现有数据另行保留、不合并；继续进入应用后将恢复迁入的排队任务。';

  @override
  String get installationImportStart => '复制并切换';

  @override
  String get installationImportSkip => '继续使用当前数据';

  @override
  String get installationImportContinue => '进入迁入的应用';

  @override
  String get installationImportSuccess => '迁入完成。源数据和原沙盒数据均已保留。外部目录需要重新授权；MCP 已关闭，请重新配置后启用。';

  @override
  String get installationImportWorking => '正在复制并校验数据，请保持窗口开启。';

  @override
  String get installationImportInvalidSource => '请选择此沙盒之外的旧版数据文件夹。不支持符号链接或相互包含的目录。';

  @override
  String get installationImportNewerSchema => '该数据库由更新版本创建，请先更新应用再迁入。';

  @override
  String get installationImportSourceChanged => '复制期间源数据发生变化，请退出旧版后重试。';

  @override
  String get installationImportInvalidDatabase => '所选数据库已损坏，或不是支持的 Joycai 数据库。';

  @override
  String get installationImportIoError => '操作未完成。请检查目录访问权限和磁盘空间后重试。源数据和原有数据均已保留。';

  @override
  String get installationImportSchedule => '迁入旧版数据';

  @override
  String get installationImportScheduleDescription => '下次启动时打开整库迁入页面。请先退出旧版；确认迁入前不改变当前数据。';

  @override
  String get installationImportScheduled => '已安排迁入页面。请等待当前任务完成后，退出并重新打开本应用。';

  @override
  String get credentialRecoveryTitle => '暂时无法读取凭据';

  @override
  String get credentialRecoveryBody =>
      'Joycai 无法访问或验证受保护的凭据。请解锁 Mac 后重试。若仍然失败，请恢复原 macOS 用户账户及签名应用的钥匙串访问权限。重试不会清除凭据，请勿删除钥匙串项目。若无法恢复钥匙串访问或原包装密钥，可清除已保存凭据后在设置中重新输入；清除前会在数据目录的 credential-recovery 子目录保存数据库快照。';

  @override
  String get credentialRecoveryRetry => '重试';

  @override
  String get installationImportWindowsDescription =>
      '选择包含 joycai_workbench.db 的旧数据目录。Windows 站外安装的数据目录可在其设置中查看；启用便携模式时为程序所在目录。数据将复制到此包中，原数据保留。';

  @override
  String get credentialRecoveryWindowsBody =>
      'Joycai 无法验证此 Windows 用户的已保存凭据。请使用原 Windows 账户及用户配置文件重试。复制加密数据库不能用于转移凭据。重试不会清除凭据。如果无法恢复访问，可清除已保存凭据后在设置中重新输入。清除前会在数据目录的 credential-recovery 子目录保存数据库快照。';

  @override
  String get credentialRecoveryResetConsent =>
      '清除全部渠道密钥、代理密码及 MCP 令牌，保留渠道、提示词、历史和媒体。我会在设置中重新输入凭据；MCP 将保持关闭。';

  @override
  String get credentialRecoveryReset => '清除凭据并继续';

  @override
  String get credentialRecoveryDirectMacBody =>
      '此下载版无法解锁由签名版加密的凭据。你的数据和密钥未被修改。请使用原开发者身份签名的版本重新打开，以继续使用现有数据。如需迁移，请从原版本导出设置备份，并在独立安装中重新填写 API 密钥。完全磁盘访问不能授予钥匙串权限，请勿删除钥匙串项目或重置此数据库。';

  @override
  String get workbench => '工作台';

  @override
  String get wbModeImage => '图像';

  @override
  String get wbModeVideo => '视频';

  @override
  String get wbTools => '工具';

  @override
  String get tempWorkspace => '临时工作区';

  @override
  String get processResults => '处理结果';

  @override
  String get sectionSources => '来源';

  @override
  String get sectionResults => '结果';

  @override
  String get sectionWorkspace => '工作区';

  @override
  String get allSources => '全部来源';

  @override
  String get allResults => '全部结果';

  @override
  String get directories => '目录列表';

  @override
  String get addFolder => '添加文件夹';

  @override
  String get noFolders => '未添加文件夹';

  @override
  String get clickAddFolder => '点击“添加文件夹”开始扫描图像。';

  @override
  String get noImagesFound => '未找到图像';

  @override
  String get noResultsYet => '暂无结果';

  @override
  String get selectAll => '全选';

  @override
  String get importFromGallery => '从系统图库导入';

  @override
  String get takePhoto => '拍摄照片';

  @override
  String get clearTempWorkspace => '清空工作区';

  @override
  String get clearTempWorkspaceConfirmTitle => '清空临时工作区？';

  @override
  String clearTempWorkspaceConfirmMessage(int count) {
    return '将从临时工作区移除全部 $count 项。文件本身不会被删除。';
  }

  @override
  String get removeFromWorkspace => '从临时工作区移除';

  @override
  String get noImagesSelected => '未选择图像';

  @override
  String get imageLoadFailed => '图像加载失败';

  @override
  String get selectSourceDirectory => '选择源目录';

  @override
  String get removeFolderConfirmTitle => '移除文件夹？';

  @override
  String removeFolderConfirmMessage(String folderName) {
    return '确定要从列表中移除“$folderName”吗？';
  }

  @override
  String get thumbnailSize => '缩略图大小';

  @override
  String get thumbnailDisplay => '缩略图展示';

  @override
  String get thumbnailFitContain => '适应（完整显示）';

  @override
  String get thumbnailFitCover => '填充（裁切铺满）';

  @override
  String get moveToTrash => '移至回收站';

  @override
  String deleteFailed(String error) {
    return '删除失败: $error';
  }

  @override
  String get modelSelection => '模型选择';

  @override
  String get selectAModel => '选择一个模型';

  @override
  String get aspectRatio => '比例';

  @override
  String get resolution => '分辨率';

  @override
  String get imageSizeLabel => '尺寸';

  @override
  String get quality => '质量';

  @override
  String get promptExtend => '提示词扩写';

  @override
  String get promptExtendOn => '开启';

  @override
  String get promptExtendOff => '关闭';

  @override
  String get optionAuto => '自动';

  @override
  String get paramImageTask => '任务';

  @override
  String get paramMaxImages => '组图上限';

  @override
  String get paramOutputFormat => '格式';

  @override
  String get paramOptimizeMode => '提示词优化';

  @override
  String get paramWebSearch => '联网搜索';

  @override
  String get paramWatermark => '水印';

  @override
  String get taskGenerate => '生成';

  @override
  String get taskLayers => '拆图层';

  @override
  String get taskTransparent => '透明编辑';

  @override
  String get taskUpscale => '放大';

  @override
  String maxImagesUpTo(int count) {
    return '最多 $count 张';
  }

  @override
  String get optimizeStandard => '标准';

  @override
  String get optimizeFast => '极速';

  @override
  String get qualityLow => '低';

  @override
  String get qualityMedium => '中';

  @override
  String get qualityHigh => '高';

  @override
  String get qualityXhigh => '超高';

  @override
  String get qualityMax => '最高';

  @override
  String get mjVersion => '版本';

  @override
  String get mjMode => '模式';

  @override
  String get mjStylize => '风格化';

  @override
  String get mjChaos => '混乱度';

  @override
  String get referenceImagesNotSupported => '该模型不支持参考图，所选图片将被忽略。';

  @override
  String referenceImagesLimited(int count) {
    return '该模型最多支持 $count 张参考图，其余将被忽略。';
  }

  @override
  String get prompt => '提示词';

  @override
  String get promptHint => '在此输入提示词...';

  @override
  String get promptHistory => '历史记录';

  @override
  String get noPromptHistory => '暂无历史记录';

  @override
  String get noPromptHistoryDesc => '提交过的提示词会显示在这里。';

  @override
  String get usePrompt => '使用该提示词';

  @override
  String get applyPromptWarning => '将替换编辑器中当前的提示词。';

  @override
  String get clearPromptHistory => '清空历史记录';

  @override
  String get clearPromptHistoryConfirm => '确定清空全部历史记录吗？此操作无法撤销。';

  @override
  String get timeJustNow => '刚刚';

  @override
  String timeMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String get prefixHint => '例如：result';

  @override
  String get processPrompt => '处理提示词';

  @override
  String processImages(int count) {
    return '处理 $count 张图像';
  }

  @override
  String get useStreaming => '使用流式传输';

  @override
  String get useStreamingDesc => '实时 AI 响应（如果支持）';

  @override
  String get compressReferenceImages => '压缩参考图';

  @override
  String get compressReferenceImagesDesc => '超过 3MB 的图片重编码为 JPEG';

  @override
  String get taskSubmitted => '任务已提交至队列';

  @override
  String get comparator => '对比器';

  @override
  String get compareLayoutSideBySide => '左右并排';

  @override
  String get compareLayoutStacked => '上下并排';

  @override
  String get compareLayoutSlider => '滑动对比';

  @override
  String get compareSyncTransform => '同步缩放平移';

  @override
  String get comparatorEmptyHint => '从文件浏览器或任务结果发送，也可以直接从库中选择两张图';

  @override
  String get comparatorPickRaw => '选择原图';

  @override
  String get comparatorPickAfter => '选择效果图';

  @override
  String comparatorZoomSynced(int percent) {
    return '缩放 $percent% · 已同步';
  }

  @override
  String comparatorZoomIndependent(int percent) {
    return '缩放 $percent% · 独立';
  }

  @override
  String comparatorSizeReduction(String percent) {
    return '体积减少 $percent';
  }

  @override
  String comparatorSizeIncrease(String percent) {
    return '体积增加 $percent';
  }

  @override
  String get fileSize => '文件大小';

  @override
  String get sendToComparator => '发送至对比器';

  @override
  String get sendToComparatorRaw => '设置为对比原图';

  @override
  String get sendToComparatorAfter => '设置为对比效果图';

  @override
  String get sendToFirstFrame => '设置为视频首帧';

  @override
  String get sendToLastFrame => '设置为视频尾帧';

  @override
  String get sendToVideoReferences => '添加到视频参考图';

  @override
  String get sendToSelection => '添加到选中列表';

  @override
  String get sendToOptimizer => '发送到提示词助手';

  @override
  String get menuQuickMask => '蒙版';

  @override
  String get menuQuickCrop => '裁剪';

  @override
  String get menuQuickAssistant => '助手';

  @override
  String get menuSetAs => '设为';

  @override
  String get menuSetAsRaw => '原图 RAW';

  @override
  String get menuSetAsAfter => '结果 After';

  @override
  String get menuSetAsFirstFrame => '视频首帧';

  @override
  String get menuSetAsLastFrame => '视频尾帧';

  @override
  String get menuFileGroup => '文件';

  @override
  String get menuExportGroup => '导出';

  @override
  String get selectFromLibrary => '从库中选择';

  @override
  String get metadataSelectedNone => '未选中图像元数据';

  @override
  String get labelRaw => '原图';

  @override
  String get labelAfter => '效果图';

  @override
  String get cropAndResize => '裁剪与缩放';

  @override
  String get overwriteSource => '覆盖原图';

  @override
  String get overwriteConfirmTitle => '确定覆盖原图？';

  @override
  String get overwriteConfirmMessage => '此操作将永久修改原始文件，确定要继续吗？';

  @override
  String get overwriteConfirmSaveCopyInstead => '改为保存副本';

  @override
  String get overwriteConfirmSubtitle => '此操作无法撤销';

  @override
  String get overwriteConfirmKeepOriginalHint => '如需保留原图，可改用「保存副本」。';

  @override
  String overwriteUnsupportedFormat(String format) {
    return '无法覆盖 $format 文件——该格式只能读取、不能写入。请改用「保存副本」。';
  }

  @override
  String get saveToTempSuccess => '已保存至临时工作区';

  @override
  String get overwriteSuccess => '原图已更新';

  @override
  String get custom => '自定义';

  @override
  String get cropResizeFreeRatio => '自由';

  @override
  String get resize => '缩放';

  @override
  String get maintainAspectRatio => '保持纵横比';

  @override
  String get width => '宽度';

  @override
  String get height => '高度';

  @override
  String get sampling => '采样方式';

  @override
  String get reset => '重置';

  @override
  String cropResizeOriginalInfo(int width, int height, String size) {
    return '原图 $width×$height · $size';
  }

  @override
  String cropResizeCanvasLabel(String name) {
    return '$name（原图预览）';
  }

  @override
  String get cropResizeCropOnly => '裁剪';

  @override
  String cropResizeCropAndScale(int percent) {
    return '裁剪 + 缩放 $percent%';
  }

  @override
  String get cropResizeOutputPreview => '输出预览';

  @override
  String cropResizeOutputSummary(
    String originalSize,
    String outputSize,
    String operation,
    String sampling,
  ) {
    return '$originalSize → $outputSize · $operation · $sampling';
  }

  @override
  String cropResizeWillSaveTo(String path) {
    return '副本将存入 $path';
  }

  @override
  String get cropResizeTempWorkspaceLabel => '临时工作区';

  @override
  String get saveCopy => '保存副本';

  @override
  String get cropResizeSaveDestinationHint => '到工作区';

  @override
  String get cropResizeResample => '重采样';

  @override
  String get fitToWindow => '适应窗口';

  @override
  String get drawMask => '绘制蒙版';

  @override
  String get maskEditor => '蒙版编辑器';

  @override
  String get brushSize => '画笔大小';

  @override
  String get maskColor => '蒙版颜色';

  @override
  String get maskOpacity => '蒙版透明度';

  @override
  String get undo => '撤销';

  @override
  String get saveToTemp => '保存至工作区';

  @override
  String get binaryMode => '二值化模式';

  @override
  String maskSourceCaption(int width, int height) {
    return '蒙版 $width×$height';
  }

  @override
  String maskBrushBadge(String color, int size) {
    return '$color笔刷 · $size px';
  }

  @override
  String get maskOutputLabel => '输出';

  @override
  String maskOutputSummary(int width, int height) {
    return '遮罩 $width×$height · PNG（黑白）';
  }

  @override
  String maskCompositeOutputSummary(int width, int height) {
    return '合成图 $width×$height · PNG';
  }

  @override
  String maskWillSaveTo(String path) {
    return '遮罩将存入 $path';
  }

  @override
  String get maskSaveComposite => '保存合成图';

  @override
  String get maskSaveMask => '保存遮罩';

  @override
  String get maskSaved => '蒙版已保存至工作区';

  @override
  String maskSaveError(String error) {
    return '保存蒙版失败: $error';
  }

  @override
  String get promptOptimizer => '提示词助手';

  @override
  String get refinerModel => '优化模型';

  @override
  String get systemPrompt => '系统提示词';

  @override
  String get roughPrompt => '初步想法 / 提示词';

  @override
  String get applyToWorkbench => '应用到工作台';

  @override
  String get promptApplied => '提示词已应用到工作台';

  @override
  String refineFailed(String error) {
    return '优化失败: $error';
  }

  @override
  String get optChatHint => '描述你的想法或粘贴粗略提示词...';

  @override
  String get optSend => '发送';

  @override
  String get optNewSession => '新会话';

  @override
  String get optGeneratedImage => '助手生成的图片';

  @override
  String get optGeneratedImageUnavailable => '无法打开生成的图片。';

  @override
  String get optGeneratedImageUnsaved => '这张图片未能保存到会话。';

  @override
  String get optToolListImages => '查看了参考图列表';

  @override
  String optToolViewImage(String name) {
    return '查看了参考图：$name';
  }

  @override
  String get optPromptTitle => '优化提示词';

  @override
  String get optCopy => '复制';

  @override
  String get optPromptCopied => '提示词已复制到剪贴板';

  @override
  String get optViewed => 'AI 已查看';

  @override
  String get optRemoveImage => '移除图片';

  @override
  String get optEmptyImagesHint => '在图库中右键图片，选择“发送到提示词助手”即可添加到这里。';

  @override
  String get referenceImages => '参考图片';

  @override
  String get firstFrame => '首帧';

  @override
  String get lastFrame => '尾帧';

  @override
  String get generateVideo => '生成视频';

  @override
  String get frames => '帧控制';

  @override
  String get videoResolution => '视频分辨率';

  @override
  String get videoAspectRatio => '视频比例';

  @override
  String get videoSeconds => '时长';

  @override
  String get videoQualityStandard => '标准';

  @override
  String get videoQualityHigh => '高清';

  @override
  String get openInSystemPlayer => '在系统播放器中打开';

  @override
  String get dropVideoReferenceHere => '在此处拖入用于风格/内容参考的图片';

  @override
  String get executionLogs => '执行日志';

  @override
  String get saveToPhotos => '保存到系统相册';

  @override
  String get saveToGallery => '保存到相册';

  @override
  String get savedToPhotos => '已保存到系统相册';

  @override
  String saveFailed(String error) {
    return '保存失败: $error';
  }

  @override
  String get iosSandboxActive => 'iOS 沙盒模式生效';

  @override
  String get iosSandboxDesc => '在 iOS 上，请使用上方工具栏的“从系统图库导入”按钮将图片添加到临时工作区。';

  @override
  String get mobileSandboxActive => '移动端存储限制生效';

  @override
  String get mobileSandboxDesc => '在移动设备上，直接访问文件夹可能受限。建议使用上方工具栏的“从系统图库导入”按钮将图片添加到临时工作区。';

  @override
  String get tapToPick => '点击选取';

  @override
  String get goToGallery => '前往图库';

  @override
  String get binaryModeActive => '二值化模式已启用 — 背景已隐藏以导出纯净蒙版';

  @override
  String get imageSizeAuto => '自动';

  @override
  String get imageSizeCustom => '自定义';

  @override
  String get imageSizeRatio => '比例';

  @override
  String get imageSizeLongEdge => '长边';

  @override
  String get imageSizeWidth => '宽度';

  @override
  String get imageSizeHeight => '高度';

  @override
  String get safetySettings => 'Gemini 安全过滤';

  @override
  String get safetySettingsDesc =>
      '仅支持这些参数的 Gemini 接口会使用下列阈值（从严格到宽松），Veo/Imagen 不支持。其他服务按各自政策处理，本应用无法验证其过滤效果。下方显示当前已保存的选择。';

  @override
  String get safetyCategoryHarassment => '骚扰内容';

  @override
  String get safetyCategoryHateSpeech => '仇恨言论';

  @override
  String get safetyCategorySexuallyExplicit => '露骨色情';

  @override
  String get safetyCategoryDangerousContent => '危险内容';

  @override
  String get safetyThresholdBlockLowAndAbove => '屏蔽大部分';

  @override
  String get safetyThresholdBlockMediumAndAbove => '屏蔽一部分';

  @override
  String get safetyThresholdBlockOnlyHigh => '屏蔽少部分';

  @override
  String get safetyThresholdBlockNone => '全部不屏蔽';

  @override
  String get safetyThresholdOff => '关闭过滤';

  @override
  String get optModeSystemPrompt => '任务预设';

  @override
  String get optModeKnowledge => '知识库';

  @override
  String get knowledgeBase => '知识库';

  @override
  String get optKbNotConfigured => '知识库未配置或无效，请先在设置中选择知识库文件夹。';

  @override
  String get optToolListKnowledge => '浏览了知识库文件列表';

  @override
  String optToolReadKnowledge(String name) {
    return '阅读知识库：$name';
  }

  @override
  String get optHistory => '历史会话';

  @override
  String get optNoHistory => '暂无已保存的会话';

  @override
  String get optDeleteSessionConfirm => '确定永久删除该会话？';

  @override
  String get optKbEntryTooLarge =>
      '知识库的 README.md 占用了该模型上下文窗口的很大一部分。它每次请求都会重发，且摘要无法压缩它——请精简它，或改用窗口更大的模型。';

  @override
  String get optCompactedNotice => '较早的对话已压缩为摘要，以节省上下文。';

  @override
  String get optRoundLimitNotice => '助手在这条消息上已用完步骤上限，尚未给出最终答复。发送一条后续消息（例如“继续”）即可让它接着做。';

  @override
  String get optTruncatedTail => '回复在输出上限处被截断';

  @override
  String get optOpenModelSettings => '去模型设置调整最大输出';

  @override
  String get optTruncatedTitle => '交付被输出上限截断';

  @override
  String get optTruncatedBody =>
      '连续两次回复在交付时触及模型的输出 token 上限，本轮已停止，未执行任何半截的工具调用。请到模型设置里调高「最大输出」——提示词助手的一次交付约 6–8k tokens，且思考与正文共用该上限。';

  @override
  String get optAdjustOutputCap => '调整最大输出';

  @override
  String get optKbDistillRequested => '已请求：将本次调优经验总结进知识库。';

  @override
  String get optResultFeedbackAction => '反馈给助手';

  @override
  String get optResultFeedbackChatLabel => '结果图反馈';

  @override
  String get optResultFeedbackHint => '这张图哪里不符合预期？';

  @override
  String get optFeedbackSatisfied => '满意';

  @override
  String get optFeedbackUnsatisfied => '不满意';

  @override
  String get optFeedbackReasonPromptMismatch => '与提示不符';

  @override
  String get optFeedbackReasonComposition => '构图';

  @override
  String get optFeedbackReasonColorLight => '色彩 / 光线';

  @override
  String get optFeedbackReasonDetail => '细节崩坏';

  @override
  String get optFeedbackReasonStyle => '风格偏离';

  @override
  String get optFeedbackHintSatisfied => '哪一点做对了？写下来，助手下次会保留这些处理（可选）';

  @override
  String get optFeedbackHintUnsatisfied => '哪里不符合预期？越具体越好（可选）';

  @override
  String get optFeedbackRunPromptLabel => '本次运行的提示词';

  @override
  String get optFeedbackFooterNote => '写入这条提示词的运行记录；助手修改提示词时会参考';

  @override
  String get optSendFeedback => '发送反馈';

  @override
  String optFeedbackSendShortcut(String modifier) {
    return '${modifier}Enter 发送';
  }

  @override
  String optFeedbackRunToday(String time) {
    return '今天 $time';
  }

  @override
  String get optResultFeedbackSent => '已反馈给助手';

  @override
  String get optDistillAction => '总结本次经验';

  @override
  String get optDistillDisabledTooltip => '本次会话还没有 prompt 版本，先让助手优化一次';

  @override
  String optDistillCounts(int versions, int feedbacks) {
    return '$versions 个版本 · $feedbacks 条反馈';
  }

  @override
  String get optDistillAlreadyPending => '总结请求已在等待执行。';

  @override
  String get optResultImages => '结果图';

  @override
  String get optResultNoFeedback => '未反馈';

  @override
  String get optDistillDoneTitle => '本次经验已写入知识库';

  @override
  String get optSaveFinalPrompt => '将最终 prompt 存入提示词库';

  @override
  String get optTimelineTitle => '迭代时间线';

  @override
  String optTimelineCount(int count) {
    return '$count 版';
  }

  @override
  String get optFeedbackShort => '反馈';

  @override
  String get optPromptVersionLabel => '提示词';

  @override
  String get optImageMissing => '该会话的部分参考图已不存在，可重新添加后继续使用。';

  @override
  String get optRetry => '重试';

  @override
  String get optModeKnowledgeEdit => '维护';

  @override
  String optToolWriteKnowledge(String name) {
    return '建议更新知识库：$name';
  }

  @override
  String get kbEditProposedCreate => '新建文件';

  @override
  String get kbEditProposedUpdate => '更新文件';

  @override
  String kbEditScopeReplace(String heading) {
    return '替换小节 $heading';
  }

  @override
  String kbEditScopeAppend(String heading) {
    return '追加到小节 $heading';
  }

  @override
  String get kbEditScopeAppendEnd => '追加到文件末尾';

  @override
  String get kbEditApply => '写入文件';

  @override
  String get kbEditReject => '放弃';

  @override
  String get kbEditApplied => '已写入磁盘';

  @override
  String get kbEditRejected => '已放弃';

  @override
  String get kbEditFailedShort => '写入失败';

  @override
  String kbEditShow(int chars) {
    return '展开内容（$chars 字符）';
  }

  @override
  String get kbEditHide => '收起内容';

  @override
  String kbEditShrinkWarning(int oldChars, int newChars) {
    return '新内容比当前文件短很多（$oldChars → $newChars 字符），请先确认内容完整再写入。';
  }

  @override
  String kbEditFailed(String error) {
    return '写入失败：$error';
  }

  @override
  String kbScaffoldAlreadyInit(String name) {
    return '已初始化——该文件夹已有 $name，不会被改动。';
  }

  @override
  String get kbScaffoldCreate => '初始化';

  @override
  String kbScaffoldConfirm(String path) {
    return '将把 $path 初始化为知识库，并在其中创建示例规则文件。是否继续？';
  }

  @override
  String kbScaffoldDone(int created) {
    return '知识库已初始化：新建 $created 个文件。';
  }

  @override
  String kbScaffoldFailed(String error) {
    return '创建知识库失败：$error';
  }

  @override
  String get optAskUserTitle => '助手需要确认几个问题';

  @override
  String get optAskUserMultiHint => '可多选';

  @override
  String get optAskUserOtherHint => '其他 / 补充说明...';

  @override
  String get optAskUserConfirm => '发送回答';

  @override
  String get optAskUserAnswered => '已回答';

  @override
  String get optAskUserDismissed => '已在对话中继续';

  @override
  String optAgentSteps(int count) {
    return 'Agent 过程 · $count 步';
  }

  @override
  String optAgentStepsImages(int count) {
    return '查看 $count 张参考图';
  }

  @override
  String optAgentStepsDocs(int count) {
    return '阅读 $count 篇文档';
  }

  @override
  String optAgentStepsExpand(int count) {
    return '展开全部 $count 步';
  }

  @override
  String get optAgentStepsCollapse => '收起步骤';

  @override
  String get optPromptExpand => '展开全文';

  @override
  String get optPromptCollapse => '收起';

  @override
  String get optKbReady => '已初始化';

  @override
  String optKbTreeStats(int files, int dirs) {
    return '$files 篇文档 · $dirs 个目录';
  }

  @override
  String optKbContentUpdated(String time) {
    return '内容更新于 $time';
  }

  @override
  String get optKbRescan => '重新扫描';

  @override
  String get optKbCitedThisRound => '本轮引用';

  @override
  String optKbCitedAll(int count) {
    return '全部 $count 篇';
  }

  @override
  String get optKbCitedNone => '尚无引用';

  @override
  String get optCtxTitle => '上下文占用';

  @override
  String get optCtxSystemPrompt => '系统提示词';

  @override
  String get optCtxTools => '工具定义';

  @override
  String get optCtxHistory => '会话历史';

  @override
  String get optCtxRemaining => '剩余窗口';

  @override
  String get optCtxWindowUnknown => '窗口未设置';

  @override
  String get optCtxWindowUnlimited => '不限';

  @override
  String get optCtxWindowAssumed => '该模型未设置上下文窗口，此处按默认值估算。';

  @override
  String optAttachedImages(int count) {
    return '$count 张参考图随消息发送';
  }

  @override
  String get optSendHint => 'Enter 发送 · Shift+Enter 换行';

  @override
  String get optRefNumberingHint => '序号与提示词中引用的文件名对应，agent 可查看这些图片。';

  @override
  String get optRefReorderHint => '拖动卡片调整顺序。序号就是发给助手的顺序，也是提示词里引用的编号。';

  @override
  String get optRefReorderHintTouch => '长按卡片后拖动调整顺序。序号就是发给助手的顺序。';

  @override
  String get optRefReorderLocked => '助手回复中，结束后可调整顺序。';

  @override
  String get optRunning => '执行中';

  @override
  String optRunningStep(int count) {
    return '执行中 · 步骤 $count';
  }

  @override
  String get optAgentStepsRunning => 'Agent 过程 · 进行中';

  @override
  String get optAgentStepWorking => '正在执行下一步…';

  @override
  String optAgentStepStreaming(int count) {
    return '模型正在输出… 已接收 $count 字';
  }

  @override
  String optElapsedSeconds(int seconds) {
    return '已用 ${seconds}s';
  }

  @override
  String optElapsedMinutes(int minutes, int seconds) {
    return '已用 ${minutes}m ${seconds}s';
  }

  @override
  String get optChatBusyHint => 'Agent 正在执行，完成后可继续输入…';

  @override
  String get optAbort => '中断';

  @override
  String get optAbortHint => 'Esc 中断';

  @override
  String get optKbSearching => '检索中';

  @override
  String get optKbCitedRunning => '进行中';

  @override
  String get optSysPromptPick => '选择任务预设';

  @override
  String get optSysPromptSearch => '搜索预设…';

  @override
  String get optSysPromptUnsaved => '未保存';

  @override
  String get optSysPromptSave => '保存';

  @override
  String get optSysPromptReset => '重置';

  @override
  String get optSysPromptSaved => '预设已保存';

  @override
  String get optSysPromptHint => '写下希望助手遵循的指令…';

  @override
  String optSysPromptChars(int count) {
    return '$count 字';
  }

  @override
  String optSysPromptTokens(String tokens) {
    return '约 $tokens tokens';
  }

  @override
  String get optSysPromptNoKb => '此模式不读取知识库；助手仍会查看参考图，并可能向你提问。';

  @override
  String get kbEditNoChange => '此提议未改动文件内容。';

  @override
  String get kbEditPendingTitle => '待确认改动';

  @override
  String get kbEditWriteAll => '全部写入';

  @override
  String get kbEditDiscardAll => '全部丢弃';

  @override
  String kbEditConfirmAll(int count) {
    return '确认写入 $count 处';
  }

  @override
  String optKbDocCount(int count) {
    return '$count 篇';
  }

  @override
  String get optKbSearchDocs => '搜索文档…';

  @override
  String get optKbTreeEmpty => '这个知识库里还没有文档';

  @override
  String get optKbTreeScanFailed => '无法读取知识库文件夹';

  @override
  String get optKbTreeNoMatch => '没有匹配的文档';

  @override
  String get optKbTreeChanged => '已改';

  @override
  String get optKbTreeAdded => '新增';

  @override
  String optKbTreePending(int count) {
    return '$count 处改动待确认';
  }

  @override
  String get kbWritePolicyTitle => '写入权限';

  @override
  String get kbWriteAllow => '允许 agent 写入知识库';

  @override
  String get kbWriteConfirmEach => '写入前逐条确认';

  @override
  String get kbWriteBackup => '覆盖前保留 .bak 副本';

  @override
  String get kbWriteNoConfirmWarning => '关闭逐条确认后，agent 起草的内容会不经你过目直接写进文件。';

  @override
  String get wbToolComparatorShort => '对比器';

  @override
  String get wbToolMaskShort => '蒙版';

  @override
  String get wbToolCropShort => '裁剪';

  @override
  String get wbToolAssistantShort => '助手';

  @override
  String get wbToolGalleryShort => '画廊';

  @override
  String get galleryViewWorkspace => '工作区';

  @override
  String get galleryViewSourcesShort => '来源';

  @override
  String get galleryViewResultsShort => '结果';

  @override
  String get galleryDropTitle => '将图片拖放到此处…';

  @override
  String get galleryEmptyWorkspaceTitle => '拖放文件到此处';

  @override
  String get galleryEmptyWorkspaceDesc => '拖入图片或视频，加入临时工作区';

  @override
  String get galleryEmptySourceDesc => '该来源下没有受支持的图片';

  @override
  String get galleryScanning => '正在扫描文件…';

  @override
  String get wbGenerationConfig => '生成配置';

  @override
  String get selectionSendToAssistant => '发送到助手';

  @override
  String shareCount(int count) {
    return '分享 ($count)';
  }

  @override
  String get selectionReorderHint => '拖动重排 · 序号即送入模型的顺序';

  @override
  String get videoPlay => '播放';

  @override
  String get videoPause => '暂停';

  @override
  String get videoMute => '静音';

  @override
  String get videoUnmute => '取消静音';

  @override
  String get videoRetry => '重试';

  @override
  String get videoPlaybackFailed => '解码失败';

  @override
  String videoPlaybackFailedReason(String name) {
    return '文件不存在或编码不受支持：$name';
  }

  @override
  String get videoFrameOptional => '可选';

  @override
  String get videoDropOrPick => '拖入或点击选择';

  @override
  String videoReferenceDropMax(int count) {
    return '拖入参考图（最多 $count 张）';
  }

  @override
  String get optErrorTitle => '请求失败';

  @override
  String get optNotViewed => '尚未查看';

  @override
  String get optTimelineCurrent => '当前';

  @override
  String get optKbPathInvalidDesc => '路径已失效或无访问权限';

  @override
  String optKbEntryMissingShort(String file) {
    return '缺少 $file';
  }

  @override
  String get optKbNotConfiguredShort => '未配置';

  @override
  String get cropEmptyDesc => '请先在画廊中选择一张图片';

  @override
  String get maskEmptyDesc => '蒙版要画在一张图上';

  @override
  String get maskLoadFailedDesc => '文件可能已被移动或删除';

  @override
  String layerCanvasTitle(String name) {
    return '图层 · $name';
  }

  @override
  String layerCanvasSubtitle(int width, int height, int count) {
    return '底图 $width×$height · $count 层';
  }

  @override
  String layerCanvasSubtitleShort(int width, int height, int count) {
    return '$width×$height · $count 层';
  }

  @override
  String get layerShowBounds => '显示边框';

  @override
  String get layerFit => '适应';

  @override
  String get layerExport => '导出合成图';

  @override
  String get layerListLabel => '图层';

  @override
  String layerListCount(int count) {
    return '$count + 底图';
  }

  @override
  String get layerBase => '底图';

  @override
  String get layerShowAll => '全部显示';

  @override
  String get layerShow => '显示此层';

  @override
  String get layerHide => '隐藏此层';

  @override
  String layerPosition(int x, int y) {
    return '位置 $x, $y';
  }

  @override
  String layerSize(int width, int height) {
    return '尺寸 $width×$height';
  }

  @override
  String layerOrdinal(int index) {
    return '第 $index 层';
  }

  @override
  String layerUnnamed(int index) {
    return '图层 $index';
  }

  @override
  String get layerOpenThis => '打开此层';

  @override
  String get layerExported => '已导出合成图';

  @override
  String layerExportFailed(String error) {
    return '导出合成图失败：$error';
  }

  @override
  String get layerSetUnavailable => '这组图层的文件已不在';

  @override
  String get menuOpenLayers => '打开图层';

  @override
  String menuLayerCount(int count) {
    return '$count 层';
  }

  @override
  String get imageSizeTitle => '图像尺寸';

  @override
  String get imageSizeNotSet => '不设尺寸';

  @override
  String get imageSizeHintGpt => '交给模型决定';

  @override
  String imageSizeHintQwenShort(String tier) {
    return '跟随输入图 · $tier';
  }

  @override
  String imageSizeHintQwen(String size, String tier) {
    return '文生图出 $size；改图跟随输入图的比例，缩到 $tier 面积';
  }

  @override
  String imageSizeHintWan(String tier) {
    return '发 $tier';
  }

  @override
  String imageSizeKeywordHint(String ratio) {
    return '$ratio · 提交关键字';
  }

  @override
  String get imageSizeTierSection => '大小';

  @override
  String get imageSizeTierAreaTarget => '面积目标 · 不是关键字';

  @override
  String imageSizeSnapped(int step, String old, String value) {
    return '吸附到 $step 的倍数：$old → $value';
  }

  @override
  String imageSizeClampedDown(
    String old,
    String ratio,
    String mp,
    String max,
    int step,
    String value,
  ) {
    return '$old 在 $ratio 下是 $mp MP，超过上限 $max MP；沿 $step 网格降到 $value';
  }

  @override
  String imageSizeClampedUp(
    String old,
    String ratio,
    String mp,
    String min,
    int step,
    String value,
  ) {
    return '$old 在 $ratio 下是 $mp MP，低于下限 $min MP；沿 $step 网格升到 $value';
  }

  @override
  String imageSizeNoSolution(String limit) {
    return '长宽比超过 $limit，这个模型下无解';
  }

  @override
  String imageSizeRatioOverLimit(String ratio, String limit) {
    return '长宽比 $ratio 超过 $limit';
  }

  @override
  String get imageSizeOutOfRange => '这个尺寸超出模型可接受的范围';

  @override
  String imageSizeFixTo(String value) {
    return '改成 $value';
  }

  @override
  String imageSizeNotWrittenBack(String value) {
    return '值未写回；关闭浮层将保留上一个合法尺寸 $value';
  }

  @override
  String get imageSizeTypingHint => '输入中 · 离焦或 Enter 后校验';

  @override
  String get imageSizeSwap => '横竖互换';

  @override
  String imageSizeFellBack(String value, String model, String sentinel) {
    return '$value 在 $model 上不合法，已回到「$sentinel」';
  }

  @override
  String imageSizeBillingTier(String tier) {
    return '计费 $tier 档';
  }

  @override
  String imageSizeBillingCrossed(String tier, String area, String next) {
    return '超过 $tier 面积（$area），本次按 $next 档计价 · 按规格计费';
  }

  @override
  String get imageSizeRulesAllPass => '全部符合';

  @override
  String get imageSizeRulesPending => '待校验';

  @override
  String get imageSizeRuleFails => '不符';

  @override
  String imageSizeRuleMaxEdgeShort(int max) {
    return '长边 ≤ $max';
  }

  @override
  String imageSizeRuleMinEdgeShort(int min) {
    return '短边 ≥ $min';
  }

  @override
  String imageSizeAreaRef(int edge) {
    return '面积参考 $edge²';
  }

  @override
  String get imageSizeRecommendTable => '官方推荐表';

  @override
  String get imageSizeRecommendCorner => '比例 \\ 档';

  @override
  String get imageSizeRecommendHint => '点任一格＝同时设好两根轴。1:1 行提交的是档位关键字，其余格提交像素。';

  @override
  String get imageSizeLockRatio => '锁定比例';

  @override
  String get imageSizeFooter => '即时生效 · Esc 撤回 · Enter 关闭';

  @override
  String get imageSizeFooterBlocked => 'Esc 撤回';

  @override
  String get imageSizeFooterTyping => 'Enter 结算';

  @override
  String get imageSizeDone => '完成';

  @override
  String get imageSizeRatioDerived => '派生 · 跟着宽高走';

  @override
  String get imageSizeRatioAccepted => '自定义 · 已接受';

  @override
  String get optModeKnowledgeWrite => '出词';

  @override
  String get optModeUseFor => '用它来';

  @override
  String optModeBadge(String basis, String detail) {
    return '$basis · $detail';
  }

  @override
  String get optPresetBuiltinName => '通用优化';

  @override
  String get optModeLocked => '助手回复中 · 模式已锁定';

  @override
  String optModeSwitchTitle(String mode) {
    return '切换到「$mode」？';
  }

  @override
  String get optModeSwitchBody => '任务预设和知识库的对话不能接在一起，切换会开始一个新会话。当前会话已保存，可以随时从「历史会话」回来。';

  @override
  String get optModeSwitchStart => '开始新会话';

  @override
  String get optPresetCustom => '自定义指令';

  @override
  String get optPresetBuiltinBadge => '内置';

  @override
  String get optPresetBuiltinDesc => '不带专门指令：把粗略想法整理成可直接使用的图像 / 视频提示词。';

  @override
  String get optPresetBuiltinLocked => '内置指令不可编辑';

  @override
  String get optPresetSaveAs => '另存为预设…';

  @override
  String get optPresetEditInstructions => '查看 / 编辑指令';

  @override
  String get optPresetViewInstructions => '查看指令';

  @override
  String get optPresetManage => '在提示词库中管理预设';

  @override
  String get optPresetDiscardTitle => '丢弃未保存的改动？';

  @override
  String optPresetDiscardBody(String name) {
    return '「$name」的指令改过还没保存，换预设会丢掉这些改动。';
  }

  @override
  String get optPresetDiscardAction => '丢弃改动';

  @override
  String get optEmptyPresetTitle => '这次要做什么？';

  @override
  String get optEmptyPresetSub => '选一个任务预设，然后把想法发给助手。它会按需查看参考图，你可以多轮追问。';

  @override
  String optEmptyPresetAll(int count) {
    return '全部 $count 个预设…';
  }

  @override
  String get optEmptyPresetCreate => '去提示词库新建预设';

  @override
  String get optEmptyKbTitle => '按你的知识库写提示词';

  @override
  String get optEmptyKbSub => '助手先读知识库的文件地图，只翻这次用得上的规则文档。';

  @override
  String get optEmptyKbExample1 => '按知识库的规则，帮我写一条提示词：';

  @override
  String get optEmptyKbExample2 => '对照知识库，检查这条提示词哪里不合规：';

  @override
  String get optEmptyKbExample3 => '看一下参考图里的人物，按知识库的模板写成一条完整提示词。';

  @override
  String get optEmptyKbEditTitle => '维护你的知识库';

  @override
  String get optEmptyKbEditSub => '告诉助手要补什么、改什么。每处改动都会先给你看 diff，确认后才写入。';

  @override
  String get optEmptyKbEditExample1 => '新增一篇文档，记录这类画面的写法：';

  @override
  String get optEmptyKbEditExample2 => '检查知识库里有没有互相矛盾的规则。';

  @override
  String get optEmptyKbEditExample3 => '把入口文件里的文件地图更新到和实际目录一致。';

  @override
  String get optLeftDocs => '文档';

  @override
  String optLeftRefs(int count) {
    return '参考图 · $count';
  }

  @override
  String get optKbUseMaintainNotice => '已切到「维护」· 助手现在可以提议知识库改动';

  @override
  String get optKbUseWriteNotice => '已切到「出词」· 助手不再提议知识库改动';

  @override
  String get optPresetOutputPromptValue => '提示词 · 以提示词卡交付';

  @override
  String get optPresetOutputAnalysisValue => '分析文本 · 直接在对话里回答';

  @override
  String get optEmptyAnalysisTitle => '这次要看什么？';

  @override
  String get optEmptyAnalysisSub => '说清要看哪几张参考图、要提取什么。助手按这条预设规定的结构直接回答。';

  @override
  String get optEmptyAnalysisExample1 => '帮我识别一下参考图 1 的内容';

  @override
  String get optEmptyAnalysisExample2 => '结合参考图 1 和 2，描述服装的设计结构';

  @override
  String get optEmptyAnalysisExample3 => '除图片外，我补充以下信息：';

  @override
  String get optChatHintAnalysis => '说说要看哪张图、要提取什么…';

  @override
  String optResultMeta(int count) {
    return '$count 字 · Markdown';
  }

  @override
  String get optImagesNotOfferedTitle => '这个模型看不到图片';

  @override
  String optImagesNotOfferedBody(int count) {
    return '$count 张参考图没有交给它，回答只依据你写的文字。在右侧换一个能看图的模型，或到模型设置里确认它的图片输入能力。';
  }

  @override
  String get optImagesNotOfferedAction => '打开模型设置';

  @override
  String get generationSettings => '生成设置';

  @override
  String get generationOutputFiles => '输出文件';

  @override
  String get generationExecution => '任务执行';

  @override
  String get saveGenerationText => '保存提示词为 TXT';

  @override
  String get saveGenerationTextDesc => '在每个图像或视频旁保存同名 .txt，记录输入图像文件名和提示词。';

  @override
  String get generationSettingsDesc => '图像与视频生成共用。更改对新任务生效，并发限制立即生效。';

  @override
  String get paramImageThinkingLevel => '图像思考强度';

  @override
  String get imageThinkingMinimal => '最低';

  @override
  String get paramImageBackground => '背景';

  @override
  String get paramOutputCompression => '输出压缩（0–100）';

  @override
  String get imageBackgroundTransparent => '透明';

  @override
  String get imageBackgroundOpaque => '不透明';

  @override
  String get generationTransparentJpeg => '透明背景需要 PNG 或 WebP 格式。';

  @override
  String get paramPromptExtendMode => '提示词增强方式';

  @override
  String get promptExtendDirect => '直接增强';

  @override
  String get promptExtendAgent => '智能体（仅文生图）';

  @override
  String get generationWanEditSize => '万相图像编辑最高支持 2K。请选择 1K、2K，或总像素不超过 2048 × 2048 的尺寸。';

  @override
  String get generationAgentTextOnly => '智能体提示词增强仅支持文生图。编辑图像时请选择直接增强。';

  @override
  String get imageSizeFollowReference => '跟随参考图';

  @override
  String get imageSizeFollowReferenceHint => '采用最后一张参考图比例；无参考图时为正方形';

  @override
  String get paramImageComplexity => '构图复杂度';

  @override
  String get editVideo => '编辑视频';

  @override
  String get extendVideo => '延长视频';

  @override
  String get sourceVideo => '源视频';

  @override
  String get dropSourceVideo => '拖入或选择源视频';

  @override
  String get dropVideosOnly => '请拖入 MP4 或 MOV 视频';

  @override
  String get videoAdditionalReferences => '附加参考素材';

  @override
  String get videoAdaptiveHint => '建议使用自适应比例，固定比例可能改变构图。';

  @override
  String videoIntentPrefixHint(String prefix) {
    return '将自动附加：$prefix';
  }

  @override
  String get insertIntentPrefix => '插入前缀';

  @override
  String get videoIntentConflict => '提示词指定了不同的方向，将优先使用提示词中的明确指令。';

  @override
  String get videoBidirectionalHint => '请同时描述源视频之前与之后的片段。';

  @override
  String videoSmartBudget(String input, String limit) {
    return '输入 ${input}s · 智能输出 · 输入与输出合计上限 ${limit}s';
  }

  @override
  String videoFixedBudget(String input, String output, String limit) {
    return '输入 ${input}s + 输出 ${output}s · 合计上限 ${limit}s';
  }

  @override
  String videoExtensionEstimate(String seconds) {
    return '预计比源视频增加约 ${seconds}s。';
  }

  @override
  String get videoShortExtension => '建议使用智能时长，或选择比源视频更长的最终时长。';

  @override
  String get menuEditVideo => '编辑视频';

  @override
  String get menuExtendVideo => '延长视频';

  @override
  String get sendToVideoReferenceClips => '添加到参考视频';

  @override
  String modelDoesNotSupportVideoEdit(String models) {
    return '已载入源视频。请选择支持该操作的模型，当前模型未变更。可用模型：$models';
  }

  @override
  String videoReferenceToken(int number) {
    return '视频$number';
  }

  @override
  String imageReferenceToken(int number) {
    return '图$number';
  }

  @override
  String audioReferenceToken(int number) {
    return '音频$number';
  }

  @override
  String get generationRequestOptions => '请求与传输';

  @override
  String get outputConfigs => '输出配置';

  @override
  String outputConfigsEnabledCount(int enabled, int total) {
    return '$enabled/$total 已启用';
  }

  @override
  String get addOutputConfig => '添加输出';

  @override
  String get editOutputConfig => '编辑输出';

  @override
  String get outputConfigDialogSubtitle => '选择模型与生成参数；可添加多个输出配置以便并发对比。';

  @override
  String get outputConfigAlias => '配置别名（可选）';

  @override
  String get outputConfigAliasHint => '例如：高清透明底 / 快速草图';

  @override
  String get noOutputConfigs => '暂无输出配置';

  @override
  String get noOutputConfigsHint => '添加一个或多个模型配置，提交时将并发生成对比。';

  @override
  String get outputConfigModelUnavailable => '该模型已不可用，请重新选择模型或删除此配置。';

  @override
  String get duplicateOutputConfig => '复制';

  @override
  String get editOutputConfigTooltip => '编辑输出配置';

  @override
  String toggleOutputConfigLabel(String name) {
    return '启用或停用 $name';
  }

  @override
  String get addOutputConfigFirst => '请先添加输出配置';

  @override
  String get enableOutputConfigFirst => '请至少启用 1 项输出';

  @override
  String processPromptOutputs(int count) {
    return '处理提示词 · $count 项输出';
  }

  @override
  String processImagesOutputs(int outputs, int images) {
    return '并发生成 · $outputs 项输出（$images 张图）';
  }

  @override
  String tasksSubmittedCount(int count) {
    return '已提交 $count 个任务至队列';
  }

  @override
  String outputConfigValidationError(String model, String message) {
    return '$model: $message';
  }

  @override
  String gallerySortTooltip(String field, String direction) {
    return '排序方式：$field（$direction）';
  }

  @override
  String get wbImageProcessing => '抠图 / 拆分';

  @override
  String get ipCutout => '抠图';

  @override
  String get ipSegment => '分割';

  @override
  String get ipLayers => '拆图层';

  @override
  String get ipSources => '原图列表';

  @override
  String get ipPickSource => '选择原图';

  @override
  String get ipOriginal => '原图';

  @override
  String get ipResult => '结果';

  @override
  String get ipBoth => '并排';

  @override
  String get ipConfig => '处理配置';

  @override
  String get ipJumpConfig => '处理配置 ↓';

  @override
  String get ipSubject => '保留对象';

  @override
  String get ipSubjectHint => '描述想保留的对象';

  @override
  String get ipTargetCount => '目标数量';

  @override
  String get ipLayerCount => '前景层数';

  @override
  String ipTargetNumber(int number) {
    return '目标 $number';
  }

  @override
  String ipLayerNumber(int number) {
    return '图层 $number';
  }

  @override
  String get ipBackground => '补全背景';

  @override
  String get ipBottomToTop => '按从下到上的顺序命名前景层。';

  @override
  String get ipMark => '标记对象';

  @override
  String get ipMarkHint => '点击原图标记对象，最多八个点。';

  @override
  String get ipNoModel => '无可用模型';

  @override
  String get ipChooseModel => '选择可用模型';

  @override
  String get ipEmptySource => '先选择一张原图。';

  @override
  String get ipEmptyResult => '执行处理后可在这里预览和保存结果。';

  @override
  String get ipMissingTargets => '请填写每个要处理的对象。';

  @override
  String get ipLoadingSource => '正在打开原图…';

  @override
  String get ipRun => '开始处理';

  @override
  String ipRunProgress(int done, int total) {
    return '已处理 $done / $total';
  }

  @override
  String get ipCostHint => '每个输出会发起一次模型请求。位置和尺度由模型尽量保留，采用前请检查。';

  @override
  String get ipComposite => '合成预览';

  @override
  String get ipSavePng => '保存 PNG';

  @override
  String get ipSaved => '已保存 PNG';

  @override
  String get ipRerun => '重跑此项';

  @override
  String get ipRerunAll => '整组重跑';

  @override
  String get ipReview => '对比版本';

  @override
  String get ipCurrent => '当前版本';

  @override
  String get ipCandidate => '候选版本';

  @override
  String get ipNoCandidate => '生成候选后可对比。';

  @override
  String get ipCorrection => '补充修正说明（可选）';

  @override
  String get ipGenerateCandidate => '生成候选';

  @override
  String get ipAdopt => '采用候选';

  @override
  String get ipReviewScope => '只有采用候选后，当前结果才会被替换。';

  @override
  String get ipBadSource => '无法打开这张原图。请选择不超过 2400 万像素的静态图。';

  @override
  String get ipBadOutput => '模型未返回可用图像。';

  @override
  String get ipBadAlpha => '返回图像的透明度不符合要求。';

  @override
  String get ipBadAlignment => '返回画布的比例与原图不一致。';

  @override
  String get ipFailed => '处理失败。请检查模型配置或重试。';

  @override
  String get ipRetryRemaining => '重试失败项并继续';

  @override
  String get ipRestart => '重新开始';

  @override
  String get ipOpenCandidate => '查看候选';

  @override
  String get ipDiscardCandidate => '放弃候选';

  @override
  String get ipViewWorkspace => '查看工作区';

  @override
  String get ipRelink => '重新关联原图';

  @override
  String get ipSavedSteps => '已保存的步骤';

  @override
  String get ipInputChanged => '原图不可用或已变化，请重新关联同一张图后继续。';

  @override
  String get ipOutputMissing => '有已保存的结果文件缺失。';

  @override
  String get ipBaseChanged => '当前版本已变化，请基于当前版本生成新候选。';

  @override
  String get ipRateLimited => '请求达到服务限额，请稍后重试。';

  @override
  String get ipRouteChanged => '请检查原模型、线路和凭据后继续。';

  @override
  String get ipAlreadyRunning => '这张图在当前模式下已有任务排队或运行。';

  @override
  String get ipResendCost => '重新发送这一步可能产生额外费用。';

  @override
  String get ipConfirmResend => '重新发送';

  @override
  String get ipCharacterParts => '角色拆层';

  @override
  String get ipPreset => '拆解预设';

  @override
  String get ipPresetDetailed => '精细部件（10–12层）';

  @override
  String get ipPresetLight => '轻量核心（4–6层）';

  @override
  String get ipImageSize => '输出分辨率';

  @override
  String get ipRemoveBgFirst => '先抠除背景';

  @override
  String get ipTransparentDetected => '已检测到透明背景，默认跳过预处理抠图。';

  @override
  String get ipIncludeTwinTails => '拆分双马尾 / 长侧发';

  @override
  String get ipIncludeExpressions => '生成闭眼与张嘴差分';

  @override
  String get ipPartsList => '部件清单';

  @override
  String get ipAddCustomPart => '添加自定义部件';

  @override
  String get ipCustomPartDefault => '配饰';

  @override
  String get ipPartOptionalTag => '可选';

  @override
  String get ipPartCleanSource => '去背源图';

  @override
  String get ipPartBackHair => '后发';

  @override
  String get ipPartTwinTailL => '左双马尾 / 侧发';

  @override
  String get ipPartTwinTailR => '右双马尾 / 侧发';

  @override
  String get ipPartBody => '身体 / 服装';

  @override
  String get ipPartHeadBase => '脸部基底';

  @override
  String get ipPartEyeL => '左眼';

  @override
  String get ipPartEyeR => '右眼';

  @override
  String get ipPartEyeClosed => '闭眼差分';

  @override
  String get ipPartEyebrows => '眉毛';

  @override
  String get ipPartMouth => '闭嘴';

  @override
  String get ipPartMouthOpen => '张嘴差分';

  @override
  String get ipPartFrontHair => '前刘海 / 鬓角';

  @override
  String get ipToggleLayerVisibility => '切换图层可见性';

  @override
  String get ipQualityWarning => '质量提示';

  @override
  String get ipQualityPassed => '质量校验已通过';

  @override
  String ipQualityInteriorHole(int percent) {
    return '检测到内部封闭透明空洞（约占图层面积 $percent%）。';
  }

  @override
  String ipQualityAlignmentMismatch(int mae) {
    return '可见像素与原图存在偏差（RGB 误差 $mae）。';
  }

  @override
  String get ipQualityAlignmentOutside => '可见像素大部分落在原图角色轮廓之外。';

  @override
  String get ipQualityPositionDrift => '部件位置偏离预期五官区域。';

  @override
  String ipQualityLowCoverage(int percent) {
    return '合成图层仅覆盖角色轮廓的 $percent%，可能存在缺漏。';
  }

  @override
  String get ipGuidedRetry => '引导重绘此层';

  @override
  String get ipVisionModel => '视觉分析模型（可选）';

  @override
  String get ipNoVisionModel => '无可用多模态对话模型';

  @override
  String get ipAnalyzeCharacter => '识别特征与锚点';

  @override
  String get ipAnalyzingCharacter => '正在识别角色特征…';

  @override
  String get ipLandmarksDetected => '已识别五官锚点，已开启位置偏移校验。';

  @override
  String get ipAnalysisFallback => '锚点解析失败，已回退至默认胸像坐标。';

  @override
  String get ipExportKomaRigBundle => '导出 KomaRig 资产包';

  @override
  String ipExportBundleSuccess(int count) {
    return '已导出 $count 个部件图层与 rig.model.json。';
  }

  @override
  String get ipOpenLayerCanvas => '图层画布';

  @override
  String get ipConcurrency => '并发数';

  @override
  String ipRequestCountConcurrentHint(int count, int concurrency) {
    return '本次将发起 $count 次模型请求（最多 $concurrency 个并发）。';
  }

  @override
  String ipRequestCountHint(int count) {
    return '本次将顺序发起 $count 次模型请求。';
  }

  @override
  String get workflow => '流程';

  @override
  String get workflowUnsaved => '未保存';

  @override
  String get workflowSave => '保存';

  @override
  String get workflowSaved => '流程已保存';

  @override
  String get workflowRun => '运行流程';

  @override
  String get workflowForceRerun => '强制全量重跑';

  @override
  String get workflowCancel => '取消';

  @override
  String get workflowContinue => '确认并继续下游';

  @override
  String get workflowResume => '继续';

  @override
  String get workflowRetryNode => '重试此节点';

  @override
  String get workflowRunNodeOnly => '仅重跑此节点';

  @override
  String get workflowRunDownstream => '从此节点向下运行';

  @override
  String get workflowDeleteNode => '删除节点';

  @override
  String get workflowDeleteEdge => '断开连线';

  @override
  String get workflowAutoLayout => '自动整理';

  @override
  String get workflowFitView => '适配画布';

  @override
  String get workflowMinimap => '小地图';

  @override
  String get workflowUndo => '撤销';

  @override
  String get workflowRedo => '重做';

  @override
  String get workflowExportJson => '导出 JSON';

  @override
  String get workflowImportJson => '导入 JSON';

  @override
  String get workflowExportedNotice => '脱敏流程 JSON 已复制到剪贴板';

  @override
  String get workflowImportedNotice => '流程已导入';

  @override
  String workflowImportFailed(String error) {
    return '导入流程失败：$error';
  }

  @override
  String get workflowTabNodes => '节点';

  @override
  String get workflowTabAssets => '素材';

  @override
  String get workflowTabTemplates => '模板';

  @override
  String get workflowSavedWorkflows => '已保存流程';

  @override
  String get workflowNewFromTemplate => '从模板新建';

  @override
  String get workflowTemplateCosplay => 'Cosplay 双图合成';

  @override
  String get workflowTemplateCosplayDesc => '角色图 + 服装图 -> LLM 提示词审核 -> 双模型并行生图 -> 对比输出。';

  @override
  String get workflowTemplateBenchmark => '多模型对比测试';

  @override
  String get workflowTemplateBenchmarkDesc => '一段指令 -> LLM 提示词 -> 多模型并行出图对比。';

  @override
  String get workflowTemplateBlank => '空白流程';

  @override
  String get workflowTemplateBlankDesc => '从空白 DAG 画布开始编排。';

  @override
  String get workflowEmptyTitle => '画布为空';

  @override
  String get workflowEmptyDesc => '从左侧添加节点，或载入内置模板。';

  @override
  String get workflowNodeImageInput => '图片输入';

  @override
  String get workflowNodeTextInput => '任务提示词';

  @override
  String get workflowNodeLlmPrompt => 'LLM 提示词生成';

  @override
  String get workflowNodeImageGenerate => '图片生成';

  @override
  String get workflowNodeOutputPreview => '结果输出';

  @override
  String get workflowPortImage => '图片';

  @override
  String get workflowPortImageList => '图片组';

  @override
  String get workflowPortText => '文本';

  @override
  String get workflowPortVideo => '视频';

  @override
  String get workflowPortAudio => '音频';

  @override
  String get workflowPortIncompatible => '端口类型不匹配';

  @override
  String get workflowPortCycleError => '禁止循环连线';

  @override
  String get workflowPortConnected => '已连接';

  @override
  String get workflowBindUpstream => '添加上游输入';

  @override
  String get workflowNoUpstreamCandidates => '无兼容上游节点';

  @override
  String get workflowUpstreamBindings => '上游输入绑定';

  @override
  String get workflowStatusIdle => '待机';

  @override
  String get workflowStatusQueued => '排队中';

  @override
  String get workflowStatusRunning => '运行中';

  @override
  String get workflowStatusPausedForReview => '待审核';

  @override
  String get workflowStatusCached => '已缓存 · 0ms';

  @override
  String get workflowStatusCompleted => '已完成';

  @override
  String get workflowStatusFailed => '失败';

  @override
  String get workflowStatusCancelled => '已取消';

  @override
  String get workflowDirtyBadge => '待更新';

  @override
  String get workflowPickImage => '选择图片';

  @override
  String get workflowUseFromGallery => '画廊素材';

  @override
  String get workflowRoleLabel => '角色标签';

  @override
  String get workflowRoleCharacter => '角色本体';

  @override
  String get workflowRoleCostume => '服装/场景';

  @override
  String get workflowInstruction => '指令内容';

  @override
  String get workflowLoadFromLibrary => '从提示词库载入';

  @override
  String get workflowLlmMode => '执行模式';

  @override
  String get workflowLlmModeDirect => '单次直出';

  @override
  String get workflowLlmModeAgent => '助手代理';

  @override
  String get workflowSystemPrompt => '系统提示词';

  @override
  String get workflowUseKnowledgeBase => '启用知识库';

  @override
  String get workflowPauseForReview => '生成后暂停审核';

  @override
  String get workflowPauseBanner => '已暂停，确认提示词后继续执行下游生图。';

  @override
  String get workflowLockOverride => '锁定人工覆写';

  @override
  String get workflowGeneratedPrompt => '生成后提示词';

  @override
  String get workflowModel => '模型';

  @override
  String get workflowNoModelsHint => '尚未配置可用模型。';

  @override
  String get workflowGoToModels => '前往模型页';

  @override
  String get workflowStreaming => '流式输出';

  @override
  String get workflowAlias => '显示别名';

  @override
  String get workflowAutoSaveGallery => '自动回流画廊';

  @override
  String get workflowCompareSideBySide => '在工作台并排对比';

  @override
  String get workflowOpenFolder => '打开目录';

  @override
  String get workflowPreviewResult => '预览';

  @override
  String get workflowOverview => '流程概览';

  @override
  String get workflowValidation => '校验结果';

  @override
  String get workflowValidationOk => '流程校验通过，可运行';

  @override
  String workflowValidationCount(int count) {
    return '$count 项提示';
  }

  @override
  String get workflowRunHistory => '运行历史';

  @override
  String get workflowNoRunsYet => '暂无运行记录。';

  @override
  String workflowNodesCount(int count) {
    return '$count 个节点';
  }

  @override
  String workflowEdgesCount(int count) {
    return '$count 条连线';
  }

  @override
  String get workflowPipelineView => '流水线';

  @override
  String get workflowCanvasView => '画布';

  @override
  String workflowWaveLabel(int step) {
    return '第 $step 步';
  }

  @override
  String get workflowNodeTitleLabel => '节点标题';

  @override
  String get workflowNameLabel => '流程名称';

  @override
  String get workflowDeleteConfirmTitle => '删除此流程？';

  @override
  String get workflowDeleteConfirmBody => '将同时删除该流程的运行历史。';

  @override
  String get workflowIssueEmpty => '当前流程没有节点。';

  @override
  String get workflowIssueCycle => '检测到循环依赖。';

  @override
  String get workflowIssueDangling => '存在失效连线。';

  @override
  String get workflowIssueIncompatible => '端口类型不兼容。';

  @override
  String get workflowIssueMissingPort => '缺少必填输入连线。';

  @override
  String get workflowIssueMissingImage => '尚未选择图片。';

  @override
  String get workflowIssueMissingText => '尚未填写任务提示词。';

  @override
  String get workflowIssueMissingModel => '未配置模型。';

  @override
  String get workflowIssueMissingChannel => '未找到对应渠道。';

  @override
  String get workflowIssueMissingRoute => '当前线路不可用。';

  @override
  String get workflowPausedForReview => '待审核';

  @override
  String get workflowOpenInCanvas => '在流程画布中打开';

  @override
  String workflowNodesProgress(int done, int total) {
    return '$done/$total 节点';
  }

  @override
  String get workflowDefaultCosplayInstruction => '将图 1 的角色人物融入图 2 的服装与场景光影中，保持面部特征一致、自然肤质与真实织物纹理。';

  @override
  String get workflowDefaultBenchmarkInstruction => '暖色调黄昏逆光下的电影感人像，浅景深与细腻胶片颗粒。';

  @override
  String get workflowNodeImageMux => '图片整理';

  @override
  String get workflowNodeImageProcess => '图像处理';

  @override
  String get workflowTemplateCosplayProcess => 'Cosplay 合成 + 抠图精修';

  @override
  String get workflowTemplateCosplayProcessDesc => '图片整理 -> LLM 审核 -> 生图 -> 抠图/放大 -> 对比输出。';

  @override
  String get workflowMuxRoleNotes => '参考图角色说明';

  @override
  String get workflowMuxRoleNoteHint => '例如：角色本体 / 服装参考';

  @override
  String get workflowMuxEmptyHint => '请连入一张或多张图片以整理顺序与角色说明。';

  @override
  String workflowMuxImagesCount(int count) {
    return '$count 张图片';
  }

  @override
  String get workflowProcessOperation => '处理操作';

  @override
  String get workflowProcessOpCutout => '抠图';

  @override
  String get workflowProcessOpUpscale => '放大';

  @override
  String get workflowProcessOpSegment => '分割';

  @override
  String get workflowProcessOpLayers => '拆层';

  @override
  String get workflowProcessSize => '输出尺寸';

  @override
  String get workflowProcessSubject => '主体说明（可选）';

  @override
  String get workflowProcessSubjectHint => '例如：画面中的角色人物';

  @override
  String get workflowProcessSubjects => '主体列表（每行一个）';

  @override
  String get workflowProcessSubjectsHint => '分割需 2–8 个，NB3 拆层需 3–6 个';

  @override
  String get workflowProcessCorrection => '补充修整（可选）';

  @override
  String get workflowProcessCorrectionHint => '针对边缘、发丝或光影的额外说明';

  @override
  String get workflowOpenLayerCanvas => '在图层画布打开';

  @override
  String get workflowNoProcessModelsHint => '当前渠道没有支持该操作的模型。';

  @override
  String get workflowIssueUnsupportedOperation => '所选模型在当前线路上不支持该操作。';

  @override
  String get workflowIssueInvalidProcessSubjects => '主体数量不符合要求（分割 2–8 个，NB3 拆层 3–6 个）。';

  @override
  String get workflowBatchTab => '批处理';

  @override
  String get workflowBatchVariables => '变量节点';

  @override
  String get workflowBatchNoVariableNodes => '请先添加图片输入或任务提示词节点。';

  @override
  String get workflowBatchAddRow => '添加一行';

  @override
  String get workflowBatchAddImages => '批量添加图片';

  @override
  String get workflowBatchRowLabel => '行名称';

  @override
  String get workflowBatchSkipPause => '批处理时自动跳过 LLM 审核暂停';

  @override
  String workflowBatchRunCount(int count) {
    return '运行批处理 ($count)';
  }

  @override
  String get workflowBatchEmptyHint => '添加多组变量（如多套服装图或提示词），一次排队批量运行。';

  @override
  String workflowBatchProgress(int done, int total) {
    return '批处理 $done/$total';
  }

  @override
  String get workflowBatchResults => '批处理结果';

  @override
  String get workflowBatchRowFailed => '失败';

  @override
  String get workflowBatchUseDefault => '使用节点默认值';

  @override
  String get workflowRunStatusPartialFailed => '部分失败';

  @override
  String get workflowIssueDuplicateNodeId => '检测到重复的节点 ID。';

  @override
  String get workflowZoomIn => '放大';

  @override
  String get workflowZoomOut => '缩小';

  @override
  String get workflowAssetsEmpty => '图库暂无图片素材。';

  @override
  String get workflowSwitchWorkflow => '切换流程';

  @override
  String get workflowNew => '新建流程';

  @override
  String get workflowNewBlank => '新建空白流程';

  @override
  String get workflowRename => '重命名';

  @override
  String get workflowRenameTitle => '重命名流程';

  @override
  String get workflowRenameHint => '输入流程名称';

  @override
  String get workflowRenamed => '流程已重命名';

  @override
  String get workflowDuplicate => '复制副本';

  @override
  String get workflowDuplicated => '已创建流程副本';

  @override
  String workflowCopyName(String name) {
    return '$name (副本)';
  }

  @override
  String get workflowSavedState => '已保存';

  @override
  String get workflowDeleteCurrent => '删除流程';

  @override
  String get workflowDeleted => '流程已删除';

  @override
  String get workflowDeletedResetBlank => '已删除最后一个流程，并自动创建了空白流程';

  @override
  String get workflowToggleLeftPanel => '切换左侧面板';

  @override
  String get workflowToggleRightPanel => '切换右侧检查器';

  @override
  String workflowDeleteConfirmNamed(String name) {
    return '确定删除「$name」及其运行历史吗？';
  }

  @override
  String get workflowPickFromGallery => '从画廊选择';

  @override
  String get workflowPickFromFiles => '从文件导入…';

  @override
  String get workflowGalleryPickerTitle => '从画廊选择图片';

  @override
  String get workflowGalleryPickerMultiTitle => '从画廊批量添加图片';

  @override
  String get workflowGallerySearchHint => '按文件名或目录筛选…';

  @override
  String workflowGallerySelectedCount(int count) {
    return '已选 $count 张';
  }

  @override
  String get workflowGalleryUseSelected => '使用此图片';

  @override
  String workflowGalleryAddSelected(int count) {
    return '添加 $count 张图片';
  }

  @override
  String get workflowGalleryEmptyHint => '当前视图暂无图片，可切换来源、添加文件夹或从本地文件导入。';

  @override
  String get workflowClearImage => '清除图片';

  @override
  String get workflowInspectorNodeSettings => '节点参数';

  @override
  String get workflowInspectorActions => '快捷操作';

  @override
  String get workflowInspectorReviewSection => '提示词审核';

  @override
  String get workflowInspectorOutputSection => '输出结果';

  @override
  String get workflowBatchRowsSection => '批处理队列';

  @override
  String get workflowNodeEnabled => '启用此节点';

  @override
  String get workflowEnableNode => '启用节点';

  @override
  String get workflowDisableNode => '关闭节点';

  @override
  String get workflowStatusDisabled => '已关闭';

  @override
  String get workflowStatusSkipped => '已跳过';

  @override
  String get workflowDisabledDownstreamHint => '此节点已关闭，依赖它的下游节点将不会运行。';

  @override
  String get workflowUpstreamDisabledHint => '因上游节点已关闭，此节点将被跳过。';

  @override
  String get workflowIssueAllNodesDisabled => '所有节点均已关闭。';

  @override
  String get workflowNodePromptMerge => '提示词合并';

  @override
  String get workflowPortPromptA => '提示词 A';

  @override
  String get workflowPortPromptB => '提示词 B';

  @override
  String get workflowPromptMergeSeparator => '分隔符';

  @override
  String get workflowPromptMergeSepDoubleNewline => '空行（\\n\\n）';

  @override
  String get workflowPromptMergeSepNewline => '换行（\\n）';

  @override
  String get workflowPromptMergeSepComma => '逗号（, ）';

  @override
  String get workflowPromptMergeSepSpace => '空格';

  @override
  String get workflowPromptMergeSepCustom => '自定义';

  @override
  String get workflowPromptMergeCustomSepLabel => '自定义分隔符';

  @override
  String get workflowPromptMergeCustomSepHint => '例如：\" | \" 或 \"; \"';

  @override
  String get workflowPromptMergeFallbackA => '默认提示词 A';

  @override
  String get workflowPromptMergeFallbackB => '默认提示词 B';

  @override
  String get workflowPromptMergeHint => '连入提示词 A 和/或 B，合并为一段文本输出。';

  @override
  String get workflowPromptMergePreview => '合并结果';

  @override
  String get workflowNodeGroupInput => '输入';

  @override
  String get workflowNodeGroupPrompt => '提示词';

  @override
  String get workflowNodeGroupImage => '图像';

  @override
  String get workflowNodeGroupOutput => '输出';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get fileBrowser => '檔案瀏覽器';

  @override
  String get rename => '重新命名';

  @override
  String get renameFile => '重新命名檔案';

  @override
  String get newFilename => '新檔案名稱';

  @override
  String get renameSuccess => '重新命名成功';

  @override
  String renameFailed(String error) {
    return '重新命名失敗: $error';
  }

  @override
  String get renameHintKeys => 'Enter 確認 · Esc 取消';

  @override
  String get renameExtensionLocked => '副檔名';

  @override
  String get renameExtensionUnlock => '解鎖以修改副檔名';

  @override
  String get renameExtensionRelock => '鎖定副檔名';

  @override
  String renameConflict(String name) {
    return '此資料夾已有 $name';
  }

  @override
  String renameTooLong(int max) {
    return '名稱超過 $max 個字元';
  }

  @override
  String get fileAlreadyExists => '已存在同名檔案';

  @override
  String get noFilesFound => '未找到任何檔案';

  @override
  String get sortBy => '排序方式';

  @override
  String get sortName => '名稱';

  @override
  String get sortDate => '修改日期';

  @override
  String get sortType => '檔案類型';

  @override
  String get sortAsc => '升序';

  @override
  String get sortDesc => '降序';

  @override
  String get catAll => '全部';

  @override
  String get catImages => '圖片';

  @override
  String get catVideos => '影片';

  @override
  String get catAudio => '音訊';

  @override
  String get catText => '文字';

  @override
  String get catOthers => '其他';

  @override
  String get openWithSystemDefault => '使用系統預設值開啟';

  @override
  String get aiBatchRename => 'AI 批量重新命名';

  @override
  String get generateSuggestions => '產生建議';

  @override
  String get searchFilesHint => '搜尋檔案名稱…';

  @override
  String get deselectAllDirectories => '取消全部目錄選擇';

  @override
  String get aiRenameInstructionsHint => '例如：保留原始副檔名、轉換為拼音…';

  @override
  String get noTemplateSelected => '未選擇模板';

  @override
  String get selectTemplateFirst => '請先選擇一個重新命名模板。';

  @override
  String get addToSelection => '新增至選取項目';

  @override
  String get removeFromSelection => '從選取項目中移除';

  @override
  String imagesSelected(int count) {
    return '已選取 $count 個';
  }

  @override
  String get featureLimitedOnMobile => '功能受限於行動裝置';

  @override
  String get fileBrowserDesktopOnlyDesc => '由於作業系統沙盒限制，進階檔案瀏覽器和批次重新命名功能僅適用於桌面版本。';

  @override
  String get fileBrowseriOSHint => '請使用系統「檔案」App 來管理您產生的圖像。';

  @override
  String get fileBrowserAndroidHint => '請使用裝置的檔案管理員來整理檔案。';

  @override
  String get stagingArea => '暫存區';

  @override
  String get addToStaging => '加入暫存區';

  @override
  String get removeFromStaging => '從暫存區移除';

  @override
  String get stagedBadge => '已暫存';

  @override
  String get clearStaging => '清空';

  @override
  String get stagingEmptyTitle => '暫存區是空的';

  @override
  String get stagingEmptyDesc => '選取檔案後點「加入暫存區」，把要搬運的檔案先記在這裡 —— 只做標記，不移動任何檔案。切換目錄、篩選或重新啟動應用都不會丟。';

  @override
  String get stagingTarget => '目標目錄';

  @override
  String get stagingNoTarget => '未指定';

  @override
  String get stagingTargetHint => '在左欄勾選要瀏覽的資料夾，它就會成為目標目錄；也可以在資料夾上按右鍵「移動 / 複製到此」，或把檔案直接拖到資料夾上。';

  @override
  String stagingRestored(int count) {
    return '已從上次工作階段恢復 $count 項';
  }

  @override
  String get stagingSameAsTarget => '與目標相同 · 執行時跳過';

  @override
  String get stagingMissing => '已失效';

  @override
  String stagingClearMissing(int count) {
    return '清理失效項 ($count)';
  }

  @override
  String get moveHere => '移動到此';

  @override
  String get copyHere => '複製到此';

  @override
  String moveCountHere(int count) {
    return '移動 $count 項到此';
  }

  @override
  String copyCountHere(int count) {
    return '複製 $count 項到此';
  }

  @override
  String stagingItemsCount(int count) {
    return '$count 項';
  }

  @override
  String stagingMissingCount(int count) {
    return '$count 項失效';
  }

  @override
  String stagingAtTargetCount(int count) {
    return '$count 項已在目標目錄（將跳過）';
  }

  @override
  String get onlyThisDirectory => '僅看此目錄';

  @override
  String get pasteNoDestination => '請先指定目標目錄';

  @override
  String get pasteDestinationGone => '目標目錄已不存在';

  @override
  String get pasteNothingToDo => '沒有可搬運的檔案';

  @override
  String get conflictsTitle => '同名衝突';

  @override
  String get conflictSkip => '跳過';

  @override
  String get conflictOverwrite => '覆蓋';

  @override
  String get conflictRename => '自動改名';

  @override
  String get conflictReasonExists => '目標目錄中已存在';

  @override
  String get conflictReasonDuplicate => '另一個暫存檔案同名';

  @override
  String get conflictReasonSameLocation => '已在此目錄中';

  @override
  String get conflictReasonMissing => '來源檔案已不存在';

  @override
  String pasteProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String get pasteCancelledTitle => '搬運已取消';

  @override
  String pasteSucceededCount(int count) {
    return '成功 $count 項';
  }

  @override
  String pasteSkippedCount(int count) {
    return '跳過 $count 項';
  }

  @override
  String pasteFailedCount(int count) {
    return '失敗 $count 項';
  }

  @override
  String renameSubtitleFiles(int files, int dirs) {
    return '$files 個檔案 · 來自 $dirs 個目錄';
  }

  @override
  String get renameSectionModel => '模型';

  @override
  String get renameSectionTemplate => '命名範本';

  @override
  String get renameSectionInstructions => '補充指令';

  @override
  String renameBatchEstimate(int files, int size, int batches) {
    return '$files 個檔案 · 每批 $size · 預計 $batches 批';
  }

  @override
  String get renameStopGenerating => '中斷生成';

  @override
  String get renameRegenerate => '重新生成';

  @override
  String get renameFilterAll => '全部';

  @override
  String get renameFilterConflicts => '衝突';

  @override
  String get renameFilterSkipped => '已跳過';

  @override
  String get renameNextConflict => '下一個衝突';

  @override
  String get renameEmptyTitle => '還沒有建議';

  @override
  String renameEmptyDesc(int files, int batches, int size) {
    return '在左側選好模型與命名範本後點「生成建議」。$files 個檔案將按每批 $size 個分 $batches 批提交，生成過程中即可開始逐項審閱。';
  }

  @override
  String get renameGenerating => '正在生成建議';

  @override
  String renameBatchProgress(int batch, int total, int done, int files) {
    return '第 $batch / $total 批 · 已產出 $done / $files 條';
  }

  @override
  String get renameStop => '中斷';

  @override
  String renameProducedHint(int count) {
    return '已產出 $count 條 · 生成完成前可先審閱，不能套用';
  }

  @override
  String renameSuggestionsCount(int count) {
    return '$count 條建議';
  }

  @override
  String renameSkippedCount(int count) {
    return '已跳過 $count';
  }

  @override
  String renameConflictsPending(int count) {
    return '$count 個衝突待處理 · 未決衝突不會被套用';
  }

  @override
  String renameApplyCount(int count) {
    return '套用 $count 項重新命名';
  }

  @override
  String renameApplyShort(int count) {
    return '套用 $count 項';
  }

  @override
  String get renameDuplicateBadge => '重名';

  @override
  String get renameSkippedBadge => '已跳過';

  @override
  String get renameRenamedBadge => '已改名';

  @override
  String get renameActionSkip => '跳過';

  @override
  String get renameActionEdit => '就地改名';

  @override
  String get renameActionUndo => '撤銷跳過';

  @override
  String get renameConflictAutoRename => '改名';

  @override
  String get renameOverwriteDuplicateHint => '這個名稱是清單裡另一列要用的——磁碟上還沒有這個檔案，沒有東西可覆蓋。請替其中一列改名或跳過。';

  @override
  String get renameNoModelsTitle => '沒有可用的語言模型';

  @override
  String get renameNoModelsDesc => '批次重新命名需要一個對話模型來閱讀圖片並產生名字。請先在「模型與通道」裡設定至少一個可用通道。';

  @override
  String get renameGoToSettings => '前往設定';

  @override
  String renameBatchFailedDesc(int kept, int missing) {
    return '已產出的 $kept 條建議已保留，未生成的 $missing 個檔案可單獨重試';
  }

  @override
  String get renameRetryBatch => '重試此批';

  @override
  String get renameEditConfig => '編輯設定';

  @override
  String get renameTemplateLabel => '範本';

  @override
  String pasteMovingCount(int count) {
    return '正在移動 $count 項';
  }

  @override
  String pasteCopyingCount(int count) {
    return '正在複製 $count 項';
  }

  @override
  String pasteRoute(String from_, String to) {
    return '$from_ → $to';
  }

  @override
  String get pasteCrossVolumeTag => '跨磁碟';

  @override
  String pasteCurrentFile(String name) {
    return '正在複製 $name';
  }

  @override
  String get pasteRollbackNote => '跨磁碟移動按「複製 + 刪除」執行；取消時正在複製中的那份副本會被刪除，其來源檔案保持不動。';

  @override
  String get pasteRunInBackground => '背景執行';

  @override
  String get pasteMoveDone => '移動完成';

  @override
  String get pasteCopyDone => '複製完成';

  @override
  String pasteElapsed(int count, String time) {
    return '$count 項 · 用時 $time';
  }

  @override
  String get pasteStatSucceeded => '成功';

  @override
  String get pasteStatSkipped => '跳過（與目標相同）';

  @override
  String get pasteStatFailed => '失敗';

  @override
  String get pasteRetry => '重試';

  @override
  String pasteKeptInStaging(int kept, int moved) {
    return '失敗與跳過的 $kept 項仍保留在暫存區，成功的 $moved 項已自動移出。';
  }

  @override
  String get pasteExportLog => '匯出日誌';

  @override
  String pasteLogSaved(String path) {
    return '日誌已儲存到 $path';
  }

  @override
  String conflictsSubtitle(int count, int total, String folder) {
    return '$count / $total 項與目標 $folder 重名';
  }

  @override
  String get conflictsIntro => '逐項選擇處理方式；也可以勾選下方「對剩餘項套用」。';

  @override
  String get conflictPending => '待定';

  @override
  String get conflictOverwriteWarning => '目標檔案將被替換，不可撤銷';

  @override
  String conflictApplyRestCount(int count) {
    return '對剩餘 $count 項套用同一選擇';
  }

  @override
  String get conflictApplyAndContinue => '套用並繼續';

  @override
  String get showInSystem => '在系統中顯示';

  @override
  String get newSubfolder => '新增子資料夾';

  @override
  String get newFolderDefaultName => '新增資料夾';

  @override
  String get moveFolderTo => '移動到…';

  @override
  String get rootCannotMove => '根目錄無法移動';

  @override
  String get deleteFolderTitle => '刪除資料夾？';

  @override
  String get trashFolderTitle => '移到垃圾桶？';

  @override
  String get deleteFolderEmptyDesc => '這個資料夾是空的，刪除後無法復原。';

  @override
  String get trashFolderEmptyDesc => '這個資料夾是空的，刪除後可從系統垃圾桶找回。';

  @override
  String get deleteIrreversibleNote => '此操作無法復原';

  @override
  String get trashRestorableNote => '可從系統垃圾桶找回';

  @override
  String get inventorySubfolders => '子資料夾';

  @override
  String get inventoryFiles => '檔案';

  @override
  String get inventorySize => '大小';

  @override
  String get inventoryCounting => '正在盤點…';

  @override
  String deleteFolderCount(int count) {
    return '刪除 $count 項';
  }

  @override
  String trashFolderCount(int count) {
    return '移到垃圾桶 · $count 項';
  }

  @override
  String get trashFileTitle => '移到垃圾桶？';

  @override
  String trashFilesTitle(int count) {
    return '將 $count 個檔案移到垃圾桶？';
  }

  @override
  String get deleteFileTitle => '永久刪除？';

  @override
  String deleteFilesTitle(int count) {
    return '永久刪除 $count 個檔案？';
  }

  @override
  String deleteFromFolders(int count) {
    return '來自 $count 個資料夾';
  }

  @override
  String deleteMoreFiles(int count) {
    return '還有 $count 個';
  }

  @override
  String deleteTotalSize(String size) {
    return '共 $size';
  }

  @override
  String trashFileCount(int count) {
    return '移到垃圾桶 · $count 個';
  }

  @override
  String deleteFileCount(int count) {
    return '永久刪除 $count 個';
  }

  @override
  String deleteFiles(int count) {
    return '刪除 $count 個檔案';
  }

  @override
  String fileTrashed(String name) {
    return '已將 $name 移到垃圾桶';
  }

  @override
  String filesTrashed(int count) {
    return '已將 $count 個檔案移到垃圾桶';
  }

  @override
  String fileDeleted(String name) {
    return '已刪除 $name';
  }

  @override
  String filesDeleted(int count) {
    return '已刪除 $count 個檔案';
  }

  @override
  String filesDeletePartial(int done, int failed, String error) {
    return '已刪除 $done 個，$failed 個失敗：$error';
  }

  @override
  String get folderNameEmpty => '名稱不能為空';

  @override
  String folderNameIllegalChars(String chars) {
    return '名稱不能包含 $chars';
  }

  @override
  String get folderNameReserved => '這是系統保留名稱';

  @override
  String get folderNameExists => '已有同名資料夾';

  @override
  String get folderPathRegistered => '該路徑已在清單中';

  @override
  String get moveFolderIntoSelf => '資料夾不能移動到自身內部';

  @override
  String get moveFolderSameParent => '資料夾已在該位置';

  @override
  String get moveFolderTargetExists => '目標位置已有同名項目';

  @override
  String dragMoveFolderHint(String name) {
    return '移動「$name」';
  }

  @override
  String dragCopyFolderHint(String name) {
    return '複製「$name」';
  }

  @override
  String folderMovingTitle(String name) {
    return '正在移動資料夾 $name';
  }

  @override
  String folderCopyingTitle(String name) {
    return '正在複製資料夾 $name';
  }

  @override
  String folderTransferItems(int count) {
    return '$count 項';
  }

  @override
  String get folderMoveCrossVolumeNote => '不同磁碟 · 先複製再刪除，來源目錄會在全部到達後才移除，取消不會遺失任何內容。';

  @override
  String get folderMoveCancelledTitle => '已取消移動';

  @override
  String get folderCopyCancelledTitle => '已取消複製';

  @override
  String folderTransferStoppedAt(int done, int total) {
    return '在 $done / $total 項處停止';
  }

  @override
  String get folderMoveStatCopied => '已複製到目標';

  @override
  String get folderMoveStatPending => '未開始';

  @override
  String get folderMoveStatSourceKept => '來源目錄保留';

  @override
  String get folderMoveCancelledDesc => '來源目錄完整保留，未刪除任何檔案。已複製到目標的項目保留在目標位置，可稍後重新拖曳，同名項目會逐項處理。';

  @override
  String get showDestinationInSystem => '在系統中顯示目標';

  @override
  String get gotIt => '知道了';

  @override
  String folderCreated(String name) {
    return '已建立 $name';
  }

  @override
  String folderRenamed(String name) {
    return '已重新命名為 $name';
  }

  @override
  String folderDeleted(String name) {
    return '已刪除 $name';
  }

  @override
  String folderTrashed(String name) {
    return '已將 $name 移到垃圾桶';
  }

  @override
  String folderMoved(String name, String target) {
    return '已移動 $name 到 $target';
  }

  @override
  String folderCopied(String name, String target) {
    return '已複製 $name 到 $target';
  }

  @override
  String folderOpFailed(String error) {
    return '操作失敗：$error';
  }

  @override
  String get browserViewGrid => '網格';

  @override
  String get browserViewList => '列表';

  @override
  String get browserSearchEscHint => 'Esc 清空';

  @override
  String get browserNoFilesHint => '換一個篩選或清空搜尋';

  @override
  String browserFoldersCount(int count) {
    return '$count 個資料夾';
  }

  @override
  String browserScanningCount(int count) {
    return '正在掃描 $count 個檔案…';
  }

  @override
  String get browserDragFootnote => '拖到資料夾上 = 移動 · 按住 Ctrl 改為複製';

  @override
  String get stagingDropHint => '拖檔案到左欄資料夾 = 加入暫存';

  @override
  String renameBatchFailedTitle(int batch) {
    return '第 $batch 批失敗';
  }

  @override
  String get conflictIncoming => '寫入';

  @override
  String get conflictAlreadyThere => '已存在';

  @override
  String conflictUndecidedCount(int count) {
    return '$count 項未決定';
  }

  @override
  String get browserGroupByFolder => '按資料夾分組';

  @override
  String get browserGroupByFolderHint => '勾選 2 個以上目錄時生效；開啟後按組內排序';

  @override
  String get appTitle => 'Joycai Image AI Toolkits';

  @override
  String get save => '儲存';

  @override
  String get update => '更新';

  @override
  String get cancel => '取消';

  @override
  String get close => '關閉';

  @override
  String get minimizeWindow => '最小化';

  @override
  String get maximizeWindow => '最大化';

  @override
  String get restoreWindow => '向下還原';

  @override
  String get closeWindow => '關閉';

  @override
  String get expandEditor => '放大編輯';

  @override
  String get collapseEditor => '收合';

  @override
  String get editorSplitView => '分欄';

  @override
  String get editorSourceText => '原始文字';

  @override
  String get editorOriginal => '原文';

  @override
  String get editorCopyAll => '複製全文';

  @override
  String get editorCopied => '已複製';

  @override
  String get editorReadOnly => '唯讀';

  @override
  String get editorDone => '完成';

  @override
  String editorCount(int chars, int lines) {
    return '$chars 字 · $lines 行';
  }

  @override
  String get editorKeyHint => 'Esc 收合 · Tab 縮排';

  @override
  String get back => '返回';

  @override
  String get next => '下一步';

  @override
  String get finish => '完成';

  @override
  String get exit => '結束';

  @override
  String get add => '新增';

  @override
  String get edit => '編輯';

  @override
  String get delete => '刪除';

  @override
  String get remove => '移除';

  @override
  String get clear => '清除';

  @override
  String get refresh => '重新整理';

  @override
  String get preview => '預覽';

  @override
  String get share => '分享';

  @override
  String get status => '狀態';

  @override
  String get started => '已開始';

  @override
  String get finished => '已完成';

  @override
  String get config => '設定';

  @override
  String get logs => '日誌';

  @override
  String get copy => '複製';

  @override
  String get copyFilename => '複製檔案名稱';

  @override
  String get openInFolder => '在資料夾中開啟';

  @override
  String get openInPreview => '在預覽中開啟';

  @override
  String copiedToClipboard(String text) {
    return '已複製: $text';
  }

  @override
  String copiedFilenames(int count) {
    return '已複製 $count 個檔名';
  }

  @override
  String selectedCount(int count) {
    return '已選取 $count 個';
  }

  @override
  String shareFiles(int count) {
    return '分享選取的 $count 個項目';
  }

  @override
  String get comingSoon => '即將推出';

  @override
  String get viewAll => '檢視全部';

  @override
  String get white => '白色';

  @override
  String get black => '黑色';

  @override
  String get red => '紅色';

  @override
  String get green => '綠色';

  @override
  String get refine => '優化';

  @override
  String get apply => '套用';

  @override
  String get metadata => '元資料';

  @override
  String get filterPrompts => '篩選提示...';

  @override
  String shareFailed(String error) {
    return '分享失敗: $error';
  }

  @override
  String get more => '更多';

  @override
  String get confirm => '確認';

  @override
  String get moreSheetDesktopOnlyNote => '檔案瀏覽器與圖片下載器僅在桌面 / 平板提供。';

  @override
  String get consoleIdle => '閒置';

  @override
  String consoleFailedCount(int count) {
    return '$count 個失敗';
  }

  @override
  String get logSearchHint => '篩選日誌…';

  @override
  String get logLevelError => '錯誤';

  @override
  String get logLevelRunning => '執行';

  @override
  String get logLevelSuccess => '成功';

  @override
  String get goToSettings => '前往設定';

  @override
  String get actionImport => '匯入';

  @override
  String get actionExport => '匯出';

  @override
  String get actionOpen => '開啟';

  @override
  String get actionClear => '清理';

  @override
  String get actionRun => '執行';

  @override
  String get actionChange => '變更';

  @override
  String get experimental => '實驗性';

  @override
  String dropAtPosition(int position) {
    return '放到第 $position 位';
  }

  @override
  String get dropAtEnd => '放到最後';

  @override
  String reorderPositionOf(int position, int count) {
    return '第 $position 位，共 $count 位';
  }

  @override
  String get reorderOffFiltered => '列表已篩選，暫時不能拖動排序；用列尾選單的「上移 / 下移」';

  @override
  String get dragKeepToScroll => '繼續拖動以捲動';

  @override
  String get dropRelease => '放開以放入';

  @override
  String get dropFirstFrame => '拖入首幀';

  @override
  String get dropLastFrame => '拖入尾幀';

  @override
  String get dropSetAsFirstFrame => '已放入首幀';

  @override
  String get dropSetAsLastFrame => '已放入尾幀';

  @override
  String dropAddedToReferences(int count, int max) {
    return '已加入參考圖 · $count / $max';
  }

  @override
  String get dropImagesOnly => '只接受圖片';

  @override
  String dropReferenceLimit(int count) {
    return '參考圖最多 $count 張';
  }

  @override
  String get galleryDropSystemHint => '也可以從系統視窗拖檔案進來';

  @override
  String dropMoveTo(String name) {
    return '移動到 $name';
  }

  @override
  String dropCopyTo(String name) {
    return '複製到 $name';
  }

  @override
  String dropCopyItemsTo(int count, String name) {
    return '複製 $count 項到 $name';
  }

  @override
  String dragMoveItems(int count) {
    return '移動 $count 項';
  }

  @override
  String dragCopyItems(int count) {
    return '複製 $count 項';
  }

  @override
  String get dropRejectIntoItself => '不能移動到它自己的子資料夾裡';

  @override
  String get dropRejectSameFolder => '已經在這個資料夾裡';

  @override
  String get dropRejectRoot => '根目錄不能接收檔案';

  @override
  String get dropRejectReadOnly => '這個資料夾是唯讀的';

  @override
  String dropAddedToReferencesUnlimited(int count) {
    return '已加入參考圖 · $count';
  }

  @override
  String get dropReplacesFrame => '取代目前的幀';

  @override
  String get dropRejectNameTaken => '這裡已有同名資料夾';

  @override
  String get browserDragFootnoteMac => '拖到資料夾上 = 移動 · 按住 ⌥ 改為複製';

  @override
  String get folderOutlineLabel => '目錄導覽';

  @override
  String get folderOutlineShowOnly => '只看這個資料夾';

  @override
  String get folderOutlineRemove => '從檢視移除';

  @override
  String get folderOutlineReveal => '在目錄樹中定位';

  @override
  String get folderOutlineReauthorize => '重新授權';

  @override
  String folderOutlineFilesCount(int count) {
    return '$count 個檔案';
  }

  @override
  String get resizePane => '調整面板大小';

  @override
  String get moveDividerLeft => '向左移動分隔條';

  @override
  String get moveDividerRight => '向右移動分隔條';

  @override
  String get moveDividerUp => '向上移動分隔條';

  @override
  String get moveDividerDown => '向下移動分隔條';

  @override
  String get downloader => '下載器';

  @override
  String get imageDownloader => '圖片下載器';

  @override
  String get url => '網址';

  @override
  String get prefix => '前綴';

  @override
  String get websiteUrl => '網站網址';

  @override
  String get websiteUrlHint => 'https://example.com';

  @override
  String get whatToFind => '要尋找什麼？';

  @override
  String get whatToFindHint => '例如：所有產品圖庫圖片';

  @override
  String get analysisModel => '分析模型';

  @override
  String get advancedOptions => '進階選項';

  @override
  String get analyzing => '分析中...';

  @override
  String get urlRequired => '請輸入有效的網站 URL。';

  @override
  String get requirementRequired => '請輸入您想要查找的圖片描述（需求）。';

  @override
  String get manualHtmlRequired => '手動模式下請先貼上 HTML 内容。';

  @override
  String get findImages => '尋找圖片';

  @override
  String get noImagesDiscovered => '尚未發現任何圖片。';

  @override
  String get addToQueue => '新增至佇列';

  @override
  String addedToQueue(int count) {
    return '已將 $count 張圖片新增至下載佇列。';
  }

  @override
  String get setOutputDirFirst => '請先在設定中設定輸出目錄。';

  @override
  String get cookiesHint => 'Cookie（Raw 或 Netscape 格式）';

  @override
  String get selectImagesToDownload => '選取要下載的圖片';

  @override
  String get importCookieFile => '匯入 Cookie 檔案';

  @override
  String get cookieFileInvalid => '不支援的 Cookie 檔案格式。請使用 Netscape 格式或純文字。';

  @override
  String cookieImportSuccess(int count) {
    return '成功匯入 $count 個 Cookie。';
  }

  @override
  String get saveOriginHtml => '儲存原始 HTML';

  @override
  String htmlSavedTo(String path) {
    return 'HTML 已儲存至: $path';
  }

  @override
  String get manualHtmlMode => '手動 HTML 模式';

  @override
  String get cookieHistory => 'Cookie 歷史記錄';

  @override
  String get noCookieHistory => '未儲存任何 Cookie 歷史記錄';

  @override
  String get pasteFromClipboard => '從剪貼簿貼上';

  @override
  String get openRawImage => '開啟原始圖片';

  @override
  String downloaderFoundSelected(int found, int selected) {
    return '發現 $found 張 · 已選 $selected 張';
  }

  @override
  String get guideStep1Title => '1 · 輸入網址';

  @override
  String get guideStep1Desc => '貼上圖庫或文章頁面連結';

  @override
  String get guideStep2Title => '2 · 描述需求';

  @override
  String get guideStep2Desc => '告訴 AI 要尋找的圖像';

  @override
  String get guideStep3Title => '3 · 挑選下載';

  @override
  String get guideStep3Desc => '批次選擇並加入任務佇列';

  @override
  String get copyLogs => '複製日誌';

  @override
  String downloaderFoundCount(int count) {
    return '找到 $count 張';
  }

  @override
  String get downloaderAdvancedSubtitle => '只對這個畫面的下載生效';

  @override
  String get copyImageUrl => '複製圖片網址';

  @override
  String get manualHtmlEmptyTitle => '尚未貼上 HTML';

  @override
  String get manualHtmlEmptyDesc => '在瀏覽器裡「檢視原始碼」全選複製，然後點上面的貼上。';

  @override
  String get cookieHistoryUse => '使用';

  @override
  String get cookieRetention => '記住 Cookie';

  @override
  String get cookieRetentionOff => '不記住';

  @override
  String get cookieRetentionWeek => '7 天';

  @override
  String get cookieRetentionMonth => '30 天';

  @override
  String get cookieRetentionForever => '直到清除';

  @override
  String get cookieRetentionNote => '以明文儲存在本機，不會寫入備份。選「不記住」會立即清除已記住的。';

  @override
  String get cookieHistoryForget => '移除';

  @override
  String get cookieHistoryClearAll => '全部清除';

  @override
  String cookieHistoryPairs(int count) {
    return '$count 組';
  }

  @override
  String get cookieHistoryEmptyDesc => '貼上過的 Cookie 會記在這裡，方便下次同一網站重複使用。';

  @override
  String get generationAudio => '音訊';

  @override
  String get generationInvalidParameter => '此設定已不再有效，請選擇支援的值。';

  @override
  String get generationUnsupportedLastFrame => '此請求不支援尾幀，請移除後繼續。';

  @override
  String get generationMissingFirstFrame => '使用尾幀前請先新增首幀。';

  @override
  String get generationConflictingMedia => '請選擇首尾幀或參考素材，移除衝突的輸入。';

  @override
  String get generationSingleSource => '此模式需要且只能使用一張來源圖片。';

  @override
  String get generationUpscaleSource => '放大需要至少一張原圖。';

  @override
  String get generationUpscaleRatioLocked => '放大保持原圖寬高比，只需選擇目標解析度。';

  @override
  String get generationMediaLimit => '此請求的輸入或輸出素材數量超出限制。';

  @override
  String get generationDuplicateFrame => '每個影格位置只能使用一張圖片。';

  @override
  String get generationFixedPng => '透明輸出必須使用 PNG。';

  @override
  String get generationStoredReset => '此處無法使用已儲存的值，將使用顯示的預設值。';

  @override
  String get generationUnreadableMedia => '無法讀取輸入檔案，請重新選擇。';

  @override
  String get generationProfile => '生成能力設定';

  @override
  String get generationProfileAuto => '自動設定';

  @override
  String get generationOptionDefault => '預設';

  @override
  String get generationIncompatibleProfile => '生成設定不適用於目前介面。請在模型設定中選擇自動或相容的設定。';

  @override
  String get generationMissingEditor => '此參數沒有可用的編輯控制項。';

  @override
  String get generationLayersRatioInactive => '圖層分解不使用長寬比。';

  @override
  String get generationTransparentSource => '透明編輯需要一張帶透明通道的原圖。';

  @override
  String get generationReferenceMedia => '參考影片／音訊';

  @override
  String get generationAddReferenceVideo => '新增影片';

  @override
  String get generationAddReferenceAudio => '新增音訊';

  @override
  String get generationUnsupportedReferenceMedia => '此模型不支援影片／音訊參考，請移除後繼續。';

  @override
  String get generationVideoPromptLength => '請輸入非空提示詞，最多 7000 個字元。';

  @override
  String get generationFrameRatio => '輸出比例由首尾幀圖片決定。';

  @override
  String get paramPromptExpansionMode => '提示詞擴寫';

  @override
  String get promptExpansionDisabled => '關閉';

  @override
  String get promptExpansionBalanced => '均衡';

  @override
  String get promptExpansionQuality => '品質優先';

  @override
  String get generationPromptRequired => '請輸入提示詞或新增支援的參考素材。';

  @override
  String generationPromptTooLong(int count) {
    return '提示詞最多允許 $count 個字元。';
  }

  @override
  String get generationSeed => '隨機種子';

  @override
  String get generationRandomSeed => '隨機（留空）';

  @override
  String get generationSmartDuration => '智慧時長';

  @override
  String generationReferenceMediaLimits(
    int images,
    int videos,
    int audios,
    int total,
    int min,
    int seconds,
  ) {
    return '最多 $images 張圖片、$videos 段影片、$audios 段音訊，合計最多 $total 個檔案。每段 $min–$seconds 秒；影片和音訊各自總時長不超過 $seconds 秒。';
  }

  @override
  String get generationReferenceUploadHint =>
      '音影片參考使用臨時雲端上傳（48 小時）。影片：MP4/MOV，≤100 MB，240–4096 px，≥16 fps。音訊：WAV/MP3，≤15 MB。輸入影片與輸出合計 ≤30 秒。';

  @override
  String get paramVideoTask => '影片任務';

  @override
  String get paramExtendDirection => '延長方向';

  @override
  String get videoTaskGenerate => '生成';

  @override
  String get videoTaskEdit => '編輯';

  @override
  String get videoTaskExtend => '延長';

  @override
  String get extendDirectionBackward => '向後';

  @override
  String get extendDirectionForward => '向前';

  @override
  String get extendDirectionBidirectional => '雙向';

  @override
  String get generationSourceVideoRequired => '請選擇一個來源影片。';

  @override
  String get generationUnsupportedVideoEdit => '目前通道不支援影片編輯。';

  @override
  String get generationUnsupportedVideoExtend => '目前通道不支援影片延長。';

  @override
  String get generationVideoDurationBudgetExceeded => '輸入影片與固定輸出時長總和超過預算，請縮短輸出或改用智慧時長。';

  @override
  String get generationUploadRegionUnsupported => '目前地域不支援臨時上傳，請選擇北京或新加坡通道。';

  @override
  String get generationSourceVideoProbing => '正在讀取影片中繼資料…';

  @override
  String get generationSourceVideoTooLarge => '影片超過 100 MB 輸入上限。';

  @override
  String get generationSourceVideoDuration => '每段影片須為 1–15 秒，所有輸入影片合計不超過 15 秒。';

  @override
  String get generationSourceVideoFormat => '請使用 MP4/MOV，邊長 240–4096 px、比例不超過 8:1、影格率至少 16 fps。';

  @override
  String get usageTokenBreakdown => 'Token 組成';

  @override
  String get usageTotalTokens => '總 Token';

  @override
  String get usage => '用量';

  @override
  String get tokenUsageMetrics => 'Token 用量指標';

  @override
  String get clearAllUsage => '要清除所有用量資料嗎？';

  @override
  String get clearUsageWarning => '這將永久刪除資料庫中的所有 Token 用量記錄。';

  @override
  String get rangeLabel => '範圍：';

  @override
  String get today => '今天';

  @override
  String get lastWeek => '上週';

  @override
  String get lastMonth => '上個月';

  @override
  String get thisYear => '今年';

  @override
  String get inputTokens => '輸入 Token';

  @override
  String get cachedInputTokens => '快取輸入';

  @override
  String get specBilled => '按規格';

  @override
  String get outputTokens => '輸出 Token';

  @override
  String get cacheHitRate => '快取命中率';

  @override
  String get cacheHitRateHint => '命中快取的輸入 Token 佔全部輸入 Token 的比例';

  @override
  String get estimatedCost => '預估成本';

  @override
  String clearDataForModel(String modelId) {
    return '要清除 $modelId 的資料嗎？';
  }

  @override
  String clearModelDataWarning(String modelId) {
    return '這將刪除與模型「$modelId」相關的所有用量記錄。';
  }

  @override
  String get clearModelData => '清除模型資料';

  @override
  String get usageByGroup => '按群組分類的用量';

  @override
  String get usageColumnDetail => '明細';

  @override
  String get usageColumnTime => '時間';

  @override
  String get usageColumnCost => '成本';

  @override
  String get yesterday => '昨天';

  @override
  String usageRecordCount(int count) {
    return '$count 筆';
  }

  @override
  String usageItemCount(int count) {
    return '$count 項';
  }

  @override
  String get noUsageInRange => '所選時間範圍內沒有用量資料。';

  @override
  String get loadMore => '載入更多';

  @override
  String get invalidPriceValue => '請輸入有效的非負數字';

  @override
  String get usageLoadingRecords => '正在彙總用量紀錄…';

  @override
  String get noUsageInRangeHint => '換一個區間，或先跑一個任務。';

  @override
  String usageLoadMoreStatus(int pageSize, int shown, int total) {
    return '每頁 $pageSize · 已顯示 $shown / $total';
  }

  @override
  String usageUnitsImage(String n) {
    return '$n 張';
  }

  @override
  String usageUnitsSecond(String n) {
    return '$n 秒';
  }

  @override
  String usageUnitsClip(String n) {
    return '$n 條';
  }

  @override
  String usageRequests(int n) {
    return '$n 次';
  }

  @override
  String get usageSpecColumn => '規格';

  @override
  String usageSpecInputImages(int n) {
    return '輸入 $n 張';
  }

  @override
  String usageInputSentCount(int n) {
    return '$n 張';
  }

  @override
  String usageInputFreeCount(int n) {
    return '$n 張免費';
  }

  @override
  String get usageOutputAmount => '輸出金額';

  @override
  String get usageInputAmount => '輸入金額';

  @override
  String usageUnmatched(int n) {
    return '$n 次請求未符合任何檔位，以 0 計';
  }

  @override
  String get usageGoFixRates => '去補檔位';

  @override
  String get usageUnitPrice => '單價';

  @override
  String get usageReportedCost => '上游報價';

  @override
  String get usageTableEstimate => '檔位估算';

  @override
  String get usageIncomplete => '費用不完整';

  @override
  String get usagePending => '待確認計費';

  @override
  String get usageAccountingNote => '估算合計僅包含已知費用項；不完整或待確認記錄不代表實扣金額。';

  @override
  String get models => '模型';

  @override
  String get feeManagement => '費用管理';

  @override
  String get modelsTab => '模型';

  @override
  String get channelsTab => '通道';

  @override
  String get addChannel => '新增通道';

  @override
  String get editChannel => '編輯通道';

  @override
  String get basicInfo => '基本資訊';

  @override
  String get configuration => '設定';

  @override
  String get tagAndAppearance => '標籤與外觀';

  @override
  String get billing => '計費';

  @override
  String get channelType => '通道類型';

  @override
  String get probeChannel => '測試連線';

  @override
  String get probeOk => '連線成功且鑑權通過';

  @override
  String get probeModels => '個模型';

  @override
  String get probeConnectedNoModels => '已連通——該端點沒有模型列表，部分中轉屬正常情況。';

  @override
  String get probeAuthFailed => '端點有回應，但拒絕了 API 金鑰。';

  @override
  String get probeNotAnApi => '該地址回傳的不是本 API（可能是網頁）——請檢查 Base URL。';

  @override
  String get probeUnreachable => '端點無回應';

  @override
  String get probeNotSupported => '該渠道類型不支援連線測試。';

  @override
  String get enableDiscovery => '啟用模型探索';

  @override
  String get filterModels => '篩選模型...';

  @override
  String get tagColor => '標籤顏色';

  @override
  String deleteChannelConfirm(String name) {
    return '您確定要刪除通道「$name」嗎？其下的關聯模型也會一併刪除。';
  }

  @override
  String get modelManager => '模型管理員';

  @override
  String get name => '名稱';

  @override
  String get addModel => '新增模型';

  @override
  String get editModel => '編輯模型';

  @override
  String get noModelsConfigured => '未設定模型';

  @override
  String countModels(int count) {
    return '$count 個模型';
  }

  @override
  String get deleteModel => '刪除模型';

  @override
  String get deleteModelConfirmTitle => '刪除模型？';

  @override
  String deleteModelConfirmMessage(String name) {
    return '您確定要刪除「$name」嗎？';
  }

  @override
  String get modelIdLabel => '模型 ID';

  @override
  String get displayName => '顯示名稱';

  @override
  String get type => '類型';

  @override
  String get tag => '標籤';

  @override
  String get billingMode => '計費模式';

  @override
  String get perToken => '按 token';

  @override
  String get perRequest => '按次';

  @override
  String get requestCount => '請求次數';

  @override
  String get requests => '請求';

  @override
  String get feeGroups => '費用群組';

  @override
  String get feeGroup => '費用群組';

  @override
  String get channels => '通道';

  @override
  String get channel => '通道';

  @override
  String get noFeeGroup => '無費用群組';

  @override
  String get inputPrice => '輸入價格（美元/百萬 Token）';

  @override
  String get cacheInputPrice => '輸入價格·命中快取（美元/百萬 Token）';

  @override
  String get cacheInputPriceHint => '留空則快取命中依「輸入價格」計費';

  @override
  String get requestPriceHint => '依每次成功請求計費，與 Token 用量無關。';

  @override
  String get cachePriceFollowsInput => '快取命中依「輸入價格」計費';

  @override
  String get outputPrice => '輸出價格（美元/百萬 Token）';

  @override
  String get requestPrice => '請求價格（美元/次）';

  @override
  String get priceLabelInput => '輸入';

  @override
  String get priceLabelCache => '快取';

  @override
  String get priceLabelOutput => '輸出';

  @override
  String get priceLabelRequest => '請求';

  @override
  String get addFeeGroup => '新增費用群組';

  @override
  String get editFeeGroup => '編輯費用群組';

  @override
  String deleteFeeGroupConfirm(String name) {
    return '刪除費用群組「$name」？';
  }

  @override
  String get groupName => '群組名稱';

  @override
  String get fetchModels => '擷取模型';

  @override
  String get discoveringModels => '正在探索模型...';

  @override
  String get selectModelsToAdd => '選取要新增的模型';

  @override
  String get searchModels => '搜尋模型名稱或 ID...';

  @override
  String modelsDiscovered(int count) {
    return '已探索 $count 個模型';
  }

  @override
  String addSelected(int count) {
    return '新增選取的 ($count)';
  }

  @override
  String get alreadyAdded => '已新增';

  @override
  String get noNewModelsFound => '未找到新模型。';

  @override
  String fetchFailed(String error) {
    return '擷取模型失敗：$error';
  }

  @override
  String get stepProvider => '選擇供應商';

  @override
  String get protocolOpenAIDesc => '標準 OpenAI REST API 相容性';

  @override
  String get protocolGoogleDesc => '官方 Google Gemini REST API';

  @override
  String get protocolMidjourney => 'Midjourney 代理';

  @override
  String get protocolMidjourneyDesc => 'midjourney-proxy / NewAPI 的 /mj/* 介面';

  @override
  String get protocolAnthropicDesc => 'Claude 原生 /v1/messages 介面';

  @override
  String get midjourneyEndpointHint => '填寫主機根位址（如 https://your-newapi.com），/mj/* 路徑將自動補全。';

  @override
  String get providerDashScopeDesc =>
      'dashscope.aliyuncs.com/compatible-mode · OpenAI 形狀請求 · 千問對話 + qwen-image / 萬相原生出圖 + 萬相影片';

  @override
  String get providerDashScopeCompat => '阿里雲百煉（OpenAI 相容）';

  @override
  String get providerVolcengineArk => '火山方舟';

  @override
  String get providerGoogleCloud => 'Google Cloud (Vertex AI)';

  @override
  String get providerDashScopeNative => '阿里雲百煉（DashScope 原生）';

  @override
  String get providerDashScopeNativeDesc =>
      'dashscope.aliyuncs.com/api/v1 · 阿里雲自有請求格式 · qwen-audio 只能走這條';

  @override
  String get providerCustom => '自訂供應商';

  @override
  String get providerCustomDesc => '自行託管或第三方供應商';

  @override
  String get stepConnection => '連線與金鑰';

  @override
  String get moreColors => '更多顏色';

  @override
  String get protocolXai => 'xAI (Grok) API';

  @override
  String get providerXaiOfficialDesc => 'api.x.ai · Grok 聊天 + 原生 Imagine 影片';

  @override
  String get providerNewApiOpenAI => 'New API（OpenAI 格式）';

  @override
  String get providerNewApiOpenAIResponses => 'New API（OpenAI Responses 格式）';

  @override
  String get providerNewApiGemini => 'New API（Gemini 格式）';

  @override
  String get providerNewApiDesc => 'New API 中轉 · Bearer 權杖驗證';

  @override
  String get providerNewApiAnthropic => 'New API（Anthropic 格式）';

  @override
  String get providerMiniMaxAnthropic => 'MiniMax（Anthropic 格式）';

  @override
  String get providerMiniMaxDesc => 'OpenAI 相容 /v1 端點';

  @override
  String get providerVolcengineArkDesc => 'Seedream 生圖 · 豆包對話';

  @override
  String get providerGoogleCloudDesc => 'aiplatform.googleapis.com · Express / 專案端點';

  @override
  String get newApiBaseUrl => 'New API 基礎位址';

  @override
  String get newApiBaseHint => '填寫 New API 主機位址，版本路徑將自動補全';

  @override
  String get openaiV1Hint => '提示：OpenAI 相容端點通常以「/v1」結尾';

  @override
  String get googleV1BetaHint => '提示：Google GenAI 端點通常以「/v1beta」結尾';

  @override
  String get anthropicV1Hint => '提示：Anthropic 端點通常以「/v1」結尾';

  @override
  String get dashscopeApiV1Hint => '提示：DashScope 原生端點以「/api/v1」結尾';

  @override
  String get apiKeyStorageNotice => '金鑰以明文儲存在本機的應用程式資料庫中，只受系統帳戶的檔案權限保護；不會寫入備份，只會傳送給該服務商。';

  @override
  String get serviceAccountImport => '匯入服務帳戶 JSON';

  @override
  String serviceAccountLoaded(String email, String project) {
    return '服務帳戶 $email · 專案 $project，存取權杖自動簽發。';
  }

  @override
  String get serviceAccountInvalid => '此檔案不是 Google Cloud 服務帳戶金鑰。';

  @override
  String get vertexAuthTitle => '認證方式';

  @override
  String get vertexAuthExpress => 'Express · API 金鑰';

  @override
  String get vertexAuthExpressDesc => '一把金鑰即可使用,無需專案,適合快速試用。';

  @override
  String get vertexAuthSa => '服務帳戶 · OAuth';

  @override
  String get vertexAuthSaDesc => '匯入服務帳戶 JSON,自動簽發短期權杖。';

  @override
  String get vertexFactNoProject => '無需專案 ID';

  @override
  String get vertexFactRegionByKey => '區域由金鑰決定';

  @override
  String get vertexFactNoInteractions => '不支援 Interactions';

  @override
  String get vertexFactProjectEndpoint => '專案端點';

  @override
  String get vertexFactGlobalRegional => 'global / 區域';

  @override
  String get vertexFactInteractions => '支援 Interactions';

  @override
  String get vertexExpressSection => 'Express 憑證';

  @override
  String get vertexKeyFormatExpress => 'Express 金鑰(AQ.)';

  @override
  String get vertexKeyFormatGcp => 'GCP API 金鑰(AIza…)';

  @override
  String get vertexKeyFormatJson => '這是 JSON,請改用「服務帳戶」';

  @override
  String get vertexKeyFormatOther => '格式不常見';

  @override
  String vertexKeyChars(int n) {
    return '$n 個字元';
  }

  @override
  String get vertexKeyHeader => '請求標頭 x-goog-api-key';

  @override
  String get vertexExpressRegionWarning =>
      'Express 會把請求路由到金鑰的預設區域(如 asia-southeast1)。僅在 global 提供的模型(如 gemini-nano-banana-3)會回傳 404,需要這些模型請改用服務帳戶。';

  @override
  String get vertexSaSection => '服務帳戶憑證';

  @override
  String get vertexRegionLabel => '區域';

  @override
  String get vertexRegionGlobalDefault => 'global(預設)';

  @override
  String get vertexRegionHint =>
      '專案 ID 會自動從 JSON 讀取並寫入所有位址;區域會同時改變主機與路徑。最新模型(如 gemini-nano-banana-3)只在 global 提供;Interactions 僅支援 global、us、eu。';

  @override
  String get vertexRegionNoProject => '此金鑰沒有 project_id,無法自動填寫位址,請手動編輯線路路徑。';

  @override
  String get vertexSaDropTitle => '選擇服務帳戶 JSON 檔案';

  @override
  String get vertexSaDropNote => '僅在本機解析。私密金鑰只用於簽章,不會顯示,也不會上傳。';

  @override
  String get vertexSaPick => '選擇 JSON 檔案…';

  @override
  String get vertexSaPaste => '貼上 JSON';

  @override
  String get vertexSaParse => '解析';

  @override
  String get vertexSaImported => '已匯入的憑證';

  @override
  String get vertexSaReimport => '重新匯入';

  @override
  String get vertexSaRemove => '移除';

  @override
  String get vertexSaShow => '顯示';

  @override
  String get vertexSaHide => '隱藏';

  @override
  String get vertexSaType => '類型';

  @override
  String get vertexSaProject => '專案 ID';

  @override
  String get vertexSaEmail => '服務帳戶電子郵件';

  @override
  String get vertexSaKeyId => '私密金鑰 ID';

  @override
  String get vertexSaPrivateKey => '私密金鑰';

  @override
  String get vertexSaTokenUri => '權杖位址';

  @override
  String get vertexSaUniverse => 'Universe';

  @override
  String get vertexSaScope => '授權範圍';

  @override
  String vertexSaPrivateKeySummary(int n) {
    return 'RSA · 約 $n 位元組';
  }

  @override
  String get vertexSaCheckFields => '必要欄位齊全';

  @override
  String get vertexSaCheckPem => '私密金鑰 PEM 結構有效';

  @override
  String get vertexSaCheckPemBad => '私密金鑰 PEM 結構無效';

  @override
  String get vertexSaCheckEmail => '電子郵件屬於 IAM 服務帳戶';

  @override
  String get vertexSaCheckEmailWarn => '電子郵件不是 *.iam.gserviceaccount.com';

  @override
  String get vertexSaCheckTokenUri => '權杖位址為 Google 官方';

  @override
  String get vertexSaCheckTokenUriWarn => '權杖位址不是 Google 網域';

  @override
  String get vertexSaCheckExchange => '權杖交換';

  @override
  String get vertexSaCheckExchangeHint => '點擊「測試連線」,在本機簽章並向 oauth2.googleapis.com 換取權杖。';

  @override
  String get vertexSaPrivacy => '預覽已隱去敏感資訊。完整 JSON 壓縮後儲存在本機資料庫(API 金鑰欄位)。';

  @override
  String get vertexSaWrongType => '「type」應為 service_account,這可能是 OAuth 用戶端或使用者憑證檔案。';

  @override
  String get vertexSaTest => '測試連線';

  @override
  String get vertexSaNotVerified => '尚未驗證';

  @override
  String get nameHint => '例如：我的正式版 API';

  @override
  String get enableDiscoveryDesc => '從此端點自動列出可用的模型';

  @override
  String get tagHint => '例如：GPT4、Local 等。';

  @override
  String get previewReady => '準備好新增此通道了嗎？';

  @override
  String get feeGroupDesc => '定義模型的計費標準，以準確計算使用成本。';

  @override
  String get noFeeGroups => '尚未建立費用群組';

  @override
  String feeGroupModelCount(int count) {
    return '$count 個模型';
  }

  @override
  String get feeGroupUnused => '沒有模型在使用';

  @override
  String get model => '模型';

  @override
  String modelsAndChannelsCount(int models, int channels) {
    return '$models 個模型 · $channels 個頻道';
  }

  @override
  String get deselectAll => '取消全部選取';

  @override
  String get capabilities => '能力';

  @override
  String get capabilityStreamingShort => '串流';

  @override
  String get capabilityStandardShort => '標準請求';

  @override
  String get supportsStreaming => '支援串流傳輸';

  @override
  String get supportsStreamingDesc => '若模型支援伺服器推送事件（SSE）請啟用';

  @override
  String get supportsStandardRequest => '支援標準請求';

  @override
  String get supportsStandardRequestDesc => '啟用標準 JSON/REST 請求';

  @override
  String get contextWindow => '上下文大小';

  @override
  String get contextUnset => '未設定';

  @override
  String get contextUnsetDesc => '使用保守預設值——不確定模型真實上限時選這個。';

  @override
  String get contextSpecify => '指定大小';

  @override
  String get contextUnlimited => '不限制';

  @override
  String get contextUnlimitedDesc => '一次性傳送所有候選圖片，且不依視窗大小限制提示詞助手。';

  @override
  String get contextMax => '最大上下文';

  @override
  String contextTokens(String size) {
    return '$size tokens';
  }

  @override
  String get contextWindowHint => '用於每次請求的圖片分批，以及提示詞助手讀取知識庫與摘要的預算。';

  @override
  String get contextSliderHint =>
      '九檔 8k–1M。拖曳靠近任一檔即吸附；點刻度標籤直達該檔；輸入框接受 128k / 1m 簡寫，↑↓ 走相鄰檔、⇧↑↓ 只跳主檔。以手填為準，非整檔的數按比例停在兩檔之間。';

  @override
  String get contextTokensUnit => 'tokens';

  @override
  String get outputCap => '最大輸出';

  @override
  String get outputCapAuto => '自動';

  @override
  String get outputCapSpecify => '指定上限';

  @override
  String get outputCapAutoDesc =>
      '不傳送上限，由伺服端決定。中轉站的預設值常為 4k–8k，而提示詞助手的一次交付約 6–8k tokens——回覆被截斷時請改為指定上限。';

  @override
  String get outputCapAutoAnthropicDesc =>
      'Anthropic 格式必須攜帶上限，未指定時傳送 8192。思考與正文共用它——開啟推理後建議指定 32k 以上。';

  @override
  String get outputCapSpecifyDesc =>
      '隨每次請求傳送，思考與正文共用。低於 8k 時提示詞助手很可能被截斷；Claude 與 GPT-5 系可到 64k–128k。';

  @override
  String get outputCapSliderHint => '六檔 4k–128k。輸入框接受 64k 簡寫，←→ 走相鄰檔；以手填為準。';

  @override
  String get outputCapSpecifyInvalid => '請填正整數；留空或 0 無法儲存。';

  @override
  String outputCapExceedsWindow(String window) {
    return '不小於上下文大小（$window tokens）。超出上下文的部分不會生效：託管端點會拒絕請求，本機執行時會靜默截短。可以儲存，但請核對兩個數字。';
  }

  @override
  String outputCapDefault(String size) {
    return '預設 $size';
  }

  @override
  String outputCapChip(String size) {
    return '輸出 $size';
  }

  @override
  String get outputCapThinkingHint => '該模型已開啟推理，思考 token 先於正文計入此上限——請在正文所需之上留出餘量。';

  @override
  String outputCapStarvesThinking(String min) {
    return '低於 $min tokens 時，Anthropic 格式的模型放不下思考預算，請求會靜默地不帶思考送出。';
  }

  @override
  String get contextPresets => '檔位';

  @override
  String contextStatusPreset(String label) {
    return '= $label · 整檔';
  }

  @override
  String contextStatusBetween(String lo, String hi) {
    return '≈ $lo–$hi';
  }

  @override
  String contextStatusBelow(String label) {
    return '< $label';
  }

  @override
  String contextStatusAbove(String label) {
    return '> $label';
  }

  @override
  String get forceViewAllImages => '檢視全部參考圖';

  @override
  String get forceViewAllImagesDesc => '代理必須檢視所有參考圖後才能提交結果，建議為本地小模型開啟。';

  @override
  String get reasoningEffort => '推理強度';

  @override
  String get reasoningEffortDesc =>
      '模型作答前的思考強度。預設＝不傳送任何欄位（由端點自行決定）；其他檔位會消耗輸出 token。適用於 OpenAI 與 Anthropic 格式渠道。Anthropic 格式渠道上，Claude 4.6 及更新的模型以 output_config.effort 下發檔位；「最高」只有最新一代模型接受，若 400 回報點名該檔位，請降一檔。';

  @override
  String get reasoningEffortDefault => '預設（不傳送）';

  @override
  String get reasoningEffortOff => '關閉';

  @override
  String get reasoningEffortLow => '低';

  @override
  String get reasoningEffortMedium => '中';

  @override
  String get reasoningEffortHigh => '高';

  @override
  String get reasoningEffortMax => '最高';

  @override
  String get reasoningEffortDefaultShort => '預設';

  @override
  String get reasoningEffortOn => '開啟';

  @override
  String get enableThinking => '深度思考';

  @override
  String get enableThinkingDesc => '讓模型先推理再作答。會消耗輸出 token，僅 Anthropic 格式通道支援。';

  @override
  String get enableWebSearch => '伺服器端聯網搜尋';

  @override
  String get enableWebSearchDesc => '允許服務商在作答過程中自行搜尋網頁。按額外 token 計費，並會代你抓取網頁。';

  @override
  String get serverSession => '伺服器端工作階段';

  @override
  String get responsesServerSessionDesc =>
      '允許目前的服務商儲存並續接對話。關閉後由應用程式重送本機歷史，伺服器上的既有記錄會保留。相容服務須支援此功能。';

  @override
  String get responsesServerSessionUnsupported => '目前的服務商不支援伺服器端工作階段。請在模型編輯中關閉「伺服器端工作階段」後再試。';

  @override
  String get serverSessionDesc => '讓 Google 在其伺服器上儲存並續接這段對話的歷史。關閉時由應用程式自存歷史，每次請求完整重放。';

  @override
  String get enableWebSearchTracelessHint => '此協議下搜尋是無痕的：不回傳來源或角標，也無從判斷是否真的搜尋過。';

  @override
  String get noProviderMatch => '沒有符合的提供商';

  @override
  String get apiKeyRequired => '此提供商需要金鑰才能新增通道';

  @override
  String get endpointRequired => '請填寫介面位址';

  @override
  String get probeRetry => '重試';

  @override
  String get customColor => '自訂顏色';

  @override
  String get channelListPreview => '清單預覽';

  @override
  String get pickerNoMatches => '沒有符合項目';

  @override
  String pickerMatchCount(int count) {
    return '顯示 $count 項';
  }

  @override
  String get selectAChannel => '選擇通道';

  @override
  String get searchChannels => '搜尋通道名稱或標籤...';

  @override
  String get kindChat => '對話';

  @override
  String get kindImage => '圖像';

  @override
  String get kindVideo => '影片';

  @override
  String get kindMultimodal => '多模態';

  @override
  String reasoningChip(String level) {
    return '推理·$level';
  }

  @override
  String get webSearchChip => '聯網';

  @override
  String get viewAllImagesChip => '看全部參考圖';

  @override
  String countGroups(int count) {
    return '$count 組';
  }

  @override
  String get providerGroupVendor => '廠商';

  @override
  String get providerGroupVendorHint => '官方直連 · 位址已預填';

  @override
  String get providerGroupRelay => '中轉站';

  @override
  String get providerGroupRelayHint => '協定已知 · 位址自填';

  @override
  String get providerGroupCustom => '自訂';

  @override
  String get providerGroupCustomHint => '位址自填 + 明確選協定';

  @override
  String get providerGroupLocal => '本機';

  @override
  String get providerGroupLocalHint => '預設 localhost';

  @override
  String get providerNeedKeyOnly => '僅填密鑰';

  @override
  String get providerNeedEndpoint => '需填位址';

  @override
  String get providerNeedKeyless => '免密鑰';

  @override
  String get providerCustomOpenAIDesc => '任何提供 OpenAI 對話介面的服務';

  @override
  String get providerCustomGoogleDesc => '任何提供 Google GenAI 介面的服務';

  @override
  String get providerCustomAnthropicDesc => '任何提供 Anthropic Messages 介面的服務';

  @override
  String get variantTitleGoogle => '接入方式';

  @override
  String get variantTitleMiniMax => '接入面';

  @override
  String get variantTitleNewApi => '介面格式';

  @override
  String get variantTitleGeneric => '接入方式';

  @override
  String get variantTitleOpenAI => '對話介面';

  @override
  String get variantTitleGoogleCloud => '接入模式';

  @override
  String get variantHintGoogle => 'Google 同一批模型提供兩種接入方式，切換會改寫下面的介面位址。';

  @override
  String get variantHintOpenAI => '位址和金鑰不變，只決定這個通道下對話模型預設走哪個介面；單一模型仍可在模型編輯裡改。';

  @override
  String get variantHintMiniMax => 'MiniMax 同時提供兩套介面，選一套即可，之後仍可改。';

  @override
  String get variantHintArk => '兩種金鑰不通用：套餐金鑰只認 /api/plan/v3，按量金鑰只認 /api/v3。切換只改寫位址。';

  @override
  String get variantHintNewApi => 'host 由你填，尾段跟著你選的格式走。';

  @override
  String get variantHintGeneric => '切換會改寫下面的介面位址。';

  @override
  String get variantHintGoogleCloud =>
      'Express 模式只需 Google Cloud API Key，無需專案 ID。專案端點請將位址中的 PROJECT_ID（以及按需的區域與主機名）替換為實際值，同時支援 GCP API Key 與 OAuth 存取權杖（ya29.*）。Express 會路由到專案的預設區域；僅在 global 提供的模型（如 Nano Banana 3）在該處會回傳 404，請改用專案端點並保留 locations/global。';

  @override
  String get variantGoogleNative => 'GenAI 原生協定';

  @override
  String get variantGoogleOpenAI => 'OpenAI 相容面';

  @override
  String get variantMiniMaxOpenAI => 'OpenAI 面';

  @override
  String get variantArkPayg => '按量付費';

  @override
  String get variantArkPlan => '訂閱套餐';

  @override
  String get variantGoogleCloudExpress => 'Express 模式（API Key）';

  @override
  String get variantGoogleCloudProject => '專案端點（Project / 區域）';

  @override
  String get variantMiniMaxAnthropic => 'Anthropic 面';

  @override
  String get variantOpenAIChat => 'Chat Completions';

  @override
  String get variantOpenAIResponses => 'Responses';

  @override
  String get variantNewApiOpenAI => 'OpenAI 格式';

  @override
  String get variantNewApiOpenAIResponses => 'OpenAI Responses 格式';

  @override
  String get variantNewApiGemini => 'Gemini 格式';

  @override
  String get variantNewApiAnthropic => 'Anthropic 格式';

  @override
  String get channelPresetLabel => '供應商預設';

  @override
  String get changePreset => '更換預設';

  @override
  String get presetUnmatched => '未匹配預設';

  @override
  String get presetUnmatchedHint => '這條頻道用的是舊版本建立的類型，已不在預設清單裡。保持不動即可繼續使用；點「更換預設」會覆蓋下面的欄位。';

  @override
  String get presetEndpointModified => '位址已改過';

  @override
  String get restorePresetEndpoint => '恢復預設值';

  @override
  String get changePresetOverlayHint => '選中會用預設值覆蓋介面協定與位址（密鑰、名稱、標籤不動）。';

  @override
  String get protocolField => '介面協定';

  @override
  String get deprecatedLabel => '已廢棄';

  @override
  String get apiKeyOptional => '可選';

  @override
  String get apiKeyLocalPlaceholder => '本機服務通常不需要';

  @override
  String get apiKeyLocalNote => '留空即可。如果你給本機服務加了反向代理鑑權，在這裡填對應的密鑰。';

  @override
  String get searchProvidersAlias => '搜尋供應商，或試試「千問」';

  @override
  String providerCountSummary(int count, int groups) {
    return '$count 個供應商 · $groups 組';
  }

  @override
  String providerVariantCount(int count) {
    return '$count 種接入';
  }

  @override
  String get requestMethod => '請求方式';

  @override
  String get interfaceProtocol => '介面協定';

  @override
  String get protocolAuto => '自動';

  @override
  String protocolAutoResolved(String name) {
    return '自動 · 目前解析為「$name」';
  }

  @override
  String get protocolAutoHelper => '跟隨渠道與模型類型，更換渠道或類型後自動重新解析。';

  @override
  String protocolStaleHelper(String name) {
    return '原選擇「$name」在目前供應商下不可用，已回到自動。';
  }

  @override
  String get protocolOpenAICompat => 'OpenAI 相容';

  @override
  String get protocolOpenAIResponses => 'OpenAI Responses';

  @override
  String get protocolOpenAIResponsesDesc => 'OpenAI 的新介面，同一位址與金鑰。工具呼叫之間保留模型的推理。';

  @override
  String get reasoningEffortResponsesHint =>
      '以 reasoning.effort 傳送。Grok 4.5 與 4.6 無法關閉推理，選「關閉」會被拒絕；所有 Grok 都不接受「最高」。回報 400 並點名檔位時請換一檔。';

  @override
  String get protocolAnthropicCompat => 'Anthropic 相容';

  @override
  String get protocolDashScopeNative => 'DashScope 原生';

  @override
  String get protocolDashScopeNativeDesc => '阿里雲自有請求格式，qwen-audio 只能走這條';

  @override
  String get protocolImageSync => '同步生成';

  @override
  String get protocolImageSyncDesc => '一次請求直接返回圖片';

  @override
  String get protocolImageAsync => '非同步任務';

  @override
  String get protocolImageAsyncDesc => '提交後輪詢結果，生成中可取消';

  @override
  String get protocolChatImage => '對話出圖';

  @override
  String get protocolChatImageDesc => '圖片隨對話回覆傳回，多數中轉站採用這種方式';

  @override
  String get protocolImagesApiDesc => 'OpenAI 圖像介面，gpt-image 系列';

  @override
  String get protocolImagenDesc => 'Google 獨立生圖介面';

  @override
  String get protocolVideosApiDesc => 'OpenAI 影片任務介面（Sora 形態）';

  @override
  String get protocolVeoDesc => 'Google 影片任務介面';

  @override
  String get protocolXaiImages => 'xAI 圖像';

  @override
  String get protocolXaiVideos => 'xAI 影片';

  @override
  String get protocolMinimaxImages => 'MiniMax 圖像';

  @override
  String get protocolArkImages => '火山方舟圖像';

  @override
  String get protocolArkImagesDesc => 'Seedream 的原生出圖介面，參考圖隨 JSON 一起發送';

  @override
  String get protocolMinimaxVideo => 'MiniMax 影片';

  @override
  String protocolAutoMenuDesc(String name) {
    return '跟隨渠道與模型類型，目前解析為「$name」';
  }

  @override
  String protocolUnrecognizedAuto(String name) {
    return '未識別此模型 ID，按渠道預設方式傳送。如果中轉站用的是「$name」，請手動選擇。';
  }

  @override
  String protocolUnrecognizedSingle(String name) {
    return '未識別此模型 ID，參數按「$name」預設。';
  }

  @override
  String get protocolParamsLabel => '參數';

  @override
  String get protocolParamsNone => '無專屬參數，只有提示詞與參考圖';

  @override
  String get protocolParamReferenceLimit => '參考圖上限';

  @override
  String protocolSendVia(String name) {
    return '按「$name」傳送';
  }

  @override
  String get protocolOnlyOneWay => '· 此渠道只有這一種方式';

  @override
  String protocolNoSurface(String format, String kind) {
    return '此渠道是 $format 格式，沒有$kind介面。模型可以儲存，但工作台裡不會出現。';
  }

  @override
  String protocolChatImageUnlikely(String format) {
    return '$format 格式本身基本不出圖，能否成功取決於中轉站。';
  }

  @override
  String protocolStaleKindHelper(String kind, String name) {
    return '類型已改為「$kind」，原選擇「$name」不再適用，已回到自動。';
  }

  @override
  String protocolStreamIgnored(String name) {
    return '「$name」不使用串流傳輸，此項已忽略';
  }

  @override
  String get protocolAutoSuffix => '· 自動';

  @override
  String get protocolBackToAuto => '改回自動';

  @override
  String get protocolVideoTask => '非同步影片任務';

  @override
  String get protocolAsyncQueueNote => '提交後進入任務佇列輪詢，生成中可取消。';

  @override
  String get protocolPinStale => '點單已失效';

  @override
  String protocolStaleTooltip(String name) {
    return '原選擇「$name」不可用，正在按自動運行。';
  }

  @override
  String get channelReorderHandleTooltip => '拖動調整順序';

  @override
  String get channelOrderSaveFailed => '順序未能儲存，已恢復原順序';

  @override
  String wizardStepCounter(int current, int total) {
    return '步驟 $current / $total';
  }

  @override
  String get wizardStepsAdaptNote => '選擇供應商後，步驟會依它的接入方式增減';

  @override
  String providerNoMatchHint(String query) {
    return '「$query」不在清單裡。用「自訂」組手填端點即可，協定選 OpenAI 相容。';
  }

  @override
  String get providerUseCustom => '用自訂新增';

  @override
  String get probeSkippableNote => '可略過；下一步仍可填名稱與標籤';

  @override
  String endpointPresetValue(String endpoint) {
    return '預設值為 $endpoint';
  }

  @override
  String get variantResultLabel => '結果';

  @override
  String get probeOkNext => '可以直接開啟模型探索';

  @override
  String get probeNoModelsNext => '端點可用、金鑰有效，但模型清單為空。手動新增一個 Model ID 即可使用。';

  @override
  String get probeAuthFailedNext => '檢查是否複製完整、是否過期。';

  @override
  String get probeNotAnApiNext => '回傳了 HTML 頁面。多半填了主控台網址，API 端點通常以 /v1 或 /v1beta 結尾。';

  @override
  String get probeUnreachableNext => 'DNS 解析失敗或逾時。檢查網址、代理設定與網路。';

  @override
  String get probeUpstreamError => '端點有回應，但暫時拒絕請求';

  @override
  String get probeUpstreamErrorNext => '被限流（429）或伺服器出錯（5xx）。網址與金鑰看起來沒問題，稍後再試。';

  @override
  String get probeNotSupportedNext => '該協定沒有模型清單介面，只能提交任務後才知道是否可用。';

  @override
  String get previewEmptyKeyNote => '暫未填寫金鑰，之後可在編輯渠道裡補上。';

  @override
  String get presetShortHint => '一鍵填入端點與協定';

  @override
  String get deleteChannel => '刪除渠道';

  @override
  String get discoveryOffEffect => '關閉後「取得模型」按鈕在這個渠道上停用';

  @override
  String get protocolUnavailable => '不可用';

  @override
  String get modelIdRequiredTitle => 'Model ID 不能為空';

  @override
  String get modelIdRequiredDesc => '這是唯一的必填項；名稱留空會用 ID 當顯示名稱。';

  @override
  String get contextSpecifyInvalid => '請輸入正整數；留空或 0 無法儲存。';

  @override
  String get addModelSubtitle => '手動新增時只有 ID 是必填';

  @override
  String get addModelIdHelper => '留空會阻止儲存；名稱留空則用 ID 當顯示名稱。';

  @override
  String get addModelDefaultsNote => '協定、上下文視窗、能力開關都保持 Auto / 預設；先新增，跑通一次再按需固定。';

  @override
  String get modelNameOptionalHint => '可留空';

  @override
  String get moveUp => '上移';

  @override
  String get moveDown => '下移';

  @override
  String get channelReorderFootnote => '懸停顯示把手 · 拖動重排 · 右鍵或 Alt+↑/↓ 同效';

  @override
  String get noModelsConfiguredHint => '用「取得模型」自動探索，或手動新增一個。';

  @override
  String get addModelManually => '手動新增';

  @override
  String get selectAChannelHint => '左側選一個渠道，這裡顯示它的模型。';

  @override
  String noModelsMatchQuery(String query) {
    return '「$query」沒有符合的模型';
  }

  @override
  String get noFeeGroupsHint => '建一個組，再把模型指過去';

  @override
  String get noNewModelsFoundHint => '該渠道回傳的模型都已在清單裡';

  @override
  String get discoveryCapabilitiesNote => '探索到的模型只帶 ID 與類型；能力、上下文視窗與費用組需要逐個編輯。';

  @override
  String deleteChannelTitle(String name) {
    return '刪除渠道「$name」？';
  }

  @override
  String deleteChannelModelsNote(int count) {
    return '連帶 $count 個模型';
  }

  @override
  String get deleteChannelBody => '工作台裡正在引用這些模型的設定會變成「未選擇模型」，已提交的任務不受影響。用量紀錄依模型名稱保留。';

  @override
  String get newFeeGroup => '新增組';

  @override
  String get cachePriceBlankPlaceholder => '留空 = 同輸入價';

  @override
  String get fetchFailedTitle => '連線失敗';

  @override
  String get channelDefaultFeeGroup => '預設費用群組';

  @override
  String get channelDefaultFeeGroupHint => '這個通道新加的模型預設歸到這個群組';

  @override
  String get modelIdTakenTitle => '該通道下已有同名 Model ID';

  @override
  String get modelIdTakenDesc => '同一個通道裡 ID 必須唯一。改 ID，或去編輯已存在的那一筆。';

  @override
  String get perSpec => '按規格';

  @override
  String get specUnitImage => '按張';

  @override
  String get specUnitSecond => '按秒';

  @override
  String get specUnitClip => '按條';

  @override
  String get specUnitSuffixImage => '/張';

  @override
  String get specUnitSuffixSecond => '/秒';

  @override
  String get specUnitSuffixClip => '/條';

  @override
  String get specUnitNoteImage => '1 張 = 1 單位';

  @override
  String get specUnitNoteSecond => '1 秒 = 1 單位';

  @override
  String get specUnitNoteClip => '1 條 = 1 單位';

  @override
  String get specUnitLabel => '單位';

  @override
  String get specDimSize => '尺寸 / 解析度';

  @override
  String get specDimQuality => '品質';

  @override
  String get specDimSeconds => '時長（秒）';

  @override
  String get specAnyValue => '任意';

  @override
  String get specGroupImageSizes => '圖片尺寸';

  @override
  String get specGroupVideoRes => '影片解析度';

  @override
  String get specOtherRates => '其他規格';

  @override
  String get specOtherRatesSub => '未列出的尺寸 · 品質 · 時長';

  @override
  String get specInputTitle => '輸入圖';

  @override
  String get specInputSub => '每次請求送出的參考圖';

  @override
  String get specInputSubVideo => '首幀 / 尾幀 / 參考圖';

  @override
  String get specInputFreeHint => '免費張數';

  @override
  String get specInputFreeSuffix => '張免費';

  @override
  String get specInputFreeOnlyHint => '只填了免費張數——沒有單價就不收輸入費，這一項不起作用。';

  @override
  String get specInputPriceInvalid => '輸入圖單價不是有效的非負數字，儲存前請修正。';

  @override
  String feeGroupInputSummary(String price) {
    return '輸入 $price/張';
  }

  @override
  String feeGroupInputFree(int n) {
    return '首 $n 張免費';
  }

  @override
  String get specAddRate => '新增檔位';

  @override
  String get specCustomValue => '自訂…';

  @override
  String get specCustomHint => '大小寫會統一（2k → 2K）';

  @override
  String specPriceLabel(String suffix) {
    return '單價 \$$suffix';
  }

  @override
  String get specPricePlaceholder => '填單價';

  @override
  String get specPriorityRule => '條件留空即「任意」；符合多行時，條件填得越多越優先。';

  @override
  String specPriceMissing(int n) {
    return '第 $n 行還沒填單價，儲存前補上。';
  }

  @override
  String specDuplicateRow(int a, int b, String cond) {
    return '第 $a、$b 行條件相同（$cond），刪掉一行或改條件。';
  }

  @override
  String get specOtherBlankHint => '未涵蓋規格將標記為費用不完整，直到補充單價。';

  @override
  String get specOnlyOtherHint => '只有「其他規格」一檔時，效果與「按次」相同。';

  @override
  String get specSwitchToRequest => '改用按次';

  @override
  String specSummary(String unit, int n, String min, String max) {
    return '$unit · $n 檔 · $min–$max';
  }

  @override
  String specSummaryEmpty(String unit) {
    return '$unit · 0 檔';
  }

  @override
  String get specOtherZero => '其他規格未定價';

  @override
  String get modelCardBilling => '計費';

  @override
  String get specUnitSuffixRequest => '/次';

  @override
  String get filterFeeGroups => '篩選費用群組…';

  @override
  String get reorderFeeGroups => '排序';

  @override
  String get feeGroupPickTitle => '選一組來編輯';

  @override
  String get feeGroupPickText => '點組卡或它的編輯按鈕，編輯卡在這裡開啟；「新增組」也在這裡。';

  @override
  String get feeGroupReorderTitle => '拖曳左側把手調整順序';

  @override
  String get feeGroupReorderText => '順序同步到模型與通道編輯框的費用群組下拉。放開即儲存。';

  @override
  String get feeGroupReorderNote => '篩選中不能排序；放開即儲存順序。';

  @override
  String get feeGroupReorderHint => '長按組卡拖曳；放開即儲存順序。';

  @override
  String get deleteGroup => '刪除組';

  @override
  String deleteFeeGroupInUse(int count) {
    return '$count 個模型將變為無費用群組。';
  }

  @override
  String get editGroupTitle => '編輯組';

  @override
  String get feeGroupNamePlaceholder => '給這組取個名字';

  @override
  String get tokenPriceHint => '按百萬 Token 計價；文字快取留空使用文字輸入價。圖像 Token 單價在下方設定。';

  @override
  String get discardChangesTitle => '放棄未儲存的變更？';

  @override
  String get discardChangesBody => '切到另一組會丟掉這裡的變更。';

  @override
  String get discard => '放棄';

  @override
  String get modelsUsingGroup => '使用它的模型';

  @override
  String get sortModels => '排序';

  @override
  String get modelSortDefault => '預設順序';

  @override
  String get modelSortDefaultHint => '通道取得或手動排列的順序';

  @override
  String get modelSortName => '名稱';

  @override
  String get modelSortKind => '類型';

  @override
  String get modelSortAdded => '加入時間';

  @override
  String get sortAscending => '升冪';

  @override
  String get sortDescending => '降冪';

  @override
  String modelSortTooltip(String key, String direction) {
    return '排序：$key · $direction';
  }

  @override
  String get modelGroupByChannel => '依通道分組';

  @override
  String get modelGroupByChannelHint => '關閉後所有通道的模型排成一列';

  @override
  String get routeGeminiInteractions => '互動介面';

  @override
  String get protocolGeminiInteractions => 'Gemini · 互動介面';

  @override
  String get routeDashScopeShort => '百煉';

  @override
  String get routeDashScopeFull => '百煉原生';

  @override
  String get routeSectionTitle => '線路';

  @override
  String get routeScopeModel => '模型';

  @override
  String routeScopeThisRoute(String route) {
    return '本線路 · $route';
  }

  @override
  String get routePrimarySuffix => '主線路';

  @override
  String channelMergeBannerTitle(int count) {
    return '$count 組渠道可以合併';
  }

  @override
  String get channelMergeBannerReason => '同一平台、同一主機、同一把金鑰，只是協定不同';

  @override
  String get channelMergeBannerAction => '查看';

  @override
  String get mergeDialogTitle => '合併渠道';

  @override
  String mergeDialogProgress(int index, int total, String platform, String host) {
    return '$index / $total 組 · $platform · $host';
  }

  @override
  String get mergeKeep => '保留';

  @override
  String get mergeAbsorb => '併入後刪除';

  @override
  String get mergeRoutesAfter => '合併後的線路';

  @override
  String get mergeRouteAdded => '併入';

  @override
  String mergeReferencesNote(String what, String channel) {
    return '$what會改指向保留下來的模型。同名合一的模型保留「$channel」裡那一個的名稱、費率組與上下文設定。';
  }

  @override
  String mergeReferencesNone(String channel) {
    return '沒有任何保存的選擇或紀錄指向被併掉的模型。同名合一的模型保留「$channel」裡那一個的名稱、費率組與上下文設定。';
  }

  @override
  String mergeRefSelections(int count) {
    return '$count 處已選的模型';
  }

  @override
  String mergeRefRecords(int count) {
    return '$count 條用量紀錄';
  }

  @override
  String mergeRefLinks(int count) {
    return '$count 個助手對話裡的模型連結';
  }

  @override
  String get mergeRefSeparator => '、';

  @override
  String get mergeRefLast => '與 ';

  @override
  String mergeModelJoin(String route) {
    return '同名合一 · $route 線路的參數併入';
  }

  @override
  String get mergeModelJoinMedia => '同名合一';

  @override
  String mergeModelMove(String route) {
    return '搬過來 · 釘在 $route 線路';
  }

  @override
  String get mergeIrreversible => '合併不能復原。兩個渠道判定為同一把金鑰是在本機記憶體裡比較的，金鑰本身不顯示、不記錄。';

  @override
  String get mergeSkip => '跳過這一組';

  @override
  String get mergeConfirm => '合併';

  @override
  String get mergeDone => '渠道已合併';

  @override
  String get routeHost => '主機';

  @override
  String get routeHostHint => '只填到主機與連接埠。每條線路的路徑在下面。';

  @override
  String get routeTableCaption => '每個協定至多一條 · 第一條為主線路';

  @override
  String routePathDefault(String path) {
    return '預設 $path';
  }

  @override
  String routePathEdited(String path) {
    return '已改 · 預設 $path';
  }

  @override
  String get routePathOwnHost => '獨立主機';

  @override
  String routePathHostItself(String path) {
    return '主機本身 · 預設 $path';
  }

  @override
  String get routePathHostItselfHint => '（主機本身）';

  @override
  String get routeUseHostItself => '用主機本身';

  @override
  String get routeRestoreDefault => '恢復預設';

  @override
  String get routeOfficialLocked => '官方位址，已鎖定';

  @override
  String get routeTest => '測這一條線路';

  @override
  String get routeMakePrimary => '設為主線路';

  @override
  String get routeIsPrimary => '已是主線路';

  @override
  String get routeRemove => '關掉這條線路';

  @override
  String routeEnable(String route) {
    return '啟用 $route 線路';
  }

  @override
  String routeInUse(int count) {
    return '$count 個模型在用，不能關';
  }

  @override
  String get routeOnlyOne => '渠道至少要有一條線路';

  @override
  String routePinnedSnack(int count, String route) {
    return '$count 個模型保持在 $route';
  }

  @override
  String routeMovedSnack(int count, String route) {
    return '$count 個模型改走 $route：原線路已移除';
  }

  @override
  String get routesToCreate => '將建立的線路';

  @override
  String get routeFeatureWebSearch => '聯網';

  @override
  String get routeFeaturePromptCache => '提示快取';

  @override
  String get routesToCreateHint => '建好後可在渠道編輯裡關掉不用的';

  @override
  String get routeKeyShared => '一把金鑰，所有線路共用';

  @override
  String routeWizardNote(String route) {
    return '新模型預設走主線路（$route）。某個模型要走別的線路，在模型編輯頂部的線路條裡切，參數各自獨立。';
  }

  @override
  String routeSwitchTitle(String route) {
    return '切到 $route · 這些參數會變';
  }

  @override
  String get routeSwitchUnset => '未設定 · 不發送';

  @override
  String routeSwitchNote(String route) {
    return '$route 上的參數會留在 $route 名下，切回來原樣恢復。聯網搜尋是模型的授權，不隨線路變。';
  }

  @override
  String get routeSwitchConfirm => '切換';

  @override
  String get routeWebSearchPerRoute => '各線路';

  @override
  String get routeWebSearchNotSent => '目前線路不發送聯網搜尋。開關保持開啟，切到能發送的線路時生效。';

  @override
  String get routeWebSearchSends => '這條線路會發出';

  @override
  String get routeWebSearchCannot => '這條線路發不出';

  @override
  String get routeWebSearchUntested => '會發出，但還沒在這個平台上實測過';

  @override
  String get routeWebSearchUntestedNote => '當前線路會發出聯網搜尋，但這個平台是否照做還沒實測過。回覆裡看不出搜尋過的話，換到實測過的線路。';

  @override
  String get platformDashScope => '阿里雲百煉';

  @override
  String get platformCustom => '自訂';

  @override
  String get routePrimaryCantRemove => '主線路不能關，先把別的線路設為主線路';

  @override
  String get routeEnableShort => '啟用';

  @override
  String mergeFailed(String error) {
    return '合併失敗，未做任何變更：$error';
  }

  @override
  String get mediaTokenPrices => '圖像 Token 單價';

  @override
  String get mediaPriceUnknown => '留空表示未知，0 表示免費。文字使用上方輸入和輸出單價。';

  @override
  String get mediaImageInput => '圖像輸入';

  @override
  String get mediaImageCache => '圖像快取輸入';

  @override
  String get mediaImageOutput => '圖像輸出';

  @override
  String get mediaVideoInput => '輸入影片 · 美元/秒';

  @override
  String get mediaVideoPriceHint => '輸入影片按輸出解析度和品質匹配單價；未設定的檔位標記為費用不完整。';

  @override
  String get channelTokenPlan => '使用 Token Plan';

  @override
  String get channelTokenPlanHint => '生成與輪詢使用渠道金鑰，本機素材使用獨立的上傳憑證。';

  @override
  String get channelUploadEndpoint => '素材上傳位址';

  @override
  String get channelUploadKey => '素材上傳 API 金鑰';

  @override
  String get channelUploadAccountHint =>
      '請使用北京地域的一般百煉金鑰上傳檔案。相同內容會重用已有檔案，並更新下載連結。上傳檔案保留在你的帳號中供重用，任務完成後可在檔案管理中刪除。';

  @override
  String get channelUploadRequired => '請填寫獨立上傳 API 金鑰及有效的非 Token Plan HTTPS 位址。';

  @override
  String get modelPresetLabel => '內建模型參數';

  @override
  String modelPresetMatched(String name) {
    return '已符合：$name';
  }

  @override
  String modelPresetApplied(String name) {
    return '已套用：$name';
  }

  @override
  String get modelPresetNone => '未自動符合內建模型，可手動選擇要套用的模型參數';

  @override
  String get modelPresetApply => '套用';

  @override
  String get modelPresetChoose => '選擇預設';

  @override
  String get modelPresetPickerTitle => '選擇內建模型參數';

  @override
  String get modelPresetSearchHint => '搜尋模型名稱、ID 或廠商…';

  @override
  String get modelPresetThinkingTag => '支援思考';

  @override
  String get modelPresetDefaultPricingNote => '未選擇計費組時，將自動按官方 API 預設價格計費。';

  @override
  String get feeGroupLoadOfficialPreset => '套用官方定價';

  @override
  String get feeGroupPresetPickerTitle => '官方 API 定價預設';

  @override
  String get modelDefaultPricingShort => '官方預設費率';

  @override
  String modelPresetReferencePrice(String price) {
    return '官方預設參考價：$price';
  }

  @override
  String get tokenBudget => 'Token 預算';

  @override
  String get behaviorAndExtensions => '行為與擴充';

  @override
  String get supportsMultimodalInput => '支援圖像/影片輸入（多模態）';

  @override
  String get supportsMultimodalInputDesc => '開啟後歸類為多模態模型，可用於提示詞助手看圖與 AI 重新命名。';

  @override
  String get reasoningEffortNotSupportedShort => '目前模型與協定不支援推理參數';

  @override
  String get transportCompatibility => '傳輸相容';

  @override
  String get transportStreamIgnoredShort => '已忽略';

  @override
  String transportSummary(String stream, String standard) {
    return '串流 $stream · 標準 $standard';
  }

  @override
  String get mediaModelChatControlsHiddenNote => '圖像與影片模型不涉及對話上下文視窗、代理讀圖與文字推理階梯，已自動隱藏無關設定。';

  @override
  String get prompts => '提示';

  @override
  String get promptLibrary => '提示庫';

  @override
  String get newPrompt => '新提示';

  @override
  String get editPrompt => '編輯提示';

  @override
  String get noPromptsSaved => '未儲存任何提示';

  @override
  String get createFirstPrompt => '建立第一個提示';

  @override
  String get deletePromptConfirmTitle => '刪除提示？';

  @override
  String deletePromptConfirmMessage(String title) {
    return '您確定要刪除「$title」嗎？';
  }

  @override
  String get title => '標題';

  @override
  String get tagCategory => '標籤（類別）';

  @override
  String get promptContent => '提示內容';

  @override
  String get userPrompts => '使用者提示';

  @override
  String get refinerPrompts => 'Refiner 提示';

  @override
  String get systemTemplates => '系統範本';

  @override
  String get templateType => '範本類型';

  @override
  String get typeRename => '批次重新命名';

  @override
  String get typeRefiner => '提示 Refiner';

  @override
  String get categoriesTab => '類別';

  @override
  String get addCategory => '新增類別';

  @override
  String get editCategory => '編輯類別';

  @override
  String get library => '媒體庫';

  @override
  String get refiner => 'Refiner';

  @override
  String get selectionMode => '選擇模式';

  @override
  String nSelected(int count) {
    return '已選擇 $count 項';
  }

  @override
  String get categorize => '歸類';

  @override
  String get bulkCategorize => '批次歸類';

  @override
  String get selectCategoriesToApply => '選擇要套用到所選提示的類別：';

  @override
  String deleteNPromptsConfirm(int count) {
    return '刪除 $count 個提示？';
  }

  @override
  String get actionCannotBeUndone => '此操作無法復原。';

  @override
  String deleteCategoryConfirmMessage(String name) {
    return '刪除類別「$name」？其中的提示將移至 General。';
  }

  @override
  String get moveToTop => '移到頂部';

  @override
  String get moveToBottom => '移到底部';

  @override
  String get addSystemTemplateHint => '在此新增用於 Refiner 或批次重新命名的系統範本。';

  @override
  String importFailed(String error) {
    return '匯入失敗：$error';
  }

  @override
  String get newTemplate => '新增範本';

  @override
  String get reorderDisabledWhileFiltered => '篩選或搜尋時無法拖曳排序';

  @override
  String get matchModeLabel => '符合';

  @override
  String get matchAny => '任一';

  @override
  String get matchAllTags => '全部';

  @override
  String promptFilterSummary(int count, int matches) {
    return '$count 個分類篩選中 · 符合 $matches 條';
  }

  @override
  String get promptEditorSubtitle => '儲存後可在工作台右欄一鍵套用';

  @override
  String get categoryColorHint => '顏色只用來區分類別';

  @override
  String promptCount(int count) {
    return '$count 條提示詞';
  }

  @override
  String get categoryDeleteNote => '刪除分類時，它底下的提示詞會落回 General，不會被刪除。';

  @override
  String importFileSummary(String file, int count) {
    return '$file · $count 條';
  }

  @override
  String importMergeDetail(int current) {
    return '保留現有 $current 條，追加不重複的';
  }

  @override
  String importReplaceDetail(int current, int count) {
    return '刪除現有 $current 條，只保留檔案裡的 $count 條';
  }

  @override
  String get promptLibraryEmptyHint => '把工作台裡用順手的提示詞存下來，下次一鍵套用。';

  @override
  String get colorPresets => '預設';

  @override
  String get presetOutput => '產出';

  @override
  String get presetOutputPrompt => '提示詞';

  @override
  String get presetOutputAnalysis => '分析文字';

  @override
  String get presetOutputAnalysisShort => '分析';

  @override
  String get presetOutputPromptHelp => '助手把結果做成提示詞卡交付，帶版本，可一鍵套用到工作台。';

  @override
  String get presetOutputAnalysisHelp => '助手按這條預設規定的結構直接在對話裡回答，結果可複製。你明確要求時，它仍然可以另給一條提示詞。';

  @override
  String get settings => '設定';

  @override
  String get appearance => '外觀';

  @override
  String get connectivity => '連線';

  @override
  String get application => '應用程式';

  @override
  String get proxySettings => '代理伺服器設定';

  @override
  String get enableProxy => '啟用全域代理伺服器';

  @override
  String get proxyUrl => '代理伺服器 URL (主機:連接埠)';

  @override
  String get proxyUsername => '代理伺服器使用者名稱 (選用)';

  @override
  String get proxyPassword => '代理伺服器密碼 (選用)';

  @override
  String get language => '語言';

  @override
  String get themeAuto => '自動';

  @override
  String get themeLight => '淺色';

  @override
  String get themeDark => '深色';

  @override
  String get themeColor => '主題色';

  @override
  String get themeColorHintCards =>
      '每張卡左半是淺色模式、右半是深色模式，裡面的按鈕、開關、選取列都用該模式實際會畫出的那個色號。兩個色號各自校準過：淺色偏深保白字可讀，深色偏亮偏飽和，壓在主色上的字改用同色相深墨。';

  @override
  String get themeColorHintDots => '每套主題色含淺色 / 深色兩個經過校準的色號：淺色模式用較深的那一個，深色模式換成較亮、較飽和的那一個。長按色塊可看色號。';

  @override
  String themeColorPair(String light, String dark) {
    return '淺 $light · 深 $dark';
  }

  @override
  String get themeColorCustom => '自訂…';

  @override
  String get font => '字型';

  @override
  String get fontSystem => '系統預設';

  @override
  String get fontDownloadTitle => '下載字型';

  @override
  String get fontDownloadPrompt => '此字型未隨應用程式打包，首次使用前需要下載一次。';

  @override
  String get fontDownloadAction => '下載';

  @override
  String get fontDownloading => '正在下載字型…';

  @override
  String get fontDownloadFailed => '字型下載失敗，請檢查網路後重試。';

  @override
  String get renderingGpu => '算圖 GPU';

  @override
  String get renderingGpuUnavailable => '無法取得';

  @override
  String get openGraphicsSettings => 'Windows 圖形設定';

  @override
  String get reduceVisualEffects => '減少視覺效果';

  @override
  String get reduceVisualEffectsDesc => '關閉模糊效果，在內顯或低效能 GPU 上獲得更流暢的體驗。';

  @override
  String get endpointUrl => '端點 URL';

  @override
  String get apiKey => 'API 金鑰';

  @override
  String get outputDirectory => '輸出目錄';

  @override
  String get notSet => '未設定';

  @override
  String get dataManagement => '資料管理';

  @override
  String get exportSettings => '匯出設定';

  @override
  String get importSettings => '匯入設定';

  @override
  String get openAppDataDirectory => '開啟應用程式資料目錄';

  @override
  String get mcpServerSettings => 'MCP 伺服器設定';

  @override
  String get enableMcpServer => '啟用 MCP 伺服器';

  @override
  String get port => '連接埠';

  @override
  String get resetAllSettings => '重設所有設定';

  @override
  String get confirmReset => '要重設所有設定嗎？';

  @override
  String get resetWarning => '這將會刪除所有設定、模型和新增的資料夾。此動作無法復原。';

  @override
  String get resetEverything => '全部重設';

  @override
  String get settingsExported => '設定已成功匯出';

  @override
  String get settingsImported => '設定已成功匯入';

  @override
  String get exportOptions => '匯出選項';

  @override
  String get includeDirectories => '包含目錄設定';

  @override
  String get includeDirectoriesDesc => '工作台/瀏覽器目錄和輸出路徑';

  @override
  String get includePrompts => '包含提示';

  @override
  String get includePromptsDesc => '使用者和系統提示庫';

  @override
  String get includeUsage => '包含用量指標';

  @override
  String get includeUsageDesc => 'API Token 消耗歷史記錄';

  @override
  String get exportNow => '立即匯出';

  @override
  String get importOptions => '匯入選項';

  @override
  String get notInBackup => '備份檔案中不可用';

  @override
  String get importSettingsConfirm => '這將會取代您目前所有的模型、通道和類別。\n\n注意：獨立的提示庫不受此匯入影響。請使用「提示」畫面進行提示資料管理。';

  @override
  String get importAndReplace => '匯入並取代';

  @override
  String get importErrorPromptsOnly => '這是提示詞庫匯出檔案，不是完整備份。請在提示詞頁面匯入。';

  @override
  String get importErrorNotABackup => '該檔案不是有效的備份檔案。請選擇透過「匯出設定」產生的檔案。';

  @override
  String get importErrorNewerSchema => '該備份由更新版本的應用程式建立。請先升級應用程式後再匯入。';

  @override
  String get importMode => '匯入模式';

  @override
  String get merge => '合併';

  @override
  String get replaceAll => '全部取代';

  @override
  String get portableMode => '可攜式模式';

  @override
  String get portableModeDesc => '將資料庫和快取儲存在應用程式資料夾中 (需要重新啟動)';

  @override
  String get restartRequired => '需要重新啟動';

  @override
  String get restartMessage => '必須重新啟動應用程式才能套用資料儲存位置的變更。';

  @override
  String get enableNotifications => '啟用系統通知';

  @override
  String get runSetupWizard => '執行設定精靈';

  @override
  String get clearTempFiles => '清理暫存檔案';

  @override
  String get clearCookieHistory => '清除 Cookie 紀錄';

  @override
  String get clearCookieHistoryNote => '下載器記住的網站 Cookie';

  @override
  String get clearCookieHistoryConfirm => '清除下載器記住的所有網站 Cookie？已加入佇列的下載不受影響。';

  @override
  String get cookieHistoryCleared => 'Cookie 紀錄已清除。';

  @override
  String get clearTempFilesConfirmTitle => '清理暫存檔案？';

  @override
  String clearTempFilesConfirmMessage(String size) {
    return '將刪除 $size 的遮罩、裁切副本、下載器快取與影片縮圖。暫存工作區中指向這些檔案的項目會一併移除；你自己資料夾中的檔案不受影響。';
  }

  @override
  String tempFilesCleared(String size) {
    return '已釋放 $size。';
  }

  @override
  String get enableApiDebug => '啟用 API 偵錯記錄';

  @override
  String get apiDebugDesc => '將原始 API 要求和回應記錄到檔案中以進行疑難排解。警告：如果未遮罩，API 金鑰等敏感資料可能會被記錄。';

  @override
  String get openLogFolder => '開啟記錄資料夾';

  @override
  String get iosOutputRecommend => '建議：在 iOS 上保留預設值。應用程式的資料夾可在「檔案」應用程式中看到。';

  @override
  String get knowledgeBaseFolder => '知識庫資料夾';

  @override
  String get kbOpenFolder => '開啟資料夾';

  @override
  String get kbInvalidDir => '資料夾不存在';

  @override
  String get kbMissingEntry => '資料夾中缺少入口檔案 README.md';

  @override
  String get assistantContextRatio => '助手摘要閾值';

  @override
  String get assistantContextRatioDesc => '提示詞助手在上下文佔用達到模型視窗的該比例時自動摘要對話，騰出空間繼續工作。僅對已設定上下文大小的模型生效。';

  @override
  String get kbSubAgent => '知識庫子代理';

  @override
  String get kbSubAgentDesc => '允許助手把知識庫檢索交給子代理，在獨立上下文中通讀檔案，保持主對話輕量。實驗性功能。';

  @override
  String get kbSubAgentModel => '子代理模型';

  @override
  String get kbSubAgentModelFollow => '跟隨會話模型';

  @override
  String get kbSubAgentModelMissing => '綁定的模型已不存在——在重新選擇之前，委託功能將被停用。';

  @override
  String get assistantRetention => '助手對話保留數量';

  @override
  String get assistantRetentionDesc => '超出數量的較舊提示詞助手對話將被自動刪除';

  @override
  String get about => '關於';

  @override
  String aboutVersion(Object version) {
    return '版本 $version';
  }

  @override
  String get aboutGithubRepo => 'GitHub 儲存庫';

  @override
  String get aboutViewSource => '查看原始碼與發行版本';

  @override
  String get aboutPrivacyPolicy => '隱私權政策';

  @override
  String get aboutPrivacyPolicyNote => '瞭解資料的使用、儲存與分享方式';

  @override
  String get aboutLicense => '授權條款';

  @override
  String aboutCopyright(Object year, Object holder) {
    return '版權所有 © $year $holder，依 MIT 授權條款發布。';
  }

  @override
  String aboutVersionBuild(Object version, Object build) {
    return '版本 $version · 建置 $build';
  }

  @override
  String get aboutChangelog => '更新日誌';

  @override
  String get aboutChangelogNote => '每個版本的發布說明';

  @override
  String get aboutThirdParty => '第三方授權';

  @override
  String get aboutThirdPartyNote => '本應用所使用的開源元件';

  @override
  String get aboutFeedback => '回報問題';

  @override
  String get aboutFeedbackNote => '提交前請附上下方的執行資訊與日誌片段';

  @override
  String get aboutActionOpen => '開啟';

  @override
  String get aboutActionView => '檢視';

  @override
  String get aboutRuntime => '執行資訊';

  @override
  String get aboutRuntimeHint => '回報問題時把這塊整段複製進 issue。';

  @override
  String get aboutRuntimeCopied => '執行資訊已複製';

  @override
  String get aboutMetaVersion => '版本';

  @override
  String get aboutMetaEngine => '引擎';

  @override
  String get aboutMetaPlatform => '平台';

  @override
  String get aboutMetaDataDir => '資料目錄';

  @override
  String get aboutModelNotice => '本應用不附帶任何模型權重；生成內容的權屬與合規責任由各通道服務條款約定。';

  @override
  String get themeMode => '主題模式';

  @override
  String get visualEffects => '效果';

  @override
  String get settingsGroupNotifications => '通知與日誌';

  @override
  String get settingsGroupDirectories => '目錄';

  @override
  String get settingsGroupAssistant => '助手';

  @override
  String get customAccentTitle => '自訂主題色';

  @override
  String get customAccentHint => '拖動色環或貼上 hex 值';

  @override
  String get customAccentDerived => '推導出的一對';

  @override
  String get customAccentPassed => '白字可用，主按鈕保持白字。';

  @override
  String get customAccentInkFallback => '白字壓不住，主按鈕改用同色相深墨字。';

  @override
  String get customAccentFailed => '該顏色無法滿足對比度要求。';

  @override
  String get fontFollowSystem => '跟隨作業系統';

  @override
  String get fontNotDownloaded => '未下載';

  @override
  String get fontDownloadedOffline => '已下載 · 可離線使用';

  @override
  String get languageFollowSystem => '跟隨系統語言';

  @override
  String get exportSettingsNote => '可選目錄設定 / 提示詞 / 用量紀錄；不含 API 金鑰';

  @override
  String get clearTempFilesNote => '遮罩 · 裁剪副本 · 下載器快取 · 影片縮圖';

  @override
  String get resetAllSettingsNote => '回到首次執行狀態';

  @override
  String get resetIrreversible => '這一步無法復原';

  @override
  String get proxyAppliesToAll => '對所有渠道請求生效';

  @override
  String get notificationsDesc => '任務完成或失敗時跳出系統通知';

  @override
  String get mcpServerDesc => '讓外部工具透過 MCP 呼叫本機能力';

  @override
  String get mcpComingSoon => '即將推出（目前版本未實作）';

  @override
  String get mcpLocalDescription => '允許本機 Agent 在應用程式執行時使用已設定的模型產生圖像和影片。可能產生供應商費用。';

  @override
  String get mcpDesktopOnly => 'MCP 服務僅支援桌面平台。';

  @override
  String get mcpRunning => '執行中';

  @override
  String get mcpStopped => '已停止';

  @override
  String get mcpChanging => '正在更新服務…';

  @override
  String get mcpInvalidPort => '請輸入 1024 至 65535 之間的連接埠。';

  @override
  String get mcpInvalidFolder => '每行必須是已存在資料夾的絕對路徑。';

  @override
  String get mcpPortBusy => '無法啟動服務，請選擇可用連接埠後重新套用。';

  @override
  String get mcpSettingsError => '無法更新 MCP 設定，請重試。';

  @override
  String get mcpReferenceFolders => '允許讀取的參考素材資料夾';

  @override
  String get mcpFoldersHint => '每行一個絕對路徑。/folder/* 僅允許直接檔案；/folder/** 或 /folder 包含子資料夾。留空則禁止本機檔案。';

  @override
  String get mcpCredentialNote => '連線設定包含私密存取權杖，請僅提供給可信任的 Agent。更換權杖會中斷現有用戶端。';

  @override
  String get mcpApply => '套用設定';

  @override
  String get mcpCopyConfiguration => '複製連線設定';

  @override
  String get mcpCopied => '已複製';

  @override
  String get mcpRotateToken => '更換存取權杖';

  @override
  String get mcpTaskOrigin => '外部 Agent · MCP';

  @override
  String get gptImageGenerationSettings => '圖像生成';

  @override
  String get gptImageTimeout => 'GPT Image 逾時';

  @override
  String get gptImageTimeoutDesc => '超過此時長會提示回應較慢，但仍繼續等待並儲存遲到的結果，直到你取消。對新請求生效。';

  @override
  String gptImageTimeoutMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String get aiConsentTitle => 'AI 資料共享';

  @override
  String get aiConsentRecipient => '實際接收方';

  @override
  String aiConsentConfiguredService(String address) {
    return '設定的服務：$address';
  }

  @override
  String aiConsentProxy(String address) {
    return '代理：$address';
  }

  @override
  String get aiConsentData =>
      '依所用功能，請求可能包含提示詞與對話歷史、選定圖片與遮罩、影片與音訊、檔案名稱與本機路徑、知識庫片段和工具結果。API Key 用於身分驗證；接收方也會取得 IP 位址等網路資訊。';

  @override
  String get aiConsentPurpose =>
      '此服務用於生成內容、助手、提示詞最佳化和 AI 重新命名，包括批次、重試、恢復的任務和 MCP 發起的請求。探索模型、查詢任務狀態與取得結果也會連線至此服務。';

  @override
  String get aiConsentConsequences =>
      '允許後，本次安裝會記住對此服務及接收方的授權。自訂位址與中轉由位址的實際營運者處理，不一定是模型廠商，並適用其資料保留與訓練政策。可在「設定 → 關於」撤回授權以阻止後續請求；已傳送的資料無法收回。';

  @override
  String get aiConsentDecline => '拒絕';

  @override
  String get aiConsentAllow => '允許共享';

  @override
  String get aiConsentManageNote =>
      '撤回會阻止後續 AI 請求，無法收回已傳送的資料。「下次詢問」僅允許再次顯示授權提示；已停止的任務需手動重試。授權不會隨備份或整庫遷移匯入。';

  @override
  String get aiConsentEmpty => '尚無 AI 資料共享決定。首次連線前會請求授權。';

  @override
  String get aiConsentAllowed => '已允許';

  @override
  String get aiConsentBlocked => '已阻止';

  @override
  String get aiConsentRevoke => '撤回';

  @override
  String get aiConsentAskAgain => '下次詢問';

  @override
  String get aiConsentSaveFailed => '無法儲存決定，本次執行中仍會阻止請求。請在結束前重試。';

  @override
  String get aiConsentBlockedError => 'AI 資料共享已阻止。請在「設定 → 關於」檢查授權，再重試。';

  @override
  String get safetySettingsStoreDesc =>
      '僅支援這些參數的 Gemini 介面會使用下列閾值。此版本最低為中等過濾，舊任務參數也受此下限約束。Veo/Imagen 及其他服務依各自政策處理，無法在此驗證其過濾效果。';

  @override
  String get safetyUnlockTitle => '解鎖調整';

  @override
  String get safetyUnlockWarning =>
      '降低過濾強度可能使你接觸有害或露骨內容。這些選項無法保證結果安全，也不會改變其他服務的政策。請理解影響後再確認；解鎖不會改變目前值或重試任務。';

  @override
  String get safetyUnlockConfirm => '我已理解，解鎖';

  @override
  String get contentSafetyReport => '回報內容問題';

  @override
  String get contentSafetyReportNote =>
      '如生成內容存在有害問題，請聯絡 Joycai：joycai@joycai.cn，說明問題、應用版本及服務／模型。請勿傳送 API Key、私人檔案或違法影像。應用不會自動附加或傳送任何內容。';

  @override
  String get contentSafetyEmail => '撰寫郵件';

  @override
  String get contentSafetyCopyEmail => '複製信箱';

  @override
  String get contentSafetyEmailCopied => '信箱已複製';

  @override
  String get contentSafetyEmailFailed => '無法開啟郵件應用，請複製信箱後手動傳送回報。';

  @override
  String get macFullDiskAccess => '完整磁碟存取';

  @override
  String get macFullDiskAccessDescription =>
      '存取資料夾仍需透過系統選擇器授權。如果已授權資料夾遭 macOS 隱私保護阻擋，可視需要開啟完整磁碟存取。';

  @override
  String get macFullDiskAccessHelp => '查看授權說明';

  @override
  String get macFullDiskAccessInstructions =>
      '在「系統設定 → 隱私權與安全性 → 完整磁碟存取權」中加入本應用程式並開啟，依系統提示重新開啟應用程式。此權限允許存取隱私保護的資料，但不會關閉 App Sandbox，也不能取代資料夾授權。';

  @override
  String get macOpenSystemSettings => '開啟系統設定';

  @override
  String get macPrivacySettingsOpenFailed => '無法開啟系統設定，請手動前往「隱私權與安全性 → 完整磁碟存取權」。';

  @override
  String get macAuthorizedFolders => '已授權資料夾';

  @override
  String get macAuthorizedFoldersDesc => '檢視或撤銷此應用程式已儲存的 macOS 資料夾存取權限。僅從功能設定中移除路徑不會自動撤銷系統權限。';

  @override
  String get macManageAuthorizedFolders => '管理權限';

  @override
  String get macNoAuthorizedFolders => '目前沒有已儲存的外部資料夾權限。';

  @override
  String get macAuthorizedFolderReadOnly => '唯讀';

  @override
  String get macRevokeFolderAccess => '撤銷';

  @override
  String get macRevokeAllFolderAccess => '全部撤銷';

  @override
  String get macAuthorizedFoldersLoadFailed => '無法讀取已儲存的資料夾權限。';

  @override
  String get macAuthorizedFoldersRevokeFailed => '無法撤銷資料夾權限。';

  @override
  String get macAuthorizedFolderRevoked => '已撤銷資料夾權限';

  @override
  String get macAuthorizedFoldersRevokedAll => '已撤銷全部資料夾權限';

  @override
  String get proxyStatusEnabled => '已啟用';

  @override
  String get proxyStatusDisabled => '已關閉';

  @override
  String get proxyOptionalTag => '選填';

  @override
  String get proxyTestConnection => '測試連線';

  @override
  String get proxyTesting => '測試中…';

  @override
  String proxyTestSuccess(int ms) {
    return '代理連線正常 · $ms ms';
  }

  @override
  String get proxyTestInvalidAddress => '請輸入有效的 host:port 代理位址。';

  @override
  String get proxyTestTimedOut => '連線逾時，請檢查代理服務是否執行中。';

  @override
  String get proxyTestRefused => '代理連接埠拒絕連線。';

  @override
  String get proxyTestFailed => '無法連線至代理伺服器。';

  @override
  String get mcpUnsavedChanges => '有未套用的變更';

  @override
  String get mcpCopyEndpoint => '複製端點';

  @override
  String get mcpAccessToken => '存取權杖';

  @override
  String get mcpRevealToken => '顯示權杖';

  @override
  String get mcpHideToken => '隱藏權杖';

  @override
  String get mcpCopyToken => '複製權杖';

  @override
  String get mcpTokenCopied => '存取權杖已複製';

  @override
  String get mcpEndpointCopied => '端點位址已複製';

  @override
  String get mcpFoldersViewList => '清單';

  @override
  String get mcpFoldersViewText => '純文字';

  @override
  String get mcpAddFolder => '新增資料夾';

  @override
  String get mcpBrowseFolder => '選擇資料夾';

  @override
  String get mcpFolderPathHint => '/path/to/references';

  @override
  String get mcpIncludeSubfolders => '包含子資料夾 (/**)';

  @override
  String get mcpFolderRecursive => '含子資料夾';

  @override
  String get mcpFolderDirectOnly => '僅目前資料夾';

  @override
  String get mcpFoldersEmpty => '尚無允許的資料夾。留空時，外部 Agent 無法讀取本機參考素材。';

  @override
  String get mcpRemoveFolder => '移除資料夾';

  @override
  String get mcpRotateTokenConfirmTitle => '更換存取權杖？';

  @override
  String get mcpRotateTokenConfirmBody => '目前使用舊權杖的 MCP 用戶端將立即中斷連線，需要更新為新的連線設定。';

  @override
  String get mcpTokenRotated => '存取權杖已更換';

  @override
  String get shortcutGridMove => '移動並選取項目';

  @override
  String get shortcutGridExtend => '擴展項目選取範圍';

  @override
  String get shortcutGridFocus => '僅移動項目焦點';

  @override
  String get shortcutGridToggle => '切換焦點項目的選取狀態';

  @override
  String get shortcutNavigateToDestination => '切到第 1…9 個頁面';

  @override
  String get shortcutShowShortcutPanel => '快捷鍵面板';

  @override
  String get shortcutOpenSettings => '設定';

  @override
  String get shortcutFocusSearch => '搜尋檔案';

  @override
  String get shortcutRefresh => '重新整理';

  @override
  String get shortcutToggleLeftPanel => '顯示 / 隱藏 目錄欄';

  @override
  String get shortcutToggleStaging => '顯示 / 隱藏 暫存欄';

  @override
  String get shortcutToggleConfigPanel => '顯示 / 隱藏 參數欄';

  @override
  String get shortcutExitSearch => '離開搜尋';

  @override
  String get shortcutSelectWorkbenchTool => '切換工具';

  @override
  String get shortcutPreview => '開啟預覽';

  @override
  String get shortcutRename => '重新命名';

  @override
  String get shortcutDelete => '刪除';

  @override
  String get shortcutRenameFolder => '重新命名資料夾';

  @override
  String get shortcutDeleteFolder => '刪除資料夾';

  @override
  String get shortcutSelectAll => '全選';

  @override
  String get shortcutClearSelection => '清空選取';

  @override
  String get shortcutCopyFileName => '複製檔名';

  @override
  String get shortcutRevealInFileManager => '在資料夾中顯示';

  @override
  String get shortcutOpenWithSystem => '用預設應用程式開啟';

  @override
  String get shortcutNewSubfolder => '新增子資料夾';

  @override
  String get shortcutsTitle => '鍵盤快捷鍵';

  @override
  String get shortcutsGroupGlobal => '全域';

  @override
  String get shortcutsGroupScreen => '目前頁面';

  @override
  String get shortcutsGroupFiles => '檔案操作';

  @override
  String get shortcutsPaneTree => '目錄樹';

  @override
  String get shortcutsPaneGrid => '檔案網格';

  @override
  String get shortcutsPaneGallery => '畫廊';

  @override
  String get shortcutsPaneStaging => '暫存欄';

  @override
  String get shortcutsPaneCanvas => '流程畫布';

  @override
  String get shortcutWorkflowRun => '執行流程';

  @override
  String get shortcutWorkflowSave => '儲存流程';

  @override
  String get shortcutWorkflowFitView => '適配畫布';

  @override
  String get shortcutWorkflowAutoLayout => '自動整理節點';

  @override
  String get shortcutWorkflowUndo => '復原流程編輯';

  @override
  String get shortcutWorkflowRedo => '重做流程編輯';

  @override
  String get shortcutWorkflowDeleteSelection => '刪除選取節點或連線';

  @override
  String get shortcutWorkflowClearSelection => '取消選取或放棄連線';

  @override
  String shortcutsActiveRegion(String region) {
    return '活動區：$region';
  }

  @override
  String get shortcutsInactiveRegion => '目前不活動';

  @override
  String get shortcutsActiveRegionNote => '這一組只作用於活動區，也就是上面點名的那一塊。點某個區即可把鍵盤交給它——正在聽鍵的那個區，選取項畫成強調色。';

  @override
  String get shortcutsClose => '關閉';

  @override
  String get shortcutsCustomise => '自訂鍵位';

  @override
  String get shortcutsCustomiseLater => '第二期';

  @override
  String get shortcutNextPane => '聚焦下一個可見欄';

  @override
  String get shortcutPreviousPane => '聚焦上一個可見欄';

  @override
  String get nativeMenuApp => 'Joycai Image AI Toolkits';

  @override
  String get nativeMenuAbout => '關於 Joycai Image AI Toolkits';

  @override
  String get nativeMenuSettings => '設定…';

  @override
  String get nativeMenuServices => '服務';

  @override
  String get nativeMenuHide => '隱藏 Joycai Image AI Toolkits';

  @override
  String get nativeMenuHideOthers => '隱藏其他';

  @override
  String get nativeMenuShowAll => '全部顯示';

  @override
  String get nativeMenuQuit => '結束 Joycai Image AI Toolkits';

  @override
  String get nativeMenuEdit => '編輯';

  @override
  String get nativeMenuUndo => '還原';

  @override
  String get nativeMenuRedo => '重做';

  @override
  String get nativeMenuCut => '剪下';

  @override
  String get nativeMenuCopy => '拷貝';

  @override
  String get nativeMenuPaste => '貼上';

  @override
  String get nativeMenuPasteStyle => '貼上並符合樣式';

  @override
  String get nativeMenuDelete => '刪除';

  @override
  String get nativeMenuSelectAll => '全選';

  @override
  String get nativeMenuFind => '尋找';

  @override
  String get nativeMenuFindPanel => '尋找…';

  @override
  String get nativeMenuReplace => '尋找並取代…';

  @override
  String get nativeMenuFindNext => '尋找下一個';

  @override
  String get nativeMenuFindPrevious => '尋找上一個';

  @override
  String get nativeMenuFindSelection => '使用所選範圍來尋找';

  @override
  String get nativeMenuJumpSelection => '跳至所選範圍';

  @override
  String get nativeMenuSpelling => '拼字與文法';

  @override
  String get nativeMenuShowSpelling => '顯示拼字與文法';

  @override
  String get nativeMenuCheckDocument => '立即檢查文件';

  @override
  String get nativeMenuCheckTyping => '輸入時檢查拼字';

  @override
  String get nativeMenuCheckGrammar => '隨拼字檢查文法';

  @override
  String get nativeMenuCorrectSpelling => '自動修正拼字';

  @override
  String get nativeMenuSubstitutions => '替代';

  @override
  String get nativeMenuShowSubstitutions => '顯示替代';

  @override
  String get nativeMenuSmartCopy => '智慧型拷貝/貼上';

  @override
  String get nativeMenuSmartQuotes => '智慧型引號';

  @override
  String get nativeMenuSmartDashes => '智慧型破折號';

  @override
  String get nativeMenuSmartLinks => '智慧型連結';

  @override
  String get nativeMenuDataDetectors => '資料偵測器';

  @override
  String get nativeMenuTextReplacement => '文字替代';

  @override
  String get nativeMenuTransformations => '轉換';

  @override
  String get nativeMenuUpperCase => '轉換為大寫';

  @override
  String get nativeMenuLowerCase => '轉換為小寫';

  @override
  String get nativeMenuCapitalize => '字首大寫';

  @override
  String get nativeMenuSpeech => '語音';

  @override
  String get nativeMenuStartSpeaking => '開始朗讀';

  @override
  String get nativeMenuStopSpeaking => '停止朗讀';

  @override
  String get nativeMenuView => '顯示';

  @override
  String get nativeMenuFullScreen => '進入全螢幕';

  @override
  String get nativeMenuWindow => '視窗';

  @override
  String get nativeMenuMinimize => '縮小';

  @override
  String get nativeMenuZoom => '縮放';

  @override
  String get nativeMenuBringFront => '將所有視窗移至最前';

  @override
  String get nativeMenuHelp => '輔助說明';

  @override
  String get workflowRestartHold => '此工作流程在上次結束時仍在等候。繼續執行可能產生費用。';

  @override
  String get workflowConfirmResume => '確認繼續';

  @override
  String get taskCancellationSaveFailed => '無法儲存取消狀態，請檢查工作清單和可用儲存空間。';

  @override
  String get workflowRecoveryBlocked => '取消狀態尚未儲存，請檢查儲存空間後再次取消。';

  @override
  String get workflowResumeFailed => '無法恢復工作流程，請檢查儲存空間後重試。';

  @override
  String get videoJobOriginMissing => '此影片任務未儲存提交位址。任務編號已保留，但無法核實原服務。';

  @override
  String get videoJobOriginInvalid => '此影片任務的提交記錄無效。若已儲存任務編號，會將其保留以便復原。';

  @override
  String get videoJobOriginChanged => '此影片任務的原模型或服務已變更或無法使用。請還原原始設定後繼續任務。';

  @override
  String get tasks => '任務';

  @override
  String get taskQueueManager => '任務佇列管理員';

  @override
  String get noTasksInQueue => '佇列中沒有任務';

  @override
  String get submitTaskFromWorkbench => '從工作台提交任務以在此處查看。';

  @override
  String taskId(String id) {
    return '任務 ID: $id';
  }

  @override
  String get pendingTasks => '待處理';

  @override
  String get processingTasks => '處理中';

  @override
  String get completedTasks => '已完成';

  @override
  String get failedTasks => '已失敗';

  @override
  String get clearCompleted => '清除已完成';

  @override
  String get clearAll => '清除全部';

  @override
  String get cancelAllPending => '取消所有待處理';

  @override
  String get cancelTask => '取消任務';

  @override
  String get removeFromList => '從清單中移除';

  @override
  String get images => '圖片';

  @override
  String filesCount(int count) {
    return '$count 個檔案';
  }

  @override
  String runningCount(int count) {
    return '$count 個執行中';
  }

  @override
  String plannedCount(int count) {
    return '$count 個已計劃';
  }

  @override
  String get taskCompletedNotification => '任務完成';

  @override
  String get taskFailedNotification => '任務失敗';

  @override
  String taskCompletedBody(String id) {
    return '任務 $id 已成功完成。';
  }

  @override
  String taskFailedBody(String id) {
    return '處理任務 $id 失敗。';
  }

  @override
  String get queueSettings => '佇列設定';

  @override
  String concurrencyLimit(int limit) {
    return '並行限制: $limit';
  }

  @override
  String taskTotalCount(int count) {
    return '共 $count 個任務';
  }

  @override
  String get filterAll => '全部';

  @override
  String get retryTask => '重試';

  @override
  String get resumeVideoJob => '繼續原任務';

  @override
  String queuedPosition(int position) {
    return '排隊第 $position 位';
  }

  @override
  String tookDuration(String duration) {
    return '耗時 $duration';
  }

  @override
  String retryCount(int count) {
    return '重試次數: $count';
  }

  @override
  String get viewTaskLog => '檢視日誌';

  @override
  String get taskLogTitle => '任務日誌';

  @override
  String get taskLogLive => '即時';

  @override
  String get noTaskLog => '此任務沒有日誌記錄。';

  @override
  String get noTaskLogHint => '本次更新之前執行的任務不會保存日誌。';

  @override
  String get taskLogCopied => '日誌已複製到剪貼簿';

  @override
  String get copyPrompt => '複製提示詞';

  @override
  String taskLogLineCount(int count) {
    return '$count 行';
  }

  @override
  String get goToWorkbench => '前往工作台';

  @override
  String get copyAll => '複製全部';

  @override
  String get copiedAll => '已複製到剪貼簿';

  @override
  String get noLogsYet => '這個任務還沒有日誌';

  @override
  String get sourceFiles => '來源檔案';

  @override
  String get requestParameters => '請求參數';

  @override
  String get outputPaths => '產物路徑';

  @override
  String get copyError => '複製錯誤';

  @override
  String taskTotalShort(int count) {
    return '共 $count';
  }

  @override
  String get statusShortRunning => '執行';

  @override
  String get statusShortPending => '待';

  @override
  String get statusShortDone => '完成';

  @override
  String get statusShortFailed => '失敗';

  @override
  String get sortNewestFirst => '最新在前';

  @override
  String get sortOldestFirst => '最早在前';

  @override
  String get sortSection => '排序';

  @override
  String get pinActiveTasks => '執行中與待處理置頂';

  @override
  String get restByCreatedTime => '其餘按建立時間';

  @override
  String get createdAt => '建立';

  @override
  String get cancelledByUser => '已取消 · 手動';

  @override
  String get noRunningTasks => '沒有執行中的任務';

  @override
  String get noPendingTasks => '沒有待處理的任務';

  @override
  String get noCompletedTasks => '沒有已完成的任務';

  @override
  String get noFailedTasks => '沒有失敗的任務';

  @override
  String filteredEmptyHint(int count) {
    return '目前篩選下沒有任務，其餘 $count 個任務未受影響。';
  }

  @override
  String get viewAllTasks => '查看全部';

  @override
  String get durationLabel => '用時';

  @override
  String get clearAllTasksTitle => '清除全部任務？';

  @override
  String clearAllRunningNote(int count) {
    return '包含 $count 個正在執行的任務';
  }

  @override
  String get clearAllKeepsFiles => '執行中的任務不受影響。已產生的檔案保留在輸出目錄裡，只是佇列裡的紀錄被清空。';

  @override
  String get taskNoOutputsFailed => '本次沒有產物——任務在寫入前就失敗了';

  @override
  String get noTaskLogCancelledHint => '任務在開始執行前被取消，所以沒有留下日誌。';

  @override
  String get imageGenerationPreview => '生成預覽 · 尚未儲存';

  @override
  String get batchSubmit => '非同步提交';

  @override
  String get batchSubmitHint => 'OpenAI Batch 費率 · 最長 24 小時 · 無即時預覽，重開應用可取回結果。';

  @override
  String get batchWaiting => '雲端處理中';

  @override
  String get batchRefresh => '重新整理非同步任務';

  @override
  String get batchRefreshAll => '重新整理所有非同步任務';

  @override
  String get batchModeAll => '全部方式';

  @override
  String get batchModeImmediate => '即時';

  @override
  String get batchModeAsync => '非同步';

  @override
  String get batchCancelling => '正在取消遠端任務';

  @override
  String get batchAttention => '需要處理 · 重新整理以重試';

  @override
  String get batchRetrieving => '正在取回結果';

  @override
  String get batchLastRefresh => '上次重新整理';

  @override
  String get batchProtected => '尚未結束的非同步任務將保留。';

  @override
  String get batchRetry => '重新產生（新請求）';

  @override
  String get batchStatusAttention => '需要處理';

  @override
  String get setupWizardTitle => '歡迎設定';

  @override
  String get welcomeMessage => '歡迎使用 Joycai Image AI Toolkits！讓我們為您完成設定。';

  @override
  String get getStarted => '開始使用';

  @override
  String get stepStorage => '儲存';

  @override
  String get setupCompleteMessage => '您已全部設定完成！盡情享受創作吧。';

  @override
  String get skip => '略過';

  @override
  String get storageLocationDesc => '選取產生的圖片將儲存的位置。';

  @override
  String get addChannelOptional => '新增您的第一個 AI 供應商通道 (選用)。';

  @override
  String get configureModelOptional => '為您的新通道設定模型 (選用)。';

  @override
  String get filenamePrefix => '檔案名稱前綴詞';

  @override
  String get installationImportTitle => '遷入舊版資料';

  @override
  String get installationImportDescription =>
      '遷入渠道、金鑰、提示詞、歷史、助手對話和私有素材。請選擇包含 joycai_workbench.db 的舊資料夾，通常位於 Library/Application Support/cn.joycai.joycaiImageAiToolkits。外部目錄需要重新授權。';

  @override
  String get installationImportSelect => '選擇舊資料夾';

  @override
  String get installationImportAcknowledge =>
      '我已結束舊版，並會保持關閉。切換到遷入的資料，現有資料另外保留、不合併；繼續進入應用後將恢復遷入的排隊任務。';

  @override
  String get installationImportStart => '複製並切換';

  @override
  String get installationImportSkip => '繼續使用目前資料';

  @override
  String get installationImportContinue => '開啟遷入的應用';

  @override
  String get installationImportSuccess => '遷入完成。來源資料和原沙盒資料均已保留。外部目錄需要重新授權；MCP 已關閉，請重新設定後啟用。';

  @override
  String get installationImportWorking => '正在複製並校驗資料，請保持視窗開啟。';

  @override
  String get installationImportInvalidSource => '請選擇此沙盒之外的舊版資料夾。不支援符號連結或互相包含的目錄。';

  @override
  String get installationImportNewerSchema => '此資料庫由更新版本建立，請先更新應用再遷入。';

  @override
  String get installationImportSourceChanged => '複製期間來源資料發生變化，請結束舊版後重試。';

  @override
  String get installationImportInvalidDatabase => '所選資料庫已損壞，或不是支援的 Joycai 資料庫。';

  @override
  String get installationImportIoError => '操作未完成。請檢查目錄存取權限和磁碟空間後重試。來源資料和原有資料均已保留。';

  @override
  String get installationImportSchedule => '遷入舊版資料';

  @override
  String get installationImportScheduleDescription => '下次啟動時開啟整庫遷入頁面。請先結束舊版；確認遷入前不改變目前資料。';

  @override
  String get installationImportScheduled => '已安排遷入頁面。請等待目前任務完成後，結束並重新開啟本應用。';

  @override
  String get credentialRecoveryTitle => '暫時無法讀取憑證';

  @override
  String get credentialRecoveryBody =>
      'Joycai 無法存取或驗證受保護的憑證。請解鎖 Mac 後重試。若仍然失敗，請恢復原 macOS 使用者帳號及簽署 App 的鑰匙圈存取權限。重試不會清除憑證，請勿刪除鑰匙圈項目。若無法恢復鑰匙圈存取或原包裝金鑰，可清除已儲存憑證後在設定中重新輸入；清除前會在資料目錄的 credential-recovery 子目錄儲存資料庫快照。';

  @override
  String get credentialRecoveryRetry => '重試';

  @override
  String get installationImportWindowsDescription =>
      '選擇包含 joycai_workbench.db 的舊資料目錄。Windows 站外安裝的資料目錄可在其設定中查看；啟用可攜模式時為程式所在目錄。資料將複製到此套件中，原資料保留。';

  @override
  String get credentialRecoveryWindowsBody =>
      'Joycai 無法驗證此 Windows 使用者的已儲存憑證。請使用原 Windows 帳戶及使用者設定檔重試。複製加密資料庫不能用於轉移憑證。重試不會清除憑證。如果無法恢復存取，可清除已儲存憑證後在設定中重新輸入。清除前會在資料目錄的 credential-recovery 子目錄儲存資料庫快照。';

  @override
  String get credentialRecoveryResetConsent =>
      '清除全部渠道金鑰、代理密碼及 MCP 權杖，保留渠道、提示詞、歷史和媒體。我會在設定中重新輸入憑證；MCP 將保持關閉。';

  @override
  String get credentialRecoveryReset => '清除憑證並繼續';

  @override
  String get credentialRecoveryDirectMacBody =>
      '此下載版無法解鎖由簽署版本加密的憑證。你的資料和金鑰未被修改。請使用原開發者身分簽署的版本重新開啟，以繼續使用現有資料。如需移轉，請從原版本匯出設定備份，並在獨立安裝中重新輸入 API 金鑰。完整磁碟存取不能授予鑰匙圈權限，請勿刪除鑰匙圈項目或重設此資料庫。';

  @override
  String get workbench => '工作台';

  @override
  String get wbModeImage => '圖像';

  @override
  String get wbModeVideo => '影片';

  @override
  String get wbTools => '工具';

  @override
  String get tempWorkspace => '臨時工作區';

  @override
  String get processResults => '處理結果';

  @override
  String get sectionSources => '來源';

  @override
  String get sectionResults => '結果';

  @override
  String get sectionWorkspace => '工作區';

  @override
  String get allSources => '全部來源';

  @override
  String get allResults => '全部結果';

  @override
  String get directories => '目錄';

  @override
  String get addFolder => '新增資料夾';

  @override
  String get noFolders => '未新增資料夾';

  @override
  String get clickAddFolder => '點擊「新增資料夾」開始掃描圖片。';

  @override
  String get noImagesFound => '未找到圖片';

  @override
  String get noResultsYet => '尚無結果';

  @override
  String get selectAll => '全選';

  @override
  String get importFromGallery => '從圖庫匯入';

  @override
  String get takePhoto => '拍照';

  @override
  String get clearTempWorkspace => '清除工作區';

  @override
  String get clearTempWorkspaceConfirmTitle => '清除暫存工作區？';

  @override
  String clearTempWorkspaceConfirmMessage(int count) {
    return '將從暫存工作區移除全部 $count 項。檔案本身不會被刪除。';
  }

  @override
  String get removeFromWorkspace => '從暫存工作區移除';

  @override
  String get noImagesSelected => '未選取圖片';

  @override
  String get imageLoadFailed => '圖片載入失敗';

  @override
  String get selectSourceDirectory => '選取來源目錄';

  @override
  String get removeFolderConfirmTitle => '移除資料夾？';

  @override
  String removeFolderConfirmMessage(String folderName) {
    return '您確定要從列表中移除「$folderName」嗎？';
  }

  @override
  String get thumbnailSize => '縮圖大小';

  @override
  String get thumbnailDisplay => '縮圖顯示';

  @override
  String get thumbnailFitContain => '適應（完整顯示）';

  @override
  String get thumbnailFitCover => '填滿（裁切鋪滿）';

  @override
  String get moveToTrash => '移至資源回收筒';

  @override
  String deleteFailed(String error) {
    return '刪除失敗：$error';
  }

  @override
  String get modelSelection => '模型選取';

  @override
  String get selectAModel => '選取模型';

  @override
  String get aspectRatio => '長寬比';

  @override
  String get resolution => '解析度';

  @override
  String get imageSizeLabel => '尺寸';

  @override
  String get quality => '品質';

  @override
  String get promptExtend => '提示詞擴寫';

  @override
  String get promptExtendOn => '開啟';

  @override
  String get promptExtendOff => '關閉';

  @override
  String get optionAuto => '自動';

  @override
  String get paramImageTask => '任務';

  @override
  String get paramMaxImages => '組圖上限';

  @override
  String get paramOutputFormat => '格式';

  @override
  String get paramOptimizeMode => '提示詞最佳化';

  @override
  String get paramWebSearch => '聯網搜尋';

  @override
  String get paramWatermark => '浮水印';

  @override
  String get taskGenerate => '生成';

  @override
  String get taskLayers => '拆圖層';

  @override
  String get taskTransparent => '透明編輯';

  @override
  String get taskUpscale => '放大';

  @override
  String maxImagesUpTo(int count) {
    return '最多 $count 張';
  }

  @override
  String get optimizeStandard => '標準';

  @override
  String get optimizeFast => '極速';

  @override
  String get qualityLow => '低';

  @override
  String get qualityMedium => '中';

  @override
  String get qualityHigh => '高';

  @override
  String get qualityXhigh => '超高';

  @override
  String get qualityMax => '最高';

  @override
  String get mjVersion => '版本';

  @override
  String get mjMode => '模式';

  @override
  String get mjStylize => '風格化';

  @override
  String get mjChaos => '混亂度';

  @override
  String get referenceImagesNotSupported => '此模型不支援參考圖，所選圖片將被忽略。';

  @override
  String referenceImagesLimited(int count) {
    return '此模型最多支援 $count 張參考圖，其餘將被忽略。';
  }

  @override
  String get prompt => '提示詞';

  @override
  String get promptHint => '在此輸入提示詞...';

  @override
  String get promptHistory => '歷史紀錄';

  @override
  String get noPromptHistory => '尚無歷史紀錄';

  @override
  String get noPromptHistoryDesc => '送出過的提示詞會顯示在這裡。';

  @override
  String get usePrompt => '使用此提示詞';

  @override
  String get applyPromptWarning => '將取代編輯器中目前的提示詞。';

  @override
  String get clearPromptHistory => '清除歷史紀錄';

  @override
  String get clearPromptHistoryConfirm => '確定清除全部歷史紀錄嗎？此操作無法復原。';

  @override
  String get timeJustNow => '剛剛';

  @override
  String timeMinutesAgo(int count) {
    return '$count 分鐘前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count 小時前';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String get prefixHint => '例如：result';

  @override
  String get processPrompt => '處理提示詞';

  @override
  String processImages(int count) {
    return '處理 $count 張圖片';
  }

  @override
  String get useStreaming => '使用串流';

  @override
  String get useStreamingDesc => '即時 AI 回應（若支援）';

  @override
  String get compressReferenceImages => '壓縮參考圖';

  @override
  String get compressReferenceImagesDesc => '超過 3MB 的圖片重新編碼為 JPEG';

  @override
  String get taskSubmitted => '任務已提交至佇列';

  @override
  String get comparator => '比較器';

  @override
  String get compareLayoutSideBySide => '左右並排';

  @override
  String get compareLayoutStacked => '上下並排';

  @override
  String get compareLayoutSlider => '滑動對比';

  @override
  String get compareSyncTransform => '同步縮放平移';

  @override
  String get comparatorEmptyHint => '從檔案瀏覽器或任務結果傳送，也可以直接從庫中選取兩張圖';

  @override
  String get comparatorPickRaw => '選取原圖';

  @override
  String get comparatorPickAfter => '選取效果圖';

  @override
  String comparatorZoomSynced(int percent) {
    return '縮放 $percent% · 已同步';
  }

  @override
  String comparatorZoomIndependent(int percent) {
    return '縮放 $percent% · 獨立';
  }

  @override
  String comparatorSizeReduction(String percent) {
    return '體積減少 $percent';
  }

  @override
  String comparatorSizeIncrease(String percent) {
    return '體積增加 $percent';
  }

  @override
  String get fileSize => '檔案大小';

  @override
  String get sendToComparator => '發送到比較器';

  @override
  String get sendToComparatorRaw => '設為原始圖 (RAW)';

  @override
  String get sendToComparatorAfter => '設為處理後 (Result)';

  @override
  String get sendToFirstFrame => '設為影片首格';

  @override
  String get sendToLastFrame => '設為影片末格';

  @override
  String get sendToVideoReferences => '加入影片參考圖';

  @override
  String get sendToSelection => '新增至選取項目';

  @override
  String get sendToOptimizer => '發送到提示詞助手';

  @override
  String get menuQuickMask => '遮罩';

  @override
  String get menuQuickCrop => '裁切';

  @override
  String get menuQuickAssistant => '助手';

  @override
  String get menuSetAs => '設為';

  @override
  String get menuSetAsRaw => '原始圖 RAW';

  @override
  String get menuSetAsAfter => '處理後 After';

  @override
  String get menuSetAsFirstFrame => '影片首格';

  @override
  String get menuSetAsLastFrame => '影片末格';

  @override
  String get menuFileGroup => '檔案';

  @override
  String get menuExportGroup => '匯出';

  @override
  String get selectFromLibrary => '從庫中選取';

  @override
  String get metadataSelectedNone => '未選取圖片中繼資料';

  @override
  String get labelRaw => '原始';

  @override
  String get labelAfter => '處理後';

  @override
  String get cropAndResize => '裁切與調整大小';

  @override
  String get overwriteSource => '覆蓋原始檔案';

  @override
  String get overwriteConfirmTitle => '覆蓋原始檔案？';

  @override
  String get overwriteConfirmMessage => '此操作將永久替換原始檔案。您確定嗎？';

  @override
  String get overwriteConfirmSaveCopyInstead => '改為儲存副本';

  @override
  String get overwriteConfirmSubtitle => '此操作無法復原';

  @override
  String get overwriteConfirmKeepOriginalHint => '如需保留原圖，可改用「儲存副本」。';

  @override
  String overwriteUnsupportedFormat(String format) {
    return '無法覆蓋 $format 檔案——此格式只能讀取、不能寫入。請改用「儲存副本」。';
  }

  @override
  String get saveToTempSuccess => '圖片已儲存至臨時工作區';

  @override
  String get overwriteSuccess => '原始檔案已更新';

  @override
  String get custom => '自訂';

  @override
  String get cropResizeFreeRatio => '自由';

  @override
  String get resize => '調整大小';

  @override
  String get maintainAspectRatio => '保持長寬比';

  @override
  String get width => '寬度';

  @override
  String get height => '高度';

  @override
  String get sampling => '採樣';

  @override
  String get reset => '重設';

  @override
  String cropResizeOriginalInfo(int width, int height, String size) {
    return '原圖 $width×$height · $size';
  }

  @override
  String cropResizeCanvasLabel(String name) {
    return '$name（原圖預覽）';
  }

  @override
  String get cropResizeCropOnly => '裁切';

  @override
  String cropResizeCropAndScale(int percent) {
    return '裁切 + 縮放 $percent%';
  }

  @override
  String get cropResizeOutputPreview => '輸出預覽';

  @override
  String cropResizeOutputSummary(
    String originalSize,
    String outputSize,
    String operation,
    String sampling,
  ) {
    return '$originalSize → $outputSize · $operation · $sampling';
  }

  @override
  String cropResizeWillSaveTo(String path) {
    return '副本將存入 $path';
  }

  @override
  String get cropResizeTempWorkspaceLabel => '臨時工作區';

  @override
  String get saveCopy => '儲存副本';

  @override
  String get cropResizeSaveDestinationHint => '到工作區';

  @override
  String get cropResizeResample => '重新取樣';

  @override
  String get fitToWindow => '適應視窗';

  @override
  String get drawMask => '繪製遮罩';

  @override
  String get maskEditor => '遮罩編輯器';

  @override
  String get brushSize => '畫筆大小';

  @override
  String get maskColor => '遮罩顏色';

  @override
  String get maskOpacity => '遮罩透明度';

  @override
  String get undo => '復原';

  @override
  String get saveToTemp => '儲存到工作區';

  @override
  String get binaryMode => '二進制模式';

  @override
  String maskSourceCaption(int width, int height) {
    return '遮罩 $width×$height';
  }

  @override
  String maskBrushBadge(String color, int size) {
    return '$color筆刷 · $size px';
  }

  @override
  String get maskOutputLabel => '輸出';

  @override
  String maskOutputSummary(int width, int height) {
    return '遮罩 $width×$height · PNG（黑白）';
  }

  @override
  String maskCompositeOutputSummary(int width, int height) {
    return '合成圖 $width×$height · PNG';
  }

  @override
  String maskWillSaveTo(String path) {
    return '遮罩將存入 $path';
  }

  @override
  String get maskSaveComposite => '儲存合成圖';

  @override
  String get maskSaveMask => '儲存遮罩';

  @override
  String get maskSaved => '遮罩已儲存到工作區';

  @override
  String maskSaveError(String error) {
    return '儲存遮罩出錯：$error';
  }

  @override
  String get promptOptimizer => '提示詞助手';

  @override
  String get refinerModel => '優化模型';

  @override
  String get systemPrompt => '系統提示詞';

  @override
  String get roughPrompt => '初步想法 / 草稿';

  @override
  String get applyToWorkbench => '套用到工作台';

  @override
  String get promptApplied => '提示詞已套用到工作台';

  @override
  String refineFailed(String error) {
    return '優化失敗: $error';
  }

  @override
  String get optChatHint => '描述你的想法或貼上粗略提示詞...';

  @override
  String get optSend => '傳送';

  @override
  String get optNewSession => '新對話';

  @override
  String get optGeneratedImage => '助理生成的圖片';

  @override
  String get optGeneratedImageUnavailable => '無法開啟生成的圖片。';

  @override
  String get optGeneratedImageUnsaved => '這張圖片未能儲存到對話。';

  @override
  String get optToolListImages => '查看了參考圖清單';

  @override
  String optToolViewImage(String name) {
    return '查看了參考圖：$name';
  }

  @override
  String get optPromptTitle => '優化提示詞';

  @override
  String get optCopy => '複製';

  @override
  String get optPromptCopied => '提示詞已複製到剪貼簿';

  @override
  String get optViewed => 'AI 已查看';

  @override
  String get optRemoveImage => '移除圖片';

  @override
  String get optEmptyImagesHint => '在圖庫中右鍵圖片，選擇「發送到提示詞助手」即可加入此處。';

  @override
  String get referenceImages => '參考圖片';

  @override
  String get firstFrame => '首幀';

  @override
  String get lastFrame => '尾幀';

  @override
  String get generateVideo => '生成影片';

  @override
  String get frames => '幀控制';

  @override
  String get videoResolution => '影片解析度';

  @override
  String get videoAspectRatio => '影片比例';

  @override
  String get videoSeconds => '時長';

  @override
  String get videoQualityStandard => '標準';

  @override
  String get videoQualityHigh => '高畫質';

  @override
  String get openInSystemPlayer => '在系統播放器中打開';

  @override
  String get dropVideoReferenceHere => '在此處拖入用於風格/內容參考的圖片';

  @override
  String get executionLogs => '執行日誌';

  @override
  String get saveToPhotos => '儲存到照片';

  @override
  String get saveToGallery => '儲存到相簿';

  @override
  String get savedToPhotos => '已儲存到照片';

  @override
  String saveFailed(String error) {
    return '儲存失敗：$error';
  }

  @override
  String get iosSandboxActive => 'iOS 沙盒已啟用';

  @override
  String get iosSandboxDesc => '在 iOS 上，請使用頂部工具列中的「從圖庫匯入」按鈕將圖片新增到您的臨時工作區。';

  @override
  String get mobileSandboxActive => '行動裝置儲存限制';

  @override
  String get mobileSandboxDesc => '在行動裝置上，操作系統可能會限制直接存取資料夾。建議使用頂部工具列中的「從圖庫匯入」按鈕。';

  @override
  String get tapToPick => '點擊選取';

  @override
  String get goToGallery => '前往圖庫';

  @override
  String get binaryModeActive => '二值化模式已啟用 — 背景已隱藏以匯出純淨遮罩';

  @override
  String get imageSizeAuto => '自動';

  @override
  String get imageSizeCustom => '自訂';

  @override
  String get imageSizeRatio => '比例';

  @override
  String get imageSizeLongEdge => '長邊';

  @override
  String get imageSizeWidth => '寬度';

  @override
  String get imageSizeHeight => '高度';

  @override
  String get safetySettings => 'Gemini 安全過濾';

  @override
  String get safetySettingsDesc =>
      '僅支援這些參數的 Gemini 介面會使用下列閾值（由嚴格到寬鬆），Veo/Imagen 不支援。其他服務依各自政策處理，本應用無法驗證其過濾效果。下方顯示目前已儲存的選擇。';

  @override
  String get safetyCategoryHarassment => '騷擾內容';

  @override
  String get safetyCategoryHateSpeech => '仇恨言論';

  @override
  String get safetyCategorySexuallyExplicit => '露骨色情';

  @override
  String get safetyCategoryDangerousContent => '危險內容';

  @override
  String get safetyThresholdBlockLowAndAbove => '封鎖大部分';

  @override
  String get safetyThresholdBlockMediumAndAbove => '封鎖一部分';

  @override
  String get safetyThresholdBlockOnlyHigh => '封鎖少部分';

  @override
  String get safetyThresholdBlockNone => '全部不封鎖';

  @override
  String get safetyThresholdOff => '關閉過濾';

  @override
  String get optModeSystemPrompt => '任務預設';

  @override
  String get optModeKnowledge => '知識庫';

  @override
  String get knowledgeBase => '知識庫';

  @override
  String get optKbNotConfigured => '知識庫未設定或無效，請先在設定中選擇知識庫資料夾。';

  @override
  String get optToolListKnowledge => '瀏覽了知識庫檔案列表';

  @override
  String optToolReadKnowledge(String name) {
    return '閱讀知識庫：$name';
  }

  @override
  String get optHistory => '歷史對話';

  @override
  String get optNoHistory => '尚無已儲存的對話';

  @override
  String get optDeleteSessionConfirm => '確定永久刪除該對話？';

  @override
  String get optKbEntryTooLarge =>
      '知識庫的 README.md 佔用了該模型上下文視窗的很大一部分。它每次請求都會重送，且摘要無法壓縮它——請精簡它，或改用視窗更大的模型。';

  @override
  String get optCompactedNotice => '較早的對話已壓縮為摘要，以節省上下文。';

  @override
  String get optRoundLimitNotice => '助手在這則訊息上已用完步驟上限，尚未給出最終答覆。傳送一則後續訊息（例如「繼續」）即可讓它接著做。';

  @override
  String get optTruncatedTail => '回覆在輸出上限處被截斷';

  @override
  String get optOpenModelSettings => '到模型設定調整最大輸出';

  @override
  String get optTruncatedTitle => '交付被輸出上限截斷';

  @override
  String get optTruncatedBody =>
      '連續兩次回覆在交付時觸及模型的輸出 token 上限，本輪已停止，未執行任何半截的工具呼叫。請到模型設定裡調高「最大輸出」——提示詞助手的一次交付約 6–8k tokens，且思考與正文共用該上限。';

  @override
  String get optAdjustOutputCap => '調整最大輸出';

  @override
  String get optKbDistillRequested => '已請求：將本次調優經驗總結進知識庫。';

  @override
  String get optResultFeedbackAction => '回饋給助手';

  @override
  String get optResultFeedbackChatLabel => '結果圖回饋';

  @override
  String get optResultFeedbackHint => '這張圖哪裡不符合預期？';

  @override
  String get optFeedbackSatisfied => '滿意';

  @override
  String get optFeedbackUnsatisfied => '不滿意';

  @override
  String get optFeedbackReasonPromptMismatch => '與提示不符';

  @override
  String get optFeedbackReasonComposition => '構圖';

  @override
  String get optFeedbackReasonColorLight => '色彩 / 光線';

  @override
  String get optFeedbackReasonDetail => '細節崩壞';

  @override
  String get optFeedbackReasonStyle => '風格偏離';

  @override
  String get optFeedbackHintSatisfied => '哪一點做對了？寫下來，助手下次會保留這些處理（可選）';

  @override
  String get optFeedbackHintUnsatisfied => '哪裡不符合預期？越具體越好（可選）';

  @override
  String get optFeedbackRunPromptLabel => '本次執行的提示詞';

  @override
  String get optFeedbackFooterNote => '寫入這條提示詞的執行記錄；助手修改提示詞時會參考';

  @override
  String get optSendFeedback => '傳送回饋';

  @override
  String optFeedbackSendShortcut(String modifier) {
    return '${modifier}Enter 傳送';
  }

  @override
  String optFeedbackRunToday(String time) {
    return '今天 $time';
  }

  @override
  String get optResultFeedbackSent => '已回饋給助手';

  @override
  String get optDistillAction => '總結本次經驗';

  @override
  String get optDistillDisabledTooltip => '本次會話還沒有 prompt 版本，先讓助手最佳化一次';

  @override
  String optDistillCounts(int versions, int feedbacks) {
    return '$versions 個版本 · $feedbacks 條回饋';
  }

  @override
  String get optDistillAlreadyPending => '總結請求已在等待執行。';

  @override
  String get optResultImages => '結果圖';

  @override
  String get optResultNoFeedback => '未回饋';

  @override
  String get optDistillDoneTitle => '本次經驗已寫入知識庫';

  @override
  String get optSaveFinalPrompt => '將最終 prompt 存入提示詞庫';

  @override
  String get optTimelineTitle => '迭代時間線';

  @override
  String optTimelineCount(int count) {
    return '$count 版';
  }

  @override
  String get optFeedbackShort => '回饋';

  @override
  String get optPromptVersionLabel => '提示詞';

  @override
  String get optImageMissing => '該對話的部分參考圖已不存在，可重新加入後繼續使用。';

  @override
  String get optRetry => '重試';

  @override
  String get optModeKnowledgeEdit => '維護';

  @override
  String optToolWriteKnowledge(String name) {
    return '建議更新知識庫：$name';
  }

  @override
  String get kbEditProposedCreate => '新增檔案';

  @override
  String get kbEditProposedUpdate => '更新檔案';

  @override
  String kbEditScopeReplace(String heading) {
    return '取代小節 $heading';
  }

  @override
  String kbEditScopeAppend(String heading) {
    return '追加到小節 $heading';
  }

  @override
  String get kbEditScopeAppendEnd => '追加到檔案結尾';

  @override
  String get kbEditApply => '寫入檔案';

  @override
  String get kbEditReject => '捨棄';

  @override
  String get kbEditApplied => '已寫入磁碟';

  @override
  String get kbEditRejected => '已捨棄';

  @override
  String get kbEditFailedShort => '寫入失敗';

  @override
  String kbEditShow(int chars) {
    return '展開內容（$chars 字元）';
  }

  @override
  String get kbEditHide => '收合內容';

  @override
  String kbEditShrinkWarning(int oldChars, int newChars) {
    return '新內容比目前檔案短很多（$oldChars → $newChars 字元），請先確認內容完整再寫入。';
  }

  @override
  String kbEditFailed(String error) {
    return '寫入失敗：$error';
  }

  @override
  String kbScaffoldAlreadyInit(String name) {
    return '已初始化——該資料夾已有 $name，不會被更動。';
  }

  @override
  String get kbScaffoldCreate => '初始化';

  @override
  String kbScaffoldConfirm(String path) {
    return '將把 $path 初始化為知識庫，並在其中建立範例規則檔案。是否繼續？';
  }

  @override
  String kbScaffoldDone(int created) {
    return '知識庫已初始化：新增 $created 個檔案。';
  }

  @override
  String kbScaffoldFailed(String error) {
    return '建立知識庫失敗：$error';
  }

  @override
  String get optAskUserTitle => '助手需要確認幾個問題';

  @override
  String get optAskUserMultiHint => '可複選';

  @override
  String get optAskUserOtherHint => '其他 / 補充說明...';

  @override
  String get optAskUserConfirm => '送出回答';

  @override
  String get optAskUserAnswered => '已回答';

  @override
  String get optAskUserDismissed => '已在對話中繼續';

  @override
  String optAgentSteps(int count) {
    return 'Agent 過程 · $count 步';
  }

  @override
  String optAgentStepsImages(int count) {
    return '檢視 $count 張參考圖';
  }

  @override
  String optAgentStepsDocs(int count) {
    return '閱讀 $count 篇文件';
  }

  @override
  String optAgentStepsExpand(int count) {
    return '展開全部 $count 步';
  }

  @override
  String get optAgentStepsCollapse => '收合步驟';

  @override
  String get optPromptExpand => '展開全文';

  @override
  String get optPromptCollapse => '收合';

  @override
  String get optKbReady => '已初始化';

  @override
  String optKbTreeStats(int files, int dirs) {
    return '$files 篇文件 · $dirs 個目錄';
  }

  @override
  String optKbContentUpdated(String time) {
    return '內容更新於 $time';
  }

  @override
  String get optKbRescan => '重新掃描';

  @override
  String get optKbCitedThisRound => '本輪引用';

  @override
  String optKbCitedAll(int count) {
    return '全部 $count 篇';
  }

  @override
  String get optKbCitedNone => '尚無引用';

  @override
  String get optCtxTitle => '上下文佔用';

  @override
  String get optCtxSystemPrompt => '系統提示詞';

  @override
  String get optCtxTools => '工具定義';

  @override
  String get optCtxHistory => '對話歷史';

  @override
  String get optCtxRemaining => '剩餘視窗';

  @override
  String get optCtxWindowUnknown => '視窗未設定';

  @override
  String get optCtxWindowUnlimited => '不限';

  @override
  String get optCtxWindowAssumed => '此模型未設定上下文視窗，這裡以預設值估算。';

  @override
  String optAttachedImages(int count) {
    return '$count 張參考圖隨訊息傳送';
  }

  @override
  String get optSendHint => 'Enter 傳送 · Shift+Enter 換行';

  @override
  String get optRefNumberingHint => '序號與提示詞中引用的檔名對應，agent 可檢視這些圖片。';

  @override
  String get optRefReorderHint => '拖動卡片調整順序。序號就是傳給助手的順序，也是提示詞裡引用的編號。';

  @override
  String get optRefReorderHintTouch => '長按卡片後拖動調整順序。序號就是傳給助手的順序。';

  @override
  String get optRefReorderLocked => '助手回覆中，結束後可調整順序。';

  @override
  String get optRunning => '執行中';

  @override
  String optRunningStep(int count) {
    return '執行中 · 步驟 $count';
  }

  @override
  String get optAgentStepsRunning => 'Agent 過程 · 進行中';

  @override
  String get optAgentStepWorking => '正在執行下一步…';

  @override
  String optAgentStepStreaming(int count) {
    return '模型正在輸出… 已接收 $count 字';
  }

  @override
  String optElapsedSeconds(int seconds) {
    return '已用 ${seconds}s';
  }

  @override
  String optElapsedMinutes(int minutes, int seconds) {
    return '已用 ${minutes}m ${seconds}s';
  }

  @override
  String get optChatBusyHint => 'Agent 正在執行，完成後可繼續輸入…';

  @override
  String get optAbort => '中斷';

  @override
  String get optAbortHint => 'Esc 中斷';

  @override
  String get optKbSearching => '檢索中';

  @override
  String get optKbCitedRunning => '進行中';

  @override
  String get optSysPromptPick => '選擇任務預設';

  @override
  String get optSysPromptSearch => '搜尋預設…';

  @override
  String get optSysPromptUnsaved => '未儲存';

  @override
  String get optSysPromptSave => '儲存';

  @override
  String get optSysPromptReset => '重設';

  @override
  String get optSysPromptSaved => '預設已儲存';

  @override
  String get optSysPromptHint => '寫下希望助手遵循的指令…';

  @override
  String optSysPromptChars(int count) {
    return '$count 字';
  }

  @override
  String optSysPromptTokens(String tokens) {
    return '約 $tokens tokens';
  }

  @override
  String get optSysPromptNoKb => '此模式不讀取知識庫；助手仍會查看參考圖，並可能向你提問。';

  @override
  String get kbEditNoChange => '此提議未變更檔案內容。';

  @override
  String get kbEditPendingTitle => '待確認變更';

  @override
  String get kbEditWriteAll => '全部寫入';

  @override
  String get kbEditDiscardAll => '全部捨棄';

  @override
  String kbEditConfirmAll(int count) {
    return '確認寫入 $count 處';
  }

  @override
  String optKbDocCount(int count) {
    return '$count 篇';
  }

  @override
  String get optKbSearchDocs => '搜尋文件…';

  @override
  String get optKbTreeEmpty => '這個知識庫裡還沒有文件';

  @override
  String get optKbTreeScanFailed => '無法讀取知識庫資料夾';

  @override
  String get optKbTreeNoMatch => '沒有符合的文件';

  @override
  String get optKbTreeChanged => '已改';

  @override
  String get optKbTreeAdded => '新增';

  @override
  String optKbTreePending(int count) {
    return '$count 處變更待確認';
  }

  @override
  String get kbWritePolicyTitle => '寫入權限';

  @override
  String get kbWriteAllow => '允許 agent 寫入知識庫';

  @override
  String get kbWriteConfirmEach => '寫入前逐條確認';

  @override
  String get kbWriteBackup => '覆蓋前保留 .bak 副本';

  @override
  String get kbWriteNoConfirmWarning => '關閉逐條確認後，agent 起草的內容會不經你過目直接寫進檔案。';

  @override
  String get wbToolComparatorShort => '對比器';

  @override
  String get wbToolMaskShort => '遮罩';

  @override
  String get wbToolCropShort => '裁剪';

  @override
  String get wbToolAssistantShort => '助手';

  @override
  String get wbToolGalleryShort => '畫廊';

  @override
  String get galleryViewWorkspace => '工作區';

  @override
  String get galleryViewSourcesShort => '來源';

  @override
  String get galleryViewResultsShort => '結果';

  @override
  String get galleryDropTitle => '將圖片拖放到此處…';

  @override
  String get galleryEmptyWorkspaceTitle => '拖放檔案到此處';

  @override
  String get galleryEmptyWorkspaceDesc => '拖入圖片或影片，加入臨時工作區';

  @override
  String get galleryEmptySourceDesc => '此來源下沒有受支援的圖片';

  @override
  String get galleryScanning => '正在掃描檔案…';

  @override
  String get wbGenerationConfig => '生成設定';

  @override
  String get selectionSendToAssistant => '傳送到助手';

  @override
  String shareCount(int count) {
    return '分享 ($count)';
  }

  @override
  String get selectionReorderHint => '拖動重排 · 序號即送入模型的順序';

  @override
  String get videoPlay => '播放';

  @override
  String get videoPause => '暫停';

  @override
  String get videoMute => '靜音';

  @override
  String get videoUnmute => '取消靜音';

  @override
  String get videoRetry => '重試';

  @override
  String get videoPlaybackFailed => '解碼失敗';

  @override
  String videoPlaybackFailedReason(String name) {
    return '檔案不存在或編碼不受支援：$name';
  }

  @override
  String get videoFrameOptional => '可選';

  @override
  String get videoDropOrPick => '拖入或點擊選擇';

  @override
  String videoReferenceDropMax(int count) {
    return '拖入參考圖（最多 $count 張）';
  }

  @override
  String get optErrorTitle => '請求失敗';

  @override
  String get optNotViewed => '尚未檢視';

  @override
  String get optTimelineCurrent => '目前';

  @override
  String get optKbPathInvalidDesc => '路徑已失效或無存取權限';

  @override
  String optKbEntryMissingShort(String file) {
    return '缺少 $file';
  }

  @override
  String get optKbNotConfiguredShort => '未設定';

  @override
  String get cropEmptyDesc => '請先在圖庫中選擇一張圖片';

  @override
  String get maskEmptyDesc => '遮罩要畫在一張圖上';

  @override
  String get maskLoadFailedDesc => '檔案可能已被移動或刪除';

  @override
  String layerCanvasTitle(String name) {
    return '圖層 · $name';
  }

  @override
  String layerCanvasSubtitle(int width, int height, int count) {
    return '底圖 $width×$height · $count 層';
  }

  @override
  String layerCanvasSubtitleShort(int width, int height, int count) {
    return '$width×$height · $count 層';
  }

  @override
  String get layerShowBounds => '顯示邊框';

  @override
  String get layerFit => '適應';

  @override
  String get layerExport => '匯出合成圖';

  @override
  String get layerListLabel => '圖層';

  @override
  String layerListCount(int count) {
    return '$count + 底圖';
  }

  @override
  String get layerBase => '底圖';

  @override
  String get layerShowAll => '全部顯示';

  @override
  String get layerShow => '顯示此層';

  @override
  String get layerHide => '隱藏此層';

  @override
  String layerPosition(int x, int y) {
    return '位置 $x, $y';
  }

  @override
  String layerSize(int width, int height) {
    return '尺寸 $width×$height';
  }

  @override
  String layerOrdinal(int index) {
    return '第 $index 層';
  }

  @override
  String layerUnnamed(int index) {
    return '圖層 $index';
  }

  @override
  String get layerOpenThis => '開啟此層';

  @override
  String get layerExported => '已匯出合成圖';

  @override
  String layerExportFailed(String error) {
    return '匯出合成圖失敗：$error';
  }

  @override
  String get layerSetUnavailable => '這組圖層的檔案已不在';

  @override
  String get menuOpenLayers => '開啟圖層';

  @override
  String menuLayerCount(int count) {
    return '$count 層';
  }

  @override
  String get imageSizeTitle => '圖像尺寸';

  @override
  String get imageSizeNotSet => '不設尺寸';

  @override
  String get imageSizeHintGpt => '交給模型決定';

  @override
  String imageSizeHintQwenShort(String tier) {
    return '跟隨輸入圖 · $tier';
  }

  @override
  String imageSizeHintQwen(String size, String tier) {
    return '文生圖出 $size；改圖跟隨輸入圖的比例，縮到 $tier 面積';
  }

  @override
  String imageSizeHintWan(String tier) {
    return '發 $tier';
  }

  @override
  String imageSizeKeywordHint(String ratio) {
    return '$ratio · 提交關鍵字';
  }

  @override
  String get imageSizeTierSection => '大小';

  @override
  String get imageSizeTierAreaTarget => '面積目標 · 不是關鍵字';

  @override
  String imageSizeSnapped(int step, String old, String value) {
    return '吸附到 $step 的倍數：$old → $value';
  }

  @override
  String imageSizeClampedDown(
    String old,
    String ratio,
    String mp,
    String max,
    int step,
    String value,
  ) {
    return '$old 在 $ratio 下是 $mp MP，超過上限 $max MP；沿 $step 網格降到 $value';
  }

  @override
  String imageSizeClampedUp(
    String old,
    String ratio,
    String mp,
    String min,
    int step,
    String value,
  ) {
    return '$old 在 $ratio 下是 $mp MP，低於下限 $min MP；沿 $step 網格升到 $value';
  }

  @override
  String imageSizeNoSolution(String limit) {
    return '長寬比超過 $limit，這個模型下無解';
  }

  @override
  String imageSizeRatioOverLimit(String ratio, String limit) {
    return '長寬比 $ratio 超過 $limit';
  }

  @override
  String get imageSizeOutOfRange => '這個尺寸超出模型可接受的範圍';

  @override
  String imageSizeFixTo(String value) {
    return '改成 $value';
  }

  @override
  String imageSizeNotWrittenBack(String value) {
    return '值未寫回；關閉浮層將保留上一個合法尺寸 $value';
  }

  @override
  String get imageSizeTypingHint => '輸入中 · 離焦或 Enter 後校驗';

  @override
  String get imageSizeSwap => '橫豎互換';

  @override
  String imageSizeFellBack(String value, String model, String sentinel) {
    return '$value 在 $model 上不合法，已回到「$sentinel」';
  }

  @override
  String imageSizeBillingTier(String tier) {
    return '計費 $tier 檔';
  }

  @override
  String imageSizeBillingCrossed(String tier, String area, String next) {
    return '超過 $tier 面積（$area），本次按 $next 檔計價 · 按規格計費';
  }

  @override
  String get imageSizeRulesAllPass => '全部符合';

  @override
  String get imageSizeRulesPending => '待校驗';

  @override
  String get imageSizeRuleFails => '不符';

  @override
  String imageSizeRuleMaxEdgeShort(int max) {
    return '長邊 ≤ $max';
  }

  @override
  String imageSizeRuleMinEdgeShort(int min) {
    return '短邊 ≥ $min';
  }

  @override
  String imageSizeAreaRef(int edge) {
    return '面積參考 $edge²';
  }

  @override
  String get imageSizeRecommendTable => '官方推薦表';

  @override
  String get imageSizeRecommendCorner => '比例 \\ 檔';

  @override
  String get imageSizeRecommendHint => '點任一格＝同時設好兩根軸。1:1 列提交的是檔位關鍵字，其餘格提交像素。';

  @override
  String get imageSizeLockRatio => '鎖定比例';

  @override
  String get imageSizeFooter => '即時生效 · Esc 撤回 · Enter 關閉';

  @override
  String get imageSizeFooterBlocked => 'Esc 撤回';

  @override
  String get imageSizeFooterTyping => 'Enter 結算';

  @override
  String get imageSizeDone => '完成';

  @override
  String get imageSizeRatioDerived => '派生 · 跟著寬高走';

  @override
  String get imageSizeRatioAccepted => '自訂 · 已接受';

  @override
  String get optModeKnowledgeWrite => '出詞';

  @override
  String get optModeUseFor => '用它來';

  @override
  String optModeBadge(String basis, String detail) {
    return '$basis · $detail';
  }

  @override
  String get optPresetBuiltinName => '通用優化';

  @override
  String get optModeLocked => '助手回覆中 · 模式已鎖定';

  @override
  String optModeSwitchTitle(String mode) {
    return '切換到「$mode」？';
  }

  @override
  String get optModeSwitchBody => '任務預設和知識庫的對話不能接在一起，切換會開始一個新對話。目前的對話已儲存，可以隨時從「歷史對話」回來。';

  @override
  String get optModeSwitchStart => '開始新對話';

  @override
  String get optPresetCustom => '自訂指令';

  @override
  String get optPresetBuiltinBadge => '內建';

  @override
  String get optPresetBuiltinDesc => '不帶專門指令：把粗略想法整理成可直接使用的圖像 / 影片提示詞。';

  @override
  String get optPresetBuiltinLocked => '內建指令無法編輯';

  @override
  String get optPresetSaveAs => '另存為預設…';

  @override
  String get optPresetEditInstructions => '檢視 / 編輯指令';

  @override
  String get optPresetViewInstructions => '檢視指令';

  @override
  String get optPresetManage => '在提示詞庫中管理預設';

  @override
  String get optPresetDiscardTitle => '捨棄未儲存的變更？';

  @override
  String optPresetDiscardBody(String name) {
    return '「$name」的指令改過還沒儲存，換預設會捨棄這些變更。';
  }

  @override
  String get optPresetDiscardAction => '捨棄變更';

  @override
  String get optEmptyPresetTitle => '這次要做什麼？';

  @override
  String get optEmptyPresetSub => '選一個任務預設，然後把想法傳給助手。它會視需要查看參考圖，你可以多輪追問。';

  @override
  String optEmptyPresetAll(int count) {
    return '全部 $count 個預設…';
  }

  @override
  String get optEmptyPresetCreate => '到提示詞庫新增預設';

  @override
  String get optEmptyKbTitle => '依你的知識庫寫提示詞';

  @override
  String get optEmptyKbSub => '助手先讀知識庫的檔案地圖，只翻這次用得上的規則文件。';

  @override
  String get optEmptyKbExample1 => '依知識庫的規則，幫我寫一條提示詞：';

  @override
  String get optEmptyKbExample2 => '對照知識庫，檢查這條提示詞哪裡不合規：';

  @override
  String get optEmptyKbExample3 => '看一下參考圖裡的人物，依知識庫的範本寫成一條完整提示詞。';

  @override
  String get optEmptyKbEditTitle => '維護你的知識庫';

  @override
  String get optEmptyKbEditSub => '告訴助手要補什麼、改什麼。每處變更都會先給你看 diff，確認後才寫入。';

  @override
  String get optEmptyKbEditExample1 => '新增一篇文件，記錄這類畫面的寫法：';

  @override
  String get optEmptyKbEditExample2 => '檢查知識庫裡有沒有互相矛盾的規則。';

  @override
  String get optEmptyKbEditExample3 => '把入口檔案裡的檔案地圖更新到和實際目錄一致。';

  @override
  String get optLeftDocs => '文件';

  @override
  String optLeftRefs(int count) {
    return '參考圖 · $count';
  }

  @override
  String get optKbUseMaintainNotice => '已切到「維護」· 助手現在可以提議知識庫變更';

  @override
  String get optKbUseWriteNotice => '已切到「出詞」· 助手不再提議知識庫變更';

  @override
  String get optPresetOutputPromptValue => '提示詞 · 以提示詞卡交付';

  @override
  String get optPresetOutputAnalysisValue => '分析文字 · 直接在對話裡回答';

  @override
  String get optEmptyAnalysisTitle => '這次要看什麼？';

  @override
  String get optEmptyAnalysisSub => '說清要看哪幾張參考圖、要擷取什麼。助手按這條預設規定的結構直接回答。';

  @override
  String get optEmptyAnalysisExample1 => '幫我辨識一下參考圖 1 的內容';

  @override
  String get optEmptyAnalysisExample2 => '結合參考圖 1 和 2，描述服裝的設計結構';

  @override
  String get optEmptyAnalysisExample3 => '除圖片外，我補充以下資訊：';

  @override
  String get optChatHintAnalysis => '說說要看哪張圖、要擷取什麼…';

  @override
  String optResultMeta(int count) {
    return '$count 字 · Markdown';
  }

  @override
  String get optImagesNotOfferedTitle => '這個模型看不到圖片';

  @override
  String optImagesNotOfferedBody(int count) {
    return '$count 張參考圖沒有交給它，回答只依據你寫的文字。在右側換一個能看圖的模型，或到模型設定裡確認它的圖片輸入能力。';
  }

  @override
  String get optImagesNotOfferedAction => '開啟模型設定';

  @override
  String get generationSettings => '生成設定';

  @override
  String get generationOutputFiles => '輸出檔案';

  @override
  String get generationExecution => '任務執行';

  @override
  String get saveGenerationText => '將提示詞儲存為 TXT';

  @override
  String get saveGenerationTextDesc => '在每個圖像或影片旁儲存同名 .txt，記錄輸入圖像檔名和提示詞。';

  @override
  String get generationSettingsDesc => '圖像與影片生成共用。變更對新任務生效，並行限制立即生效。';

  @override
  String get paramImageThinkingLevel => '圖像思考強度';

  @override
  String get imageThinkingMinimal => '最低';

  @override
  String get paramImageBackground => '背景';

  @override
  String get paramOutputCompression => '輸出壓縮（0–100）';

  @override
  String get imageBackgroundTransparent => '透明';

  @override
  String get imageBackgroundOpaque => '不透明';

  @override
  String get generationTransparentJpeg => '透明背景需要 PNG 或 WebP 格式。';

  @override
  String get paramPromptExtendMode => '提示詞增強方式';

  @override
  String get promptExtendDirect => '直接增強';

  @override
  String get promptExtendAgent => '智慧體（僅文生圖）';

  @override
  String get generationWanEditSize => '萬相影像編輯最高支援 2K。請選擇 1K、2K，或總像素不超過 2048 × 2048 的尺寸。';

  @override
  String get generationAgentTextOnly => '智慧體提示詞增強僅支援文生圖。編輯影像時請選擇直接增強。';

  @override
  String get imageSizeFollowReference => '跟隨參考圖';

  @override
  String get imageSizeFollowReferenceHint => '採用最後一張參考圖比例；無參考圖時為正方形';

  @override
  String get paramImageComplexity => '構圖複雜度';

  @override
  String get editVideo => '編輯影片';

  @override
  String get extendVideo => '延長影片';

  @override
  String get sourceVideo => '來源影片';

  @override
  String get dropSourceVideo => '拖入或選擇來源影片';

  @override
  String get dropVideosOnly => '請拖入 MP4 或 MOV 影片';

  @override
  String get videoAdditionalReferences => '附加參考素材';

  @override
  String get videoAdaptiveHint => '建議使用自適應比例，固定比例可能改變構圖。';

  @override
  String videoIntentPrefixHint(String prefix) {
    return '將自動附加：$prefix';
  }

  @override
  String get insertIntentPrefix => '插入前綴';

  @override
  String get videoIntentConflict => '提示詞指定了不同的方向，將優先使用提示詞中的明確指令。';

  @override
  String get videoBidirectionalHint => '請同時描述來源影片之前與之後的片段。';

  @override
  String videoSmartBudget(String input, String limit) {
    return '輸入 ${input}s · 智慧輸出 · 輸入與輸出合計上限 ${limit}s';
  }

  @override
  String videoFixedBudget(String input, String output, String limit) {
    return '輸入 ${input}s + 輸出 ${output}s · 合計上限 ${limit}s';
  }

  @override
  String videoExtensionEstimate(String seconds) {
    return '預計比來源影片增加約 ${seconds}s。';
  }

  @override
  String get videoShortExtension => '建議使用智慧時長，或選擇比來源影片更長的最終時長。';

  @override
  String get menuEditVideo => '編輯影片';

  @override
  String get menuExtendVideo => '延長影片';

  @override
  String get sendToVideoReferenceClips => '加入參考影片';

  @override
  String modelDoesNotSupportVideoEdit(String models) {
    return '已載入來源影片。請選擇支援該操作的模型，目前模型未變更。可用模型：$models';
  }

  @override
  String videoReferenceToken(int number) {
    return '影片$number';
  }

  @override
  String imageReferenceToken(int number) {
    return '圖$number';
  }

  @override
  String audioReferenceToken(int number) {
    return '音訊$number';
  }

  @override
  String get generationRequestOptions => '請求與傳輸';

  @override
  String get outputConfigs => '輸出配置';

  @override
  String outputConfigsEnabledCount(int enabled, int total) {
    return '$enabled/$total 已啟用';
  }

  @override
  String get addOutputConfig => '新增輸出';

  @override
  String get editOutputConfig => '編輯輸出';

  @override
  String get outputConfigDialogSubtitle => '選擇模型與生成參數；可新增多個輸出配置以便並發對比。';

  @override
  String get outputConfigAlias => '配置別名（選填）';

  @override
  String get outputConfigAliasHint => '例如：高畫質透明底 / 快速草稿';

  @override
  String get noOutputConfigs => '暫無輸出配置';

  @override
  String get noOutputConfigsHint => '新增一個或多個模型配置，提交時將並發生成對比。';

  @override
  String get outputConfigModelUnavailable => '此模型已無法使用，請重新選擇模型或刪除此配置。';

  @override
  String get duplicateOutputConfig => '複製';

  @override
  String get editOutputConfigTooltip => '編輯輸出配置';

  @override
  String toggleOutputConfigLabel(String name) {
    return '啟用或停用 $name';
  }

  @override
  String get addOutputConfigFirst => '請先新增輸出配置';

  @override
  String get enableOutputConfigFirst => '請至少啟用 1 項輸出';

  @override
  String processPromptOutputs(int count) {
    return '處理提示詞 · $count 項輸出';
  }

  @override
  String processImagesOutputs(int outputs, int images) {
    return '並發生成 · $outputs 項輸出（$images 張圖）';
  }

  @override
  String tasksSubmittedCount(int count) {
    return '已提交 $count 個任務至佇列';
  }

  @override
  String outputConfigValidationError(String model, String message) {
    return '$model: $message';
  }

  @override
  String gallerySortTooltip(String field, String direction) {
    return '排序方式：$field（$direction）';
  }

  @override
  String get wbImageProcessing => '去背／拆分';

  @override
  String get ipCutout => '去背';

  @override
  String get ipSegment => '分割';

  @override
  String get ipLayers => '拆圖層';

  @override
  String get ipSources => '原圖清單';

  @override
  String get ipPickSource => '選擇原圖';

  @override
  String get ipOriginal => '原圖';

  @override
  String get ipResult => '結果';

  @override
  String get ipBoth => '並排';

  @override
  String get ipConfig => '處理設定';

  @override
  String get ipJumpConfig => '處理設定 ↓';

  @override
  String get ipSubject => '保留對象';

  @override
  String get ipSubjectHint => '描述要保留的對象';

  @override
  String get ipTargetCount => '目標數量';

  @override
  String get ipLayerCount => '前景圖層數';

  @override
  String ipTargetNumber(int number) {
    return '目標 $number';
  }

  @override
  String ipLayerNumber(int number) {
    return '圖層 $number';
  }

  @override
  String get ipBackground => '補全背景';

  @override
  String get ipBottomToTop => '由下到上命名前景圖層。';

  @override
  String get ipMark => '標記對象';

  @override
  String get ipMarkHint => '點擊原圖標記對象，最多八個點。';

  @override
  String get ipNoModel => '無可用模型';

  @override
  String get ipChooseModel => '選擇可用模型';

  @override
  String get ipEmptySource => '先選擇一張原圖。';

  @override
  String get ipEmptyResult => '執行處理後可在此預覽及儲存結果。';

  @override
  String get ipMissingTargets => '請填寫每個要處理的對象。';

  @override
  String get ipLoadingSource => '正在開啟原圖…';

  @override
  String get ipRun => '開始處理';

  @override
  String ipRunProgress(int done, int total) {
    return '已處理 $done / $total';
  }

  @override
  String get ipCostHint => '每個輸出會發送一次模型請求。位置及尺度由模型盡量保留，採用前請檢查。';

  @override
  String get ipComposite => '合成預覽';

  @override
  String get ipSavePng => '儲存 PNG';

  @override
  String get ipSaved => '已儲存 PNG';

  @override
  String get ipRerun => '重跑此項';

  @override
  String get ipRerunAll => '整組重跑';

  @override
  String get ipReview => '比較版本';

  @override
  String get ipCurrent => '目前版本';

  @override
  String get ipCandidate => '候選版本';

  @override
  String get ipNoCandidate => '產生候選後可比較。';

  @override
  String get ipCorrection => '補充修正說明（選填）';

  @override
  String get ipGenerateCandidate => '產生候選';

  @override
  String get ipAdopt => '採用候選';

  @override
  String get ipReviewScope => '只有採用候選後，目前結果才會被取代。';

  @override
  String get ipBadSource => '無法開啟這張原圖。請選擇不超過 2400 萬像素的靜態圖。';

  @override
  String get ipBadOutput => '模型未傳回可用圖像。';

  @override
  String get ipBadAlpha => '傳回圖像的透明度不符合要求。';

  @override
  String get ipBadAlignment => '傳回畫布的比例與原圖不符。';

  @override
  String get ipFailed => '處理失敗。請檢查模型設定或重試。';

  @override
  String get ipRetryRemaining => '重試失敗項目並繼續';

  @override
  String get ipRestart => '重新開始';

  @override
  String get ipOpenCandidate => '查看候選';

  @override
  String get ipDiscardCandidate => '放棄候選';

  @override
  String get ipViewWorkspace => '查看工作區';

  @override
  String get ipRelink => '重新連結原圖';

  @override
  String get ipSavedSteps => '已儲存的步驟';

  @override
  String get ipInputChanged => '原圖無法使用或已變更，請重新連結同一張圖後繼續。';

  @override
  String get ipOutputMissing => '有已儲存的結果檔案遺失。';

  @override
  String get ipBaseChanged => '目前版本已變更，請依目前版本產生新候選。';

  @override
  String get ipRateLimited => '請求已達服務上限，請稍後重試。';

  @override
  String get ipRouteChanged => '請檢查原本的模型、路徑和憑證後繼續。';

  @override
  String get ipAlreadyRunning => '這張圖在目前模式已有任務排隊或執行。';

  @override
  String get ipResendCost => '重新傳送這一步可能產生額外費用。';

  @override
  String get ipConfirmResend => '重新傳送';

  @override
  String get ipCharacterParts => '角色拆層';

  @override
  String get ipPreset => '拆解預設';

  @override
  String get ipPresetDetailed => '精細部件（10–12層）';

  @override
  String get ipPresetLight => '輕量核心（4–6層）';

  @override
  String get ipImageSize => '輸出解析度';

  @override
  String get ipRemoveBgFirst => '先去背處理';

  @override
  String get ipTransparentDetected => '已偵測到透明背景，預設略過前處理去背。';

  @override
  String get ipIncludeTwinTails => '拆分雙馬尾 / 長側髮';

  @override
  String get ipIncludeExpressions => '產生閉眼與張嘴差分';

  @override
  String get ipPartsList => '部件清單';

  @override
  String get ipAddCustomPart => '新增自訂部件';

  @override
  String get ipCustomPartDefault => '配飾';

  @override
  String get ipPartOptionalTag => '選填';

  @override
  String get ipPartCleanSource => '去背原圖';

  @override
  String get ipPartBackHair => '後髮';

  @override
  String get ipPartTwinTailL => '左雙馬尾 / 側髮';

  @override
  String get ipPartTwinTailR => '右雙馬尾 / 側髮';

  @override
  String get ipPartBody => '身體 / 服裝';

  @override
  String get ipPartHeadBase => '臉部基底';

  @override
  String get ipPartEyeL => '左眼';

  @override
  String get ipPartEyeR => '右眼';

  @override
  String get ipPartEyeClosed => '閉眼差分';

  @override
  String get ipPartEyebrows => '眉毛';

  @override
  String get ipPartMouth => '閉嘴';

  @override
  String get ipPartMouthOpen => '張嘴差分';

  @override
  String get ipPartFrontHair => '前瀏海 / 鬢角';

  @override
  String get ipToggleLayerVisibility => '切換圖層可見性';

  @override
  String get ipQualityWarning => '品質提示';

  @override
  String get ipQualityPassed => '品質校驗已通過';

  @override
  String ipQualityInteriorHole(int percent) {
    return '偵測到內部封閉透明空洞（約佔圖層面積 $percent%）。';
  }

  @override
  String ipQualityAlignmentMismatch(int mae) {
    return '可見像素與原圖存在偏差（RGB 誤差 $mae）。';
  }

  @override
  String get ipQualityAlignmentOutside => '可見像素大部分落在原圖角色輪廓之外。';

  @override
  String get ipQualityPositionDrift => '部件位置偏離預期五官區域。';

  @override
  String ipQualityLowCoverage(int percent) {
    return '合成圖層僅覆蓋角色輪廓的 $percent%，可能存在缺漏。';
  }

  @override
  String get ipGuidedRetry => '引導重繪此層';

  @override
  String get ipVisionModel => '視覺分析模型（選填）';

  @override
  String get ipNoVisionModel => '無可用多模態對話模型';

  @override
  String get ipAnalyzeCharacter => '偵測特徵與錨點';

  @override
  String get ipAnalyzingCharacter => '正在辨識角色特徵…';

  @override
  String get ipLandmarksDetected => '已偵測五官錨點，已啟用位置偏移校驗。';

  @override
  String get ipAnalysisFallback => '錨點解析失敗，已回退至預設胸像座標。';

  @override
  String get ipExportKomaRigBundle => '匯出 KomaRig 資產包';

  @override
  String ipExportBundleSuccess(int count) {
    return '已匯出 $count 個部件圖層與 rig.model.json。';
  }

  @override
  String get ipOpenLayerCanvas => '圖層畫布';

  @override
  String get ipConcurrency => '並行數';

  @override
  String ipRequestCountConcurrentHint(int count, int concurrency) {
    return '本次將發送 $count 次模型請求（最多 $concurrency 個並行）。';
  }

  @override
  String ipRequestCountHint(int count) {
    return '本次將依序發送 $count 次模型請求。';
  }

  @override
  String get workflow => '流程';

  @override
  String get workflowUnsaved => '未儲存';

  @override
  String get workflowSave => '儲存';

  @override
  String get workflowSaved => '流程已儲存';

  @override
  String get workflowRun => '執行流程';

  @override
  String get workflowForceRerun => '強制全量重跑';

  @override
  String get workflowCancel => '取消';

  @override
  String get workflowContinue => '確認並繼續下游';

  @override
  String get workflowResume => '繼續';

  @override
  String get workflowRetryNode => '重試此節點';

  @override
  String get workflowRunNodeOnly => '僅重跑此節點';

  @override
  String get workflowRunDownstream => '從此節點向下執行';

  @override
  String get workflowDeleteNode => '刪除節點';

  @override
  String get workflowDeleteEdge => '斷開連線';

  @override
  String get workflowAutoLayout => '自動整理';

  @override
  String get workflowFitView => '適配畫布';

  @override
  String get workflowMinimap => '小地圖';

  @override
  String get workflowUndo => '復原';

  @override
  String get workflowRedo => '重做';

  @override
  String get workflowExportJson => '匯出 JSON';

  @override
  String get workflowImportJson => '匯入 JSON';

  @override
  String get workflowExportedNotice => '去敏流程 JSON 已複製到剪貼簿';

  @override
  String get workflowImportedNotice => '流程已匯入';

  @override
  String workflowImportFailed(String error) {
    return '匯入流程失敗：$error';
  }

  @override
  String get workflowTabNodes => '節點';

  @override
  String get workflowTabAssets => '素材';

  @override
  String get workflowTabTemplates => '範本';

  @override
  String get workflowSavedWorkflows => '已儲存流程';

  @override
  String get workflowNewFromTemplate => '從範本新增';

  @override
  String get workflowTemplateCosplay => 'Cosplay 雙圖合成';

  @override
  String get workflowTemplateCosplayDesc => '角色圖 + 服裝圖 -> LLM 提示詞審核 -> 雙模型並行生圖 -> 對比輸出。';

  @override
  String get workflowTemplateBenchmark => '多模型對比測試';

  @override
  String get workflowTemplateBenchmarkDesc => '一段指令 -> LLM 提示詞 -> 多模型並行出圖對比。';

  @override
  String get workflowTemplateBlank => '空白流程';

  @override
  String get workflowTemplateBlankDesc => '從空白 DAG 畫布開始編排。';

  @override
  String get workflowEmptyTitle => '畫布為空';

  @override
  String get workflowEmptyDesc => '從左側新增節點，或載入內建範本。';

  @override
  String get workflowNodeImageInput => '圖片輸入';

  @override
  String get workflowNodeTextInput => '任務提示詞';

  @override
  String get workflowNodeLlmPrompt => 'LLM 提示詞生成';

  @override
  String get workflowNodeImageGenerate => '圖片生成';

  @override
  String get workflowNodeOutputPreview => '結果輸出';

  @override
  String get workflowPortImage => '圖片';

  @override
  String get workflowPortImageList => '圖片組';

  @override
  String get workflowPortText => '文字';

  @override
  String get workflowPortVideo => '影片';

  @override
  String get workflowPortAudio => '音訊';

  @override
  String get workflowPortIncompatible => '連接埠類型不相符';

  @override
  String get workflowPortCycleError => '禁止循環連線';

  @override
  String get workflowPortConnected => '已連線';

  @override
  String get workflowBindUpstream => '新增上游輸入';

  @override
  String get workflowNoUpstreamCandidates => '無相容上游節點';

  @override
  String get workflowUpstreamBindings => '上游輸入綁定';

  @override
  String get workflowStatusIdle => '待機';

  @override
  String get workflowStatusQueued => '排隊中';

  @override
  String get workflowStatusRunning => '執行中';

  @override
  String get workflowStatusPausedForReview => '待審核';

  @override
  String get workflowStatusCached => '已快取 · 0ms';

  @override
  String get workflowStatusCompleted => '已完成';

  @override
  String get workflowStatusFailed => '失敗';

  @override
  String get workflowStatusCancelled => '已取消';

  @override
  String get workflowDirtyBadge => '待更新';

  @override
  String get workflowPickImage => '選擇圖片';

  @override
  String get workflowUseFromGallery => '畫廊素材';

  @override
  String get workflowRoleLabel => '角色標籤';

  @override
  String get workflowRoleCharacter => '角色本體';

  @override
  String get workflowRoleCostume => '服裝/場景';

  @override
  String get workflowInstruction => '指令內容';

  @override
  String get workflowLoadFromLibrary => '從提示詞庫載入';

  @override
  String get workflowLlmMode => '執行模式';

  @override
  String get workflowLlmModeDirect => '單次直出';

  @override
  String get workflowLlmModeAgent => '助手代理';

  @override
  String get workflowSystemPrompt => '系統提示詞';

  @override
  String get workflowUseKnowledgeBase => '啟用知識庫';

  @override
  String get workflowPauseForReview => '生成後暫停審核';

  @override
  String get workflowPauseBanner => '已暫停，確認提示詞後繼續執行下游生圖。';

  @override
  String get workflowLockOverride => '鎖定人工覆寫';

  @override
  String get workflowGeneratedPrompt => '生成後提示詞';

  @override
  String get workflowModel => '模型';

  @override
  String get workflowNoModelsHint => '尚未設定可用模型。';

  @override
  String get workflowGoToModels => '前往模型頁';

  @override
  String get workflowStreaming => '串流輸出';

  @override
  String get workflowAlias => '顯示別名';

  @override
  String get workflowAutoSaveGallery => '自動回流畫廊';

  @override
  String get workflowCompareSideBySide => '在工作台並排對比';

  @override
  String get workflowOpenFolder => '開啟資料夾';

  @override
  String get workflowPreviewResult => '預覽';

  @override
  String get workflowOverview => '流程概覽';

  @override
  String get workflowValidation => '驗證結果';

  @override
  String get workflowValidationOk => '流程驗證通過，可執行';

  @override
  String workflowValidationCount(int count) {
    return '$count 項提示';
  }

  @override
  String get workflowRunHistory => '執行歷史';

  @override
  String get workflowNoRunsYet => '暫無執行紀錄。';

  @override
  String workflowNodesCount(int count) {
    return '$count 個節點';
  }

  @override
  String workflowEdgesCount(int count) {
    return '$count 條連線';
  }

  @override
  String get workflowPipelineView => '流水線';

  @override
  String get workflowCanvasView => '畫布';

  @override
  String workflowWaveLabel(int step) {
    return '第 $step 步';
  }

  @override
  String get workflowNodeTitleLabel => '節點標題';

  @override
  String get workflowNameLabel => '流程名稱';

  @override
  String get workflowDeleteConfirmTitle => '刪除此流程？';

  @override
  String get workflowDeleteConfirmBody => '將同時刪除該流程的執行歷史。';

  @override
  String get workflowIssueEmpty => '目前流程沒有節點。';

  @override
  String get workflowIssueCycle => '偵測到循環相依。';

  @override
  String get workflowIssueDangling => '存在失效連線。';

  @override
  String get workflowIssueIncompatible => '連接埠類型不相容。';

  @override
  String get workflowIssueMissingPort => '缺少必填輸入連線。';

  @override
  String get workflowIssueMissingImage => '尚未選擇圖片。';

  @override
  String get workflowIssueMissingText => '尚未填寫任務提示詞。';

  @override
  String get workflowIssueMissingModel => '未設定模型。';

  @override
  String get workflowIssueMissingChannel => '找不到對應管道。';

  @override
  String get workflowIssueMissingRoute => '目前線路不可用。';

  @override
  String get workflowPausedForReview => '待審核';

  @override
  String get workflowOpenInCanvas => '在流程畫布中開啟';

  @override
  String workflowNodesProgress(int done, int total) {
    return '$done/$total 節點';
  }

  @override
  String get workflowDefaultCosplayInstruction => '將圖 1 的角色人物融入圖 2 的服裝與場景光影中，保持面部特徵一致、自然膚質與真實織物紋理。';

  @override
  String get workflowDefaultBenchmarkInstruction => '暖色調黃昏逆光下的電影感人像，淺景深與細膩底片顆粒。';

  @override
  String get workflowNodeImageMux => '圖片整理';

  @override
  String get workflowNodeImageProcess => '影像處理';

  @override
  String get workflowTemplateCosplayProcess => 'Cosplay 合成 + 去背精修';

  @override
  String get workflowTemplateCosplayProcessDesc => '圖片整理 -> LLM 審核 -> 生圖 -> 去背/放大 -> 對比輸出。';

  @override
  String get workflowMuxRoleNotes => '參考圖角色說明';

  @override
  String get workflowMuxRoleNoteHint => '例如：角色本體 / 服裝參考';

  @override
  String get workflowMuxEmptyHint => '請連入一張或多張圖片以整理順序與角色說明。';

  @override
  String workflowMuxImagesCount(int count) {
    return '$count 張圖片';
  }

  @override
  String get workflowProcessOperation => '處理操作';

  @override
  String get workflowProcessOpCutout => '去背';

  @override
  String get workflowProcessOpUpscale => '放大';

  @override
  String get workflowProcessOpSegment => '分割';

  @override
  String get workflowProcessOpLayers => '拆層';

  @override
  String get workflowProcessSize => '輸出尺寸';

  @override
  String get workflowProcessSubject => '主體說明（選填）';

  @override
  String get workflowProcessSubjectHint => '例如：畫面中的角色人物';

  @override
  String get workflowProcessSubjects => '主體清單（每行一個）';

  @override
  String get workflowProcessSubjectsHint => '分割需 2–8 個，NB3 拆層需 3–6 個';

  @override
  String get workflowProcessCorrection => '補充修整（選填）';

  @override
  String get workflowProcessCorrectionHint => '針對邊緣、髮絲或光影的額外說明';

  @override
  String get workflowOpenLayerCanvas => '在圖層畫布開啟';

  @override
  String get workflowNoProcessModelsHint => '目前管道沒有支援該操作的模型。';

  @override
  String get workflowIssueUnsupportedOperation => '所選模型在目前線路上不支援該操作。';

  @override
  String get workflowIssueInvalidProcessSubjects => '主體數量不符合要求（分割 2–8 個，NB3 拆層 3–6 個）。';

  @override
  String get workflowBatchTab => '批次處理';

  @override
  String get workflowBatchVariables => '變數節點';

  @override
  String get workflowBatchNoVariableNodes => '請先新增圖片輸入或任務提示詞節點。';

  @override
  String get workflowBatchAddRow => '新增一列';

  @override
  String get workflowBatchAddImages => '批次新增圖片';

  @override
  String get workflowBatchRowLabel => '列名稱';

  @override
  String get workflowBatchSkipPause => '批次處理時自動略過 LLM 審核暫停';

  @override
  String workflowBatchRunCount(int count) {
    return '執行批次處理 ($count)';
  }

  @override
  String get workflowBatchEmptyHint => '新增多組變數（如多套服裝圖或提示詞），一次排隊批次執行。';

  @override
  String workflowBatchProgress(int done, int total) {
    return '批次 $done/$total';
  }

  @override
  String get workflowBatchResults => '批次結果';

  @override
  String get workflowBatchRowFailed => '失敗';

  @override
  String get workflowBatchUseDefault => '使用節點預設值';

  @override
  String get workflowRunStatusPartialFailed => '部分失敗';

  @override
  String get workflowIssueDuplicateNodeId => '偵測到重複的節點 ID。';

  @override
  String get workflowZoomIn => '放大';

  @override
  String get workflowZoomOut => '縮小';

  @override
  String get workflowAssetsEmpty => '圖庫暫無圖片素材。';

  @override
  String get workflowSwitchWorkflow => '切換流程';

  @override
  String get workflowNew => '新增流程';

  @override
  String get workflowNewBlank => '新增空白流程';

  @override
  String get workflowRename => '重新命名';

  @override
  String get workflowRenameTitle => '重新命名流程';

  @override
  String get workflowRenameHint => '輸入流程名稱';

  @override
  String get workflowRenamed => '流程已重新命名';

  @override
  String get workflowDuplicate => '複製副本';

  @override
  String get workflowDuplicated => '已建立流程副本';

  @override
  String workflowCopyName(String name) {
    return '$name (副本)';
  }

  @override
  String get workflowSavedState => '已儲存';

  @override
  String get workflowDeleteCurrent => '刪除流程';

  @override
  String get workflowDeleted => '流程已刪除';

  @override
  String get workflowDeletedResetBlank => '已刪除最後一個流程，並自動建立了空白流程';

  @override
  String get workflowToggleLeftPanel => '切換左側面板';

  @override
  String get workflowToggleRightPanel => '切換右側檢查器';

  @override
  String workflowDeleteConfirmNamed(String name) {
    return '確定刪除「$name」及其執行歷史嗎？';
  }

  @override
  String get workflowPickFromGallery => '從畫廊選擇';

  @override
  String get workflowPickFromFiles => '從檔案匯入…';

  @override
  String get workflowGalleryPickerTitle => '從畫廊選擇圖片';

  @override
  String get workflowGalleryPickerMultiTitle => '從畫廊批次新增圖片';

  @override
  String get workflowGallerySearchHint => '依檔名或資料夾篩選…';

  @override
  String workflowGallerySelectedCount(int count) {
    return '已選 $count 張';
  }

  @override
  String get workflowGalleryUseSelected => '使用此圖片';

  @override
  String workflowGalleryAddSelected(int count) {
    return '新增 $count 張圖片';
  }

  @override
  String get workflowGalleryEmptyHint => '目前檢視暫無圖片，可切換來源、新增資料夾或從本機檔案匯入。';

  @override
  String get workflowClearImage => '清除圖片';

  @override
  String get workflowInspectorNodeSettings => '節點參數';

  @override
  String get workflowInspectorActions => '快捷操作';

  @override
  String get workflowInspectorReviewSection => '提示詞審核';

  @override
  String get workflowInspectorOutputSection => '輸出結果';

  @override
  String get workflowBatchRowsSection => '批次佇列';

  @override
  String get workflowNodeEnabled => '啟用此節點';

  @override
  String get workflowEnableNode => '啟用節點';

  @override
  String get workflowDisableNode => '關閉節點';

  @override
  String get workflowStatusDisabled => '已關閉';

  @override
  String get workflowStatusSkipped => '已略過';

  @override
  String get workflowDisabledDownstreamHint => '此節點已關閉，相依於它的下游節點將不會執行。';

  @override
  String get workflowUpstreamDisabledHint => '因上游節點已關閉，此節點將被略過。';

  @override
  String get workflowIssueAllNodesDisabled => '所有節點皆已關閉。';

  @override
  String get workflowNodePromptMerge => '提示詞合併';

  @override
  String get workflowPortPromptA => '提示詞 A';

  @override
  String get workflowPortPromptB => '提示詞 B';

  @override
  String get workflowPromptMergeSeparator => '分隔符號';

  @override
  String get workflowPromptMergeSepDoubleNewline => '空行（\\n\\n）';

  @override
  String get workflowPromptMergeSepNewline => '換行（\\n）';

  @override
  String get workflowPromptMergeSepComma => '逗號（, ）';

  @override
  String get workflowPromptMergeSepSpace => '空格';

  @override
  String get workflowPromptMergeSepCustom => '自訂';

  @override
  String get workflowPromptMergeCustomSepLabel => '自訂分隔符號';

  @override
  String get workflowPromptMergeCustomSepHint => '例如：\" | \" 或 \"; \"';

  @override
  String get workflowPromptMergeFallbackA => '預設提示詞 A';

  @override
  String get workflowPromptMergeFallbackB => '預設提示詞 B';

  @override
  String get workflowPromptMergeHint => '連入提示詞 A 和/或 B，合併為一段文字輸出。';

  @override
  String get workflowPromptMergePreview => '合併結果';

  @override
  String get workflowNodeGroupInput => '輸入';

  @override
  String get workflowNodeGroupPrompt => '提示詞';

  @override
  String get workflowNodeGroupImage => '影像';

  @override
  String get workflowNodeGroupOutput => '輸出';
}
