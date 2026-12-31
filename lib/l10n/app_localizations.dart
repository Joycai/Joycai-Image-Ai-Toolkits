import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @fileBrowser.
  ///
  /// In en, this message translates to:
  /// **'File Browser'**
  String get fileBrowser;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameFile.
  ///
  /// In en, this message translates to:
  /// **'Rename File'**
  String get renameFile;

  /// No description provided for @newFilename.
  ///
  /// In en, this message translates to:
  /// **'New Filename'**
  String get newFilename;

  /// No description provided for @renameSuccess.
  ///
  /// In en, this message translates to:
  /// **'Renamed successfully'**
  String get renameSuccess;

  /// No description provided for @renameFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename: {error}'**
  String renameFailed(String error);

  /// No description provided for @renameHintKeys.
  ///
  /// In en, this message translates to:
  /// **'Enter to confirm · Esc to cancel'**
  String get renameHintKeys;

  /// No description provided for @renameExtensionLocked.
  ///
  /// In en, this message translates to:
  /// **'extension'**
  String get renameExtensionLocked;

  /// No description provided for @renameExtensionUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock to edit the extension'**
  String get renameExtensionUnlock;

  /// No description provided for @renameExtensionRelock.
  ///
  /// In en, this message translates to:
  /// **'Lock the extension'**
  String get renameExtensionRelock;

  /// No description provided for @renameConflict.
  ///
  /// In en, this message translates to:
  /// **'{name} already exists in this folder'**
  String renameConflict(String name);

  /// No description provided for @renameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Name is longer than {max} characters'**
  String renameTooLong(int max);

  /// No description provided for @fileAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A file with this name already exists'**
  String get fileAlreadyExists;

  /// No description provided for @noFilesFound.
  ///
  /// In en, this message translates to:
  /// **'No files found'**
  String get noFilesFound;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortDate.
  ///
  /// In en, this message translates to:
  /// **'Modify Date'**
  String get sortDate;

  /// No description provided for @sortType.
  ///
  /// In en, this message translates to:
  /// **'File Type'**
  String get sortType;

  /// No description provided for @sortAsc.
  ///
  /// In en, this message translates to:
  /// **'ASC'**
  String get sortAsc;

  /// No description provided for @sortDesc.
  ///
  /// In en, this message translates to:
  /// **'DESC'**
  String get sortDesc;

  /// No description provided for @catAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catAll;

  /// No description provided for @catImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get catImages;

  /// No description provided for @catVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get catVideos;

  /// No description provided for @catAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get catAudio;

  /// No description provided for @catText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get catText;

  /// No description provided for @catOthers.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get catOthers;

  /// No description provided for @openWithSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'Open with System Default'**
  String get openWithSystemDefault;

  /// No description provided for @aiBatchRename.
  ///
  /// In en, this message translates to:
  /// **'AI Batch Rename'**
  String get aiBatchRename;

  /// No description provided for @generateSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Generate Suggestions'**
  String get generateSuggestions;

  /// No description provided for @searchFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Search files…'**
  String get searchFilesHint;

  /// No description provided for @deselectAllDirectories.
  ///
  /// In en, this message translates to:
  /// **'Deselect all directories'**
  String get deselectAllDirectories;

  /// No description provided for @aiRenameInstructionsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Keep original extensions, convert to Pinyin...'**
  String get aiRenameInstructionsHint;

  /// No description provided for @noTemplateSelected.
  ///
  /// In en, this message translates to:
  /// **'No template selected'**
  String get noTemplateSelected;

  /// No description provided for @selectTemplateFirst.
  ///
  /// In en, this message translates to:
  /// **'Please select a rename template first.'**
  String get selectTemplateFirst;

  /// No description provided for @addToSelection.
  ///
  /// In en, this message translates to:
  /// **'Add to Selection'**
  String get addToSelection;

  /// No description provided for @removeFromSelection.
  ///
  /// In en, this message translates to:
  /// **'Remove from Selection'**
  String get removeFromSelection;

  /// No description provided for @imagesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String imagesSelected(int count);

  /// No description provided for @featureLimitedOnMobile.
  ///
  /// In en, this message translates to:
  /// **'Feature Limited on Mobile'**
  String get featureLimitedOnMobile;

  /// No description provided for @fileBrowserDesktopOnlyDesc.
  ///
  /// In en, this message translates to:
  /// **'Due to OS sandboxing restrictions, the advanced file browser and mass renaming features are only available on Desktop versions.'**
  String get fileBrowserDesktopOnlyDesc;

  /// No description provided for @fileBrowseriOSHint.
  ///
  /// In en, this message translates to:
  /// **'Please use the system \'Files\' app to manage your generated images.'**
  String get fileBrowseriOSHint;

  /// No description provided for @fileBrowserAndroidHint.
  ///
  /// In en, this message translates to:
  /// **'Please use your device\'s file manager to organize files.'**
  String get fileBrowserAndroidHint;

  /// No description provided for @stagingArea.
  ///
  /// In en, this message translates to:
  /// **'Staging'**
  String get stagingArea;

  /// No description provided for @addToStaging.
  ///
  /// In en, this message translates to:
  /// **'Add to Staging'**
  String get addToStaging;

  /// No description provided for @removeFromStaging.
  ///
  /// In en, this message translates to:
  /// **'Remove from Staging'**
  String get removeFromStaging;

  /// No description provided for @stagedBadge.
  ///
  /// In en, this message translates to:
  /// **'Staged'**
  String get stagedBadge;

  /// No description provided for @clearStaging.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearStaging;

  /// No description provided for @stagingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Staging is empty'**
  String get stagingEmptyTitle;

  /// No description provided for @stagingEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick files and hit Add to Staging to note down what you want to move. It only marks them - nothing is moved. Switching folders, filtering, or restarting the app will not lose it.'**
  String get stagingEmptyDesc;

  /// No description provided for @stagingTarget.
  ///
  /// In en, this message translates to:
  /// **'DESTINATION'**
  String get stagingTarget;

  /// No description provided for @stagingNoTarget.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get stagingNoTarget;

  /// No description provided for @stagingTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Tick a folder in the left column to browse it and it becomes the destination; you can also right-click a folder and choose Move / Copy here, or drag files onto a folder.'**
  String get stagingTargetHint;

  /// No description provided for @stagingRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} from the last session'**
  String stagingRestored(int count);

  /// No description provided for @stagingSameAsTarget.
  ///
  /// In en, this message translates to:
  /// **'Already here - will be skipped'**
  String get stagingSameAsTarget;

  /// No description provided for @stagingMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get stagingMissing;

  /// No description provided for @stagingClearMissing.
  ///
  /// In en, this message translates to:
  /// **'Remove missing ({count})'**
  String stagingClearMissing(int count);

  /// No description provided for @moveHere.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get moveHere;

  /// No description provided for @copyHere.
  ///
  /// In en, this message translates to:
  /// **'Copy here'**
  String get copyHere;

  /// No description provided for @moveCountHere.
  ///
  /// In en, this message translates to:
  /// **'Move {count} here'**
  String moveCountHere(int count);

  /// No description provided for @copyCountHere.
  ///
  /// In en, this message translates to:
  /// **'Copy {count} here'**
  String copyCountHere(int count);

  /// No description provided for @stagingItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String stagingItemsCount(int count);

  /// No description provided for @stagingMissingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} missing'**
  String stagingMissingCount(int count);

  /// No description provided for @stagingAtTargetCount.
  ///
  /// In en, this message translates to:
  /// **'{count} already there (skipped)'**
  String stagingAtTargetCount(int count);

  /// No description provided for @onlyThisDirectory.
  ///
  /// In en, this message translates to:
  /// **'Show only this folder'**
  String get onlyThisDirectory;

  /// No description provided for @pasteNoDestination.
  ///
  /// In en, this message translates to:
  /// **'Pick a destination folder first'**
  String get pasteNoDestination;

  /// No description provided for @pasteDestinationGone.
  ///
  /// In en, this message translates to:
  /// **'The destination folder no longer exists'**
  String get pasteDestinationGone;

  /// No description provided for @pasteNothingToDo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to transfer'**
  String get pasteNothingToDo;

  /// No description provided for @conflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Name conflicts'**
  String get conflictsTitle;

  /// No description provided for @conflictSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get conflictSkip;

  /// No description provided for @conflictOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Overwrite'**
  String get conflictOverwrite;

  /// No description provided for @conflictRename.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get conflictRename;

  /// No description provided for @conflictReasonExists.
  ///
  /// In en, this message translates to:
  /// **'Already in the destination'**
  String get conflictReasonExists;

  /// No description provided for @conflictReasonDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Another staged file has this name'**
  String get conflictReasonDuplicate;

  /// No description provided for @conflictReasonSameLocation.
  ///
  /// In en, this message translates to:
  /// **'Already in this folder'**
  String get conflictReasonSameLocation;

  /// No description provided for @conflictReasonMissing.
  ///
  /// In en, this message translates to:
  /// **'Source file is gone'**
  String get conflictReasonMissing;

  /// No description provided for @pasteProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total}'**
  String pasteProgressCount(int done, int total);

  /// No description provided for @pasteCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer cancelled'**
  String get pasteCancelledTitle;

  /// No description provided for @pasteSucceededCount.
  ///
  /// In en, this message translates to:
  /// **'{count} transferred'**
  String pasteSucceededCount(int count);

  /// No description provided for @pasteSkippedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String pasteSkippedCount(int count);

  /// No description provided for @pasteFailedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String pasteFailedCount(int count);

  /// No description provided for @renameSubtitleFiles.
  ///
  /// In en, this message translates to:
  /// **'{files} files from {dirs} folders'**
  String renameSubtitleFiles(int files, int dirs);

  /// No description provided for @renameSectionModel.
  ///
  /// In en, this message translates to:
  /// **'MODEL'**
  String get renameSectionModel;

  /// No description provided for @renameSectionTemplate.
  ///
  /// In en, this message translates to:
  /// **'NAMING TEMPLATE'**
  String get renameSectionTemplate;

  /// No description provided for @renameSectionInstructions.
  ///
  /// In en, this message translates to:
  /// **'EXTRA INSTRUCTIONS'**
  String get renameSectionInstructions;

  /// No description provided for @renameBatchEstimate.
  ///
  /// In en, this message translates to:
  /// **'{files} files · {size} per batch · {batches} batches'**
  String renameBatchEstimate(int files, int size, int batches);

  /// No description provided for @renameStopGenerating.
  ///
  /// In en, this message translates to:
  /// **'Stop generating'**
  String get renameStopGenerating;

  /// No description provided for @renameRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get renameRegenerate;

  /// No description provided for @renameFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get renameFilterAll;

  /// No description provided for @renameFilterConflicts.
  ///
  /// In en, this message translates to:
  /// **'Conflicts'**
  String get renameFilterConflicts;

  /// No description provided for @renameFilterSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get renameFilterSkipped;

  /// No description provided for @renameNextConflict.
  ///
  /// In en, this message translates to:
  /// **'Next conflict'**
  String get renameNextConflict;

  /// No description provided for @renameEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No suggestions yet'**
  String get renameEmptyTitle;

  /// No description provided for @renameEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick a model and a naming template on the left, then Generate. The {files} files go out in {batches} batches of {size}; you can start reviewing while the rest are still coming.'**
  String renameEmptyDesc(int files, int batches, int size);

  /// No description provided for @renameGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating suggestions'**
  String get renameGenerating;

  /// No description provided for @renameBatchProgress.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} / {total} · {done} / {files} produced'**
  String renameBatchProgress(int batch, int total, int done, int files);

  /// No description provided for @renameStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get renameStop;

  /// No description provided for @renameProducedHint.
  ///
  /// In en, this message translates to:
  /// **'{count} produced · reviewable now, applied once generation finishes'**
  String renameProducedHint(int count);

  /// No description provided for @renameSuggestionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} suggestions'**
  String renameSuggestionsCount(int count);

  /// No description provided for @renameSkippedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String renameSkippedCount(int count);

  /// No description provided for @renameConflictsPending.
  ///
  /// In en, this message translates to:
  /// **'{count} conflicts unresolved · they will not be applied'**
  String renameConflictsPending(int count);

  /// No description provided for @renameApplyCount.
  ///
  /// In en, this message translates to:
  /// **'Apply {count} renames'**
  String renameApplyCount(int count);

  /// No description provided for @renameApplyShort.
  ///
  /// In en, this message translates to:
  /// **'Apply {count}'**
  String renameApplyShort(int count);

  /// No description provided for @renameDuplicateBadge.
  ///
  /// In en, this message translates to:
  /// **'Name taken'**
  String get renameDuplicateBadge;

  /// No description provided for @renameSkippedBadge.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get renameSkippedBadge;

  /// No description provided for @renameRenamedBadge.
  ///
  /// In en, this message translates to:
  /// **'Renamed'**
  String get renameRenamedBadge;

  /// No description provided for @renameActionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get renameActionSkip;

  /// No description provided for @renameActionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get renameActionEdit;

  /// No description provided for @renameActionUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo skip'**
  String get renameActionUndo;

  /// No description provided for @renameConflictAutoRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameConflictAutoRename;

  /// No description provided for @renameOverwriteDuplicateHint.
  ///
  /// In en, this message translates to:
  /// **'Another row in this list is taking this name — nothing on disk has it yet, so there is nothing to overwrite. Rename or skip one of the two.'**
  String get renameOverwriteDuplicateHint;

  /// No description provided for @renameNoModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'No chat model available'**
  String get renameNoModelsTitle;

  /// No description provided for @renameNoModelsDesc.
  ///
  /// In en, this message translates to:
  /// **'Batch renaming needs a chat model to read the pictures and write the names. Configure at least one working channel under Models and Channels first.'**
  String get renameNoModelsDesc;

  /// No description provided for @renameGoToSettings.
  ///
  /// In en, this message translates to:
  /// **'Go to settings'**
  String get renameGoToSettings;

  /// No description provided for @renameBatchFailedDesc.
  ///
  /// In en, this message translates to:
  /// **'The {kept} suggestions produced so far are kept; the {missing} files with no name can be retried on their own.'**
  String renameBatchFailedDesc(int kept, int missing);

  /// No description provided for @renameRetryBatch.
  ///
  /// In en, this message translates to:
  /// **'Retry these'**
  String get renameRetryBatch;

  /// No description provided for @renameEditConfig.
  ///
  /// In en, this message translates to:
  /// **'Edit config'**
  String get renameEditConfig;

  /// No description provided for @renameTemplateLabel.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get renameTemplateLabel;

  /// No description provided for @pasteMovingCount.
  ///
  /// In en, this message translates to:
  /// **'Moving {count} items'**
  String pasteMovingCount(int count);

  /// No description provided for @pasteCopyingCount.
  ///
  /// In en, this message translates to:
  /// **'Copying {count} items'**
  String pasteCopyingCount(int count);

  /// No description provided for @pasteRoute.
  ///
  /// In en, this message translates to:
  /// **'{from_} to {to}'**
  String pasteRoute(String from_, String to);

  /// No description provided for @pasteCrossVolumeTag.
  ///
  /// In en, this message translates to:
  /// **'across drives'**
  String get pasteCrossVolumeTag;

  /// No description provided for @pasteCurrentFile.
  ///
  /// In en, this message translates to:
  /// **'Copying {name}'**
  String pasteCurrentFile(String name);

  /// No description provided for @pasteRollbackNote.
  ///
  /// In en, this message translates to:
  /// **'A cross-drive move runs as copy then delete. Cancelling deletes the copy that was in flight and leaves the source where it is.'**
  String get pasteRollbackNote;

  /// No description provided for @pasteRunInBackground.
  ///
  /// In en, this message translates to:
  /// **'Run in background'**
  String get pasteRunInBackground;

  /// No description provided for @pasteMoveDone.
  ///
  /// In en, this message translates to:
  /// **'Move finished'**
  String get pasteMoveDone;

  /// No description provided for @pasteCopyDone.
  ///
  /// In en, this message translates to:
  /// **'Copy finished'**
  String get pasteCopyDone;

  /// No description provided for @pasteElapsed.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {time}'**
  String pasteElapsed(int count, String time);

  /// No description provided for @pasteStatSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Transferred'**
  String get pasteStatSucceeded;

  /// No description provided for @pasteStatSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped (already there)'**
  String get pasteStatSkipped;

  /// No description provided for @pasteStatFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get pasteStatFailed;

  /// No description provided for @pasteRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get pasteRetry;

  /// No description provided for @pasteKeptInStaging.
  ///
  /// In en, this message translates to:
  /// **'The {kept} failed or skipped items stay in Staging; the {moved} that went through were taken out.'**
  String pasteKeptInStaging(int kept, int moved);

  /// No description provided for @pasteExportLog.
  ///
  /// In en, this message translates to:
  /// **'Export log'**
  String get pasteExportLog;

  /// No description provided for @pasteLogSaved.
  ///
  /// In en, this message translates to:
  /// **'Log saved to {path}'**
  String pasteLogSaved(String path);

  /// No description provided for @conflictsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} clash with names in {folder}'**
  String conflictsSubtitle(int count, int total, String folder);

  /// No description provided for @conflictsIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose what to do with each, or tick the box below to apply one answer to the rest.'**
  String get conflictsIntro;

  /// No description provided for @conflictPending.
  ///
  /// In en, this message translates to:
  /// **'Undecided'**
  String get conflictPending;

  /// No description provided for @conflictOverwriteWarning.
  ///
  /// In en, this message translates to:
  /// **'The file there will be replaced. This cannot be undone.'**
  String get conflictOverwriteWarning;

  /// No description provided for @conflictApplyRestCount.
  ///
  /// In en, this message translates to:
  /// **'Apply the same answer to the remaining {count}'**
  String conflictApplyRestCount(int count);

  /// No description provided for @conflictApplyAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Apply and continue'**
  String get conflictApplyAndContinue;

  /// No description provided for @showInSystem.
  ///
  /// In en, this message translates to:
  /// **'Show in system'**
  String get showInSystem;

  /// No description provided for @newSubfolder.
  ///
  /// In en, this message translates to:
  /// **'New subfolder'**
  String get newSubfolder;

  /// No description provided for @newFolderDefaultName.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolderDefaultName;

  /// No description provided for @moveFolderTo.
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get moveFolderTo;

  /// No description provided for @rootCannotMove.
  ///
  /// In en, this message translates to:
  /// **'Root folders cannot be moved'**
  String get rootCannotMove;

  /// No description provided for @deleteFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete folder?'**
  String get deleteFolderTitle;

  /// No description provided for @trashFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to trash?'**
  String get trashFolderTitle;

  /// No description provided for @deleteFolderEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty. Deleting it cannot be undone.'**
  String get deleteFolderEmptyDesc;

  /// No description provided for @trashFolderEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty. It can be restored from the system trash.'**
  String get trashFolderEmptyDesc;

  /// No description provided for @deleteIrreversibleNote.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone'**
  String get deleteIrreversibleNote;

  /// No description provided for @trashRestorableNote.
  ///
  /// In en, this message translates to:
  /// **'Can be restored from the system trash'**
  String get trashRestorableNote;

  /// No description provided for @inventorySubfolders.
  ///
  /// In en, this message translates to:
  /// **'Subfolders'**
  String get inventorySubfolders;

  /// No description provided for @inventoryFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get inventoryFiles;

  /// No description provided for @inventorySize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get inventorySize;

  /// No description provided for @inventoryCounting.
  ///
  /// In en, this message translates to:
  /// **'Counting…'**
  String get inventoryCounting;

  /// No description provided for @deleteFolderCount.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} items'**
  String deleteFolderCount(int count);

  /// No description provided for @trashFolderCount.
  ///
  /// In en, this message translates to:
  /// **'Move {count} items to trash'**
  String trashFolderCount(int count);

  /// No description provided for @trashFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to trash?'**
  String get trashFileTitle;

  /// No description provided for @trashFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Move {count} files to trash?'**
  String trashFilesTitle(int count);

  /// No description provided for @deleteFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently?'**
  String get deleteFileTitle;

  /// No description provided for @deleteFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {count} files?'**
  String deleteFilesTitle(int count);

  /// No description provided for @deleteFromFolders.
  ///
  /// In en, this message translates to:
  /// **'From {count} folders'**
  String deleteFromFolders(int count);

  /// No description provided for @deleteMoreFiles.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String deleteMoreFiles(int count);

  /// No description provided for @deleteTotalSize.
  ///
  /// In en, this message translates to:
  /// **'{size} total'**
  String deleteTotalSize(String size);

  /// No description provided for @trashFileCount.
  ///
  /// In en, this message translates to:
  /// **'Move {count} to trash'**
  String trashFileCount(int count);

  /// No description provided for @deleteFileCount.
  ///
  /// In en, this message translates to:
  /// **'Delete {count}'**
  String deleteFileCount(int count);

  /// No description provided for @deleteFiles.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} files'**
  String deleteFiles(int count);

  /// No description provided for @fileTrashed.
  ///
  /// In en, this message translates to:
  /// **'Moved {name} to trash'**
  String fileTrashed(String name);

  /// No description provided for @filesTrashed.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} files to trash'**
  String filesTrashed(int count);

  /// No description provided for @fileDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String fileDeleted(String name);

  /// No description provided for @filesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} files'**
  String filesDeleted(int count);

  /// No description provided for @filesDeletePartial.
  ///
  /// In en, this message translates to:
  /// **'Deleted {done}, {failed} failed: {error}'**
  String filesDeletePartial(int done, int failed, String error);

  /// No description provided for @folderNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty'**
  String get folderNameEmpty;

  /// No description provided for @folderNameIllegalChars.
  ///
  /// In en, this message translates to:
  /// **'Name cannot contain {chars}'**
  String folderNameIllegalChars(String chars);

  /// No description provided for @folderNameReserved.
  ///
  /// In en, this message translates to:
  /// **'This name is reserved by the system'**
  String get folderNameReserved;

  /// No description provided for @folderNameExists.
  ///
  /// In en, this message translates to:
  /// **'A folder with this name already exists'**
  String get folderNameExists;

  /// No description provided for @folderPathRegistered.
  ///
  /// In en, this message translates to:
  /// **'This path is already in the list'**
  String get folderPathRegistered;

  /// No description provided for @moveFolderIntoSelf.
  ///
  /// In en, this message translates to:
  /// **'A folder cannot be moved into itself'**
  String get moveFolderIntoSelf;

  /// No description provided for @moveFolderSameParent.
  ///
  /// In en, this message translates to:
  /// **'The folder is already there'**
  String get moveFolderSameParent;

  /// No description provided for @moveFolderTargetExists.
  ///
  /// In en, this message translates to:
  /// **'The destination already has an entry with this name'**
  String get moveFolderTargetExists;

  /// No description provided for @dragMoveFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Move “{name}”'**
  String dragMoveFolderHint(String name);

  /// No description provided for @dragCopyFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Copy “{name}”'**
  String dragCopyFolderHint(String name);

  /// No description provided for @folderMovingTitle.
  ///
  /// In en, this message translates to:
  /// **'Moving folder {name}'**
  String folderMovingTitle(String name);

  /// No description provided for @folderCopyingTitle.
  ///
  /// In en, this message translates to:
  /// **'Copying folder {name}'**
  String folderCopyingTitle(String name);

  /// No description provided for @folderTransferItems.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String folderTransferItems(int count);

  /// No description provided for @folderMoveCrossVolumeNote.
  ///
  /// In en, this message translates to:
  /// **'A different drive. The folder is copied first and the source is removed only after everything has arrived, so cancelling never loses anything.'**
  String get folderMoveCrossVolumeNote;

  /// No description provided for @folderMoveCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Move cancelled'**
  String get folderMoveCancelledTitle;

  /// No description provided for @folderCopyCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy cancelled'**
  String get folderCopyCancelledTitle;

  /// No description provided for @folderTransferStoppedAt.
  ///
  /// In en, this message translates to:
  /// **'stopped at {done} / {total} items'**
  String folderTransferStoppedAt(int done, int total);

  /// No description provided for @folderMoveStatCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to destination'**
  String get folderMoveStatCopied;

  /// No description provided for @folderMoveStatPending.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get folderMoveStatPending;

  /// No description provided for @folderMoveStatSourceKept.
  ///
  /// In en, this message translates to:
  /// **'Kept in source'**
  String get folderMoveStatSourceKept;

  /// No description provided for @folderMoveCancelledDesc.
  ///
  /// In en, this message translates to:
  /// **'The source folder is untouched. The files already copied stay in the destination; drop the folder again later and same-name files will be handled one by one.'**
  String get folderMoveCancelledDesc;

  /// No description provided for @showDestinationInSystem.
  ///
  /// In en, this message translates to:
  /// **'Show destination in system'**
  String get showDestinationInSystem;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @folderCreated.
  ///
  /// In en, this message translates to:
  /// **'Created {name}'**
  String folderCreated(String name);

  /// No description provided for @folderRenamed.
  ///
  /// In en, this message translates to:
  /// **'Renamed to {name}'**
  String folderRenamed(String name);

  /// No description provided for @folderDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String folderDeleted(String name);

  /// No description provided for @folderTrashed.
  ///
  /// In en, this message translates to:
  /// **'Moved {name} to trash'**
  String folderTrashed(String name);

  /// No description provided for @folderMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved {name} to {target}'**
  String folderMoved(String name, String target);

  /// No description provided for @folderCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {name} to {target}'**
  String folderCopied(String name, String target);

  /// No description provided for @folderOpFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation failed: {error}'**
  String folderOpFailed(String error);

  /// No description provided for @browserViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get browserViewGrid;

  /// No description provided for @browserViewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get browserViewList;

  /// No description provided for @browserSearchEscHint.
  ///
  /// In en, this message translates to:
  /// **'Esc to clear'**
  String get browserSearchEscHint;

  /// No description provided for @browserNoFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Try another filter, or clear the search'**
  String get browserNoFilesHint;

  /// No description provided for @browserFoldersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} folders'**
  String browserFoldersCount(int count);

  /// No description provided for @browserScanningCount.
  ///
  /// In en, this message translates to:
  /// **'Scanning {count} files…'**
  String browserScanningCount(int count);

  /// No description provided for @browserDragFootnote.
  ///
  /// In en, this message translates to:
  /// **'Drag onto a folder to move · hold Ctrl to copy'**
  String get browserDragFootnote;

  /// No description provided for @stagingDropHint.
  ///
  /// In en, this message translates to:
  /// **'Drop files on a folder in the left column to stage them'**
  String get stagingDropHint;

  /// No description provided for @renameBatchFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} failed'**
  String renameBatchFailedTitle(int batch);

  /// No description provided for @conflictIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get conflictIncoming;

  /// No description provided for @conflictAlreadyThere.
  ///
  /// In en, this message translates to:
  /// **'Already there'**
  String get conflictAlreadyThere;

  /// No description provided for @conflictUndecidedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} undecided'**
  String conflictUndecidedCount(int count);

  /// No description provided for @browserGroupByFolder.
  ///
  /// In en, this message translates to:
  /// **'Group by folder'**
  String get browserGroupByFolder;

  /// No description provided for @browserGroupByFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Applies with 2 or more folders checked; files sort within each folder'**
  String get browserGroupByFolderHint;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Joycai Image AI Toolkits'**
  String get appTitle;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @minimizeWindow.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimizeWindow;

  /// No description provided for @maximizeWindow.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get maximizeWindow;

  /// No description provided for @restoreWindow.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreWindow;

  /// No description provided for @closeWindow.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeWindow;

  /// No description provided for @expandEditor.
  ///
  /// In en, this message translates to:
  /// **'Expand editor'**
  String get expandEditor;

  /// No description provided for @collapseEditor.
  ///
  /// In en, this message translates to:
  /// **'Collapse editor'**
  String get collapseEditor;

  /// No description provided for @editorSplitView.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get editorSplitView;

  /// No description provided for @editorSourceText.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get editorSourceText;

  /// No description provided for @editorOriginal.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get editorOriginal;

  /// No description provided for @editorCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get editorCopyAll;

  /// No description provided for @editorCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get editorCopied;

  /// No description provided for @editorReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get editorReadOnly;

  /// No description provided for @editorDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get editorDone;

  /// No description provided for @editorCount.
  ///
  /// In en, this message translates to:
  /// **'{chars, plural, =1{1 char} other{{chars} chars}} · {lines, plural, =1{1 line} other{{lines} lines}}'**
  String editorCount(int chars, int lines);

  /// No description provided for @editorKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Esc to collapse · Tab to indent'**
  String get editorKeyHint;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finished;

  /// No description provided for @config.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get config;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copyFilename.
  ///
  /// In en, this message translates to:
  /// **'Copy Filename'**
  String get copyFilename;

  /// No description provided for @openInFolder.
  ///
  /// In en, this message translates to:
  /// **'Open in Folder'**
  String get openInFolder;

  /// No description provided for @openInPreview.
  ///
  /// In en, this message translates to:
  /// **'Open in Preview'**
  String get openInPreview;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied: {text}'**
  String copiedToClipboard(String text);

  /// No description provided for @copiedFilenames.
  ///
  /// In en, this message translates to:
  /// **'Copied {count} file names'**
  String copiedFilenames(int count);

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// No description provided for @shareFiles.
  ///
  /// In en, this message translates to:
  /// **'Share selected items ({count})'**
  String shareFiles(int count);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoon;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @white.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get white;

  /// No description provided for @black.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get black;

  /// No description provided for @red.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get red;

  /// No description provided for @green.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get green;

  /// No description provided for @refine.
  ///
  /// In en, this message translates to:
  /// **'Refine'**
  String get refine;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @metadata.
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get metadata;

  /// No description provided for @filterPrompts.
  ///
  /// In en, this message translates to:
  /// **'Filter prompts...'**
  String get filterPrompts;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Share failed: {error}'**
  String shareFailed(String error);

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @moreSheetDesktopOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'File Browser and Image Downloader are available on desktop and tablet only.'**
  String get moreSheetDesktopOnlyNote;

  /// No description provided for @consoleIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get consoleIdle;

  /// No description provided for @consoleFailedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String consoleFailedCount(int count);

  /// No description provided for @logSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter logs…'**
  String get logSearchHint;

  /// No description provided for @logLevelError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get logLevelError;

  /// No description provided for @logLevelRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get logLevelRunning;

  /// No description provided for @logLevelSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get logLevelSuccess;

  /// No description provided for @goToSettings.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings'**
  String get goToSettings;

  /// No description provided for @actionImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get actionImport;

  /// No description provided for @actionExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get actionExport;

  /// No description provided for @actionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get actionOpen;

  /// No description provided for @actionClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get actionClear;

  /// No description provided for @actionRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get actionRun;

  /// No description provided for @actionChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get actionChange;

  /// No description provided for @experimental.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get experimental;

  /// No description provided for @dropAtPosition.
  ///
  /// In en, this message translates to:
  /// **'Drop at {position}'**
  String dropAtPosition(int position);

  /// No description provided for @dropAtEnd.
  ///
  /// In en, this message translates to:
  /// **'Drop at end'**
  String get dropAtEnd;

  /// No description provided for @reorderPositionOf.
  ///
  /// In en, this message translates to:
  /// **'Position {position} of {count}'**
  String reorderPositionOf(int position, int count);

  /// No description provided for @reorderOffFiltered.
  ///
  /// In en, this message translates to:
  /// **'Reordering is off while the list is filtered. Use Move up / Move down in the row menu.'**
  String get reorderOffFiltered;

  /// No description provided for @dragKeepToScroll.
  ///
  /// In en, this message translates to:
  /// **'Keep dragging to scroll'**
  String get dragKeepToScroll;

  /// No description provided for @dropRelease.
  ///
  /// In en, this message translates to:
  /// **'Release to drop'**
  String get dropRelease;

  /// No description provided for @dropFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'Drop first frame'**
  String get dropFirstFrame;

  /// No description provided for @dropLastFrame.
  ///
  /// In en, this message translates to:
  /// **'Drop last frame'**
  String get dropLastFrame;

  /// No description provided for @dropSetAsFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'Set as first frame'**
  String get dropSetAsFirstFrame;

  /// No description provided for @dropSetAsLastFrame.
  ///
  /// In en, this message translates to:
  /// **'Set as last frame'**
  String get dropSetAsLastFrame;

  /// No description provided for @dropAddedToReferences.
  ///
  /// In en, this message translates to:
  /// **'Added to reference images · {count} / {max}'**
  String dropAddedToReferences(int count, int max);

  /// No description provided for @dropImagesOnly.
  ///
  /// In en, this message translates to:
  /// **'Images only'**
  String get dropImagesOnly;

  /// No description provided for @dropReferenceLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} reference images'**
  String dropReferenceLimit(int count);

  /// No description provided for @galleryDropSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Or drag files in from your file manager'**
  String get galleryDropSystemHint;

  /// No description provided for @dropMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {name}'**
  String dropMoveTo(String name);

  /// No description provided for @dropCopyTo.
  ///
  /// In en, this message translates to:
  /// **'Copy to {name}'**
  String dropCopyTo(String name);

  /// No description provided for @dropCopyItemsTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copy 1 item to {name}} other{Copy {count} items to {name}}}'**
  String dropCopyItemsTo(int count, String name);

  /// No description provided for @dragMoveItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move 1 item} other{Move {count} items}}'**
  String dragMoveItems(int count);

  /// No description provided for @dragCopyItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copy 1 item} other{Copy {count} items}}'**
  String dragCopyItems(int count);

  /// No description provided for @dropRejectIntoItself.
  ///
  /// In en, this message translates to:
  /// **'Can\'t move a folder into itself'**
  String get dropRejectIntoItself;

  /// No description provided for @dropRejectSameFolder.
  ///
  /// In en, this message translates to:
  /// **'Already in this folder'**
  String get dropRejectSameFolder;

  /// No description provided for @dropRejectRoot.
  ///
  /// In en, this message translates to:
  /// **'The root folder can\'t hold files'**
  String get dropRejectRoot;

  /// No description provided for @dropRejectReadOnly.
  ///
  /// In en, this message translates to:
  /// **'This folder is read-only'**
  String get dropRejectReadOnly;

  /// No description provided for @dropAddedToReferencesUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Added to reference images · {count}'**
  String dropAddedToReferencesUnlimited(int count);

  /// No description provided for @dropReplacesFrame.
  ///
  /// In en, this message translates to:
  /// **'Replaces the current frame'**
  String get dropReplacesFrame;

  /// No description provided for @dropRejectNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A folder with this name is already here'**
  String get dropRejectNameTaken;

  /// No description provided for @browserDragFootnoteMac.
  ///
  /// In en, this message translates to:
  /// **'Drag onto a folder to move · hold ⌥ to copy'**
  String get browserDragFootnoteMac;

  /// No description provided for @folderOutlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder outline'**
  String get folderOutlineLabel;

  /// No description provided for @folderOutlineShowOnly.
  ///
  /// In en, this message translates to:
  /// **'Show only this folder'**
  String get folderOutlineShowOnly;

  /// No description provided for @folderOutlineRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from view'**
  String get folderOutlineRemove;

  /// No description provided for @folderOutlineReveal.
  ///
  /// In en, this message translates to:
  /// **'Reveal in folder tree'**
  String get folderOutlineReveal;

  /// No description provided for @folderOutlineReauthorize.
  ///
  /// In en, this message translates to:
  /// **'Re-authorize'**
  String get folderOutlineReauthorize;

  /// No description provided for @folderOutlineFilesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} files'**
  String folderOutlineFilesCount(int count);

  /// No description provided for @resizePane.
  ///
  /// In en, this message translates to:
  /// **'Resize pane'**
  String get resizePane;

  /// No description provided for @moveDividerLeft.
  ///
  /// In en, this message translates to:
  /// **'Move divider left'**
  String get moveDividerLeft;

  /// No description provided for @moveDividerRight.
  ///
  /// In en, this message translates to:
  /// **'Move divider right'**
  String get moveDividerRight;

  /// No description provided for @moveDividerUp.
  ///
  /// In en, this message translates to:
  /// **'Move divider up'**
  String get moveDividerUp;

  /// No description provided for @moveDividerDown.
  ///
  /// In en, this message translates to:
  /// **'Move divider down'**
  String get moveDividerDown;

  /// No description provided for @downloader.
  ///
  /// In en, this message translates to:
  /// **'Downloader'**
  String get downloader;

  /// No description provided for @imageDownloader.
  ///
  /// In en, this message translates to:
  /// **'Image Downloader'**
  String get imageDownloader;

  /// No description provided for @url.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get url;

  /// No description provided for @prefix.
  ///
  /// In en, this message translates to:
  /// **'Prefix'**
  String get prefix;

  /// No description provided for @websiteUrl.
  ///
  /// In en, this message translates to:
  /// **'Website URL'**
  String get websiteUrl;

  /// No description provided for @websiteUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.com'**
  String get websiteUrlHint;

  /// No description provided for @whatToFind.
  ///
  /// In en, this message translates to:
  /// **'What to find?'**
  String get whatToFind;

  /// No description provided for @whatToFindHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. all product gallery images'**
  String get whatToFindHint;

  /// No description provided for @analysisModel.
  ///
  /// In en, this message translates to:
  /// **'Analysis Model'**
  String get analysisModel;

  /// No description provided for @advancedOptions.
  ///
  /// In en, this message translates to:
  /// **'Advanced Options'**
  String get advancedOptions;

  /// No description provided for @analyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing...'**
  String get analyzing;

  /// No description provided for @urlRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid Website URL.'**
  String get urlRequired;

  /// No description provided for @requirementRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter what images you want to find (Requirements).'**
  String get requirementRequired;

  /// No description provided for @manualHtmlRequired.
  ///
  /// In en, this message translates to:
  /// **'Please paste the HTML content in Manual Mode.'**
  String get manualHtmlRequired;

  /// No description provided for @findImages.
  ///
  /// In en, this message translates to:
  /// **'Find Images'**
  String get findImages;

  /// No description provided for @noImagesDiscovered.
  ///
  /// In en, this message translates to:
  /// **'No images discovered yet.'**
  String get noImagesDiscovered;

  /// No description provided for @addToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to Queue'**
  String get addToQueue;

  /// No description provided for @addedToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added {count} images to download queue.'**
  String addedToQueue(int count);

  /// No description provided for @setOutputDirFirst.
  ///
  /// In en, this message translates to:
  /// **'Please set output directory in settings first.'**
  String get setOutputDirFirst;

  /// No description provided for @cookiesHint.
  ///
  /// In en, this message translates to:
  /// **'Cookies (Raw or Netscape format)'**
  String get cookiesHint;

  /// No description provided for @selectImagesToDownload.
  ///
  /// In en, this message translates to:
  /// **'Select images to download'**
  String get selectImagesToDownload;

  /// No description provided for @importCookieFile.
  ///
  /// In en, this message translates to:
  /// **'Import Cookie File'**
  String get importCookieFile;

  /// No description provided for @cookieFileInvalid.
  ///
  /// In en, this message translates to:
  /// **'Unsupported cookie file format. Please use Netscape format or raw text.'**
  String get cookieFileInvalid;

  /// No description provided for @cookieImportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully imported {count} cookies.'**
  String cookieImportSuccess(int count);

  /// No description provided for @saveOriginHtml.
  ///
  /// In en, this message translates to:
  /// **'Save Origin HTML'**
  String get saveOriginHtml;

  /// No description provided for @htmlSavedTo.
  ///
  /// In en, this message translates to:
  /// **'HTML saved to: {path}'**
  String htmlSavedTo(String path);

  /// No description provided for @manualHtmlMode.
  ///
  /// In en, this message translates to:
  /// **'Manual HTML Mode'**
  String get manualHtmlMode;

  /// No description provided for @cookieHistory.
  ///
  /// In en, this message translates to:
  /// **'Cookie History'**
  String get cookieHistory;

  /// No description provided for @noCookieHistory.
  ///
  /// In en, this message translates to:
  /// **'No cookie history saved'**
  String get noCookieHistory;

  /// No description provided for @pasteFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'Paste from Clipboard'**
  String get pasteFromClipboard;

  /// No description provided for @openRawImage.
  ///
  /// In en, this message translates to:
  /// **'Open Raw Image'**
  String get openRawImage;

  /// No description provided for @downloaderFoundSelected.
  ///
  /// In en, this message translates to:
  /// **'{found} found · {selected} selected'**
  String downloaderFoundSelected(int found, int selected);

  /// No description provided for @guideStep1Title.
  ///
  /// In en, this message translates to:
  /// **'1 · Enter a URL'**
  String get guideStep1Title;

  /// No description provided for @guideStep1Desc.
  ///
  /// In en, this message translates to:
  /// **'Paste a gallery or article page'**
  String get guideStep1Desc;

  /// No description provided for @guideStep2Title.
  ///
  /// In en, this message translates to:
  /// **'2 · Describe what to find'**
  String get guideStep2Title;

  /// No description provided for @guideStep2Desc.
  ///
  /// In en, this message translates to:
  /// **'Tell the AI which images you need'**
  String get guideStep2Desc;

  /// No description provided for @guideStep3Title.
  ///
  /// In en, this message translates to:
  /// **'3 · Pick & download'**
  String get guideStep3Title;

  /// No description provided for @guideStep3Desc.
  ///
  /// In en, this message translates to:
  /// **'Select results and queue the downloads'**
  String get guideStep3Desc;

  /// No description provided for @copyLogs.
  ///
  /// In en, this message translates to:
  /// **'Copy logs'**
  String get copyLogs;

  /// No description provided for @downloaderFoundCount.
  ///
  /// In en, this message translates to:
  /// **'{count} found'**
  String downloaderFoundCount(int count);

  /// No description provided for @downloaderAdvancedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only applies to downloads from this screen'**
  String get downloaderAdvancedSubtitle;

  /// No description provided for @copyImageUrl.
  ///
  /// In en, this message translates to:
  /// **'Copy Image URL'**
  String get copyImageUrl;

  /// No description provided for @manualHtmlEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No HTML pasted yet'**
  String get manualHtmlEmptyTitle;

  /// No description provided for @manualHtmlEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'View the page source in your browser, select all and copy, then click Paste above.'**
  String get manualHtmlEmptyDesc;

  /// No description provided for @cookieHistoryUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get cookieHistoryUse;

  /// No description provided for @cookieRetention.
  ///
  /// In en, this message translates to:
  /// **'Remember cookies'**
  String get cookieRetention;

  /// No description provided for @cookieRetentionOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get cookieRetentionOff;

  /// No description provided for @cookieRetentionWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get cookieRetentionWeek;

  /// No description provided for @cookieRetentionMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get cookieRetentionMonth;

  /// No description provided for @cookieRetentionForever.
  ///
  /// In en, this message translates to:
  /// **'Until cleared'**
  String get cookieRetentionForever;

  /// No description provided for @cookieRetentionNote.
  ///
  /// In en, this message translates to:
  /// **'Kept unencrypted on this device and never written to backups. Off forgets them now.'**
  String get cookieRetentionNote;

  /// No description provided for @cookieHistoryForget.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cookieHistoryForget;

  /// No description provided for @cookieHistoryClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get cookieHistoryClearAll;

  /// No description provided for @cookieHistoryPairs.
  ///
  /// In en, this message translates to:
  /// **'{count} pairs'**
  String cookieHistoryPairs(int count);

  /// No description provided for @cookieHistoryEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Cookies you paste are remembered here for the same site next time.'**
  String get cookieHistoryEmptyDesc;

  /// No description provided for @generationAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get generationAudio;

  /// No description provided for @generationInvalidParameter.
  ///
  /// In en, this message translates to:
  /// **'This setting is no longer valid. Choose a supported value.'**
  String get generationInvalidParameter;

  /// No description provided for @generationUnsupportedLastFrame.
  ///
  /// In en, this message translates to:
  /// **'This request does not support a last frame. Remove it to continue.'**
  String get generationUnsupportedLastFrame;

  /// No description provided for @generationMissingFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'Add a first frame before using a last frame.'**
  String get generationMissingFirstFrame;

  /// No description provided for @generationConflictingMedia.
  ///
  /// In en, this message translates to:
  /// **'Use frames or reference media for this request. Remove the conflicting inputs.'**
  String get generationConflictingMedia;

  /// No description provided for @generationSingleSource.
  ///
  /// In en, this message translates to:
  /// **'This mode needs exactly one source image.'**
  String get generationSingleSource;

  /// No description provided for @generationUpscaleSource.
  ///
  /// In en, this message translates to:
  /// **'Upscale needs at least one source image.'**
  String get generationUpscaleSource;

  /// No description provided for @generationUpscaleRatioLocked.
  ///
  /// In en, this message translates to:
  /// **'Upscale keeps the source\'s aspect ratio; choose the target resolution.'**
  String get generationUpscaleRatioLocked;

  /// No description provided for @generationMediaLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many input or output media items for this request.'**
  String get generationMediaLimit;

  /// No description provided for @generationDuplicateFrame.
  ///
  /// In en, this message translates to:
  /// **'Use one image for each frame slot.'**
  String get generationDuplicateFrame;

  /// No description provided for @generationFixedPng.
  ///
  /// In en, this message translates to:
  /// **'PNG is required for transparent output.'**
  String get generationFixedPng;

  /// No description provided for @generationStoredReset.
  ///
  /// In en, this message translates to:
  /// **'The saved value is unavailable here; the displayed default will be used.'**
  String get generationStoredReset;

  /// No description provided for @generationUnreadableMedia.
  ///
  /// In en, this message translates to:
  /// **'An input file cannot be read. Select it again.'**
  String get generationUnreadableMedia;

  /// No description provided for @generationProfile.
  ///
  /// In en, this message translates to:
  /// **'Generation profile'**
  String get generationProfile;

  /// No description provided for @generationProfileAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic profile'**
  String get generationProfileAuto;

  /// No description provided for @generationOptionDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get generationOptionDefault;

  /// No description provided for @generationIncompatibleProfile.
  ///
  /// In en, this message translates to:
  /// **'The generation profile does not match this route. Choose Automatic or a compatible profile in model settings.'**
  String get generationIncompatibleProfile;

  /// No description provided for @generationMissingEditor.
  ///
  /// In en, this message translates to:
  /// **'No editor is available for this setting.'**
  String get generationMissingEditor;

  /// No description provided for @generationLayersRatioInactive.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio is unused in layer decomposition.'**
  String get generationLayersRatioInactive;

  /// No description provided for @generationTransparentSource.
  ///
  /// In en, this message translates to:
  /// **'Select one source image with an alpha channel for transparent editing.'**
  String get generationTransparentSource;

  /// No description provided for @generationReferenceMedia.
  ///
  /// In en, this message translates to:
  /// **'Reference video / audio'**
  String get generationReferenceMedia;

  /// No description provided for @generationAddReferenceVideo.
  ///
  /// In en, this message translates to:
  /// **'Add video'**
  String get generationAddReferenceVideo;

  /// No description provided for @generationAddReferenceAudio.
  ///
  /// In en, this message translates to:
  /// **'Add audio'**
  String get generationAddReferenceAudio;

  /// No description provided for @generationUnsupportedReferenceMedia.
  ///
  /// In en, this message translates to:
  /// **'This model does not support video/audio references. Remove them to continue.'**
  String get generationUnsupportedReferenceMedia;

  /// No description provided for @generationVideoPromptLength.
  ///
  /// In en, this message translates to:
  /// **'Enter a nonempty prompt of at most 7000 characters.'**
  String get generationVideoPromptLength;

  /// No description provided for @generationFrameRatio.
  ///
  /// In en, this message translates to:
  /// **'The frame image determines the output aspect ratio.'**
  String get generationFrameRatio;

  /// No description provided for @paramPromptExpansionMode.
  ///
  /// In en, this message translates to:
  /// **'Prompt expansion'**
  String get paramPromptExpansionMode;

  /// No description provided for @promptExpansionDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get promptExpansionDisabled;

  /// No description provided for @promptExpansionBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get promptExpansionBalanced;

  /// No description provided for @promptExpansionQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality priority'**
  String get promptExpansionQuality;

  /// No description provided for @generationPromptRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a prompt or add supported reference media.'**
  String get generationPromptRequired;

  /// No description provided for @generationPromptTooLong.
  ///
  /// In en, this message translates to:
  /// **'The prompt must contain at most {count} characters.'**
  String generationPromptTooLong(int count);

  /// No description provided for @generationSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get generationSeed;

  /// No description provided for @generationRandomSeed.
  ///
  /// In en, this message translates to:
  /// **'Random (leave empty)'**
  String get generationRandomSeed;

  /// No description provided for @generationSmartDuration.
  ///
  /// In en, this message translates to:
  /// **'Smart duration'**
  String get generationSmartDuration;

  /// No description provided for @generationReferenceMediaLimits.
  ///
  /// In en, this message translates to:
  /// **'Up to {images} images, {videos} videos and {audios} audio files; {total} files total. Each clip: {min}–{seconds} s; videos and audio each total at most {seconds} s.'**
  String generationReferenceMediaLimits(
    int images,
    int videos,
    int audios,
    int total,
    int min,
    int seconds,
  );

  /// No description provided for @generationReferenceUploadHint.
  ///
  /// In en, this message translates to:
  /// **'Audio/video references use temporary cloud uploads (48 h). Video: MP4/MOV, ≤100 MB, 240–4096 px, ≥16 fps. Audio: WAV/MP3, ≤15 MB. Input video + output: ≤30 s.'**
  String get generationReferenceUploadHint;

  /// No description provided for @paramVideoTask.
  ///
  /// In en, this message translates to:
  /// **'Video task'**
  String get paramVideoTask;

  /// No description provided for @paramExtendDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get paramExtendDirection;

  /// No description provided for @videoTaskGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get videoTaskGenerate;

  /// No description provided for @videoTaskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get videoTaskEdit;

  /// No description provided for @videoTaskExtend.
  ///
  /// In en, this message translates to:
  /// **'Extend'**
  String get videoTaskExtend;

  /// No description provided for @extendDirectionBackward.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get extendDirectionBackward;

  /// No description provided for @extendDirectionForward.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get extendDirectionForward;

  /// No description provided for @extendDirectionBidirectional.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get extendDirectionBidirectional;

  /// No description provided for @generationSourceVideoRequired.
  ///
  /// In en, this message translates to:
  /// **'Select exactly one source video.'**
  String get generationSourceVideoRequired;

  /// No description provided for @generationUnsupportedVideoEdit.
  ///
  /// In en, this message translates to:
  /// **'This route does not support video editing.'**
  String get generationUnsupportedVideoEdit;

  /// No description provided for @generationUnsupportedVideoExtend.
  ///
  /// In en, this message translates to:
  /// **'This route does not support video extension.'**
  String get generationUnsupportedVideoExtend;

  /// No description provided for @generationVideoDurationBudgetExceeded.
  ///
  /// In en, this message translates to:
  /// **'Input video plus fixed output exceeds the duration budget. Reduce the output duration or select Smart.'**
  String get generationVideoDurationBudgetExceeded;

  /// No description provided for @generationUploadRegionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This region does not support temporary uploads. Use a Beijing or Singapore route.'**
  String get generationUploadRegionUnsupported;

  /// No description provided for @generationSourceVideoProbing.
  ///
  /// In en, this message translates to:
  /// **'Reading video metadata…'**
  String get generationSourceVideoProbing;

  /// No description provided for @generationSourceVideoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Video exceeds the 100 MB input limit.'**
  String get generationSourceVideoTooLarge;

  /// No description provided for @generationSourceVideoDuration.
  ///
  /// In en, this message translates to:
  /// **'Each video must be 1–15 seconds; all input videos together must be at most 15 seconds.'**
  String get generationSourceVideoDuration;

  /// No description provided for @generationSourceVideoFormat.
  ///
  /// In en, this message translates to:
  /// **'Use MP4/MOV, 240–4096 px edges, an aspect ratio within 8:1 and at least 16 fps.'**
  String get generationSourceVideoFormat;

  /// No description provided for @usageTokenBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Token breakdown'**
  String get usageTokenBreakdown;

  /// No description provided for @usageTotalTokens.
  ///
  /// In en, this message translates to:
  /// **'Total tokens'**
  String get usageTotalTokens;

  /// No description provided for @usage.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get usage;

  /// No description provided for @tokenUsageMetrics.
  ///
  /// In en, this message translates to:
  /// **'Token Usage Metrics'**
  String get tokenUsageMetrics;

  /// No description provided for @clearAllUsage.
  ///
  /// In en, this message translates to:
  /// **'Clear All Usage Data?'**
  String get clearAllUsage;

  /// No description provided for @clearUsageWarning.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete all token usage records from the database.'**
  String get clearUsageWarning;

  /// No description provided for @rangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Range: '**
  String get rangeLabel;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @lastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last Week'**
  String get lastWeek;

  /// No description provided for @lastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last Month'**
  String get lastMonth;

  /// No description provided for @thisYear.
  ///
  /// In en, this message translates to:
  /// **'This Year'**
  String get thisYear;

  /// No description provided for @inputTokens.
  ///
  /// In en, this message translates to:
  /// **'Input Tokens'**
  String get inputTokens;

  /// No description provided for @cachedInputTokens.
  ///
  /// In en, this message translates to:
  /// **'Cached Input'**
  String get cachedInputTokens;

  /// No description provided for @specBilled.
  ///
  /// In en, this message translates to:
  /// **'By spec'**
  String get specBilled;

  /// No description provided for @outputTokens.
  ///
  /// In en, this message translates to:
  /// **'Output Tokens'**
  String get outputTokens;

  /// No description provided for @cacheHitRate.
  ///
  /// In en, this message translates to:
  /// **'Cache Hit Rate'**
  String get cacheHitRate;

  /// No description provided for @cacheHitRateHint.
  ///
  /// In en, this message translates to:
  /// **'Share of input tokens served from the prompt cache'**
  String get cacheHitRateHint;

  /// No description provided for @estimatedCost.
  ///
  /// In en, this message translates to:
  /// **'Estimated Cost'**
  String get estimatedCost;

  /// No description provided for @clearDataForModel.
  ///
  /// In en, this message translates to:
  /// **'Clear Data for {modelId}?'**
  String clearDataForModel(String modelId);

  /// No description provided for @clearModelDataWarning.
  ///
  /// In en, this message translates to:
  /// **'This will delete all usage records associated with the model \"{modelId}\".'**
  String clearModelDataWarning(String modelId);

  /// No description provided for @clearModelData.
  ///
  /// In en, this message translates to:
  /// **'Clear Model Data'**
  String get clearModelData;

  /// No description provided for @usageByGroup.
  ///
  /// In en, this message translates to:
  /// **'Usage by Group'**
  String get usageByGroup;

  /// No description provided for @usageColumnDetail.
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get usageColumnDetail;

  /// No description provided for @usageColumnTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get usageColumnTime;

  /// No description provided for @usageColumnCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get usageColumnCost;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @usageRecordCount.
  ///
  /// In en, this message translates to:
  /// **'{count} records'**
  String usageRecordCount(int count);

  /// No description provided for @usageItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String usageItemCount(int count);

  /// No description provided for @noUsageInRange.
  ///
  /// In en, this message translates to:
  /// **'No usage data in the selected range.'**
  String get noUsageInRange;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get loadMore;

  /// No description provided for @invalidPriceValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid non-negative number'**
  String get invalidPriceValue;

  /// No description provided for @usageLoadingRecords.
  ///
  /// In en, this message translates to:
  /// **'Totalling usage records…'**
  String get usageLoadingRecords;

  /// No description provided for @noUsageInRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Try another range, or run a task first.'**
  String get noUsageInRangeHint;

  /// No description provided for @usageLoadMoreStatus.
  ///
  /// In en, this message translates to:
  /// **'{pageSize} per page · {shown} / {total} shown'**
  String usageLoadMoreStatus(int pageSize, int shown, int total);

  /// No description provided for @usageUnitsImage.
  ///
  /// In en, this message translates to:
  /// **'{n} images'**
  String usageUnitsImage(String n);

  /// No description provided for @usageUnitsSecond.
  ///
  /// In en, this message translates to:
  /// **'{n} s'**
  String usageUnitsSecond(String n);

  /// No description provided for @usageUnitsClip.
  ///
  /// In en, this message translates to:
  /// **'{n} clips'**
  String usageUnitsClip(String n);

  /// No description provided for @usageRequests.
  ///
  /// In en, this message translates to:
  /// **'{n} req'**
  String usageRequests(int n);

  /// No description provided for @usageSpecColumn.
  ///
  /// In en, this message translates to:
  /// **'Spec'**
  String get usageSpecColumn;

  /// No description provided for @usageSpecInputImages.
  ///
  /// In en, this message translates to:
  /// **'input ×{n}'**
  String usageSpecInputImages(int n);

  /// No description provided for @usageInputSentCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 image} other{{n} images}}'**
  String usageInputSentCount(int n);

  /// No description provided for @usageInputFreeCount.
  ///
  /// In en, this message translates to:
  /// **'{n} free'**
  String usageInputFreeCount(int n);

  /// No description provided for @usageOutputAmount.
  ///
  /// In en, this message translates to:
  /// **'Output cost'**
  String get usageOutputAmount;

  /// No description provided for @usageInputAmount.
  ///
  /// In en, this message translates to:
  /// **'Input cost'**
  String get usageInputAmount;

  /// No description provided for @usageUnmatched.
  ///
  /// In en, this message translates to:
  /// **'{n} requests matched no rate and were billed at 0'**
  String usageUnmatched(int n);

  /// No description provided for @usageGoFixRates.
  ///
  /// In en, this message translates to:
  /// **'Add rates'**
  String get usageGoFixRates;

  /// No description provided for @usageUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get usageUnitPrice;

  /// No description provided for @usageReportedCost.
  ///
  /// In en, this message translates to:
  /// **'Reported cost'**
  String get usageReportedCost;

  /// No description provided for @usageTableEstimate.
  ///
  /// In en, this message translates to:
  /// **'Table estimate'**
  String get usageTableEstimate;

  /// No description provided for @usageIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete cost'**
  String get usageIncomplete;

  /// No description provided for @usagePending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting billing evidence'**
  String get usagePending;

  /// No description provided for @usageAccountingNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated totals include known items only; incomplete or pending rows are not confirmed charges.'**
  String get usageAccountingNote;

  /// No description provided for @models.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get models;

  /// No description provided for @feeManagement.
  ///
  /// In en, this message translates to:
  /// **'Fee Management'**
  String get feeManagement;

  /// No description provided for @modelsTab.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get modelsTab;

  /// No description provided for @channelsTab.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channelsTab;

  /// No description provided for @addChannel.
  ///
  /// In en, this message translates to:
  /// **'Add Channel'**
  String get addChannel;

  /// No description provided for @editChannel.
  ///
  /// In en, this message translates to:
  /// **'Edit Channel'**
  String get editChannel;

  /// No description provided for @basicInfo.
  ///
  /// In en, this message translates to:
  /// **'Basic Info'**
  String get basicInfo;

  /// No description provided for @configuration.
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get configuration;

  /// No description provided for @tagAndAppearance.
  ///
  /// In en, this message translates to:
  /// **'Tag & Appearance'**
  String get tagAndAppearance;

  /// No description provided for @billing.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get billing;

  /// No description provided for @channelType.
  ///
  /// In en, this message translates to:
  /// **'Channel Type'**
  String get channelType;

  /// No description provided for @probeChannel.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get probeChannel;

  /// No description provided for @probeOk.
  ///
  /// In en, this message translates to:
  /// **'Connected and authenticated'**
  String get probeOk;

  /// No description provided for @probeModels.
  ///
  /// In en, this message translates to:
  /// **'models found'**
  String get probeModels;

  /// No description provided for @probeConnectedNoModels.
  ///
  /// In en, this message translates to:
  /// **'Connected — this endpoint has no model list, which is normal for some relays.'**
  String get probeConnectedNoModels;

  /// No description provided for @probeAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'The endpoint answered, but rejected the API key.'**
  String get probeAuthFailed;

  /// No description provided for @probeNotAnApi.
  ///
  /// In en, this message translates to:
  /// **'The URL answered with something that is not this API (an HTML page?) — check the base URL.'**
  String get probeNotAnApi;

  /// No description provided for @probeUnreachable.
  ///
  /// In en, this message translates to:
  /// **'No answer from the endpoint'**
  String get probeUnreachable;

  /// No description provided for @probeNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Connection test is not available for this channel type.'**
  String get probeNotSupported;

  /// No description provided for @enableDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Enable Model Discovery'**
  String get enableDiscovery;

  /// No description provided for @filterModels.
  ///
  /// In en, this message translates to:
  /// **'Filter models...'**
  String get filterModels;

  /// No description provided for @tagColor.
  ///
  /// In en, this message translates to:
  /// **'Tag Color'**
  String get tagColor;

  /// No description provided for @deleteChannelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete channel \"{name}\"? Its models will be deleted too.'**
  String deleteChannelConfirm(String name);

  /// No description provided for @modelManager.
  ///
  /// In en, this message translates to:
  /// **'Model Manager'**
  String get modelManager;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @addModel.
  ///
  /// In en, this message translates to:
  /// **'Add Model'**
  String get addModel;

  /// No description provided for @editModel.
  ///
  /// In en, this message translates to:
  /// **'Edit Model'**
  String get editModel;

  /// No description provided for @noModelsConfigured.
  ///
  /// In en, this message translates to:
  /// **'No models configured'**
  String get noModelsConfigured;

  /// No description provided for @countModels.
  ///
  /// In en, this message translates to:
  /// **'{count} Models'**
  String countModels(int count);

  /// No description provided for @deleteModel.
  ///
  /// In en, this message translates to:
  /// **'Delete Model'**
  String get deleteModel;

  /// No description provided for @deleteModelConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Model?'**
  String get deleteModelConfirmTitle;

  /// No description provided for @deleteModelConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deleteModelConfirmMessage(String name);

  /// No description provided for @modelIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Model ID'**
  String get modelIdLabel;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get displayName;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @tag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tag;

  /// No description provided for @billingMode.
  ///
  /// In en, this message translates to:
  /// **'Billing Mode'**
  String get billingMode;

  /// No description provided for @perToken.
  ///
  /// In en, this message translates to:
  /// **'Per token'**
  String get perToken;

  /// No description provided for @perRequest.
  ///
  /// In en, this message translates to:
  /// **'Per request'**
  String get perRequest;

  /// No description provided for @requestCount.
  ///
  /// In en, this message translates to:
  /// **'Request Count'**
  String get requestCount;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// No description provided for @feeGroups.
  ///
  /// In en, this message translates to:
  /// **'Fee Groups'**
  String get feeGroups;

  /// No description provided for @feeGroup.
  ///
  /// In en, this message translates to:
  /// **'Fee Group'**
  String get feeGroup;

  /// No description provided for @channels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channels;

  /// No description provided for @channel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get channel;

  /// No description provided for @noFeeGroup.
  ///
  /// In en, this message translates to:
  /// **'No Fee Group'**
  String get noFeeGroup;

  /// No description provided for @inputPrice.
  ///
  /// In en, this message translates to:
  /// **'Input Price (\$/M Tokens)'**
  String get inputPrice;

  /// No description provided for @cacheInputPrice.
  ///
  /// In en, this message translates to:
  /// **'Cached Input Price (\$/M Tokens)'**
  String get cacheInputPrice;

  /// No description provided for @cacheInputPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to bill cache hits at the input price'**
  String get cacheInputPriceHint;

  /// No description provided for @requestPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Billed per successful request, independent of token usage.'**
  String get requestPriceHint;

  /// No description provided for @cachePriceFollowsInput.
  ///
  /// In en, this message translates to:
  /// **'Cache hits are billed at the input price'**
  String get cachePriceFollowsInput;

  /// No description provided for @outputPrice.
  ///
  /// In en, this message translates to:
  /// **'Output Price (\$/M Tokens)'**
  String get outputPrice;

  /// No description provided for @requestPrice.
  ///
  /// In en, this message translates to:
  /// **'Request Price (\$/Req)'**
  String get requestPrice;

  /// No description provided for @priceLabelInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get priceLabelInput;

  /// No description provided for @priceLabelCache.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get priceLabelCache;

  /// No description provided for @priceLabelOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get priceLabelOutput;

  /// No description provided for @priceLabelRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get priceLabelRequest;

  /// No description provided for @addFeeGroup.
  ///
  /// In en, this message translates to:
  /// **'Add Fee Group'**
  String get addFeeGroup;

  /// No description provided for @editFeeGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit Fee Group'**
  String get editFeeGroup;

  /// No description provided for @deleteFeeGroupConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete Fee Group \"{name}\"?'**
  String deleteFeeGroupConfirm(String name);

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get groupName;

  /// No description provided for @fetchModels.
  ///
  /// In en, this message translates to:
  /// **'Fetch Models'**
  String get fetchModels;

  /// No description provided for @discoveringModels.
  ///
  /// In en, this message translates to:
  /// **'Discovering Models...'**
  String get discoveringModels;

  /// No description provided for @selectModelsToAdd.
  ///
  /// In en, this message translates to:
  /// **'Select models to add'**
  String get selectModelsToAdd;

  /// No description provided for @searchModels.
  ///
  /// In en, this message translates to:
  /// **'Search model name or ID...'**
  String get searchModels;

  /// No description provided for @modelsDiscovered.
  ///
  /// In en, this message translates to:
  /// **'{count} models discovered'**
  String modelsDiscovered(int count);

  /// No description provided for @addSelected.
  ///
  /// In en, this message translates to:
  /// **'Add Selected ({count})'**
  String addSelected(int count);

  /// No description provided for @alreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'Already Added'**
  String get alreadyAdded;

  /// No description provided for @noNewModelsFound.
  ///
  /// In en, this message translates to:
  /// **'No new models found.'**
  String get noNewModelsFound;

  /// No description provided for @fetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to fetch models: {error}'**
  String fetchFailed(String error);

  /// No description provided for @stepProvider.
  ///
  /// In en, this message translates to:
  /// **'Choose Provider'**
  String get stepProvider;

  /// No description provided for @protocolOpenAIDesc.
  ///
  /// In en, this message translates to:
  /// **'Standard OpenAI REST API compatibility'**
  String get protocolOpenAIDesc;

  /// No description provided for @protocolGoogleDesc.
  ///
  /// In en, this message translates to:
  /// **'Official Google Gemini REST API'**
  String get protocolGoogleDesc;

  /// No description provided for @protocolMidjourney.
  ///
  /// In en, this message translates to:
  /// **'Midjourney Proxy'**
  String get protocolMidjourney;

  /// No description provided for @protocolMidjourneyDesc.
  ///
  /// In en, this message translates to:
  /// **'midjourney-proxy / NewAPI /mj/* surface'**
  String get protocolMidjourneyDesc;

  /// No description provided for @protocolAnthropicDesc.
  ///
  /// In en, this message translates to:
  /// **'Native /v1/messages surface (Claude)'**
  String get protocolAnthropicDesc;

  /// No description provided for @midjourneyEndpointHint.
  ///
  /// In en, this message translates to:
  /// **'Host root (e.g. https://your-newapi.com). /mj/* paths are added automatically.'**
  String get midjourneyEndpointHint;

  /// No description provided for @providerDashScopeDesc.
  ///
  /// In en, this message translates to:
  /// **'dashscope.aliyuncs.com/compatible-mode · OpenAI-shaped requests · Qwen chat + native qwen-image / wan images + wan video'**
  String get providerDashScopeDesc;

  /// No description provided for @providerDashScopeCompat.
  ///
  /// In en, this message translates to:
  /// **'Alibaba DashScope (OpenAI compatible)'**
  String get providerDashScopeCompat;

  /// No description provided for @providerVolcengineArk.
  ///
  /// In en, this message translates to:
  /// **'Volcengine Ark'**
  String get providerVolcengineArk;

  /// No description provided for @providerGoogleCloud.
  ///
  /// In en, this message translates to:
  /// **'Google Cloud (Vertex AI)'**
  String get providerGoogleCloud;

  /// No description provided for @providerDashScopeNative.
  ///
  /// In en, this message translates to:
  /// **'Alibaba DashScope (native)'**
  String get providerDashScopeNative;

  /// No description provided for @providerDashScopeNativeDesc.
  ///
  /// In en, this message translates to:
  /// **'dashscope.aliyuncs.com/api/v1 · Alibaba\'s own request format · the only route for qwen-audio'**
  String get providerDashScopeNativeDesc;

  /// No description provided for @providerCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom Provider'**
  String get providerCustom;

  /// No description provided for @providerCustomDesc.
  ///
  /// In en, this message translates to:
  /// **'Self-hosted or 3rd party provider'**
  String get providerCustomDesc;

  /// No description provided for @stepConnection.
  ///
  /// In en, this message translates to:
  /// **'Endpoint & key'**
  String get stepConnection;

  /// No description provided for @moreColors.
  ///
  /// In en, this message translates to:
  /// **'More colors'**
  String get moreColors;

  /// No description provided for @protocolXai.
  ///
  /// In en, this message translates to:
  /// **'xAI (Grok) API'**
  String get protocolXai;

  /// No description provided for @providerXaiOfficialDesc.
  ///
  /// In en, this message translates to:
  /// **'api.x.ai · Grok chat + native Imagine video'**
  String get providerXaiOfficialDesc;

  /// No description provided for @providerNewApiOpenAI.
  ///
  /// In en, this message translates to:
  /// **'New API (OpenAI format)'**
  String get providerNewApiOpenAI;

  /// No description provided for @providerNewApiOpenAIResponses.
  ///
  /// In en, this message translates to:
  /// **'New API (OpenAI Responses format)'**
  String get providerNewApiOpenAIResponses;

  /// No description provided for @providerNewApiGemini.
  ///
  /// In en, this message translates to:
  /// **'New API (Gemini format)'**
  String get providerNewApiGemini;

  /// No description provided for @providerNewApiDesc.
  ///
  /// In en, this message translates to:
  /// **'New API relay · bearer-token auth'**
  String get providerNewApiDesc;

  /// No description provided for @providerNewApiAnthropic.
  ///
  /// In en, this message translates to:
  /// **'New API (Anthropic format)'**
  String get providerNewApiAnthropic;

  /// No description provided for @providerMiniMaxAnthropic.
  ///
  /// In en, this message translates to:
  /// **'MiniMax (Anthropic format)'**
  String get providerMiniMaxAnthropic;

  /// No description provided for @providerMiniMaxDesc.
  ///
  /// In en, this message translates to:
  /// **'OpenAI-compatible /v1 endpoint'**
  String get providerMiniMaxDesc;

  /// No description provided for @providerVolcengineArkDesc.
  ///
  /// In en, this message translates to:
  /// **'Seedream image generation · Doubao chat'**
  String get providerVolcengineArkDesc;

  /// No description provided for @providerGoogleCloudDesc.
  ///
  /// In en, this message translates to:
  /// **'aiplatform.googleapis.com · Express / Project'**
  String get providerGoogleCloudDesc;

  /// No description provided for @newApiBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'New API Base URL'**
  String get newApiBaseUrl;

  /// No description provided for @newApiBaseHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your New API host; the version path is added automatically'**
  String get newApiBaseHint;

  /// No description provided for @openaiV1Hint.
  ///
  /// In en, this message translates to:
  /// **'Hint: OpenAI compatible endpoints usually end with \'/v1\''**
  String get openaiV1Hint;

  /// No description provided for @googleV1BetaHint.
  ///
  /// In en, this message translates to:
  /// **'Hint: Google GenAI endpoints usually end with \'/v1beta\''**
  String get googleV1BetaHint;

  /// No description provided for @anthropicV1Hint.
  ///
  /// In en, this message translates to:
  /// **'Hint: Anthropic endpoints usually end with \'/v1\''**
  String get anthropicV1Hint;

  /// No description provided for @dashscopeApiV1Hint.
  ///
  /// In en, this message translates to:
  /// **'Hint: DashScope native endpoints end with \'/api/v1\''**
  String get dashscopeApiV1Hint;

  /// No description provided for @apiKeyStorageNotice.
  ///
  /// In en, this message translates to:
  /// **'Stored unencrypted in this app\'s database on this device, protected only by your account\'s file permissions. Never written to backups; sent only to this provider.'**
  String get apiKeyStorageNotice;

  /// No description provided for @serviceAccountImport.
  ///
  /// In en, this message translates to:
  /// **'Import service account JSON'**
  String get serviceAccountImport;

  /// No description provided for @serviceAccountLoaded.
  ///
  /// In en, this message translates to:
  /// **'Service account {email} · project {project}. Access tokens are issued automatically.'**
  String serviceAccountLoaded(String email, String project);

  /// No description provided for @serviceAccountInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Google Cloud service account key.'**
  String get serviceAccountInvalid;

  /// No description provided for @vertexAuthTitle.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get vertexAuthTitle;

  /// No description provided for @vertexAuthExpress.
  ///
  /// In en, this message translates to:
  /// **'Express · API key'**
  String get vertexAuthExpress;

  /// No description provided for @vertexAuthExpressDesc.
  ///
  /// In en, this message translates to:
  /// **'One key, no project needed. Good for a quick trial.'**
  String get vertexAuthExpressDesc;

  /// No description provided for @vertexAuthSa.
  ///
  /// In en, this message translates to:
  /// **'Service account · OAuth'**
  String get vertexAuthSa;

  /// No description provided for @vertexAuthSaDesc.
  ///
  /// In en, this message translates to:
  /// **'Import a service account JSON; short-lived tokens are issued automatically.'**
  String get vertexAuthSaDesc;

  /// No description provided for @vertexFactNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project ID'**
  String get vertexFactNoProject;

  /// No description provided for @vertexFactRegionByKey.
  ///
  /// In en, this message translates to:
  /// **'Region set by the key'**
  String get vertexFactRegionByKey;

  /// No description provided for @vertexFactNoInteractions.
  ///
  /// In en, this message translates to:
  /// **'No Interactions'**
  String get vertexFactNoInteractions;

  /// No description provided for @vertexFactProjectEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Project endpoint'**
  String get vertexFactProjectEndpoint;

  /// No description provided for @vertexFactGlobalRegional.
  ///
  /// In en, this message translates to:
  /// **'global / regional'**
  String get vertexFactGlobalRegional;

  /// No description provided for @vertexFactInteractions.
  ///
  /// In en, this message translates to:
  /// **'Interactions supported'**
  String get vertexFactInteractions;

  /// No description provided for @vertexExpressSection.
  ///
  /// In en, this message translates to:
  /// **'Express credential'**
  String get vertexExpressSection;

  /// No description provided for @vertexKeyFormatExpress.
  ///
  /// In en, this message translates to:
  /// **'Express key (AQ.)'**
  String get vertexKeyFormatExpress;

  /// No description provided for @vertexKeyFormatGcp.
  ///
  /// In en, this message translates to:
  /// **'GCP API key (AIza…)'**
  String get vertexKeyFormatGcp;

  /// No description provided for @vertexKeyFormatJson.
  ///
  /// In en, this message translates to:
  /// **'This is JSON — switch to Service account'**
  String get vertexKeyFormatJson;

  /// No description provided for @vertexKeyFormatOther.
  ///
  /// In en, this message translates to:
  /// **'Unusual format'**
  String get vertexKeyFormatOther;

  /// No description provided for @vertexKeyChars.
  ///
  /// In en, this message translates to:
  /// **'{n} characters'**
  String vertexKeyChars(int n);

  /// No description provided for @vertexKeyHeader.
  ///
  /// In en, this message translates to:
  /// **'Header x-goog-api-key'**
  String get vertexKeyHeader;

  /// No description provided for @vertexExpressRegionWarning.
  ///
  /// In en, this message translates to:
  /// **'Express routes requests to the key\'s default region (e.g. asia-southeast1). Models served only on global, such as gemini-nano-banana-3, return 404 — use a service account for those.'**
  String get vertexExpressRegionWarning;

  /// No description provided for @vertexSaSection.
  ///
  /// In en, this message translates to:
  /// **'Service account credential'**
  String get vertexSaSection;

  /// No description provided for @vertexRegionLabel.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get vertexRegionLabel;

  /// No description provided for @vertexRegionGlobalDefault.
  ///
  /// In en, this message translates to:
  /// **'global (default)'**
  String get vertexRegionGlobalDefault;

  /// No description provided for @vertexRegionHint.
  ///
  /// In en, this message translates to:
  /// **'The project is read from the JSON and written into every address; the region changes the host and path. The newest models (e.g. gemini-nano-banana-3) are served only on global; Interactions accepts global, us and eu.'**
  String get vertexRegionHint;

  /// No description provided for @vertexRegionNoProject.
  ///
  /// In en, this message translates to:
  /// **'This key has no project_id, so addresses cannot be filled in automatically — edit the paths by hand.'**
  String get vertexRegionNoProject;

  /// No description provided for @vertexSaDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the service account JSON file'**
  String get vertexSaDropTitle;

  /// No description provided for @vertexSaDropNote.
  ///
  /// In en, this message translates to:
  /// **'Parsed on this device. The private key is used only for signing; it is never shown or uploaded.'**
  String get vertexSaDropNote;

  /// No description provided for @vertexSaPick.
  ///
  /// In en, this message translates to:
  /// **'Choose JSON file…'**
  String get vertexSaPick;

  /// No description provided for @vertexSaPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste JSON'**
  String get vertexSaPaste;

  /// No description provided for @vertexSaParse.
  ///
  /// In en, this message translates to:
  /// **'Parse'**
  String get vertexSaParse;

  /// No description provided for @vertexSaImported.
  ///
  /// In en, this message translates to:
  /// **'Imported credential'**
  String get vertexSaImported;

  /// No description provided for @vertexSaReimport.
  ///
  /// In en, this message translates to:
  /// **'Re-import'**
  String get vertexSaReimport;

  /// No description provided for @vertexSaRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get vertexSaRemove;

  /// No description provided for @vertexSaShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get vertexSaShow;

  /// No description provided for @vertexSaHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get vertexSaHide;

  /// No description provided for @vertexSaType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get vertexSaType;

  /// No description provided for @vertexSaProject.
  ///
  /// In en, this message translates to:
  /// **'Project ID'**
  String get vertexSaProject;

  /// No description provided for @vertexSaEmail.
  ///
  /// In en, this message translates to:
  /// **'Service account e-mail'**
  String get vertexSaEmail;

  /// No description provided for @vertexSaKeyId.
  ///
  /// In en, this message translates to:
  /// **'Private key ID'**
  String get vertexSaKeyId;

  /// No description provided for @vertexSaPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get vertexSaPrivateKey;

  /// No description provided for @vertexSaTokenUri.
  ///
  /// In en, this message translates to:
  /// **'Token URI'**
  String get vertexSaTokenUri;

  /// No description provided for @vertexSaUniverse.
  ///
  /// In en, this message translates to:
  /// **'Universe'**
  String get vertexSaUniverse;

  /// No description provided for @vertexSaScope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get vertexSaScope;

  /// No description provided for @vertexSaPrivateKeySummary.
  ///
  /// In en, this message translates to:
  /// **'RSA · about {n} bytes'**
  String vertexSaPrivateKeySummary(int n);

  /// No description provided for @vertexSaCheckFields.
  ///
  /// In en, this message translates to:
  /// **'Required fields present'**
  String get vertexSaCheckFields;

  /// No description provided for @vertexSaCheckPem.
  ///
  /// In en, this message translates to:
  /// **'Private key PEM structure valid'**
  String get vertexSaCheckPem;

  /// No description provided for @vertexSaCheckPemBad.
  ///
  /// In en, this message translates to:
  /// **'Private key PEM structure invalid'**
  String get vertexSaCheckPemBad;

  /// No description provided for @vertexSaCheckEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail is an IAM service account'**
  String get vertexSaCheckEmail;

  /// No description provided for @vertexSaCheckEmailWarn.
  ///
  /// In en, this message translates to:
  /// **'E-mail is not *.iam.gserviceaccount.com'**
  String get vertexSaCheckEmailWarn;

  /// No description provided for @vertexSaCheckTokenUri.
  ///
  /// In en, this message translates to:
  /// **'Token URI is Google\'s'**
  String get vertexSaCheckTokenUri;

  /// No description provided for @vertexSaCheckTokenUriWarn.
  ///
  /// In en, this message translates to:
  /// **'Token URI is not a Google domain'**
  String get vertexSaCheckTokenUriWarn;

  /// No description provided for @vertexSaCheckExchange.
  ///
  /// In en, this message translates to:
  /// **'Token exchange'**
  String get vertexSaCheckExchange;

  /// No description provided for @vertexSaCheckExchangeHint.
  ///
  /// In en, this message translates to:
  /// **'Use Test connection to sign locally and exchange a token with oauth2.googleapis.com.'**
  String get vertexSaCheckExchangeHint;

  /// No description provided for @vertexSaPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The preview hides secrets. The full JSON is stored compacted in this device\'s database (the API key field).'**
  String get vertexSaPrivacy;

  /// No description provided for @vertexSaWrongType.
  ///
  /// In en, this message translates to:
  /// **'\"type\" should be service_account — this may be an OAuth client or user credential file.'**
  String get vertexSaWrongType;

  /// No description provided for @vertexSaTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get vertexSaTest;

  /// No description provided for @vertexSaNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified yet'**
  String get vertexSaNotVerified;

  /// No description provided for @nameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. My Production API'**
  String get nameHint;

  /// No description provided for @enableDiscoveryDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically list available models from this endpoint'**
  String get enableDiscoveryDesc;

  /// No description provided for @tagHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. GPT4, Local, etc.'**
  String get tagHint;

  /// No description provided for @previewReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to add this channel?'**
  String get previewReady;

  /// No description provided for @feeGroupDesc.
  ///
  /// In en, this message translates to:
  /// **'Define billing standards for models to accurately calculate usage costs.'**
  String get feeGroupDesc;

  /// No description provided for @noFeeGroups.
  ///
  /// In en, this message translates to:
  /// **'No fee groups created yet'**
  String get noFeeGroups;

  /// No description provided for @feeGroupModelCount.
  ///
  /// In en, this message translates to:
  /// **'{count} models'**
  String feeGroupModelCount(int count);

  /// No description provided for @feeGroupUnused.
  ///
  /// In en, this message translates to:
  /// **'Not used by any model'**
  String get feeGroupUnused;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @modelsAndChannelsCount.
  ///
  /// In en, this message translates to:
  /// **'{models} models · {channels} channels'**
  String modelsAndChannelsCount(int models, int channels);

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect All'**
  String get deselectAll;

  /// No description provided for @capabilities.
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get capabilities;

  /// No description provided for @capabilityStreamingShort.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get capabilityStreamingShort;

  /// No description provided for @capabilityStandardShort.
  ///
  /// In en, this message translates to:
  /// **'Standard requests'**
  String get capabilityStandardShort;

  /// No description provided for @supportsStreaming.
  ///
  /// In en, this message translates to:
  /// **'Supports Streaming'**
  String get supportsStreaming;

  /// No description provided for @supportsStreamingDesc.
  ///
  /// In en, this message translates to:
  /// **'Enable if the model supports server-sent events'**
  String get supportsStreamingDesc;

  /// No description provided for @supportsStandardRequest.
  ///
  /// In en, this message translates to:
  /// **'Supports Standard Request'**
  String get supportsStandardRequest;

  /// No description provided for @supportsStandardRequestDesc.
  ///
  /// In en, this message translates to:
  /// **'Enable for standard JSON/REST requests'**
  String get supportsStandardRequestDesc;

  /// No description provided for @contextWindow.
  ///
  /// In en, this message translates to:
  /// **'Context Window'**
  String get contextWindow;

  /// No description provided for @contextUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get contextUnset;

  /// No description provided for @contextUnsetDesc.
  ///
  /// In en, this message translates to:
  /// **'Use conservative defaults — pick this when you do not know the model\'s real limit.'**
  String get contextUnsetDesc;

  /// No description provided for @contextSpecify.
  ///
  /// In en, this message translates to:
  /// **'Specify'**
  String get contextSpecify;

  /// No description provided for @contextUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get contextUnlimited;

  /// No description provided for @contextUnlimitedDesc.
  ///
  /// In en, this message translates to:
  /// **'Send all candidates in one request, and never cap the Prompt Assistant by window size.'**
  String get contextUnlimitedDesc;

  /// No description provided for @contextMax.
  ///
  /// In en, this message translates to:
  /// **'Max context'**
  String get contextMax;

  /// No description provided for @contextTokens.
  ///
  /// In en, this message translates to:
  /// **'{size} tokens'**
  String contextTokens(String size);

  /// No description provided for @contextWindowHint.
  ///
  /// In en, this message translates to:
  /// **'Used to batch images per request, and to budget the Prompt Assistant\'s knowledge-base reads and summarization.'**
  String get contextWindowHint;

  /// No description provided for @contextSliderHint.
  ///
  /// In en, this message translates to:
  /// **'Nine presets from 8k to 1M. A drag snaps onto a nearby preset; tap a tick label to jump to it; the field takes 128k or 1m shorthand, ↑↓ step through presets and ⇧↑↓ only the major ones. A typed value wins and rests between two presets in proportion.'**
  String get contextSliderHint;

  /// No description provided for @contextTokensUnit.
  ///
  /// In en, this message translates to:
  /// **'tokens'**
  String get contextTokensUnit;

  /// No description provided for @outputCap.
  ///
  /// In en, this message translates to:
  /// **'Max Output'**
  String get outputCap;

  /// No description provided for @outputCapAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get outputCapAuto;

  /// No description provided for @outputCapSpecify.
  ///
  /// In en, this message translates to:
  /// **'Specify'**
  String get outputCapSpecify;

  /// No description provided for @outputCapAutoDesc.
  ///
  /// In en, this message translates to:
  /// **'No cap is sent; the host decides. Relays often default to 4k–8k while one Prompt Assistant delivery runs 6–8k tokens — switch to Specify if replies get cut off.'**
  String get outputCapAutoDesc;

  /// No description provided for @outputCapAutoAnthropicDesc.
  ///
  /// In en, this message translates to:
  /// **'The Anthropic format requires a cap, so 8192 is sent when none is set. Thinking and the answer share it — with reasoning on, 32k or more is advisable.'**
  String get outputCapAutoAnthropicDesc;

  /// No description provided for @outputCapSpecifyDesc.
  ///
  /// In en, this message translates to:
  /// **'Sent with every request; thinking and the answer share it. Below 8k the Prompt Assistant is likely to be cut off. Claude and GPT-5 take 64k–128k.'**
  String get outputCapSpecifyDesc;

  /// No description provided for @outputCapSliderHint.
  ///
  /// In en, this message translates to:
  /// **'Six presets from 4k to 128k. The field takes 64k shorthand and ←→ step through the presets; a typed value wins.'**
  String get outputCapSliderHint;

  /// No description provided for @outputCapSpecifyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive whole number; blank or 0 can\'t be saved.'**
  String get outputCapSpecifyInvalid;

  /// No description provided for @outputCapExceedsWindow.
  ///
  /// In en, this message translates to:
  /// **'Not below the context window ({window} tokens). The part beyond the window never takes effect: hosted endpoints refuse the request, local runtimes truncate silently. It can be saved — check both figures.'**
  String outputCapExceedsWindow(String window);

  /// No description provided for @outputCapDefault.
  ///
  /// In en, this message translates to:
  /// **'default {size}'**
  String outputCapDefault(String size);

  /// No description provided for @outputCapChip.
  ///
  /// In en, this message translates to:
  /// **'Out {size}'**
  String outputCapChip(String size);

  /// No description provided for @outputCapThinkingHint.
  ///
  /// In en, this message translates to:
  /// **'Reasoning is on for this model, and its thinking tokens count against this cap before the answer does — leave room above what the answer needs.'**
  String get outputCapThinkingHint;

  /// No description provided for @outputCapStarvesThinking.
  ///
  /// In en, this message translates to:
  /// **'Below {min} tokens an Anthropic-format model cannot fit a thinking budget, so the request goes out without thinking at all — silently.'**
  String outputCapStarvesThinking(String min);

  /// No description provided for @contextPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get contextPresets;

  /// No description provided for @contextStatusPreset.
  ///
  /// In en, this message translates to:
  /// **'= {label} · preset'**
  String contextStatusPreset(String label);

  /// No description provided for @contextStatusBetween.
  ///
  /// In en, this message translates to:
  /// **'≈ {lo}–{hi}'**
  String contextStatusBetween(String lo, String hi);

  /// No description provided for @contextStatusBelow.
  ///
  /// In en, this message translates to:
  /// **'< {label}'**
  String contextStatusBelow(String label);

  /// No description provided for @contextStatusAbove.
  ///
  /// In en, this message translates to:
  /// **'> {label}'**
  String contextStatusAbove(String label);

  /// No description provided for @forceViewAllImages.
  ///
  /// In en, this message translates to:
  /// **'View all reference images'**
  String get forceViewAllImages;

  /// No description provided for @forceViewAllImagesDesc.
  ///
  /// In en, this message translates to:
  /// **'Agents must view every reference image before delivering a result. Recommended for small local models.'**
  String get forceViewAllImagesDesc;

  /// No description provided for @reasoningEffort.
  ///
  /// In en, this message translates to:
  /// **'Reasoning Effort'**
  String get reasoningEffort;

  /// No description provided for @reasoningEffortDesc.
  ///
  /// In en, this message translates to:
  /// **'How hard the model should think before answering. Default sends nothing (the endpoint decides); other levels cost output tokens. OpenAI- and Anthropic-format channels. On Anthropic-format channels the level goes out as output_config.effort for Claude 4.6 and later; Max is accepted only by the newest models, and a 400 naming the level means pick a lower one.'**
  String get reasoningEffortDesc;

  /// No description provided for @reasoningEffortDefault.
  ///
  /// In en, this message translates to:
  /// **'Default (send nothing)'**
  String get reasoningEffortDefault;

  /// No description provided for @reasoningEffortOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reasoningEffortOff;

  /// No description provided for @reasoningEffortLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get reasoningEffortLow;

  /// No description provided for @reasoningEffortMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get reasoningEffortMedium;

  /// No description provided for @reasoningEffortHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get reasoningEffortHigh;

  /// No description provided for @reasoningEffortMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get reasoningEffortMax;

  /// No description provided for @reasoningEffortDefaultShort.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get reasoningEffortDefaultShort;

  /// No description provided for @reasoningEffortOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get reasoningEffortOn;

  /// No description provided for @enableThinking.
  ///
  /// In en, this message translates to:
  /// **'Extended thinking'**
  String get enableThinking;

  /// No description provided for @enableThinkingDesc.
  ///
  /// In en, this message translates to:
  /// **'Let the model reason before answering. Costs output tokens; Anthropic-format channels only.'**
  String get enableThinkingDesc;

  /// No description provided for @enableWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Host web search'**
  String get enableWebSearch;

  /// No description provided for @enableWebSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Let the provider run its own web searches mid-answer. Billed as extra tokens and fetches pages on your behalf.'**
  String get enableWebSearchDesc;

  /// No description provided for @serverSession.
  ///
  /// In en, this message translates to:
  /// **'Server-side sessions'**
  String get serverSession;

  /// No description provided for @responsesServerSessionDesc.
  ///
  /// In en, this message translates to:
  /// **'Allow this provider to save and continue the conversation. Turning this off replays local history and leaves stored records on the server. Compatible providers must support this feature.'**
  String get responsesServerSessionDesc;

  /// No description provided for @responsesServerSessionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This provider does not support server-side sessions. Turn off Server-side sessions in the model editor and try again.'**
  String get responsesServerSessionUnsupported;

  /// No description provided for @serverSessionDesc.
  ///
  /// In en, this message translates to:
  /// **'Let Google keep this conversation\'s history and continue it on their servers. Off: the app stores the history and replays it with every request.'**
  String get serverSessionDesc;

  /// No description provided for @enableWebSearchTracelessHint.
  ///
  /// In en, this message translates to:
  /// **'On this protocol the search is silent: no sources or citations come back, and nothing shows whether a search actually ran.'**
  String get enableWebSearchTracelessHint;

  /// No description provided for @noProviderMatch.
  ///
  /// In en, this message translates to:
  /// **'No provider matches this search'**
  String get noProviderMatch;

  /// No description provided for @apiKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'This provider needs an API key before the channel can be added'**
  String get apiKeyRequired;

  /// No description provided for @endpointRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the endpoint URL for this channel'**
  String get endpointRequired;

  /// No description provided for @probeRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get probeRetry;

  /// No description provided for @customColor.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get customColor;

  /// No description provided for @channelListPreview.
  ///
  /// In en, this message translates to:
  /// **'List preview'**
  String get channelListPreview;

  /// No description provided for @pickerNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get pickerNoMatches;

  /// No description provided for @pickerMatchCount.
  ///
  /// In en, this message translates to:
  /// **'{count} shown'**
  String pickerMatchCount(int count);

  /// No description provided for @selectAChannel.
  ///
  /// In en, this message translates to:
  /// **'Select a channel'**
  String get selectAChannel;

  /// No description provided for @searchChannels.
  ///
  /// In en, this message translates to:
  /// **'Search channel name or tag...'**
  String get searchChannels;

  /// No description provided for @kindChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get kindChat;

  /// No description provided for @kindImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get kindImage;

  /// No description provided for @kindVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get kindVideo;

  /// No description provided for @kindMultimodal.
  ///
  /// In en, this message translates to:
  /// **'Multimodal'**
  String get kindMultimodal;

  /// No description provided for @reasoningChip.
  ///
  /// In en, this message translates to:
  /// **'Reasoning · {level}'**
  String reasoningChip(String level);

  /// No description provided for @webSearchChip.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get webSearchChip;

  /// No description provided for @viewAllImagesChip.
  ///
  /// In en, this message translates to:
  /// **'All ref images'**
  String get viewAllImagesChip;

  /// No description provided for @countGroups.
  ///
  /// In en, this message translates to:
  /// **'{count} groups'**
  String countGroups(int count);

  /// No description provided for @providerGroupVendor.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get providerGroupVendor;

  /// No description provided for @providerGroupVendorHint.
  ///
  /// In en, this message translates to:
  /// **'Official · endpoint prefilled'**
  String get providerGroupVendorHint;

  /// No description provided for @providerGroupRelay.
  ///
  /// In en, this message translates to:
  /// **'Relays'**
  String get providerGroupRelay;

  /// No description provided for @providerGroupRelayHint.
  ///
  /// In en, this message translates to:
  /// **'Known protocol · your own host'**
  String get providerGroupRelayHint;

  /// No description provided for @providerGroupCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get providerGroupCustom;

  /// No description provided for @providerGroupCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Your host + an explicit protocol'**
  String get providerGroupCustomHint;

  /// No description provided for @providerGroupLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get providerGroupLocal;

  /// No description provided for @providerGroupLocalHint.
  ///
  /// In en, this message translates to:
  /// **'Defaults to localhost'**
  String get providerGroupLocalHint;

  /// No description provided for @providerNeedKeyOnly.
  ///
  /// In en, this message translates to:
  /// **'Key only'**
  String get providerNeedKeyOnly;

  /// No description provided for @providerNeedEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Needs address'**
  String get providerNeedEndpoint;

  /// No description provided for @providerNeedKeyless.
  ///
  /// In en, this message translates to:
  /// **'No key'**
  String get providerNeedKeyless;

  /// No description provided for @providerCustomOpenAIDesc.
  ///
  /// In en, this message translates to:
  /// **'Any host serving the OpenAI chat surface'**
  String get providerCustomOpenAIDesc;

  /// No description provided for @providerCustomGoogleDesc.
  ///
  /// In en, this message translates to:
  /// **'Any host serving the Google GenAI surface'**
  String get providerCustomGoogleDesc;

  /// No description provided for @providerCustomAnthropicDesc.
  ///
  /// In en, this message translates to:
  /// **'Any host serving the Anthropic Messages surface'**
  String get providerCustomAnthropicDesc;

  /// No description provided for @variantTitleGoogle.
  ///
  /// In en, this message translates to:
  /// **'Access method'**
  String get variantTitleGoogle;

  /// No description provided for @variantTitleMiniMax.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get variantTitleMiniMax;

  /// No description provided for @variantTitleNewApi.
  ///
  /// In en, this message translates to:
  /// **'Endpoint format'**
  String get variantTitleNewApi;

  /// No description provided for @variantTitleGeneric.
  ///
  /// In en, this message translates to:
  /// **'Access method'**
  String get variantTitleGeneric;

  /// No description provided for @variantTitleOpenAI.
  ///
  /// In en, this message translates to:
  /// **'Chat interface'**
  String get variantTitleOpenAI;

  /// No description provided for @variantTitleGoogleCloud.
  ///
  /// In en, this message translates to:
  /// **'Endpoint mode'**
  String get variantTitleGoogleCloud;

  /// No description provided for @variantHintGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google serves the same models two ways. Switching rewrites the address below.'**
  String get variantHintGoogle;

  /// No description provided for @variantHintOpenAI.
  ///
  /// In en, this message translates to:
  /// **'Same address and key. This sets which interface the channel\'s chat models use by default; a single model can still switch in the model editor.'**
  String get variantHintOpenAI;

  /// No description provided for @variantHintMiniMax.
  ///
  /// In en, this message translates to:
  /// **'MiniMax offers two interfaces; pick one — you can still change it later.'**
  String get variantHintMiniMax;

  /// No description provided for @variantHintArk.
  ///
  /// In en, this message translates to:
  /// **'The two keys do not cross over: a plan key works only on /api/plan/v3, a pay-as-you-go key only on /api/v3. Switching rewrites the address only.'**
  String get variantHintArk;

  /// No description provided for @variantHintNewApi.
  ///
  /// In en, this message translates to:
  /// **'You supply the host; the version path follows the format you pick.'**
  String get variantHintNewApi;

  /// No description provided for @variantHintGeneric.
  ///
  /// In en, this message translates to:
  /// **'Switching rewrites the address below.'**
  String get variantHintGeneric;

  /// No description provided for @variantHintGoogleCloud.
  ///
  /// In en, this message translates to:
  /// **'Express Mode works with a Google Cloud API key without a project ID. Project Endpoint lets you replace PROJECT_ID (and region/host if needed) and accepts either a GCP API key or an OAuth access token (ya29.*). Express routes to your project\'s default region; models served only on the global location (e.g. Nano Banana 3) return 404 there — use Project Endpoint with locations/global.'**
  String get variantHintGoogleCloud;

  /// No description provided for @variantGoogleNative.
  ///
  /// In en, this message translates to:
  /// **'GenAI native'**
  String get variantGoogleNative;

  /// No description provided for @variantGoogleOpenAI.
  ///
  /// In en, this message translates to:
  /// **'OpenAI compatible'**
  String get variantGoogleOpenAI;

  /// No description provided for @variantMiniMaxOpenAI.
  ///
  /// In en, this message translates to:
  /// **'OpenAI interface'**
  String get variantMiniMaxOpenAI;

  /// No description provided for @variantArkPayg.
  ///
  /// In en, this message translates to:
  /// **'Pay-as-you-go'**
  String get variantArkPayg;

  /// No description provided for @variantArkPlan.
  ///
  /// In en, this message translates to:
  /// **'Subscription plan'**
  String get variantArkPlan;

  /// No description provided for @variantGoogleCloudExpress.
  ///
  /// In en, this message translates to:
  /// **'Express Mode (API Key)'**
  String get variantGoogleCloudExpress;

  /// No description provided for @variantGoogleCloudProject.
  ///
  /// In en, this message translates to:
  /// **'Project Endpoint'**
  String get variantGoogleCloudProject;

  /// No description provided for @variantMiniMaxAnthropic.
  ///
  /// In en, this message translates to:
  /// **'Anthropic interface'**
  String get variantMiniMaxAnthropic;

  /// No description provided for @variantOpenAIChat.
  ///
  /// In en, this message translates to:
  /// **'Chat Completions'**
  String get variantOpenAIChat;

  /// No description provided for @variantOpenAIResponses.
  ///
  /// In en, this message translates to:
  /// **'Responses'**
  String get variantOpenAIResponses;

  /// No description provided for @variantNewApiOpenAI.
  ///
  /// In en, this message translates to:
  /// **'OpenAI format'**
  String get variantNewApiOpenAI;

  /// No description provided for @variantNewApiOpenAIResponses.
  ///
  /// In en, this message translates to:
  /// **'OpenAI Responses format'**
  String get variantNewApiOpenAIResponses;

  /// No description provided for @variantNewApiGemini.
  ///
  /// In en, this message translates to:
  /// **'Gemini format'**
  String get variantNewApiGemini;

  /// No description provided for @variantNewApiAnthropic.
  ///
  /// In en, this message translates to:
  /// **'Anthropic format'**
  String get variantNewApiAnthropic;

  /// No description provided for @channelPresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Provider preset'**
  String get channelPresetLabel;

  /// No description provided for @changePreset.
  ///
  /// In en, this message translates to:
  /// **'Change preset'**
  String get changePreset;

  /// No description provided for @presetUnmatched.
  ///
  /// In en, this message translates to:
  /// **'No matching preset'**
  String get presetUnmatched;

  /// No description provided for @presetUnmatchedHint.
  ///
  /// In en, this message translates to:
  /// **'This channel uses a type from an older build that is no longer offered. Leaving it alone keeps it working; Change preset overwrites the fields below.'**
  String get presetUnmatchedHint;

  /// No description provided for @presetEndpointModified.
  ///
  /// In en, this message translates to:
  /// **'Address edited'**
  String get presetEndpointModified;

  /// No description provided for @restorePresetEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Restore preset value'**
  String get restorePresetEndpoint;

  /// No description provided for @changePresetOverlayHint.
  ///
  /// In en, this message translates to:
  /// **'Picking one overwrites the protocol and address with the preset\'s values. Key, name and tag are left alone.'**
  String get changePresetOverlayHint;

  /// No description provided for @protocolField.
  ///
  /// In en, this message translates to:
  /// **'API protocol'**
  String get protocolField;

  /// No description provided for @deprecatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Deprecated'**
  String get deprecatedLabel;

  /// No description provided for @apiKeyOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get apiKeyOptional;

  /// No description provided for @apiKeyLocalPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Local services usually need none'**
  String get apiKeyLocalPlaceholder;

  /// No description provided for @apiKeyLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty. If you put reverse-proxy auth in front of your local service, enter its key here.'**
  String get apiKeyLocalNote;

  /// No description provided for @searchProvidersAlias.
  ///
  /// In en, this message translates to:
  /// **'Search providers, or try “Qwen”'**
  String get searchProvidersAlias;

  /// No description provided for @providerCountSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} providers · {groups} groups'**
  String providerCountSummary(int count, int groups);

  /// No description provided for @providerVariantCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ways in'**
  String providerVariantCount(int count);

  /// No description provided for @requestMethod.
  ///
  /// In en, this message translates to:
  /// **'Request Method'**
  String get requestMethod;

  /// No description provided for @interfaceProtocol.
  ///
  /// In en, this message translates to:
  /// **'API Protocol'**
  String get interfaceProtocol;

  /// No description provided for @protocolAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get protocolAuto;

  /// No description provided for @protocolAutoResolved.
  ///
  /// In en, this message translates to:
  /// **'Auto · resolves to “{name}”'**
  String protocolAutoResolved(String name);

  /// No description provided for @protocolAutoHelper.
  ///
  /// In en, this message translates to:
  /// **'Follows the channel and the model type; re-resolved automatically when either changes.'**
  String get protocolAutoHelper;

  /// No description provided for @protocolStaleHelper.
  ///
  /// In en, this message translates to:
  /// **'The previous choice “{name}” is unavailable with this provider; back to Auto.'**
  String protocolStaleHelper(String name);

  /// No description provided for @protocolOpenAICompat.
  ///
  /// In en, this message translates to:
  /// **'OpenAI-compatible'**
  String get protocolOpenAICompat;

  /// No description provided for @protocolOpenAIResponses.
  ///
  /// In en, this message translates to:
  /// **'OpenAI Responses'**
  String get protocolOpenAIResponses;

  /// No description provided for @protocolOpenAIResponsesDesc.
  ///
  /// In en, this message translates to:
  /// **'The newer OpenAI interface on the same address and key. Keeps the model\'s reasoning between tool calls.'**
  String get protocolOpenAIResponsesDesc;

  /// No description provided for @reasoningEffortResponsesHint.
  ///
  /// In en, this message translates to:
  /// **'Sent as reasoning.effort. Grok 4.5 and 4.6 cannot turn reasoning off and reject Off; no Grok model accepts Max. A 400 naming the level means pick another one.'**
  String get reasoningEffortResponsesHint;

  /// No description provided for @protocolAnthropicCompat.
  ///
  /// In en, this message translates to:
  /// **'Anthropic-compatible'**
  String get protocolAnthropicCompat;

  /// No description provided for @protocolDashScopeNative.
  ///
  /// In en, this message translates to:
  /// **'DashScope native'**
  String get protocolDashScopeNative;

  /// No description provided for @protocolDashScopeNativeDesc.
  ///
  /// In en, this message translates to:
  /// **'Alibaba\'s own request format; the only route for qwen-audio'**
  String get protocolDashScopeNativeDesc;

  /// No description provided for @protocolImageSync.
  ///
  /// In en, this message translates to:
  /// **'Synchronous'**
  String get protocolImageSync;

  /// No description provided for @protocolImageSyncDesc.
  ///
  /// In en, this message translates to:
  /// **'One request returns the image directly'**
  String get protocolImageSyncDesc;

  /// No description provided for @protocolImageAsync.
  ///
  /// In en, this message translates to:
  /// **'Async task'**
  String get protocolImageAsync;

  /// No description provided for @protocolImageAsyncDesc.
  ///
  /// In en, this message translates to:
  /// **'Submit, then poll for the result; cancellable while queued'**
  String get protocolImageAsyncDesc;

  /// No description provided for @protocolChatImage.
  ///
  /// In en, this message translates to:
  /// **'Image via chat reply'**
  String get protocolChatImage;

  /// No description provided for @protocolChatImageDesc.
  ///
  /// In en, this message translates to:
  /// **'Images come back in the chat reply; how most relays serve image models'**
  String get protocolChatImageDesc;

  /// No description provided for @protocolImagesApiDesc.
  ///
  /// In en, this message translates to:
  /// **'OpenAI\'s image endpoint, the gpt-image family'**
  String get protocolImagesApiDesc;

  /// No description provided for @protocolImagenDesc.
  ///
  /// In en, this message translates to:
  /// **'Google\'s dedicated image endpoint'**
  String get protocolImagenDesc;

  /// No description provided for @protocolVideosApiDesc.
  ///
  /// In en, this message translates to:
  /// **'OpenAI\'s video task endpoint (Sora-style)'**
  String get protocolVideosApiDesc;

  /// No description provided for @protocolVeoDesc.
  ///
  /// In en, this message translates to:
  /// **'Google\'s video task endpoint'**
  String get protocolVeoDesc;

  /// No description provided for @protocolXaiImages.
  ///
  /// In en, this message translates to:
  /// **'xAI Images'**
  String get protocolXaiImages;

  /// No description provided for @protocolXaiVideos.
  ///
  /// In en, this message translates to:
  /// **'xAI Video'**
  String get protocolXaiVideos;

  /// No description provided for @protocolMinimaxImages.
  ///
  /// In en, this message translates to:
  /// **'MiniMax Images'**
  String get protocolMinimaxImages;

  /// No description provided for @protocolArkImages.
  ///
  /// In en, this message translates to:
  /// **'Ark Images'**
  String get protocolArkImages;

  /// No description provided for @protocolArkImagesDesc.
  ///
  /// In en, this message translates to:
  /// **'Seedream’s native endpoint; reference images ride the same JSON request'**
  String get protocolArkImagesDesc;

  /// No description provided for @protocolMinimaxVideo.
  ///
  /// In en, this message translates to:
  /// **'MiniMax Video'**
  String get protocolMinimaxVideo;

  /// No description provided for @protocolAutoMenuDesc.
  ///
  /// In en, this message translates to:
  /// **'Follows the channel and model type; resolves to “{name}”'**
  String protocolAutoMenuDesc(String name);

  /// No description provided for @protocolUnrecognizedAuto.
  ///
  /// In en, this message translates to:
  /// **'This model ID isn\'t recognized, so it is sent the channel\'s default way. If your relay uses “{name}”, choose it here.'**
  String protocolUnrecognizedAuto(String name);

  /// No description provided for @protocolUnrecognizedSingle.
  ///
  /// In en, this message translates to:
  /// **'This model ID isn\'t recognized; parameters follow the “{name}” defaults.'**
  String protocolUnrecognizedSingle(String name);

  /// No description provided for @protocolParamsLabel.
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get protocolParamsLabel;

  /// No description provided for @protocolParamsNone.
  ///
  /// In en, this message translates to:
  /// **'No model-specific parameters; just the prompt and reference images'**
  String get protocolParamsNone;

  /// No description provided for @protocolParamReferenceLimit.
  ///
  /// In en, this message translates to:
  /// **'reference image limit'**
  String get protocolParamReferenceLimit;

  /// No description provided for @protocolSendVia.
  ///
  /// In en, this message translates to:
  /// **'Sent via “{name}”'**
  String protocolSendVia(String name);

  /// No description provided for @protocolOnlyOneWay.
  ///
  /// In en, this message translates to:
  /// **'· the only way this channel offers'**
  String get protocolOnlyOneWay;

  /// No description provided for @protocolNoSurface.
  ///
  /// In en, this message translates to:
  /// **'This channel uses the {format} format, which has no {kind} endpoint. The model can be saved, but won\'t appear in the workbench.'**
  String protocolNoSurface(String format, String kind);

  /// No description provided for @protocolChatImageUnlikely.
  ///
  /// In en, this message translates to:
  /// **'The {format} format rarely returns images; whether this works depends on the relay.'**
  String protocolChatImageUnlikely(String format);

  /// No description provided for @protocolStaleKindHelper.
  ///
  /// In en, this message translates to:
  /// **'The type is now “{kind}”, so the previous choice “{name}” no longer applies; back to Auto.'**
  String protocolStaleKindHelper(String kind, String name);

  /// No description provided for @protocolStreamIgnored.
  ///
  /// In en, this message translates to:
  /// **'“{name}” does not use streaming; this setting is ignored'**
  String protocolStreamIgnored(String name);

  /// No description provided for @protocolAutoSuffix.
  ///
  /// In en, this message translates to:
  /// **'· Auto'**
  String get protocolAutoSuffix;

  /// No description provided for @protocolBackToAuto.
  ///
  /// In en, this message translates to:
  /// **'Back to Auto'**
  String get protocolBackToAuto;

  /// No description provided for @protocolVideoTask.
  ///
  /// In en, this message translates to:
  /// **'Async video task'**
  String get protocolVideoTask;

  /// No description provided for @protocolAsyncQueueNote.
  ///
  /// In en, this message translates to:
  /// **'Submitted to the task queue and polled; can be cancelled while generating.'**
  String get protocolAsyncQueueNote;

  /// No description provided for @protocolPinStale.
  ///
  /// In en, this message translates to:
  /// **'Selection inactive'**
  String get protocolPinStale;

  /// No description provided for @protocolStaleTooltip.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is unavailable; running on Auto.'**
  String protocolStaleTooltip(String name);

  /// No description provided for @channelReorderHandleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get channelReorderHandleTooltip;

  /// No description provided for @channelOrderSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the order; the previous one is back.'**
  String get channelOrderSaveFailed;

  /// No description provided for @wizardStepCounter.
  ///
  /// In en, this message translates to:
  /// **'Step {current} / {total}'**
  String wizardStepCounter(int current, int total);

  /// No description provided for @wizardStepsAdaptNote.
  ///
  /// In en, this message translates to:
  /// **'Steps adjust to the provider\'s access method'**
  String get wizardStepsAdaptNote;

  /// No description provided for @providerNoMatchHint.
  ///
  /// In en, this message translates to:
  /// **'\"{query}\" isn\'t in the list. Use the Custom group and choose OpenAI compatible.'**
  String providerNoMatchHint(String query);

  /// No description provided for @providerUseCustom.
  ///
  /// In en, this message translates to:
  /// **'Add as custom'**
  String get providerUseCustom;

  /// No description provided for @probeSkippableNote.
  ///
  /// In en, this message translates to:
  /// **'Optional; you can still set the name and tag next'**
  String get probeSkippableNote;

  /// No description provided for @endpointPresetValue.
  ///
  /// In en, this message translates to:
  /// **'Preset value: {endpoint}'**
  String endpointPresetValue(String endpoint);

  /// No description provided for @variantResultLabel.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get variantResultLabel;

  /// No description provided for @probeOkNext.
  ///
  /// In en, this message translates to:
  /// **'You can turn on model discovery right away'**
  String get probeOkNext;

  /// No description provided for @probeNoModelsNext.
  ///
  /// In en, this message translates to:
  /// **'Endpoint and key work, but the model list is empty. Add a Model ID by hand.'**
  String get probeNoModelsNext;

  /// No description provided for @probeAuthFailedNext.
  ///
  /// In en, this message translates to:
  /// **'Check the key was copied in full and hasn\'t expired.'**
  String get probeAuthFailedNext;

  /// No description provided for @probeNotAnApiNext.
  ///
  /// In en, this message translates to:
  /// **'An HTML page came back, probably a console URL. API endpoints usually end in /v1 or /v1beta.'**
  String get probeNotAnApiNext;

  /// No description provided for @probeUnreachableNext.
  ///
  /// In en, this message translates to:
  /// **'DNS failed or timed out. Check the URL, proxy and network.'**
  String get probeUnreachableNext;

  /// No description provided for @probeUpstreamError.
  ///
  /// In en, this message translates to:
  /// **'The endpoint answered but is refusing requests for now'**
  String get probeUpstreamError;

  /// No description provided for @probeUpstreamErrorNext.
  ///
  /// In en, this message translates to:
  /// **'Rate limited (429) or a server error (5xx). The URL and key look fine; try again in a moment.'**
  String get probeUpstreamErrorNext;

  /// No description provided for @probeNotSupportedNext.
  ///
  /// In en, this message translates to:
  /// **'This protocol has no model list; it can only be verified by submitting a task.'**
  String get probeNotSupportedNext;

  /// No description provided for @previewEmptyKeyNote.
  ///
  /// In en, this message translates to:
  /// **'No key yet. You can add it later in Edit Channel.'**
  String get previewEmptyKeyNote;

  /// No description provided for @presetShortHint.
  ///
  /// In en, this message translates to:
  /// **'Fills endpoint and protocol in one tap'**
  String get presetShortHint;

  /// No description provided for @deleteChannel.
  ///
  /// In en, this message translates to:
  /// **'Delete channel'**
  String get deleteChannel;

  /// No description provided for @discoveryOffEffect.
  ///
  /// In en, this message translates to:
  /// **'When off, Fetch Models is disabled for this channel'**
  String get discoveryOffEffect;

  /// No description provided for @protocolUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get protocolUnavailable;

  /// No description provided for @modelIdRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Model ID can\'t be empty'**
  String get modelIdRequiredTitle;

  /// No description provided for @modelIdRequiredDesc.
  ///
  /// In en, this message translates to:
  /// **'It\'s the only required field; a blank name uses the ID as the display name.'**
  String get modelIdRequiredDesc;

  /// No description provided for @contextSpecifyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive whole number; blank or 0 can\'t be saved.'**
  String get contextSpecifyInvalid;

  /// No description provided for @addModelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When adding by hand, only the ID is required'**
  String get addModelSubtitle;

  /// No description provided for @addModelIdHelper.
  ///
  /// In en, this message translates to:
  /// **'Leaving this blank blocks saving; a blank name uses the ID.'**
  String get addModelIdHelper;

  /// No description provided for @addModelDefaultsNote.
  ///
  /// In en, this message translates to:
  /// **'Protocol, context window and capability switches stay on Auto or their defaults. Add it first, run it once, then pin what needs pinning.'**
  String get addModelDefaultsNote;

  /// No description provided for @modelNameOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Can be left blank'**
  String get modelNameOptionalHint;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move Up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move Down'**
  String get moveDown;

  /// No description provided for @channelReorderFootnote.
  ///
  /// In en, this message translates to:
  /// **'Hover for the handle · drag to reorder · right-click or Alt+↑/↓ does the same'**
  String get channelReorderFootnote;

  /// No description provided for @noModelsConfiguredHint.
  ///
  /// In en, this message translates to:
  /// **'Use Fetch Models to discover them, or add one by hand.'**
  String get noModelsConfiguredHint;

  /// No description provided for @addModelManually.
  ///
  /// In en, this message translates to:
  /// **'Add manually'**
  String get addModelManually;

  /// No description provided for @selectAChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a channel on the left to see its models here.'**
  String get selectAChannelHint;

  /// No description provided for @noModelsMatchQuery.
  ///
  /// In en, this message translates to:
  /// **'No models match \"{query}\"'**
  String noModelsMatchQuery(String query);

  /// No description provided for @noFeeGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'Create a group, then point models at it.'**
  String get noFeeGroupsHint;

  /// No description provided for @noNewModelsFoundHint.
  ///
  /// In en, this message translates to:
  /// **'Every model this channel returned is already in the list.'**
  String get noNewModelsFoundHint;

  /// No description provided for @discoveryCapabilitiesNote.
  ///
  /// In en, this message translates to:
  /// **'Discovered models carry only an ID and a type; capabilities, context window and fee group are set per model.'**
  String get discoveryCapabilitiesNote;

  /// No description provided for @deleteChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete channel \"{name}\"?'**
  String deleteChannelTitle(String name);

  /// No description provided for @deleteChannelModelsNote.
  ///
  /// In en, this message translates to:
  /// **'Includes {count} models'**
  String deleteChannelModelsNote(int count);

  /// No description provided for @deleteChannelBody.
  ///
  /// In en, this message translates to:
  /// **'Workbench settings using these models become \"No model selected\"; submitted tasks are unaffected. Usage records are kept by model name.'**
  String get deleteChannelBody;

  /// No description provided for @newFeeGroup.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get newFeeGroup;

  /// No description provided for @cachePriceBlankPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Blank = input price'**
  String get cachePriceBlankPlaceholder;

  /// No description provided for @fetchFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get fetchFailedTitle;

  /// No description provided for @channelDefaultFeeGroup.
  ///
  /// In en, this message translates to:
  /// **'Default fee group'**
  String get channelDefaultFeeGroup;

  /// No description provided for @channelDefaultFeeGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Models added to this channel start in this group'**
  String get channelDefaultFeeGroupHint;

  /// No description provided for @modelIdTakenTitle.
  ///
  /// In en, this message translates to:
  /// **'This channel already has this Model ID'**
  String get modelIdTakenTitle;

  /// No description provided for @modelIdTakenDesc.
  ///
  /// In en, this message translates to:
  /// **'A Model ID must be unique within a channel. Change the ID, or edit the model that already has it.'**
  String get modelIdTakenDesc;

  /// No description provided for @perSpec.
  ///
  /// In en, this message translates to:
  /// **'Per spec'**
  String get perSpec;

  /// No description provided for @specUnitImage.
  ///
  /// In en, this message translates to:
  /// **'Per image'**
  String get specUnitImage;

  /// No description provided for @specUnitSecond.
  ///
  /// In en, this message translates to:
  /// **'Per second'**
  String get specUnitSecond;

  /// No description provided for @specUnitClip.
  ///
  /// In en, this message translates to:
  /// **'Per clip'**
  String get specUnitClip;

  /// No description provided for @specUnitSuffixImage.
  ///
  /// In en, this message translates to:
  /// **'/image'**
  String get specUnitSuffixImage;

  /// No description provided for @specUnitSuffixSecond.
  ///
  /// In en, this message translates to:
  /// **'/s'**
  String get specUnitSuffixSecond;

  /// No description provided for @specUnitSuffixClip.
  ///
  /// In en, this message translates to:
  /// **'/clip'**
  String get specUnitSuffixClip;

  /// No description provided for @specUnitNoteImage.
  ///
  /// In en, this message translates to:
  /// **'1 image = 1 unit'**
  String get specUnitNoteImage;

  /// No description provided for @specUnitNoteSecond.
  ///
  /// In en, this message translates to:
  /// **'1 s = 1 unit'**
  String get specUnitNoteSecond;

  /// No description provided for @specUnitNoteClip.
  ///
  /// In en, this message translates to:
  /// **'1 clip = 1 unit'**
  String get specUnitNoteClip;

  /// No description provided for @specUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get specUnitLabel;

  /// No description provided for @specDimSize.
  ///
  /// In en, this message translates to:
  /// **'Size / resolution'**
  String get specDimSize;

  /// No description provided for @specDimQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get specDimQuality;

  /// No description provided for @specDimSeconds.
  ///
  /// In en, this message translates to:
  /// **'Duration (s)'**
  String get specDimSeconds;

  /// No description provided for @specAnyValue.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get specAnyValue;

  /// No description provided for @specGroupImageSizes.
  ///
  /// In en, this message translates to:
  /// **'Image sizes'**
  String get specGroupImageSizes;

  /// No description provided for @specGroupVideoRes.
  ///
  /// In en, this message translates to:
  /// **'Video resolutions'**
  String get specGroupVideoRes;

  /// No description provided for @specOtherRates.
  ///
  /// In en, this message translates to:
  /// **'Other specs'**
  String get specOtherRates;

  /// No description provided for @specOtherRatesSub.
  ///
  /// In en, this message translates to:
  /// **'Any size · quality · duration not listed'**
  String get specOtherRatesSub;

  /// No description provided for @specInputTitle.
  ///
  /// In en, this message translates to:
  /// **'Input images'**
  String get specInputTitle;

  /// No description provided for @specInputSub.
  ///
  /// In en, this message translates to:
  /// **'Reference images sent with each request'**
  String get specInputSub;

  /// No description provided for @specInputSubVideo.
  ///
  /// In en, this message translates to:
  /// **'First / last frame, references'**
  String get specInputSubVideo;

  /// No description provided for @specInputFreeHint.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get specInputFreeHint;

  /// No description provided for @specInputFreeSuffix.
  ///
  /// In en, this message translates to:
  /// **'free'**
  String get specInputFreeSuffix;

  /// No description provided for @specInputFreeOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only a free count is set. Without a price, input images are not charged and this has no effect.'**
  String get specInputFreeOnlyHint;

  /// No description provided for @specInputPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'The input image price is not a valid non-negative number. Fix it before saving.'**
  String get specInputPriceInvalid;

  /// No description provided for @feeGroupInputSummary.
  ///
  /// In en, this message translates to:
  /// **'input {price}/image'**
  String feeGroupInputSummary(String price);

  /// No description provided for @feeGroupInputFree.
  ///
  /// In en, this message translates to:
  /// **'first {n} free'**
  String feeGroupInputFree(int n);

  /// No description provided for @specAddRate.
  ///
  /// In en, this message translates to:
  /// **'Add rate'**
  String get specAddRate;

  /// No description provided for @specCustomValue.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get specCustomValue;

  /// No description provided for @specCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Case is normalized (2k → 2K)'**
  String get specCustomHint;

  /// No description provided for @specPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price \${suffix}'**
  String specPriceLabel(String suffix);

  /// No description provided for @specPricePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter price'**
  String get specPricePlaceholder;

  /// No description provided for @specPriorityRule.
  ///
  /// In en, this message translates to:
  /// **'Blank means \"any\". When several rows match, the row with more conditions wins.'**
  String get specPriorityRule;

  /// No description provided for @specPriceMissing.
  ///
  /// In en, this message translates to:
  /// **'Row {n} has no price yet. Add one before saving.'**
  String specPriceMissing(int n);

  /// No description provided for @specDuplicateRow.
  ///
  /// In en, this message translates to:
  /// **'Rows {a} and {b} have the same conditions ({cond}). Remove one or change a condition.'**
  String specDuplicateRow(int a, int b, String cond);

  /// No description provided for @specOtherBlankHint.
  ///
  /// In en, this message translates to:
  /// **'Unlisted specifications remain incomplete until a price is supplied.'**
  String get specOtherBlankHint;

  /// No description provided for @specOnlyOtherHint.
  ///
  /// In en, this message translates to:
  /// **'With only \"Other specs\", this works the same as Per request.'**
  String get specOnlyOtherHint;

  /// No description provided for @specSwitchToRequest.
  ///
  /// In en, this message translates to:
  /// **'Switch to Per request'**
  String get specSwitchToRequest;

  /// No description provided for @specSummary.
  ///
  /// In en, this message translates to:
  /// **'{unit} · {n} rates · {min}–{max}'**
  String specSummary(String unit, int n, String min, String max);

  /// No description provided for @specSummaryEmpty.
  ///
  /// In en, this message translates to:
  /// **'{unit} · 0 rates'**
  String specSummaryEmpty(String unit);

  /// No description provided for @specOtherZero.
  ///
  /// In en, this message translates to:
  /// **'Other specs unpriced'**
  String get specOtherZero;

  /// No description provided for @modelCardBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get modelCardBilling;

  /// No description provided for @specUnitSuffixRequest.
  ///
  /// In en, this message translates to:
  /// **'/req'**
  String get specUnitSuffixRequest;

  /// No description provided for @filterFeeGroups.
  ///
  /// In en, this message translates to:
  /// **'Filter fee groups…'**
  String get filterFeeGroups;

  /// No description provided for @reorderFeeGroups.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorderFeeGroups;

  /// No description provided for @feeGroupPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a group to edit'**
  String get feeGroupPickTitle;

  /// No description provided for @feeGroupPickText.
  ///
  /// In en, this message translates to:
  /// **'Tap a group or its edit button and the editor opens here. New groups start here too.'**
  String get feeGroupPickText;

  /// No description provided for @feeGroupReorderTitle.
  ///
  /// In en, this message translates to:
  /// **'Drag the handles to reorder'**
  String get feeGroupReorderTitle;

  /// No description provided for @feeGroupReorderText.
  ///
  /// In en, this message translates to:
  /// **'The order carries into the model and channel editors\' fee-group pickers. Saved on release.'**
  String get feeGroupReorderText;

  /// No description provided for @feeGroupReorderNote.
  ///
  /// In en, this message translates to:
  /// **'Reordering is off while filtering; the order saves on release.'**
  String get feeGroupReorderNote;

  /// No description provided for @feeGroupReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Hold a group to drag it; the order saves on release.'**
  String get feeGroupReorderHint;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroup;

  /// No description provided for @deleteFeeGroupInUse.
  ///
  /// In en, this message translates to:
  /// **'{count} models will be left with no fee group.'**
  String deleteFeeGroupInUse(int count);

  /// No description provided for @editGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get editGroupTitle;

  /// No description provided for @feeGroupNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Name this group'**
  String get feeGroupNamePlaceholder;

  /// No description provided for @tokenPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Prices per million tokens; blank text cache price follows text input. Image token prices are configured below.'**
  String get tokenPriceHint;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Switching to another group drops the edits made here.'**
  String get discardChangesBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @modelsUsingGroup.
  ///
  /// In en, this message translates to:
  /// **'Models using it'**
  String get modelsUsingGroup;

  /// No description provided for @sortModels.
  ///
  /// In en, this message translates to:
  /// **'Sort models'**
  String get sortModels;

  /// No description provided for @modelSortDefault.
  ///
  /// In en, this message translates to:
  /// **'Default order'**
  String get modelSortDefault;

  /// No description provided for @modelSortDefaultHint.
  ///
  /// In en, this message translates to:
  /// **'As the channel returned them, or as arranged by hand'**
  String get modelSortDefaultHint;

  /// No description provided for @modelSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get modelSortName;

  /// No description provided for @modelSortKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get modelSortKind;

  /// No description provided for @modelSortAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get modelSortAdded;

  /// No description provided for @sortAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get sortAscending;

  /// No description provided for @sortDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get sortDescending;

  /// No description provided for @modelSortTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort: {key} · {direction}'**
  String modelSortTooltip(String key, String direction);

  /// No description provided for @modelGroupByChannel.
  ///
  /// In en, this message translates to:
  /// **'Group by channel'**
  String get modelGroupByChannel;

  /// No description provided for @modelGroupByChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Off, every channel\'s models run as one list'**
  String get modelGroupByChannelHint;

  /// No description provided for @routeGeminiInteractions.
  ///
  /// In en, this message translates to:
  /// **'Interactions'**
  String get routeGeminiInteractions;

  /// No description provided for @protocolGeminiInteractions.
  ///
  /// In en, this message translates to:
  /// **'Gemini · Interactions'**
  String get protocolGeminiInteractions;

  /// No description provided for @routeDashScopeShort.
  ///
  /// In en, this message translates to:
  /// **'DashScope'**
  String get routeDashScopeShort;

  /// No description provided for @routeDashScopeFull.
  ///
  /// In en, this message translates to:
  /// **'DashScope native'**
  String get routeDashScopeFull;

  /// No description provided for @routeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Routes'**
  String get routeSectionTitle;

  /// No description provided for @routeScopeModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get routeScopeModel;

  /// No description provided for @routeScopeThisRoute.
  ///
  /// In en, this message translates to:
  /// **'This route · {route}'**
  String routeScopeThisRoute(String route);

  /// No description provided for @routePrimarySuffix.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get routePrimarySuffix;

  /// No description provided for @channelMergeBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group of channels can be merged} other{{count} groups of channels can be merged}}'**
  String channelMergeBannerTitle(int count);

  /// No description provided for @channelMergeBannerReason.
  ///
  /// In en, this message translates to:
  /// **'Same platform, host and key — only the protocol differs'**
  String get channelMergeBannerReason;

  /// No description provided for @channelMergeBannerAction.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get channelMergeBannerAction;

  /// No description provided for @mergeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge channels'**
  String get mergeDialogTitle;

  /// No description provided for @mergeDialogProgress.
  ///
  /// In en, this message translates to:
  /// **'{index} / {total} · {platform} · {host}'**
  String mergeDialogProgress(int index, int total, String platform, String host);

  /// No description provided for @mergeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get mergeKeep;

  /// No description provided for @mergeAbsorb.
  ///
  /// In en, this message translates to:
  /// **'Deleted after merging'**
  String get mergeAbsorb;

  /// No description provided for @mergeRoutesAfter.
  ///
  /// In en, this message translates to:
  /// **'Routes after merging'**
  String get mergeRoutesAfter;

  /// No description provided for @mergeRouteAdded.
  ///
  /// In en, this message translates to:
  /// **'Merged in'**
  String get mergeRouteAdded;

  /// No description provided for @mergeReferencesNote.
  ///
  /// In en, this message translates to:
  /// **'{what} will point at the kept models. Merged models keep the name, fee group and context settings of the one in {channel}.'**
  String mergeReferencesNote(String what, String channel);

  /// No description provided for @mergeReferencesNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved points at a merged-away model. Merged models keep the name, fee group and context settings of the one in {channel}.'**
  String mergeReferencesNone(String channel);

  /// No description provided for @mergeRefSelections.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved model selection} other{{count} saved model selections}}'**
  String mergeRefSelections(int count);

  /// No description provided for @mergeRefRecords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 usage record} other{{count} usage records}}'**
  String mergeRefRecords(int count);

  /// No description provided for @mergeRefLinks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 model link in assistant conversations} other{{count} model links in assistant conversations}}'**
  String mergeRefLinks(int count);

  /// No description provided for @mergeRefSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get mergeRefSeparator;

  /// No description provided for @mergeRefLast.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get mergeRefLast;

  /// No description provided for @mergeModelJoin.
  ///
  /// In en, this message translates to:
  /// **'Same model, merged · {route} parameters carried over'**
  String mergeModelJoin(String route);

  /// No description provided for @mergeModelJoinMedia.
  ///
  /// In en, this message translates to:
  /// **'Same model, merged'**
  String get mergeModelJoinMedia;

  /// No description provided for @mergeModelMove.
  ///
  /// In en, this message translates to:
  /// **'Moved · pinned to {route}'**
  String mergeModelMove(String route);

  /// No description provided for @mergeIrreversible.
  ///
  /// In en, this message translates to:
  /// **'Merging can\'t be undone. The two keys were compared in memory on this device; the key itself is never shown or logged.'**
  String get mergeIrreversible;

  /// No description provided for @mergeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this group'**
  String get mergeSkip;

  /// No description provided for @mergeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeConfirm;

  /// No description provided for @mergeDone.
  ///
  /// In en, this message translates to:
  /// **'Channels merged'**
  String get mergeDone;

  /// No description provided for @routeHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get routeHost;

  /// No description provided for @routeHostHint.
  ///
  /// In en, this message translates to:
  /// **'Scheme, host and port only. Each route\'s path is set below.'**
  String get routeHostHint;

  /// No description provided for @routeTableCaption.
  ///
  /// In en, this message translates to:
  /// **'At most one per protocol · the first is primary'**
  String get routeTableCaption;

  /// No description provided for @routePathDefault.
  ///
  /// In en, this message translates to:
  /// **'Default {path}'**
  String routePathDefault(String path);

  /// No description provided for @routePathEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited · default {path}'**
  String routePathEdited(String path);

  /// No description provided for @routePathOwnHost.
  ///
  /// In en, this message translates to:
  /// **'Own host'**
  String get routePathOwnHost;

  /// No description provided for @routePathHostItself.
  ///
  /// In en, this message translates to:
  /// **'Host itself · default {path}'**
  String routePathHostItself(String path);

  /// No description provided for @routePathHostItselfHint.
  ///
  /// In en, this message translates to:
  /// **'(the host itself)'**
  String get routePathHostItselfHint;

  /// No description provided for @routeUseHostItself.
  ///
  /// In en, this message translates to:
  /// **'Use host itself'**
  String get routeUseHostItself;

  /// No description provided for @routeRestoreDefault.
  ///
  /// In en, this message translates to:
  /// **'Restore default'**
  String get routeRestoreDefault;

  /// No description provided for @routeOfficialLocked.
  ///
  /// In en, this message translates to:
  /// **'Official address, locked'**
  String get routeOfficialLocked;

  /// No description provided for @routeTest.
  ///
  /// In en, this message translates to:
  /// **'Test this route'**
  String get routeTest;

  /// No description provided for @routeMakePrimary.
  ///
  /// In en, this message translates to:
  /// **'Make primary'**
  String get routeMakePrimary;

  /// No description provided for @routeIsPrimary.
  ///
  /// In en, this message translates to:
  /// **'Already the primary route'**
  String get routeIsPrimary;

  /// No description provided for @routeRemove.
  ///
  /// In en, this message translates to:
  /// **'Turn off this route'**
  String get routeRemove;

  /// No description provided for @routeEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable {route}'**
  String routeEnable(String route);

  /// No description provided for @routeInUse.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 model uses this route, so it can\'t be turned off} other{{count} models use this route, so it can\'t be turned off}}'**
  String routeInUse(int count);

  /// No description provided for @routeOnlyOne.
  ///
  /// In en, this message translates to:
  /// **'A channel needs at least one route'**
  String get routeOnlyOne;

  /// No description provided for @routePinnedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 model stays on {route}} other{{count} models stay on {route}}}'**
  String routePinnedSnack(int count, String route);

  /// No description provided for @routeMovedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 model moved to {route}: its route was removed} other{{count} models moved to {route}: their route was removed}}'**
  String routeMovedSnack(int count, String route);

  /// No description provided for @routesToCreate.
  ///
  /// In en, this message translates to:
  /// **'Routes to create'**
  String get routesToCreate;

  /// No description provided for @routeFeatureWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get routeFeatureWebSearch;

  /// No description provided for @routeFeaturePromptCache.
  ///
  /// In en, this message translates to:
  /// **'Prompt caching'**
  String get routeFeaturePromptCache;

  /// No description provided for @routesToCreateHint.
  ///
  /// In en, this message translates to:
  /// **'You can turn off unused ones later in the channel editor'**
  String get routesToCreateHint;

  /// No description provided for @routeKeyShared.
  ///
  /// In en, this message translates to:
  /// **'One key, shared by every route'**
  String get routeKeyShared;

  /// No description provided for @routeWizardNote.
  ///
  /// In en, this message translates to:
  /// **'New models use the primary route ({route}). To send a model over another route, switch it in the route strip at the top of the model editor; each route keeps its own parameters.'**
  String routeWizardNote(String route);

  /// No description provided for @routeSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to {route} · these parameters change'**
  String routeSwitchTitle(String route);

  /// No description provided for @routeSwitchUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set · not sent'**
  String get routeSwitchUnset;

  /// No description provided for @routeSwitchNote.
  ///
  /// In en, this message translates to:
  /// **'Parameters on {route} stay with it and come back when you switch back. Web search is the model\'s permission and doesn\'t change with the route.'**
  String routeSwitchNote(String route);

  /// No description provided for @routeSwitchConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get routeSwitchConfirm;

  /// No description provided for @routeWebSearchPerRoute.
  ///
  /// In en, this message translates to:
  /// **'Per route'**
  String get routeWebSearchPerRoute;

  /// No description provided for @routeWebSearchNotSent.
  ///
  /// In en, this message translates to:
  /// **'The current route doesn\'t send web search. The switch stays on and takes effect on a route that can.'**
  String get routeWebSearchNotSent;

  /// No description provided for @routeWebSearchSends.
  ///
  /// In en, this message translates to:
  /// **'Sent on this route'**
  String get routeWebSearchSends;

  /// No description provided for @routeWebSearchCannot.
  ///
  /// In en, this message translates to:
  /// **'This route can\'t send it'**
  String get routeWebSearchCannot;

  /// No description provided for @routeWebSearchUntested.
  ///
  /// In en, this message translates to:
  /// **'Sent, but not yet tested on this platform'**
  String get routeWebSearchUntested;

  /// No description provided for @routeWebSearchUntestedNote.
  ///
  /// In en, this message translates to:
  /// **'The current route sends web search, but whether this platform acts on it hasn\'t been tested. If replies show no sign of searching, switch to a tested route.'**
  String get routeWebSearchUntestedNote;

  /// No description provided for @platformDashScope.
  ///
  /// In en, this message translates to:
  /// **'Alibaba DashScope'**
  String get platformDashScope;

  /// No description provided for @platformCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get platformCustom;

  /// No description provided for @routePrimaryCantRemove.
  ///
  /// In en, this message translates to:
  /// **'The primary route can\'t be turned off — make another route primary first'**
  String get routePrimaryCantRemove;

  /// No description provided for @routeEnableShort.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get routeEnableShort;

  /// No description provided for @mergeFailed.
  ///
  /// In en, this message translates to:
  /// **'Merge failed, nothing was changed: {error}'**
  String mergeFailed(String error);

  /// No description provided for @mediaTokenPrices.
  ///
  /// In en, this message translates to:
  /// **'Image token prices'**
  String get mediaTokenPrices;

  /// No description provided for @mediaPriceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Blank means unknown; 0 means free. Text uses the input and output prices above.'**
  String get mediaPriceUnknown;

  /// No description provided for @mediaImageInput.
  ///
  /// In en, this message translates to:
  /// **'Image input'**
  String get mediaImageInput;

  /// No description provided for @mediaImageCache.
  ///
  /// In en, this message translates to:
  /// **'Cached image input'**
  String get mediaImageCache;

  /// No description provided for @mediaImageOutput.
  ///
  /// In en, this message translates to:
  /// **'Image output'**
  String get mediaImageOutput;

  /// No description provided for @mediaVideoInput.
  ///
  /// In en, this message translates to:
  /// **'Input video · USD/second'**
  String get mediaVideoInput;

  /// No description provided for @mediaVideoPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Match input video rates using the output resolution and quality. Missing rates remain incomplete.'**
  String get mediaVideoPriceHint;

  /// No description provided for @channelTokenPlan.
  ///
  /// In en, this message translates to:
  /// **'Use Token Plan'**
  String get channelTokenPlan;

  /// No description provided for @channelTokenPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Generation and polling use the channel key. Local media uses separate upload credentials.'**
  String get channelTokenPlanHint;

  /// No description provided for @channelUploadEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Media upload endpoint'**
  String get channelUploadEndpoint;

  /// No description provided for @channelUploadKey.
  ///
  /// In en, this message translates to:
  /// **'Media upload API key'**
  String get channelUploadKey;

  /// No description provided for @channelUploadAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Use a regular Beijing Model Studio key for file uploads. Existing files are reused by content; download links are refreshed. Uploaded files remain in your account for reuse and can be deleted in file management after tasks finish.'**
  String get channelUploadAccountHint;

  /// No description provided for @channelUploadRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a separate upload API key and a valid non-Token Plan HTTPS endpoint.'**
  String get channelUploadRequired;

  /// No description provided for @modelPresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Built-in model preset'**
  String get modelPresetLabel;

  /// No description provided for @modelPresetMatched.
  ///
  /// In en, this message translates to:
  /// **'Matched: {name}'**
  String modelPresetMatched(String name);

  /// No description provided for @modelPresetApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied: {name}'**
  String modelPresetApplied(String name);

  /// No description provided for @modelPresetNone.
  ///
  /// In en, this message translates to:
  /// **'No automatic match — you can still pick a built-in preset manually'**
  String get modelPresetNone;

  /// No description provided for @modelPresetApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get modelPresetApply;

  /// No description provided for @modelPresetChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose preset'**
  String get modelPresetChoose;

  /// No description provided for @modelPresetPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select model preset'**
  String get modelPresetPickerTitle;

  /// No description provided for @modelPresetSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search model name, ID, or provider...'**
  String get modelPresetSearchHint;

  /// No description provided for @modelPresetThinkingTag.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get modelPresetThinkingTag;

  /// No description provided for @modelPresetDefaultPricingNote.
  ///
  /// In en, this message translates to:
  /// **'Official API pricing is used automatically when no fee group is assigned.'**
  String get modelPresetDefaultPricingNote;

  /// No description provided for @feeGroupLoadOfficialPreset.
  ///
  /// In en, this message translates to:
  /// **'Load official pricing'**
  String get feeGroupLoadOfficialPreset;

  /// No description provided for @feeGroupPresetPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Official API pricing presets'**
  String get feeGroupPresetPickerTitle;

  /// No description provided for @modelDefaultPricingShort.
  ///
  /// In en, this message translates to:
  /// **'Default pricing'**
  String get modelDefaultPricingShort;

  /// No description provided for @modelPresetReferencePrice.
  ///
  /// In en, this message translates to:
  /// **'Official reference: {price}'**
  String modelPresetReferencePrice(String price);

  /// No description provided for @tokenBudget.
  ///
  /// In en, this message translates to:
  /// **'Token Budget'**
  String get tokenBudget;

  /// No description provided for @behaviorAndExtensions.
  ///
  /// In en, this message translates to:
  /// **'Behavior & Extensions'**
  String get behaviorAndExtensions;

  /// No description provided for @supportsMultimodalInput.
  ///
  /// In en, this message translates to:
  /// **'Image / video input (Multimodal)'**
  String get supportsMultimodalInput;

  /// No description provided for @supportsMultimodalInputDesc.
  ///
  /// In en, this message translates to:
  /// **'Marks this chat model as multimodal for Prompt Assistant vision and AI Rename.'**
  String get supportsMultimodalInputDesc;

  /// No description provided for @reasoningEffortNotSupportedShort.
  ///
  /// In en, this message translates to:
  /// **'Not supported by this model or protocol'**
  String get reasoningEffortNotSupportedShort;

  /// No description provided for @transportCompatibility.
  ///
  /// In en, this message translates to:
  /// **'Transport Compatibility'**
  String get transportCompatibility;

  /// No description provided for @transportStreamIgnoredShort.
  ///
  /// In en, this message translates to:
  /// **'Ignored'**
  String get transportStreamIgnoredShort;

  /// No description provided for @transportSummary.
  ///
  /// In en, this message translates to:
  /// **'Stream {stream} · Standard {standard}'**
  String transportSummary(String stream, String standard);

  /// No description provided for @mediaModelChatControlsHiddenNote.
  ///
  /// In en, this message translates to:
  /// **'Image and video models do not use conversation context windows, agent vision, or text reasoning.'**
  String get mediaModelChatControlsHiddenNote;

  /// No description provided for @prompts.
  ///
  /// In en, this message translates to:
  /// **'Prompts'**
  String get prompts;

  /// No description provided for @promptLibrary.
  ///
  /// In en, this message translates to:
  /// **'Prompt Library'**
  String get promptLibrary;

  /// No description provided for @newPrompt.
  ///
  /// In en, this message translates to:
  /// **'New Prompt'**
  String get newPrompt;

  /// No description provided for @editPrompt.
  ///
  /// In en, this message translates to:
  /// **'Edit Prompt'**
  String get editPrompt;

  /// No description provided for @noPromptsSaved.
  ///
  /// In en, this message translates to:
  /// **'No prompts saved'**
  String get noPromptsSaved;

  /// No description provided for @createFirstPrompt.
  ///
  /// In en, this message translates to:
  /// **'Create First Prompt'**
  String get createFirstPrompt;

  /// No description provided for @deletePromptConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Prompt?'**
  String get deletePromptConfirmTitle;

  /// No description provided for @deletePromptConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"?'**
  String deletePromptConfirmMessage(String title);

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @tagCategory.
  ///
  /// In en, this message translates to:
  /// **'Tag (Category)'**
  String get tagCategory;

  /// No description provided for @promptContent.
  ///
  /// In en, this message translates to:
  /// **'Prompt Content'**
  String get promptContent;

  /// No description provided for @userPrompts.
  ///
  /// In en, this message translates to:
  /// **'User Prompts'**
  String get userPrompts;

  /// No description provided for @refinerPrompts.
  ///
  /// In en, this message translates to:
  /// **'Refiner Prompts'**
  String get refinerPrompts;

  /// No description provided for @systemTemplates.
  ///
  /// In en, this message translates to:
  /// **'System Templates'**
  String get systemTemplates;

  /// No description provided for @templateType.
  ///
  /// In en, this message translates to:
  /// **'Template Type'**
  String get templateType;

  /// No description provided for @typeRename.
  ///
  /// In en, this message translates to:
  /// **'Batch Rename'**
  String get typeRename;

  /// No description provided for @typeRefiner.
  ///
  /// In en, this message translates to:
  /// **'Prompt Refiner'**
  String get typeRefiner;

  /// No description provided for @categoriesTab.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTab;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add Category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit Category'**
  String get editCategory;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @refiner.
  ///
  /// In en, this message translates to:
  /// **'Refiner'**
  String get refiner;

  /// No description provided for @selectionMode.
  ///
  /// In en, this message translates to:
  /// **'Selection Mode'**
  String get selectionMode;

  /// No description provided for @nSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} Selected'**
  String nSelected(int count);

  /// No description provided for @categorize.
  ///
  /// In en, this message translates to:
  /// **'Categorize'**
  String get categorize;

  /// No description provided for @bulkCategorize.
  ///
  /// In en, this message translates to:
  /// **'Bulk Categorize'**
  String get bulkCategorize;

  /// No description provided for @selectCategoriesToApply.
  ///
  /// In en, this message translates to:
  /// **'Select categories to apply to the selected prompts:'**
  String get selectCategoriesToApply;

  /// No description provided for @deleteNPromptsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} prompts?'**
  String deleteNPromptsConfirm(int count);

  /// No description provided for @actionCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get actionCannotBeUndone;

  /// No description provided for @deleteCategoryConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete category \"{name}\"? Prompts will be moved to General.'**
  String deleteCategoryConfirmMessage(String name);

  /// No description provided for @moveToTop.
  ///
  /// In en, this message translates to:
  /// **'Move to Top'**
  String get moveToTop;

  /// No description provided for @moveToBottom.
  ///
  /// In en, this message translates to:
  /// **'Move to Bottom'**
  String get moveToBottom;

  /// No description provided for @addSystemTemplateHint.
  ///
  /// In en, this message translates to:
  /// **'Add system templates for the Refiner or Batch Rename here.'**
  String get addSystemTemplateHint;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importFailed(String error);

  /// No description provided for @newTemplate.
  ///
  /// In en, this message translates to:
  /// **'New Template'**
  String get newTemplate;

  /// No description provided for @reorderDisabledWhileFiltered.
  ///
  /// In en, this message translates to:
  /// **'Reordering is unavailable while a filter or search is active'**
  String get reorderDisabledWhileFiltered;

  /// No description provided for @matchModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get matchModeLabel;

  /// No description provided for @matchAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get matchAny;

  /// No description provided for @matchAllTags.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get matchAllTags;

  /// No description provided for @promptFilterSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} categories · {matches} matching'**
  String promptFilterSummary(int count, int matches);

  /// No description provided for @promptEditorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Once saved, apply it from the workbench in one click'**
  String get promptEditorSubtitle;

  /// No description provided for @categoryColorHint.
  ///
  /// In en, this message translates to:
  /// **'Colour only tells categories apart'**
  String get categoryColorHint;

  /// No description provided for @promptCount.
  ///
  /// In en, this message translates to:
  /// **'{count} prompts'**
  String promptCount(int count);

  /// No description provided for @categoryDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Deleting a category moves its prompts to General; they are not deleted.'**
  String get categoryDeleteNote;

  /// No description provided for @importFileSummary.
  ///
  /// In en, this message translates to:
  /// **'{file} · {count} items'**
  String importFileSummary(String file, int count);

  /// No description provided for @importMergeDetail.
  ///
  /// In en, this message translates to:
  /// **'Keep the existing {current}, add the new ones'**
  String importMergeDetail(int current);

  /// No description provided for @importReplaceDetail.
  ///
  /// In en, this message translates to:
  /// **'Delete the existing {current}, keep only the {count} in the file'**
  String importReplaceDetail(int current, int count);

  /// No description provided for @promptLibraryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Save the prompts you use most in the workbench and apply them in one click next time.'**
  String get promptLibraryEmptyHint;

  /// No description provided for @colorPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get colorPresets;

  /// No description provided for @presetOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get presetOutput;

  /// No description provided for @presetOutputPrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get presetOutputPrompt;

  /// No description provided for @presetOutputAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis text'**
  String get presetOutputAnalysis;

  /// No description provided for @presetOutputAnalysisShort.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get presetOutputAnalysisShort;

  /// No description provided for @presetOutputPromptHelp.
  ///
  /// In en, this message translates to:
  /// **'The assistant delivers the result as a versioned prompt card you can apply to the workbench in one click.'**
  String get presetOutputPromptHelp;

  /// No description provided for @presetOutputAnalysisHelp.
  ///
  /// In en, this message translates to:
  /// **'The assistant answers right in the chat, in the structure this preset lays down, and the result can be copied. It can still hand you a prompt when you ask for one.'**
  String get presetOutputAnalysisHelp;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @connectivity.
  ///
  /// In en, this message translates to:
  /// **'Connectivity'**
  String get connectivity;

  /// No description provided for @application.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get application;

  /// No description provided for @proxySettings.
  ///
  /// In en, this message translates to:
  /// **'Proxy Settings'**
  String get proxySettings;

  /// No description provided for @enableProxy.
  ///
  /// In en, this message translates to:
  /// **'Enable Global Proxy'**
  String get enableProxy;

  /// No description provided for @proxyUrl.
  ///
  /// In en, this message translates to:
  /// **'Proxy URL (host:port)'**
  String get proxyUrl;

  /// No description provided for @proxyUsername.
  ///
  /// In en, this message translates to:
  /// **'Proxy Username (Optional)'**
  String get proxyUsername;

  /// No description provided for @proxyPassword.
  ///
  /// In en, this message translates to:
  /// **'Proxy Password (Optional)'**
  String get proxyPassword;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @themeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get themeAuto;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeColor.
  ///
  /// In en, this message translates to:
  /// **'Theme Color'**
  String get themeColor;

  /// No description provided for @themeColorHintCards.
  ///
  /// In en, this message translates to:
  /// **'Each card shows light mode on the left and dark mode on the right, drawn in the shade that mode really uses. The two shades are calibrated separately: the light one is deeper so white labels stay legible; the dark one is lighter and more saturated, with a dark ink for anything written on it.'**
  String get themeColorHintCards;

  /// No description provided for @themeColorHintDots.
  ///
  /// In en, this message translates to:
  /// **'Each theme colour comes as two calibrated shades: light mode uses the deeper one, dark mode the lighter, more saturated one. Long-press a swatch to see the values.'**
  String get themeColorHintDots;

  /// No description provided for @themeColorPair.
  ///
  /// In en, this message translates to:
  /// **'Light {light} · Dark {dark}'**
  String themeColorPair(String light, String dark);

  /// No description provided for @themeColorCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get themeColorCustom;

  /// No description provided for @font.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get font;

  /// No description provided for @fontSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get fontSystem;

  /// No description provided for @fontDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download Font'**
  String get fontDownloadTitle;

  /// No description provided for @fontDownloadPrompt.
  ///
  /// In en, this message translates to:
  /// **'This font isn\'t bundled with the app and needs to be downloaded once before it can be used.'**
  String get fontDownloadPrompt;

  /// No description provided for @fontDownloadAction.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get fontDownloadAction;

  /// No description provided for @fontDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading font…'**
  String get fontDownloading;

  /// No description provided for @fontDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Font download failed. Check your connection and try again.'**
  String get fontDownloadFailed;

  /// No description provided for @renderingGpu.
  ///
  /// In en, this message translates to:
  /// **'Rendering GPU'**
  String get renderingGpu;

  /// No description provided for @renderingGpuUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not be determined'**
  String get renderingGpuUnavailable;

  /// No description provided for @openGraphicsSettings.
  ///
  /// In en, this message translates to:
  /// **'Windows graphics settings'**
  String get openGraphicsSettings;

  /// No description provided for @reduceVisualEffects.
  ///
  /// In en, this message translates to:
  /// **'Reduce visual effects'**
  String get reduceVisualEffects;

  /// No description provided for @reduceVisualEffectsDesc.
  ///
  /// In en, this message translates to:
  /// **'Turns off the blur effects for smoother performance on integrated or low-power GPUs.'**
  String get reduceVisualEffectsDesc;

  /// No description provided for @endpointUrl.
  ///
  /// In en, this message translates to:
  /// **'Endpoint URL'**
  String get endpointUrl;

  /// No description provided for @apiKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get apiKey;

  /// No description provided for @outputDirectory.
  ///
  /// In en, this message translates to:
  /// **'Output Directory'**
  String get outputDirectory;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @dataManagement.
  ///
  /// In en, this message translates to:
  /// **'Data Management'**
  String get dataManagement;

  /// No description provided for @exportSettings.
  ///
  /// In en, this message translates to:
  /// **'Export Settings'**
  String get exportSettings;

  /// No description provided for @importSettings.
  ///
  /// In en, this message translates to:
  /// **'Import Settings'**
  String get importSettings;

  /// No description provided for @openAppDataDirectory.
  ///
  /// In en, this message translates to:
  /// **'Open App Data Directory'**
  String get openAppDataDirectory;

  /// No description provided for @mcpServerSettings.
  ///
  /// In en, this message translates to:
  /// **'MCP Server Settings'**
  String get mcpServerSettings;

  /// No description provided for @enableMcpServer.
  ///
  /// In en, this message translates to:
  /// **'Enable MCP Server'**
  String get enableMcpServer;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @resetAllSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset All Settings'**
  String get resetAllSettings;

  /// No description provided for @confirmReset.
  ///
  /// In en, this message translates to:
  /// **'Reset All Settings?'**
  String get confirmReset;

  /// No description provided for @resetWarning.
  ///
  /// In en, this message translates to:
  /// **'This will delete all configurations, models, and added folders. This action cannot be undone.'**
  String get resetWarning;

  /// No description provided for @resetEverything.
  ///
  /// In en, this message translates to:
  /// **'Reset Everything'**
  String get resetEverything;

  /// No description provided for @settingsExported.
  ///
  /// In en, this message translates to:
  /// **'Settings exported successfully'**
  String get settingsExported;

  /// No description provided for @settingsImported.
  ///
  /// In en, this message translates to:
  /// **'Settings imported successfully'**
  String get settingsImported;

  /// No description provided for @exportOptions.
  ///
  /// In en, this message translates to:
  /// **'Export Options'**
  String get exportOptions;

  /// No description provided for @includeDirectories.
  ///
  /// In en, this message translates to:
  /// **'Include Directory Config'**
  String get includeDirectories;

  /// No description provided for @includeDirectoriesDesc.
  ///
  /// In en, this message translates to:
  /// **'Workbench/Browser directories and output path'**
  String get includeDirectoriesDesc;

  /// No description provided for @includePrompts.
  ///
  /// In en, this message translates to:
  /// **'Include Prompts'**
  String get includePrompts;

  /// No description provided for @includePromptsDesc.
  ///
  /// In en, this message translates to:
  /// **'User and system prompt library'**
  String get includePromptsDesc;

  /// No description provided for @includeUsage.
  ///
  /// In en, this message translates to:
  /// **'Include Usage Metrics'**
  String get includeUsage;

  /// No description provided for @includeUsageDesc.
  ///
  /// In en, this message translates to:
  /// **'API token consumption history'**
  String get includeUsageDesc;

  /// No description provided for @exportNow.
  ///
  /// In en, this message translates to:
  /// **'Export Now'**
  String get exportNow;

  /// No description provided for @importOptions.
  ///
  /// In en, this message translates to:
  /// **'Import Options'**
  String get importOptions;

  /// No description provided for @notInBackup.
  ///
  /// In en, this message translates to:
  /// **'Not available in backup file'**
  String get notInBackup;

  /// No description provided for @importSettingsConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will replace all your current models, channels, and categories. \n\nNote: Standalone prompt library is NOT affected by this import. Use the Prompts screen for prompt data management.'**
  String get importSettingsConfirm;

  /// No description provided for @importAndReplace.
  ///
  /// In en, this message translates to:
  /// **'Import & Replace'**
  String get importAndReplace;

  /// No description provided for @importErrorPromptsOnly.
  ///
  /// In en, this message translates to:
  /// **'This is a prompt library export, not a full backup. Import it from the Prompts screen instead.'**
  String get importErrorPromptsOnly;

  /// No description provided for @importErrorNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a valid backup. Choose a file exported with Export Settings.'**
  String get importErrorNotABackup;

  /// No description provided for @importErrorNewerSchema.
  ///
  /// In en, this message translates to:
  /// **'This backup was created by a newer version of the app. Please update before importing it.'**
  String get importErrorNewerSchema;

  /// No description provided for @importMode.
  ///
  /// In en, this message translates to:
  /// **'Import Mode'**
  String get importMode;

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @replaceAll.
  ///
  /// In en, this message translates to:
  /// **'Replace All'**
  String get replaceAll;

  /// No description provided for @portableMode.
  ///
  /// In en, this message translates to:
  /// **'Portable Mode'**
  String get portableMode;

  /// No description provided for @portableModeDesc.
  ///
  /// In en, this message translates to:
  /// **'Store database and cache in the application folder (requires restart)'**
  String get portableModeDesc;

  /// No description provided for @restartRequired.
  ///
  /// In en, this message translates to:
  /// **'Restart Required'**
  String get restartRequired;

  /// No description provided for @restartMessage.
  ///
  /// In en, this message translates to:
  /// **'The application must be restarted to apply changes to the data storage location.'**
  String get restartMessage;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable System Notifications'**
  String get enableNotifications;

  /// No description provided for @runSetupWizard.
  ///
  /// In en, this message translates to:
  /// **'Run Setup Wizard'**
  String get runSetupWizard;

  /// No description provided for @clearTempFiles.
  ///
  /// In en, this message translates to:
  /// **'Clear Temporary Files'**
  String get clearTempFiles;

  /// No description provided for @clearCookieHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear Cookie History'**
  String get clearCookieHistory;

  /// No description provided for @clearCookieHistoryNote.
  ///
  /// In en, this message translates to:
  /// **'Site cookies the downloader remembered'**
  String get clearCookieHistoryNote;

  /// No description provided for @clearCookieHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Forget every site cookie the downloader remembered? Downloads already queued keep theirs.'**
  String get clearCookieHistoryConfirm;

  /// No description provided for @cookieHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Cookie history cleared.'**
  String get cookieHistoryCleared;

  /// No description provided for @clearTempFilesConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Temporary Files?'**
  String get clearTempFilesConfirmTitle;

  /// No description provided for @clearTempFilesConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Deletes {size} of masks, crop copies, downloader cache and video thumbnails. Entries in the temporary workspace that point at these files are removed with them; files in your own folders are untouched.'**
  String clearTempFilesConfirmMessage(String size);

  /// No description provided for @tempFilesCleared.
  ///
  /// In en, this message translates to:
  /// **'Freed {size}.'**
  String tempFilesCleared(String size);

  /// No description provided for @enableApiDebug.
  ///
  /// In en, this message translates to:
  /// **'Enable API Debug Logging'**
  String get enableApiDebug;

  /// No description provided for @apiDebugDesc.
  ///
  /// In en, this message translates to:
  /// **'Logs raw API requests and responses to files for troubleshooting. Warning: Sensitive data like API Keys might be logged if not masked.'**
  String get apiDebugDesc;

  /// No description provided for @openLogFolder.
  ///
  /// In en, this message translates to:
  /// **'Open Log Folder'**
  String get openLogFolder;

  /// No description provided for @iosOutputRecommend.
  ///
  /// In en, this message translates to:
  /// **'Recommended: Leave as default on iOS. The app\'s folder is visible in the \'Files\' app.'**
  String get iosOutputRecommend;

  /// No description provided for @knowledgeBaseFolder.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Base Folder'**
  String get knowledgeBaseFolder;

  /// No description provided for @kbOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open Folder'**
  String get kbOpenFolder;

  /// No description provided for @kbInvalidDir.
  ///
  /// In en, this message translates to:
  /// **'Folder not found'**
  String get kbInvalidDir;

  /// No description provided for @kbMissingEntry.
  ///
  /// In en, this message translates to:
  /// **'README.md entry file not found in the folder'**
  String get kbMissingEntry;

  /// No description provided for @assistantContextRatio.
  ///
  /// In en, this message translates to:
  /// **'Assistant Summary Limit'**
  String get assistantContextRatio;

  /// No description provided for @assistantContextRatioDesc.
  ///
  /// In en, this message translates to:
  /// **'The prompt assistant summarizes the conversation once it fills this share of the model\'s context window, freeing room to keep working. Only applies to models with a context window set.'**
  String get assistantContextRatioDesc;

  /// No description provided for @kbSubAgent.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Sub-agent'**
  String get kbSubAgent;

  /// No description provided for @kbSubAgentDesc.
  ///
  /// In en, this message translates to:
  /// **'Let the assistant hand knowledge-base research to a sub-agent that reads files in its own separate context, keeping the main conversation small. Experimental.'**
  String get kbSubAgentDesc;

  /// No description provided for @kbSubAgentModel.
  ///
  /// In en, this message translates to:
  /// **'Sub-agent Model'**
  String get kbSubAgentModel;

  /// No description provided for @kbSubAgentModelFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow session model'**
  String get kbSubAgentModelFollow;

  /// No description provided for @kbSubAgentModelMissing.
  ///
  /// In en, this message translates to:
  /// **'The bound model no longer exists — delegation is disabled until you pick another.'**
  String get kbSubAgentModelMissing;

  /// No description provided for @assistantRetention.
  ///
  /// In en, this message translates to:
  /// **'Assistant Conversations to Keep'**
  String get assistantRetention;

  /// No description provided for @assistantRetentionDesc.
  ///
  /// In en, this message translates to:
  /// **'Older prompt assistant conversations beyond this count are deleted automatically'**
  String get assistantRetentionDesc;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(Object version);

  /// No description provided for @aboutGithubRepo.
  ///
  /// In en, this message translates to:
  /// **'GitHub Repository'**
  String get aboutGithubRepo;

  /// No description provided for @aboutViewSource.
  ///
  /// In en, this message translates to:
  /// **'View source code and releases'**
  String get aboutViewSource;

  /// No description provided for @aboutPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get aboutPrivacyPolicy;

  /// No description provided for @aboutPrivacyPolicyNote.
  ///
  /// In en, this message translates to:
  /// **'How your data is used, stored and shared'**
  String get aboutPrivacyPolicyNote;

  /// No description provided for @aboutLicense.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get aboutLicense;

  /// No description provided for @aboutCopyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright © {year} {holder}. Released under the MIT License.'**
  String aboutCopyright(Object year, Object holder);

  /// No description provided for @aboutVersionBuild.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · build {build}'**
  String aboutVersionBuild(Object version, Object build);

  /// No description provided for @aboutChangelog.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get aboutChangelog;

  /// No description provided for @aboutChangelogNote.
  ///
  /// In en, this message translates to:
  /// **'Every release and what changed in it'**
  String get aboutChangelogNote;

  /// No description provided for @aboutThirdParty.
  ///
  /// In en, this message translates to:
  /// **'Third-party licenses'**
  String get aboutThirdParty;

  /// No description provided for @aboutThirdPartyNote.
  ///
  /// In en, this message translates to:
  /// **'The open-source components this app is built on'**
  String get aboutThirdPartyNote;

  /// No description provided for @aboutFeedback.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get aboutFeedback;

  /// No description provided for @aboutFeedbackNote.
  ///
  /// In en, this message translates to:
  /// **'Please attach the runtime info below and a log excerpt'**
  String get aboutFeedbackNote;

  /// No description provided for @aboutActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get aboutActionOpen;

  /// No description provided for @aboutActionView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get aboutActionView;

  /// No description provided for @aboutRuntime.
  ///
  /// In en, this message translates to:
  /// **'Runtime info'**
  String get aboutRuntime;

  /// No description provided for @aboutRuntimeHint.
  ///
  /// In en, this message translates to:
  /// **'Copy this whole block into the issue when you report a problem.'**
  String get aboutRuntimeHint;

  /// No description provided for @aboutRuntimeCopied.
  ///
  /// In en, this message translates to:
  /// **'Runtime info copied'**
  String get aboutRuntimeCopied;

  /// No description provided for @aboutMetaVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutMetaVersion;

  /// No description provided for @aboutMetaEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get aboutMetaEngine;

  /// No description provided for @aboutMetaPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get aboutMetaPlatform;

  /// No description provided for @aboutMetaDataDir.
  ///
  /// In en, this message translates to:
  /// **'Data directory'**
  String get aboutMetaDataDir;

  /// No description provided for @aboutModelNotice.
  ///
  /// In en, this message translates to:
  /// **'This app ships no model weights. Ownership of what you generate, and compliance with the rules around it, are governed by each provider’s own terms of service.'**
  String get aboutModelNotice;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeMode;

  /// No description provided for @visualEffects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get visualEffects;

  /// No description provided for @settingsGroupNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications & logging'**
  String get settingsGroupNotifications;

  /// No description provided for @settingsGroupDirectories.
  ///
  /// In en, this message translates to:
  /// **'Directories'**
  String get settingsGroupDirectories;

  /// No description provided for @settingsGroupAssistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get settingsGroupAssistant;

  /// No description provided for @customAccentTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom theme color'**
  String get customAccentTitle;

  /// No description provided for @customAccentHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the ring or paste a hex value'**
  String get customAccentHint;

  /// No description provided for @customAccentDerived.
  ///
  /// In en, this message translates to:
  /// **'Derived pair'**
  String get customAccentDerived;

  /// No description provided for @customAccentPassed.
  ///
  /// In en, this message translates to:
  /// **'White labels hold; the button keeps white text.'**
  String get customAccentPassed;

  /// No description provided for @customAccentInkFallback.
  ///
  /// In en, this message translates to:
  /// **'White can\'t hold on this shade, so the button uses a deep ink of the same hue.'**
  String get customAccentInkFallback;

  /// No description provided for @customAccentFailed.
  ///
  /// In en, this message translates to:
  /// **'This colour can\'t meet the contrast floor.'**
  String get customAccentFailed;

  /// No description provided for @fontFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follows the operating system'**
  String get fontFollowSystem;

  /// No description provided for @fontNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get fontNotDownloaded;

  /// No description provided for @fontDownloadedOffline.
  ///
  /// In en, this message translates to:
  /// **'Downloaded · available offline'**
  String get fontDownloadedOffline;

  /// No description provided for @languageFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follows the system language'**
  String get languageFollowSystem;

  /// No description provided for @exportSettingsNote.
  ///
  /// In en, this message translates to:
  /// **'Directories, prompts and usage are optional; API keys are never included'**
  String get exportSettingsNote;

  /// No description provided for @clearTempFilesNote.
  ///
  /// In en, this message translates to:
  /// **'Masks · crop copies · downloader cache · video thumbnails'**
  String get clearTempFilesNote;

  /// No description provided for @resetAllSettingsNote.
  ///
  /// In en, this message translates to:
  /// **'Back to the first-run state'**
  String get resetAllSettingsNote;

  /// No description provided for @resetIrreversible.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone'**
  String get resetIrreversible;

  /// No description provided for @proxyAppliesToAll.
  ///
  /// In en, this message translates to:
  /// **'Applies to all channel requests'**
  String get proxyAppliesToAll;

  /// No description provided for @notificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Notify when a task finishes or fails'**
  String get notificationsDesc;

  /// No description provided for @mcpServerDesc.
  ///
  /// In en, this message translates to:
  /// **'Lets external tools call this app over MCP'**
  String get mcpServerDesc;

  /// No description provided for @mcpComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon (not in this version)'**
  String get mcpComingSoon;

  /// No description provided for @mcpLocalDescription.
  ///
  /// In en, this message translates to:
  /// **'Local agents can generate images and videos with your configured models while this app is running. Provider charges may apply.'**
  String get mcpLocalDescription;

  /// No description provided for @mcpDesktopOnly.
  ///
  /// In en, this message translates to:
  /// **'MCP hosting is available on desktop.'**
  String get mcpDesktopOnly;

  /// No description provided for @mcpRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get mcpRunning;

  /// No description provided for @mcpStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get mcpStopped;

  /// No description provided for @mcpChanging.
  ///
  /// In en, this message translates to:
  /// **'Updating server…'**
  String get mcpChanging;

  /// No description provided for @mcpInvalidPort.
  ///
  /// In en, this message translates to:
  /// **'Use a port from 1024 to 65535.'**
  String get mcpInvalidPort;

  /// No description provided for @mcpInvalidFolder.
  ///
  /// In en, this message translates to:
  /// **'Each folder must be an existing absolute directory path.'**
  String get mcpInvalidFolder;

  /// No description provided for @mcpPortBusy.
  ///
  /// In en, this message translates to:
  /// **'Cannot start the server. Choose an available port and apply again.'**
  String get mcpPortBusy;

  /// No description provided for @mcpSettingsError.
  ///
  /// In en, this message translates to:
  /// **'Could not update MCP settings. Please try again.'**
  String get mcpSettingsError;

  /// No description provided for @mcpReferenceFolders.
  ///
  /// In en, this message translates to:
  /// **'Allowed reference folders'**
  String get mcpReferenceFolders;

  /// No description provided for @mcpFoldersHint.
  ///
  /// In en, this message translates to:
  /// **'One absolute path per line. /folder/* allows direct files; /folder/** or /folder includes subfolders. Empty allows no local files.'**
  String get mcpFoldersHint;

  /// No description provided for @mcpCredentialNote.
  ///
  /// In en, this message translates to:
  /// **'Connection configuration includes a private access token. Only share it with trusted agents. Rotating it disconnects existing clients.'**
  String get mcpCredentialNote;

  /// No description provided for @mcpApply.
  ///
  /// In en, this message translates to:
  /// **'Apply settings'**
  String get mcpApply;

  /// No description provided for @mcpCopyConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Copy connection configuration'**
  String get mcpCopyConfiguration;

  /// No description provided for @mcpCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get mcpCopied;

  /// No description provided for @mcpRotateToken.
  ///
  /// In en, this message translates to:
  /// **'Rotate access token'**
  String get mcpRotateToken;

  /// No description provided for @mcpTaskOrigin.
  ///
  /// In en, this message translates to:
  /// **'External agent · MCP'**
  String get mcpTaskOrigin;

  /// No description provided for @gptImageGenerationSettings.
  ///
  /// In en, this message translates to:
  /// **'Image generation'**
  String get gptImageGenerationSettings;

  /// No description provided for @gptImageTimeout.
  ///
  /// In en, this message translates to:
  /// **'GPT Image timeout'**
  String get gptImageTimeout;

  /// No description provided for @gptImageTimeoutDesc.
  ///
  /// In en, this message translates to:
  /// **'Warn when GPT Image takes longer than this. Keep waiting and save late results until you cancel. Applies to new requests.'**
  String get gptImageTimeoutDesc;

  /// No description provided for @gptImageTimeoutMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String gptImageTimeoutMinutes(int minutes);

  /// No description provided for @aiConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'AI data sharing'**
  String get aiConsentTitle;

  /// No description provided for @aiConsentRecipient.
  ///
  /// In en, this message translates to:
  /// **'Actual recipient'**
  String get aiConsentRecipient;

  /// No description provided for @aiConsentConfiguredService.
  ///
  /// In en, this message translates to:
  /// **'Configured service: {address}'**
  String aiConsentConfiguredService(String address);

  /// No description provided for @aiConsentProxy.
  ///
  /// In en, this message translates to:
  /// **'Proxy: {address}'**
  String aiConsentProxy(String address);

  /// No description provided for @aiConsentData.
  ///
  /// In en, this message translates to:
  /// **'Depending on the feature, requests may contain prompts and conversation history, selected images/masks, video/audio, filenames and local paths, knowledge excerpts and tool results. Your API key is sent for authentication; the recipient also sees network metadata such as your IP address.'**
  String get aiConsentData;

  /// No description provided for @aiConsentPurpose.
  ///
  /// In en, this message translates to:
  /// **'This service processes generation, assistant, prompt refinement and AI rename requests, including batches, retries, restored tasks and MCP-triggered requests. Model discovery, job status checks and result retrieval also contact it.'**
  String get aiConsentPurpose;

  /// No description provided for @aiConsentConsequences.
  ///
  /// In en, this message translates to:
  /// **'Allowing remembers permission for this service and recipient on this installation. Custom endpoints and relays are operated by whoever controls the address, not necessarily the model vendor. Their retention and training policies apply. You can revoke permission in Settings → About; this stops future requests but cannot recall data already sent.'**
  String get aiConsentConsequences;

  /// No description provided for @aiConsentDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get aiConsentDecline;

  /// No description provided for @aiConsentAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow sharing'**
  String get aiConsentAllow;

  /// No description provided for @aiConsentManageNote.
  ///
  /// In en, this message translates to:
  /// **'Revoke to block future AI requests to a recipient. Data already sent cannot be recalled. “Ask next time” only enables a new consent prompt; retry stopped tasks manually. Permission is not carried into backups or installation imports.'**
  String get aiConsentManageNote;

  /// No description provided for @aiConsentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No AI data sharing decisions yet. Permission will be requested before the first connection.'**
  String get aiConsentEmpty;

  /// No description provided for @aiConsentAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get aiConsentAllowed;

  /// No description provided for @aiConsentBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get aiConsentBlocked;

  /// No description provided for @aiConsentRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get aiConsentRevoke;

  /// No description provided for @aiConsentAskAgain.
  ///
  /// In en, this message translates to:
  /// **'Ask next time'**
  String get aiConsentAskAgain;

  /// No description provided for @aiConsentSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the decision. Requests remain blocked in this session. Please retry before quitting.'**
  String get aiConsentSaveFailed;

  /// No description provided for @aiConsentBlockedError.
  ///
  /// In en, this message translates to:
  /// **'AI data sharing is blocked. Review permission in Settings → About, then retry.'**
  String get aiConsentBlockedError;

  /// No description provided for @safetySettingsStoreDesc.
  ///
  /// In en, this message translates to:
  /// **'Only supported Gemini interfaces use these thresholds. This build requires medium or stricter filtering, including old task settings. Veo/Imagen and other services use their own policies; their filtering cannot be verified here.'**
  String get safetySettingsStoreDesc;

  /// No description provided for @safetyUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock editing'**
  String get safetyUnlockTitle;

  /// No description provided for @safetyUnlockWarning.
  ///
  /// In en, this message translates to:
  /// **'Reducing filtering can expose you to harmful or explicit content. These controls do not guarantee safe results or change other providers’ policies. Confirm only if you understand the effect. Unlocking does not change a value or retry tasks.'**
  String get safetyUnlockWarning;

  /// No description provided for @safetyUnlockConfirm.
  ///
  /// In en, this message translates to:
  /// **'I understand — unlock'**
  String get safetyUnlockConfirm;

  /// No description provided for @contentSafetyReport.
  ///
  /// In en, this message translates to:
  /// **'Report a content concern'**
  String get contentSafetyReport;

  /// No description provided for @contentSafetyReportNote.
  ///
  /// In en, this message translates to:
  /// **'Contact Joycai at joycai@joycai.cn about harmful generated content. Describe the issue, app version and service/model. Do not send API keys, private files or illegal imagery. Nothing is attached or sent automatically.'**
  String get contentSafetyReportNote;

  /// No description provided for @contentSafetyEmail.
  ///
  /// In en, this message translates to:
  /// **'Compose email'**
  String get contentSafetyEmail;

  /// No description provided for @contentSafetyCopyEmail.
  ///
  /// In en, this message translates to:
  /// **'Copy email address'**
  String get contentSafetyCopyEmail;

  /// No description provided for @contentSafetyEmailCopied.
  ///
  /// In en, this message translates to:
  /// **'Email address copied'**
  String get contentSafetyEmailCopied;

  /// No description provided for @contentSafetyEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open an email app. Copy the address and send your report manually.'**
  String get contentSafetyEmailFailed;

  /// No description provided for @macFullDiskAccess.
  ///
  /// In en, this message translates to:
  /// **'Full Disk Access'**
  String get macFullDiskAccess;

  /// No description provided for @macFullDiskAccessDescription.
  ///
  /// In en, this message translates to:
  /// **'Folder access still requires selecting a folder. If macOS privacy protection blocks an authorized folder, you can optionally grant Full Disk Access.'**
  String get macFullDiskAccessDescription;

  /// No description provided for @macFullDiskAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'View authorization instructions'**
  String get macFullDiskAccessHelp;

  /// No description provided for @macFullDiskAccessInstructions.
  ///
  /// In en, this message translates to:
  /// **'In System Settings → Privacy & Security → Full Disk Access, add this app and turn it on. Follow any restart prompt. This grants access to privacy-protected data; it does not disable App Sandbox or replace folder authorization.'**
  String get macFullDiskAccessInstructions;

  /// No description provided for @macOpenSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open System Settings'**
  String get macOpenSystemSettings;

  /// No description provided for @macPrivacySettingsOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open System Settings. Open Privacy & Security → Full Disk Access manually.'**
  String get macPrivacySettingsOpenFailed;

  /// No description provided for @macAuthorizedFolders.
  ///
  /// In en, this message translates to:
  /// **'Authorized folders'**
  String get macAuthorizedFolders;

  /// No description provided for @macAuthorizedFoldersDesc.
  ///
  /// In en, this message translates to:
  /// **'View or revoke macOS folder access permissions saved by this app. Removing a folder from a feature alone does not revoke its system permission.'**
  String get macAuthorizedFoldersDesc;

  /// No description provided for @macManageAuthorizedFolders.
  ///
  /// In en, this message translates to:
  /// **'Manage permissions'**
  String get macManageAuthorizedFolders;

  /// No description provided for @macNoAuthorizedFolders.
  ///
  /// In en, this message translates to:
  /// **'No external folder permissions are currently stored.'**
  String get macNoAuthorizedFolders;

  /// No description provided for @macAuthorizedFolderReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get macAuthorizedFolderReadOnly;

  /// No description provided for @macRevokeFolderAccess.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get macRevokeFolderAccess;

  /// No description provided for @macRevokeAllFolderAccess.
  ///
  /// In en, this message translates to:
  /// **'Revoke all'**
  String get macRevokeAllFolderAccess;

  /// No description provided for @macAuthorizedFoldersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load stored folder permissions.'**
  String get macAuthorizedFoldersLoadFailed;

  /// No description provided for @macAuthorizedFoldersRevokeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not revoke folder permission.'**
  String get macAuthorizedFoldersRevokeFailed;

  /// No description provided for @macAuthorizedFolderRevoked.
  ///
  /// In en, this message translates to:
  /// **'Folder permission revoked'**
  String get macAuthorizedFolderRevoked;

  /// No description provided for @macAuthorizedFoldersRevokedAll.
  ///
  /// In en, this message translates to:
  /// **'All folder permissions revoked'**
  String get macAuthorizedFoldersRevokedAll;

  /// No description provided for @proxyStatusEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get proxyStatusEnabled;

  /// No description provided for @proxyStatusDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get proxyStatusDisabled;

  /// No description provided for @proxyOptionalTag.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get proxyOptionalTag;

  /// No description provided for @proxyTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get proxyTestConnection;

  /// No description provided for @proxyTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get proxyTesting;

  /// No description provided for @proxyTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Proxy reachable · {ms} ms'**
  String proxyTestSuccess(int ms);

  /// No description provided for @proxyTestInvalidAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid host:port address.'**
  String get proxyTestInvalidAddress;

  /// No description provided for @proxyTestTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out.'**
  String get proxyTestTimedOut;

  /// No description provided for @proxyTestRefused.
  ///
  /// In en, this message translates to:
  /// **'Connection refused by proxy port.'**
  String get proxyTestRefused;

  /// No description provided for @proxyTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach proxy server.'**
  String get proxyTestFailed;

  /// No description provided for @mcpUnsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get mcpUnsavedChanges;

  /// No description provided for @mcpCopyEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Copy endpoint'**
  String get mcpCopyEndpoint;

  /// No description provided for @mcpAccessToken.
  ///
  /// In en, this message translates to:
  /// **'Access token'**
  String get mcpAccessToken;

  /// No description provided for @mcpRevealToken.
  ///
  /// In en, this message translates to:
  /// **'Show token'**
  String get mcpRevealToken;

  /// No description provided for @mcpHideToken.
  ///
  /// In en, this message translates to:
  /// **'Hide token'**
  String get mcpHideToken;

  /// No description provided for @mcpCopyToken.
  ///
  /// In en, this message translates to:
  /// **'Copy token'**
  String get mcpCopyToken;

  /// No description provided for @mcpTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Access token copied'**
  String get mcpTokenCopied;

  /// No description provided for @mcpEndpointCopied.
  ///
  /// In en, this message translates to:
  /// **'Endpoint copied'**
  String get mcpEndpointCopied;

  /// No description provided for @mcpFoldersViewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get mcpFoldersViewList;

  /// No description provided for @mcpFoldersViewText.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get mcpFoldersViewText;

  /// No description provided for @mcpAddFolder.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get mcpAddFolder;

  /// No description provided for @mcpBrowseFolder.
  ///
  /// In en, this message translates to:
  /// **'Browse folder'**
  String get mcpBrowseFolder;

  /// No description provided for @mcpFolderPathHint.
  ///
  /// In en, this message translates to:
  /// **'/path/to/references'**
  String get mcpFolderPathHint;

  /// No description provided for @mcpIncludeSubfolders.
  ///
  /// In en, this message translates to:
  /// **'Include subfolders (/**)'**
  String get mcpIncludeSubfolders;

  /// No description provided for @mcpFolderRecursive.
  ///
  /// In en, this message translates to:
  /// **'Subfolders'**
  String get mcpFolderRecursive;

  /// No description provided for @mcpFolderDirectOnly.
  ///
  /// In en, this message translates to:
  /// **'Direct only'**
  String get mcpFolderDirectOnly;

  /// No description provided for @mcpFoldersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No folders allowed yet. Leave empty to block local file access.'**
  String get mcpFoldersEmpty;

  /// No description provided for @mcpRemoveFolder.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get mcpRemoveFolder;

  /// No description provided for @mcpRotateTokenConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Rotate access token?'**
  String get mcpRotateTokenConfirmTitle;

  /// No description provided for @mcpRotateTokenConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Existing MCP clients using the current token will be disconnected until updated with the new configuration.'**
  String get mcpRotateTokenConfirmBody;

  /// No description provided for @mcpTokenRotated.
  ///
  /// In en, this message translates to:
  /// **'Access token rotated'**
  String get mcpTokenRotated;

  /// No description provided for @shortcutGridMove.
  ///
  /// In en, this message translates to:
  /// **'Move and select an item'**
  String get shortcutGridMove;

  /// No description provided for @shortcutGridExtend.
  ///
  /// In en, this message translates to:
  /// **'Extend item selection'**
  String get shortcutGridExtend;

  /// No description provided for @shortcutGridFocus.
  ///
  /// In en, this message translates to:
  /// **'Move item focus without selecting'**
  String get shortcutGridFocus;

  /// No description provided for @shortcutGridToggle.
  ///
  /// In en, this message translates to:
  /// **'Toggle focused item selection'**
  String get shortcutGridToggle;

  /// No description provided for @shortcutNavigateToDestination.
  ///
  /// In en, this message translates to:
  /// **'Go to page 1–9'**
  String get shortcutNavigateToDestination;

  /// No description provided for @shortcutShowShortcutPanel.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcutShowShortcutPanel;

  /// No description provided for @shortcutOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get shortcutOpenSettings;

  /// No description provided for @shortcutFocusSearch.
  ///
  /// In en, this message translates to:
  /// **'Search files'**
  String get shortcutFocusSearch;

  /// No description provided for @shortcutRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get shortcutRefresh;

  /// No description provided for @shortcutToggleLeftPanel.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the folder column'**
  String get shortcutToggleLeftPanel;

  /// No description provided for @shortcutToggleStaging.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the staging column'**
  String get shortcutToggleStaging;

  /// No description provided for @shortcutToggleConfigPanel.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the parameters panel'**
  String get shortcutToggleConfigPanel;

  /// No description provided for @shortcutExitSearch.
  ///
  /// In en, this message translates to:
  /// **'Leave search'**
  String get shortcutExitSearch;

  /// No description provided for @shortcutSelectWorkbenchTool.
  ///
  /// In en, this message translates to:
  /// **'Switch tool'**
  String get shortcutSelectWorkbenchTool;

  /// No description provided for @shortcutPreview.
  ///
  /// In en, this message translates to:
  /// **'Open preview'**
  String get shortcutPreview;

  /// No description provided for @shortcutRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get shortcutRename;

  /// No description provided for @shortcutDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get shortcutDelete;

  /// No description provided for @shortcutRenameFolder.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get shortcutRenameFolder;

  /// No description provided for @shortcutDeleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get shortcutDeleteFolder;

  /// No description provided for @shortcutSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get shortcutSelectAll;

  /// No description provided for @shortcutClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get shortcutClearSelection;

  /// No description provided for @shortcutCopyFileName.
  ///
  /// In en, this message translates to:
  /// **'Copy file name'**
  String get shortcutCopyFileName;

  /// No description provided for @shortcutRevealInFileManager.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get shortcutRevealInFileManager;

  /// No description provided for @shortcutOpenWithSystem.
  ///
  /// In en, this message translates to:
  /// **'Open with the default app'**
  String get shortcutOpenWithSystem;

  /// No description provided for @shortcutNewSubfolder.
  ///
  /// In en, this message translates to:
  /// **'New subfolder'**
  String get shortcutNewSubfolder;

  /// No description provided for @shortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcutsTitle;

  /// No description provided for @shortcutsGroupGlobal.
  ///
  /// In en, this message translates to:
  /// **'Anywhere'**
  String get shortcutsGroupGlobal;

  /// No description provided for @shortcutsGroupScreen.
  ///
  /// In en, this message translates to:
  /// **'This page'**
  String get shortcutsGroupScreen;

  /// No description provided for @shortcutsGroupFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get shortcutsGroupFiles;

  /// No description provided for @shortcutsPaneTree.
  ///
  /// In en, this message translates to:
  /// **'Folder tree'**
  String get shortcutsPaneTree;

  /// No description provided for @shortcutsPaneGrid.
  ///
  /// In en, this message translates to:
  /// **'File grid'**
  String get shortcutsPaneGrid;

  /// No description provided for @shortcutsPaneGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get shortcutsPaneGallery;

  /// No description provided for @shortcutsPaneStaging.
  ///
  /// In en, this message translates to:
  /// **'Staging'**
  String get shortcutsPaneStaging;

  /// No description provided for @shortcutsPaneCanvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get shortcutsPaneCanvas;

  /// No description provided for @shortcutWorkflowRun.
  ///
  /// In en, this message translates to:
  /// **'Run workflow'**
  String get shortcutWorkflowRun;

  /// No description provided for @shortcutWorkflowSave.
  ///
  /// In en, this message translates to:
  /// **'Save workflow'**
  String get shortcutWorkflowSave;

  /// No description provided for @shortcutWorkflowFitView.
  ///
  /// In en, this message translates to:
  /// **'Fit canvas to view'**
  String get shortcutWorkflowFitView;

  /// No description provided for @shortcutWorkflowAutoLayout.
  ///
  /// In en, this message translates to:
  /// **'Auto layout nodes'**
  String get shortcutWorkflowAutoLayout;

  /// No description provided for @shortcutWorkflowUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo workflow edit'**
  String get shortcutWorkflowUndo;

  /// No description provided for @shortcutWorkflowRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo workflow edit'**
  String get shortcutWorkflowRedo;

  /// No description provided for @shortcutWorkflowDeleteSelection.
  ///
  /// In en, this message translates to:
  /// **'Delete selected node or link'**
  String get shortcutWorkflowDeleteSelection;

  /// No description provided for @shortcutWorkflowClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Deselect or cancel wire'**
  String get shortcutWorkflowClearSelection;

  /// No description provided for @shortcutsActiveRegion.
  ///
  /// In en, this message translates to:
  /// **'active region: {region}'**
  String shortcutsActiveRegion(String region);

  /// No description provided for @shortcutsInactiveRegion.
  ///
  /// In en, this message translates to:
  /// **'not active'**
  String get shortcutsInactiveRegion;

  /// No description provided for @shortcutsActiveRegionNote.
  ///
  /// In en, this message translates to:
  /// **'These act on the active region, the one named above. Click a region to move the keyboard there — whichever region is listening draws its selection in the accent colour.'**
  String get shortcutsActiveRegionNote;

  /// No description provided for @shortcutsClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get shortcutsClose;

  /// No description provided for @shortcutsCustomise.
  ///
  /// In en, this message translates to:
  /// **'Custom key bindings'**
  String get shortcutsCustomise;

  /// No description provided for @shortcutsCustomiseLater.
  ///
  /// In en, this message translates to:
  /// **'a later round'**
  String get shortcutsCustomiseLater;

  /// No description provided for @shortcutNextPane.
  ///
  /// In en, this message translates to:
  /// **'Focus next visible pane'**
  String get shortcutNextPane;

  /// No description provided for @shortcutPreviousPane.
  ///
  /// In en, this message translates to:
  /// **'Focus previous visible pane'**
  String get shortcutPreviousPane;

  /// No description provided for @nativeMenuApp.
  ///
  /// In en, this message translates to:
  /// **'Joycai Image AI Toolkits'**
  String get nativeMenuApp;

  /// No description provided for @nativeMenuAbout.
  ///
  /// In en, this message translates to:
  /// **'About Joycai Image AI Toolkits'**
  String get nativeMenuAbout;

  /// No description provided for @nativeMenuSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings…'**
  String get nativeMenuSettings;

  /// No description provided for @nativeMenuServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get nativeMenuServices;

  /// No description provided for @nativeMenuHide.
  ///
  /// In en, this message translates to:
  /// **'Hide Joycai Image AI Toolkits'**
  String get nativeMenuHide;

  /// No description provided for @nativeMenuHideOthers.
  ///
  /// In en, this message translates to:
  /// **'Hide Others'**
  String get nativeMenuHideOthers;

  /// No description provided for @nativeMenuShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show All'**
  String get nativeMenuShowAll;

  /// No description provided for @nativeMenuQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit Joycai Image AI Toolkits'**
  String get nativeMenuQuit;

  /// No description provided for @nativeMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get nativeMenuEdit;

  /// No description provided for @nativeMenuUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get nativeMenuUndo;

  /// No description provided for @nativeMenuRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get nativeMenuRedo;

  /// No description provided for @nativeMenuCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get nativeMenuCut;

  /// No description provided for @nativeMenuCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get nativeMenuCopy;

  /// No description provided for @nativeMenuPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get nativeMenuPaste;

  /// No description provided for @nativeMenuPasteStyle.
  ///
  /// In en, this message translates to:
  /// **'Paste and Match Style'**
  String get nativeMenuPasteStyle;

  /// No description provided for @nativeMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get nativeMenuDelete;

  /// No description provided for @nativeMenuSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get nativeMenuSelectAll;

  /// No description provided for @nativeMenuFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get nativeMenuFind;

  /// No description provided for @nativeMenuFindPanel.
  ///
  /// In en, this message translates to:
  /// **'Find…'**
  String get nativeMenuFindPanel;

  /// No description provided for @nativeMenuReplace.
  ///
  /// In en, this message translates to:
  /// **'Find and Replace…'**
  String get nativeMenuReplace;

  /// No description provided for @nativeMenuFindNext.
  ///
  /// In en, this message translates to:
  /// **'Find Next'**
  String get nativeMenuFindNext;

  /// No description provided for @nativeMenuFindPrevious.
  ///
  /// In en, this message translates to:
  /// **'Find Previous'**
  String get nativeMenuFindPrevious;

  /// No description provided for @nativeMenuFindSelection.
  ///
  /// In en, this message translates to:
  /// **'Use Selection for Find'**
  String get nativeMenuFindSelection;

  /// No description provided for @nativeMenuJumpSelection.
  ///
  /// In en, this message translates to:
  /// **'Jump to Selection'**
  String get nativeMenuJumpSelection;

  /// No description provided for @nativeMenuSpelling.
  ///
  /// In en, this message translates to:
  /// **'Spelling and Grammar'**
  String get nativeMenuSpelling;

  /// No description provided for @nativeMenuShowSpelling.
  ///
  /// In en, this message translates to:
  /// **'Show Spelling and Grammar'**
  String get nativeMenuShowSpelling;

  /// No description provided for @nativeMenuCheckDocument.
  ///
  /// In en, this message translates to:
  /// **'Check Document Now'**
  String get nativeMenuCheckDocument;

  /// No description provided for @nativeMenuCheckTyping.
  ///
  /// In en, this message translates to:
  /// **'Check Spelling While Typing'**
  String get nativeMenuCheckTyping;

  /// No description provided for @nativeMenuCheckGrammar.
  ///
  /// In en, this message translates to:
  /// **'Check Grammar With Spelling'**
  String get nativeMenuCheckGrammar;

  /// No description provided for @nativeMenuCorrectSpelling.
  ///
  /// In en, this message translates to:
  /// **'Correct Spelling Automatically'**
  String get nativeMenuCorrectSpelling;

  /// No description provided for @nativeMenuSubstitutions.
  ///
  /// In en, this message translates to:
  /// **'Substitutions'**
  String get nativeMenuSubstitutions;

  /// No description provided for @nativeMenuShowSubstitutions.
  ///
  /// In en, this message translates to:
  /// **'Show Substitutions'**
  String get nativeMenuShowSubstitutions;

  /// No description provided for @nativeMenuSmartCopy.
  ///
  /// In en, this message translates to:
  /// **'Smart Copy/Paste'**
  String get nativeMenuSmartCopy;

  /// No description provided for @nativeMenuSmartQuotes.
  ///
  /// In en, this message translates to:
  /// **'Smart Quotes'**
  String get nativeMenuSmartQuotes;

  /// No description provided for @nativeMenuSmartDashes.
  ///
  /// In en, this message translates to:
  /// **'Smart Dashes'**
  String get nativeMenuSmartDashes;

  /// No description provided for @nativeMenuSmartLinks.
  ///
  /// In en, this message translates to:
  /// **'Smart Links'**
  String get nativeMenuSmartLinks;

  /// No description provided for @nativeMenuDataDetectors.
  ///
  /// In en, this message translates to:
  /// **'Data Detectors'**
  String get nativeMenuDataDetectors;

  /// No description provided for @nativeMenuTextReplacement.
  ///
  /// In en, this message translates to:
  /// **'Text Replacement'**
  String get nativeMenuTextReplacement;

  /// No description provided for @nativeMenuTransformations.
  ///
  /// In en, this message translates to:
  /// **'Transformations'**
  String get nativeMenuTransformations;

  /// No description provided for @nativeMenuUpperCase.
  ///
  /// In en, this message translates to:
  /// **'Make Upper Case'**
  String get nativeMenuUpperCase;

  /// No description provided for @nativeMenuLowerCase.
  ///
  /// In en, this message translates to:
  /// **'Make Lower Case'**
  String get nativeMenuLowerCase;

  /// No description provided for @nativeMenuCapitalize.
  ///
  /// In en, this message translates to:
  /// **'Capitalize'**
  String get nativeMenuCapitalize;

  /// No description provided for @nativeMenuSpeech.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get nativeMenuSpeech;

  /// No description provided for @nativeMenuStartSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Start Speaking'**
  String get nativeMenuStartSpeaking;

  /// No description provided for @nativeMenuStopSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Stop Speaking'**
  String get nativeMenuStopSpeaking;

  /// No description provided for @nativeMenuView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get nativeMenuView;

  /// No description provided for @nativeMenuFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Enter Full Screen'**
  String get nativeMenuFullScreen;

  /// No description provided for @nativeMenuWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get nativeMenuWindow;

  /// No description provided for @nativeMenuMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get nativeMenuMinimize;

  /// No description provided for @nativeMenuZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get nativeMenuZoom;

  /// No description provided for @nativeMenuBringFront.
  ///
  /// In en, this message translates to:
  /// **'Bring All to Front'**
  String get nativeMenuBringFront;

  /// No description provided for @nativeMenuHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get nativeMenuHelp;

  /// No description provided for @workflowRestartHold.
  ///
  /// In en, this message translates to:
  /// **'This workflow was pending when the app closed. Continuing may incur charges.'**
  String get workflowRestartHold;

  /// No description provided for @workflowConfirmResume.
  ///
  /// In en, this message translates to:
  /// **'Confirm and continue'**
  String get workflowConfirmResume;

  /// No description provided for @taskCancellationSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save cancellation. Check the task list and available storage.'**
  String get taskCancellationSaveFailed;

  /// No description provided for @workflowRecoveryBlocked.
  ///
  /// In en, this message translates to:
  /// **'Cancellation is waiting to be saved. Check your storage and try cancelling again.'**
  String get workflowRecoveryBlocked;

  /// No description provided for @workflowResumeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resume this workflow. Check your storage and try again.'**
  String get workflowResumeFailed;

  /// No description provided for @videoJobOriginMissing.
  ///
  /// In en, this message translates to:
  /// **'This video job was saved without its submission address. The job ID is kept, but the original service cannot be verified.'**
  String get videoJobOriginMissing;

  /// No description provided for @videoJobOriginInvalid.
  ///
  /// In en, this message translates to:
  /// **'This video job has an invalid submission record. Any saved job ID is kept for recovery.'**
  String get videoJobOriginInvalid;

  /// No description provided for @videoJobOriginChanged.
  ///
  /// In en, this message translates to:
  /// **'The original model or service for this video job is unavailable or has changed. Restore the original configuration and resume the job.'**
  String get videoJobOriginChanged;

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @taskQueueManager.
  ///
  /// In en, this message translates to:
  /// **'Task Queue Manager'**
  String get taskQueueManager;

  /// No description provided for @noTasksInQueue.
  ///
  /// In en, this message translates to:
  /// **'No tasks in queue'**
  String get noTasksInQueue;

  /// No description provided for @submitTaskFromWorkbench.
  ///
  /// In en, this message translates to:
  /// **'Submit a task from the Workbench to see it here.'**
  String get submitTaskFromWorkbench;

  /// No description provided for @taskId.
  ///
  /// In en, this message translates to:
  /// **'Task ID: {id}'**
  String taskId(String id);

  /// No description provided for @pendingTasks.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingTasks;

  /// No description provided for @processingTasks.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get processingTasks;

  /// No description provided for @completedTasks.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedTasks;

  /// No description provided for @failedTasks.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failedTasks;

  /// No description provided for @clearCompleted.
  ///
  /// In en, this message translates to:
  /// **'Clear Completed'**
  String get clearCompleted;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// No description provided for @cancelAllPending.
  ///
  /// In en, this message translates to:
  /// **'Cancel All Pending'**
  String get cancelAllPending;

  /// No description provided for @cancelTask.
  ///
  /// In en, this message translates to:
  /// **'Cancel Task'**
  String get cancelTask;

  /// No description provided for @removeFromList.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get removeFromList;

  /// No description provided for @images.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get images;

  /// No description provided for @filesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} files'**
  String filesCount(int count);

  /// No description provided for @runningCount.
  ///
  /// In en, this message translates to:
  /// **'{count} running'**
  String runningCount(int count);

  /// No description provided for @plannedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} planned'**
  String plannedCount(int count);

  /// No description provided for @taskCompletedNotification.
  ///
  /// In en, this message translates to:
  /// **'Task Completed'**
  String get taskCompletedNotification;

  /// No description provided for @taskFailedNotification.
  ///
  /// In en, this message translates to:
  /// **'Task Failed'**
  String get taskFailedNotification;

  /// No description provided for @taskCompletedBody.
  ///
  /// In en, this message translates to:
  /// **'Task {id} has finished successfully.'**
  String taskCompletedBody(String id);

  /// No description provided for @taskFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Task {id} has failed.'**
  String taskFailedBody(String id);

  /// No description provided for @queueSettings.
  ///
  /// In en, this message translates to:
  /// **'Queue Settings'**
  String get queueSettings;

  /// No description provided for @concurrencyLimit.
  ///
  /// In en, this message translates to:
  /// **'Concurrency Limit: {limit}'**
  String concurrencyLimit(int limit);

  /// No description provided for @taskTotalCount.
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String taskTotalCount(int count);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @retryTask.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryTask;

  /// No description provided for @resumeVideoJob.
  ///
  /// In en, this message translates to:
  /// **'Resume job'**
  String get resumeVideoJob;

  /// No description provided for @queuedPosition.
  ///
  /// In en, this message translates to:
  /// **'#{position} in queue'**
  String queuedPosition(int position);

  /// No description provided for @tookDuration.
  ///
  /// In en, this message translates to:
  /// **'took {duration}'**
  String tookDuration(String duration);

  /// No description provided for @retryCount.
  ///
  /// In en, this message translates to:
  /// **'Retry Count: {count}'**
  String retryCount(int count);

  /// No description provided for @viewTaskLog.
  ///
  /// In en, this message translates to:
  /// **'View Log'**
  String get viewTaskLog;

  /// No description provided for @taskLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Task Log'**
  String get taskLogTitle;

  /// No description provided for @taskLogLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get taskLogLive;

  /// No description provided for @noTaskLog.
  ///
  /// In en, this message translates to:
  /// **'No log recorded for this task.'**
  String get noTaskLog;

  /// No description provided for @noTaskLogHint.
  ///
  /// In en, this message translates to:
  /// **'Tasks that ran before this update did not keep their logs.'**
  String get noTaskLogHint;

  /// No description provided for @taskLogCopied.
  ///
  /// In en, this message translates to:
  /// **'Log copied to clipboard'**
  String get taskLogCopied;

  /// No description provided for @copyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Copy prompt'**
  String get copyPrompt;

  /// No description provided for @taskLogLineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} lines'**
  String taskLogLineCount(int count);

  /// No description provided for @goToWorkbench.
  ///
  /// In en, this message translates to:
  /// **'Go to the workbench'**
  String get goToWorkbench;

  /// No description provided for @copyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get copyAll;

  /// No description provided for @copiedAll.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedAll;

  /// No description provided for @noLogsYet.
  ///
  /// In en, this message translates to:
  /// **'This task has logged nothing yet'**
  String get noLogsYet;

  /// No description provided for @sourceFiles.
  ///
  /// In en, this message translates to:
  /// **'Source files'**
  String get sourceFiles;

  /// No description provided for @requestParameters.
  ///
  /// In en, this message translates to:
  /// **'Request parameters'**
  String get requestParameters;

  /// No description provided for @outputPaths.
  ///
  /// In en, this message translates to:
  /// **'Output files'**
  String get outputPaths;

  /// No description provided for @copyError.
  ///
  /// In en, this message translates to:
  /// **'Copy the error'**
  String get copyError;

  /// No description provided for @taskTotalShort.
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String taskTotalShort(int count);

  /// No description provided for @statusShortRunning.
  ///
  /// In en, this message translates to:
  /// **'run'**
  String get statusShortRunning;

  /// No description provided for @statusShortPending.
  ///
  /// In en, this message translates to:
  /// **'wait'**
  String get statusShortPending;

  /// No description provided for @statusShortDone.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get statusShortDone;

  /// No description provided for @statusShortFailed.
  ///
  /// In en, this message translates to:
  /// **'fail'**
  String get statusShortFailed;

  /// No description provided for @sortNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewestFirst;

  /// No description provided for @sortOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortOldestFirst;

  /// No description provided for @sortSection.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortSection;

  /// No description provided for @pinActiveTasks.
  ///
  /// In en, this message translates to:
  /// **'Pin running & pending'**
  String get pinActiveTasks;

  /// No description provided for @restByCreatedTime.
  ///
  /// In en, this message translates to:
  /// **'Rest by creation time'**
  String get restByCreatedTime;

  /// No description provided for @createdAt.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get createdAt;

  /// No description provided for @cancelledByUser.
  ///
  /// In en, this message translates to:
  /// **'Cancelled · manual'**
  String get cancelledByUser;

  /// No description provided for @noRunningTasks.
  ///
  /// In en, this message translates to:
  /// **'No running tasks'**
  String get noRunningTasks;

  /// No description provided for @noPendingTasks.
  ///
  /// In en, this message translates to:
  /// **'No pending tasks'**
  String get noPendingTasks;

  /// No description provided for @noCompletedTasks.
  ///
  /// In en, this message translates to:
  /// **'No completed tasks'**
  String get noCompletedTasks;

  /// No description provided for @noFailedTasks.
  ///
  /// In en, this message translates to:
  /// **'No failed tasks'**
  String get noFailedTasks;

  /// No description provided for @filteredEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches this filter. The other {count} tasks are unaffected.'**
  String filteredEmptyHint(int count);

  /// No description provided for @viewAllTasks.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllTasks;

  /// No description provided for @durationLabel.
  ///
  /// In en, this message translates to:
  /// **'Elapsed'**
  String get durationLabel;

  /// No description provided for @clearAllTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all tasks?'**
  String get clearAllTasksTitle;

  /// No description provided for @clearAllRunningNote.
  ///
  /// In en, this message translates to:
  /// **'Includes {count} running tasks'**
  String clearAllRunningNote(int count);

  /// No description provided for @clearAllKeepsFiles.
  ///
  /// In en, this message translates to:
  /// **'Running tasks are left alone. Generated files stay in the output folder; only the queue\'s records are cleared.'**
  String get clearAllKeepsFiles;

  /// No description provided for @taskNoOutputsFailed.
  ///
  /// In en, this message translates to:
  /// **'No outputs. The task failed before writing any.'**
  String get taskNoOutputsFailed;

  /// No description provided for @noTaskLogCancelledHint.
  ///
  /// In en, this message translates to:
  /// **'The task was cancelled before it started, so it left no log.'**
  String get noTaskLogCancelledHint;

  /// No description provided for @imageGenerationPreview.
  ///
  /// In en, this message translates to:
  /// **'Generation preview · not saved'**
  String get imageGenerationPreview;

  /// No description provided for @batchSubmit.
  ///
  /// In en, this message translates to:
  /// **'Asynchronous submission'**
  String get batchSubmit;

  /// No description provided for @batchSubmitHint.
  ///
  /// In en, this message translates to:
  /// **'OpenAI Batch rates · up to 24h · no live previews. Reopen the app to retrieve results.'**
  String get batchSubmitHint;

  /// No description provided for @batchWaiting.
  ///
  /// In en, this message translates to:
  /// **'Cloud processing'**
  String get batchWaiting;

  /// No description provided for @batchRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh batch'**
  String get batchRefresh;

  /// No description provided for @batchRefreshAll.
  ///
  /// In en, this message translates to:
  /// **'Refresh all batches'**
  String get batchRefreshAll;

  /// No description provided for @batchModeAll.
  ///
  /// In en, this message translates to:
  /// **'All methods'**
  String get batchModeAll;

  /// No description provided for @batchModeImmediate.
  ///
  /// In en, this message translates to:
  /// **'Immediate'**
  String get batchModeImmediate;

  /// No description provided for @batchModeAsync.
  ///
  /// In en, this message translates to:
  /// **'Asynchronous'**
  String get batchModeAsync;

  /// No description provided for @batchCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling remotely'**
  String get batchCancelling;

  /// No description provided for @batchAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention · refresh to retry'**
  String get batchAttention;

  /// No description provided for @batchRetrieving.
  ///
  /// In en, this message translates to:
  /// **'Retrieving result'**
  String get batchRetrieving;

  /// No description provided for @batchLastRefresh.
  ///
  /// In en, this message translates to:
  /// **'Last refresh'**
  String get batchLastRefresh;

  /// No description provided for @batchProtected.
  ///
  /// In en, this message translates to:
  /// **'Unfinished asynchronous tasks are kept.'**
  String get batchProtected;

  /// No description provided for @batchRetry.
  ///
  /// In en, this message translates to:
  /// **'Generate again (new request)'**
  String get batchRetry;

  /// No description provided for @batchStatusAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get batchStatusAttention;

  /// No description provided for @setupWizardTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome Setup'**
  String get setupWizardTitle;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Joycai Image AI Toolkits! Let\'s get you set up.'**
  String get welcomeMessage;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @stepStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get stepStorage;

  /// No description provided for @setupCompleteMessage.
  ///
  /// In en, this message translates to:
  /// **'You are all set! Enjoy creating.'**
  String get setupCompleteMessage;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @storageLocationDesc.
  ///
  /// In en, this message translates to:
  /// **'Select where generated images will be saved.'**
  String get storageLocationDesc;

  /// No description provided for @addChannelOptional.
  ///
  /// In en, this message translates to:
  /// **'Add your first AI provider channel (Optional).'**
  String get addChannelOptional;

  /// No description provided for @configureModelOptional.
  ///
  /// In en, this message translates to:
  /// **'Configure a model for your new channel (Optional).'**
  String get configureModelOptional;

  /// No description provided for @filenamePrefix.
  ///
  /// In en, this message translates to:
  /// **'Filename Prefix'**
  String get filenamePrefix;

  /// No description provided for @installationImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import an existing installation'**
  String get installationImportTitle;

  /// No description provided for @installationImportDescription.
  ///
  /// In en, this message translates to:
  /// **'Import channels, keys, prompts, history, conversations and private media. Choose the old data folder containing joycai_workbench.db, usually Library/Application Support/cn.joycai.joycaiImageAiToolkits. External folders need new authorization.'**
  String get installationImportDescription;

  /// No description provided for @installationImportSelect.
  ///
  /// In en, this message translates to:
  /// **'Choose old data folder'**
  String get installationImportSelect;

  /// No description provided for @installationImportAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'I have quit the old app and will keep it closed. Switch to the imported data; retain current data separately without merging. Continuing resumes imported queued tasks.'**
  String get installationImportAcknowledge;

  /// No description provided for @installationImportStart.
  ///
  /// In en, this message translates to:
  /// **'Copy and switch'**
  String get installationImportStart;

  /// No description provided for @installationImportSkip.
  ///
  /// In en, this message translates to:
  /// **'Keep current data'**
  String get installationImportSkip;

  /// No description provided for @installationImportContinue.
  ///
  /// In en, this message translates to:
  /// **'Open imported installation'**
  String get installationImportContinue;

  /// No description provided for @installationImportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Import complete. Source and previous sandbox data are retained. External folders need authorization again. MCP is disabled until reconfigured.'**
  String get installationImportSuccess;

  /// No description provided for @installationImportWorking.
  ///
  /// In en, this message translates to:
  /// **'Copying and checking data. Keep this window open.'**
  String get installationImportWorking;

  /// No description provided for @installationImportInvalidSource.
  ///
  /// In en, this message translates to:
  /// **'Choose an old data folder outside this sandbox. Symbolic links and overlapping directories are not supported.'**
  String get installationImportInvalidSource;

  /// No description provided for @installationImportNewerSchema.
  ///
  /// In en, this message translates to:
  /// **'This database comes from a newer app. Update before importing.'**
  String get installationImportNewerSchema;

  /// No description provided for @installationImportSourceChanged.
  ///
  /// In en, this message translates to:
  /// **'The source changed during copying. Quit the old app and retry.'**
  String get installationImportSourceChanged;

  /// No description provided for @installationImportInvalidDatabase.
  ///
  /// In en, this message translates to:
  /// **'The database is damaged or is not a supported Joycai database.'**
  String get installationImportInvalidDatabase;

  /// No description provided for @installationImportIoError.
  ///
  /// In en, this message translates to:
  /// **'Could not finish. Check folder access and disk space, then retry. Source and previous data are retained.'**
  String get installationImportIoError;

  /// No description provided for @installationImportSchedule.
  ///
  /// In en, this message translates to:
  /// **'Import old installation'**
  String get installationImportSchedule;

  /// No description provided for @installationImportScheduleDescription.
  ///
  /// In en, this message translates to:
  /// **'Open the full installation import screen on next launch. Quit the old app first. Current data remains unchanged until you confirm the import.'**
  String get installationImportScheduleDescription;

  /// No description provided for @installationImportScheduled.
  ///
  /// In en, this message translates to:
  /// **'Import screen scheduled. Wait for current tasks to finish, then quit and reopen this app.'**
  String get installationImportScheduled;

  /// No description provided for @credentialRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Credentials are unavailable'**
  String get credentialRecoveryTitle;

  /// No description provided for @credentialRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Joycai could not access or verify protected credentials. Unlock your Mac and try again. If this continues, restore Keychain access for the original macOS user account and signed app. Retry does not clear credentials. Do not delete Keychain items. If Keychain access or the original wrapping key cannot be restored, you can clear the saved credentials and enter them again in Settings. A database snapshot is kept first in the data folder\'s credential-recovery directory.'**
  String get credentialRecoveryBody;

  /// No description provided for @credentialRecoveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get credentialRecoveryRetry;

  /// No description provided for @installationImportWindowsDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose the old data folder containing joycai_workbench.db. For a direct Windows installation, use the data folder shown in its Settings, or the executable folder if portable mode is enabled. Data is copied into this package; the source is retained.'**
  String get installationImportWindowsDescription;

  /// No description provided for @credentialRecoveryWindowsBody.
  ///
  /// In en, this message translates to:
  /// **'Joycai cannot verify saved credentials for this Windows user. Try again using the original Windows account and profile. A copied encrypted database is not a way to transfer credentials. Retry does not clear credentials. If access cannot be restored, you can clear the saved credentials and enter them again in Settings. A database snapshot is kept first in the data folder\'s credential-recovery directory.'**
  String get credentialRecoveryWindowsBody;

  /// No description provided for @credentialRecoveryResetConsent.
  ///
  /// In en, this message translates to:
  /// **'Clear all saved channel keys, proxy password and MCP token. Keep channels, prompts, history and media. I will re-enter credentials in Settings; MCP will remain disabled.'**
  String get credentialRecoveryResetConsent;

  /// No description provided for @credentialRecoveryReset.
  ///
  /// In en, this message translates to:
  /// **'Clear credentials and continue'**
  String get credentialRecoveryReset;

  /// No description provided for @credentialRecoveryDirectMacBody.
  ///
  /// In en, this message translates to:
  /// **'This download build cannot unlock credentials encrypted by the signed Mac version. Your data and keys have not been changed. Reopen the version signed with the original developer identity to continue using this data. To migrate, export a settings backup from that version and re-enter API keys in a separate installation. Full Disk Access does not grant Keychain access. Do not delete Keychain items or reset this database.'**
  String get credentialRecoveryDirectMacBody;

  /// No description provided for @workbench.
  ///
  /// In en, this message translates to:
  /// **'Workbench'**
  String get workbench;

  /// No description provided for @wbModeImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get wbModeImage;

  /// No description provided for @wbModeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get wbModeVideo;

  /// No description provided for @wbTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get wbTools;

  /// No description provided for @tempWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Temp Workspace'**
  String get tempWorkspace;

  /// No description provided for @processResults.
  ///
  /// In en, this message translates to:
  /// **'Process Results'**
  String get processResults;

  /// No description provided for @sectionSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sectionSources;

  /// No description provided for @sectionResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get sectionResults;

  /// No description provided for @sectionWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get sectionWorkspace;

  /// No description provided for @allSources.
  ///
  /// In en, this message translates to:
  /// **'All Sources'**
  String get allSources;

  /// No description provided for @allResults.
  ///
  /// In en, this message translates to:
  /// **'All Results'**
  String get allResults;

  /// No description provided for @directories.
  ///
  /// In en, this message translates to:
  /// **'DIRECTORIES'**
  String get directories;

  /// No description provided for @addFolder.
  ///
  /// In en, this message translates to:
  /// **'Add Folder'**
  String get addFolder;

  /// No description provided for @noFolders.
  ///
  /// In en, this message translates to:
  /// **'No folders added'**
  String get noFolders;

  /// No description provided for @clickAddFolder.
  ///
  /// In en, this message translates to:
  /// **'Click \"Add Folder\" to start scanning for images.'**
  String get clickAddFolder;

  /// No description provided for @noImagesFound.
  ///
  /// In en, this message translates to:
  /// **'No images found'**
  String get noImagesFound;

  /// No description provided for @noResultsYet.
  ///
  /// In en, this message translates to:
  /// **'No results yet'**
  String get noResultsYet;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// No description provided for @importFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Import from Gallery'**
  String get importFromGallery;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @clearTempWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Clear Workspace'**
  String get clearTempWorkspace;

  /// No description provided for @clearTempWorkspaceConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Workspace?'**
  String get clearTempWorkspaceConfirmTitle;

  /// No description provided for @clearTempWorkspaceConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove all {count} items from the temporary workspace? The files themselves are not deleted.'**
  String clearTempWorkspaceConfirmMessage(int count);

  /// No description provided for @removeFromWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Remove from Workspace'**
  String get removeFromWorkspace;

  /// No description provided for @noImagesSelected.
  ///
  /// In en, this message translates to:
  /// **'No images selected'**
  String get noImagesSelected;

  /// No description provided for @imageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image'**
  String get imageLoadFailed;

  /// No description provided for @selectSourceDirectory.
  ///
  /// In en, this message translates to:
  /// **'Select Source Directory'**
  String get selectSourceDirectory;

  /// No description provided for @removeFolderConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Folder?'**
  String get removeFolderConfirmTitle;

  /// No description provided for @removeFolderConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove \"{folderName}\" from the list?'**
  String removeFolderConfirmMessage(String folderName);

  /// No description provided for @thumbnailSize.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail Size'**
  String get thumbnailSize;

  /// No description provided for @thumbnailDisplay.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail Display'**
  String get thumbnailDisplay;

  /// No description provided for @thumbnailFitContain.
  ///
  /// In en, this message translates to:
  /// **'Fit (whole image)'**
  String get thumbnailFitContain;

  /// No description provided for @thumbnailFitCover.
  ///
  /// In en, this message translates to:
  /// **'Fill (cropped)'**
  String get thumbnailFitCover;

  /// No description provided for @moveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get moveToTrash;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete: {error}'**
  String deleteFailed(String error);

  /// No description provided for @modelSelection.
  ///
  /// In en, this message translates to:
  /// **'Model Selection'**
  String get modelSelection;

  /// No description provided for @selectAModel.
  ///
  /// In en, this message translates to:
  /// **'Select a model'**
  String get selectAModel;

  /// No description provided for @aspectRatio.
  ///
  /// In en, this message translates to:
  /// **'Aspect Ratio'**
  String get aspectRatio;

  /// No description provided for @resolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolution;

  /// No description provided for @imageSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get imageSizeLabel;

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// No description provided for @promptExtend.
  ///
  /// In en, this message translates to:
  /// **'Prompt rewrite'**
  String get promptExtend;

  /// No description provided for @promptExtendOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get promptExtendOn;

  /// No description provided for @promptExtendOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get promptExtendOff;

  /// No description provided for @optionAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get optionAuto;

  /// No description provided for @paramImageTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get paramImageTask;

  /// No description provided for @paramMaxImages.
  ///
  /// In en, this message translates to:
  /// **'Max images'**
  String get paramMaxImages;

  /// No description provided for @paramOutputFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get paramOutputFormat;

  /// No description provided for @paramOptimizeMode.
  ///
  /// In en, this message translates to:
  /// **'Prompt optimization'**
  String get paramOptimizeMode;

  /// No description provided for @paramWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get paramWebSearch;

  /// No description provided for @paramWatermark.
  ///
  /// In en, this message translates to:
  /// **'Watermark'**
  String get paramWatermark;

  /// No description provided for @taskGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get taskGenerate;

  /// No description provided for @taskLayers.
  ///
  /// In en, this message translates to:
  /// **'Split layers'**
  String get taskLayers;

  /// No description provided for @taskTransparent.
  ///
  /// In en, this message translates to:
  /// **'Transparent edit'**
  String get taskTransparent;

  /// No description provided for @taskUpscale.
  ///
  /// In en, this message translates to:
  /// **'Upscale'**
  String get taskUpscale;

  /// No description provided for @maxImagesUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {count}'**
  String maxImagesUpTo(int count);

  /// No description provided for @optimizeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get optimizeStandard;

  /// No description provided for @optimizeFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get optimizeFast;

  /// No description provided for @qualityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get qualityLow;

  /// No description provided for @qualityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get qualityMedium;

  /// No description provided for @qualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get qualityHigh;

  /// No description provided for @qualityXhigh.
  ///
  /// In en, this message translates to:
  /// **'Extra high'**
  String get qualityXhigh;

  /// No description provided for @qualityMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get qualityMax;

  /// No description provided for @mjVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get mjVersion;

  /// No description provided for @mjMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get mjMode;

  /// No description provided for @mjStylize.
  ///
  /// In en, this message translates to:
  /// **'Stylize'**
  String get mjStylize;

  /// No description provided for @mjChaos.
  ///
  /// In en, this message translates to:
  /// **'Chaos'**
  String get mjChaos;

  /// No description provided for @referenceImagesNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This model does not support reference images. Selected images will be ignored.'**
  String get referenceImagesNotSupported;

  /// No description provided for @referenceImagesLimited.
  ///
  /// In en, this message translates to:
  /// **'This model accepts at most {count} reference image(s); the rest will be ignored.'**
  String referenceImagesLimited(int count);

  /// No description provided for @prompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get prompt;

  /// No description provided for @promptHint.
  ///
  /// In en, this message translates to:
  /// **'Enter prompt here...'**
  String get promptHint;

  /// No description provided for @promptHistory.
  ///
  /// In en, this message translates to:
  /// **'Prompt History'**
  String get promptHistory;

  /// No description provided for @noPromptHistory.
  ///
  /// In en, this message translates to:
  /// **'No recent prompts'**
  String get noPromptHistory;

  /// No description provided for @noPromptHistoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Prompts you submit will appear here.'**
  String get noPromptHistoryDesc;

  /// No description provided for @usePrompt.
  ///
  /// In en, this message translates to:
  /// **'Use This Prompt'**
  String get usePrompt;

  /// No description provided for @applyPromptWarning.
  ///
  /// In en, this message translates to:
  /// **'This will replace the prompt currently in the editor.'**
  String get applyPromptWarning;

  /// No description provided for @clearPromptHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clearPromptHistory;

  /// No description provided for @clearPromptHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove all recent prompts? This cannot be undone.'**
  String get clearPromptHistoryConfirm;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String timeHoursAgo(int count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} d ago'**
  String timeDaysAgo(int count);

  /// No description provided for @prefixHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. result'**
  String get prefixHint;

  /// No description provided for @processPrompt.
  ///
  /// In en, this message translates to:
  /// **'Process Prompt'**
  String get processPrompt;

  /// No description provided for @processImages.
  ///
  /// In en, this message translates to:
  /// **'Process {count} Images'**
  String processImages(int count);

  /// No description provided for @useStreaming.
  ///
  /// In en, this message translates to:
  /// **'Use Streaming'**
  String get useStreaming;

  /// No description provided for @useStreamingDesc.
  ///
  /// In en, this message translates to:
  /// **'Real-time AI response (if supported)'**
  String get useStreamingDesc;

  /// No description provided for @compressReferenceImages.
  ///
  /// In en, this message translates to:
  /// **'Compress Reference Images'**
  String get compressReferenceImages;

  /// No description provided for @compressReferenceImagesDesc.
  ///
  /// In en, this message translates to:
  /// **'Re-encode images over 3MB to JPEG'**
  String get compressReferenceImagesDesc;

  /// No description provided for @taskSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Task submitted to queue'**
  String get taskSubmitted;

  /// No description provided for @comparator.
  ///
  /// In en, this message translates to:
  /// **'Comparator'**
  String get comparator;

  /// No description provided for @compareLayoutSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Side by Side'**
  String get compareLayoutSideBySide;

  /// No description provided for @compareLayoutStacked.
  ///
  /// In en, this message translates to:
  /// **'Stacked'**
  String get compareLayoutStacked;

  /// No description provided for @compareLayoutSlider.
  ///
  /// In en, this message translates to:
  /// **'Slider'**
  String get compareLayoutSlider;

  /// No description provided for @compareSyncTransform.
  ///
  /// In en, this message translates to:
  /// **'Sync Zoom & Pan'**
  String get compareSyncTransform;

  /// No description provided for @comparatorEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Send images from the file browser or a task result, or pick two from the library'**
  String get comparatorEmptyHint;

  /// No description provided for @comparatorPickRaw.
  ///
  /// In en, this message translates to:
  /// **'Choose Before'**
  String get comparatorPickRaw;

  /// No description provided for @comparatorPickAfter.
  ///
  /// In en, this message translates to:
  /// **'Choose Result'**
  String get comparatorPickAfter;

  /// No description provided for @comparatorZoomSynced.
  ///
  /// In en, this message translates to:
  /// **'Zoom {percent}% · Synced'**
  String comparatorZoomSynced(int percent);

  /// No description provided for @comparatorZoomIndependent.
  ///
  /// In en, this message translates to:
  /// **'Zoom {percent}% · Independent'**
  String comparatorZoomIndependent(int percent);

  /// No description provided for @comparatorSizeReduction.
  ///
  /// In en, this message translates to:
  /// **'Size reduced {percent}'**
  String comparatorSizeReduction(String percent);

  /// No description provided for @comparatorSizeIncrease.
  ///
  /// In en, this message translates to:
  /// **'Size increased {percent}'**
  String comparatorSizeIncrease(String percent);

  /// No description provided for @fileSize.
  ///
  /// In en, this message translates to:
  /// **'File Size'**
  String get fileSize;

  /// No description provided for @sendToComparator.
  ///
  /// In en, this message translates to:
  /// **'Send to Comparator'**
  String get sendToComparator;

  /// No description provided for @sendToComparatorRaw.
  ///
  /// In en, this message translates to:
  /// **'Set as Before (RAW)'**
  String get sendToComparatorRaw;

  /// No description provided for @sendToComparatorAfter.
  ///
  /// In en, this message translates to:
  /// **'Set as After (Result)'**
  String get sendToComparatorAfter;

  /// No description provided for @sendToFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'Set as First Frame (Video)'**
  String get sendToFirstFrame;

  /// No description provided for @sendToLastFrame.
  ///
  /// In en, this message translates to:
  /// **'Set as Last Frame (Video)'**
  String get sendToLastFrame;

  /// No description provided for @sendToVideoReferences.
  ///
  /// In en, this message translates to:
  /// **'Add to Video References'**
  String get sendToVideoReferences;

  /// No description provided for @sendToSelection.
  ///
  /// In en, this message translates to:
  /// **'Add to Selection'**
  String get sendToSelection;

  /// No description provided for @sendToOptimizer.
  ///
  /// In en, this message translates to:
  /// **'Send to Prompt Assistant'**
  String get sendToOptimizer;

  /// No description provided for @menuQuickMask.
  ///
  /// In en, this message translates to:
  /// **'Mask'**
  String get menuQuickMask;

  /// No description provided for @menuQuickCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get menuQuickCrop;

  /// No description provided for @menuQuickAssistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get menuQuickAssistant;

  /// No description provided for @menuSetAs.
  ///
  /// In en, this message translates to:
  /// **'Set as'**
  String get menuSetAs;

  /// No description provided for @menuSetAsRaw.
  ///
  /// In en, this message translates to:
  /// **'Before (RAW)'**
  String get menuSetAsRaw;

  /// No description provided for @menuSetAsAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get menuSetAsAfter;

  /// No description provided for @menuSetAsFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'First frame'**
  String get menuSetAsFirstFrame;

  /// No description provided for @menuSetAsLastFrame.
  ///
  /// In en, this message translates to:
  /// **'Last frame'**
  String get menuSetAsLastFrame;

  /// No description provided for @menuFileGroup.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get menuFileGroup;

  /// No description provided for @menuExportGroup.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get menuExportGroup;

  /// No description provided for @selectFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Select from Library'**
  String get selectFromLibrary;

  /// No description provided for @metadataSelectedNone.
  ///
  /// In en, this message translates to:
  /// **'No image metadata selected'**
  String get metadataSelectedNone;

  /// No description provided for @labelRaw.
  ///
  /// In en, this message translates to:
  /// **'RAW'**
  String get labelRaw;

  /// No description provided for @labelAfter.
  ///
  /// In en, this message translates to:
  /// **'AFTER'**
  String get labelAfter;

  /// No description provided for @cropAndResize.
  ///
  /// In en, this message translates to:
  /// **'Crop & Resize'**
  String get cropAndResize;

  /// No description provided for @overwriteSource.
  ///
  /// In en, this message translates to:
  /// **'Overwrite Original'**
  String get overwriteSource;

  /// No description provided for @overwriteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite Original File?'**
  String get overwriteConfirmTitle;

  /// No description provided for @overwriteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This action will permanently replace the original file. Are you sure?'**
  String get overwriteConfirmMessage;

  /// No description provided for @overwriteConfirmSaveCopyInstead.
  ///
  /// In en, this message translates to:
  /// **'Save Copy Instead'**
  String get overwriteConfirmSaveCopyInstead;

  /// No description provided for @overwriteConfirmSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get overwriteConfirmSubtitle;

  /// No description provided for @overwriteConfirmKeepOriginalHint.
  ///
  /// In en, this message translates to:
  /// **'To keep the original, use Save Copy instead.'**
  String get overwriteConfirmKeepOriginalHint;

  /// No description provided for @overwriteUnsupportedFormat.
  ///
  /// In en, this message translates to:
  /// **'Cannot overwrite a {format} file — this format can be opened but not written. Use Save Copy instead.'**
  String overwriteUnsupportedFormat(String format);

  /// No description provided for @saveToTempSuccess.
  ///
  /// In en, this message translates to:
  /// **'Image saved to temporary workspace'**
  String get saveToTempSuccess;

  /// No description provided for @overwriteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Original file updated'**
  String get overwriteSuccess;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @cropResizeFreeRatio.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get cropResizeFreeRatio;

  /// No description provided for @resize.
  ///
  /// In en, this message translates to:
  /// **'Resize'**
  String get resize;

  /// No description provided for @maintainAspectRatio.
  ///
  /// In en, this message translates to:
  /// **'Maintain Aspect Ratio'**
  String get maintainAspectRatio;

  /// No description provided for @width.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get width;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @sampling.
  ///
  /// In en, this message translates to:
  /// **'Sampling'**
  String get sampling;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @cropResizeOriginalInfo.
  ///
  /// In en, this message translates to:
  /// **'Original {width}×{height} · {size}'**
  String cropResizeOriginalInfo(int width, int height, String size);

  /// No description provided for @cropResizeCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} (Original Preview)'**
  String cropResizeCanvasLabel(String name);

  /// No description provided for @cropResizeCropOnly.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropResizeCropOnly;

  /// No description provided for @cropResizeCropAndScale.
  ///
  /// In en, this message translates to:
  /// **'Crop + Scale {percent}%'**
  String cropResizeCropAndScale(int percent);

  /// No description provided for @cropResizeOutputPreview.
  ///
  /// In en, this message translates to:
  /// **'Output Preview'**
  String get cropResizeOutputPreview;

  /// No description provided for @cropResizeOutputSummary.
  ///
  /// In en, this message translates to:
  /// **'{originalSize} → {outputSize} · {operation} · {sampling}'**
  String cropResizeOutputSummary(
    String originalSize,
    String outputSize,
    String operation,
    String sampling,
  );

  /// No description provided for @cropResizeWillSaveTo.
  ///
  /// In en, this message translates to:
  /// **'Copy will save to {path}'**
  String cropResizeWillSaveTo(String path);

  /// No description provided for @cropResizeTempWorkspaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Temporary Workspace'**
  String get cropResizeTempWorkspaceLabel;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save Copy'**
  String get saveCopy;

  /// No description provided for @cropResizeSaveDestinationHint.
  ///
  /// In en, this message translates to:
  /// **'to Workspace'**
  String get cropResizeSaveDestinationHint;

  /// No description provided for @cropResizeResample.
  ///
  /// In en, this message translates to:
  /// **'Resample'**
  String get cropResizeResample;

  /// No description provided for @fitToWindow.
  ///
  /// In en, this message translates to:
  /// **'Fit to Window'**
  String get fitToWindow;

  /// No description provided for @drawMask.
  ///
  /// In en, this message translates to:
  /// **'Draw Mask'**
  String get drawMask;

  /// No description provided for @maskEditor.
  ///
  /// In en, this message translates to:
  /// **'Mask Editor'**
  String get maskEditor;

  /// No description provided for @brushSize.
  ///
  /// In en, this message translates to:
  /// **'Brush Size'**
  String get brushSize;

  /// No description provided for @maskColor.
  ///
  /// In en, this message translates to:
  /// **'Mask Color'**
  String get maskColor;

  /// No description provided for @maskOpacity.
  ///
  /// In en, this message translates to:
  /// **'Mask Opacity'**
  String get maskOpacity;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @saveToTemp.
  ///
  /// In en, this message translates to:
  /// **'Save to Workspace'**
  String get saveToTemp;

  /// No description provided for @binaryMode.
  ///
  /// In en, this message translates to:
  /// **'Binary Mode'**
  String get binaryMode;

  /// No description provided for @maskSourceCaption.
  ///
  /// In en, this message translates to:
  /// **'Mask {width}×{height}'**
  String maskSourceCaption(int width, int height);

  /// No description provided for @maskBrushBadge.
  ///
  /// In en, this message translates to:
  /// **'{color} brush · {size} px'**
  String maskBrushBadge(String color, int size);

  /// No description provided for @maskOutputLabel.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get maskOutputLabel;

  /// No description provided for @maskOutputSummary.
  ///
  /// In en, this message translates to:
  /// **'Mask {width}×{height} · PNG (black & white)'**
  String maskOutputSummary(int width, int height);

  /// No description provided for @maskCompositeOutputSummary.
  ///
  /// In en, this message translates to:
  /// **'Composite {width}×{height} · PNG'**
  String maskCompositeOutputSummary(int width, int height);

  /// No description provided for @maskWillSaveTo.
  ///
  /// In en, this message translates to:
  /// **'Mask will save to {path}'**
  String maskWillSaveTo(String path);

  /// No description provided for @maskSaveComposite.
  ///
  /// In en, this message translates to:
  /// **'Save Composite'**
  String get maskSaveComposite;

  /// No description provided for @maskSaveMask.
  ///
  /// In en, this message translates to:
  /// **'Save Mask'**
  String get maskSaveMask;

  /// No description provided for @maskSaved.
  ///
  /// In en, this message translates to:
  /// **'Mask saved to workspace'**
  String get maskSaved;

  /// No description provided for @maskSaveError.
  ///
  /// In en, this message translates to:
  /// **'Error saving mask: {error}'**
  String maskSaveError(String error);

  /// No description provided for @promptOptimizer.
  ///
  /// In en, this message translates to:
  /// **'Prompt Assistant'**
  String get promptOptimizer;

  /// No description provided for @refinerModel.
  ///
  /// In en, this message translates to:
  /// **'Refiner Model'**
  String get refinerModel;

  /// No description provided for @systemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System Prompt'**
  String get systemPrompt;

  /// No description provided for @roughPrompt.
  ///
  /// In en, this message translates to:
  /// **'Rough Prompt / Ideas'**
  String get roughPrompt;

  /// No description provided for @applyToWorkbench.
  ///
  /// In en, this message translates to:
  /// **'Apply to Workbench'**
  String get applyToWorkbench;

  /// No description provided for @promptApplied.
  ///
  /// In en, this message translates to:
  /// **'Prompt applied to workbench'**
  String get promptApplied;

  /// No description provided for @refineFailed.
  ///
  /// In en, this message translates to:
  /// **'Refine failed: {error}'**
  String refineFailed(String error);

  /// No description provided for @optChatHint.
  ///
  /// In en, this message translates to:
  /// **'Describe your idea or paste a rough prompt...'**
  String get optChatHint;

  /// No description provided for @optSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get optSend;

  /// No description provided for @optNewSession.
  ///
  /// In en, this message translates to:
  /// **'New Conversation'**
  String get optNewSession;

  /// No description provided for @optGeneratedImage.
  ///
  /// In en, this message translates to:
  /// **'Assistant-generated image'**
  String get optGeneratedImage;

  /// No description provided for @optGeneratedImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The generated image could not be opened.'**
  String get optGeneratedImageUnavailable;

  /// No description provided for @optGeneratedImageUnsaved.
  ///
  /// In en, this message translates to:
  /// **'This image could not be saved to the conversation.'**
  String get optGeneratedImageUnsaved;

  /// No description provided for @optToolListImages.
  ///
  /// In en, this message translates to:
  /// **'Checked the reference image list'**
  String get optToolListImages;

  /// No description provided for @optToolViewImage.
  ///
  /// In en, this message translates to:
  /// **'Viewed reference image: {name}'**
  String optToolViewImage(String name);

  /// No description provided for @optPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Optimized Prompt'**
  String get optPromptTitle;

  /// No description provided for @optCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get optCopy;

  /// No description provided for @optPromptCopied.
  ///
  /// In en, this message translates to:
  /// **'Prompt copied to clipboard'**
  String get optPromptCopied;

  /// No description provided for @optViewed.
  ///
  /// In en, this message translates to:
  /// **'Viewed by AI'**
  String get optViewed;

  /// No description provided for @optRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get optRemoveImage;

  /// No description provided for @optEmptyImagesHint.
  ///
  /// In en, this message translates to:
  /// **'Right-click an image in the gallery and choose \"Send to Prompt Assistant\" to add it here.'**
  String get optEmptyImagesHint;

  /// No description provided for @referenceImages.
  ///
  /// In en, this message translates to:
  /// **'Reference Images'**
  String get referenceImages;

  /// No description provided for @firstFrame.
  ///
  /// In en, this message translates to:
  /// **'First Frame'**
  String get firstFrame;

  /// No description provided for @lastFrame.
  ///
  /// In en, this message translates to:
  /// **'Last Frame'**
  String get lastFrame;

  /// No description provided for @generateVideo.
  ///
  /// In en, this message translates to:
  /// **'Generate Video'**
  String get generateVideo;

  /// No description provided for @frames.
  ///
  /// In en, this message translates to:
  /// **'Frames'**
  String get frames;

  /// No description provided for @videoResolution.
  ///
  /// In en, this message translates to:
  /// **'Video Resolution'**
  String get videoResolution;

  /// No description provided for @videoAspectRatio.
  ///
  /// In en, this message translates to:
  /// **'Video Aspect Ratio'**
  String get videoAspectRatio;

  /// No description provided for @videoSeconds.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get videoSeconds;

  /// No description provided for @videoQualityStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get videoQualityStandard;

  /// No description provided for @videoQualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get videoQualityHigh;

  /// No description provided for @openInSystemPlayer.
  ///
  /// In en, this message translates to:
  /// **'Open in System Player'**
  String get openInSystemPlayer;

  /// No description provided for @dropVideoReferenceHere.
  ///
  /// In en, this message translates to:
  /// **'Drop images here for style/content reference'**
  String get dropVideoReferenceHere;

  /// No description provided for @executionLogs.
  ///
  /// In en, this message translates to:
  /// **'EXECUTION LOGS'**
  String get executionLogs;

  /// No description provided for @saveToPhotos.
  ///
  /// In en, this message translates to:
  /// **'Save to Photos'**
  String get saveToPhotos;

  /// No description provided for @saveToGallery.
  ///
  /// In en, this message translates to:
  /// **'Save to Gallery'**
  String get saveToGallery;

  /// No description provided for @savedToPhotos.
  ///
  /// In en, this message translates to:
  /// **'Saved to Photos'**
  String get savedToPhotos;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String saveFailed(String error);

  /// No description provided for @iosSandboxActive.
  ///
  /// In en, this message translates to:
  /// **'iOS Sandbox Active'**
  String get iosSandboxActive;

  /// No description provided for @iosSandboxDesc.
  ///
  /// In en, this message translates to:
  /// **'On iOS, please use the \'Import from Gallery\' button in the top toolbar to add images to your Temporary Workspace.'**
  String get iosSandboxDesc;

  /// No description provided for @mobileSandboxActive.
  ///
  /// In en, this message translates to:
  /// **'Mobile Storage Restriction'**
  String get mobileSandboxActive;

  /// No description provided for @mobileSandboxDesc.
  ///
  /// In en, this message translates to:
  /// **'On mobile devices, direct folder access may be limited by the OS. It is recommended to use the \'Import from Gallery\' button in the top toolbar.'**
  String get mobileSandboxDesc;

  /// No description provided for @tapToPick.
  ///
  /// In en, this message translates to:
  /// **'Tap to Pick'**
  String get tapToPick;

  /// No description provided for @goToGallery.
  ///
  /// In en, this message translates to:
  /// **'Go to Gallery'**
  String get goToGallery;

  /// No description provided for @binaryModeActive.
  ///
  /// In en, this message translates to:
  /// **'Binary mode active — background hidden for clean mask export'**
  String get binaryModeActive;

  /// No description provided for @imageSizeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get imageSizeAuto;

  /// No description provided for @imageSizeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get imageSizeCustom;

  /// No description provided for @imageSizeRatio.
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get imageSizeRatio;

  /// No description provided for @imageSizeLongEdge.
  ///
  /// In en, this message translates to:
  /// **'Long edge'**
  String get imageSizeLongEdge;

  /// No description provided for @imageSizeWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get imageSizeWidth;

  /// No description provided for @imageSizeHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get imageSizeHeight;

  /// No description provided for @safetySettings.
  ///
  /// In en, this message translates to:
  /// **'Gemini safety filters'**
  String get safetySettings;

  /// No description provided for @safetySettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Only supported Gemini interfaces use these thresholds (strict → permissive); Veo/Imagen do not. Other services use their own policies, whose filtering this app cannot verify. Existing saved choices are shown below.'**
  String get safetySettingsDesc;

  /// No description provided for @safetyCategoryHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get safetyCategoryHarassment;

  /// No description provided for @safetyCategoryHateSpeech.
  ///
  /// In en, this message translates to:
  /// **'Hate speech'**
  String get safetyCategoryHateSpeech;

  /// No description provided for @safetyCategorySexuallyExplicit.
  ///
  /// In en, this message translates to:
  /// **'Sexually explicit'**
  String get safetyCategorySexuallyExplicit;

  /// No description provided for @safetyCategoryDangerousContent.
  ///
  /// In en, this message translates to:
  /// **'Dangerous content'**
  String get safetyCategoryDangerousContent;

  /// No description provided for @safetyThresholdBlockLowAndAbove.
  ///
  /// In en, this message translates to:
  /// **'Block most'**
  String get safetyThresholdBlockLowAndAbove;

  /// No description provided for @safetyThresholdBlockMediumAndAbove.
  ///
  /// In en, this message translates to:
  /// **'Block some'**
  String get safetyThresholdBlockMediumAndAbove;

  /// No description provided for @safetyThresholdBlockOnlyHigh.
  ///
  /// In en, this message translates to:
  /// **'Block few'**
  String get safetyThresholdBlockOnlyHigh;

  /// No description provided for @safetyThresholdBlockNone.
  ///
  /// In en, this message translates to:
  /// **'Block none'**
  String get safetyThresholdBlockNone;

  /// No description provided for @safetyThresholdOff.
  ///
  /// In en, this message translates to:
  /// **'Filter off'**
  String get safetyThresholdOff;

  /// No description provided for @optModeSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'Task preset'**
  String get optModeSystemPrompt;

  /// No description provided for @optModeKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Base'**
  String get optModeKnowledge;

  /// No description provided for @knowledgeBase.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Base'**
  String get knowledgeBase;

  /// No description provided for @optKbNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Knowledge base is not configured or invalid — choose its folder in Settings first.'**
  String get optKbNotConfigured;

  /// No description provided for @optToolListKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Browsed knowledge base files'**
  String get optToolListKnowledge;

  /// No description provided for @optToolReadKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Read knowledge: {name}'**
  String optToolReadKnowledge(String name);

  /// No description provided for @optHistory.
  ///
  /// In en, this message translates to:
  /// **'Conversation History'**
  String get optHistory;

  /// No description provided for @optNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No saved conversations yet'**
  String get optNoHistory;

  /// No description provided for @optDeleteSessionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this conversation permanently?'**
  String get optDeleteSessionConfirm;

  /// No description provided for @optKbEntryTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The knowledge base\'s README.md takes up a large share of this model\'s context window. It is re-sent with every request and summarizing cannot shrink it — trim it, or pick a model with a larger window.'**
  String get optKbEntryTooLarge;

  /// No description provided for @optCompactedNotice.
  ///
  /// In en, this message translates to:
  /// **'Earlier messages were compacted into a summary to save context.'**
  String get optCompactedNotice;

  /// No description provided for @optRoundLimitNotice.
  ///
  /// In en, this message translates to:
  /// **'The assistant hit its step limit for this message before giving a final answer. Send a follow-up such as “continue” to let it carry on.'**
  String get optRoundLimitNotice;

  /// No description provided for @optTruncatedTail.
  ///
  /// In en, this message translates to:
  /// **'The reply was cut at the output limit'**
  String get optTruncatedTail;

  /// No description provided for @optOpenModelSettings.
  ///
  /// In en, this message translates to:
  /// **'Adjust max output in model settings'**
  String get optOpenModelSettings;

  /// No description provided for @optTruncatedTitle.
  ///
  /// In en, this message translates to:
  /// **'The delivery was cut at the output limit'**
  String get optTruncatedTitle;

  /// No description provided for @optTruncatedBody.
  ///
  /// In en, this message translates to:
  /// **'Two replies in a row hit the model\'s output-token limit while delivering, so this turn stopped and no half-finished tool call was run. Raise the model\'s Max Output in its settings — one Prompt Assistant delivery runs 6–8k tokens, and thinking shares the cap.'**
  String get optTruncatedBody;

  /// No description provided for @optAdjustOutputCap.
  ///
  /// In en, this message translates to:
  /// **'Adjust max output'**
  String get optAdjustOutputCap;

  /// No description provided for @optKbDistillRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested: distill this session\'s lessons into the knowledge base.'**
  String get optKbDistillRequested;

  /// No description provided for @optResultFeedbackAction.
  ///
  /// In en, this message translates to:
  /// **'Feedback to assistant'**
  String get optResultFeedbackAction;

  /// No description provided for @optResultFeedbackChatLabel.
  ///
  /// In en, this message translates to:
  /// **'Result feedback'**
  String get optResultFeedbackChatLabel;

  /// No description provided for @optResultFeedbackHint.
  ///
  /// In en, this message translates to:
  /// **'What about this image misses the mark?'**
  String get optResultFeedbackHint;

  /// No description provided for @optFeedbackSatisfied.
  ///
  /// In en, this message translates to:
  /// **'Satisfied'**
  String get optFeedbackSatisfied;

  /// No description provided for @optFeedbackUnsatisfied.
  ///
  /// In en, this message translates to:
  /// **'Not satisfied'**
  String get optFeedbackUnsatisfied;

  /// No description provided for @optFeedbackReasonPromptMismatch.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t match the prompt'**
  String get optFeedbackReasonPromptMismatch;

  /// No description provided for @optFeedbackReasonComposition.
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get optFeedbackReasonComposition;

  /// No description provided for @optFeedbackReasonColorLight.
  ///
  /// In en, this message translates to:
  /// **'Color / lighting'**
  String get optFeedbackReasonColorLight;

  /// No description provided for @optFeedbackReasonDetail.
  ///
  /// In en, this message translates to:
  /// **'Broken details'**
  String get optFeedbackReasonDetail;

  /// No description provided for @optFeedbackReasonStyle.
  ///
  /// In en, this message translates to:
  /// **'Style drift'**
  String get optFeedbackReasonStyle;

  /// No description provided for @optFeedbackHintSatisfied.
  ///
  /// In en, this message translates to:
  /// **'What worked? Note it and the assistant keeps it next time (optional)'**
  String get optFeedbackHintSatisfied;

  /// No description provided for @optFeedbackHintUnsatisfied.
  ///
  /// In en, this message translates to:
  /// **'What missed the mark? The more specific the better (optional)'**
  String get optFeedbackHintUnsatisfied;

  /// No description provided for @optFeedbackRunPromptLabel.
  ///
  /// In en, this message translates to:
  /// **'Prompt for this run'**
  String get optFeedbackRunPromptLabel;

  /// No description provided for @optFeedbackFooterNote.
  ///
  /// In en, this message translates to:
  /// **'Saved to this prompt\'s run record; the assistant reads it when revising'**
  String get optFeedbackFooterNote;

  /// No description provided for @optSendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get optSendFeedback;

  /// No description provided for @optFeedbackSendShortcut.
  ///
  /// In en, this message translates to:
  /// **'{modifier}Enter to send'**
  String optFeedbackSendShortcut(String modifier);

  /// No description provided for @optFeedbackRunToday.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String optFeedbackRunToday(String time);

  /// No description provided for @optResultFeedbackSent.
  ///
  /// In en, this message translates to:
  /// **'Feedback sent to the assistant'**
  String get optResultFeedbackSent;

  /// No description provided for @optDistillAction.
  ///
  /// In en, this message translates to:
  /// **'Distill session lessons'**
  String get optDistillAction;

  /// No description provided for @optDistillDisabledTooltip.
  ///
  /// In en, this message translates to:
  /// **'No prompt versions in this session yet — let the assistant optimize once first'**
  String get optDistillDisabledTooltip;

  /// No description provided for @optDistillCounts.
  ///
  /// In en, this message translates to:
  /// **'{versions} versions · {feedbacks} feedback'**
  String optDistillCounts(int versions, int feedbacks);

  /// No description provided for @optDistillAlreadyPending.
  ///
  /// In en, this message translates to:
  /// **'A distill request is already waiting to run.'**
  String get optDistillAlreadyPending;

  /// No description provided for @optResultImages.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get optResultImages;

  /// No description provided for @optResultNoFeedback.
  ///
  /// In en, this message translates to:
  /// **'No feedback yet'**
  String get optResultNoFeedback;

  /// No description provided for @optDistillDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Lessons written to the knowledge base'**
  String get optDistillDoneTitle;

  /// No description provided for @optSaveFinalPrompt.
  ///
  /// In en, this message translates to:
  /// **'Save final prompt to library'**
  String get optSaveFinalPrompt;

  /// No description provided for @optTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Iteration timeline'**
  String get optTimelineTitle;

  /// No description provided for @optTimelineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} versions'**
  String optTimelineCount(int count);

  /// No description provided for @optFeedbackShort.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get optFeedbackShort;

  /// No description provided for @optPromptVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get optPromptVersionLabel;

  /// No description provided for @optImageMissing.
  ///
  /// In en, this message translates to:
  /// **'Some reference images of this conversation no longer exist — re-add them to continue using them.'**
  String get optImageMissing;

  /// No description provided for @optRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get optRetry;

  /// No description provided for @optModeKnowledgeEdit.
  ///
  /// In en, this message translates to:
  /// **'Maintain'**
  String get optModeKnowledgeEdit;

  /// No description provided for @optToolWriteKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Proposed knowledge update: {name}'**
  String optToolWriteKnowledge(String name);

  /// No description provided for @kbEditProposedCreate.
  ///
  /// In en, this message translates to:
  /// **'New file'**
  String get kbEditProposedCreate;

  /// No description provided for @kbEditProposedUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update file'**
  String get kbEditProposedUpdate;

  /// Under a staged knowledge-file edit: the section it replaces. heading is the heading line as the file spells it.
  ///
  /// In en, this message translates to:
  /// **'Replaces section {heading}'**
  String kbEditScopeReplace(String heading);

  /// Under a staged knowledge-file edit: the section it adds to.
  ///
  /// In en, this message translates to:
  /// **'Appends to section {heading}'**
  String kbEditScopeAppend(String heading);

  /// No description provided for @kbEditScopeAppendEnd.
  ///
  /// In en, this message translates to:
  /// **'Appends to the end of the file'**
  String get kbEditScopeAppendEnd;

  /// No description provided for @kbEditApply.
  ///
  /// In en, this message translates to:
  /// **'Write file'**
  String get kbEditApply;

  /// No description provided for @kbEditReject.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get kbEditReject;

  /// No description provided for @kbEditApplied.
  ///
  /// In en, this message translates to:
  /// **'Written to disk'**
  String get kbEditApplied;

  /// No description provided for @kbEditRejected.
  ///
  /// In en, this message translates to:
  /// **'Discarded'**
  String get kbEditRejected;

  /// No description provided for @kbEditFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Write failed'**
  String get kbEditFailedShort;

  /// No description provided for @kbEditShow.
  ///
  /// In en, this message translates to:
  /// **'Show content ({chars} chars)'**
  String kbEditShow(int chars);

  /// No description provided for @kbEditHide.
  ///
  /// In en, this message translates to:
  /// **'Hide content'**
  String get kbEditHide;

  /// No description provided for @kbEditShrinkWarning.
  ///
  /// In en, this message translates to:
  /// **'The new content is much shorter than the current file ({oldChars} → {newChars} chars). Check it is complete before writing.'**
  String kbEditShrinkWarning(int oldChars, int newChars);

  /// No description provided for @kbEditFailed.
  ///
  /// In en, this message translates to:
  /// **'Write failed: {error}'**
  String kbEditFailed(String error);

  /// No description provided for @kbScaffoldAlreadyInit.
  ///
  /// In en, this message translates to:
  /// **'Already initialized — this folder has a {name} and will not be touched.'**
  String kbScaffoldAlreadyInit(String name);

  /// No description provided for @kbScaffoldCreate.
  ///
  /// In en, this message translates to:
  /// **'Initialize knowledge base'**
  String get kbScaffoldCreate;

  /// No description provided for @kbScaffoldConfirm.
  ///
  /// In en, this message translates to:
  /// **'Initialize {path} as a knowledge base? Sample rule files will be created there.'**
  String kbScaffoldConfirm(String path);

  /// No description provided for @kbScaffoldDone.
  ///
  /// In en, this message translates to:
  /// **'Knowledge base initialized: {created} file(s) created.'**
  String kbScaffoldDone(int created);

  /// No description provided for @kbScaffoldFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the knowledge base: {error}'**
  String kbScaffoldFailed(String error);

  /// No description provided for @optAskUserTitle.
  ///
  /// In en, this message translates to:
  /// **'The assistant has a question'**
  String get optAskUserTitle;

  /// No description provided for @optAskUserMultiHint.
  ///
  /// In en, this message translates to:
  /// **'Select all that apply'**
  String get optAskUserMultiHint;

  /// No description provided for @optAskUserOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Other / add details...'**
  String get optAskUserOtherHint;

  /// No description provided for @optAskUserConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send answers'**
  String get optAskUserConfirm;

  /// No description provided for @optAskUserAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get optAskUserAnswered;

  /// No description provided for @optAskUserDismissed.
  ///
  /// In en, this message translates to:
  /// **'Continued in chat'**
  String get optAskUserDismissed;

  /// No description provided for @optAgentSteps.
  ///
  /// In en, this message translates to:
  /// **'Agent process · {count} steps'**
  String optAgentSteps(int count);

  /// No description provided for @optAgentStepsImages.
  ///
  /// In en, this message translates to:
  /// **'viewed {count} reference images'**
  String optAgentStepsImages(int count);

  /// No description provided for @optAgentStepsDocs.
  ///
  /// In en, this message translates to:
  /// **'read {count} documents'**
  String optAgentStepsDocs(int count);

  /// No description provided for @optAgentStepsExpand.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} steps'**
  String optAgentStepsExpand(int count);

  /// No description provided for @optAgentStepsCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse steps'**
  String get optAgentStepsCollapse;

  /// No description provided for @optPromptExpand.
  ///
  /// In en, this message translates to:
  /// **'Show full text'**
  String get optPromptExpand;

  /// No description provided for @optPromptCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get optPromptCollapse;

  /// No description provided for @optKbReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get optKbReady;

  /// No description provided for @optKbTreeStats.
  ///
  /// In en, this message translates to:
  /// **'{files} documents · {dirs} folders'**
  String optKbTreeStats(int files, int dirs);

  /// No description provided for @optKbContentUpdated.
  ///
  /// In en, this message translates to:
  /// **'Content updated {time}'**
  String optKbContentUpdated(String time);

  /// No description provided for @optKbRescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get optKbRescan;

  /// No description provided for @optKbCitedThisRound.
  ///
  /// In en, this message translates to:
  /// **'Cited this round'**
  String get optKbCitedThisRound;

  /// No description provided for @optKbCitedAll.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String optKbCitedAll(int count);

  /// No description provided for @optKbCitedNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing cited yet'**
  String get optKbCitedNone;

  /// No description provided for @optCtxTitle.
  ///
  /// In en, this message translates to:
  /// **'Context usage'**
  String get optCtxTitle;

  /// No description provided for @optCtxSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System prompt'**
  String get optCtxSystemPrompt;

  /// No description provided for @optCtxTools.
  ///
  /// In en, this message translates to:
  /// **'Tool definitions'**
  String get optCtxTools;

  /// No description provided for @optCtxHistory.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get optCtxHistory;

  /// No description provided for @optCtxRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get optCtxRemaining;

  /// No description provided for @optCtxWindowUnknown.
  ///
  /// In en, this message translates to:
  /// **'Window not set'**
  String get optCtxWindowUnknown;

  /// No description provided for @optCtxWindowUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get optCtxWindowUnlimited;

  /// No description provided for @optCtxWindowAssumed.
  ///
  /// In en, this message translates to:
  /// **'This model has no context window set — measured against the default assumption.'**
  String get optCtxWindowAssumed;

  /// No description provided for @optAttachedImages.
  ///
  /// In en, this message translates to:
  /// **'{count} reference images sent with the message'**
  String optAttachedImages(int count);

  /// No description provided for @optSendHint.
  ///
  /// In en, this message translates to:
  /// **'Enter to send · Shift+Enter for a new line'**
  String get optSendHint;

  /// No description provided for @optRefNumberingHint.
  ///
  /// In en, this message translates to:
  /// **'Numbers match the filenames cited in the prompt; the agent can view these images.'**
  String get optRefNumberingHint;

  /// No description provided for @optRefReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a card to reorder. The numbers are the order the assistant receives, and the ones the prompt cites.'**
  String get optRefReorderHint;

  /// No description provided for @optRefReorderHintTouch.
  ///
  /// In en, this message translates to:
  /// **'Long-press a card, then drag to reorder. The numbers are the order the assistant receives.'**
  String get optRefReorderHintTouch;

  /// No description provided for @optRefReorderLocked.
  ///
  /// In en, this message translates to:
  /// **'The assistant is replying — reorder once it finishes.'**
  String get optRefReorderLocked;

  /// No description provided for @optRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get optRunning;

  /// No description provided for @optRunningStep.
  ///
  /// In en, this message translates to:
  /// **'Running · step {count}'**
  String optRunningStep(int count);

  /// No description provided for @optAgentStepsRunning.
  ///
  /// In en, this message translates to:
  /// **'Agent process · running'**
  String get optAgentStepsRunning;

  /// No description provided for @optAgentStepWorking.
  ///
  /// In en, this message translates to:
  /// **'Working on the next step...'**
  String get optAgentStepWorking;

  /// No description provided for @optAgentStepStreaming.
  ///
  /// In en, this message translates to:
  /// **'Model is writing... {count} chars received'**
  String optAgentStepStreaming(int count);

  /// No description provided for @optElapsedSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s elapsed'**
  String optElapsedSeconds(int seconds);

  /// No description provided for @optElapsedMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m {seconds}s elapsed'**
  String optElapsedMinutes(int minutes, int seconds);

  /// No description provided for @optChatBusyHint.
  ///
  /// In en, this message translates to:
  /// **'The agent is working — you can type again when it finishes...'**
  String get optChatBusyHint;

  /// No description provided for @optAbort.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get optAbort;

  /// No description provided for @optAbortHint.
  ///
  /// In en, this message translates to:
  /// **'Esc to stop'**
  String get optAbortHint;

  /// No description provided for @optKbSearching.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get optKbSearching;

  /// No description provided for @optKbCitedRunning.
  ///
  /// In en, this message translates to:
  /// **'in progress'**
  String get optKbCitedRunning;

  /// No description provided for @optSysPromptPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a task preset'**
  String get optSysPromptPick;

  /// No description provided for @optSysPromptSearch.
  ///
  /// In en, this message translates to:
  /// **'Search presets…'**
  String get optSysPromptSearch;

  /// No description provided for @optSysPromptUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get optSysPromptUnsaved;

  /// No description provided for @optSysPromptSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get optSysPromptSave;

  /// No description provided for @optSysPromptReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get optSysPromptReset;

  /// No description provided for @optSysPromptSaved.
  ///
  /// In en, this message translates to:
  /// **'Preset saved'**
  String get optSysPromptSaved;

  /// No description provided for @optSysPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Write the instructions the assistant should follow...'**
  String get optSysPromptHint;

  /// No description provided for @optSysPromptChars.
  ///
  /// In en, this message translates to:
  /// **'{count} characters'**
  String optSysPromptChars(int count);

  /// No description provided for @optSysPromptTokens.
  ///
  /// In en, this message translates to:
  /// **'~{tokens} tokens'**
  String optSysPromptTokens(String tokens);

  /// No description provided for @optSysPromptNoKb.
  ///
  /// In en, this message translates to:
  /// **'This mode does not read the knowledge base. The assistant still views reference images and may ask you questions.'**
  String get optSysPromptNoKb;

  /// No description provided for @kbEditNoChange.
  ///
  /// In en, this message translates to:
  /// **'This proposal changes nothing in the file.'**
  String get kbEditNoChange;

  /// No description provided for @kbEditPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending changes'**
  String get kbEditPendingTitle;

  /// No description provided for @kbEditWriteAll.
  ///
  /// In en, this message translates to:
  /// **'Write all'**
  String get kbEditWriteAll;

  /// No description provided for @kbEditDiscardAll.
  ///
  /// In en, this message translates to:
  /// **'Discard all'**
  String get kbEditDiscardAll;

  /// No description provided for @kbEditConfirmAll.
  ///
  /// In en, this message translates to:
  /// **'Write {count} changes'**
  String kbEditConfirmAll(int count);

  /// No description provided for @optKbDocCount.
  ///
  /// In en, this message translates to:
  /// **'{count} docs'**
  String optKbDocCount(int count);

  /// No description provided for @optKbSearchDocs.
  ///
  /// In en, this message translates to:
  /// **'Search documents...'**
  String get optKbSearchDocs;

  /// No description provided for @optKbTreeEmpty.
  ///
  /// In en, this message translates to:
  /// **'This knowledge base has no documents yet'**
  String get optKbTreeEmpty;

  /// No description provided for @optKbTreeScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the knowledge-base folder'**
  String get optKbTreeScanFailed;

  /// No description provided for @optKbTreeNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No document matches that'**
  String get optKbTreeNoMatch;

  /// No description provided for @optKbTreeChanged.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get optKbTreeChanged;

  /// No description provided for @optKbTreeAdded.
  ///
  /// In en, this message translates to:
  /// **'new'**
  String get optKbTreeAdded;

  /// No description provided for @optKbTreePending.
  ///
  /// In en, this message translates to:
  /// **'{count} changes awaiting confirmation'**
  String optKbTreePending(int count);

  /// No description provided for @kbWritePolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Write permissions'**
  String get kbWritePolicyTitle;

  /// No description provided for @kbWriteAllow.
  ///
  /// In en, this message translates to:
  /// **'Let the agent write to the knowledge base'**
  String get kbWriteAllow;

  /// No description provided for @kbWriteConfirmEach.
  ///
  /// In en, this message translates to:
  /// **'Confirm each write'**
  String get kbWriteConfirmEach;

  /// No description provided for @kbWriteBackup.
  ///
  /// In en, this message translates to:
  /// **'Keep a .bak copy before overwriting'**
  String get kbWriteBackup;

  /// No description provided for @kbWriteNoConfirmWarning.
  ///
  /// In en, this message translates to:
  /// **'With confirmation off, what the agent drafts is written to your files without you reading it first.'**
  String get kbWriteNoConfirmWarning;

  /// No description provided for @wbToolComparatorShort.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get wbToolComparatorShort;

  /// No description provided for @wbToolMaskShort.
  ///
  /// In en, this message translates to:
  /// **'Mask'**
  String get wbToolMaskShort;

  /// No description provided for @wbToolCropShort.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get wbToolCropShort;

  /// No description provided for @wbToolAssistantShort.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get wbToolAssistantShort;

  /// No description provided for @wbToolGalleryShort.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get wbToolGalleryShort;

  /// No description provided for @galleryViewWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get galleryViewWorkspace;

  /// No description provided for @galleryViewSourcesShort.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get galleryViewSourcesShort;

  /// No description provided for @galleryViewResultsShort.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get galleryViewResultsShort;

  /// No description provided for @galleryDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop images here…'**
  String get galleryDropTitle;

  /// No description provided for @galleryEmptyWorkspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop files here'**
  String get galleryEmptyWorkspaceTitle;

  /// No description provided for @galleryEmptyWorkspaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Drag images or videos in to add them to the temporary workspace'**
  String get galleryEmptyWorkspaceDesc;

  /// No description provided for @galleryEmptySourceDesc.
  ///
  /// In en, this message translates to:
  /// **'This source has no supported images'**
  String get galleryEmptySourceDesc;

  /// No description provided for @galleryScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning files…'**
  String get galleryScanning;

  /// No description provided for @wbGenerationConfig.
  ///
  /// In en, this message translates to:
  /// **'Generation settings'**
  String get wbGenerationConfig;

  /// No description provided for @selectionSendToAssistant.
  ///
  /// In en, this message translates to:
  /// **'Send to assistant'**
  String get selectionSendToAssistant;

  /// No description provided for @shareCount.
  ///
  /// In en, this message translates to:
  /// **'Share ({count})'**
  String shareCount(int count);

  /// No description provided for @selectionReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder · the number is the order sent to the model'**
  String get selectionReorderHint;

  /// No description provided for @videoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get videoPlay;

  /// No description provided for @videoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get videoPause;

  /// No description provided for @videoMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get videoMute;

  /// No description provided for @videoUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get videoUnmute;

  /// No description provided for @videoRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get videoRetry;

  /// No description provided for @videoPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Can\'t play'**
  String get videoPlaybackFailed;

  /// No description provided for @videoPlaybackFailedReason.
  ///
  /// In en, this message translates to:
  /// **'File missing or encoding not supported: {name}'**
  String videoPlaybackFailedReason(String name);

  /// No description provided for @videoFrameOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get videoFrameOptional;

  /// No description provided for @videoDropOrPick.
  ///
  /// In en, this message translates to:
  /// **'Drop or click to pick'**
  String get videoDropOrPick;

  /// No description provided for @videoReferenceDropMax.
  ///
  /// In en, this message translates to:
  /// **'Drop reference images (max {count})'**
  String videoReferenceDropMax(int count);

  /// No description provided for @optErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The request failed'**
  String get optErrorTitle;

  /// No description provided for @optNotViewed.
  ///
  /// In en, this message translates to:
  /// **'Not viewed yet'**
  String get optNotViewed;

  /// No description provided for @optTimelineCurrent.
  ///
  /// In en, this message translates to:
  /// **'current'**
  String get optTimelineCurrent;

  /// No description provided for @optKbPathInvalidDesc.
  ///
  /// In en, this message translates to:
  /// **'The path is no longer valid or can\'t be accessed'**
  String get optKbPathInvalidDesc;

  /// No description provided for @optKbEntryMissingShort.
  ///
  /// In en, this message translates to:
  /// **'Missing {file}'**
  String optKbEntryMissingShort(String file);

  /// No description provided for @optKbNotConfiguredShort.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get optKbNotConfiguredShort;

  /// No description provided for @cropEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick an image in the gallery first'**
  String get cropEmptyDesc;

  /// No description provided for @maskEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'A mask is painted over an image'**
  String get maskEmptyDesc;

  /// No description provided for @maskLoadFailedDesc.
  ///
  /// In en, this message translates to:
  /// **'The file may have been moved or deleted'**
  String get maskLoadFailedDesc;

  /// No description provided for @layerCanvasTitle.
  ///
  /// In en, this message translates to:
  /// **'Layers · {name}'**
  String layerCanvasTitle(String name);

  /// No description provided for @layerCanvasSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Base {width}×{height} · {count, plural, =1{1 layer} other{{count} layers}}'**
  String layerCanvasSubtitle(int width, int height, int count);

  /// No description provided for @layerCanvasSubtitleShort.
  ///
  /// In en, this message translates to:
  /// **'{width}×{height} · {count, plural, =1{1 layer} other{{count} layers}}'**
  String layerCanvasSubtitleShort(int width, int height, int count);

  /// No description provided for @layerShowBounds.
  ///
  /// In en, this message translates to:
  /// **'Show bounds'**
  String get layerShowBounds;

  /// No description provided for @layerFit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get layerFit;

  /// No description provided for @layerExport.
  ///
  /// In en, this message translates to:
  /// **'Export composite'**
  String get layerExport;

  /// No description provided for @layerListLabel.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get layerListLabel;

  /// No description provided for @layerListCount.
  ///
  /// In en, this message translates to:
  /// **'{count} + base'**
  String layerListCount(int count);

  /// No description provided for @layerBase.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get layerBase;

  /// No description provided for @layerShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get layerShowAll;

  /// No description provided for @layerShow.
  ///
  /// In en, this message translates to:
  /// **'Show layer'**
  String get layerShow;

  /// No description provided for @layerHide.
  ///
  /// In en, this message translates to:
  /// **'Hide layer'**
  String get layerHide;

  /// No description provided for @layerPosition.
  ///
  /// In en, this message translates to:
  /// **'Position {x}, {y}'**
  String layerPosition(int x, int y);

  /// No description provided for @layerSize.
  ///
  /// In en, this message translates to:
  /// **'Size {width}×{height}'**
  String layerSize(int width, int height);

  /// No description provided for @layerOrdinal.
  ///
  /// In en, this message translates to:
  /// **'Layer {index}'**
  String layerOrdinal(int index);

  /// No description provided for @layerUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Layer {index}'**
  String layerUnnamed(int index);

  /// No description provided for @layerOpenThis.
  ///
  /// In en, this message translates to:
  /// **'Open this layer'**
  String get layerOpenThis;

  /// No description provided for @layerExported.
  ///
  /// In en, this message translates to:
  /// **'Composite exported'**
  String get layerExported;

  /// No description provided for @layerExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the composite: {error}'**
  String layerExportFailed(String error);

  /// No description provided for @layerSetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The files of this layer set are no longer there'**
  String get layerSetUnavailable;

  /// No description provided for @menuOpenLayers.
  ///
  /// In en, this message translates to:
  /// **'Open layers'**
  String get menuOpenLayers;

  /// No description provided for @menuLayerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 layer} other{{count} layers}}'**
  String menuLayerCount(int count);

  /// No description provided for @imageSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Image size'**
  String get imageSizeTitle;

  /// No description provided for @imageSizeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get imageSizeNotSet;

  /// No description provided for @imageSizeHintGpt.
  ///
  /// In en, this message translates to:
  /// **'Model decides'**
  String get imageSizeHintGpt;

  /// No description provided for @imageSizeHintQwenShort.
  ///
  /// In en, this message translates to:
  /// **'Follows the input · {tier}'**
  String imageSizeHintQwenShort(String tier);

  /// No description provided for @imageSizeHintQwen.
  ///
  /// In en, this message translates to:
  /// **'Text-to-image renders {size}; an edit follows the input image\'s ratio, scaled to the {tier} area'**
  String imageSizeHintQwen(String size, String tier);

  /// No description provided for @imageSizeHintWan.
  ///
  /// In en, this message translates to:
  /// **'Sends {tier}'**
  String imageSizeHintWan(String tier);

  /// No description provided for @imageSizeKeywordHint.
  ///
  /// In en, this message translates to:
  /// **'{ratio} · sent as keyword'**
  String imageSizeKeywordHint(String ratio);

  /// No description provided for @imageSizeTierSection.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get imageSizeTierSection;

  /// No description provided for @imageSizeTierAreaTarget.
  ///
  /// In en, this message translates to:
  /// **'area target · not a keyword'**
  String get imageSizeTierAreaTarget;

  /// No description provided for @imageSizeSnapped.
  ///
  /// In en, this message translates to:
  /// **'Snapped to multiples of {step}: {old} → {value}'**
  String imageSizeSnapped(int step, String old, String value);

  /// No description provided for @imageSizeClampedDown.
  ///
  /// In en, this message translates to:
  /// **'{old} at {ratio} is {mp} MP, over the {max} MP limit; stepped down the {step} grid to {value}'**
  String imageSizeClampedDown(
    String old,
    String ratio,
    String mp,
    String max,
    int step,
    String value,
  );

  /// No description provided for @imageSizeClampedUp.
  ///
  /// In en, this message translates to:
  /// **'{old} at {ratio} is {mp} MP, under the {min} MP floor; stepped up the {step} grid to {value}'**
  String imageSizeClampedUp(
    String old,
    String ratio,
    String mp,
    String min,
    int step,
    String value,
  );

  /// No description provided for @imageSizeNoSolution.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio over {limit}: no size works on this model'**
  String imageSizeNoSolution(String limit);

  /// No description provided for @imageSizeRatioOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio {ratio} is over {limit}'**
  String imageSizeRatioOverLimit(String ratio, String limit);

  /// No description provided for @imageSizeOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'This size is outside what the model accepts'**
  String get imageSizeOutOfRange;

  /// No description provided for @imageSizeFixTo.
  ///
  /// In en, this message translates to:
  /// **'Use {value}'**
  String imageSizeFixTo(String value);

  /// No description provided for @imageSizeNotWrittenBack.
  ///
  /// In en, this message translates to:
  /// **'Not applied; closing keeps the last valid size, {value}'**
  String imageSizeNotWrittenBack(String value);

  /// No description provided for @imageSizeTypingHint.
  ///
  /// In en, this message translates to:
  /// **'Typing · checked on blur or Enter'**
  String get imageSizeTypingHint;

  /// No description provided for @imageSizeSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap width and height'**
  String get imageSizeSwap;

  /// No description provided for @imageSizeFellBack.
  ///
  /// In en, this message translates to:
  /// **'{value} is not valid on {model}; back to “{sentinel}”'**
  String imageSizeFellBack(String value, String model, String sentinel);

  /// No description provided for @imageSizeBillingTier.
  ///
  /// In en, this message translates to:
  /// **'Billed {tier}'**
  String imageSizeBillingTier(String tier);

  /// No description provided for @imageSizeBillingCrossed.
  ///
  /// In en, this message translates to:
  /// **'Over the {tier} area ({area}); this one is billed at {next} · per-spec billing'**
  String imageSizeBillingCrossed(String tier, String area, String next);

  /// No description provided for @imageSizeRulesAllPass.
  ///
  /// In en, this message translates to:
  /// **'All pass'**
  String get imageSizeRulesAllPass;

  /// No description provided for @imageSizeRulesPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get imageSizeRulesPending;

  /// No description provided for @imageSizeRuleFails.
  ///
  /// In en, this message translates to:
  /// **'fails'**
  String get imageSizeRuleFails;

  /// No description provided for @imageSizeRuleMaxEdgeShort.
  ///
  /// In en, this message translates to:
  /// **'long edge ≤ {max}'**
  String imageSizeRuleMaxEdgeShort(int max);

  /// No description provided for @imageSizeRuleMinEdgeShort.
  ///
  /// In en, this message translates to:
  /// **'short edge ≥ {min}'**
  String imageSizeRuleMinEdgeShort(int min);

  /// No description provided for @imageSizeAreaRef.
  ///
  /// In en, this message translates to:
  /// **'Area ref {edge}²'**
  String imageSizeAreaRef(int edge);

  /// No description provided for @imageSizeRecommendTable.
  ///
  /// In en, this message translates to:
  /// **'Recommended sizes'**
  String get imageSizeRecommendTable;

  /// No description provided for @imageSizeRecommendCorner.
  ///
  /// In en, this message translates to:
  /// **'Ratio \\ tier'**
  String get imageSizeRecommendCorner;

  /// No description provided for @imageSizeRecommendHint.
  ///
  /// In en, this message translates to:
  /// **'A cell sets both axes at once. The 1:1 row sends the tier keyword; the others send pixels.'**
  String get imageSizeRecommendHint;

  /// No description provided for @imageSizeLockRatio.
  ///
  /// In en, this message translates to:
  /// **'Lock ratio'**
  String get imageSizeLockRatio;

  /// No description provided for @imageSizeFooter.
  ///
  /// In en, this message translates to:
  /// **'Applies live · Esc reverts · Enter closes'**
  String get imageSizeFooter;

  /// No description provided for @imageSizeFooterBlocked.
  ///
  /// In en, this message translates to:
  /// **'Esc reverts'**
  String get imageSizeFooterBlocked;

  /// No description provided for @imageSizeFooterTyping.
  ///
  /// In en, this message translates to:
  /// **'Enter settles'**
  String get imageSizeFooterTyping;

  /// No description provided for @imageSizeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get imageSizeDone;

  /// No description provided for @imageSizeRatioDerived.
  ///
  /// In en, this message translates to:
  /// **'derived · follows width and height'**
  String get imageSizeRatioDerived;

  /// No description provided for @imageSizeRatioAccepted.
  ///
  /// In en, this message translates to:
  /// **'custom · accepted'**
  String get imageSizeRatioAccepted;

  /// No description provided for @optModeKnowledgeWrite.
  ///
  /// In en, this message translates to:
  /// **'Write prompts'**
  String get optModeKnowledgeWrite;

  /// No description provided for @optModeUseFor.
  ///
  /// In en, this message translates to:
  /// **'Use it to'**
  String get optModeUseFor;

  /// No description provided for @optModeBadge.
  ///
  /// In en, this message translates to:
  /// **'{basis} · {detail}'**
  String optModeBadge(String basis, String detail);

  /// No description provided for @optPresetBuiltinName.
  ///
  /// In en, this message translates to:
  /// **'General refine'**
  String get optPresetBuiltinName;

  /// No description provided for @optModeLocked.
  ///
  /// In en, this message translates to:
  /// **'Assistant is replying · mode locked'**
  String get optModeLocked;

  /// No description provided for @optModeSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to “{mode}”?'**
  String optModeSwitchTitle(String mode);

  /// No description provided for @optModeSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'Task-preset and knowledge-base conversations can’t continue one another, so switching starts a new conversation. The current one is saved — come back to it any time from Conversation History.'**
  String get optModeSwitchBody;

  /// No description provided for @optModeSwitchStart.
  ///
  /// In en, this message translates to:
  /// **'Start new conversation'**
  String get optModeSwitchStart;

  /// No description provided for @optPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom instructions'**
  String get optPresetCustom;

  /// No description provided for @optPresetBuiltinBadge.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get optPresetBuiltinBadge;

  /// No description provided for @optPresetBuiltinDesc.
  ///
  /// In en, this message translates to:
  /// **'No special instructions: turns a rough idea into a ready-to-use image or video prompt.'**
  String get optPresetBuiltinDesc;

  /// No description provided for @optPresetBuiltinLocked.
  ///
  /// In en, this message translates to:
  /// **'Built-in instructions can’t be edited'**
  String get optPresetBuiltinLocked;

  /// No description provided for @optPresetSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as preset…'**
  String get optPresetSaveAs;

  /// No description provided for @optPresetEditInstructions.
  ///
  /// In en, this message translates to:
  /// **'View / edit instructions'**
  String get optPresetEditInstructions;

  /// No description provided for @optPresetViewInstructions.
  ///
  /// In en, this message translates to:
  /// **'View instructions'**
  String get optPresetViewInstructions;

  /// No description provided for @optPresetManage.
  ///
  /// In en, this message translates to:
  /// **'Manage presets in the prompt library'**
  String get optPresetManage;

  /// No description provided for @optPresetDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get optPresetDiscardTitle;

  /// No description provided for @optPresetDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'The instructions of “{name}” have unsaved edits. Switching presets will lose them.'**
  String optPresetDiscardBody(String name);

  /// No description provided for @optPresetDiscardAction.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get optPresetDiscardAction;

  /// No description provided for @optEmptyPresetTitle.
  ///
  /// In en, this message translates to:
  /// **'What are we doing this time?'**
  String get optEmptyPresetTitle;

  /// No description provided for @optEmptyPresetSub.
  ///
  /// In en, this message translates to:
  /// **'Pick a task preset, then send the assistant your idea. It looks at reference images when it needs to, and you can keep refining over several turns.'**
  String get optEmptyPresetSub;

  /// No description provided for @optEmptyPresetAll.
  ///
  /// In en, this message translates to:
  /// **'All {count} presets…'**
  String optEmptyPresetAll(int count);

  /// No description provided for @optEmptyPresetCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a preset in the prompt library'**
  String get optEmptyPresetCreate;

  /// No description provided for @optEmptyKbTitle.
  ///
  /// In en, this message translates to:
  /// **'Prompts written by your knowledge base'**
  String get optEmptyKbTitle;

  /// No description provided for @optEmptyKbSub.
  ///
  /// In en, this message translates to:
  /// **'The assistant reads the knowledge base’s file map first, then opens only the rule documents this request needs.'**
  String get optEmptyKbSub;

  /// No description provided for @optEmptyKbExample1.
  ///
  /// In en, this message translates to:
  /// **'Following the knowledge base’s rules, write me a prompt for: '**
  String get optEmptyKbExample1;

  /// No description provided for @optEmptyKbExample2.
  ///
  /// In en, this message translates to:
  /// **'Check this prompt against the knowledge base and tell me what breaks the rules: '**
  String get optEmptyKbExample2;

  /// No description provided for @optEmptyKbExample3.
  ///
  /// In en, this message translates to:
  /// **'Look at the person in the reference images and write a complete prompt using the knowledge base’s template.'**
  String get optEmptyKbExample3;

  /// No description provided for @optEmptyKbEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintain your knowledge base'**
  String get optEmptyKbEditTitle;

  /// No description provided for @optEmptyKbEditSub.
  ///
  /// In en, this message translates to:
  /// **'Tell the assistant what to add or change. Every edit is shown to you as a diff first and written only after you confirm.'**
  String get optEmptyKbEditSub;

  /// No description provided for @optEmptyKbEditExample1.
  ///
  /// In en, this message translates to:
  /// **'Add a document that records how to write this kind of shot: '**
  String get optEmptyKbEditExample1;

  /// No description provided for @optEmptyKbEditExample2.
  ///
  /// In en, this message translates to:
  /// **'Check the knowledge base for rules that contradict each other.'**
  String get optEmptyKbEditExample2;

  /// No description provided for @optEmptyKbEditExample3.
  ///
  /// In en, this message translates to:
  /// **'Bring the file map in the entry file in line with the actual folders.'**
  String get optEmptyKbEditExample3;

  /// No description provided for @optLeftDocs.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get optLeftDocs;

  /// No description provided for @optLeftRefs.
  ///
  /// In en, this message translates to:
  /// **'References · {count}'**
  String optLeftRefs(int count);

  /// No description provided for @optKbUseMaintainNotice.
  ///
  /// In en, this message translates to:
  /// **'Switched to “Maintain” · the assistant can now propose knowledge-base edits'**
  String get optKbUseMaintainNotice;

  /// No description provided for @optKbUseWriteNotice.
  ///
  /// In en, this message translates to:
  /// **'Switched to “Write prompts” · the assistant no longer proposes knowledge-base edits'**
  String get optKbUseWriteNotice;

  /// No description provided for @optPresetOutputPromptValue.
  ///
  /// In en, this message translates to:
  /// **'Prompt · delivered as a card'**
  String get optPresetOutputPromptValue;

  /// No description provided for @optPresetOutputAnalysisValue.
  ///
  /// In en, this message translates to:
  /// **'Analysis text · answered in the chat'**
  String get optPresetOutputAnalysisValue;

  /// No description provided for @optEmptyAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'What should it look at?'**
  String get optEmptyAnalysisTitle;

  /// No description provided for @optEmptyAnalysisSub.
  ///
  /// In en, this message translates to:
  /// **'Say which reference images to look at and what to pull out. The assistant answers directly, in the structure this preset lays down.'**
  String get optEmptyAnalysisSub;

  /// No description provided for @optEmptyAnalysisExample1.
  ///
  /// In en, this message translates to:
  /// **'Tell me what is in reference image 1'**
  String get optEmptyAnalysisExample1;

  /// No description provided for @optEmptyAnalysisExample2.
  ///
  /// In en, this message translates to:
  /// **'Using reference images 1 and 2, describe how the garment is constructed'**
  String get optEmptyAnalysisExample2;

  /// No description provided for @optEmptyAnalysisExample3.
  ///
  /// In en, this message translates to:
  /// **'Beyond the images, here is what else you should know: '**
  String get optEmptyAnalysisExample3;

  /// No description provided for @optChatHintAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Say which image to look at and what to pull out…'**
  String get optChatHintAnalysis;

  /// No description provided for @optResultMeta.
  ///
  /// In en, this message translates to:
  /// **'{count} chars · Markdown'**
  String optResultMeta(int count);

  /// No description provided for @optImagesNotOfferedTitle.
  ///
  /// In en, this message translates to:
  /// **'This model cannot see images'**
  String get optImagesNotOfferedTitle;

  /// No description provided for @optImagesNotOfferedBody.
  ///
  /// In en, this message translates to:
  /// **'{count} reference image(s) were not given to it; its answers rest on your text alone. Pick a model that accepts images, or check this one\'s image input in its settings.'**
  String optImagesNotOfferedBody(int count);

  /// No description provided for @optImagesNotOfferedAction.
  ///
  /// In en, this message translates to:
  /// **'Open model settings'**
  String get optImagesNotOfferedAction;

  /// No description provided for @generationSettings.
  ///
  /// In en, this message translates to:
  /// **'Generation Settings'**
  String get generationSettings;

  /// No description provided for @generationOutputFiles.
  ///
  /// In en, this message translates to:
  /// **'Output files'**
  String get generationOutputFiles;

  /// No description provided for @generationExecution.
  ///
  /// In en, this message translates to:
  /// **'Task execution'**
  String get generationExecution;

  /// No description provided for @saveGenerationText.
  ///
  /// In en, this message translates to:
  /// **'Save prompt as TXT'**
  String get saveGenerationText;

  /// No description provided for @saveGenerationTextDesc.
  ///
  /// In en, this message translates to:
  /// **'Save a matching .txt beside each image or video with the input image filenames and prompt.'**
  String get saveGenerationTextDesc;

  /// No description provided for @generationSettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Shared by image and video generation. Changes apply to new tasks; concurrency applies immediately.'**
  String get generationSettingsDesc;

  /// No description provided for @paramImageThinkingLevel.
  ///
  /// In en, this message translates to:
  /// **'Image thinking'**
  String get paramImageThinkingLevel;

  /// No description provided for @imageThinkingMinimal.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get imageThinkingMinimal;

  /// No description provided for @paramImageBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get paramImageBackground;

  /// No description provided for @paramOutputCompression.
  ///
  /// In en, this message translates to:
  /// **'Compression (0–100)'**
  String get paramOutputCompression;

  /// No description provided for @imageBackgroundTransparent.
  ///
  /// In en, this message translates to:
  /// **'Transparent'**
  String get imageBackgroundTransparent;

  /// No description provided for @imageBackgroundOpaque.
  ///
  /// In en, this message translates to:
  /// **'Opaque'**
  String get imageBackgroundOpaque;

  /// No description provided for @generationTransparentJpeg.
  ///
  /// In en, this message translates to:
  /// **'Transparent backgrounds require PNG or WebP.'**
  String get generationTransparentJpeg;

  /// No description provided for @paramPromptExtendMode.
  ///
  /// In en, this message translates to:
  /// **'Prompt enhancement'**
  String get paramPromptExtendMode;

  /// No description provided for @promptExtendDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get promptExtendDirect;

  /// No description provided for @promptExtendAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent (text only)'**
  String get promptExtendAgent;

  /// No description provided for @generationWanEditSize.
  ///
  /// In en, this message translates to:
  /// **'Wan image editing supports up to 2K. Choose 1K, 2K, or dimensions within 2048 × 2048 pixels in area.'**
  String get generationWanEditSize;

  /// No description provided for @generationAgentTextOnly.
  ///
  /// In en, this message translates to:
  /// **'Agent prompt enhancement supports text-to-image only. Choose Direct for image editing.'**
  String get generationAgentTextOnly;

  /// No description provided for @imageSizeFollowReference.
  ///
  /// In en, this message translates to:
  /// **'Follow reference'**
  String get imageSizeFollowReference;

  /// No description provided for @imageSizeFollowReferenceHint.
  ///
  /// In en, this message translates to:
  /// **'Uses the last reference ratio; square without references'**
  String get imageSizeFollowReferenceHint;

  /// No description provided for @paramImageComplexity.
  ///
  /// In en, this message translates to:
  /// **'Planning complexity'**
  String get paramImageComplexity;

  /// No description provided for @editVideo.
  ///
  /// In en, this message translates to:
  /// **'Edit video'**
  String get editVideo;

  /// No description provided for @extendVideo.
  ///
  /// In en, this message translates to:
  /// **'Extend video'**
  String get extendVideo;

  /// No description provided for @sourceVideo.
  ///
  /// In en, this message translates to:
  /// **'Source video'**
  String get sourceVideo;

  /// No description provided for @dropSourceVideo.
  ///
  /// In en, this message translates to:
  /// **'Drop or choose a source video'**
  String get dropSourceVideo;

  /// No description provided for @dropVideosOnly.
  ///
  /// In en, this message translates to:
  /// **'Drop an MP4 or MOV video'**
  String get dropVideosOnly;

  /// No description provided for @videoAdditionalReferences.
  ///
  /// In en, this message translates to:
  /// **'Additional references'**
  String get videoAdditionalReferences;

  /// No description provided for @videoAdaptiveHint.
  ///
  /// In en, this message translates to:
  /// **'Adaptive is recommended. A fixed ratio may change the framing.'**
  String get videoAdaptiveHint;

  /// No description provided for @videoIntentPrefixHint.
  ///
  /// In en, this message translates to:
  /// **'Automatic prefix: {prefix}'**
  String videoIntentPrefixHint(String prefix);

  /// No description provided for @insertIntentPrefix.
  ///
  /// In en, this message translates to:
  /// **'Insert prefix'**
  String get insertIntentPrefix;

  /// No description provided for @videoIntentConflict.
  ///
  /// In en, this message translates to:
  /// **'Your prompt specifies a different direction. Explicit prompt instructions take precedence.'**
  String get videoIntentConflict;

  /// No description provided for @videoBidirectionalHint.
  ///
  /// In en, this message translates to:
  /// **'Describe both the scenes before and after the source video.'**
  String get videoBidirectionalHint;

  /// No description provided for @videoSmartBudget.
  ///
  /// In en, this message translates to:
  /// **'Input {input}s · Smart output · combined limit {limit}s'**
  String videoSmartBudget(String input, String limit);

  /// No description provided for @videoFixedBudget.
  ///
  /// In en, this message translates to:
  /// **'Input {input}s + output {output}s · limit {limit}s'**
  String videoFixedBudget(String input, String output, String limit);

  /// No description provided for @videoExtensionEstimate.
  ///
  /// In en, this message translates to:
  /// **'About {seconds}s added to the source.'**
  String videoExtensionEstimate(String seconds);

  /// No description provided for @videoShortExtension.
  ///
  /// In en, this message translates to:
  /// **'Choose Smart or a final duration longer than the source video.'**
  String get videoShortExtension;

  /// No description provided for @menuEditVideo.
  ///
  /// In en, this message translates to:
  /// **'Edit video'**
  String get menuEditVideo;

  /// No description provided for @menuExtendVideo.
  ///
  /// In en, this message translates to:
  /// **'Extend video'**
  String get menuExtendVideo;

  /// No description provided for @sendToVideoReferenceClips.
  ///
  /// In en, this message translates to:
  /// **'Add as reference video'**
  String get sendToVideoReferenceClips;

  /// No description provided for @modelDoesNotSupportVideoEdit.
  ///
  /// In en, this message translates to:
  /// **'Source loaded. Select a model that supports this operation. Your current model was kept. Available: {models}'**
  String modelDoesNotSupportVideoEdit(String models);

  /// No description provided for @videoReferenceToken.
  ///
  /// In en, this message translates to:
  /// **'Video {number}'**
  String videoReferenceToken(int number);

  /// No description provided for @imageReferenceToken.
  ///
  /// In en, this message translates to:
  /// **'Image {number}'**
  String imageReferenceToken(int number);

  /// No description provided for @audioReferenceToken.
  ///
  /// In en, this message translates to:
  /// **'Audio {number}'**
  String audioReferenceToken(int number);

  /// No description provided for @generationRequestOptions.
  ///
  /// In en, this message translates to:
  /// **'Request & transport'**
  String get generationRequestOptions;

  /// No description provided for @outputConfigs.
  ///
  /// In en, this message translates to:
  /// **'Output Configs'**
  String get outputConfigs;

  /// No description provided for @outputConfigsEnabledCount.
  ///
  /// In en, this message translates to:
  /// **'{enabled}/{total} on'**
  String outputConfigsEnabledCount(int enabled, int total);

  /// No description provided for @addOutputConfig.
  ///
  /// In en, this message translates to:
  /// **'Add output'**
  String get addOutputConfig;

  /// No description provided for @editOutputConfig.
  ///
  /// In en, this message translates to:
  /// **'Edit output'**
  String get editOutputConfig;

  /// No description provided for @outputConfigDialogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a model and its parameters. Add multiple outputs to compare side by side.'**
  String get outputConfigDialogSubtitle;

  /// No description provided for @outputConfigAlias.
  ///
  /// In en, this message translates to:
  /// **'Label (optional)'**
  String get outputConfigAlias;

  /// No description provided for @outputConfigAliasHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. High-res transparent, Fast draft'**
  String get outputConfigAliasHint;

  /// No description provided for @noOutputConfigs.
  ///
  /// In en, this message translates to:
  /// **'No output configs yet'**
  String get noOutputConfigs;

  /// No description provided for @noOutputConfigsHint.
  ///
  /// In en, this message translates to:
  /// **'Add one or more model configs to generate and compare outputs.'**
  String get noOutputConfigsHint;

  /// No description provided for @outputConfigModelUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Model is no longer available. Edit or remove this output.'**
  String get outputConfigModelUnavailable;

  /// No description provided for @duplicateOutputConfig.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateOutputConfig;

  /// No description provided for @editOutputConfigTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit output config'**
  String get editOutputConfigTooltip;

  /// No description provided for @toggleOutputConfigLabel.
  ///
  /// In en, this message translates to:
  /// **'Toggle {name}'**
  String toggleOutputConfigLabel(String name);

  /// No description provided for @addOutputConfigFirst.
  ///
  /// In en, this message translates to:
  /// **'Add an output config first'**
  String get addOutputConfigFirst;

  /// No description provided for @enableOutputConfigFirst.
  ///
  /// In en, this message translates to:
  /// **'Enable at least one output'**
  String get enableOutputConfigFirst;

  /// No description provided for @processPromptOutputs.
  ///
  /// In en, this message translates to:
  /// **'Process prompt · {count} outputs'**
  String processPromptOutputs(int count);

  /// No description provided for @processImagesOutputs.
  ///
  /// In en, this message translates to:
  /// **'Generate {outputs} outputs ({images} images)'**
  String processImagesOutputs(int outputs, int images);

  /// No description provided for @tasksSubmittedCount.
  ///
  /// In en, this message translates to:
  /// **'Submitted {count} tasks to queue'**
  String tasksSubmittedCount(int count);

  /// No description provided for @outputConfigValidationError.
  ///
  /// In en, this message translates to:
  /// **'{model}: {message}'**
  String outputConfigValidationError(String model, String message);

  /// No description provided for @gallerySortTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort by: {field} ({direction})'**
  String gallerySortTooltip(String field, String direction);

  /// No description provided for @wbImageProcessing.
  ///
  /// In en, this message translates to:
  /// **'Cutout / Split'**
  String get wbImageProcessing;

  /// No description provided for @ipCutout.
  ///
  /// In en, this message translates to:
  /// **'Cutout'**
  String get ipCutout;

  /// No description provided for @ipSegment.
  ///
  /// In en, this message translates to:
  /// **'Segment'**
  String get ipSegment;

  /// No description provided for @ipLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get ipLayers;

  /// No description provided for @ipSources.
  ///
  /// In en, this message translates to:
  /// **'Source images'**
  String get ipSources;

  /// No description provided for @ipPickSource.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get ipPickSource;

  /// No description provided for @ipOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get ipOriginal;

  /// No description provided for @ipResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get ipResult;

  /// No description provided for @ipBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get ipBoth;

  /// No description provided for @ipConfig.
  ///
  /// In en, this message translates to:
  /// **'Processing settings'**
  String get ipConfig;

  /// No description provided for @ipJumpConfig.
  ///
  /// In en, this message translates to:
  /// **'Processing settings ↓'**
  String get ipJumpConfig;

  /// No description provided for @ipSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject to keep'**
  String get ipSubject;

  /// No description provided for @ipSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'Describe what to keep'**
  String get ipSubjectHint;

  /// No description provided for @ipTargetCount.
  ///
  /// In en, this message translates to:
  /// **'Number of targets'**
  String get ipTargetCount;

  /// No description provided for @ipLayerCount.
  ///
  /// In en, this message translates to:
  /// **'Foreground layers'**
  String get ipLayerCount;

  /// No description provided for @ipTargetNumber.
  ///
  /// In en, this message translates to:
  /// **'Target {number}'**
  String ipTargetNumber(int number);

  /// No description provided for @ipLayerNumber.
  ///
  /// In en, this message translates to:
  /// **'Layer {number}'**
  String ipLayerNumber(int number);

  /// No description provided for @ipBackground.
  ///
  /// In en, this message translates to:
  /// **'Reconstructed background'**
  String get ipBackground;

  /// No description provided for @ipBottomToTop.
  ///
  /// In en, this message translates to:
  /// **'Name foreground layers from bottom to top.'**
  String get ipBottomToTop;

  /// No description provided for @ipMark.
  ///
  /// In en, this message translates to:
  /// **'Mark subject'**
  String get ipMark;

  /// No description provided for @ipMarkHint.
  ///
  /// In en, this message translates to:
  /// **'Click the original to mark the subject. Up to eight points.'**
  String get ipMarkHint;

  /// No description provided for @ipNoModel.
  ///
  /// In en, this message translates to:
  /// **'No compatible model'**
  String get ipNoModel;

  /// No description provided for @ipChooseModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a compatible model'**
  String get ipChooseModel;

  /// No description provided for @ipEmptySource.
  ///
  /// In en, this message translates to:
  /// **'Choose a source image to get started.'**
  String get ipEmptySource;

  /// No description provided for @ipEmptyResult.
  ///
  /// In en, this message translates to:
  /// **'Run processing to preview and save results here.'**
  String get ipEmptyResult;

  /// No description provided for @ipMissingTargets.
  ///
  /// In en, this message translates to:
  /// **'Describe each target before running.'**
  String get ipMissingTargets;

  /// No description provided for @ipLoadingSource.
  ///
  /// In en, this message translates to:
  /// **'Opening image…'**
  String get ipLoadingSource;

  /// No description provided for @ipRun.
  ///
  /// In en, this message translates to:
  /// **'Start processing'**
  String get ipRun;

  /// No description provided for @ipRunProgress.
  ///
  /// In en, this message translates to:
  /// **'Processed {done} / {total}'**
  String ipRunProgress(int done, int total);

  /// No description provided for @ipCostHint.
  ///
  /// In en, this message translates to:
  /// **'Each output uses one model request. Position and scale are approximate; review before adopting.'**
  String get ipCostHint;

  /// No description provided for @ipComposite.
  ///
  /// In en, this message translates to:
  /// **'Composite'**
  String get ipComposite;

  /// No description provided for @ipSavePng.
  ///
  /// In en, this message translates to:
  /// **'Save PNG'**
  String get ipSavePng;

  /// No description provided for @ipSaved.
  ///
  /// In en, this message translates to:
  /// **'PNG saved'**
  String get ipSaved;

  /// No description provided for @ipRerun.
  ///
  /// In en, this message translates to:
  /// **'Rerun item'**
  String get ipRerun;

  /// No description provided for @ipRerunAll.
  ///
  /// In en, this message translates to:
  /// **'Rerun all'**
  String get ipRerunAll;

  /// No description provided for @ipReview.
  ///
  /// In en, this message translates to:
  /// **'Compare versions'**
  String get ipReview;

  /// No description provided for @ipCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get ipCurrent;

  /// No description provided for @ipCandidate.
  ///
  /// In en, this message translates to:
  /// **'Candidate'**
  String get ipCandidate;

  /// No description provided for @ipNoCandidate.
  ///
  /// In en, this message translates to:
  /// **'Generate a candidate to compare.'**
  String get ipNoCandidate;

  /// No description provided for @ipCorrection.
  ///
  /// In en, this message translates to:
  /// **'Optional correction'**
  String get ipCorrection;

  /// No description provided for @ipGenerateCandidate.
  ///
  /// In en, this message translates to:
  /// **'Generate candidate'**
  String get ipGenerateCandidate;

  /// No description provided for @ipAdopt.
  ///
  /// In en, this message translates to:
  /// **'Adopt candidate'**
  String get ipAdopt;

  /// No description provided for @ipReviewScope.
  ///
  /// In en, this message translates to:
  /// **'The current result changes only when you adopt a candidate.'**
  String get ipReviewScope;

  /// No description provided for @ipBadSource.
  ///
  /// In en, this message translates to:
  /// **'This image could not be opened. Choose a still image under 24 megapixels.'**
  String get ipBadSource;

  /// No description provided for @ipBadOutput.
  ///
  /// In en, this message translates to:
  /// **'The model did not return a usable image.'**
  String get ipBadOutput;

  /// No description provided for @ipBadAlpha.
  ///
  /// In en, this message translates to:
  /// **'The returned image does not have the required transparency.'**
  String get ipBadAlpha;

  /// No description provided for @ipBadAlignment.
  ///
  /// In en, this message translates to:
  /// **'The returned canvas does not match the original proportions.'**
  String get ipBadAlignment;

  /// No description provided for @ipFailed.
  ///
  /// In en, this message translates to:
  /// **'Processing failed. Check the model or try again.'**
  String get ipFailed;

  /// No description provided for @ipRetryRemaining.
  ///
  /// In en, this message translates to:
  /// **'Retry failed step and continue'**
  String get ipRetryRemaining;

  /// No description provided for @ipRestart.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get ipRestart;

  /// No description provided for @ipOpenCandidate.
  ///
  /// In en, this message translates to:
  /// **'Review candidate'**
  String get ipOpenCandidate;

  /// No description provided for @ipDiscardCandidate.
  ///
  /// In en, this message translates to:
  /// **'Discard candidate'**
  String get ipDiscardCandidate;

  /// No description provided for @ipViewWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Open workspace'**
  String get ipViewWorkspace;

  /// No description provided for @ipRelink.
  ///
  /// In en, this message translates to:
  /// **'Relink original'**
  String get ipRelink;

  /// No description provided for @ipSavedSteps.
  ///
  /// In en, this message translates to:
  /// **'Saved steps'**
  String get ipSavedSteps;

  /// No description provided for @ipInputChanged.
  ///
  /// In en, this message translates to:
  /// **'The original is unavailable or has changed. Relink the same image to continue.'**
  String get ipInputChanged;

  /// No description provided for @ipOutputMissing.
  ///
  /// In en, this message translates to:
  /// **'A saved output is missing.'**
  String get ipOutputMissing;

  /// No description provided for @ipBaseChanged.
  ///
  /// In en, this message translates to:
  /// **'The current version changed. Generate a new candidate from that version.'**
  String get ipBaseChanged;

  /// No description provided for @ipRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The provider rate limit was reached. Try again in a moment.'**
  String get ipRateLimited;

  /// No description provided for @ipRouteChanged.
  ///
  /// In en, this message translates to:
  /// **'Check the original model, route and credentials before continuing.'**
  String get ipRouteChanged;

  /// No description provided for @ipAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'Processing is already queued for this image and mode.'**
  String get ipAlreadyRunning;

  /// No description provided for @ipResendCost.
  ///
  /// In en, this message translates to:
  /// **'Sending this step again may incur another charge.'**
  String get ipResendCost;

  /// No description provided for @ipConfirmResend.
  ///
  /// In en, this message translates to:
  /// **'Resend step'**
  String get ipConfirmResend;

  /// No description provided for @ipCharacterParts.
  ///
  /// In en, this message translates to:
  /// **'Character parts'**
  String get ipCharacterParts;

  /// No description provided for @ipPreset.
  ///
  /// In en, this message translates to:
  /// **'Split preset'**
  String get ipPreset;

  /// No description provided for @ipPresetDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed (10–12 parts)'**
  String get ipPresetDetailed;

  /// No description provided for @ipPresetLight.
  ///
  /// In en, this message translates to:
  /// **'Light (4–6 parts)'**
  String get ipPresetLight;

  /// No description provided for @ipImageSize.
  ///
  /// In en, this message translates to:
  /// **'Output resolution'**
  String get ipImageSize;

  /// No description provided for @ipRemoveBgFirst.
  ///
  /// In en, this message translates to:
  /// **'Isolate background first'**
  String get ipRemoveBgFirst;

  /// No description provided for @ipTransparentDetected.
  ///
  /// In en, this message translates to:
  /// **'Transparent background detected; pre-isolation skipped by default.'**
  String get ipTransparentDetected;

  /// No description provided for @ipIncludeTwinTails.
  ///
  /// In en, this message translates to:
  /// **'Twin-tails / long side hair'**
  String get ipIncludeTwinTails;

  /// No description provided for @ipIncludeExpressions.
  ///
  /// In en, this message translates to:
  /// **'Closed-eye & open-mouth diffs'**
  String get ipIncludeExpressions;

  /// No description provided for @ipPartsList.
  ///
  /// In en, this message translates to:
  /// **'Parts list'**
  String get ipPartsList;

  /// No description provided for @ipAddCustomPart.
  ///
  /// In en, this message translates to:
  /// **'Add custom part'**
  String get ipAddCustomPart;

  /// No description provided for @ipCustomPartDefault.
  ///
  /// In en, this message translates to:
  /// **'Accessory'**
  String get ipCustomPartDefault;

  /// No description provided for @ipPartOptionalTag.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get ipPartOptionalTag;

  /// No description provided for @ipPartCleanSource.
  ///
  /// In en, this message translates to:
  /// **'Clean source'**
  String get ipPartCleanSource;

  /// No description provided for @ipPartBackHair.
  ///
  /// In en, this message translates to:
  /// **'Back hair'**
  String get ipPartBackHair;

  /// No description provided for @ipPartTwinTailL.
  ///
  /// In en, this message translates to:
  /// **'Left twin-tail'**
  String get ipPartTwinTailL;

  /// No description provided for @ipPartTwinTailR.
  ///
  /// In en, this message translates to:
  /// **'Right twin-tail'**
  String get ipPartTwinTailR;

  /// No description provided for @ipPartBody.
  ///
  /// In en, this message translates to:
  /// **'Body / outfit'**
  String get ipPartBody;

  /// No description provided for @ipPartHeadBase.
  ///
  /// In en, this message translates to:
  /// **'Head base'**
  String get ipPartHeadBase;

  /// No description provided for @ipPartEyeL.
  ///
  /// In en, this message translates to:
  /// **'Left eye'**
  String get ipPartEyeL;

  /// No description provided for @ipPartEyeR.
  ///
  /// In en, this message translates to:
  /// **'Right eye'**
  String get ipPartEyeR;

  /// No description provided for @ipPartEyeClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed eyes'**
  String get ipPartEyeClosed;

  /// No description provided for @ipPartEyebrows.
  ///
  /// In en, this message translates to:
  /// **'Eyebrows'**
  String get ipPartEyebrows;

  /// No description provided for @ipPartMouth.
  ///
  /// In en, this message translates to:
  /// **'Mouth (closed)'**
  String get ipPartMouth;

  /// No description provided for @ipPartMouthOpen.
  ///
  /// In en, this message translates to:
  /// **'Mouth (open)'**
  String get ipPartMouthOpen;

  /// No description provided for @ipPartFrontHair.
  ///
  /// In en, this message translates to:
  /// **'Front hair'**
  String get ipPartFrontHair;

  /// No description provided for @ipToggleLayerVisibility.
  ///
  /// In en, this message translates to:
  /// **'Toggle layer visibility'**
  String get ipToggleLayerVisibility;

  /// No description provided for @ipQualityWarning.
  ///
  /// In en, this message translates to:
  /// **'Quality warning'**
  String get ipQualityWarning;

  /// No description provided for @ipQualityPassed.
  ///
  /// In en, this message translates to:
  /// **'Quality checks passed'**
  String get ipQualityPassed;

  /// No description provided for @ipQualityInteriorHole.
  ///
  /// In en, this message translates to:
  /// **'Enclosed transparent hole detected (~{percent}% of layer area).'**
  String ipQualityInteriorHole(int percent);

  /// No description provided for @ipQualityAlignmentMismatch.
  ///
  /// In en, this message translates to:
  /// **'Visible pixels diverge from the source (RGB MAE {mae}).'**
  String ipQualityAlignmentMismatch(int mae);

  /// No description provided for @ipQualityAlignmentOutside.
  ///
  /// In en, this message translates to:
  /// **'Visible pixels fall mostly outside the source character silhouette.'**
  String get ipQualityAlignmentOutside;

  /// No description provided for @ipQualityPositionDrift.
  ///
  /// In en, this message translates to:
  /// **'Part position drifted away from the expected facial region.'**
  String get ipQualityPositionDrift;

  /// No description provided for @ipQualityLowCoverage.
  ///
  /// In en, this message translates to:
  /// **'Composite layers cover only {percent}% of the character silhouette.'**
  String ipQualityLowCoverage(int percent);

  /// No description provided for @ipGuidedRetry.
  ///
  /// In en, this message translates to:
  /// **'Guided retry'**
  String get ipGuidedRetry;

  /// No description provided for @ipVisionModel.
  ///
  /// In en, this message translates to:
  /// **'Analysis model (optional)'**
  String get ipVisionModel;

  /// No description provided for @ipNoVisionModel.
  ///
  /// In en, this message translates to:
  /// **'No multimodal chat model'**
  String get ipNoVisionModel;

  /// No description provided for @ipAnalyzeCharacter.
  ///
  /// In en, this message translates to:
  /// **'Detect features & landmarks'**
  String get ipAnalyzeCharacter;

  /// No description provided for @ipAnalyzingCharacter.
  ///
  /// In en, this message translates to:
  /// **'Analyzing character…'**
  String get ipAnalyzingCharacter;

  /// No description provided for @ipLandmarksDetected.
  ///
  /// In en, this message translates to:
  /// **'Landmarks detected; facial position QA enabled.'**
  String get ipLandmarksDetected;

  /// No description provided for @ipAnalysisFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not parse landmarks; using default bust coordinates.'**
  String get ipAnalysisFallback;

  /// No description provided for @ipExportKomaRigBundle.
  ///
  /// In en, this message translates to:
  /// **'Export KomaRig bundle'**
  String get ipExportKomaRigBundle;

  /// No description provided for @ipExportBundleSuccess.
  ///
  /// In en, this message translates to:
  /// **'Exported {count} parts and rig.model.json.'**
  String ipExportBundleSuccess(int count);

  /// No description provided for @ipOpenLayerCanvas.
  ///
  /// In en, this message translates to:
  /// **'Layer canvas'**
  String get ipOpenLayerCanvas;

  /// No description provided for @ipConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrency'**
  String get ipConcurrency;

  /// No description provided for @ipRequestCountConcurrentHint.
  ///
  /// In en, this message translates to:
  /// **'Will send {count} model requests (up to {concurrency} in parallel).'**
  String ipRequestCountConcurrentHint(int count, int concurrency);

  /// No description provided for @ipRequestCountHint.
  ///
  /// In en, this message translates to:
  /// **'Will send {count} model requests sequentially.'**
  String ipRequestCountHint(int count);

  /// No description provided for @workflow.
  ///
  /// In en, this message translates to:
  /// **'Workflow'**
  String get workflow;

  /// No description provided for @workflowUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get workflowUnsaved;

  /// No description provided for @workflowSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get workflowSave;

  /// No description provided for @workflowSaved.
  ///
  /// In en, this message translates to:
  /// **'Workflow saved'**
  String get workflowSaved;

  /// No description provided for @workflowRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get workflowRun;

  /// No description provided for @workflowForceRerun.
  ///
  /// In en, this message translates to:
  /// **'Force Full Rerun'**
  String get workflowForceRerun;

  /// No description provided for @workflowCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get workflowCancel;

  /// No description provided for @workflowContinue.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Continue'**
  String get workflowContinue;

  /// No description provided for @workflowResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get workflowResume;

  /// No description provided for @workflowRetryNode.
  ///
  /// In en, this message translates to:
  /// **'Retry Node'**
  String get workflowRetryNode;

  /// No description provided for @workflowRunNodeOnly.
  ///
  /// In en, this message translates to:
  /// **'Run Only This Node'**
  String get workflowRunNodeOnly;

  /// No description provided for @workflowRunDownstream.
  ///
  /// In en, this message translates to:
  /// **'Run Downstream'**
  String get workflowRunDownstream;

  /// No description provided for @workflowDeleteNode.
  ///
  /// In en, this message translates to:
  /// **'Delete Node'**
  String get workflowDeleteNode;

  /// No description provided for @workflowDeleteEdge.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get workflowDeleteEdge;

  /// No description provided for @workflowAutoLayout.
  ///
  /// In en, this message translates to:
  /// **'Auto Layout'**
  String get workflowAutoLayout;

  /// No description provided for @workflowFitView.
  ///
  /// In en, this message translates to:
  /// **'Fit View'**
  String get workflowFitView;

  /// No description provided for @workflowMinimap.
  ///
  /// In en, this message translates to:
  /// **'Minimap'**
  String get workflowMinimap;

  /// No description provided for @workflowUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get workflowUndo;

  /// No description provided for @workflowRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get workflowRedo;

  /// No description provided for @workflowExportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get workflowExportJson;

  /// No description provided for @workflowImportJson.
  ///
  /// In en, this message translates to:
  /// **'Import JSON'**
  String get workflowImportJson;

  /// No description provided for @workflowExportedNotice.
  ///
  /// In en, this message translates to:
  /// **'Sanitized workflow JSON copied to clipboard'**
  String get workflowExportedNotice;

  /// No description provided for @workflowImportedNotice.
  ///
  /// In en, this message translates to:
  /// **'Workflow imported'**
  String get workflowImportedNotice;

  /// No description provided for @workflowImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import workflow: {error}'**
  String workflowImportFailed(String error);

  /// No description provided for @workflowTabNodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get workflowTabNodes;

  /// No description provided for @workflowTabAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get workflowTabAssets;

  /// No description provided for @workflowTabTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get workflowTabTemplates;

  /// No description provided for @workflowSavedWorkflows.
  ///
  /// In en, this message translates to:
  /// **'Saved Workflows'**
  String get workflowSavedWorkflows;

  /// No description provided for @workflowNewFromTemplate.
  ///
  /// In en, this message translates to:
  /// **'New from Template'**
  String get workflowNewFromTemplate;

  /// No description provided for @workflowTemplateCosplay.
  ///
  /// In en, this message translates to:
  /// **'Cosplay Dual Synthesis'**
  String get workflowTemplateCosplay;

  /// No description provided for @workflowTemplateCosplayDesc.
  ///
  /// In en, this message translates to:
  /// **'Portrait + costume refs -> LLM review -> dual image models -> compare.'**
  String get workflowTemplateCosplayDesc;

  /// No description provided for @workflowTemplateBenchmark.
  ///
  /// In en, this message translates to:
  /// **'Multi-Model Benchmark'**
  String get workflowTemplateBenchmark;

  /// No description provided for @workflowTemplateBenchmarkDesc.
  ///
  /// In en, this message translates to:
  /// **'One instruction -> LLM prompt -> parallel model comparison.'**
  String get workflowTemplateBenchmarkDesc;

  /// No description provided for @workflowTemplateBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank Workflow'**
  String get workflowTemplateBlank;

  /// No description provided for @workflowTemplateBlankDesc.
  ///
  /// In en, this message translates to:
  /// **'Start from an empty DAG canvas.'**
  String get workflowTemplateBlankDesc;

  /// No description provided for @workflowEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Nodes Yet'**
  String get workflowEmptyTitle;

  /// No description provided for @workflowEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Add nodes from the palette or load a starter template.'**
  String get workflowEmptyDesc;

  /// No description provided for @workflowNodeImageInput.
  ///
  /// In en, this message translates to:
  /// **'Image Input'**
  String get workflowNodeImageInput;

  /// No description provided for @workflowNodeTextInput.
  ///
  /// In en, this message translates to:
  /// **'Text Input'**
  String get workflowNodeTextInput;

  /// No description provided for @workflowNodeLlmPrompt.
  ///
  /// In en, this message translates to:
  /// **'LLM Prompt'**
  String get workflowNodeLlmPrompt;

  /// No description provided for @workflowNodeImageGenerate.
  ///
  /// In en, this message translates to:
  /// **'Image Generate'**
  String get workflowNodeImageGenerate;

  /// No description provided for @workflowNodeOutputPreview.
  ///
  /// In en, this message translates to:
  /// **'Output Preview'**
  String get workflowNodeOutputPreview;

  /// No description provided for @workflowPortImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get workflowPortImage;

  /// No description provided for @workflowPortImageList.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get workflowPortImageList;

  /// No description provided for @workflowPortText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get workflowPortText;

  /// No description provided for @workflowPortVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get workflowPortVideo;

  /// No description provided for @workflowPortAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get workflowPortAudio;

  /// No description provided for @workflowPortIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Port types are incompatible'**
  String get workflowPortIncompatible;

  /// No description provided for @workflowPortCycleError.
  ///
  /// In en, this message translates to:
  /// **'Cyclic connection is not allowed'**
  String get workflowPortCycleError;

  /// No description provided for @workflowPortConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get workflowPortConnected;

  /// No description provided for @workflowBindUpstream.
  ///
  /// In en, this message translates to:
  /// **'Add Upstream Input'**
  String get workflowBindUpstream;

  /// No description provided for @workflowNoUpstreamCandidates.
  ///
  /// In en, this message translates to:
  /// **'No compatible upstream nodes'**
  String get workflowNoUpstreamCandidates;

  /// No description provided for @workflowUpstreamBindings.
  ///
  /// In en, this message translates to:
  /// **'Upstream Bindings'**
  String get workflowUpstreamBindings;

  /// No description provided for @workflowStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get workflowStatusIdle;

  /// No description provided for @workflowStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get workflowStatusQueued;

  /// No description provided for @workflowStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get workflowStatusRunning;

  /// No description provided for @workflowStatusPausedForReview.
  ///
  /// In en, this message translates to:
  /// **'Review Needed'**
  String get workflowStatusPausedForReview;

  /// No description provided for @workflowStatusCached.
  ///
  /// In en, this message translates to:
  /// **'Cached · 0ms'**
  String get workflowStatusCached;

  /// No description provided for @workflowStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get workflowStatusCompleted;

  /// No description provided for @workflowStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get workflowStatusFailed;

  /// No description provided for @workflowStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get workflowStatusCancelled;

  /// No description provided for @workflowDirtyBadge.
  ///
  /// In en, this message translates to:
  /// **'Outdated'**
  String get workflowDirtyBadge;

  /// No description provided for @workflowPickImage.
  ///
  /// In en, this message translates to:
  /// **'Pick Image'**
  String get workflowPickImage;

  /// No description provided for @workflowUseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery Assets'**
  String get workflowUseFromGallery;

  /// No description provided for @workflowRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role Tag'**
  String get workflowRoleLabel;

  /// No description provided for @workflowRoleCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get workflowRoleCharacter;

  /// No description provided for @workflowRoleCostume.
  ///
  /// In en, this message translates to:
  /// **'Costume / Scene'**
  String get workflowRoleCostume;

  /// No description provided for @workflowInstruction.
  ///
  /// In en, this message translates to:
  /// **'Instruction'**
  String get workflowInstruction;

  /// No description provided for @workflowLoadFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Load from Prompt Library'**
  String get workflowLoadFromLibrary;

  /// No description provided for @workflowLlmMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get workflowLlmMode;

  /// No description provided for @workflowLlmModeDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get workflowLlmModeDirect;

  /// No description provided for @workflowLlmModeAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get workflowLlmModeAgent;

  /// No description provided for @workflowSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System Prompt'**
  String get workflowSystemPrompt;

  /// No description provided for @workflowUseKnowledgeBase.
  ///
  /// In en, this message translates to:
  /// **'Use Knowledge Base'**
  String get workflowUseKnowledgeBase;

  /// No description provided for @workflowPauseForReview.
  ///
  /// In en, this message translates to:
  /// **'Pause for Review'**
  String get workflowPauseForReview;

  /// No description provided for @workflowPauseBanner.
  ///
  /// In en, this message translates to:
  /// **'Paused for review before downstream generation.'**
  String get workflowPauseBanner;

  /// No description provided for @workflowLockOverride.
  ///
  /// In en, this message translates to:
  /// **'Lock Manual Override'**
  String get workflowLockOverride;

  /// No description provided for @workflowGeneratedPrompt.
  ///
  /// In en, this message translates to:
  /// **'Generated Prompt'**
  String get workflowGeneratedPrompt;

  /// No description provided for @workflowModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get workflowModel;

  /// No description provided for @workflowNoModelsHint.
  ///
  /// In en, this message translates to:
  /// **'No compatible models configured.'**
  String get workflowNoModelsHint;

  /// No description provided for @workflowGoToModels.
  ///
  /// In en, this message translates to:
  /// **'Open Models'**
  String get workflowGoToModels;

  /// No description provided for @workflowStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get workflowStreaming;

  /// No description provided for @workflowAlias.
  ///
  /// In en, this message translates to:
  /// **'Label Alias'**
  String get workflowAlias;

  /// No description provided for @workflowAutoSaveGallery.
  ///
  /// In en, this message translates to:
  /// **'Send Results to Gallery'**
  String get workflowAutoSaveGallery;

  /// No description provided for @workflowCompareSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Compare in Workbench'**
  String get workflowCompareSideBySide;

  /// No description provided for @workflowOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open Folder'**
  String get workflowOpenFolder;

  /// No description provided for @workflowPreviewResult.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get workflowPreviewResult;

  /// No description provided for @workflowOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get workflowOverview;

  /// No description provided for @workflowValidation.
  ///
  /// In en, this message translates to:
  /// **'Validation'**
  String get workflowValidation;

  /// No description provided for @workflowValidationOk.
  ///
  /// In en, this message translates to:
  /// **'Graph ready to run'**
  String get workflowValidationOk;

  /// No description provided for @workflowValidationCount.
  ///
  /// In en, this message translates to:
  /// **'{count} issue(s)'**
  String workflowValidationCount(int count);

  /// No description provided for @workflowRunHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent Runs'**
  String get workflowRunHistory;

  /// No description provided for @workflowNoRunsYet.
  ///
  /// In en, this message translates to:
  /// **'No runs yet.'**
  String get workflowNoRunsYet;

  /// No description provided for @workflowNodesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} nodes'**
  String workflowNodesCount(int count);

  /// No description provided for @workflowEdgesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} links'**
  String workflowEdgesCount(int count);

  /// No description provided for @workflowPipelineView.
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get workflowPipelineView;

  /// No description provided for @workflowCanvasView.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get workflowCanvasView;

  /// No description provided for @workflowWaveLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {step}'**
  String workflowWaveLabel(int step);

  /// No description provided for @workflowNodeTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get workflowNodeTitleLabel;

  /// No description provided for @workflowNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Workflow Name'**
  String get workflowNameLabel;

  /// No description provided for @workflowDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete workflow?'**
  String get workflowDeleteConfirmTitle;

  /// No description provided for @workflowDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the workflow and its run history.'**
  String get workflowDeleteConfirmBody;

  /// No description provided for @workflowIssueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Workflow has no nodes.'**
  String get workflowIssueEmpty;

  /// No description provided for @workflowIssueCycle.
  ///
  /// In en, this message translates to:
  /// **'Cycle detected in graph.'**
  String get workflowIssueCycle;

  /// No description provided for @workflowIssueDangling.
  ///
  /// In en, this message translates to:
  /// **'Broken link detected.'**
  String get workflowIssueDangling;

  /// No description provided for @workflowIssueIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Incompatible port types.'**
  String get workflowIssueIncompatible;

  /// No description provided for @workflowIssueMissingPort.
  ///
  /// In en, this message translates to:
  /// **'Required input port is missing.'**
  String get workflowIssueMissingPort;

  /// No description provided for @workflowIssueMissingImage.
  ///
  /// In en, this message translates to:
  /// **'No image selected yet.'**
  String get workflowIssueMissingImage;

  /// No description provided for @workflowIssueMissingText.
  ///
  /// In en, this message translates to:
  /// **'No instruction text yet.'**
  String get workflowIssueMissingText;

  /// No description provided for @workflowIssueMissingModel.
  ///
  /// In en, this message translates to:
  /// **'Model not configured.'**
  String get workflowIssueMissingModel;

  /// No description provided for @workflowIssueMissingChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel not found.'**
  String get workflowIssueMissingChannel;

  /// No description provided for @workflowIssueMissingRoute.
  ///
  /// In en, this message translates to:
  /// **'Route unavailable.'**
  String get workflowIssueMissingRoute;

  /// No description provided for @workflowPausedForReview.
  ///
  /// In en, this message translates to:
  /// **'Review needed'**
  String get workflowPausedForReview;

  /// No description provided for @workflowOpenInCanvas.
  ///
  /// In en, this message translates to:
  /// **'Open in Workflow'**
  String get workflowOpenInCanvas;

  /// No description provided for @workflowNodesProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} nodes'**
  String workflowNodesProgress(int done, int total);

  /// No description provided for @workflowDefaultCosplayInstruction.
  ///
  /// In en, this message translates to:
  /// **'Blend the character portrait from Image 1 into the costume and lighting of Image 2 while keeping facial identity, natural skin texture, and authentic fabric detail.'**
  String get workflowDefaultCosplayInstruction;

  /// No description provided for @workflowDefaultBenchmarkInstruction.
  ///
  /// In en, this message translates to:
  /// **'A cinematic portrait in warm golden-hour lighting with shallow depth of field and natural film grain.'**
  String get workflowDefaultBenchmarkInstruction;

  /// No description provided for @workflowNodeImageMux.
  ///
  /// In en, this message translates to:
  /// **'Image Organizer'**
  String get workflowNodeImageMux;

  /// No description provided for @workflowNodeImageProcess.
  ///
  /// In en, this message translates to:
  /// **'Image Process'**
  String get workflowNodeImageProcess;

  /// No description provided for @workflowTemplateCosplayProcess.
  ///
  /// In en, this message translates to:
  /// **'Cosplay Synthesis + Cutout'**
  String get workflowTemplateCosplayProcess;

  /// No description provided for @workflowTemplateCosplayProcessDesc.
  ///
  /// In en, this message translates to:
  /// **'Organizer -> LLM review -> generate -> cutout/upscale -> compare.'**
  String get workflowTemplateCosplayProcessDesc;

  /// No description provided for @workflowMuxRoleNotes.
  ///
  /// In en, this message translates to:
  /// **'Role Notes'**
  String get workflowMuxRoleNotes;

  /// No description provided for @workflowMuxRoleNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Character / Costume'**
  String get workflowMuxRoleNoteHint;

  /// No description provided for @workflowMuxEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Connect one or more images to organize order and roles.'**
  String get workflowMuxEmptyHint;

  /// No description provided for @workflowMuxImagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} images'**
  String workflowMuxImagesCount(int count);

  /// No description provided for @workflowProcessOperation.
  ///
  /// In en, this message translates to:
  /// **'Operation'**
  String get workflowProcessOperation;

  /// No description provided for @workflowProcessOpCutout.
  ///
  /// In en, this message translates to:
  /// **'Cutout'**
  String get workflowProcessOpCutout;

  /// No description provided for @workflowProcessOpUpscale.
  ///
  /// In en, this message translates to:
  /// **'Upscale'**
  String get workflowProcessOpUpscale;

  /// No description provided for @workflowProcessOpSegment.
  ///
  /// In en, this message translates to:
  /// **'Segment'**
  String get workflowProcessOpSegment;

  /// No description provided for @workflowProcessOpLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get workflowProcessOpLayers;

  /// No description provided for @workflowProcessSize.
  ///
  /// In en, this message translates to:
  /// **'Output Size'**
  String get workflowProcessSize;

  /// No description provided for @workflowProcessSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject (Optional)'**
  String get workflowProcessSubject;

  /// No description provided for @workflowProcessSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. the character'**
  String get workflowProcessSubjectHint;

  /// No description provided for @workflowProcessSubjects.
  ///
  /// In en, this message translates to:
  /// **'Subjects (one per line)'**
  String get workflowProcessSubjects;

  /// No description provided for @workflowProcessSubjectsHint.
  ///
  /// In en, this message translates to:
  /// **'2-8 for segment, 3-6 for NB3 layers'**
  String get workflowProcessSubjectsHint;

  /// No description provided for @workflowProcessCorrection.
  ///
  /// In en, this message translates to:
  /// **'Refinement (Optional)'**
  String get workflowProcessCorrection;

  /// No description provided for @workflowProcessCorrectionHint.
  ///
  /// In en, this message translates to:
  /// **'Extra guidance for edges or lighting'**
  String get workflowProcessCorrectionHint;

  /// No description provided for @workflowOpenLayerCanvas.
  ///
  /// In en, this message translates to:
  /// **'Open in Layer Canvas'**
  String get workflowOpenLayerCanvas;

  /// No description provided for @workflowNoProcessModelsHint.
  ///
  /// In en, this message translates to:
  /// **'No model supports this operation on the current route.'**
  String get workflowNoProcessModelsHint;

  /// No description provided for @workflowIssueUnsupportedOperation.
  ///
  /// In en, this message translates to:
  /// **'Selected model does not support this operation.'**
  String get workflowIssueUnsupportedOperation;

  /// No description provided for @workflowIssueInvalidProcessSubjects.
  ///
  /// In en, this message translates to:
  /// **'Check subject count (segment: 2-8, NB3 layers: 3-6).'**
  String get workflowIssueInvalidProcessSubjects;

  /// No description provided for @workflowBatchTab.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get workflowBatchTab;

  /// No description provided for @workflowBatchVariables.
  ///
  /// In en, this message translates to:
  /// **'Variable Nodes'**
  String get workflowBatchVariables;

  /// No description provided for @workflowBatchNoVariableNodes.
  ///
  /// In en, this message translates to:
  /// **'Add an Image Input or Text Input node first.'**
  String get workflowBatchNoVariableNodes;

  /// No description provided for @workflowBatchAddRow.
  ///
  /// In en, this message translates to:
  /// **'Add Row'**
  String get workflowBatchAddRow;

  /// No description provided for @workflowBatchAddImages.
  ///
  /// In en, this message translates to:
  /// **'Add Images'**
  String get workflowBatchAddImages;

  /// No description provided for @workflowBatchRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Row Label'**
  String get workflowBatchRowLabel;

  /// No description provided for @workflowBatchSkipPause.
  ///
  /// In en, this message translates to:
  /// **'Auto-continue LLM review in batch'**
  String get workflowBatchSkipPause;

  /// No description provided for @workflowBatchRunCount.
  ///
  /// In en, this message translates to:
  /// **'Run Batch ({count})'**
  String workflowBatchRunCount(int count);

  /// No description provided for @workflowBatchEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add variable rows to run this workflow across multiple costumes or prompts.'**
  String get workflowBatchEmptyHint;

  /// No description provided for @workflowBatchProgress.
  ///
  /// In en, this message translates to:
  /// **'Batch {done}/{total}'**
  String workflowBatchProgress(int done, int total);

  /// No description provided for @workflowBatchResults.
  ///
  /// In en, this message translates to:
  /// **'Batch Results'**
  String get workflowBatchResults;

  /// No description provided for @workflowBatchRowFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get workflowBatchRowFailed;

  /// No description provided for @workflowBatchUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use node default'**
  String get workflowBatchUseDefault;

  /// No description provided for @workflowRunStatusPartialFailed.
  ///
  /// In en, this message translates to:
  /// **'Partial Failed'**
  String get workflowRunStatusPartialFailed;

  /// No description provided for @workflowIssueDuplicateNodeId.
  ///
  /// In en, this message translates to:
  /// **'Duplicate node ID detected.'**
  String get workflowIssueDuplicateNodeId;

  /// No description provided for @workflowZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom In'**
  String get workflowZoomIn;

  /// No description provided for @workflowZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom Out'**
  String get workflowZoomOut;

  /// No description provided for @workflowAssetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No gallery assets yet.'**
  String get workflowAssetsEmpty;

  /// No description provided for @workflowSwitchWorkflow.
  ///
  /// In en, this message translates to:
  /// **'Switch Workflow'**
  String get workflowSwitchWorkflow;

  /// No description provided for @workflowNew.
  ///
  /// In en, this message translates to:
  /// **'New Workflow'**
  String get workflowNew;

  /// No description provided for @workflowNewBlank.
  ///
  /// In en, this message translates to:
  /// **'New Blank Workflow'**
  String get workflowNewBlank;

  /// No description provided for @workflowRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get workflowRename;

  /// No description provided for @workflowRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Workflow'**
  String get workflowRenameTitle;

  /// No description provided for @workflowRenameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter workflow name'**
  String get workflowRenameHint;

  /// No description provided for @workflowRenamed.
  ///
  /// In en, this message translates to:
  /// **'Workflow renamed'**
  String get workflowRenamed;

  /// No description provided for @workflowDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get workflowDuplicate;

  /// No description provided for @workflowDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Workflow duplicated'**
  String get workflowDuplicated;

  /// No description provided for @workflowCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (Copy)'**
  String workflowCopyName(String name);

  /// No description provided for @workflowSavedState.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get workflowSavedState;

  /// No description provided for @workflowDeleteCurrent.
  ///
  /// In en, this message translates to:
  /// **'Delete Workflow'**
  String get workflowDeleteCurrent;

  /// No description provided for @workflowDeleted.
  ///
  /// In en, this message translates to:
  /// **'Workflow deleted'**
  String get workflowDeleted;

  /// No description provided for @workflowDeletedResetBlank.
  ///
  /// In en, this message translates to:
  /// **'Deleted last workflow; created a blank workflow'**
  String get workflowDeletedResetBlank;

  /// No description provided for @workflowToggleLeftPanel.
  ///
  /// In en, this message translates to:
  /// **'Toggle Palette'**
  String get workflowToggleLeftPanel;

  /// No description provided for @workflowToggleRightPanel.
  ///
  /// In en, this message translates to:
  /// **'Toggle Inspector'**
  String get workflowToggleRightPanel;

  /// No description provided for @workflowDeleteConfirmNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" and its run history?'**
  String workflowDeleteConfirmNamed(String name);

  /// No description provided for @workflowPickFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get workflowPickFromGallery;

  /// No description provided for @workflowPickFromFiles.
  ///
  /// In en, this message translates to:
  /// **'From Files…'**
  String get workflowPickFromFiles;

  /// No description provided for @workflowGalleryPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Image from Gallery'**
  String get workflowGalleryPickerTitle;

  /// No description provided for @workflowGalleryPickerMultiTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Images from Gallery'**
  String get workflowGalleryPickerMultiTitle;

  /// No description provided for @workflowGallerySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter by file or folder name…'**
  String get workflowGallerySearchHint;

  /// No description provided for @workflowGallerySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String workflowGallerySelectedCount(int count);

  /// No description provided for @workflowGalleryUseSelected.
  ///
  /// In en, this message translates to:
  /// **'Use Image'**
  String get workflowGalleryUseSelected;

  /// No description provided for @workflowGalleryAddSelected.
  ///
  /// In en, this message translates to:
  /// **'Add {count} Images'**
  String workflowGalleryAddSelected(int count);

  /// No description provided for @workflowGalleryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No images in this view. Switch tabs, add a source folder, or import from files.'**
  String get workflowGalleryEmptyHint;

  /// No description provided for @workflowClearImage.
  ///
  /// In en, this message translates to:
  /// **'Clear Image'**
  String get workflowClearImage;

  /// No description provided for @workflowInspectorNodeSettings.
  ///
  /// In en, this message translates to:
  /// **'Node Settings'**
  String get workflowInspectorNodeSettings;

  /// No description provided for @workflowInspectorActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get workflowInspectorActions;

  /// No description provided for @workflowInspectorReviewSection.
  ///
  /// In en, this message translates to:
  /// **'Prompt Review'**
  String get workflowInspectorReviewSection;

  /// No description provided for @workflowInspectorOutputSection.
  ///
  /// In en, this message translates to:
  /// **'Output Results'**
  String get workflowInspectorOutputSection;

  /// No description provided for @workflowBatchRowsSection.
  ///
  /// In en, this message translates to:
  /// **'Batch Rows'**
  String get workflowBatchRowsSection;

  /// No description provided for @workflowNodeEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get workflowNodeEnabled;

  /// No description provided for @workflowEnableNode.
  ///
  /// In en, this message translates to:
  /// **'Enable Node'**
  String get workflowEnableNode;

  /// No description provided for @workflowDisableNode.
  ///
  /// In en, this message translates to:
  /// **'Disable Node'**
  String get workflowDisableNode;

  /// No description provided for @workflowStatusDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get workflowStatusDisabled;

  /// No description provided for @workflowStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get workflowStatusSkipped;

  /// No description provided for @workflowDisabledDownstreamHint.
  ///
  /// In en, this message translates to:
  /// **'This node is disabled. Downstream nodes that depend on it will be skipped.'**
  String get workflowDisabledDownstreamHint;

  /// No description provided for @workflowUpstreamDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Skipped because an upstream node is disabled.'**
  String get workflowUpstreamDisabledHint;

  /// No description provided for @workflowIssueAllNodesDisabled.
  ///
  /// In en, this message translates to:
  /// **'All nodes are disabled.'**
  String get workflowIssueAllNodesDisabled;

  /// No description provided for @workflowNodePromptMerge.
  ///
  /// In en, this message translates to:
  /// **'Prompt Merge'**
  String get workflowNodePromptMerge;

  /// No description provided for @workflowPortPromptA.
  ///
  /// In en, this message translates to:
  /// **'Prompt A'**
  String get workflowPortPromptA;

  /// No description provided for @workflowPortPromptB.
  ///
  /// In en, this message translates to:
  /// **'Prompt B'**
  String get workflowPortPromptB;

  /// No description provided for @workflowPromptMergeSeparator.
  ///
  /// In en, this message translates to:
  /// **'Separator'**
  String get workflowPromptMergeSeparator;

  /// No description provided for @workflowPromptMergeSepDoubleNewline.
  ///
  /// In en, this message translates to:
  /// **'Blank line (\\n\\n)'**
  String get workflowPromptMergeSepDoubleNewline;

  /// No description provided for @workflowPromptMergeSepNewline.
  ///
  /// In en, this message translates to:
  /// **'New line (\\n)'**
  String get workflowPromptMergeSepNewline;

  /// No description provided for @workflowPromptMergeSepComma.
  ///
  /// In en, this message translates to:
  /// **'Comma (, )'**
  String get workflowPromptMergeSepComma;

  /// No description provided for @workflowPromptMergeSepSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get workflowPromptMergeSepSpace;

  /// No description provided for @workflowPromptMergeSepCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get workflowPromptMergeSepCustom;

  /// No description provided for @workflowPromptMergeCustomSepLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom Separator'**
  String get workflowPromptMergeCustomSepLabel;

  /// No description provided for @workflowPromptMergeCustomSepHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. \" | \" or \"; \"'**
  String get workflowPromptMergeCustomSepHint;

  /// No description provided for @workflowPromptMergeFallbackA.
  ///
  /// In en, this message translates to:
  /// **'Fallback Prompt A'**
  String get workflowPromptMergeFallbackA;

  /// No description provided for @workflowPromptMergeFallbackB.
  ///
  /// In en, this message translates to:
  /// **'Fallback Prompt B'**
  String get workflowPromptMergeFallbackB;

  /// No description provided for @workflowPromptMergeHint.
  ///
  /// In en, this message translates to:
  /// **'Connect Prompt A and/or Prompt B to merge them into one text output.'**
  String get workflowPromptMergeHint;

  /// No description provided for @workflowPromptMergePreview.
  ///
  /// In en, this message translates to:
  /// **'Merged Output'**
  String get workflowPromptMergePreview;

  /// No description provided for @workflowNodeGroupInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get workflowNodeGroupInput;

  /// No description provided for @workflowNodeGroupPrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get workflowNodeGroupPrompt;

  /// No description provided for @workflowNodeGroupImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get workflowNodeGroupImage;

  /// No description provided for @workflowNodeGroupOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get workflowNodeGroupOutput;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
