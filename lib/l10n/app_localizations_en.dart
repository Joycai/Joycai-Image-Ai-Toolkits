// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get fileBrowser => 'File Browser';

  @override
  String get rename => 'Rename';

  @override
  String get renameFile => 'Rename File';

  @override
  String get newFilename => 'New Filename';

  @override
  String get renameSuccess => 'Renamed successfully';

  @override
  String renameFailed(String error) {
    return 'Failed to rename: $error';
  }

  @override
  String get renameHintKeys => 'Enter to confirm · Esc to cancel';

  @override
  String get renameExtensionLocked => 'extension';

  @override
  String get renameExtensionUnlock => 'Unlock to edit the extension';

  @override
  String get renameExtensionRelock => 'Lock the extension';

  @override
  String renameConflict(String name) {
    return '$name already exists in this folder';
  }

  @override
  String renameTooLong(int max) {
    return 'Name is longer than $max characters';
  }

  @override
  String get fileAlreadyExists => 'A file with this name already exists';

  @override
  String get noFilesFound => 'No files found';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortName => 'Name';

  @override
  String get sortDate => 'Modify Date';

  @override
  String get sortType => 'File Type';

  @override
  String get sortAsc => 'ASC';

  @override
  String get sortDesc => 'DESC';

  @override
  String get catAll => 'All';

  @override
  String get catImages => 'Images';

  @override
  String get catVideos => 'Videos';

  @override
  String get catAudio => 'Audio';

  @override
  String get catText => 'Text';

  @override
  String get catOthers => 'Others';

  @override
  String get openWithSystemDefault => 'Open with System Default';

  @override
  String get aiBatchRename => 'AI Batch Rename';

  @override
  String get generateSuggestions => 'Generate Suggestions';

  @override
  String get searchFilesHint => 'Search files…';

  @override
  String get deselectAllDirectories => 'Deselect all directories';

  @override
  String get aiRenameInstructionsHint => 'e.g. Keep original extensions, convert to Pinyin...';

  @override
  String get noTemplateSelected => 'No template selected';

  @override
  String get selectTemplateFirst => 'Please select a rename template first.';

  @override
  String get addToSelection => 'Add to Selection';

  @override
  String get removeFromSelection => 'Remove from Selection';

  @override
  String imagesSelected(int count) {
    return '$count selected';
  }

  @override
  String get featureLimitedOnMobile => 'Feature Limited on Mobile';

  @override
  String get fileBrowserDesktopOnlyDesc =>
      'Due to OS sandboxing restrictions, the advanced file browser and mass renaming features are only available on Desktop versions.';

  @override
  String get fileBrowseriOSHint =>
      'Please use the system \'Files\' app to manage your generated images.';

  @override
  String get fileBrowserAndroidHint => 'Please use your device\'s file manager to organize files.';

  @override
  String get stagingArea => 'Staging';

  @override
  String get addToStaging => 'Add to Staging';

  @override
  String get removeFromStaging => 'Remove from Staging';

  @override
  String get stagedBadge => 'Staged';

  @override
  String get clearStaging => 'Clear';

  @override
  String get stagingEmptyTitle => 'Staging is empty';

  @override
  String get stagingEmptyDesc =>
      'Pick files and hit Add to Staging to note down what you want to move. It only marks them - nothing is moved. Switching folders, filtering, or restarting the app will not lose it.';

  @override
  String get stagingTarget => 'DESTINATION';

  @override
  String get stagingNoTarget => 'Not set';

  @override
  String get stagingTargetHint =>
      'Tick a folder in the left column to browse it and it becomes the destination; you can also right-click a folder and choose Move / Copy here, or drag files onto a folder.';

  @override
  String stagingRestored(int count) {
    return 'Restored $count from the last session';
  }

  @override
  String get stagingSameAsTarget => 'Already here - will be skipped';

  @override
  String get stagingMissing => 'Missing';

  @override
  String stagingClearMissing(int count) {
    return 'Remove missing ($count)';
  }

  @override
  String get moveHere => 'Move here';

  @override
  String get copyHere => 'Copy here';

  @override
  String moveCountHere(int count) {
    return 'Move $count here';
  }

  @override
  String copyCountHere(int count) {
    return 'Copy $count here';
  }

  @override
  String stagingItemsCount(int count) {
    return '$count items';
  }

  @override
  String stagingMissingCount(int count) {
    return '$count missing';
  }

  @override
  String stagingAtTargetCount(int count) {
    return '$count already there (skipped)';
  }

  @override
  String get onlyThisDirectory => 'Show only this folder';

  @override
  String get pasteNoDestination => 'Pick a destination folder first';

  @override
  String get pasteDestinationGone => 'The destination folder no longer exists';

  @override
  String get pasteNothingToDo => 'Nothing to transfer';

  @override
  String get conflictsTitle => 'Name conflicts';

  @override
  String get conflictSkip => 'Skip';

  @override
  String get conflictOverwrite => 'Overwrite';

  @override
  String get conflictRename => 'Keep both';

  @override
  String get conflictReasonExists => 'Already in the destination';

  @override
  String get conflictReasonDuplicate => 'Another staged file has this name';

  @override
  String get conflictReasonSameLocation => 'Already in this folder';

  @override
  String get conflictReasonMissing => 'Source file is gone';

  @override
  String pasteProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String get pasteCancelledTitle => 'Transfer cancelled';

  @override
  String pasteSucceededCount(int count) {
    return '$count transferred';
  }

  @override
  String pasteSkippedCount(int count) {
    return '$count skipped';
  }

  @override
  String pasteFailedCount(int count) {
    return '$count failed';
  }

  @override
  String renameSubtitleFiles(int files, int dirs) {
    return '$files files from $dirs folders';
  }

  @override
  String get renameSectionModel => 'MODEL';

  @override
  String get renameSectionTemplate => 'NAMING TEMPLATE';

  @override
  String get renameSectionInstructions => 'EXTRA INSTRUCTIONS';

  @override
  String renameBatchEstimate(int files, int size, int batches) {
    return '$files files · $size per batch · $batches batches';
  }

  @override
  String get renameStopGenerating => 'Stop generating';

  @override
  String get renameRegenerate => 'Regenerate';

  @override
  String get renameFilterAll => 'All';

  @override
  String get renameFilterConflicts => 'Conflicts';

  @override
  String get renameFilterSkipped => 'Skipped';

  @override
  String get renameNextConflict => 'Next conflict';

  @override
  String get renameEmptyTitle => 'No suggestions yet';

  @override
  String renameEmptyDesc(int files, int batches, int size) {
    return 'Pick a model and a naming template on the left, then Generate. The $files files go out in $batches batches of $size; you can start reviewing while the rest are still coming.';
  }

  @override
  String get renameGenerating => 'Generating suggestions';

  @override
  String renameBatchProgress(int batch, int total, int done, int files) {
    return 'Batch $batch / $total · $done / $files produced';
  }

  @override
  String get renameStop => 'Stop';

  @override
  String renameProducedHint(int count) {
    return '$count produced · reviewable now, applied once generation finishes';
  }

  @override
  String renameSuggestionsCount(int count) {
    return '$count suggestions';
  }

  @override
  String renameSkippedCount(int count) {
    return '$count skipped';
  }

  @override
  String renameConflictsPending(int count) {
    return '$count conflicts unresolved · they will not be applied';
  }

  @override
  String renameApplyCount(int count) {
    return 'Apply $count renames';
  }

  @override
  String renameApplyShort(int count) {
    return 'Apply $count';
  }

  @override
  String get renameDuplicateBadge => 'Name taken';

  @override
  String get renameSkippedBadge => 'Skipped';

  @override
  String get renameRenamedBadge => 'Renamed';

  @override
  String get renameActionSkip => 'Skip';

  @override
  String get renameActionEdit => 'Edit name';

  @override
  String get renameActionUndo => 'Undo skip';

  @override
  String get renameConflictAutoRename => 'Rename';

  @override
  String get renameOverwriteDuplicateHint =>
      'Another row in this list is taking this name — nothing on disk has it yet, so there is nothing to overwrite. Rename or skip one of the two.';

  @override
  String get renameNoModelsTitle => 'No chat model available';

  @override
  String get renameNoModelsDesc =>
      'Batch renaming needs a chat model to read the pictures and write the names. Configure at least one working channel under Models and Channels first.';

  @override
  String get renameGoToSettings => 'Go to settings';

  @override
  String renameBatchFailedDesc(int kept, int missing) {
    return 'The $kept suggestions produced so far are kept; the $missing files with no name can be retried on their own.';
  }

  @override
  String get renameRetryBatch => 'Retry these';

  @override
  String get renameEditConfig => 'Edit config';

  @override
  String get renameTemplateLabel => 'Template';

  @override
  String pasteMovingCount(int count) {
    return 'Moving $count items';
  }

  @override
  String pasteCopyingCount(int count) {
    return 'Copying $count items';
  }

  @override
  String pasteRoute(String from_, String to) {
    return '$from_ to $to';
  }

  @override
  String get pasteCrossVolumeTag => 'across drives';

  @override
  String pasteCurrentFile(String name) {
    return 'Copying $name';
  }

  @override
  String get pasteRollbackNote =>
      'A cross-drive move runs as copy then delete. Cancelling deletes the copy that was in flight and leaves the source where it is.';

  @override
  String get pasteRunInBackground => 'Run in background';

  @override
  String get pasteMoveDone => 'Move finished';

  @override
  String get pasteCopyDone => 'Copy finished';

  @override
  String pasteElapsed(int count, String time) {
    return '$count items · $time';
  }

  @override
  String get pasteStatSucceeded => 'Transferred';

  @override
  String get pasteStatSkipped => 'Skipped (already there)';

  @override
  String get pasteStatFailed => 'Failed';

  @override
  String get pasteRetry => 'Retry';

  @override
  String pasteKeptInStaging(int kept, int moved) {
    return 'The $kept failed or skipped items stay in Staging; the $moved that went through were taken out.';
  }

  @override
  String get pasteExportLog => 'Export log';

  @override
  String pasteLogSaved(String path) {
    return 'Log saved to $path';
  }

  @override
  String conflictsSubtitle(int count, int total, String folder) {
    return '$count of $total clash with names in $folder';
  }

  @override
  String get conflictsIntro =>
      'Choose what to do with each, or tick the box below to apply one answer to the rest.';

  @override
  String get conflictPending => 'Undecided';

  @override
  String get conflictOverwriteWarning => 'The file there will be replaced. This cannot be undone.';

  @override
  String conflictApplyRestCount(int count) {
    return 'Apply the same answer to the remaining $count';
  }

  @override
  String get conflictApplyAndContinue => 'Apply and continue';

  @override
  String get showInSystem => 'Show in system';

  @override
  String get newSubfolder => 'New subfolder';

  @override
  String get newFolderDefaultName => 'New folder';

  @override
  String get moveFolderTo => 'Move to…';

  @override
  String get rootCannotMove => 'Root folders cannot be moved';

  @override
  String get deleteFolderTitle => 'Delete folder?';

  @override
  String get trashFolderTitle => 'Move to trash?';

  @override
  String get deleteFolderEmptyDesc => 'This folder is empty. Deleting it cannot be undone.';

  @override
  String get trashFolderEmptyDesc =>
      'This folder is empty. It can be restored from the system trash.';

  @override
  String get deleteIrreversibleNote => 'This cannot be undone';

  @override
  String get trashRestorableNote => 'Can be restored from the system trash';

  @override
  String get inventorySubfolders => 'Subfolders';

  @override
  String get inventoryFiles => 'Files';

  @override
  String get inventorySize => 'Size';

  @override
  String get inventoryCounting => 'Counting…';

  @override
  String deleteFolderCount(int count) {
    return 'Delete $count items';
  }

  @override
  String trashFolderCount(int count) {
    return 'Move $count items to trash';
  }

  @override
  String get trashFileTitle => 'Move to trash?';

  @override
  String trashFilesTitle(int count) {
    return 'Move $count files to trash?';
  }

  @override
  String get deleteFileTitle => 'Delete permanently?';

  @override
  String deleteFilesTitle(int count) {
    return 'Permanently delete $count files?';
  }

  @override
  String deleteFromFolders(int count) {
    return 'From $count folders';
  }

  @override
  String deleteMoreFiles(int count) {
    return '$count more';
  }

  @override
  String deleteTotalSize(String size) {
    return '$size total';
  }

  @override
  String trashFileCount(int count) {
    return 'Move $count to trash';
  }

  @override
  String deleteFileCount(int count) {
    return 'Delete $count';
  }

  @override
  String deleteFiles(int count) {
    return 'Delete $count files';
  }

  @override
  String fileTrashed(String name) {
    return 'Moved $name to trash';
  }

  @override
  String filesTrashed(int count) {
    return 'Moved $count files to trash';
  }

  @override
  String fileDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String filesDeleted(int count) {
    return 'Deleted $count files';
  }

  @override
  String filesDeletePartial(int done, int failed, String error) {
    return 'Deleted $done, $failed failed: $error';
  }

  @override
  String get folderNameEmpty => 'Name cannot be empty';

  @override
  String folderNameIllegalChars(String chars) {
    return 'Name cannot contain $chars';
  }

  @override
  String get folderNameReserved => 'This name is reserved by the system';

  @override
  String get folderNameExists => 'A folder with this name already exists';

  @override
  String get folderPathRegistered => 'This path is already in the list';

  @override
  String get moveFolderIntoSelf => 'A folder cannot be moved into itself';

  @override
  String get moveFolderSameParent => 'The folder is already there';

  @override
  String get moveFolderTargetExists => 'The destination already has an entry with this name';

  @override
  String dragMoveFolderHint(String name) {
    return 'Move “$name”';
  }

  @override
  String dragCopyFolderHint(String name) {
    return 'Copy “$name”';
  }

  @override
  String folderMovingTitle(String name) {
    return 'Moving folder $name';
  }

  @override
  String folderCopyingTitle(String name) {
    return 'Copying folder $name';
  }

  @override
  String folderTransferItems(int count) {
    return '$count items';
  }

  @override
  String get folderMoveCrossVolumeNote =>
      'A different drive. The folder is copied first and the source is removed only after everything has arrived, so cancelling never loses anything.';

  @override
  String get folderMoveCancelledTitle => 'Move cancelled';

  @override
  String get folderCopyCancelledTitle => 'Copy cancelled';

  @override
  String folderTransferStoppedAt(int done, int total) {
    return 'stopped at $done / $total items';
  }

  @override
  String get folderMoveStatCopied => 'Copied to destination';

  @override
  String get folderMoveStatPending => 'Not started';

  @override
  String get folderMoveStatSourceKept => 'Kept in source';

  @override
  String get folderMoveCancelledDesc =>
      'The source folder is untouched. The files already copied stay in the destination; drop the folder again later and same-name files will be handled one by one.';

  @override
  String get showDestinationInSystem => 'Show destination in system';

  @override
  String get gotIt => 'Got it';

  @override
  String folderCreated(String name) {
    return 'Created $name';
  }

  @override
  String folderRenamed(String name) {
    return 'Renamed to $name';
  }

  @override
  String folderDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String folderTrashed(String name) {
    return 'Moved $name to trash';
  }

  @override
  String folderMoved(String name, String target) {
    return 'Moved $name to $target';
  }

  @override
  String folderCopied(String name, String target) {
    return 'Copied $name to $target';
  }

  @override
  String folderOpFailed(String error) {
    return 'Operation failed: $error';
  }

  @override
  String get browserViewGrid => 'Grid';

  @override
  String get browserViewList => 'List';

  @override
  String get browserSearchEscHint => 'Esc to clear';

  @override
  String get browserNoFilesHint => 'Try another filter, or clear the search';

  @override
  String browserFoldersCount(int count) {
    return '$count folders';
  }

  @override
  String browserScanningCount(int count) {
    return 'Scanning $count files…';
  }

  @override
  String get browserDragFootnote => 'Drag onto a folder to move · hold Ctrl to copy';

  @override
  String get stagingDropHint => 'Drop files on a folder in the left column to stage them';

  @override
  String renameBatchFailedTitle(int batch) {
    return 'Batch $batch failed';
  }

  @override
  String get conflictIncoming => 'Incoming';

  @override
  String get conflictAlreadyThere => 'Already there';

  @override
  String conflictUndecidedCount(int count) {
    return '$count undecided';
  }

  @override
  String get browserGroupByFolder => 'Group by folder';

  @override
  String get browserGroupByFolderHint =>
      'Applies with 2 or more folders checked; files sort within each folder';

  @override
  String get appTitle => 'Joycai Image AI Toolkits';

  @override
  String get save => 'Save';

  @override
  String get update => 'Update';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get minimizeWindow => 'Minimize';

  @override
  String get maximizeWindow => 'Maximize';

  @override
  String get restoreWindow => 'Restore';

  @override
  String get closeWindow => 'Close';

  @override
  String get expandEditor => 'Expand editor';

  @override
  String get collapseEditor => 'Collapse editor';

  @override
  String get editorSplitView => 'Split';

  @override
  String get editorSourceText => 'Source';

  @override
  String get editorOriginal => 'Source';

  @override
  String get editorCopyAll => 'Copy all';

  @override
  String get editorCopied => 'Copied';

  @override
  String get editorReadOnly => 'Read-only';

  @override
  String get editorDone => 'Done';

  @override
  String editorCount(int chars, int lines) {
    String _temp0 = intl.Intl.pluralLogic(
      chars,
      locale: localeName,
      other: '$chars chars',
      one: '1 char',
    );
    String _temp1 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines lines',
      one: '1 line',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get editorKeyHint => 'Esc to collapse · Tab to indent';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get finish => 'Finish';

  @override
  String get exit => 'Exit';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get clear => 'Clear';

  @override
  String get refresh => 'Refresh';

  @override
  String get preview => 'Preview';

  @override
  String get share => 'Share';

  @override
  String get status => 'Status';

  @override
  String get started => 'Started';

  @override
  String get finished => 'Finished';

  @override
  String get config => 'Config';

  @override
  String get logs => 'Logs';

  @override
  String get copy => 'Copy';

  @override
  String get copyFilename => 'Copy Filename';

  @override
  String get openInFolder => 'Open in Folder';

  @override
  String get openInPreview => 'Open in Preview';

  @override
  String copiedToClipboard(String text) {
    return 'Copied: $text';
  }

  @override
  String copiedFilenames(int count) {
    return 'Copied $count file names';
  }

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String shareFiles(int count) {
    return 'Share selected items ($count)';
  }

  @override
  String get comingSoon => 'Coming Soon';

  @override
  String get viewAll => 'View All';

  @override
  String get white => 'White';

  @override
  String get black => 'Black';

  @override
  String get red => 'Red';

  @override
  String get green => 'Green';

  @override
  String get refine => 'Refine';

  @override
  String get apply => 'Apply';

  @override
  String get metadata => 'Metadata';

  @override
  String get filterPrompts => 'Filter prompts...';

  @override
  String shareFailed(String error) {
    return 'Share failed: $error';
  }

  @override
  String get more => 'More';

  @override
  String get confirm => 'Confirm';

  @override
  String get moreSheetDesktopOnlyNote =>
      'File Browser and Image Downloader are available on desktop and tablet only.';

  @override
  String get consoleIdle => 'Idle';

  @override
  String consoleFailedCount(int count) {
    return '$count failed';
  }

  @override
  String get logSearchHint => 'Filter logs…';

  @override
  String get logLevelError => 'Error';

  @override
  String get logLevelRunning => 'Running';

  @override
  String get logLevelSuccess => 'Success';

  @override
  String get goToSettings => 'Go to Settings';

  @override
  String get actionImport => 'Import';

  @override
  String get actionExport => 'Export';

  @override
  String get actionOpen => 'Open';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionRun => 'Run';

  @override
  String get actionChange => 'Change';

  @override
  String get experimental => 'Experimental';

  @override
  String dropAtPosition(int position) {
    return 'Drop at $position';
  }

  @override
  String get dropAtEnd => 'Drop at end';

  @override
  String reorderPositionOf(int position, int count) {
    return 'Position $position of $count';
  }

  @override
  String get reorderOffFiltered =>
      'Reordering is off while the list is filtered. Use Move up / Move down in the row menu.';

  @override
  String get dragKeepToScroll => 'Keep dragging to scroll';

  @override
  String get dropRelease => 'Release to drop';

  @override
  String get dropFirstFrame => 'Drop first frame';

  @override
  String get dropLastFrame => 'Drop last frame';

  @override
  String get dropSetAsFirstFrame => 'Set as first frame';

  @override
  String get dropSetAsLastFrame => 'Set as last frame';

  @override
  String dropAddedToReferences(int count, int max) {
    return 'Added to reference images · $count / $max';
  }

  @override
  String get dropImagesOnly => 'Images only';

  @override
  String dropReferenceLimit(int count) {
    return 'Up to $count reference images';
  }

  @override
  String get galleryDropSystemHint => 'Or drag files in from your file manager';

  @override
  String dropMoveTo(String name) {
    return 'Move to $name';
  }

  @override
  String dropCopyTo(String name) {
    return 'Copy to $name';
  }

  @override
  String dropCopyItemsTo(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copy $count items to $name',
      one: 'Copy 1 item to $name',
    );
    return '$_temp0';
  }

  @override
  String dragMoveItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count items',
      one: 'Move 1 item',
    );
    return '$_temp0';
  }

  @override
  String dragCopyItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copy $count items',
      one: 'Copy 1 item',
    );
    return '$_temp0';
  }

  @override
  String get dropRejectIntoItself => 'Can\'t move a folder into itself';

  @override
  String get dropRejectSameFolder => 'Already in this folder';

  @override
  String get dropRejectRoot => 'The root folder can\'t hold files';

  @override
  String get dropRejectReadOnly => 'This folder is read-only';

  @override
  String dropAddedToReferencesUnlimited(int count) {
    return 'Added to reference images · $count';
  }

  @override
  String get dropReplacesFrame => 'Replaces the current frame';

  @override
  String get dropRejectNameTaken => 'A folder with this name is already here';

  @override
  String get browserDragFootnoteMac => 'Drag onto a folder to move · hold ⌥ to copy';

  @override
  String get folderOutlineLabel => 'Folder outline';

  @override
  String get folderOutlineShowOnly => 'Show only this folder';

  @override
  String get folderOutlineRemove => 'Remove from view';

  @override
  String get folderOutlineReveal => 'Reveal in folder tree';

  @override
  String get folderOutlineReauthorize => 'Re-authorize';

  @override
  String folderOutlineFilesCount(int count) {
    return '$count files';
  }

  @override
  String get resizePane => 'Resize pane';

  @override
  String get moveDividerLeft => 'Move divider left';

  @override
  String get moveDividerRight => 'Move divider right';

  @override
  String get moveDividerUp => 'Move divider up';

  @override
  String get moveDividerDown => 'Move divider down';

  @override
  String get downloader => 'Downloader';

  @override
  String get imageDownloader => 'Image Downloader';

  @override
  String get url => 'URL';

  @override
  String get prefix => 'Prefix';

  @override
  String get websiteUrl => 'Website URL';

  @override
  String get websiteUrlHint => 'https://example.com';

  @override
  String get whatToFind => 'What to find?';

  @override
  String get whatToFindHint => 'e.g. all product gallery images';

  @override
  String get analysisModel => 'Analysis Model';

  @override
  String get advancedOptions => 'Advanced Options';

  @override
  String get analyzing => 'Analyzing...';

  @override
  String get urlRequired => 'Please enter a valid Website URL.';

  @override
  String get requirementRequired => 'Please enter what images you want to find (Requirements).';

  @override
  String get manualHtmlRequired => 'Please paste the HTML content in Manual Mode.';

  @override
  String get findImages => 'Find Images';

  @override
  String get noImagesDiscovered => 'No images discovered yet.';

  @override
  String get addToQueue => 'Add to Queue';

  @override
  String addedToQueue(int count) {
    return 'Added $count images to download queue.';
  }

  @override
  String get setOutputDirFirst => 'Please set output directory in settings first.';

  @override
  String get cookiesHint => 'Cookies (Raw or Netscape format)';

  @override
  String get selectImagesToDownload => 'Select images to download';

  @override
  String get importCookieFile => 'Import Cookie File';

  @override
  String get cookieFileInvalid =>
      'Unsupported cookie file format. Please use Netscape format or raw text.';

  @override
  String cookieImportSuccess(int count) {
    return 'Successfully imported $count cookies.';
  }

  @override
  String get saveOriginHtml => 'Save Origin HTML';

  @override
  String htmlSavedTo(String path) {
    return 'HTML saved to: $path';
  }

  @override
  String get manualHtmlMode => 'Manual HTML Mode';

  @override
  String get cookieHistory => 'Cookie History';

  @override
  String get noCookieHistory => 'No cookie history saved';

  @override
  String get pasteFromClipboard => 'Paste from Clipboard';

  @override
  String get openRawImage => 'Open Raw Image';

  @override
  String downloaderFoundSelected(int found, int selected) {
    return '$found found · $selected selected';
  }

  @override
  String get guideStep1Title => '1 · Enter a URL';

  @override
  String get guideStep1Desc => 'Paste a gallery or article page';

  @override
  String get guideStep2Title => '2 · Describe what to find';

  @override
  String get guideStep2Desc => 'Tell the AI which images you need';

  @override
  String get guideStep3Title => '3 · Pick & download';

  @override
  String get guideStep3Desc => 'Select results and queue the downloads';

  @override
  String get copyLogs => 'Copy logs';

  @override
  String downloaderFoundCount(int count) {
    return '$count found';
  }

  @override
  String get downloaderAdvancedSubtitle => 'Only applies to downloads from this screen';

  @override
  String get copyImageUrl => 'Copy Image URL';

  @override
  String get manualHtmlEmptyTitle => 'No HTML pasted yet';

  @override
  String get manualHtmlEmptyDesc =>
      'View the page source in your browser, select all and copy, then click Paste above.';

  @override
  String get cookieHistoryUse => 'Use';

  @override
  String get cookieRetention => 'Remember cookies';

  @override
  String get cookieRetentionOff => 'Off';

  @override
  String get cookieRetentionWeek => '7 days';

  @override
  String get cookieRetentionMonth => '30 days';

  @override
  String get cookieRetentionForever => 'Until cleared';

  @override
  String get cookieRetentionNote =>
      'Kept unencrypted on this device and never written to backups. Off forgets them now.';

  @override
  String get cookieHistoryForget => 'Remove';

  @override
  String get cookieHistoryClearAll => 'Clear all';

  @override
  String cookieHistoryPairs(int count) {
    return '$count pairs';
  }

  @override
  String get cookieHistoryEmptyDesc =>
      'Cookies you paste are remembered here for the same site next time.';

  @override
  String get generationAudio => 'Audio';

  @override
  String get generationInvalidParameter =>
      'This setting is no longer valid. Choose a supported value.';

  @override
  String get generationUnsupportedLastFrame =>
      'This request does not support a last frame. Remove it to continue.';

  @override
  String get generationMissingFirstFrame => 'Add a first frame before using a last frame.';

  @override
  String get generationConflictingMedia =>
      'Use frames or reference media for this request. Remove the conflicting inputs.';

  @override
  String get generationSingleSource => 'This mode needs exactly one source image.';

  @override
  String get generationUpscaleSource => 'Upscale needs at least one source image.';

  @override
  String get generationUpscaleRatioLocked =>
      'Upscale keeps the source\'s aspect ratio; choose the target resolution.';

  @override
  String get generationMediaLimit => 'Too many input or output media items for this request.';

  @override
  String get generationDuplicateFrame => 'Use one image for each frame slot.';

  @override
  String get generationFixedPng => 'PNG is required for transparent output.';

  @override
  String get generationStoredReset =>
      'The saved value is unavailable here; the displayed default will be used.';

  @override
  String get generationUnreadableMedia => 'An input file cannot be read. Select it again.';

  @override
  String get generationProfile => 'Generation profile';

  @override
  String get generationProfileAuto => 'Automatic profile';

  @override
  String get generationOptionDefault => 'Default';

  @override
  String get generationIncompatibleProfile =>
      'The generation profile does not match this route. Choose Automatic or a compatible profile in model settings.';

  @override
  String get generationMissingEditor => 'No editor is available for this setting.';

  @override
  String get generationLayersRatioInactive => 'Aspect ratio is unused in layer decomposition.';

  @override
  String get generationTransparentSource =>
      'Select one source image with an alpha channel for transparent editing.';

  @override
  String get generationReferenceMedia => 'Reference video / audio';

  @override
  String get generationAddReferenceVideo => 'Add video';

  @override
  String get generationAddReferenceAudio => 'Add audio';

  @override
  String get generationUnsupportedReferenceMedia =>
      'This model does not support video/audio references. Remove them to continue.';

  @override
  String get generationVideoPromptLength => 'Enter a nonempty prompt of at most 7000 characters.';

  @override
  String get generationFrameRatio => 'The frame image determines the output aspect ratio.';

  @override
  String get paramPromptExpansionMode => 'Prompt expansion';

  @override
  String get promptExpansionDisabled => 'Disabled';

  @override
  String get promptExpansionBalanced => 'Balanced';

  @override
  String get promptExpansionQuality => 'Quality priority';

  @override
  String get generationPromptRequired => 'Enter a prompt or add supported reference media.';

  @override
  String generationPromptTooLong(int count) {
    return 'The prompt must contain at most $count characters.';
  }

  @override
  String get generationSeed => 'Seed';

  @override
  String get generationRandomSeed => 'Random (leave empty)';

  @override
  String get generationSmartDuration => 'Smart duration';

  @override
  String generationReferenceMediaLimits(
    int images,
    int videos,
    int audios,
    int total,
    int min,
    int seconds,
  ) {
    return 'Up to $images images, $videos videos and $audios audio files; $total files total. Each clip: $min–$seconds s; videos and audio each total at most $seconds s.';
  }

  @override
  String get generationReferenceUploadHint =>
      'Audio/video references use temporary cloud uploads (48 h). Video: MP4/MOV, ≤100 MB, 240–4096 px, ≥16 fps. Audio: WAV/MP3, ≤15 MB. Input video + output: ≤30 s.';

  @override
  String get paramVideoTask => 'Video task';

  @override
  String get paramExtendDirection => 'Direction';

  @override
  String get videoTaskGenerate => 'Generate';

  @override
  String get videoTaskEdit => 'Edit';

  @override
  String get videoTaskExtend => 'Extend';

  @override
  String get extendDirectionBackward => 'After';

  @override
  String get extendDirectionForward => 'Before';

  @override
  String get extendDirectionBidirectional => 'Both';

  @override
  String get generationSourceVideoRequired => 'Select exactly one source video.';

  @override
  String get generationUnsupportedVideoEdit => 'This route does not support video editing.';

  @override
  String get generationUnsupportedVideoExtend => 'This route does not support video extension.';

  @override
  String get generationVideoDurationBudgetExceeded =>
      'Input video plus fixed output exceeds the duration budget. Reduce the output duration or select Smart.';

  @override
  String get generationUploadRegionUnsupported =>
      'This region does not support temporary uploads. Use a Beijing or Singapore route.';

  @override
  String get generationSourceVideoProbing => 'Reading video metadata…';

  @override
  String get generationSourceVideoTooLarge => 'Video exceeds the 100 MB input limit.';

  @override
  String get generationSourceVideoDuration =>
      'Each video must be 1–15 seconds; all input videos together must be at most 15 seconds.';

  @override
  String get generationSourceVideoFormat =>
      'Use MP4/MOV, 240–4096 px edges, an aspect ratio within 8:1 and at least 16 fps.';

  @override
  String get usageTokenBreakdown => 'Token breakdown';

  @override
  String get usageTotalTokens => 'Total tokens';

  @override
  String get usage => 'Usage';

  @override
  String get tokenUsageMetrics => 'Token Usage Metrics';

  @override
  String get clearAllUsage => 'Clear All Usage Data?';

  @override
  String get clearUsageWarning =>
      'This will permanently delete all token usage records from the database.';

  @override
  String get rangeLabel => 'Range: ';

  @override
  String get today => 'Today';

  @override
  String get lastWeek => 'Last Week';

  @override
  String get lastMonth => 'Last Month';

  @override
  String get thisYear => 'This Year';

  @override
  String get inputTokens => 'Input Tokens';

  @override
  String get cachedInputTokens => 'Cached Input';

  @override
  String get specBilled => 'By spec';

  @override
  String get outputTokens => 'Output Tokens';

  @override
  String get cacheHitRate => 'Cache Hit Rate';

  @override
  String get cacheHitRateHint => 'Share of input tokens served from the prompt cache';

  @override
  String get estimatedCost => 'Estimated Cost';

  @override
  String clearDataForModel(String modelId) {
    return 'Clear Data for $modelId?';
  }

  @override
  String clearModelDataWarning(String modelId) {
    return 'This will delete all usage records associated with the model \"$modelId\".';
  }

  @override
  String get clearModelData => 'Clear Model Data';

  @override
  String get usageByGroup => 'Usage by Group';

  @override
  String get usageColumnDetail => 'Detail';

  @override
  String get usageColumnTime => 'Time';

  @override
  String get usageColumnCost => 'Cost';

  @override
  String get yesterday => 'Yesterday';

  @override
  String usageRecordCount(int count) {
    return '$count records';
  }

  @override
  String usageItemCount(int count) {
    return '$count items';
  }

  @override
  String get noUsageInRange => 'No usage data in the selected range.';

  @override
  String get loadMore => 'Load More';

  @override
  String get invalidPriceValue => 'Enter a valid non-negative number';

  @override
  String get usageLoadingRecords => 'Totalling usage records…';

  @override
  String get noUsageInRangeHint => 'Try another range, or run a task first.';

  @override
  String usageLoadMoreStatus(int pageSize, int shown, int total) {
    return '$pageSize per page · $shown / $total shown';
  }

  @override
  String usageUnitsImage(String n) {
    return '$n images';
  }

  @override
  String usageUnitsSecond(String n) {
    return '$n s';
  }

  @override
  String usageUnitsClip(String n) {
    return '$n clips';
  }

  @override
  String usageRequests(int n) {
    return '$n req';
  }

  @override
  String get usageSpecColumn => 'Spec';

  @override
  String usageSpecInputImages(int n) {
    return 'input ×$n';
  }

  @override
  String usageInputSentCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String usageInputFreeCount(int n) {
    return '$n free';
  }

  @override
  String get usageOutputAmount => 'Output cost';

  @override
  String get usageInputAmount => 'Input cost';

  @override
  String usageUnmatched(int n) {
    return '$n requests matched no rate and were billed at 0';
  }

  @override
  String get usageGoFixRates => 'Add rates';

  @override
  String get usageUnitPrice => 'Unit price';

  @override
  String get usageReportedCost => 'Reported cost';

  @override
  String get usageTableEstimate => 'Table estimate';

  @override
  String get usageIncomplete => 'Incomplete cost';

  @override
  String get usagePending => 'Awaiting billing evidence';

  @override
  String get usageAccountingNote =>
      'Estimated totals include known items only; incomplete or pending rows are not confirmed charges.';

  @override
  String get models => 'Models';

  @override
  String get feeManagement => 'Fee Management';

  @override
  String get modelsTab => 'Models';

  @override
  String get channelsTab => 'Channels';

  @override
  String get addChannel => 'Add Channel';

  @override
  String get editChannel => 'Edit Channel';

  @override
  String get basicInfo => 'Basic Info';

  @override
  String get configuration => 'Configuration';

  @override
  String get tagAndAppearance => 'Tag & Appearance';

  @override
  String get billing => 'Billing';

  @override
  String get channelType => 'Channel Type';

  @override
  String get probeChannel => 'Test connection';

  @override
  String get probeOk => 'Connected and authenticated';

  @override
  String get probeModels => 'models found';

  @override
  String get probeConnectedNoModels =>
      'Connected — this endpoint has no model list, which is normal for some relays.';

  @override
  String get probeAuthFailed => 'The endpoint answered, but rejected the API key.';

  @override
  String get probeNotAnApi =>
      'The URL answered with something that is not this API (an HTML page?) — check the base URL.';

  @override
  String get probeUnreachable => 'No answer from the endpoint';

  @override
  String get probeNotSupported => 'Connection test is not available for this channel type.';

  @override
  String get enableDiscovery => 'Enable Model Discovery';

  @override
  String get filterModels => 'Filter models...';

  @override
  String get tagColor => 'Tag Color';

  @override
  String deleteChannelConfirm(String name) {
    return 'Are you sure you want to delete channel \"$name\"? Its models will be deleted too.';
  }

  @override
  String get modelManager => 'Model Manager';

  @override
  String get name => 'Name';

  @override
  String get addModel => 'Add Model';

  @override
  String get editModel => 'Edit Model';

  @override
  String get noModelsConfigured => 'No models configured';

  @override
  String countModels(int count) {
    return '$count Models';
  }

  @override
  String get deleteModel => 'Delete Model';

  @override
  String get deleteModelConfirmTitle => 'Delete Model?';

  @override
  String deleteModelConfirmMessage(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get modelIdLabel => 'Model ID';

  @override
  String get displayName => 'Display Name';

  @override
  String get type => 'Type';

  @override
  String get tag => 'Tag';

  @override
  String get billingMode => 'Billing Mode';

  @override
  String get perToken => 'Per token';

  @override
  String get perRequest => 'Per request';

  @override
  String get requestCount => 'Request Count';

  @override
  String get requests => 'Requests';

  @override
  String get feeGroups => 'Fee Groups';

  @override
  String get feeGroup => 'Fee Group';

  @override
  String get channels => 'Channels';

  @override
  String get channel => 'Channel';

  @override
  String get noFeeGroup => 'No Fee Group';

  @override
  String get inputPrice => 'Input Price (\$/M Tokens)';

  @override
  String get cacheInputPrice => 'Cached Input Price (\$/M Tokens)';

  @override
  String get cacheInputPriceHint => 'Leave empty to bill cache hits at the input price';

  @override
  String get requestPriceHint => 'Billed per successful request, independent of token usage.';

  @override
  String get cachePriceFollowsInput => 'Cache hits are billed at the input price';

  @override
  String get outputPrice => 'Output Price (\$/M Tokens)';

  @override
  String get requestPrice => 'Request Price (\$/Req)';

  @override
  String get priceLabelInput => 'Input';

  @override
  String get priceLabelCache => 'Cache';

  @override
  String get priceLabelOutput => 'Output';

  @override
  String get priceLabelRequest => 'Request';

  @override
  String get addFeeGroup => 'Add Fee Group';

  @override
  String get editFeeGroup => 'Edit Fee Group';

  @override
  String deleteFeeGroupConfirm(String name) {
    return 'Delete Fee Group \"$name\"?';
  }

  @override
  String get groupName => 'Group Name';

  @override
  String get fetchModels => 'Fetch Models';

  @override
  String get discoveringModels => 'Discovering Models...';

  @override
  String get selectModelsToAdd => 'Select models to add';

  @override
  String get searchModels => 'Search model name or ID...';

  @override
  String modelsDiscovered(int count) {
    return '$count models discovered';
  }

  @override
  String addSelected(int count) {
    return 'Add Selected ($count)';
  }

  @override
  String get alreadyAdded => 'Already Added';

  @override
  String get noNewModelsFound => 'No new models found.';

  @override
  String fetchFailed(String error) {
    return 'Failed to fetch models: $error';
  }

  @override
  String get stepProvider => 'Choose Provider';

  @override
  String get protocolOpenAIDesc => 'Standard OpenAI REST API compatibility';

  @override
  String get protocolGoogleDesc => 'Official Google Gemini REST API';

  @override
  String get protocolMidjourney => 'Midjourney Proxy';

  @override
  String get protocolMidjourneyDesc => 'midjourney-proxy / NewAPI /mj/* surface';

  @override
  String get protocolAnthropicDesc => 'Native /v1/messages surface (Claude)';

  @override
  String get midjourneyEndpointHint =>
      'Host root (e.g. https://your-newapi.com). /mj/* paths are added automatically.';

  @override
  String get providerDashScopeDesc =>
      'dashscope.aliyuncs.com/compatible-mode · OpenAI-shaped requests · Qwen chat + native qwen-image / wan images + wan video';

  @override
  String get providerDashScopeCompat => 'Alibaba DashScope (OpenAI compatible)';

  @override
  String get providerVolcengineArk => 'Volcengine Ark';

  @override
  String get providerGoogleCloud => 'Google Cloud (Vertex AI)';

  @override
  String get providerDashScopeNative => 'Alibaba DashScope (native)';

  @override
  String get providerDashScopeNativeDesc =>
      'dashscope.aliyuncs.com/api/v1 · Alibaba\'s own request format · the only route for qwen-audio';

  @override
  String get providerCustom => 'Custom Provider';

  @override
  String get providerCustomDesc => 'Self-hosted or 3rd party provider';

  @override
  String get stepConnection => 'Endpoint & key';

  @override
  String get moreColors => 'More colors';

  @override
  String get protocolXai => 'xAI (Grok) API';

  @override
  String get providerXaiOfficialDesc => 'api.x.ai · Grok chat + native Imagine video';

  @override
  String get providerNewApiOpenAI => 'New API (OpenAI format)';

  @override
  String get providerNewApiOpenAIResponses => 'New API (OpenAI Responses format)';

  @override
  String get providerNewApiGemini => 'New API (Gemini format)';

  @override
  String get providerNewApiDesc => 'New API relay · bearer-token auth';

  @override
  String get providerNewApiAnthropic => 'New API (Anthropic format)';

  @override
  String get providerMiniMaxAnthropic => 'MiniMax (Anthropic format)';

  @override
  String get providerMiniMaxDesc => 'OpenAI-compatible /v1 endpoint';

  @override
  String get providerVolcengineArkDesc => 'Seedream image generation · Doubao chat';

  @override
  String get providerGoogleCloudDesc => 'aiplatform.googleapis.com · Express / Project';

  @override
  String get newApiBaseUrl => 'New API Base URL';

  @override
  String get newApiBaseHint => 'Enter your New API host; the version path is added automatically';

  @override
  String get openaiV1Hint => 'Hint: OpenAI compatible endpoints usually end with \'/v1\'';

  @override
  String get googleV1BetaHint => 'Hint: Google GenAI endpoints usually end with \'/v1beta\'';

  @override
  String get anthropicV1Hint => 'Hint: Anthropic endpoints usually end with \'/v1\'';

  @override
  String get dashscopeApiV1Hint => 'Hint: DashScope native endpoints end with \'/api/v1\'';

  @override
  String get apiKeyStorageNotice =>
      'Stored unencrypted in this app\'s database on this device, protected only by your account\'s file permissions. Never written to backups; sent only to this provider.';

  @override
  String get serviceAccountImport => 'Import service account JSON';

  @override
  String serviceAccountLoaded(String email, String project) {
    return 'Service account $email · project $project. Access tokens are issued automatically.';
  }

  @override
  String get serviceAccountInvalid => 'This file is not a Google Cloud service account key.';

  @override
  String get vertexAuthTitle => 'Authentication';

  @override
  String get vertexAuthExpress => 'Express · API key';

  @override
  String get vertexAuthExpressDesc => 'One key, no project needed. Good for a quick trial.';

  @override
  String get vertexAuthSa => 'Service account · OAuth';

  @override
  String get vertexAuthSaDesc =>
      'Import a service account JSON; short-lived tokens are issued automatically.';

  @override
  String get vertexFactNoProject => 'No project ID';

  @override
  String get vertexFactRegionByKey => 'Region set by the key';

  @override
  String get vertexFactNoInteractions => 'No Interactions';

  @override
  String get vertexFactProjectEndpoint => 'Project endpoint';

  @override
  String get vertexFactGlobalRegional => 'global / regional';

  @override
  String get vertexFactInteractions => 'Interactions supported';

  @override
  String get vertexExpressSection => 'Express credential';

  @override
  String get vertexKeyFormatExpress => 'Express key (AQ.)';

  @override
  String get vertexKeyFormatGcp => 'GCP API key (AIza…)';

  @override
  String get vertexKeyFormatJson => 'This is JSON — switch to Service account';

  @override
  String get vertexKeyFormatOther => 'Unusual format';

  @override
  String vertexKeyChars(int n) {
    return '$n characters';
  }

  @override
  String get vertexKeyHeader => 'Header x-goog-api-key';

  @override
  String get vertexExpressRegionWarning =>
      'Express routes requests to the key\'s default region (e.g. asia-southeast1). Models served only on global, such as gemini-nano-banana-3, return 404 — use a service account for those.';

  @override
  String get vertexSaSection => 'Service account credential';

  @override
  String get vertexRegionLabel => 'Region';

  @override
  String get vertexRegionGlobalDefault => 'global (default)';

  @override
  String get vertexRegionHint =>
      'The project is read from the JSON and written into every address; the region changes the host and path. The newest models (e.g. gemini-nano-banana-3) are served only on global; Interactions accepts global, us and eu.';

  @override
  String get vertexRegionNoProject =>
      'This key has no project_id, so addresses cannot be filled in automatically — edit the paths by hand.';

  @override
  String get vertexSaDropTitle => 'Choose the service account JSON file';

  @override
  String get vertexSaDropNote =>
      'Parsed on this device. The private key is used only for signing; it is never shown or uploaded.';

  @override
  String get vertexSaPick => 'Choose JSON file…';

  @override
  String get vertexSaPaste => 'Paste JSON';

  @override
  String get vertexSaParse => 'Parse';

  @override
  String get vertexSaImported => 'Imported credential';

  @override
  String get vertexSaReimport => 'Re-import';

  @override
  String get vertexSaRemove => 'Remove';

  @override
  String get vertexSaShow => 'Show';

  @override
  String get vertexSaHide => 'Hide';

  @override
  String get vertexSaType => 'Type';

  @override
  String get vertexSaProject => 'Project ID';

  @override
  String get vertexSaEmail => 'Service account e-mail';

  @override
  String get vertexSaKeyId => 'Private key ID';

  @override
  String get vertexSaPrivateKey => 'Private key';

  @override
  String get vertexSaTokenUri => 'Token URI';

  @override
  String get vertexSaUniverse => 'Universe';

  @override
  String get vertexSaScope => 'Scope';

  @override
  String vertexSaPrivateKeySummary(int n) {
    return 'RSA · about $n bytes';
  }

  @override
  String get vertexSaCheckFields => 'Required fields present';

  @override
  String get vertexSaCheckPem => 'Private key PEM structure valid';

  @override
  String get vertexSaCheckPemBad => 'Private key PEM structure invalid';

  @override
  String get vertexSaCheckEmail => 'E-mail is an IAM service account';

  @override
  String get vertexSaCheckEmailWarn => 'E-mail is not *.iam.gserviceaccount.com';

  @override
  String get vertexSaCheckTokenUri => 'Token URI is Google\'s';

  @override
  String get vertexSaCheckTokenUriWarn => 'Token URI is not a Google domain';

  @override
  String get vertexSaCheckExchange => 'Token exchange';

  @override
  String get vertexSaCheckExchangeHint =>
      'Use Test connection to sign locally and exchange a token with oauth2.googleapis.com.';

  @override
  String get vertexSaPrivacy =>
      'The preview hides secrets. The full JSON is stored compacted in this device\'s database (the API key field).';

  @override
  String get vertexSaWrongType =>
      '\"type\" should be service_account — this may be an OAuth client or user credential file.';

  @override
  String get vertexSaTest => 'Test connection';

  @override
  String get vertexSaNotVerified => 'Not verified yet';

  @override
  String get nameHint => 'e.g. My Production API';

  @override
  String get enableDiscoveryDesc => 'Automatically list available models from this endpoint';

  @override
  String get tagHint => 'e.g. GPT4, Local, etc.';

  @override
  String get previewReady => 'Ready to add this channel?';

  @override
  String get feeGroupDesc =>
      'Define billing standards for models to accurately calculate usage costs.';

  @override
  String get noFeeGroups => 'No fee groups created yet';

  @override
  String feeGroupModelCount(int count) {
    return '$count models';
  }

  @override
  String get feeGroupUnused => 'Not used by any model';

  @override
  String get model => 'Model';

  @override
  String modelsAndChannelsCount(int models, int channels) {
    return '$models models · $channels channels';
  }

  @override
  String get deselectAll => 'Deselect All';

  @override
  String get capabilities => 'Capabilities';

  @override
  String get capabilityStreamingShort => 'Streaming';

  @override
  String get capabilityStandardShort => 'Standard requests';

  @override
  String get supportsStreaming => 'Supports Streaming';

  @override
  String get supportsStreamingDesc => 'Enable if the model supports server-sent events';

  @override
  String get supportsStandardRequest => 'Supports Standard Request';

  @override
  String get supportsStandardRequestDesc => 'Enable for standard JSON/REST requests';

  @override
  String get contextWindow => 'Context Window';

  @override
  String get contextUnset => 'Not set';

  @override
  String get contextUnsetDesc =>
      'Use conservative defaults — pick this when you do not know the model\'s real limit.';

  @override
  String get contextSpecify => 'Specify';

  @override
  String get contextUnlimited => 'Unlimited';

  @override
  String get contextUnlimitedDesc =>
      'Send all candidates in one request, and never cap the Prompt Assistant by window size.';

  @override
  String get contextMax => 'Max context';

  @override
  String contextTokens(String size) {
    return '$size tokens';
  }

  @override
  String get contextWindowHint =>
      'Used to batch images per request, and to budget the Prompt Assistant\'s knowledge-base reads and summarization.';

  @override
  String get contextSliderHint =>
      'Nine presets from 8k to 1M. A drag snaps onto a nearby preset; tap a tick label to jump to it; the field takes 128k or 1m shorthand, ↑↓ step through presets and ⇧↑↓ only the major ones. A typed value wins and rests between two presets in proportion.';

  @override
  String get contextTokensUnit => 'tokens';

  @override
  String get outputCap => 'Max Output';

  @override
  String get outputCapAuto => 'Auto';

  @override
  String get outputCapSpecify => 'Specify';

  @override
  String get outputCapAutoDesc =>
      'No cap is sent; the host decides. Relays often default to 4k–8k while one Prompt Assistant delivery runs 6–8k tokens — switch to Specify if replies get cut off.';

  @override
  String get outputCapAutoAnthropicDesc =>
      'The Anthropic format requires a cap, so 8192 is sent when none is set. Thinking and the answer share it — with reasoning on, 32k or more is advisable.';

  @override
  String get outputCapSpecifyDesc =>
      'Sent with every request; thinking and the answer share it. Below 8k the Prompt Assistant is likely to be cut off. Claude and GPT-5 take 64k–128k.';

  @override
  String get outputCapSliderHint =>
      'Six presets from 4k to 128k. The field takes 64k shorthand and ←→ step through the presets; a typed value wins.';

  @override
  String get outputCapSpecifyInvalid =>
      'Enter a positive whole number; blank or 0 can\'t be saved.';

  @override
  String outputCapExceedsWindow(String window) {
    return 'Not below the context window ($window tokens). The part beyond the window never takes effect: hosted endpoints refuse the request, local runtimes truncate silently. It can be saved — check both figures.';
  }

  @override
  String outputCapDefault(String size) {
    return 'default $size';
  }

  @override
  String outputCapChip(String size) {
    return 'Out $size';
  }

  @override
  String get outputCapThinkingHint =>
      'Reasoning is on for this model, and its thinking tokens count against this cap before the answer does — leave room above what the answer needs.';

  @override
  String outputCapStarvesThinking(String min) {
    return 'Below $min tokens an Anthropic-format model cannot fit a thinking budget, so the request goes out without thinking at all — silently.';
  }

  @override
  String get contextPresets => 'Presets';

  @override
  String contextStatusPreset(String label) {
    return '= $label · preset';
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
  String get forceViewAllImages => 'View all reference images';

  @override
  String get forceViewAllImagesDesc =>
      'Agents must view every reference image before delivering a result. Recommended for small local models.';

  @override
  String get reasoningEffort => 'Reasoning Effort';

  @override
  String get reasoningEffortDesc =>
      'How hard the model should think before answering. Default sends nothing (the endpoint decides); other levels cost output tokens. OpenAI- and Anthropic-format channels. On Anthropic-format channels the level goes out as output_config.effort for Claude 4.6 and later; Max is accepted only by the newest models, and a 400 naming the level means pick a lower one.';

  @override
  String get reasoningEffortDefault => 'Default (send nothing)';

  @override
  String get reasoningEffortOff => 'Off';

  @override
  String get reasoningEffortLow => 'Low';

  @override
  String get reasoningEffortMedium => 'Medium';

  @override
  String get reasoningEffortHigh => 'High';

  @override
  String get reasoningEffortMax => 'Max';

  @override
  String get reasoningEffortDefaultShort => 'Default';

  @override
  String get reasoningEffortOn => 'On';

  @override
  String get enableThinking => 'Extended thinking';

  @override
  String get enableThinkingDesc =>
      'Let the model reason before answering. Costs output tokens; Anthropic-format channels only.';

  @override
  String get enableWebSearch => 'Host web search';

  @override
  String get enableWebSearchDesc =>
      'Let the provider run its own web searches mid-answer. Billed as extra tokens and fetches pages on your behalf.';

  @override
  String get serverSession => 'Server-side sessions';

  @override
  String get responsesServerSessionDesc =>
      'Allow this provider to save and continue the conversation. Turning this off replays local history and leaves stored records on the server. Compatible providers must support this feature.';

  @override
  String get responsesServerSessionUnsupported =>
      'This provider does not support server-side sessions. Turn off Server-side sessions in the model editor and try again.';

  @override
  String get serverSessionDesc =>
      'Let Google keep this conversation\'s history and continue it on their servers. Off: the app stores the history and replays it with every request.';

  @override
  String get enableWebSearchTracelessHint =>
      'On this protocol the search is silent: no sources or citations come back, and nothing shows whether a search actually ran.';

  @override
  String get noProviderMatch => 'No provider matches this search';

  @override
  String get apiKeyRequired => 'This provider needs an API key before the channel can be added';

  @override
  String get endpointRequired => 'Enter the endpoint URL for this channel';

  @override
  String get probeRetry => 'Retry';

  @override
  String get customColor => 'Custom color';

  @override
  String get channelListPreview => 'List preview';

  @override
  String get pickerNoMatches => 'No matches';

  @override
  String pickerMatchCount(int count) {
    return '$count shown';
  }

  @override
  String get selectAChannel => 'Select a channel';

  @override
  String get searchChannels => 'Search channel name or tag...';

  @override
  String get kindChat => 'Chat';

  @override
  String get kindImage => 'Image';

  @override
  String get kindVideo => 'Video';

  @override
  String get kindMultimodal => 'Multimodal';

  @override
  String reasoningChip(String level) {
    return 'Reasoning · $level';
  }

  @override
  String get webSearchChip => 'Web search';

  @override
  String get viewAllImagesChip => 'All ref images';

  @override
  String countGroups(int count) {
    return '$count groups';
  }

  @override
  String get providerGroupVendor => 'Vendors';

  @override
  String get providerGroupVendorHint => 'Official · endpoint prefilled';

  @override
  String get providerGroupRelay => 'Relays';

  @override
  String get providerGroupRelayHint => 'Known protocol · your own host';

  @override
  String get providerGroupCustom => 'Custom';

  @override
  String get providerGroupCustomHint => 'Your host + an explicit protocol';

  @override
  String get providerGroupLocal => 'Local';

  @override
  String get providerGroupLocalHint => 'Defaults to localhost';

  @override
  String get providerNeedKeyOnly => 'Key only';

  @override
  String get providerNeedEndpoint => 'Needs address';

  @override
  String get providerNeedKeyless => 'No key';

  @override
  String get providerCustomOpenAIDesc => 'Any host serving the OpenAI chat surface';

  @override
  String get providerCustomGoogleDesc => 'Any host serving the Google GenAI surface';

  @override
  String get providerCustomAnthropicDesc => 'Any host serving the Anthropic Messages surface';

  @override
  String get variantTitleGoogle => 'Access method';

  @override
  String get variantTitleMiniMax => 'Interface';

  @override
  String get variantTitleNewApi => 'Endpoint format';

  @override
  String get variantTitleGeneric => 'Access method';

  @override
  String get variantTitleOpenAI => 'Chat interface';

  @override
  String get variantTitleGoogleCloud => 'Endpoint mode';

  @override
  String get variantHintGoogle =>
      'Google serves the same models two ways. Switching rewrites the address below.';

  @override
  String get variantHintOpenAI =>
      'Same address and key. This sets which interface the channel\'s chat models use by default; a single model can still switch in the model editor.';

  @override
  String get variantHintMiniMax =>
      'MiniMax offers two interfaces; pick one — you can still change it later.';

  @override
  String get variantHintArk =>
      'The two keys do not cross over: a plan key works only on /api/plan/v3, a pay-as-you-go key only on /api/v3. Switching rewrites the address only.';

  @override
  String get variantHintNewApi =>
      'You supply the host; the version path follows the format you pick.';

  @override
  String get variantHintGeneric => 'Switching rewrites the address below.';

  @override
  String get variantHintGoogleCloud =>
      'Express Mode works with a Google Cloud API key without a project ID. Project Endpoint lets you replace PROJECT_ID (and region/host if needed) and accepts either a GCP API key or an OAuth access token (ya29.*). Express routes to your project\'s default region; models served only on the global location (e.g. Nano Banana 3) return 404 there — use Project Endpoint with locations/global.';

  @override
  String get variantGoogleNative => 'GenAI native';

  @override
  String get variantGoogleOpenAI => 'OpenAI compatible';

  @override
  String get variantMiniMaxOpenAI => 'OpenAI interface';

  @override
  String get variantArkPayg => 'Pay-as-you-go';

  @override
  String get variantArkPlan => 'Subscription plan';

  @override
  String get variantGoogleCloudExpress => 'Express Mode (API Key)';

  @override
  String get variantGoogleCloudProject => 'Project Endpoint';

  @override
  String get variantMiniMaxAnthropic => 'Anthropic interface';

  @override
  String get variantOpenAIChat => 'Chat Completions';

  @override
  String get variantOpenAIResponses => 'Responses';

  @override
  String get variantNewApiOpenAI => 'OpenAI format';

  @override
  String get variantNewApiOpenAIResponses => 'OpenAI Responses format';

  @override
  String get variantNewApiGemini => 'Gemini format';

  @override
  String get variantNewApiAnthropic => 'Anthropic format';

  @override
  String get channelPresetLabel => 'Provider preset';

  @override
  String get changePreset => 'Change preset';

  @override
  String get presetUnmatched => 'No matching preset';

  @override
  String get presetUnmatchedHint =>
      'This channel uses a type from an older build that is no longer offered. Leaving it alone keeps it working; Change preset overwrites the fields below.';

  @override
  String get presetEndpointModified => 'Address edited';

  @override
  String get restorePresetEndpoint => 'Restore preset value';

  @override
  String get changePresetOverlayHint =>
      'Picking one overwrites the protocol and address with the preset\'s values. Key, name and tag are left alone.';

  @override
  String get protocolField => 'API protocol';

  @override
  String get deprecatedLabel => 'Deprecated';

  @override
  String get apiKeyOptional => 'Optional';

  @override
  String get apiKeyLocalPlaceholder => 'Local services usually need none';

  @override
  String get apiKeyLocalNote =>
      'Leave it empty. If you put reverse-proxy auth in front of your local service, enter its key here.';

  @override
  String get searchProvidersAlias => 'Search providers, or try “Qwen”';

  @override
  String providerCountSummary(int count, int groups) {
    return '$count providers · $groups groups';
  }

  @override
  String providerVariantCount(int count) {
    return '$count ways in';
  }

  @override
  String get requestMethod => 'Request Method';

  @override
  String get interfaceProtocol => 'API Protocol';

  @override
  String get protocolAuto => 'Auto';

  @override
  String protocolAutoResolved(String name) {
    return 'Auto · resolves to “$name”';
  }

  @override
  String get protocolAutoHelper =>
      'Follows the channel and the model type; re-resolved automatically when either changes.';

  @override
  String protocolStaleHelper(String name) {
    return 'The previous choice “$name” is unavailable with this provider; back to Auto.';
  }

  @override
  String get protocolOpenAICompat => 'OpenAI-compatible';

  @override
  String get protocolOpenAIResponses => 'OpenAI Responses';

  @override
  String get protocolOpenAIResponsesDesc =>
      'The newer OpenAI interface on the same address and key. Keeps the model\'s reasoning between tool calls.';

  @override
  String get reasoningEffortResponsesHint =>
      'Sent as reasoning.effort. Grok 4.5 and 4.6 cannot turn reasoning off and reject Off; no Grok model accepts Max. A 400 naming the level means pick another one.';

  @override
  String get protocolAnthropicCompat => 'Anthropic-compatible';

  @override
  String get protocolDashScopeNative => 'DashScope native';

  @override
  String get protocolDashScopeNativeDesc =>
      'Alibaba\'s own request format; the only route for qwen-audio';

  @override
  String get protocolImageSync => 'Synchronous';

  @override
  String get protocolImageSyncDesc => 'One request returns the image directly';

  @override
  String get protocolImageAsync => 'Async task';

  @override
  String get protocolImageAsyncDesc => 'Submit, then poll for the result; cancellable while queued';

  @override
  String get protocolChatImage => 'Image via chat reply';

  @override
  String get protocolChatImageDesc =>
      'Images come back in the chat reply; how most relays serve image models';

  @override
  String get protocolImagesApiDesc => 'OpenAI\'s image endpoint, the gpt-image family';

  @override
  String get protocolImagenDesc => 'Google\'s dedicated image endpoint';

  @override
  String get protocolVideosApiDesc => 'OpenAI\'s video task endpoint (Sora-style)';

  @override
  String get protocolVeoDesc => 'Google\'s video task endpoint';

  @override
  String get protocolXaiImages => 'xAI Images';

  @override
  String get protocolXaiVideos => 'xAI Video';

  @override
  String get protocolMinimaxImages => 'MiniMax Images';

  @override
  String get protocolArkImages => 'Ark Images';

  @override
  String get protocolArkImagesDesc =>
      'Seedream’s native endpoint; reference images ride the same JSON request';

  @override
  String get protocolMinimaxVideo => 'MiniMax Video';

  @override
  String protocolAutoMenuDesc(String name) {
    return 'Follows the channel and model type; resolves to “$name”';
  }

  @override
  String protocolUnrecognizedAuto(String name) {
    return 'This model ID isn\'t recognized, so it is sent the channel\'s default way. If your relay uses “$name”, choose it here.';
  }

  @override
  String protocolUnrecognizedSingle(String name) {
    return 'This model ID isn\'t recognized; parameters follow the “$name” defaults.';
  }

  @override
  String get protocolParamsLabel => 'Parameters';

  @override
  String get protocolParamsNone =>
      'No model-specific parameters; just the prompt and reference images';

  @override
  String get protocolParamReferenceLimit => 'reference image limit';

  @override
  String protocolSendVia(String name) {
    return 'Sent via “$name”';
  }

  @override
  String get protocolOnlyOneWay => '· the only way this channel offers';

  @override
  String protocolNoSurface(String format, String kind) {
    return 'This channel uses the $format format, which has no $kind endpoint. The model can be saved, but won\'t appear in the workbench.';
  }

  @override
  String protocolChatImageUnlikely(String format) {
    return 'The $format format rarely returns images; whether this works depends on the relay.';
  }

  @override
  String protocolStaleKindHelper(String kind, String name) {
    return 'The type is now “$kind”, so the previous choice “$name” no longer applies; back to Auto.';
  }

  @override
  String protocolStreamIgnored(String name) {
    return '“$name” does not use streaming; this setting is ignored';
  }

  @override
  String get protocolAutoSuffix => '· Auto';

  @override
  String get protocolBackToAuto => 'Back to Auto';

  @override
  String get protocolVideoTask => 'Async video task';

  @override
  String get protocolAsyncQueueNote =>
      'Submitted to the task queue and polled; can be cancelled while generating.';

  @override
  String get protocolPinStale => 'Selection inactive';

  @override
  String protocolStaleTooltip(String name) {
    return '“$name” is unavailable; running on Auto.';
  }

  @override
  String get channelReorderHandleTooltip => 'Drag to reorder';

  @override
  String get channelOrderSaveFailed => 'Could not save the order; the previous one is back.';

  @override
  String wizardStepCounter(int current, int total) {
    return 'Step $current / $total';
  }

  @override
  String get wizardStepsAdaptNote => 'Steps adjust to the provider\'s access method';

  @override
  String providerNoMatchHint(String query) {
    return '\"$query\" isn\'t in the list. Use the Custom group and choose OpenAI compatible.';
  }

  @override
  String get providerUseCustom => 'Add as custom';

  @override
  String get probeSkippableNote => 'Optional; you can still set the name and tag next';

  @override
  String endpointPresetValue(String endpoint) {
    return 'Preset value: $endpoint';
  }

  @override
  String get variantResultLabel => 'Result';

  @override
  String get probeOkNext => 'You can turn on model discovery right away';

  @override
  String get probeNoModelsNext =>
      'Endpoint and key work, but the model list is empty. Add a Model ID by hand.';

  @override
  String get probeAuthFailedNext => 'Check the key was copied in full and hasn\'t expired.';

  @override
  String get probeNotAnApiNext =>
      'An HTML page came back, probably a console URL. API endpoints usually end in /v1 or /v1beta.';

  @override
  String get probeUnreachableNext => 'DNS failed or timed out. Check the URL, proxy and network.';

  @override
  String get probeUpstreamError => 'The endpoint answered but is refusing requests for now';

  @override
  String get probeUpstreamErrorNext =>
      'Rate limited (429) or a server error (5xx). The URL and key look fine; try again in a moment.';

  @override
  String get probeNotSupportedNext =>
      'This protocol has no model list; it can only be verified by submitting a task.';

  @override
  String get previewEmptyKeyNote => 'No key yet. You can add it later in Edit Channel.';

  @override
  String get presetShortHint => 'Fills endpoint and protocol in one tap';

  @override
  String get deleteChannel => 'Delete channel';

  @override
  String get discoveryOffEffect => 'When off, Fetch Models is disabled for this channel';

  @override
  String get protocolUnavailable => 'Unavailable';

  @override
  String get modelIdRequiredTitle => 'Model ID can\'t be empty';

  @override
  String get modelIdRequiredDesc =>
      'It\'s the only required field; a blank name uses the ID as the display name.';

  @override
  String get contextSpecifyInvalid => 'Enter a positive whole number; blank or 0 can\'t be saved.';

  @override
  String get addModelSubtitle => 'When adding by hand, only the ID is required';

  @override
  String get addModelIdHelper => 'Leaving this blank blocks saving; a blank name uses the ID.';

  @override
  String get addModelDefaultsNote =>
      'Protocol, context window and capability switches stay on Auto or their defaults. Add it first, run it once, then pin what needs pinning.';

  @override
  String get modelNameOptionalHint => 'Can be left blank';

  @override
  String get moveUp => 'Move Up';

  @override
  String get moveDown => 'Move Down';

  @override
  String get channelReorderFootnote =>
      'Hover for the handle · drag to reorder · right-click or Alt+↑/↓ does the same';

  @override
  String get noModelsConfiguredHint => 'Use Fetch Models to discover them, or add one by hand.';

  @override
  String get addModelManually => 'Add manually';

  @override
  String get selectAChannelHint => 'Pick a channel on the left to see its models here.';

  @override
  String noModelsMatchQuery(String query) {
    return 'No models match \"$query\"';
  }

  @override
  String get noFeeGroupsHint => 'Create a group, then point models at it.';

  @override
  String get noNewModelsFoundHint => 'Every model this channel returned is already in the list.';

  @override
  String get discoveryCapabilitiesNote =>
      'Discovered models carry only an ID and a type; capabilities, context window and fee group are set per model.';

  @override
  String deleteChannelTitle(String name) {
    return 'Delete channel \"$name\"?';
  }

  @override
  String deleteChannelModelsNote(int count) {
    return 'Includes $count models';
  }

  @override
  String get deleteChannelBody =>
      'Workbench settings using these models become \"No model selected\"; submitted tasks are unaffected. Usage records are kept by model name.';

  @override
  String get newFeeGroup => 'New Group';

  @override
  String get cachePriceBlankPlaceholder => 'Blank = input price';

  @override
  String get fetchFailedTitle => 'Connection failed';

  @override
  String get channelDefaultFeeGroup => 'Default fee group';

  @override
  String get channelDefaultFeeGroupHint => 'Models added to this channel start in this group';

  @override
  String get modelIdTakenTitle => 'This channel already has this Model ID';

  @override
  String get modelIdTakenDesc =>
      'A Model ID must be unique within a channel. Change the ID, or edit the model that already has it.';

  @override
  String get perSpec => 'Per spec';

  @override
  String get specUnitImage => 'Per image';

  @override
  String get specUnitSecond => 'Per second';

  @override
  String get specUnitClip => 'Per clip';

  @override
  String get specUnitSuffixImage => '/image';

  @override
  String get specUnitSuffixSecond => '/s';

  @override
  String get specUnitSuffixClip => '/clip';

  @override
  String get specUnitNoteImage => '1 image = 1 unit';

  @override
  String get specUnitNoteSecond => '1 s = 1 unit';

  @override
  String get specUnitNoteClip => '1 clip = 1 unit';

  @override
  String get specUnitLabel => 'Unit';

  @override
  String get specDimSize => 'Size / resolution';

  @override
  String get specDimQuality => 'Quality';

  @override
  String get specDimSeconds => 'Duration (s)';

  @override
  String get specAnyValue => 'Any';

  @override
  String get specGroupImageSizes => 'Image sizes';

  @override
  String get specGroupVideoRes => 'Video resolutions';

  @override
  String get specOtherRates => 'Other specs';

  @override
  String get specOtherRatesSub => 'Any size · quality · duration not listed';

  @override
  String get specInputTitle => 'Input images';

  @override
  String get specInputSub => 'Reference images sent with each request';

  @override
  String get specInputSubVideo => 'First / last frame, references';

  @override
  String get specInputFreeHint => 'Free';

  @override
  String get specInputFreeSuffix => 'free';

  @override
  String get specInputFreeOnlyHint =>
      'Only a free count is set. Without a price, input images are not charged and this has no effect.';

  @override
  String get specInputPriceInvalid =>
      'The input image price is not a valid non-negative number. Fix it before saving.';

  @override
  String feeGroupInputSummary(String price) {
    return 'input $price/image';
  }

  @override
  String feeGroupInputFree(int n) {
    return 'first $n free';
  }

  @override
  String get specAddRate => 'Add rate';

  @override
  String get specCustomValue => 'Custom…';

  @override
  String get specCustomHint => 'Case is normalized (2k → 2K)';

  @override
  String specPriceLabel(String suffix) {
    return 'Price \$$suffix';
  }

  @override
  String get specPricePlaceholder => 'Enter price';

  @override
  String get specPriorityRule =>
      'Blank means \"any\". When several rows match, the row with more conditions wins.';

  @override
  String specPriceMissing(int n) {
    return 'Row $n has no price yet. Add one before saving.';
  }

  @override
  String specDuplicateRow(int a, int b, String cond) {
    return 'Rows $a and $b have the same conditions ($cond). Remove one or change a condition.';
  }

  @override
  String get specOtherBlankHint =>
      'Unlisted specifications remain incomplete until a price is supplied.';

  @override
  String get specOnlyOtherHint => 'With only \"Other specs\", this works the same as Per request.';

  @override
  String get specSwitchToRequest => 'Switch to Per request';

  @override
  String specSummary(String unit, int n, String min, String max) {
    return '$unit · $n rates · $min–$max';
  }

  @override
  String specSummaryEmpty(String unit) {
    return '$unit · 0 rates';
  }

  @override
  String get specOtherZero => 'Other specs unpriced';

  @override
  String get modelCardBilling => 'Billing';

  @override
  String get specUnitSuffixRequest => '/req';

  @override
  String get filterFeeGroups => 'Filter fee groups…';

  @override
  String get reorderFeeGroups => 'Reorder';

  @override
  String get feeGroupPickTitle => 'Pick a group to edit';

  @override
  String get feeGroupPickText =>
      'Tap a group or its edit button and the editor opens here. New groups start here too.';

  @override
  String get feeGroupReorderTitle => 'Drag the handles to reorder';

  @override
  String get feeGroupReorderText =>
      'The order carries into the model and channel editors\' fee-group pickers. Saved on release.';

  @override
  String get feeGroupReorderNote =>
      'Reordering is off while filtering; the order saves on release.';

  @override
  String get feeGroupReorderHint => 'Hold a group to drag it; the order saves on release.';

  @override
  String get deleteGroup => 'Delete group';

  @override
  String deleteFeeGroupInUse(int count) {
    return '$count models will be left with no fee group.';
  }

  @override
  String get editGroupTitle => 'Edit group';

  @override
  String get feeGroupNamePlaceholder => 'Name this group';

  @override
  String get tokenPriceHint =>
      'Prices per million tokens; blank text cache price follows text input. Image token prices are configured below.';

  @override
  String get discardChangesTitle => 'Discard unsaved changes?';

  @override
  String get discardChangesBody => 'Switching to another group drops the edits made here.';

  @override
  String get discard => 'Discard';

  @override
  String get modelsUsingGroup => 'Models using it';

  @override
  String get sortModels => 'Sort models';

  @override
  String get modelSortDefault => 'Default order';

  @override
  String get modelSortDefaultHint => 'As the channel returned them, or as arranged by hand';

  @override
  String get modelSortName => 'Name';

  @override
  String get modelSortKind => 'Kind';

  @override
  String get modelSortAdded => 'Date added';

  @override
  String get sortAscending => 'Ascending';

  @override
  String get sortDescending => 'Descending';

  @override
  String modelSortTooltip(String key, String direction) {
    return 'Sort: $key · $direction';
  }

  @override
  String get modelGroupByChannel => 'Group by channel';

  @override
  String get modelGroupByChannelHint => 'Off, every channel\'s models run as one list';

  @override
  String get routeGeminiInteractions => 'Interactions';

  @override
  String get protocolGeminiInteractions => 'Gemini · Interactions';

  @override
  String get routeDashScopeShort => 'DashScope';

  @override
  String get routeDashScopeFull => 'DashScope native';

  @override
  String get routeSectionTitle => 'Routes';

  @override
  String get routeScopeModel => 'Model';

  @override
  String routeScopeThisRoute(String route) {
    return 'This route · $route';
  }

  @override
  String get routePrimarySuffix => 'Primary';

  @override
  String channelMergeBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups of channels can be merged',
      one: '1 group of channels can be merged',
    );
    return '$_temp0';
  }

  @override
  String get channelMergeBannerReason => 'Same platform, host and key — only the protocol differs';

  @override
  String get channelMergeBannerAction => 'Review';

  @override
  String get mergeDialogTitle => 'Merge channels';

  @override
  String mergeDialogProgress(int index, int total, String platform, String host) {
    return '$index / $total · $platform · $host';
  }

  @override
  String get mergeKeep => 'Keep';

  @override
  String get mergeAbsorb => 'Deleted after merging';

  @override
  String get mergeRoutesAfter => 'Routes after merging';

  @override
  String get mergeRouteAdded => 'Merged in';

  @override
  String mergeReferencesNote(String what, String channel) {
    return '$what will point at the kept models. Merged models keep the name, fee group and context settings of the one in $channel.';
  }

  @override
  String mergeReferencesNone(String channel) {
    return 'Nothing saved points at a merged-away model. Merged models keep the name, fee group and context settings of the one in $channel.';
  }

  @override
  String mergeRefSelections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved model selections',
      one: '1 saved model selection',
    );
    return '$_temp0';
  }

  @override
  String mergeRefRecords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count usage records',
      one: '1 usage record',
    );
    return '$_temp0';
  }

  @override
  String mergeRefLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count model links in assistant conversations',
      one: '1 model link in assistant conversations',
    );
    return '$_temp0';
  }

  @override
  String get mergeRefSeparator => ', ';

  @override
  String get mergeRefLast => ' and ';

  @override
  String mergeModelJoin(String route) {
    return 'Same model, merged · $route parameters carried over';
  }

  @override
  String get mergeModelJoinMedia => 'Same model, merged';

  @override
  String mergeModelMove(String route) {
    return 'Moved · pinned to $route';
  }

  @override
  String get mergeIrreversible =>
      'Merging can\'t be undone. The two keys were compared in memory on this device; the key itself is never shown or logged.';

  @override
  String get mergeSkip => 'Skip this group';

  @override
  String get mergeConfirm => 'Merge';

  @override
  String get mergeDone => 'Channels merged';

  @override
  String get routeHost => 'Host';

  @override
  String get routeHostHint => 'Scheme, host and port only. Each route\'s path is set below.';

  @override
  String get routeTableCaption => 'At most one per protocol · the first is primary';

  @override
  String routePathDefault(String path) {
    return 'Default $path';
  }

  @override
  String routePathEdited(String path) {
    return 'Edited · default $path';
  }

  @override
  String get routePathOwnHost => 'Own host';

  @override
  String routePathHostItself(String path) {
    return 'Host itself · default $path';
  }

  @override
  String get routePathHostItselfHint => '(the host itself)';

  @override
  String get routeUseHostItself => 'Use host itself';

  @override
  String get routeRestoreDefault => 'Restore default';

  @override
  String get routeOfficialLocked => 'Official address, locked';

  @override
  String get routeTest => 'Test this route';

  @override
  String get routeMakePrimary => 'Make primary';

  @override
  String get routeIsPrimary => 'Already the primary route';

  @override
  String get routeRemove => 'Turn off this route';

  @override
  String routeEnable(String route) {
    return 'Enable $route';
  }

  @override
  String routeInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models use this route, so it can\'t be turned off',
      one: '1 model uses this route, so it can\'t be turned off',
    );
    return '$_temp0';
  }

  @override
  String get routeOnlyOne => 'A channel needs at least one route';

  @override
  String routePinnedSnack(int count, String route) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models stay on $route',
      one: '1 model stays on $route',
    );
    return '$_temp0';
  }

  @override
  String routeMovedSnack(int count, String route) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models moved to $route: their route was removed',
      one: '1 model moved to $route: its route was removed',
    );
    return '$_temp0';
  }

  @override
  String get routesToCreate => 'Routes to create';

  @override
  String get routeFeatureWebSearch => 'Web search';

  @override
  String get routeFeaturePromptCache => 'Prompt caching';

  @override
  String get routesToCreateHint => 'You can turn off unused ones later in the channel editor';

  @override
  String get routeKeyShared => 'One key, shared by every route';

  @override
  String routeWizardNote(String route) {
    return 'New models use the primary route ($route). To send a model over another route, switch it in the route strip at the top of the model editor; each route keeps its own parameters.';
  }

  @override
  String routeSwitchTitle(String route) {
    return 'Switch to $route · these parameters change';
  }

  @override
  String get routeSwitchUnset => 'Not set · not sent';

  @override
  String routeSwitchNote(String route) {
    return 'Parameters on $route stay with it and come back when you switch back. Web search is the model\'s permission and doesn\'t change with the route.';
  }

  @override
  String get routeSwitchConfirm => 'Switch';

  @override
  String get routeWebSearchPerRoute => 'Per route';

  @override
  String get routeWebSearchNotSent =>
      'The current route doesn\'t send web search. The switch stays on and takes effect on a route that can.';

  @override
  String get routeWebSearchSends => 'Sent on this route';

  @override
  String get routeWebSearchCannot => 'This route can\'t send it';

  @override
  String get routeWebSearchUntested => 'Sent, but not yet tested on this platform';

  @override
  String get routeWebSearchUntestedNote =>
      'The current route sends web search, but whether this platform acts on it hasn\'t been tested. If replies show no sign of searching, switch to a tested route.';

  @override
  String get platformDashScope => 'Alibaba DashScope';

  @override
  String get platformCustom => 'Custom';

  @override
  String get routePrimaryCantRemove =>
      'The primary route can\'t be turned off — make another route primary first';

  @override
  String get routeEnableShort => 'Enable';

  @override
  String mergeFailed(String error) {
    return 'Merge failed, nothing was changed: $error';
  }

  @override
  String get mediaTokenPrices => 'Image token prices';

  @override
  String get mediaPriceUnknown =>
      'Blank means unknown; 0 means free. Text uses the input and output prices above.';

  @override
  String get mediaImageInput => 'Image input';

  @override
  String get mediaImageCache => 'Cached image input';

  @override
  String get mediaImageOutput => 'Image output';

  @override
  String get mediaVideoInput => 'Input video · USD/second';

  @override
  String get mediaVideoPriceHint =>
      'Match input video rates using the output resolution and quality. Missing rates remain incomplete.';

  @override
  String get channelTokenPlan => 'Use Token Plan';

  @override
  String get channelTokenPlanHint =>
      'Generation and polling use the channel key. Local media uses separate upload credentials.';

  @override
  String get channelUploadEndpoint => 'Media upload endpoint';

  @override
  String get channelUploadKey => 'Media upload API key';

  @override
  String get channelUploadAccountHint =>
      'Use a regular Beijing Model Studio key for file uploads. Existing files are reused by content; download links are refreshed. Uploaded files remain in your account for reuse and can be deleted in file management after tasks finish.';

  @override
  String get channelUploadRequired =>
      'Enter a separate upload API key and a valid non-Token Plan HTTPS endpoint.';

  @override
  String get modelPresetLabel => 'Built-in model preset';

  @override
  String modelPresetMatched(String name) {
    return 'Matched: $name';
  }

  @override
  String modelPresetApplied(String name) {
    return 'Applied: $name';
  }

  @override
  String get modelPresetNone =>
      'No automatic match — you can still pick a built-in preset manually';

  @override
  String get modelPresetApply => 'Apply';

  @override
  String get modelPresetChoose => 'Choose preset';

  @override
  String get modelPresetPickerTitle => 'Select model preset';

  @override
  String get modelPresetSearchHint => 'Search model name, ID, or provider...';

  @override
  String get modelPresetThinkingTag => 'Thinking';

  @override
  String get modelPresetDefaultPricingNote =>
      'Official API pricing is used automatically when no fee group is assigned.';

  @override
  String get feeGroupLoadOfficialPreset => 'Load official pricing';

  @override
  String get feeGroupPresetPickerTitle => 'Official API pricing presets';

  @override
  String get modelDefaultPricingShort => 'Default pricing';

  @override
  String modelPresetReferencePrice(String price) {
    return 'Official reference: $price';
  }

  @override
  String get tokenBudget => 'Token Budget';

  @override
  String get behaviorAndExtensions => 'Behavior & Extensions';

  @override
  String get supportsMultimodalInput => 'Image / video input (Multimodal)';

  @override
  String get supportsMultimodalInputDesc =>
      'Marks this chat model as multimodal for Prompt Assistant vision and AI Rename.';

  @override
  String get reasoningEffortNotSupportedShort => 'Not supported by this model or protocol';

  @override
  String get transportCompatibility => 'Transport Compatibility';

  @override
  String get transportStreamIgnoredShort => 'Ignored';

  @override
  String transportSummary(String stream, String standard) {
    return 'Stream $stream · Standard $standard';
  }

  @override
  String get mediaModelChatControlsHiddenNote =>
      'Image and video models do not use conversation context windows, agent vision, or text reasoning.';

  @override
  String get prompts => 'Prompts';

  @override
  String get promptLibrary => 'Prompt Library';

  @override
  String get newPrompt => 'New Prompt';

  @override
  String get editPrompt => 'Edit Prompt';

  @override
  String get noPromptsSaved => 'No prompts saved';

  @override
  String get createFirstPrompt => 'Create First Prompt';

  @override
  String get deletePromptConfirmTitle => 'Delete Prompt?';

  @override
  String deletePromptConfirmMessage(String title) {
    return 'Are you sure you want to delete \"$title\"?';
  }

  @override
  String get title => 'Title';

  @override
  String get tagCategory => 'Tag (Category)';

  @override
  String get promptContent => 'Prompt Content';

  @override
  String get userPrompts => 'User Prompts';

  @override
  String get refinerPrompts => 'Refiner Prompts';

  @override
  String get systemTemplates => 'System Templates';

  @override
  String get templateType => 'Template Type';

  @override
  String get typeRename => 'Batch Rename';

  @override
  String get typeRefiner => 'Prompt Refiner';

  @override
  String get categoriesTab => 'Categories';

  @override
  String get addCategory => 'Add Category';

  @override
  String get editCategory => 'Edit Category';

  @override
  String get library => 'Library';

  @override
  String get refiner => 'Refiner';

  @override
  String get selectionMode => 'Selection Mode';

  @override
  String nSelected(int count) {
    return '$count Selected';
  }

  @override
  String get categorize => 'Categorize';

  @override
  String get bulkCategorize => 'Bulk Categorize';

  @override
  String get selectCategoriesToApply => 'Select categories to apply to the selected prompts:';

  @override
  String deleteNPromptsConfirm(int count) {
    return 'Delete $count prompts?';
  }

  @override
  String get actionCannotBeUndone => 'This action cannot be undone.';

  @override
  String deleteCategoryConfirmMessage(String name) {
    return 'Delete category \"$name\"? Prompts will be moved to General.';
  }

  @override
  String get moveToTop => 'Move to Top';

  @override
  String get moveToBottom => 'Move to Bottom';

  @override
  String get addSystemTemplateHint => 'Add system templates for the Refiner or Batch Rename here.';

  @override
  String importFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String get newTemplate => 'New Template';

  @override
  String get reorderDisabledWhileFiltered =>
      'Reordering is unavailable while a filter or search is active';

  @override
  String get matchModeLabel => 'Match';

  @override
  String get matchAny => 'Any';

  @override
  String get matchAllTags => 'All';

  @override
  String promptFilterSummary(int count, int matches) {
    return '$count categories · $matches matching';
  }

  @override
  String get promptEditorSubtitle => 'Once saved, apply it from the workbench in one click';

  @override
  String get categoryColorHint => 'Colour only tells categories apart';

  @override
  String promptCount(int count) {
    return '$count prompts';
  }

  @override
  String get categoryDeleteNote =>
      'Deleting a category moves its prompts to General; they are not deleted.';

  @override
  String importFileSummary(String file, int count) {
    return '$file · $count items';
  }

  @override
  String importMergeDetail(int current) {
    return 'Keep the existing $current, add the new ones';
  }

  @override
  String importReplaceDetail(int current, int count) {
    return 'Delete the existing $current, keep only the $count in the file';
  }

  @override
  String get promptLibraryEmptyHint =>
      'Save the prompts you use most in the workbench and apply them in one click next time.';

  @override
  String get colorPresets => 'Presets';

  @override
  String get presetOutput => 'Output';

  @override
  String get presetOutputPrompt => 'Prompt';

  @override
  String get presetOutputAnalysis => 'Analysis text';

  @override
  String get presetOutputAnalysisShort => 'Analysis';

  @override
  String get presetOutputPromptHelp =>
      'The assistant delivers the result as a versioned prompt card you can apply to the workbench in one click.';

  @override
  String get presetOutputAnalysisHelp =>
      'The assistant answers right in the chat, in the structure this preset lays down, and the result can be copied. It can still hand you a prompt when you ask for one.';

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get connectivity => 'Connectivity';

  @override
  String get application => 'Application';

  @override
  String get proxySettings => 'Proxy Settings';

  @override
  String get enableProxy => 'Enable Global Proxy';

  @override
  String get proxyUrl => 'Proxy URL (host:port)';

  @override
  String get proxyUsername => 'Proxy Username (Optional)';

  @override
  String get proxyPassword => 'Proxy Password (Optional)';

  @override
  String get language => 'Language';

  @override
  String get themeAuto => 'Auto';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeColor => 'Theme Color';

  @override
  String get themeColorHintCards =>
      'Each card shows light mode on the left and dark mode on the right, drawn in the shade that mode really uses. The two shades are calibrated separately: the light one is deeper so white labels stay legible; the dark one is lighter and more saturated, with a dark ink for anything written on it.';

  @override
  String get themeColorHintDots =>
      'Each theme colour comes as two calibrated shades: light mode uses the deeper one, dark mode the lighter, more saturated one. Long-press a swatch to see the values.';

  @override
  String themeColorPair(String light, String dark) {
    return 'Light $light · Dark $dark';
  }

  @override
  String get themeColorCustom => 'Custom…';

  @override
  String get font => 'Font';

  @override
  String get fontSystem => 'System Default';

  @override
  String get fontDownloadTitle => 'Download Font';

  @override
  String get fontDownloadPrompt =>
      'This font isn\'t bundled with the app and needs to be downloaded once before it can be used.';

  @override
  String get fontDownloadAction => 'Download';

  @override
  String get fontDownloading => 'Downloading font…';

  @override
  String get fontDownloadFailed => 'Font download failed. Check your connection and try again.';

  @override
  String get renderingGpu => 'Rendering GPU';

  @override
  String get renderingGpuUnavailable => 'Could not be determined';

  @override
  String get openGraphicsSettings => 'Windows graphics settings';

  @override
  String get reduceVisualEffects => 'Reduce visual effects';

  @override
  String get reduceVisualEffectsDesc =>
      'Turns off the blur effects for smoother performance on integrated or low-power GPUs.';

  @override
  String get endpointUrl => 'Endpoint URL';

  @override
  String get apiKey => 'API Key';

  @override
  String get outputDirectory => 'Output Directory';

  @override
  String get notSet => 'Not set';

  @override
  String get dataManagement => 'Data Management';

  @override
  String get exportSettings => 'Export Settings';

  @override
  String get importSettings => 'Import Settings';

  @override
  String get openAppDataDirectory => 'Open App Data Directory';

  @override
  String get mcpServerSettings => 'MCP Server Settings';

  @override
  String get enableMcpServer => 'Enable MCP Server';

  @override
  String get port => 'Port';

  @override
  String get resetAllSettings => 'Reset All Settings';

  @override
  String get confirmReset => 'Reset All Settings?';

  @override
  String get resetWarning =>
      'This will delete all configurations, models, and added folders. This action cannot be undone.';

  @override
  String get resetEverything => 'Reset Everything';

  @override
  String get settingsExported => 'Settings exported successfully';

  @override
  String get settingsImported => 'Settings imported successfully';

  @override
  String get exportOptions => 'Export Options';

  @override
  String get includeDirectories => 'Include Directory Config';

  @override
  String get includeDirectoriesDesc => 'Workbench/Browser directories and output path';

  @override
  String get includePrompts => 'Include Prompts';

  @override
  String get includePromptsDesc => 'User and system prompt library';

  @override
  String get includeUsage => 'Include Usage Metrics';

  @override
  String get includeUsageDesc => 'API token consumption history';

  @override
  String get exportNow => 'Export Now';

  @override
  String get importOptions => 'Import Options';

  @override
  String get notInBackup => 'Not available in backup file';

  @override
  String get importSettingsConfirm =>
      'This will replace all your current models, channels, and categories. \n\nNote: Standalone prompt library is NOT affected by this import. Use the Prompts screen for prompt data management.';

  @override
  String get importAndReplace => 'Import & Replace';

  @override
  String get importErrorPromptsOnly =>
      'This is a prompt library export, not a full backup. Import it from the Prompts screen instead.';

  @override
  String get importErrorNotABackup =>
      'This file is not a valid backup. Choose a file exported with Export Settings.';

  @override
  String get importErrorNewerSchema =>
      'This backup was created by a newer version of the app. Please update before importing it.';

  @override
  String get importMode => 'Import Mode';

  @override
  String get merge => 'Merge';

  @override
  String get replaceAll => 'Replace All';

  @override
  String get portableMode => 'Portable Mode';

  @override
  String get portableModeDesc =>
      'Store database and cache in the application folder (requires restart)';

  @override
  String get restartRequired => 'Restart Required';

  @override
  String get restartMessage =>
      'The application must be restarted to apply changes to the data storage location.';

  @override
  String get enableNotifications => 'Enable System Notifications';

  @override
  String get runSetupWizard => 'Run Setup Wizard';

  @override
  String get clearTempFiles => 'Clear Temporary Files';

  @override
  String get clearCookieHistory => 'Clear Cookie History';

  @override
  String get clearCookieHistoryNote => 'Site cookies the downloader remembered';

  @override
  String get clearCookieHistoryConfirm =>
      'Forget every site cookie the downloader remembered? Downloads already queued keep theirs.';

  @override
  String get cookieHistoryCleared => 'Cookie history cleared.';

  @override
  String get clearTempFilesConfirmTitle => 'Clear Temporary Files?';

  @override
  String clearTempFilesConfirmMessage(String size) {
    return 'Deletes $size of masks, crop copies, downloader cache and video thumbnails. Entries in the temporary workspace that point at these files are removed with them; files in your own folders are untouched.';
  }

  @override
  String tempFilesCleared(String size) {
    return 'Freed $size.';
  }

  @override
  String get enableApiDebug => 'Enable API Debug Logging';

  @override
  String get apiDebugDesc =>
      'Logs raw API requests and responses to files for troubleshooting. Warning: Sensitive data like API Keys might be logged if not masked.';

  @override
  String get openLogFolder => 'Open Log Folder';

  @override
  String get iosOutputRecommend =>
      'Recommended: Leave as default on iOS. The app\'s folder is visible in the \'Files\' app.';

  @override
  String get knowledgeBaseFolder => 'Knowledge Base Folder';

  @override
  String get kbOpenFolder => 'Open Folder';

  @override
  String get kbInvalidDir => 'Folder not found';

  @override
  String get kbMissingEntry => 'README.md entry file not found in the folder';

  @override
  String get assistantContextRatio => 'Assistant Summary Limit';

  @override
  String get assistantContextRatioDesc =>
      'The prompt assistant summarizes the conversation once it fills this share of the model\'s context window, freeing room to keep working. Only applies to models with a context window set.';

  @override
  String get kbSubAgent => 'Knowledge Sub-agent';

  @override
  String get kbSubAgentDesc =>
      'Let the assistant hand knowledge-base research to a sub-agent that reads files in its own separate context, keeping the main conversation small. Experimental.';

  @override
  String get kbSubAgentModel => 'Sub-agent Model';

  @override
  String get kbSubAgentModelFollow => 'Follow session model';

  @override
  String get kbSubAgentModelMissing =>
      'The bound model no longer exists — delegation is disabled until you pick another.';

  @override
  String get assistantRetention => 'Assistant Conversations to Keep';

  @override
  String get assistantRetentionDesc =>
      'Older prompt assistant conversations beyond this count are deleted automatically';

  @override
  String get about => 'About';

  @override
  String aboutVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get aboutGithubRepo => 'GitHub Repository';

  @override
  String get aboutViewSource => 'View source code and releases';

  @override
  String get aboutPrivacyPolicy => 'Privacy Policy';

  @override
  String get aboutPrivacyPolicyNote => 'How your data is used, stored and shared';

  @override
  String get aboutLicense => 'License';

  @override
  String aboutCopyright(Object year, Object holder) {
    return 'Copyright © $year $holder. Released under the MIT License.';
  }

  @override
  String aboutVersionBuild(Object version, Object build) {
    return 'Version $version · build $build';
  }

  @override
  String get aboutChangelog => 'Changelog';

  @override
  String get aboutChangelogNote => 'Every release and what changed in it';

  @override
  String get aboutThirdParty => 'Third-party licenses';

  @override
  String get aboutThirdPartyNote => 'The open-source components this app is built on';

  @override
  String get aboutFeedback => 'Report an issue';

  @override
  String get aboutFeedbackNote => 'Please attach the runtime info below and a log excerpt';

  @override
  String get aboutActionOpen => 'Open';

  @override
  String get aboutActionView => 'View';

  @override
  String get aboutRuntime => 'Runtime info';

  @override
  String get aboutRuntimeHint => 'Copy this whole block into the issue when you report a problem.';

  @override
  String get aboutRuntimeCopied => 'Runtime info copied';

  @override
  String get aboutMetaVersion => 'Version';

  @override
  String get aboutMetaEngine => 'Engine';

  @override
  String get aboutMetaPlatform => 'Platform';

  @override
  String get aboutMetaDataDir => 'Data directory';

  @override
  String get aboutModelNotice =>
      'This app ships no model weights. Ownership of what you generate, and compliance with the rules around it, are governed by each provider’s own terms of service.';

  @override
  String get themeMode => 'Theme mode';

  @override
  String get visualEffects => 'Effects';

  @override
  String get settingsGroupNotifications => 'Notifications & logging';

  @override
  String get settingsGroupDirectories => 'Directories';

  @override
  String get settingsGroupAssistant => 'Assistant';

  @override
  String get customAccentTitle => 'Custom theme color';

  @override
  String get customAccentHint => 'Drag the ring or paste a hex value';

  @override
  String get customAccentDerived => 'Derived pair';

  @override
  String get customAccentPassed => 'White labels hold; the button keeps white text.';

  @override
  String get customAccentInkFallback =>
      'White can\'t hold on this shade, so the button uses a deep ink of the same hue.';

  @override
  String get customAccentFailed => 'This colour can\'t meet the contrast floor.';

  @override
  String get fontFollowSystem => 'Follows the operating system';

  @override
  String get fontNotDownloaded => 'Not downloaded';

  @override
  String get fontDownloadedOffline => 'Downloaded · available offline';

  @override
  String get languageFollowSystem => 'Follows the system language';

  @override
  String get exportSettingsNote =>
      'Directories, prompts and usage are optional; API keys are never included';

  @override
  String get clearTempFilesNote => 'Masks · crop copies · downloader cache · video thumbnails';

  @override
  String get resetAllSettingsNote => 'Back to the first-run state';

  @override
  String get resetIrreversible => 'This can\'t be undone';

  @override
  String get proxyAppliesToAll => 'Applies to all channel requests';

  @override
  String get notificationsDesc => 'Notify when a task finishes or fails';

  @override
  String get mcpServerDesc => 'Lets external tools call this app over MCP';

  @override
  String get mcpComingSoon => 'Coming soon (not in this version)';

  @override
  String get mcpLocalDescription =>
      'Local agents can generate images and videos with your configured models while this app is running. Provider charges may apply.';

  @override
  String get mcpDesktopOnly => 'MCP hosting is available on desktop.';

  @override
  String get mcpRunning => 'Running';

  @override
  String get mcpStopped => 'Stopped';

  @override
  String get mcpChanging => 'Updating server…';

  @override
  String get mcpInvalidPort => 'Use a port from 1024 to 65535.';

  @override
  String get mcpInvalidFolder => 'Each folder must be an existing absolute directory path.';

  @override
  String get mcpPortBusy => 'Cannot start the server. Choose an available port and apply again.';

  @override
  String get mcpSettingsError => 'Could not update MCP settings. Please try again.';

  @override
  String get mcpReferenceFolders => 'Allowed reference folders';

  @override
  String get mcpFoldersHint =>
      'One absolute path per line. /folder/* allows direct files; /folder/** or /folder includes subfolders. Empty allows no local files.';

  @override
  String get mcpCredentialNote =>
      'Connection configuration includes a private access token. Only share it with trusted agents. Rotating it disconnects existing clients.';

  @override
  String get mcpApply => 'Apply settings';

  @override
  String get mcpCopyConfiguration => 'Copy connection configuration';

  @override
  String get mcpCopied => 'Copied';

  @override
  String get mcpRotateToken => 'Rotate access token';

  @override
  String get mcpTaskOrigin => 'External agent · MCP';

  @override
  String get gptImageGenerationSettings => 'Image generation';

  @override
  String get gptImageTimeout => 'GPT Image timeout';

  @override
  String get gptImageTimeoutDesc =>
      'Warn when GPT Image takes longer than this. Keep waiting and save late results until you cancel. Applies to new requests.';

  @override
  String gptImageTimeoutMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get aiConsentTitle => 'AI data sharing';

  @override
  String get aiConsentRecipient => 'Actual recipient';

  @override
  String aiConsentConfiguredService(String address) {
    return 'Configured service: $address';
  }

  @override
  String aiConsentProxy(String address) {
    return 'Proxy: $address';
  }

  @override
  String get aiConsentData =>
      'Depending on the feature, requests may contain prompts and conversation history, selected images/masks, video/audio, filenames and local paths, knowledge excerpts and tool results. Your API key is sent for authentication; the recipient also sees network metadata such as your IP address.';

  @override
  String get aiConsentPurpose =>
      'This service processes generation, assistant, prompt refinement and AI rename requests, including batches, retries, restored tasks and MCP-triggered requests. Model discovery, job status checks and result retrieval also contact it.';

  @override
  String get aiConsentConsequences =>
      'Allowing remembers permission for this service and recipient on this installation. Custom endpoints and relays are operated by whoever controls the address, not necessarily the model vendor. Their retention and training policies apply. You can revoke permission in Settings → About; this stops future requests but cannot recall data already sent.';

  @override
  String get aiConsentDecline => 'Decline';

  @override
  String get aiConsentAllow => 'Allow sharing';

  @override
  String get aiConsentManageNote =>
      'Revoke to block future AI requests to a recipient. Data already sent cannot be recalled. “Ask next time” only enables a new consent prompt; retry stopped tasks manually. Permission is not carried into backups or installation imports.';

  @override
  String get aiConsentEmpty =>
      'No AI data sharing decisions yet. Permission will be requested before the first connection.';

  @override
  String get aiConsentAllowed => 'Allowed';

  @override
  String get aiConsentBlocked => 'Blocked';

  @override
  String get aiConsentRevoke => 'Revoke';

  @override
  String get aiConsentAskAgain => 'Ask next time';

  @override
  String get aiConsentSaveFailed =>
      'Could not save the decision. Requests remain blocked in this session. Please retry before quitting.';

  @override
  String get aiConsentBlockedError =>
      'AI data sharing is blocked. Review permission in Settings → About, then retry.';

  @override
  String get safetySettingsStoreDesc =>
      'Only supported Gemini interfaces use these thresholds. This build requires medium or stricter filtering, including old task settings. Veo/Imagen and other services use their own policies; their filtering cannot be verified here.';

  @override
  String get safetyUnlockTitle => 'Unlock editing';

  @override
  String get safetyUnlockWarning =>
      'Reducing filtering can expose you to harmful or explicit content. These controls do not guarantee safe results or change other providers’ policies. Confirm only if you understand the effect. Unlocking does not change a value or retry tasks.';

  @override
  String get safetyUnlockConfirm => 'I understand — unlock';

  @override
  String get contentSafetyReport => 'Report a content concern';

  @override
  String get contentSafetyReportNote =>
      'Contact Joycai at joycai@joycai.cn about harmful generated content. Describe the issue, app version and service/model. Do not send API keys, private files or illegal imagery. Nothing is attached or sent automatically.';

  @override
  String get contentSafetyEmail => 'Compose email';

  @override
  String get contentSafetyCopyEmail => 'Copy email address';

  @override
  String get contentSafetyEmailCopied => 'Email address copied';

  @override
  String get contentSafetyEmailFailed =>
      'Could not open an email app. Copy the address and send your report manually.';

  @override
  String get macFullDiskAccess => 'Full Disk Access';

  @override
  String get macFullDiskAccessDescription =>
      'Folder access still requires selecting a folder. If macOS privacy protection blocks an authorized folder, you can optionally grant Full Disk Access.';

  @override
  String get macFullDiskAccessHelp => 'View authorization instructions';

  @override
  String get macFullDiskAccessInstructions =>
      'In System Settings → Privacy & Security → Full Disk Access, add this app and turn it on. Follow any restart prompt. This grants access to privacy-protected data; it does not disable App Sandbox or replace folder authorization.';

  @override
  String get macOpenSystemSettings => 'Open System Settings';

  @override
  String get macPrivacySettingsOpenFailed =>
      'Could not open System Settings. Open Privacy & Security → Full Disk Access manually.';

  @override
  String get macAuthorizedFolders => 'Authorized folders';

  @override
  String get macAuthorizedFoldersDesc =>
      'View or revoke macOS folder access permissions saved by this app. Removing a folder from a feature alone does not revoke its system permission.';

  @override
  String get macManageAuthorizedFolders => 'Manage permissions';

  @override
  String get macNoAuthorizedFolders => 'No external folder permissions are currently stored.';

  @override
  String get macAuthorizedFolderReadOnly => 'Read-only';

  @override
  String get macRevokeFolderAccess => 'Revoke';

  @override
  String get macRevokeAllFolderAccess => 'Revoke all';

  @override
  String get macAuthorizedFoldersLoadFailed => 'Could not load stored folder permissions.';

  @override
  String get macAuthorizedFoldersRevokeFailed => 'Could not revoke folder permission.';

  @override
  String get macAuthorizedFolderRevoked => 'Folder permission revoked';

  @override
  String get macAuthorizedFoldersRevokedAll => 'All folder permissions revoked';

  @override
  String get proxyStatusEnabled => 'Enabled';

  @override
  String get proxyStatusDisabled => 'Disabled';

  @override
  String get proxyOptionalTag => 'Optional';

  @override
  String get proxyTestConnection => 'Test connection';

  @override
  String get proxyTesting => 'Testing…';

  @override
  String proxyTestSuccess(int ms) {
    return 'Proxy reachable · $ms ms';
  }

  @override
  String get proxyTestInvalidAddress => 'Enter a valid host:port address.';

  @override
  String get proxyTestTimedOut => 'Connection timed out.';

  @override
  String get proxyTestRefused => 'Connection refused by proxy port.';

  @override
  String get proxyTestFailed => 'Unable to reach proxy server.';

  @override
  String get mcpUnsavedChanges => 'Unsaved changes';

  @override
  String get mcpCopyEndpoint => 'Copy endpoint';

  @override
  String get mcpAccessToken => 'Access token';

  @override
  String get mcpRevealToken => 'Show token';

  @override
  String get mcpHideToken => 'Hide token';

  @override
  String get mcpCopyToken => 'Copy token';

  @override
  String get mcpTokenCopied => 'Access token copied';

  @override
  String get mcpEndpointCopied => 'Endpoint copied';

  @override
  String get mcpFoldersViewList => 'List';

  @override
  String get mcpFoldersViewText => 'Plain text';

  @override
  String get mcpAddFolder => 'Add folder';

  @override
  String get mcpBrowseFolder => 'Browse folder';

  @override
  String get mcpFolderPathHint => '/path/to/references';

  @override
  String get mcpIncludeSubfolders => 'Include subfolders (/**)';

  @override
  String get mcpFolderRecursive => 'Subfolders';

  @override
  String get mcpFolderDirectOnly => 'Direct only';

  @override
  String get mcpFoldersEmpty => 'No folders allowed yet. Leave empty to block local file access.';

  @override
  String get mcpRemoveFolder => 'Remove folder';

  @override
  String get mcpRotateTokenConfirmTitle => 'Rotate access token?';

  @override
  String get mcpRotateTokenConfirmBody =>
      'Existing MCP clients using the current token will be disconnected until updated with the new configuration.';

  @override
  String get mcpTokenRotated => 'Access token rotated';

  @override
  String get shortcutGridMove => 'Move and select an item';

  @override
  String get shortcutGridExtend => 'Extend item selection';

  @override
  String get shortcutGridFocus => 'Move item focus without selecting';

  @override
  String get shortcutGridToggle => 'Toggle focused item selection';

  @override
  String get shortcutNavigateToDestination => 'Go to page 1–9';

  @override
  String get shortcutShowShortcutPanel => 'Keyboard shortcuts';

  @override
  String get shortcutOpenSettings => 'Settings';

  @override
  String get shortcutFocusSearch => 'Search files';

  @override
  String get shortcutRefresh => 'Refresh';

  @override
  String get shortcutToggleLeftPanel => 'Show or hide the folder column';

  @override
  String get shortcutToggleStaging => 'Show or hide the staging column';

  @override
  String get shortcutToggleConfigPanel => 'Show or hide the parameters panel';

  @override
  String get shortcutExitSearch => 'Leave search';

  @override
  String get shortcutSelectWorkbenchTool => 'Switch tool';

  @override
  String get shortcutPreview => 'Open preview';

  @override
  String get shortcutRename => 'Rename';

  @override
  String get shortcutDelete => 'Delete';

  @override
  String get shortcutRenameFolder => 'Rename folder';

  @override
  String get shortcutDeleteFolder => 'Delete folder';

  @override
  String get shortcutSelectAll => 'Select all';

  @override
  String get shortcutClearSelection => 'Clear selection';

  @override
  String get shortcutCopyFileName => 'Copy file name';

  @override
  String get shortcutRevealInFileManager => 'Show in folder';

  @override
  String get shortcutOpenWithSystem => 'Open with the default app';

  @override
  String get shortcutNewSubfolder => 'New subfolder';

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutsGroupGlobal => 'Anywhere';

  @override
  String get shortcutsGroupScreen => 'This page';

  @override
  String get shortcutsGroupFiles => 'Files';

  @override
  String get shortcutsPaneTree => 'Folder tree';

  @override
  String get shortcutsPaneGrid => 'File grid';

  @override
  String get shortcutsPaneGallery => 'Gallery';

  @override
  String get shortcutsPaneStaging => 'Staging';

  @override
  String get shortcutsPaneCanvas => 'Canvas';

  @override
  String get shortcutWorkflowRun => 'Run workflow';

  @override
  String get shortcutWorkflowSave => 'Save workflow';

  @override
  String get shortcutWorkflowFitView => 'Fit canvas to view';

  @override
  String get shortcutWorkflowAutoLayout => 'Auto layout nodes';

  @override
  String get shortcutWorkflowUndo => 'Undo workflow edit';

  @override
  String get shortcutWorkflowRedo => 'Redo workflow edit';

  @override
  String get shortcutWorkflowDeleteSelection => 'Delete selected node or link';

  @override
  String get shortcutWorkflowClearSelection => 'Deselect or cancel wire';

  @override
  String shortcutsActiveRegion(String region) {
    return 'active region: $region';
  }

  @override
  String get shortcutsInactiveRegion => 'not active';

  @override
  String get shortcutsActiveRegionNote =>
      'These act on the active region, the one named above. Click a region to move the keyboard there — whichever region is listening draws its selection in the accent colour.';

  @override
  String get shortcutsClose => 'Close';

  @override
  String get shortcutsCustomise => 'Custom key bindings';

  @override
  String get shortcutsCustomiseLater => 'a later round';

  @override
  String get shortcutNextPane => 'Focus next visible pane';

  @override
  String get shortcutPreviousPane => 'Focus previous visible pane';

  @override
  String get nativeMenuApp => 'Joycai Image AI Toolkits';

  @override
  String get nativeMenuAbout => 'About Joycai Image AI Toolkits';

  @override
  String get nativeMenuSettings => 'Settings…';

  @override
  String get nativeMenuServices => 'Services';

  @override
  String get nativeMenuHide => 'Hide Joycai Image AI Toolkits';

  @override
  String get nativeMenuHideOthers => 'Hide Others';

  @override
  String get nativeMenuShowAll => 'Show All';

  @override
  String get nativeMenuQuit => 'Quit Joycai Image AI Toolkits';

  @override
  String get nativeMenuEdit => 'Edit';

  @override
  String get nativeMenuUndo => 'Undo';

  @override
  String get nativeMenuRedo => 'Redo';

  @override
  String get nativeMenuCut => 'Cut';

  @override
  String get nativeMenuCopy => 'Copy';

  @override
  String get nativeMenuPaste => 'Paste';

  @override
  String get nativeMenuPasteStyle => 'Paste and Match Style';

  @override
  String get nativeMenuDelete => 'Delete';

  @override
  String get nativeMenuSelectAll => 'Select All';

  @override
  String get nativeMenuFind => 'Find';

  @override
  String get nativeMenuFindPanel => 'Find…';

  @override
  String get nativeMenuReplace => 'Find and Replace…';

  @override
  String get nativeMenuFindNext => 'Find Next';

  @override
  String get nativeMenuFindPrevious => 'Find Previous';

  @override
  String get nativeMenuFindSelection => 'Use Selection for Find';

  @override
  String get nativeMenuJumpSelection => 'Jump to Selection';

  @override
  String get nativeMenuSpelling => 'Spelling and Grammar';

  @override
  String get nativeMenuShowSpelling => 'Show Spelling and Grammar';

  @override
  String get nativeMenuCheckDocument => 'Check Document Now';

  @override
  String get nativeMenuCheckTyping => 'Check Spelling While Typing';

  @override
  String get nativeMenuCheckGrammar => 'Check Grammar With Spelling';

  @override
  String get nativeMenuCorrectSpelling => 'Correct Spelling Automatically';

  @override
  String get nativeMenuSubstitutions => 'Substitutions';

  @override
  String get nativeMenuShowSubstitutions => 'Show Substitutions';

  @override
  String get nativeMenuSmartCopy => 'Smart Copy/Paste';

  @override
  String get nativeMenuSmartQuotes => 'Smart Quotes';

  @override
  String get nativeMenuSmartDashes => 'Smart Dashes';

  @override
  String get nativeMenuSmartLinks => 'Smart Links';

  @override
  String get nativeMenuDataDetectors => 'Data Detectors';

  @override
  String get nativeMenuTextReplacement => 'Text Replacement';

  @override
  String get nativeMenuTransformations => 'Transformations';

  @override
  String get nativeMenuUpperCase => 'Make Upper Case';

  @override
  String get nativeMenuLowerCase => 'Make Lower Case';

  @override
  String get nativeMenuCapitalize => 'Capitalize';

  @override
  String get nativeMenuSpeech => 'Speech';

  @override
  String get nativeMenuStartSpeaking => 'Start Speaking';

  @override
  String get nativeMenuStopSpeaking => 'Stop Speaking';

  @override
  String get nativeMenuView => 'View';

  @override
  String get nativeMenuFullScreen => 'Enter Full Screen';

  @override
  String get nativeMenuWindow => 'Window';

  @override
  String get nativeMenuMinimize => 'Minimize';

  @override
  String get nativeMenuZoom => 'Zoom';

  @override
  String get nativeMenuBringFront => 'Bring All to Front';

  @override
  String get nativeMenuHelp => 'Help';

  @override
  String get workflowRestartHold =>
      'This workflow was pending when the app closed. Continuing may incur charges.';

  @override
  String get workflowConfirmResume => 'Confirm and continue';

  @override
  String get taskCancellationSaveFailed =>
      'Could not save cancellation. Check the task list and available storage.';

  @override
  String get workflowRecoveryBlocked =>
      'Cancellation is waiting to be saved. Check your storage and try cancelling again.';

  @override
  String get workflowResumeFailed =>
      'Could not resume this workflow. Check your storage and try again.';

  @override
  String get videoJobOriginMissing =>
      'This video job was saved without its submission address. The job ID is kept, but the original service cannot be verified.';

  @override
  String get videoJobOriginInvalid =>
      'This video job has an invalid submission record. Any saved job ID is kept for recovery.';

  @override
  String get videoJobOriginChanged =>
      'The original model or service for this video job is unavailable or has changed. Restore the original configuration and resume the job.';

  @override
  String get tasks => 'Tasks';

  @override
  String get taskQueueManager => 'Task Queue Manager';

  @override
  String get noTasksInQueue => 'No tasks in queue';

  @override
  String get submitTaskFromWorkbench => 'Submit a task from the Workbench to see it here.';

  @override
  String taskId(String id) {
    return 'Task ID: $id';
  }

  @override
  String get pendingTasks => 'Pending';

  @override
  String get processingTasks => 'Processing';

  @override
  String get completedTasks => 'Completed';

  @override
  String get failedTasks => 'Failed';

  @override
  String get clearCompleted => 'Clear Completed';

  @override
  String get clearAll => 'Clear All';

  @override
  String get cancelAllPending => 'Cancel All Pending';

  @override
  String get cancelTask => 'Cancel Task';

  @override
  String get removeFromList => 'Remove from list';

  @override
  String get images => 'Images';

  @override
  String filesCount(int count) {
    return '$count files';
  }

  @override
  String runningCount(int count) {
    return '$count running';
  }

  @override
  String plannedCount(int count) {
    return '$count planned';
  }

  @override
  String get taskCompletedNotification => 'Task Completed';

  @override
  String get taskFailedNotification => 'Task Failed';

  @override
  String taskCompletedBody(String id) {
    return 'Task $id has finished successfully.';
  }

  @override
  String taskFailedBody(String id) {
    return 'Task $id has failed.';
  }

  @override
  String get queueSettings => 'Queue Settings';

  @override
  String concurrencyLimit(int limit) {
    return 'Concurrency Limit: $limit';
  }

  @override
  String taskTotalCount(int count) {
    return '$count total';
  }

  @override
  String get filterAll => 'All';

  @override
  String get retryTask => 'Retry';

  @override
  String get resumeVideoJob => 'Resume job';

  @override
  String queuedPosition(int position) {
    return '#$position in queue';
  }

  @override
  String tookDuration(String duration) {
    return 'took $duration';
  }

  @override
  String retryCount(int count) {
    return 'Retry Count: $count';
  }

  @override
  String get viewTaskLog => 'View Log';

  @override
  String get taskLogTitle => 'Task Log';

  @override
  String get taskLogLive => 'Live';

  @override
  String get noTaskLog => 'No log recorded for this task.';

  @override
  String get noTaskLogHint => 'Tasks that ran before this update did not keep their logs.';

  @override
  String get taskLogCopied => 'Log copied to clipboard';

  @override
  String get copyPrompt => 'Copy prompt';

  @override
  String taskLogLineCount(int count) {
    return '$count lines';
  }

  @override
  String get goToWorkbench => 'Go to the workbench';

  @override
  String get copyAll => 'Copy all';

  @override
  String get copiedAll => 'Copied to clipboard';

  @override
  String get noLogsYet => 'This task has logged nothing yet';

  @override
  String get sourceFiles => 'Source files';

  @override
  String get requestParameters => 'Request parameters';

  @override
  String get outputPaths => 'Output files';

  @override
  String get copyError => 'Copy the error';

  @override
  String taskTotalShort(int count) {
    return '$count total';
  }

  @override
  String get statusShortRunning => 'run';

  @override
  String get statusShortPending => 'wait';

  @override
  String get statusShortDone => 'done';

  @override
  String get statusShortFailed => 'fail';

  @override
  String get sortNewestFirst => 'Newest first';

  @override
  String get sortOldestFirst => 'Oldest first';

  @override
  String get sortSection => 'Sort';

  @override
  String get pinActiveTasks => 'Pin running & pending';

  @override
  String get restByCreatedTime => 'Rest by creation time';

  @override
  String get createdAt => 'Created';

  @override
  String get cancelledByUser => 'Cancelled · manual';

  @override
  String get noRunningTasks => 'No running tasks';

  @override
  String get noPendingTasks => 'No pending tasks';

  @override
  String get noCompletedTasks => 'No completed tasks';

  @override
  String get noFailedTasks => 'No failed tasks';

  @override
  String filteredEmptyHint(int count) {
    return 'Nothing matches this filter. The other $count tasks are unaffected.';
  }

  @override
  String get viewAllTasks => 'View all';

  @override
  String get durationLabel => 'Elapsed';

  @override
  String get clearAllTasksTitle => 'Clear all tasks?';

  @override
  String clearAllRunningNote(int count) {
    return 'Includes $count running tasks';
  }

  @override
  String get clearAllKeepsFiles =>
      'Running tasks are left alone. Generated files stay in the output folder; only the queue\'s records are cleared.';

  @override
  String get taskNoOutputsFailed => 'No outputs. The task failed before writing any.';

  @override
  String get noTaskLogCancelledHint =>
      'The task was cancelled before it started, so it left no log.';

  @override
  String get imageGenerationPreview => 'Generation preview · not saved';

  @override
  String get batchSubmit => 'Asynchronous submission';

  @override
  String get batchSubmitHint =>
      'OpenAI Batch rates · up to 24h · no live previews. Reopen the app to retrieve results.';

  @override
  String get batchWaiting => 'Cloud processing';

  @override
  String get batchRefresh => 'Refresh batch';

  @override
  String get batchRefreshAll => 'Refresh all batches';

  @override
  String get batchModeAll => 'All methods';

  @override
  String get batchModeImmediate => 'Immediate';

  @override
  String get batchModeAsync => 'Asynchronous';

  @override
  String get batchCancelling => 'Cancelling remotely';

  @override
  String get batchAttention => 'Needs attention · refresh to retry';

  @override
  String get batchRetrieving => 'Retrieving result';

  @override
  String get batchLastRefresh => 'Last refresh';

  @override
  String get batchProtected => 'Unfinished asynchronous tasks are kept.';

  @override
  String get batchRetry => 'Generate again (new request)';

  @override
  String get batchStatusAttention => 'Needs attention';

  @override
  String get setupWizardTitle => 'Welcome Setup';

  @override
  String get welcomeMessage => 'Welcome to Joycai Image AI Toolkits! Let\'s get you set up.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get stepStorage => 'Storage';

  @override
  String get setupCompleteMessage => 'You are all set! Enjoy creating.';

  @override
  String get skip => 'Skip';

  @override
  String get storageLocationDesc => 'Select where generated images will be saved.';

  @override
  String get addChannelOptional => 'Add your first AI provider channel (Optional).';

  @override
  String get configureModelOptional => 'Configure a model for your new channel (Optional).';

  @override
  String get filenamePrefix => 'Filename Prefix';

  @override
  String get installationImportTitle => 'Import an existing installation';

  @override
  String get installationImportDescription =>
      'Import channels, keys, prompts, history, conversations and private media. Choose the old data folder containing joycai_workbench.db, usually Library/Application Support/cn.joycai.joycaiImageAiToolkits. External folders need new authorization.';

  @override
  String get installationImportSelect => 'Choose old data folder';

  @override
  String get installationImportAcknowledge =>
      'I have quit the old app and will keep it closed. Switch to the imported data; retain current data separately without merging. Continuing resumes imported queued tasks.';

  @override
  String get installationImportStart => 'Copy and switch';

  @override
  String get installationImportSkip => 'Keep current data';

  @override
  String get installationImportContinue => 'Open imported installation';

  @override
  String get installationImportSuccess =>
      'Import complete. Source and previous sandbox data are retained. External folders need authorization again. MCP is disabled until reconfigured.';

  @override
  String get installationImportWorking => 'Copying and checking data. Keep this window open.';

  @override
  String get installationImportInvalidSource =>
      'Choose an old data folder outside this sandbox. Symbolic links and overlapping directories are not supported.';

  @override
  String get installationImportNewerSchema =>
      'This database comes from a newer app. Update before importing.';

  @override
  String get installationImportSourceChanged =>
      'The source changed during copying. Quit the old app and retry.';

  @override
  String get installationImportInvalidDatabase =>
      'The database is damaged or is not a supported Joycai database.';

  @override
  String get installationImportIoError =>
      'Could not finish. Check folder access and disk space, then retry. Source and previous data are retained.';

  @override
  String get installationImportSchedule => 'Import old installation';

  @override
  String get installationImportScheduleDescription =>
      'Open the full installation import screen on next launch. Quit the old app first. Current data remains unchanged until you confirm the import.';

  @override
  String get installationImportScheduled =>
      'Import screen scheduled. Wait for current tasks to finish, then quit and reopen this app.';

  @override
  String get credentialRecoveryTitle => 'Credentials are unavailable';

  @override
  String get credentialRecoveryBody =>
      'Joycai could not access or verify protected credentials. Unlock your Mac and try again. If this continues, restore Keychain access for the original macOS user account and signed app. Retry does not clear credentials. Do not delete Keychain items. If Keychain access or the original wrapping key cannot be restored, you can clear the saved credentials and enter them again in Settings. A database snapshot is kept first in the data folder\'s credential-recovery directory.';

  @override
  String get credentialRecoveryRetry => 'Try again';

  @override
  String get installationImportWindowsDescription =>
      'Choose the old data folder containing joycai_workbench.db. For a direct Windows installation, use the data folder shown in its Settings, or the executable folder if portable mode is enabled. Data is copied into this package; the source is retained.';

  @override
  String get credentialRecoveryWindowsBody =>
      'Joycai cannot verify saved credentials for this Windows user. Try again using the original Windows account and profile. A copied encrypted database is not a way to transfer credentials. Retry does not clear credentials. If access cannot be restored, you can clear the saved credentials and enter them again in Settings. A database snapshot is kept first in the data folder\'s credential-recovery directory.';

  @override
  String get credentialRecoveryResetConsent =>
      'Clear all saved channel keys, proxy password and MCP token. Keep channels, prompts, history and media. I will re-enter credentials in Settings; MCP will remain disabled.';

  @override
  String get credentialRecoveryReset => 'Clear credentials and continue';

  @override
  String get credentialRecoveryDirectMacBody =>
      'This download build cannot unlock credentials encrypted by the signed Mac version. Your data and keys have not been changed. Reopen the version signed with the original developer identity to continue using this data. To migrate, export a settings backup from that version and re-enter API keys in a separate installation. Full Disk Access does not grant Keychain access. Do not delete Keychain items or reset this database.';

  @override
  String get workbench => 'Workbench';

  @override
  String get wbModeImage => 'Image';

  @override
  String get wbModeVideo => 'Video';

  @override
  String get wbTools => 'Tools';

  @override
  String get tempWorkspace => 'Temp Workspace';

  @override
  String get processResults => 'Process Results';

  @override
  String get sectionSources => 'Sources';

  @override
  String get sectionResults => 'Results';

  @override
  String get sectionWorkspace => 'Workspace';

  @override
  String get allSources => 'All Sources';

  @override
  String get allResults => 'All Results';

  @override
  String get directories => 'DIRECTORIES';

  @override
  String get addFolder => 'Add Folder';

  @override
  String get noFolders => 'No folders added';

  @override
  String get clickAddFolder => 'Click \"Add Folder\" to start scanning for images.';

  @override
  String get noImagesFound => 'No images found';

  @override
  String get noResultsYet => 'No results yet';

  @override
  String get selectAll => 'Select All';

  @override
  String get importFromGallery => 'Import from Gallery';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get clearTempWorkspace => 'Clear Workspace';

  @override
  String get clearTempWorkspaceConfirmTitle => 'Clear Workspace?';

  @override
  String clearTempWorkspaceConfirmMessage(int count) {
    return 'Remove all $count items from the temporary workspace? The files themselves are not deleted.';
  }

  @override
  String get removeFromWorkspace => 'Remove from Workspace';

  @override
  String get noImagesSelected => 'No images selected';

  @override
  String get imageLoadFailed => 'Failed to load image';

  @override
  String get selectSourceDirectory => 'Select Source Directory';

  @override
  String get removeFolderConfirmTitle => 'Remove Folder?';

  @override
  String removeFolderConfirmMessage(String folderName) {
    return 'Are you sure you want to remove \"$folderName\" from the list?';
  }

  @override
  String get thumbnailSize => 'Thumbnail Size';

  @override
  String get thumbnailDisplay => 'Thumbnail Display';

  @override
  String get thumbnailFitContain => 'Fit (whole image)';

  @override
  String get thumbnailFitCover => 'Fill (cropped)';

  @override
  String get moveToTrash => 'Move to Trash';

  @override
  String deleteFailed(String error) {
    return 'Failed to delete: $error';
  }

  @override
  String get modelSelection => 'Model Selection';

  @override
  String get selectAModel => 'Select a model';

  @override
  String get aspectRatio => 'Aspect Ratio';

  @override
  String get resolution => 'Resolution';

  @override
  String get imageSizeLabel => 'Size';

  @override
  String get quality => 'Quality';

  @override
  String get promptExtend => 'Prompt rewrite';

  @override
  String get promptExtendOn => 'On';

  @override
  String get promptExtendOff => 'Off';

  @override
  String get optionAuto => 'Auto';

  @override
  String get paramImageTask => 'Task';

  @override
  String get paramMaxImages => 'Max images';

  @override
  String get paramOutputFormat => 'Format';

  @override
  String get paramOptimizeMode => 'Prompt optimization';

  @override
  String get paramWebSearch => 'Web search';

  @override
  String get paramWatermark => 'Watermark';

  @override
  String get taskGenerate => 'Generate';

  @override
  String get taskLayers => 'Split layers';

  @override
  String get taskTransparent => 'Transparent edit';

  @override
  String get taskUpscale => 'Upscale';

  @override
  String maxImagesUpTo(int count) {
    return 'Up to $count';
  }

  @override
  String get optimizeStandard => 'Standard';

  @override
  String get optimizeFast => 'Fast';

  @override
  String get qualityLow => 'Low';

  @override
  String get qualityMedium => 'Medium';

  @override
  String get qualityHigh => 'High';

  @override
  String get qualityXhigh => 'Extra high';

  @override
  String get qualityMax => 'Max';

  @override
  String get mjVersion => 'Version';

  @override
  String get mjMode => 'Mode';

  @override
  String get mjStylize => 'Stylize';

  @override
  String get mjChaos => 'Chaos';

  @override
  String get referenceImagesNotSupported =>
      'This model does not support reference images. Selected images will be ignored.';

  @override
  String referenceImagesLimited(int count) {
    return 'This model accepts at most $count reference image(s); the rest will be ignored.';
  }

  @override
  String get prompt => 'Prompt';

  @override
  String get promptHint => 'Enter prompt here...';

  @override
  String get promptHistory => 'Prompt History';

  @override
  String get noPromptHistory => 'No recent prompts';

  @override
  String get noPromptHistoryDesc => 'Prompts you submit will appear here.';

  @override
  String get usePrompt => 'Use This Prompt';

  @override
  String get applyPromptWarning => 'This will replace the prompt currently in the editor.';

  @override
  String get clearPromptHistory => 'Clear History';

  @override
  String get clearPromptHistoryConfirm => 'Remove all recent prompts? This cannot be undone.';

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count d ago';
  }

  @override
  String get prefixHint => 'e.g. result';

  @override
  String get processPrompt => 'Process Prompt';

  @override
  String processImages(int count) {
    return 'Process $count Images';
  }

  @override
  String get useStreaming => 'Use Streaming';

  @override
  String get useStreamingDesc => 'Real-time AI response (if supported)';

  @override
  String get compressReferenceImages => 'Compress Reference Images';

  @override
  String get compressReferenceImagesDesc => 'Re-encode images over 3MB to JPEG';

  @override
  String get taskSubmitted => 'Task submitted to queue';

  @override
  String get comparator => 'Comparator';

  @override
  String get compareLayoutSideBySide => 'Side by Side';

  @override
  String get compareLayoutStacked => 'Stacked';

  @override
  String get compareLayoutSlider => 'Slider';

  @override
  String get compareSyncTransform => 'Sync Zoom & Pan';

  @override
  String get comparatorEmptyHint =>
      'Send images from the file browser or a task result, or pick two from the library';

  @override
  String get comparatorPickRaw => 'Choose Before';

  @override
  String get comparatorPickAfter => 'Choose Result';

  @override
  String comparatorZoomSynced(int percent) {
    return 'Zoom $percent% · Synced';
  }

  @override
  String comparatorZoomIndependent(int percent) {
    return 'Zoom $percent% · Independent';
  }

  @override
  String comparatorSizeReduction(String percent) {
    return 'Size reduced $percent';
  }

  @override
  String comparatorSizeIncrease(String percent) {
    return 'Size increased $percent';
  }

  @override
  String get fileSize => 'File Size';

  @override
  String get sendToComparator => 'Send to Comparator';

  @override
  String get sendToComparatorRaw => 'Set as Before (RAW)';

  @override
  String get sendToComparatorAfter => 'Set as After (Result)';

  @override
  String get sendToFirstFrame => 'Set as First Frame (Video)';

  @override
  String get sendToLastFrame => 'Set as Last Frame (Video)';

  @override
  String get sendToVideoReferences => 'Add to Video References';

  @override
  String get sendToSelection => 'Add to Selection';

  @override
  String get sendToOptimizer => 'Send to Prompt Assistant';

  @override
  String get menuQuickMask => 'Mask';

  @override
  String get menuQuickCrop => 'Crop';

  @override
  String get menuQuickAssistant => 'Assistant';

  @override
  String get menuSetAs => 'Set as';

  @override
  String get menuSetAsRaw => 'Before (RAW)';

  @override
  String get menuSetAsAfter => 'After';

  @override
  String get menuSetAsFirstFrame => 'First frame';

  @override
  String get menuSetAsLastFrame => 'Last frame';

  @override
  String get menuFileGroup => 'File';

  @override
  String get menuExportGroup => 'Export';

  @override
  String get selectFromLibrary => 'Select from Library';

  @override
  String get metadataSelectedNone => 'No image metadata selected';

  @override
  String get labelRaw => 'RAW';

  @override
  String get labelAfter => 'AFTER';

  @override
  String get cropAndResize => 'Crop & Resize';

  @override
  String get overwriteSource => 'Overwrite Original';

  @override
  String get overwriteConfirmTitle => 'Overwrite Original File?';

  @override
  String get overwriteConfirmMessage =>
      'This action will permanently replace the original file. Are you sure?';

  @override
  String get overwriteConfirmSaveCopyInstead => 'Save Copy Instead';

  @override
  String get overwriteConfirmSubtitle => 'This action cannot be undone.';

  @override
  String get overwriteConfirmKeepOriginalHint => 'To keep the original, use Save Copy instead.';

  @override
  String overwriteUnsupportedFormat(String format) {
    return 'Cannot overwrite a $format file — this format can be opened but not written. Use Save Copy instead.';
  }

  @override
  String get saveToTempSuccess => 'Image saved to temporary workspace';

  @override
  String get overwriteSuccess => 'Original file updated';

  @override
  String get custom => 'Custom';

  @override
  String get cropResizeFreeRatio => 'Free';

  @override
  String get resize => 'Resize';

  @override
  String get maintainAspectRatio => 'Maintain Aspect Ratio';

  @override
  String get width => 'Width';

  @override
  String get height => 'Height';

  @override
  String get sampling => 'Sampling';

  @override
  String get reset => 'Reset';

  @override
  String cropResizeOriginalInfo(int width, int height, String size) {
    return 'Original $width×$height · $size';
  }

  @override
  String cropResizeCanvasLabel(String name) {
    return '$name (Original Preview)';
  }

  @override
  String get cropResizeCropOnly => 'Crop';

  @override
  String cropResizeCropAndScale(int percent) {
    return 'Crop + Scale $percent%';
  }

  @override
  String get cropResizeOutputPreview => 'Output Preview';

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
    return 'Copy will save to $path';
  }

  @override
  String get cropResizeTempWorkspaceLabel => 'Temporary Workspace';

  @override
  String get saveCopy => 'Save Copy';

  @override
  String get cropResizeSaveDestinationHint => 'to Workspace';

  @override
  String get cropResizeResample => 'Resample';

  @override
  String get fitToWindow => 'Fit to Window';

  @override
  String get drawMask => 'Draw Mask';

  @override
  String get maskEditor => 'Mask Editor';

  @override
  String get brushSize => 'Brush Size';

  @override
  String get maskColor => 'Mask Color';

  @override
  String get maskOpacity => 'Mask Opacity';

  @override
  String get undo => 'Undo';

  @override
  String get saveToTemp => 'Save to Workspace';

  @override
  String get binaryMode => 'Binary Mode';

  @override
  String maskSourceCaption(int width, int height) {
    return 'Mask $width×$height';
  }

  @override
  String maskBrushBadge(String color, int size) {
    return '$color brush · $size px';
  }

  @override
  String get maskOutputLabel => 'Output';

  @override
  String maskOutputSummary(int width, int height) {
    return 'Mask $width×$height · PNG (black & white)';
  }

  @override
  String maskCompositeOutputSummary(int width, int height) {
    return 'Composite $width×$height · PNG';
  }

  @override
  String maskWillSaveTo(String path) {
    return 'Mask will save to $path';
  }

  @override
  String get maskSaveComposite => 'Save Composite';

  @override
  String get maskSaveMask => 'Save Mask';

  @override
  String get maskSaved => 'Mask saved to workspace';

  @override
  String maskSaveError(String error) {
    return 'Error saving mask: $error';
  }

  @override
  String get promptOptimizer => 'Prompt Assistant';

  @override
  String get refinerModel => 'Refiner Model';

  @override
  String get systemPrompt => 'System Prompt';

  @override
  String get roughPrompt => 'Rough Prompt / Ideas';

  @override
  String get applyToWorkbench => 'Apply to Workbench';

  @override
  String get promptApplied => 'Prompt applied to workbench';

  @override
  String refineFailed(String error) {
    return 'Refine failed: $error';
  }

  @override
  String get optChatHint => 'Describe your idea or paste a rough prompt...';

  @override
  String get optSend => 'Send';

  @override
  String get optNewSession => 'New Conversation';

  @override
  String get optGeneratedImage => 'Assistant-generated image';

  @override
  String get optGeneratedImageUnavailable => 'The generated image could not be opened.';

  @override
  String get optGeneratedImageUnsaved => 'This image could not be saved to the conversation.';

  @override
  String get optToolListImages => 'Checked the reference image list';

  @override
  String optToolViewImage(String name) {
    return 'Viewed reference image: $name';
  }

  @override
  String get optPromptTitle => 'Optimized Prompt';

  @override
  String get optCopy => 'Copy';

  @override
  String get optPromptCopied => 'Prompt copied to clipboard';

  @override
  String get optViewed => 'Viewed by AI';

  @override
  String get optRemoveImage => 'Remove image';

  @override
  String get optEmptyImagesHint =>
      'Right-click an image in the gallery and choose \"Send to Prompt Assistant\" to add it here.';

  @override
  String get referenceImages => 'Reference Images';

  @override
  String get firstFrame => 'First Frame';

  @override
  String get lastFrame => 'Last Frame';

  @override
  String get generateVideo => 'Generate Video';

  @override
  String get frames => 'Frames';

  @override
  String get videoResolution => 'Video Resolution';

  @override
  String get videoAspectRatio => 'Video Aspect Ratio';

  @override
  String get videoSeconds => 'Duration';

  @override
  String get videoQualityStandard => 'Standard';

  @override
  String get videoQualityHigh => 'High';

  @override
  String get openInSystemPlayer => 'Open in System Player';

  @override
  String get dropVideoReferenceHere => 'Drop images here for style/content reference';

  @override
  String get executionLogs => 'EXECUTION LOGS';

  @override
  String get saveToPhotos => 'Save to Photos';

  @override
  String get saveToGallery => 'Save to Gallery';

  @override
  String get savedToPhotos => 'Saved to Photos';

  @override
  String saveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String get iosSandboxActive => 'iOS Sandbox Active';

  @override
  String get iosSandboxDesc =>
      'On iOS, please use the \'Import from Gallery\' button in the top toolbar to add images to your Temporary Workspace.';

  @override
  String get mobileSandboxActive => 'Mobile Storage Restriction';

  @override
  String get mobileSandboxDesc =>
      'On mobile devices, direct folder access may be limited by the OS. It is recommended to use the \'Import from Gallery\' button in the top toolbar.';

  @override
  String get tapToPick => 'Tap to Pick';

  @override
  String get goToGallery => 'Go to Gallery';

  @override
  String get binaryModeActive => 'Binary mode active — background hidden for clean mask export';

  @override
  String get imageSizeAuto => 'Auto';

  @override
  String get imageSizeCustom => 'Custom';

  @override
  String get imageSizeRatio => 'Ratio';

  @override
  String get imageSizeLongEdge => 'Long edge';

  @override
  String get imageSizeWidth => 'Width';

  @override
  String get imageSizeHeight => 'Height';

  @override
  String get safetySettings => 'Gemini safety filters';

  @override
  String get safetySettingsDesc =>
      'Only supported Gemini interfaces use these thresholds (strict → permissive); Veo/Imagen do not. Other services use their own policies, whose filtering this app cannot verify. Existing saved choices are shown below.';

  @override
  String get safetyCategoryHarassment => 'Harassment';

  @override
  String get safetyCategoryHateSpeech => 'Hate speech';

  @override
  String get safetyCategorySexuallyExplicit => 'Sexually explicit';

  @override
  String get safetyCategoryDangerousContent => 'Dangerous content';

  @override
  String get safetyThresholdBlockLowAndAbove => 'Block most';

  @override
  String get safetyThresholdBlockMediumAndAbove => 'Block some';

  @override
  String get safetyThresholdBlockOnlyHigh => 'Block few';

  @override
  String get safetyThresholdBlockNone => 'Block none';

  @override
  String get safetyThresholdOff => 'Filter off';

  @override
  String get optModeSystemPrompt => 'Task preset';

  @override
  String get optModeKnowledge => 'Knowledge Base';

  @override
  String get knowledgeBase => 'Knowledge Base';

  @override
  String get optKbNotConfigured =>
      'Knowledge base is not configured or invalid — choose its folder in Settings first.';

  @override
  String get optToolListKnowledge => 'Browsed knowledge base files';

  @override
  String optToolReadKnowledge(String name) {
    return 'Read knowledge: $name';
  }

  @override
  String get optHistory => 'Conversation History';

  @override
  String get optNoHistory => 'No saved conversations yet';

  @override
  String get optDeleteSessionConfirm => 'Delete this conversation permanently?';

  @override
  String get optKbEntryTooLarge =>
      'The knowledge base\'s README.md takes up a large share of this model\'s context window. It is re-sent with every request and summarizing cannot shrink it — trim it, or pick a model with a larger window.';

  @override
  String get optCompactedNotice =>
      'Earlier messages were compacted into a summary to save context.';

  @override
  String get optRoundLimitNotice =>
      'The assistant hit its step limit for this message before giving a final answer. Send a follow-up such as “continue” to let it carry on.';

  @override
  String get optTruncatedTail => 'The reply was cut at the output limit';

  @override
  String get optOpenModelSettings => 'Adjust max output in model settings';

  @override
  String get optTruncatedTitle => 'The delivery was cut at the output limit';

  @override
  String get optTruncatedBody =>
      'Two replies in a row hit the model\'s output-token limit while delivering, so this turn stopped and no half-finished tool call was run. Raise the model\'s Max Output in its settings — one Prompt Assistant delivery runs 6–8k tokens, and thinking shares the cap.';

  @override
  String get optAdjustOutputCap => 'Adjust max output';

  @override
  String get optKbDistillRequested =>
      'Requested: distill this session\'s lessons into the knowledge base.';

  @override
  String get optResultFeedbackAction => 'Feedback to assistant';

  @override
  String get optResultFeedbackChatLabel => 'Result feedback';

  @override
  String get optResultFeedbackHint => 'What about this image misses the mark?';

  @override
  String get optFeedbackSatisfied => 'Satisfied';

  @override
  String get optFeedbackUnsatisfied => 'Not satisfied';

  @override
  String get optFeedbackReasonPromptMismatch => 'Doesn\'t match the prompt';

  @override
  String get optFeedbackReasonComposition => 'Composition';

  @override
  String get optFeedbackReasonColorLight => 'Color / lighting';

  @override
  String get optFeedbackReasonDetail => 'Broken details';

  @override
  String get optFeedbackReasonStyle => 'Style drift';

  @override
  String get optFeedbackHintSatisfied =>
      'What worked? Note it and the assistant keeps it next time (optional)';

  @override
  String get optFeedbackHintUnsatisfied =>
      'What missed the mark? The more specific the better (optional)';

  @override
  String get optFeedbackRunPromptLabel => 'Prompt for this run';

  @override
  String get optFeedbackFooterNote =>
      'Saved to this prompt\'s run record; the assistant reads it when revising';

  @override
  String get optSendFeedback => 'Send feedback';

  @override
  String optFeedbackSendShortcut(String modifier) {
    return '${modifier}Enter to send';
  }

  @override
  String optFeedbackRunToday(String time) {
    return 'Today $time';
  }

  @override
  String get optResultFeedbackSent => 'Feedback sent to the assistant';

  @override
  String get optDistillAction => 'Distill session lessons';

  @override
  String get optDistillDisabledTooltip =>
      'No prompt versions in this session yet — let the assistant optimize once first';

  @override
  String optDistillCounts(int versions, int feedbacks) {
    return '$versions versions · $feedbacks feedback';
  }

  @override
  String get optDistillAlreadyPending => 'A distill request is already waiting to run.';

  @override
  String get optResultImages => 'Results';

  @override
  String get optResultNoFeedback => 'No feedback yet';

  @override
  String get optDistillDoneTitle => 'Lessons written to the knowledge base';

  @override
  String get optSaveFinalPrompt => 'Save final prompt to library';

  @override
  String get optTimelineTitle => 'Iteration timeline';

  @override
  String optTimelineCount(int count) {
    return '$count versions';
  }

  @override
  String get optFeedbackShort => 'Feedback';

  @override
  String get optPromptVersionLabel => 'Prompt';

  @override
  String get optImageMissing =>
      'Some reference images of this conversation no longer exist — re-add them to continue using them.';

  @override
  String get optRetry => 'Retry';

  @override
  String get optModeKnowledgeEdit => 'Maintain';

  @override
  String optToolWriteKnowledge(String name) {
    return 'Proposed knowledge update: $name';
  }

  @override
  String get kbEditProposedCreate => 'New file';

  @override
  String get kbEditProposedUpdate => 'Update file';

  @override
  String kbEditScopeReplace(String heading) {
    return 'Replaces section $heading';
  }

  @override
  String kbEditScopeAppend(String heading) {
    return 'Appends to section $heading';
  }

  @override
  String get kbEditScopeAppendEnd => 'Appends to the end of the file';

  @override
  String get kbEditApply => 'Write file';

  @override
  String get kbEditReject => 'Discard';

  @override
  String get kbEditApplied => 'Written to disk';

  @override
  String get kbEditRejected => 'Discarded';

  @override
  String get kbEditFailedShort => 'Write failed';

  @override
  String kbEditShow(int chars) {
    return 'Show content ($chars chars)';
  }

  @override
  String get kbEditHide => 'Hide content';

  @override
  String kbEditShrinkWarning(int oldChars, int newChars) {
    return 'The new content is much shorter than the current file ($oldChars → $newChars chars). Check it is complete before writing.';
  }

  @override
  String kbEditFailed(String error) {
    return 'Write failed: $error';
  }

  @override
  String kbScaffoldAlreadyInit(String name) {
    return 'Already initialized — this folder has a $name and will not be touched.';
  }

  @override
  String get kbScaffoldCreate => 'Initialize knowledge base';

  @override
  String kbScaffoldConfirm(String path) {
    return 'Initialize $path as a knowledge base? Sample rule files will be created there.';
  }

  @override
  String kbScaffoldDone(int created) {
    return 'Knowledge base initialized: $created file(s) created.';
  }

  @override
  String kbScaffoldFailed(String error) {
    return 'Could not create the knowledge base: $error';
  }

  @override
  String get optAskUserTitle => 'The assistant has a question';

  @override
  String get optAskUserMultiHint => 'Select all that apply';

  @override
  String get optAskUserOtherHint => 'Other / add details...';

  @override
  String get optAskUserConfirm => 'Send answers';

  @override
  String get optAskUserAnswered => 'Answered';

  @override
  String get optAskUserDismissed => 'Continued in chat';

  @override
  String optAgentSteps(int count) {
    return 'Agent process · $count steps';
  }

  @override
  String optAgentStepsImages(int count) {
    return 'viewed $count reference images';
  }

  @override
  String optAgentStepsDocs(int count) {
    return 'read $count documents';
  }

  @override
  String optAgentStepsExpand(int count) {
    return 'Show all $count steps';
  }

  @override
  String get optAgentStepsCollapse => 'Collapse steps';

  @override
  String get optPromptExpand => 'Show full text';

  @override
  String get optPromptCollapse => 'Collapse';

  @override
  String get optKbReady => 'Ready';

  @override
  String optKbTreeStats(int files, int dirs) {
    return '$files documents · $dirs folders';
  }

  @override
  String optKbContentUpdated(String time) {
    return 'Content updated $time';
  }

  @override
  String get optKbRescan => 'Rescan';

  @override
  String get optKbCitedThisRound => 'Cited this round';

  @override
  String optKbCitedAll(int count) {
    return 'All $count';
  }

  @override
  String get optKbCitedNone => 'Nothing cited yet';

  @override
  String get optCtxTitle => 'Context usage';

  @override
  String get optCtxSystemPrompt => 'System prompt';

  @override
  String get optCtxTools => 'Tool definitions';

  @override
  String get optCtxHistory => 'Conversation';

  @override
  String get optCtxRemaining => 'Remaining';

  @override
  String get optCtxWindowUnknown => 'Window not set';

  @override
  String get optCtxWindowUnlimited => 'Unlimited';

  @override
  String get optCtxWindowAssumed =>
      'This model has no context window set — measured against the default assumption.';

  @override
  String optAttachedImages(int count) {
    return '$count reference images sent with the message';
  }

  @override
  String get optSendHint => 'Enter to send · Shift+Enter for a new line';

  @override
  String get optRefNumberingHint =>
      'Numbers match the filenames cited in the prompt; the agent can view these images.';

  @override
  String get optRefReorderHint =>
      'Drag a card to reorder. The numbers are the order the assistant receives, and the ones the prompt cites.';

  @override
  String get optRefReorderHintTouch =>
      'Long-press a card, then drag to reorder. The numbers are the order the assistant receives.';

  @override
  String get optRefReorderLocked => 'The assistant is replying — reorder once it finishes.';

  @override
  String get optRunning => 'Running';

  @override
  String optRunningStep(int count) {
    return 'Running · step $count';
  }

  @override
  String get optAgentStepsRunning => 'Agent process · running';

  @override
  String get optAgentStepWorking => 'Working on the next step...';

  @override
  String optAgentStepStreaming(int count) {
    return 'Model is writing... $count chars received';
  }

  @override
  String optElapsedSeconds(int seconds) {
    return '${seconds}s elapsed';
  }

  @override
  String optElapsedMinutes(int minutes, int seconds) {
    return '${minutes}m ${seconds}s elapsed';
  }

  @override
  String get optChatBusyHint => 'The agent is working — you can type again when it finishes...';

  @override
  String get optAbort => 'Stop';

  @override
  String get optAbortHint => 'Esc to stop';

  @override
  String get optKbSearching => 'Reading';

  @override
  String get optKbCitedRunning => 'in progress';

  @override
  String get optSysPromptPick => 'Choose a task preset';

  @override
  String get optSysPromptSearch => 'Search presets…';

  @override
  String get optSysPromptUnsaved => 'Unsaved';

  @override
  String get optSysPromptSave => 'Save';

  @override
  String get optSysPromptReset => 'Reset';

  @override
  String get optSysPromptSaved => 'Preset saved';

  @override
  String get optSysPromptHint => 'Write the instructions the assistant should follow...';

  @override
  String optSysPromptChars(int count) {
    return '$count characters';
  }

  @override
  String optSysPromptTokens(String tokens) {
    return '~$tokens tokens';
  }

  @override
  String get optSysPromptNoKb =>
      'This mode does not read the knowledge base. The assistant still views reference images and may ask you questions.';

  @override
  String get kbEditNoChange => 'This proposal changes nothing in the file.';

  @override
  String get kbEditPendingTitle => 'Pending changes';

  @override
  String get kbEditWriteAll => 'Write all';

  @override
  String get kbEditDiscardAll => 'Discard all';

  @override
  String kbEditConfirmAll(int count) {
    return 'Write $count changes';
  }

  @override
  String optKbDocCount(int count) {
    return '$count docs';
  }

  @override
  String get optKbSearchDocs => 'Search documents...';

  @override
  String get optKbTreeEmpty => 'This knowledge base has no documents yet';

  @override
  String get optKbTreeScanFailed => 'Could not read the knowledge-base folder';

  @override
  String get optKbTreeNoMatch => 'No document matches that';

  @override
  String get optKbTreeChanged => 'edited';

  @override
  String get optKbTreeAdded => 'new';

  @override
  String optKbTreePending(int count) {
    return '$count changes awaiting confirmation';
  }

  @override
  String get kbWritePolicyTitle => 'Write permissions';

  @override
  String get kbWriteAllow => 'Let the agent write to the knowledge base';

  @override
  String get kbWriteConfirmEach => 'Confirm each write';

  @override
  String get kbWriteBackup => 'Keep a .bak copy before overwriting';

  @override
  String get kbWriteNoConfirmWarning =>
      'With confirmation off, what the agent drafts is written to your files without you reading it first.';

  @override
  String get wbToolComparatorShort => 'Compare';

  @override
  String get wbToolMaskShort => 'Mask';

  @override
  String get wbToolCropShort => 'Crop';

  @override
  String get wbToolAssistantShort => 'Assistant';

  @override
  String get wbToolGalleryShort => 'Gallery';

  @override
  String get galleryViewWorkspace => 'Workspace';

  @override
  String get galleryViewSourcesShort => 'Sources';

  @override
  String get galleryViewResultsShort => 'Results';

  @override
  String get galleryDropTitle => 'Drop images here…';

  @override
  String get galleryEmptyWorkspaceTitle => 'Drop files here';

  @override
  String get galleryEmptyWorkspaceDesc =>
      'Drag images or videos in to add them to the temporary workspace';

  @override
  String get galleryEmptySourceDesc => 'This source has no supported images';

  @override
  String get galleryScanning => 'Scanning files…';

  @override
  String get wbGenerationConfig => 'Generation settings';

  @override
  String get selectionSendToAssistant => 'Send to assistant';

  @override
  String shareCount(int count) {
    return 'Share ($count)';
  }

  @override
  String get selectionReorderHint => 'Drag to reorder · the number is the order sent to the model';

  @override
  String get videoPlay => 'Play';

  @override
  String get videoPause => 'Pause';

  @override
  String get videoMute => 'Mute';

  @override
  String get videoUnmute => 'Unmute';

  @override
  String get videoRetry => 'Retry';

  @override
  String get videoPlaybackFailed => 'Can\'t play';

  @override
  String videoPlaybackFailedReason(String name) {
    return 'File missing or encoding not supported: $name';
  }

  @override
  String get videoFrameOptional => 'Optional';

  @override
  String get videoDropOrPick => 'Drop or click to pick';

  @override
  String videoReferenceDropMax(int count) {
    return 'Drop reference images (max $count)';
  }

  @override
  String get optErrorTitle => 'The request failed';

  @override
  String get optNotViewed => 'Not viewed yet';

  @override
  String get optTimelineCurrent => 'current';

  @override
  String get optKbPathInvalidDesc => 'The path is no longer valid or can\'t be accessed';

  @override
  String optKbEntryMissingShort(String file) {
    return 'Missing $file';
  }

  @override
  String get optKbNotConfiguredShort => 'Not configured';

  @override
  String get cropEmptyDesc => 'Pick an image in the gallery first';

  @override
  String get maskEmptyDesc => 'A mask is painted over an image';

  @override
  String get maskLoadFailedDesc => 'The file may have been moved or deleted';

  @override
  String layerCanvasTitle(String name) {
    return 'Layers · $name';
  }

  @override
  String layerCanvasSubtitle(int width, int height, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layers',
      one: '1 layer',
    );
    return 'Base $width×$height · $_temp0';
  }

  @override
  String layerCanvasSubtitleShort(int width, int height, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layers',
      one: '1 layer',
    );
    return '$width×$height · $_temp0';
  }

  @override
  String get layerShowBounds => 'Show bounds';

  @override
  String get layerFit => 'Fit';

  @override
  String get layerExport => 'Export composite';

  @override
  String get layerListLabel => 'Layers';

  @override
  String layerListCount(int count) {
    return '$count + base';
  }

  @override
  String get layerBase => 'Base';

  @override
  String get layerShowAll => 'Show all';

  @override
  String get layerShow => 'Show layer';

  @override
  String get layerHide => 'Hide layer';

  @override
  String layerPosition(int x, int y) {
    return 'Position $x, $y';
  }

  @override
  String layerSize(int width, int height) {
    return 'Size $width×$height';
  }

  @override
  String layerOrdinal(int index) {
    return 'Layer $index';
  }

  @override
  String layerUnnamed(int index) {
    return 'Layer $index';
  }

  @override
  String get layerOpenThis => 'Open this layer';

  @override
  String get layerExported => 'Composite exported';

  @override
  String layerExportFailed(String error) {
    return 'Could not export the composite: $error';
  }

  @override
  String get layerSetUnavailable => 'The files of this layer set are no longer there';

  @override
  String get menuOpenLayers => 'Open layers';

  @override
  String menuLayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layers',
      one: '1 layer',
    );
    return '$_temp0';
  }

  @override
  String get imageSizeTitle => 'Image size';

  @override
  String get imageSizeNotSet => 'Not set';

  @override
  String get imageSizeHintGpt => 'Model decides';

  @override
  String imageSizeHintQwenShort(String tier) {
    return 'Follows the input · $tier';
  }

  @override
  String imageSizeHintQwen(String size, String tier) {
    return 'Text-to-image renders $size; an edit follows the input image\'s ratio, scaled to the $tier area';
  }

  @override
  String imageSizeHintWan(String tier) {
    return 'Sends $tier';
  }

  @override
  String imageSizeKeywordHint(String ratio) {
    return '$ratio · sent as keyword';
  }

  @override
  String get imageSizeTierSection => 'Size';

  @override
  String get imageSizeTierAreaTarget => 'area target · not a keyword';

  @override
  String imageSizeSnapped(int step, String old, String value) {
    return 'Snapped to multiples of $step: $old → $value';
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
    return '$old at $ratio is $mp MP, over the $max MP limit; stepped down the $step grid to $value';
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
    return '$old at $ratio is $mp MP, under the $min MP floor; stepped up the $step grid to $value';
  }

  @override
  String imageSizeNoSolution(String limit) {
    return 'Aspect ratio over $limit: no size works on this model';
  }

  @override
  String imageSizeRatioOverLimit(String ratio, String limit) {
    return 'Aspect ratio $ratio is over $limit';
  }

  @override
  String get imageSizeOutOfRange => 'This size is outside what the model accepts';

  @override
  String imageSizeFixTo(String value) {
    return 'Use $value';
  }

  @override
  String imageSizeNotWrittenBack(String value) {
    return 'Not applied; closing keeps the last valid size, $value';
  }

  @override
  String get imageSizeTypingHint => 'Typing · checked on blur or Enter';

  @override
  String get imageSizeSwap => 'Swap width and height';

  @override
  String imageSizeFellBack(String value, String model, String sentinel) {
    return '$value is not valid on $model; back to “$sentinel”';
  }

  @override
  String imageSizeBillingTier(String tier) {
    return 'Billed $tier';
  }

  @override
  String imageSizeBillingCrossed(String tier, String area, String next) {
    return 'Over the $tier area ($area); this one is billed at $next · per-spec billing';
  }

  @override
  String get imageSizeRulesAllPass => 'All pass';

  @override
  String get imageSizeRulesPending => 'Pending';

  @override
  String get imageSizeRuleFails => 'fails';

  @override
  String imageSizeRuleMaxEdgeShort(int max) {
    return 'long edge ≤ $max';
  }

  @override
  String imageSizeRuleMinEdgeShort(int min) {
    return 'short edge ≥ $min';
  }

  @override
  String imageSizeAreaRef(int edge) {
    return 'Area ref $edge²';
  }

  @override
  String get imageSizeRecommendTable => 'Recommended sizes';

  @override
  String get imageSizeRecommendCorner => 'Ratio \\ tier';

  @override
  String get imageSizeRecommendHint =>
      'A cell sets both axes at once. The 1:1 row sends the tier keyword; the others send pixels.';

  @override
  String get imageSizeLockRatio => 'Lock ratio';

  @override
  String get imageSizeFooter => 'Applies live · Esc reverts · Enter closes';

  @override
  String get imageSizeFooterBlocked => 'Esc reverts';

  @override
  String get imageSizeFooterTyping => 'Enter settles';

  @override
  String get imageSizeDone => 'Done';

  @override
  String get imageSizeRatioDerived => 'derived · follows width and height';

  @override
  String get imageSizeRatioAccepted => 'custom · accepted';

  @override
  String get optModeKnowledgeWrite => 'Write prompts';

  @override
  String get optModeUseFor => 'Use it to';

  @override
  String optModeBadge(String basis, String detail) {
    return '$basis · $detail';
  }

  @override
  String get optPresetBuiltinName => 'General refine';

  @override
  String get optModeLocked => 'Assistant is replying · mode locked';

  @override
  String optModeSwitchTitle(String mode) {
    return 'Switch to “$mode”?';
  }

  @override
  String get optModeSwitchBody =>
      'Task-preset and knowledge-base conversations can’t continue one another, so switching starts a new conversation. The current one is saved — come back to it any time from Conversation History.';

  @override
  String get optModeSwitchStart => 'Start new conversation';

  @override
  String get optPresetCustom => 'Custom instructions';

  @override
  String get optPresetBuiltinBadge => 'Built-in';

  @override
  String get optPresetBuiltinDesc =>
      'No special instructions: turns a rough idea into a ready-to-use image or video prompt.';

  @override
  String get optPresetBuiltinLocked => 'Built-in instructions can’t be edited';

  @override
  String get optPresetSaveAs => 'Save as preset…';

  @override
  String get optPresetEditInstructions => 'View / edit instructions';

  @override
  String get optPresetViewInstructions => 'View instructions';

  @override
  String get optPresetManage => 'Manage presets in the prompt library';

  @override
  String get optPresetDiscardTitle => 'Discard unsaved changes?';

  @override
  String optPresetDiscardBody(String name) {
    return 'The instructions of “$name” have unsaved edits. Switching presets will lose them.';
  }

  @override
  String get optPresetDiscardAction => 'Discard changes';

  @override
  String get optEmptyPresetTitle => 'What are we doing this time?';

  @override
  String get optEmptyPresetSub =>
      'Pick a task preset, then send the assistant your idea. It looks at reference images when it needs to, and you can keep refining over several turns.';

  @override
  String optEmptyPresetAll(int count) {
    return 'All $count presets…';
  }

  @override
  String get optEmptyPresetCreate => 'Create a preset in the prompt library';

  @override
  String get optEmptyKbTitle => 'Prompts written by your knowledge base';

  @override
  String get optEmptyKbSub =>
      'The assistant reads the knowledge base’s file map first, then opens only the rule documents this request needs.';

  @override
  String get optEmptyKbExample1 => 'Following the knowledge base’s rules, write me a prompt for: ';

  @override
  String get optEmptyKbExample2 =>
      'Check this prompt against the knowledge base and tell me what breaks the rules: ';

  @override
  String get optEmptyKbExample3 =>
      'Look at the person in the reference images and write a complete prompt using the knowledge base’s template.';

  @override
  String get optEmptyKbEditTitle => 'Maintain your knowledge base';

  @override
  String get optEmptyKbEditSub =>
      'Tell the assistant what to add or change. Every edit is shown to you as a diff first and written only after you confirm.';

  @override
  String get optEmptyKbEditExample1 =>
      'Add a document that records how to write this kind of shot: ';

  @override
  String get optEmptyKbEditExample2 =>
      'Check the knowledge base for rules that contradict each other.';

  @override
  String get optEmptyKbEditExample3 =>
      'Bring the file map in the entry file in line with the actual folders.';

  @override
  String get optLeftDocs => 'Documents';

  @override
  String optLeftRefs(int count) {
    return 'References · $count';
  }

  @override
  String get optKbUseMaintainNotice =>
      'Switched to “Maintain” · the assistant can now propose knowledge-base edits';

  @override
  String get optKbUseWriteNotice =>
      'Switched to “Write prompts” · the assistant no longer proposes knowledge-base edits';

  @override
  String get optPresetOutputPromptValue => 'Prompt · delivered as a card';

  @override
  String get optPresetOutputAnalysisValue => 'Analysis text · answered in the chat';

  @override
  String get optEmptyAnalysisTitle => 'What should it look at?';

  @override
  String get optEmptyAnalysisSub =>
      'Say which reference images to look at and what to pull out. The assistant answers directly, in the structure this preset lays down.';

  @override
  String get optEmptyAnalysisExample1 => 'Tell me what is in reference image 1';

  @override
  String get optEmptyAnalysisExample2 =>
      'Using reference images 1 and 2, describe how the garment is constructed';

  @override
  String get optEmptyAnalysisExample3 => 'Beyond the images, here is what else you should know: ';

  @override
  String get optChatHintAnalysis => 'Say which image to look at and what to pull out…';

  @override
  String optResultMeta(int count) {
    return '$count chars · Markdown';
  }

  @override
  String get optImagesNotOfferedTitle => 'This model cannot see images';

  @override
  String optImagesNotOfferedBody(int count) {
    return '$count reference image(s) were not given to it; its answers rest on your text alone. Pick a model that accepts images, or check this one\'s image input in its settings.';
  }

  @override
  String get optImagesNotOfferedAction => 'Open model settings';

  @override
  String get generationSettings => 'Generation Settings';

  @override
  String get generationOutputFiles => 'Output files';

  @override
  String get generationExecution => 'Task execution';

  @override
  String get saveGenerationText => 'Save prompt as TXT';

  @override
  String get saveGenerationTextDesc =>
      'Save a matching .txt beside each image or video with the input image filenames and prompt.';

  @override
  String get generationSettingsDesc =>
      'Shared by image and video generation. Changes apply to new tasks; concurrency applies immediately.';

  @override
  String get paramImageThinkingLevel => 'Image thinking';

  @override
  String get imageThinkingMinimal => 'Minimal';

  @override
  String get paramImageBackground => 'Background';

  @override
  String get paramOutputCompression => 'Compression (0–100)';

  @override
  String get imageBackgroundTransparent => 'Transparent';

  @override
  String get imageBackgroundOpaque => 'Opaque';

  @override
  String get generationTransparentJpeg => 'Transparent backgrounds require PNG or WebP.';

  @override
  String get paramPromptExtendMode => 'Prompt enhancement';

  @override
  String get promptExtendDirect => 'Direct';

  @override
  String get promptExtendAgent => 'Agent (text only)';

  @override
  String get generationWanEditSize =>
      'Wan image editing supports up to 2K. Choose 1K, 2K, or dimensions within 2048 × 2048 pixels in area.';

  @override
  String get generationAgentTextOnly =>
      'Agent prompt enhancement supports text-to-image only. Choose Direct for image editing.';

  @override
  String get imageSizeFollowReference => 'Follow reference';

  @override
  String get imageSizeFollowReferenceHint =>
      'Uses the last reference ratio; square without references';

  @override
  String get paramImageComplexity => 'Planning complexity';

  @override
  String get editVideo => 'Edit video';

  @override
  String get extendVideo => 'Extend video';

  @override
  String get sourceVideo => 'Source video';

  @override
  String get dropSourceVideo => 'Drop or choose a source video';

  @override
  String get dropVideosOnly => 'Drop an MP4 or MOV video';

  @override
  String get videoAdditionalReferences => 'Additional references';

  @override
  String get videoAdaptiveHint => 'Adaptive is recommended. A fixed ratio may change the framing.';

  @override
  String videoIntentPrefixHint(String prefix) {
    return 'Automatic prefix: $prefix';
  }

  @override
  String get insertIntentPrefix => 'Insert prefix';

  @override
  String get videoIntentConflict =>
      'Your prompt specifies a different direction. Explicit prompt instructions take precedence.';

  @override
  String get videoBidirectionalHint =>
      'Describe both the scenes before and after the source video.';

  @override
  String videoSmartBudget(String input, String limit) {
    return 'Input ${input}s · Smart output · combined limit ${limit}s';
  }

  @override
  String videoFixedBudget(String input, String output, String limit) {
    return 'Input ${input}s + output ${output}s · limit ${limit}s';
  }

  @override
  String videoExtensionEstimate(String seconds) {
    return 'About ${seconds}s added to the source.';
  }

  @override
  String get videoShortExtension =>
      'Choose Smart or a final duration longer than the source video.';

  @override
  String get menuEditVideo => 'Edit video';

  @override
  String get menuExtendVideo => 'Extend video';

  @override
  String get sendToVideoReferenceClips => 'Add as reference video';

  @override
  String modelDoesNotSupportVideoEdit(String models) {
    return 'Source loaded. Select a model that supports this operation. Your current model was kept. Available: $models';
  }

  @override
  String videoReferenceToken(int number) {
    return 'Video $number';
  }

  @override
  String imageReferenceToken(int number) {
    return 'Image $number';
  }

  @override
  String audioReferenceToken(int number) {
    return 'Audio $number';
  }

  @override
  String get generationRequestOptions => 'Request & transport';

  @override
  String get outputConfigs => 'Output Configs';

  @override
  String outputConfigsEnabledCount(int enabled, int total) {
    return '$enabled/$total on';
  }

  @override
  String get addOutputConfig => 'Add output';

  @override
  String get editOutputConfig => 'Edit output';

  @override
  String get outputConfigDialogSubtitle =>
      'Choose a model and its parameters. Add multiple outputs to compare side by side.';

  @override
  String get outputConfigAlias => 'Label (optional)';

  @override
  String get outputConfigAliasHint => 'e.g. High-res transparent, Fast draft';

  @override
  String get noOutputConfigs => 'No output configs yet';

  @override
  String get noOutputConfigsHint =>
      'Add one or more model configs to generate and compare outputs.';

  @override
  String get outputConfigModelUnavailable =>
      'Model is no longer available. Edit or remove this output.';

  @override
  String get duplicateOutputConfig => 'Duplicate';

  @override
  String get editOutputConfigTooltip => 'Edit output config';

  @override
  String toggleOutputConfigLabel(String name) {
    return 'Toggle $name';
  }

  @override
  String get addOutputConfigFirst => 'Add an output config first';

  @override
  String get enableOutputConfigFirst => 'Enable at least one output';

  @override
  String processPromptOutputs(int count) {
    return 'Process prompt · $count outputs';
  }

  @override
  String processImagesOutputs(int outputs, int images) {
    return 'Generate $outputs outputs ($images images)';
  }

  @override
  String tasksSubmittedCount(int count) {
    return 'Submitted $count tasks to queue';
  }

  @override
  String outputConfigValidationError(String model, String message) {
    return '$model: $message';
  }

  @override
  String gallerySortTooltip(String field, String direction) {
    return 'Sort by: $field ($direction)';
  }

  @override
  String get wbImageProcessing => 'Cutout / Split';

  @override
  String get ipCutout => 'Cutout';

  @override
  String get ipSegment => 'Segment';

  @override
  String get ipLayers => 'Layers';

  @override
  String get ipSources => 'Source images';

  @override
  String get ipPickSource => 'Choose image';

  @override
  String get ipOriginal => 'Original';

  @override
  String get ipResult => 'Result';

  @override
  String get ipBoth => 'Both';

  @override
  String get ipConfig => 'Processing settings';

  @override
  String get ipJumpConfig => 'Processing settings ↓';

  @override
  String get ipSubject => 'Subject to keep';

  @override
  String get ipSubjectHint => 'Describe what to keep';

  @override
  String get ipTargetCount => 'Number of targets';

  @override
  String get ipLayerCount => 'Foreground layers';

  @override
  String ipTargetNumber(int number) {
    return 'Target $number';
  }

  @override
  String ipLayerNumber(int number) {
    return 'Layer $number';
  }

  @override
  String get ipBackground => 'Reconstructed background';

  @override
  String get ipBottomToTop => 'Name foreground layers from bottom to top.';

  @override
  String get ipMark => 'Mark subject';

  @override
  String get ipMarkHint => 'Click the original to mark the subject. Up to eight points.';

  @override
  String get ipNoModel => 'No compatible model';

  @override
  String get ipChooseModel => 'Choose a compatible model';

  @override
  String get ipEmptySource => 'Choose a source image to get started.';

  @override
  String get ipEmptyResult => 'Run processing to preview and save results here.';

  @override
  String get ipMissingTargets => 'Describe each target before running.';

  @override
  String get ipLoadingSource => 'Opening image…';

  @override
  String get ipRun => 'Start processing';

  @override
  String ipRunProgress(int done, int total) {
    return 'Processed $done / $total';
  }

  @override
  String get ipCostHint =>
      'Each output uses one model request. Position and scale are approximate; review before adopting.';

  @override
  String get ipComposite => 'Composite';

  @override
  String get ipSavePng => 'Save PNG';

  @override
  String get ipSaved => 'PNG saved';

  @override
  String get ipRerun => 'Rerun item';

  @override
  String get ipRerunAll => 'Rerun all';

  @override
  String get ipReview => 'Compare versions';

  @override
  String get ipCurrent => 'Current';

  @override
  String get ipCandidate => 'Candidate';

  @override
  String get ipNoCandidate => 'Generate a candidate to compare.';

  @override
  String get ipCorrection => 'Optional correction';

  @override
  String get ipGenerateCandidate => 'Generate candidate';

  @override
  String get ipAdopt => 'Adopt candidate';

  @override
  String get ipReviewScope => 'The current result changes only when you adopt a candidate.';

  @override
  String get ipBadSource =>
      'This image could not be opened. Choose a still image under 24 megapixels.';

  @override
  String get ipBadOutput => 'The model did not return a usable image.';

  @override
  String get ipBadAlpha => 'The returned image does not have the required transparency.';

  @override
  String get ipBadAlignment => 'The returned canvas does not match the original proportions.';

  @override
  String get ipFailed => 'Processing failed. Check the model or try again.';

  @override
  String get ipRetryRemaining => 'Retry failed step and continue';

  @override
  String get ipRestart => 'Start over';

  @override
  String get ipOpenCandidate => 'Review candidate';

  @override
  String get ipDiscardCandidate => 'Discard candidate';

  @override
  String get ipViewWorkspace => 'Open workspace';

  @override
  String get ipRelink => 'Relink original';

  @override
  String get ipSavedSteps => 'Saved steps';

  @override
  String get ipInputChanged =>
      'The original is unavailable or has changed. Relink the same image to continue.';

  @override
  String get ipOutputMissing => 'A saved output is missing.';

  @override
  String get ipBaseChanged =>
      'The current version changed. Generate a new candidate from that version.';

  @override
  String get ipRateLimited => 'The provider rate limit was reached. Try again in a moment.';

  @override
  String get ipRouteChanged => 'Check the original model, route and credentials before continuing.';

  @override
  String get ipAlreadyRunning => 'Processing is already queued for this image and mode.';

  @override
  String get ipResendCost => 'Sending this step again may incur another charge.';

  @override
  String get ipConfirmResend => 'Resend step';

  @override
  String get ipCharacterParts => 'Character parts';

  @override
  String get ipPreset => 'Split preset';

  @override
  String get ipPresetDetailed => 'Detailed (10–12 parts)';

  @override
  String get ipPresetLight => 'Light (4–6 parts)';

  @override
  String get ipImageSize => 'Output resolution';

  @override
  String get ipRemoveBgFirst => 'Isolate background first';

  @override
  String get ipTransparentDetected =>
      'Transparent background detected; pre-isolation skipped by default.';

  @override
  String get ipIncludeTwinTails => 'Twin-tails / long side hair';

  @override
  String get ipIncludeExpressions => 'Closed-eye & open-mouth diffs';

  @override
  String get ipPartsList => 'Parts list';

  @override
  String get ipAddCustomPart => 'Add custom part';

  @override
  String get ipCustomPartDefault => 'Accessory';

  @override
  String get ipPartOptionalTag => 'Optional';

  @override
  String get ipPartCleanSource => 'Clean source';

  @override
  String get ipPartBackHair => 'Back hair';

  @override
  String get ipPartTwinTailL => 'Left twin-tail';

  @override
  String get ipPartTwinTailR => 'Right twin-tail';

  @override
  String get ipPartBody => 'Body / outfit';

  @override
  String get ipPartHeadBase => 'Head base';

  @override
  String get ipPartEyeL => 'Left eye';

  @override
  String get ipPartEyeR => 'Right eye';

  @override
  String get ipPartEyeClosed => 'Closed eyes';

  @override
  String get ipPartEyebrows => 'Eyebrows';

  @override
  String get ipPartMouth => 'Mouth (closed)';

  @override
  String get ipPartMouthOpen => 'Mouth (open)';

  @override
  String get ipPartFrontHair => 'Front hair';

  @override
  String get ipToggleLayerVisibility => 'Toggle layer visibility';

  @override
  String get ipQualityWarning => 'Quality warning';

  @override
  String get ipQualityPassed => 'Quality checks passed';

  @override
  String ipQualityInteriorHole(int percent) {
    return 'Enclosed transparent hole detected (~$percent% of layer area).';
  }

  @override
  String ipQualityAlignmentMismatch(int mae) {
    return 'Visible pixels diverge from the source (RGB MAE $mae).';
  }

  @override
  String get ipQualityAlignmentOutside =>
      'Visible pixels fall mostly outside the source character silhouette.';

  @override
  String get ipQualityPositionDrift =>
      'Part position drifted away from the expected facial region.';

  @override
  String ipQualityLowCoverage(int percent) {
    return 'Composite layers cover only $percent% of the character silhouette.';
  }

  @override
  String get ipGuidedRetry => 'Guided retry';

  @override
  String get ipVisionModel => 'Analysis model (optional)';

  @override
  String get ipNoVisionModel => 'No multimodal chat model';

  @override
  String get ipAnalyzeCharacter => 'Detect features & landmarks';

  @override
  String get ipAnalyzingCharacter => 'Analyzing character…';

  @override
  String get ipLandmarksDetected => 'Landmarks detected; facial position QA enabled.';

  @override
  String get ipAnalysisFallback => 'Could not parse landmarks; using default bust coordinates.';

  @override
  String get ipExportKomaRigBundle => 'Export KomaRig bundle';

  @override
  String ipExportBundleSuccess(int count) {
    return 'Exported $count parts and rig.model.json.';
  }

  @override
  String get ipOpenLayerCanvas => 'Layer canvas';

  @override
  String get ipConcurrency => 'Concurrency';

  @override
  String ipRequestCountConcurrentHint(int count, int concurrency) {
    return 'Will send $count model requests (up to $concurrency in parallel).';
  }

  @override
  String ipRequestCountHint(int count) {
    return 'Will send $count model requests sequentially.';
  }

  @override
  String get workflow => 'Workflow';

  @override
  String get workflowUnsaved => 'Unsaved';

  @override
  String get workflowSave => 'Save';

  @override
  String get workflowSaved => 'Workflow saved';

  @override
  String get workflowRun => 'Run';

  @override
  String get workflowForceRerun => 'Force Full Rerun';

  @override
  String get workflowCancel => 'Cancel';

  @override
  String get workflowContinue => 'Confirm & Continue';

  @override
  String get workflowResume => 'Resume';

  @override
  String get workflowRetryNode => 'Retry Node';

  @override
  String get workflowRunNodeOnly => 'Run Only This Node';

  @override
  String get workflowRunDownstream => 'Run Downstream';

  @override
  String get workflowDeleteNode => 'Delete Node';

  @override
  String get workflowDeleteEdge => 'Disconnect';

  @override
  String get workflowAutoLayout => 'Auto Layout';

  @override
  String get workflowFitView => 'Fit View';

  @override
  String get workflowMinimap => 'Minimap';

  @override
  String get workflowUndo => 'Undo';

  @override
  String get workflowRedo => 'Redo';

  @override
  String get workflowExportJson => 'Export JSON';

  @override
  String get workflowImportJson => 'Import JSON';

  @override
  String get workflowExportedNotice => 'Sanitized workflow JSON copied to clipboard';

  @override
  String get workflowImportedNotice => 'Workflow imported';

  @override
  String workflowImportFailed(String error) {
    return 'Failed to import workflow: $error';
  }

  @override
  String get workflowTabNodes => 'Nodes';

  @override
  String get workflowTabAssets => 'Assets';

  @override
  String get workflowTabTemplates => 'Templates';

  @override
  String get workflowSavedWorkflows => 'Saved Workflows';

  @override
  String get workflowNewFromTemplate => 'New from Template';

  @override
  String get workflowTemplateCosplay => 'Cosplay Dual Synthesis';

  @override
  String get workflowTemplateCosplayDesc =>
      'Portrait + costume refs -> LLM review -> dual image models -> compare.';

  @override
  String get workflowTemplateBenchmark => 'Multi-Model Benchmark';

  @override
  String get workflowTemplateBenchmarkDesc =>
      'One instruction -> LLM prompt -> parallel model comparison.';

  @override
  String get workflowTemplateBlank => 'Blank Workflow';

  @override
  String get workflowTemplateBlankDesc => 'Start from an empty DAG canvas.';

  @override
  String get workflowEmptyTitle => 'No Nodes Yet';

  @override
  String get workflowEmptyDesc => 'Add nodes from the palette or load a starter template.';

  @override
  String get workflowNodeImageInput => 'Image Input';

  @override
  String get workflowNodeTextInput => 'Text Input';

  @override
  String get workflowNodeLlmPrompt => 'LLM Prompt';

  @override
  String get workflowNodeImageGenerate => 'Image Generate';

  @override
  String get workflowNodeOutputPreview => 'Output Preview';

  @override
  String get workflowPortImage => 'Image';

  @override
  String get workflowPortImageList => 'Images';

  @override
  String get workflowPortText => 'Text';

  @override
  String get workflowPortVideo => 'Video';

  @override
  String get workflowPortAudio => 'Audio';

  @override
  String get workflowPortIncompatible => 'Port types are incompatible';

  @override
  String get workflowPortCycleError => 'Cyclic connection is not allowed';

  @override
  String get workflowPortConnected => 'Connected';

  @override
  String get workflowBindUpstream => 'Add Upstream Input';

  @override
  String get workflowNoUpstreamCandidates => 'No compatible upstream nodes';

  @override
  String get workflowUpstreamBindings => 'Upstream Bindings';

  @override
  String get workflowStatusIdle => 'Idle';

  @override
  String get workflowStatusQueued => 'Queued';

  @override
  String get workflowStatusRunning => 'Running';

  @override
  String get workflowStatusPausedForReview => 'Review Needed';

  @override
  String get workflowStatusCached => 'Cached · 0ms';

  @override
  String get workflowStatusCompleted => 'Done';

  @override
  String get workflowStatusFailed => 'Failed';

  @override
  String get workflowStatusCancelled => 'Cancelled';

  @override
  String get workflowDirtyBadge => 'Outdated';

  @override
  String get workflowPickImage => 'Pick Image';

  @override
  String get workflowUseFromGallery => 'Gallery Assets';

  @override
  String get workflowRoleLabel => 'Role Tag';

  @override
  String get workflowRoleCharacter => 'Character';

  @override
  String get workflowRoleCostume => 'Costume / Scene';

  @override
  String get workflowInstruction => 'Instruction';

  @override
  String get workflowLoadFromLibrary => 'Load from Prompt Library';

  @override
  String get workflowLlmMode => 'Mode';

  @override
  String get workflowLlmModeDirect => 'Direct';

  @override
  String get workflowLlmModeAgent => 'Agent';

  @override
  String get workflowSystemPrompt => 'System Prompt';

  @override
  String get workflowUseKnowledgeBase => 'Use Knowledge Base';

  @override
  String get workflowPauseForReview => 'Pause for Review';

  @override
  String get workflowPauseBanner => 'Paused for review before downstream generation.';

  @override
  String get workflowLockOverride => 'Lock Manual Override';

  @override
  String get workflowGeneratedPrompt => 'Generated Prompt';

  @override
  String get workflowModel => 'Model';

  @override
  String get workflowNoModelsHint => 'No compatible models configured.';

  @override
  String get workflowGoToModels => 'Open Models';

  @override
  String get workflowStreaming => 'Streaming';

  @override
  String get workflowAlias => 'Label Alias';

  @override
  String get workflowAutoSaveGallery => 'Send Results to Gallery';

  @override
  String get workflowCompareSideBySide => 'Compare in Workbench';

  @override
  String get workflowOpenFolder => 'Open Folder';

  @override
  String get workflowPreviewResult => 'Preview';

  @override
  String get workflowOverview => 'Overview';

  @override
  String get workflowValidation => 'Validation';

  @override
  String get workflowValidationOk => 'Graph ready to run';

  @override
  String workflowValidationCount(int count) {
    return '$count issue(s)';
  }

  @override
  String get workflowRunHistory => 'Recent Runs';

  @override
  String get workflowNoRunsYet => 'No runs yet.';

  @override
  String workflowNodesCount(int count) {
    return '$count nodes';
  }

  @override
  String workflowEdgesCount(int count) {
    return '$count links';
  }

  @override
  String get workflowPipelineView => 'Pipeline';

  @override
  String get workflowCanvasView => 'Canvas';

  @override
  String workflowWaveLabel(int step) {
    return 'Step $step';
  }

  @override
  String get workflowNodeTitleLabel => 'Title';

  @override
  String get workflowNameLabel => 'Workflow Name';

  @override
  String get workflowDeleteConfirmTitle => 'Delete workflow?';

  @override
  String get workflowDeleteConfirmBody => 'This removes the workflow and its run history.';

  @override
  String get workflowIssueEmpty => 'Workflow has no nodes.';

  @override
  String get workflowIssueCycle => 'Cycle detected in graph.';

  @override
  String get workflowIssueDangling => 'Broken link detected.';

  @override
  String get workflowIssueIncompatible => 'Incompatible port types.';

  @override
  String get workflowIssueMissingPort => 'Required input port is missing.';

  @override
  String get workflowIssueMissingImage => 'No image selected yet.';

  @override
  String get workflowIssueMissingText => 'No instruction text yet.';

  @override
  String get workflowIssueMissingModel => 'Model not configured.';

  @override
  String get workflowIssueMissingChannel => 'Channel not found.';

  @override
  String get workflowIssueMissingRoute => 'Route unavailable.';

  @override
  String get workflowPausedForReview => 'Review needed';

  @override
  String get workflowOpenInCanvas => 'Open in Workflow';

  @override
  String workflowNodesProgress(int done, int total) {
    return '$done/$total nodes';
  }

  @override
  String get workflowDefaultCosplayInstruction =>
      'Blend the character portrait from Image 1 into the costume and lighting of Image 2 while keeping facial identity, natural skin texture, and authentic fabric detail.';

  @override
  String get workflowDefaultBenchmarkInstruction =>
      'A cinematic portrait in warm golden-hour lighting with shallow depth of field and natural film grain.';

  @override
  String get workflowNodeImageMux => 'Image Organizer';

  @override
  String get workflowNodeImageProcess => 'Image Process';

  @override
  String get workflowTemplateCosplayProcess => 'Cosplay Synthesis + Cutout';

  @override
  String get workflowTemplateCosplayProcessDesc =>
      'Organizer -> LLM review -> generate -> cutout/upscale -> compare.';

  @override
  String get workflowMuxRoleNotes => 'Role Notes';

  @override
  String get workflowMuxRoleNoteHint => 'e.g. Character / Costume';

  @override
  String get workflowMuxEmptyHint => 'Connect one or more images to organize order and roles.';

  @override
  String workflowMuxImagesCount(int count) {
    return '$count images';
  }

  @override
  String get workflowProcessOperation => 'Operation';

  @override
  String get workflowProcessOpCutout => 'Cutout';

  @override
  String get workflowProcessOpUpscale => 'Upscale';

  @override
  String get workflowProcessOpSegment => 'Segment';

  @override
  String get workflowProcessOpLayers => 'Layers';

  @override
  String get workflowProcessSize => 'Output Size';

  @override
  String get workflowProcessSubject => 'Subject (Optional)';

  @override
  String get workflowProcessSubjectHint => 'e.g. the character';

  @override
  String get workflowProcessSubjects => 'Subjects (one per line)';

  @override
  String get workflowProcessSubjectsHint => '2-8 for segment, 3-6 for NB3 layers';

  @override
  String get workflowProcessCorrection => 'Refinement (Optional)';

  @override
  String get workflowProcessCorrectionHint => 'Extra guidance for edges or lighting';

  @override
  String get workflowOpenLayerCanvas => 'Open in Layer Canvas';

  @override
  String get workflowNoProcessModelsHint =>
      'No model supports this operation on the current route.';

  @override
  String get workflowIssueUnsupportedOperation => 'Selected model does not support this operation.';

  @override
  String get workflowIssueInvalidProcessSubjects =>
      'Check subject count (segment: 2-8, NB3 layers: 3-6).';

  @override
  String get workflowBatchTab => 'Batch';

  @override
  String get workflowBatchVariables => 'Variable Nodes';

  @override
  String get workflowBatchNoVariableNodes => 'Add an Image Input or Text Input node first.';

  @override
  String get workflowBatchAddRow => 'Add Row';

  @override
  String get workflowBatchAddImages => 'Add Images';

  @override
  String get workflowBatchRowLabel => 'Row Label';

  @override
  String get workflowBatchSkipPause => 'Auto-continue LLM review in batch';

  @override
  String workflowBatchRunCount(int count) {
    return 'Run Batch ($count)';
  }

  @override
  String get workflowBatchEmptyHint =>
      'Add variable rows to run this workflow across multiple costumes or prompts.';

  @override
  String workflowBatchProgress(int done, int total) {
    return 'Batch $done/$total';
  }

  @override
  String get workflowBatchResults => 'Batch Results';

  @override
  String get workflowBatchRowFailed => 'Failed';

  @override
  String get workflowBatchUseDefault => 'Use node default';

  @override
  String get workflowRunStatusPartialFailed => 'Partial Failed';

  @override
  String get workflowIssueDuplicateNodeId => 'Duplicate node ID detected.';

  @override
  String get workflowZoomIn => 'Zoom In';

  @override
  String get workflowZoomOut => 'Zoom Out';

  @override
  String get workflowAssetsEmpty => 'No gallery assets yet.';

  @override
  String get workflowSwitchWorkflow => 'Switch Workflow';

  @override
  String get workflowNew => 'New Workflow';

  @override
  String get workflowNewBlank => 'New Blank Workflow';

  @override
  String get workflowRename => 'Rename';

  @override
  String get workflowRenameTitle => 'Rename Workflow';

  @override
  String get workflowRenameHint => 'Enter workflow name';

  @override
  String get workflowRenamed => 'Workflow renamed';

  @override
  String get workflowDuplicate => 'Duplicate';

  @override
  String get workflowDuplicated => 'Workflow duplicated';

  @override
  String workflowCopyName(String name) {
    return '$name (Copy)';
  }

  @override
  String get workflowSavedState => 'Saved';

  @override
  String get workflowDeleteCurrent => 'Delete Workflow';

  @override
  String get workflowDeleted => 'Workflow deleted';

  @override
  String get workflowDeletedResetBlank => 'Deleted last workflow; created a blank workflow';

  @override
  String get workflowToggleLeftPanel => 'Toggle Palette';

  @override
  String get workflowToggleRightPanel => 'Toggle Inspector';

  @override
  String workflowDeleteConfirmNamed(String name) {
    return 'Delete \"$name\" and its run history?';
  }

  @override
  String get workflowPickFromGallery => 'Choose from Gallery';

  @override
  String get workflowPickFromFiles => 'From Files…';

  @override
  String get workflowGalleryPickerTitle => 'Choose Image from Gallery';

  @override
  String get workflowGalleryPickerMultiTitle => 'Add Images from Gallery';

  @override
  String get workflowGallerySearchHint => 'Filter by file or folder name…';

  @override
  String workflowGallerySelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get workflowGalleryUseSelected => 'Use Image';

  @override
  String workflowGalleryAddSelected(int count) {
    return 'Add $count Images';
  }

  @override
  String get workflowGalleryEmptyHint =>
      'No images in this view. Switch tabs, add a source folder, or import from files.';

  @override
  String get workflowClearImage => 'Clear Image';

  @override
  String get workflowInspectorNodeSettings => 'Node Settings';

  @override
  String get workflowInspectorActions => 'Quick Actions';

  @override
  String get workflowInspectorReviewSection => 'Prompt Review';

  @override
  String get workflowInspectorOutputSection => 'Output Results';

  @override
  String get workflowBatchRowsSection => 'Batch Rows';

  @override
  String get workflowNodeEnabled => 'Enabled';

  @override
  String get workflowEnableNode => 'Enable Node';

  @override
  String get workflowDisableNode => 'Disable Node';

  @override
  String get workflowStatusDisabled => 'Disabled';

  @override
  String get workflowStatusSkipped => 'Skipped';

  @override
  String get workflowDisabledDownstreamHint =>
      'This node is disabled. Downstream nodes that depend on it will be skipped.';

  @override
  String get workflowUpstreamDisabledHint => 'Skipped because an upstream node is disabled.';

  @override
  String get workflowIssueAllNodesDisabled => 'All nodes are disabled.';

  @override
  String get workflowNodePromptMerge => 'Prompt Merge';

  @override
  String get workflowPortPromptA => 'Prompt A';

  @override
  String get workflowPortPromptB => 'Prompt B';

  @override
  String get workflowPromptMergeSeparator => 'Separator';

  @override
  String get workflowPromptMergeSepDoubleNewline => 'Blank line (\\n\\n)';

  @override
  String get workflowPromptMergeSepNewline => 'New line (\\n)';

  @override
  String get workflowPromptMergeSepComma => 'Comma (, )';

  @override
  String get workflowPromptMergeSepSpace => 'Space';

  @override
  String get workflowPromptMergeSepCustom => 'Custom';

  @override
  String get workflowPromptMergeCustomSepLabel => 'Custom Separator';

  @override
  String get workflowPromptMergeCustomSepHint => 'e.g. \" | \" or \"; \"';

  @override
  String get workflowPromptMergeFallbackA => 'Fallback Prompt A';

  @override
  String get workflowPromptMergeFallbackB => 'Fallback Prompt B';

  @override
  String get workflowPromptMergeHint =>
      'Connect Prompt A and/or Prompt B to merge them into one text output.';

  @override
  String get workflowPromptMergePreview => 'Merged Output';

  @override
  String get workflowNodeGroupInput => 'Input';

  @override
  String get workflowNodeGroupPrompt => 'Prompt';

  @override
  String get workflowNodeGroupImage => 'Image';

  @override
  String get workflowNodeGroupOutput => 'Output';
}
