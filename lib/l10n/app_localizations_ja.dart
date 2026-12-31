// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get fileBrowser => 'ファイルブラウザ';

  @override
  String get rename => '名前を変更';

  @override
  String get renameFile => 'ファイル名を変更';

  @override
  String get newFilename => '新しいファイル名';

  @override
  String get renameSuccess => '名前の変更に成功しました';

  @override
  String renameFailed(String error) {
    return '名前の変更に失敗しました: $error';
  }

  @override
  String get renameHintKeys => 'Enter で確定 · Esc でキャンセル';

  @override
  String get renameExtensionLocked => '拡張子';

  @override
  String get renameExtensionUnlock => 'ロックを解除して拡張子を編集';

  @override
  String get renameExtensionRelock => '拡張子をロック';

  @override
  String renameConflict(String name) {
    return '$name はこのフォルダーに既にあります';
  }

  @override
  String renameTooLong(int max) {
    return '名前が $max 文字を超えています';
  }

  @override
  String get fileAlreadyExists => 'この名前のファイルは既に存在します';

  @override
  String get noFilesFound => 'ファイルが見つかりません';

  @override
  String get sortBy => '並べ替え';

  @override
  String get sortName => '名前';

  @override
  String get sortDate => '更新日';

  @override
  String get sortType => 'ファイルの種類';

  @override
  String get sortAsc => '昇順';

  @override
  String get sortDesc => '降順';

  @override
  String get catAll => 'すべて';

  @override
  String get catImages => '画像';

  @override
  String get catVideos => '動画';

  @override
  String get catAudio => '音声';

  @override
  String get catText => 'テキスト';

  @override
  String get catOthers => 'その他';

  @override
  String get openWithSystemDefault => 'システムのデフォルトで開く';

  @override
  String get aiBatchRename => 'AI一括名前変更';

  @override
  String get generateSuggestions => '提案を生成';

  @override
  String get searchFilesHint => 'ファイル名を検索…';

  @override
  String get deselectAllDirectories => 'すべてのディレクトリ選択を解除';

  @override
  String get aiRenameInstructionsHint => '例：元の拡張子を保持、ピンインに変換…';

  @override
  String get noTemplateSelected => 'テンプレート未選択';

  @override
  String get selectTemplateFirst => '先に名前変更テンプレートを選択してください。';

  @override
  String get addToSelection => '選択に追加';

  @override
  String get removeFromSelection => '選択から削除';

  @override
  String imagesSelected(int count) {
    return '$count個選択済み';
  }

  @override
  String get featureLimitedOnMobile => 'モバイルでは機能が制限されています';

  @override
  String get fileBrowserDesktopOnlyDesc => 'OSのサンドボックス制限により、高度なファイルブラウザと一括名前変更機能はデスクトップ版のみで使用できます。';

  @override
  String get fileBrowseriOSHint => '生成した画像の管理には、システムの「ファイル」アプリをご使用ください。';

  @override
  String get fileBrowserAndroidHint => 'ファイルの整理には、デバイスのファイルマネージャーをご使用ください。';

  @override
  String get stagingArea => 'ステージング';

  @override
  String get addToStaging => 'ステージングに追加';

  @override
  String get removeFromStaging => 'ステージングから削除';

  @override
  String get stagedBadge => 'ステージ済み';

  @override
  String get clearStaging => 'クリア';

  @override
  String get stagingEmptyTitle => 'ステージングは空です';

  @override
  String get stagingEmptyDesc =>
      'ファイルを選んで「ステージングに追加」を押すと、動かしたいファイルをここに控えます。印を付けるだけで、ファイルは移動しません。フォルダーの切り替え、絞り込み、アプリの再起動でも消えません。';

  @override
  String get stagingTarget => '対象フォルダー';

  @override
  String get stagingNoTarget => '未指定';

  @override
  String get stagingTargetHint =>
      '左カラムで閲覧するフォルダーにチェックを入れると、そこが対象フォルダーになります。フォルダーを右クリックして「ここへ移動 / コピー」を選ぶか、ファイルをフォルダーへドラッグすることもできます。';

  @override
  String stagingRestored(int count) {
    return '前回のセッションから $count 件を復元';
  }

  @override
  String get stagingSameAsTarget => '対象と同じ · 実行時にスキップ';

  @override
  String get stagingMissing => '見つかりません';

  @override
  String stagingClearMissing(int count) {
    return '無効な項目を削除 ($count)';
  }

  @override
  String get moveHere => 'ここへ移動';

  @override
  String get copyHere => 'ここへコピー';

  @override
  String moveCountHere(int count) {
    return '$count 件をここへ移動';
  }

  @override
  String copyCountHere(int count) {
    return '$count 件をここへコピー';
  }

  @override
  String stagingItemsCount(int count) {
    return '$count 件';
  }

  @override
  String stagingMissingCount(int count) {
    return '$count 件が無効';
  }

  @override
  String stagingAtTargetCount(int count) {
    return '$count 件は対象内（スキップ）';
  }

  @override
  String get onlyThisDirectory => 'このフォルダーのみ表示';

  @override
  String get pasteNoDestination => '先に対象フォルダーを指定してください';

  @override
  String get pasteDestinationGone => '対象フォルダーが存在しません';

  @override
  String get pasteNothingToDo => '転送するファイルがありません';

  @override
  String get conflictsTitle => '名前の衝突';

  @override
  String get conflictSkip => 'スキップ';

  @override
  String get conflictOverwrite => '上書き';

  @override
  String get conflictRename => '両方保持';

  @override
  String get conflictReasonExists => '対象フォルダーに既にあります';

  @override
  String get conflictReasonDuplicate => '別のステージング項目と同名';

  @override
  String get conflictReasonSameLocation => 'すでにこのフォルダー内';

  @override
  String get conflictReasonMissing => '元ファイルが存在しません';

  @override
  String pasteProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String get pasteCancelledTitle => '転送を中止しました';

  @override
  String pasteSucceededCount(int count) {
    return '$count 件成功';
  }

  @override
  String pasteSkippedCount(int count) {
    return '$count 件スキップ';
  }

  @override
  String pasteFailedCount(int count) {
    return '$count 件失敗';
  }

  @override
  String renameSubtitleFiles(int files, int dirs) {
    return '$files 件 · $dirs フォルダー';
  }

  @override
  String get renameSectionModel => 'モデル';

  @override
  String get renameSectionTemplate => '命名テンプレート';

  @override
  String get renameSectionInstructions => '追加指示';

  @override
  String renameBatchEstimate(int files, int size, int batches) {
    return '$files 件 · 1 バッチ $size 件 · 約 $batches バッチ';
  }

  @override
  String get renameStopGenerating => '生成を中断';

  @override
  String get renameRegenerate => '再生成';

  @override
  String get renameFilterAll => 'すべて';

  @override
  String get renameFilterConflicts => '衝突';

  @override
  String get renameFilterSkipped => 'スキップ済み';

  @override
  String get renameNextConflict => '次の衝突へ';

  @override
  String get renameEmptyTitle => 'まだ提案はありません';

  @override
  String renameEmptyDesc(int files, int batches, int size) {
    return '左でモデルと命名テンプレートを選び「提案を生成」を押します。$files 件は $size 件ずつ $batches バッチで送信され、生成中でも順に確認できます。';
  }

  @override
  String get renameGenerating => '提案を生成中';

  @override
  String renameBatchProgress(int batch, int total, int done, int files) {
    return 'バッチ $batch / $total · $done / $files 件生成';
  }

  @override
  String get renameStop => '中断';

  @override
  String renameProducedHint(int count) {
    return '$count 件生成済み · 生成完了までは確認のみ';
  }

  @override
  String renameSuggestionsCount(int count) {
    return '提案 $count 件';
  }

  @override
  String renameSkippedCount(int count) {
    return 'スキップ $count 件';
  }

  @override
  String renameConflictsPending(int count) {
    return '未解決の衝突 $count 件 · 適用されません';
  }

  @override
  String renameApplyCount(int count) {
    return '$count 件を適用';
  }

  @override
  String renameApplyShort(int count) {
    return '$count 件適用';
  }

  @override
  String get renameDuplicateBadge => '名前が重複';

  @override
  String get renameSkippedBadge => 'スキップ';

  @override
  String get renameRenamedBadge => '改名済み';

  @override
  String get renameActionSkip => 'スキップ';

  @override
  String get renameActionEdit => '名前を編集';

  @override
  String get renameActionUndo => 'スキップを取消';

  @override
  String get renameConflictAutoRename => '改名';

  @override
  String get renameOverwriteDuplicateHint =>
      'この名前はリスト内の別の行が使う予定です。ディスク上にはまだ存在しないため、上書きする対象がありません。どちらかを改名するかスキップしてください。';

  @override
  String get renameNoModelsTitle => '利用できるモデルがありません';

  @override
  String get renameNoModelsDesc =>
      '一括リネームには画像を読んで名前を作るチャットモデルが必要です。まず「モデルとチャネル」で利用可能なチャネルを設定してください。';

  @override
  String get renameGoToSettings => '設定を開く';

  @override
  String renameBatchFailedDesc(int kept, int missing) {
    return '生成済みの $kept 件は保持されます。未生成の $missing 件は個別に再試行できます';
  }

  @override
  String get renameRetryBatch => '再試行';

  @override
  String get renameEditConfig => '設定を編集';

  @override
  String get renameTemplateLabel => 'テンプレート';

  @override
  String pasteMovingCount(int count) {
    return '$count 件を移動中';
  }

  @override
  String pasteCopyingCount(int count) {
    return '$count 件をコピー中';
  }

  @override
  String pasteRoute(String from_, String to) {
    return '$from_ → $to';
  }

  @override
  String get pasteCrossVolumeTag => '別ドライブ';

  @override
  String pasteCurrentFile(String name) {
    return '$name をコピー中';
  }

  @override
  String get pasteRollbackNote => '別ドライブへの移動はコピー後に削除します。中止すると進行中のコピーは削除され、元ファイルはそのまま残ります。';

  @override
  String get pasteRunInBackground => 'バックグラウンドで実行';

  @override
  String get pasteMoveDone => '移動が完了しました';

  @override
  String get pasteCopyDone => 'コピーが完了しました';

  @override
  String pasteElapsed(int count, String time) {
    return '$count 件 · $time';
  }

  @override
  String get pasteStatSucceeded => '成功';

  @override
  String get pasteStatSkipped => 'スキップ（対象と同じ）';

  @override
  String get pasteStatFailed => '失敗';

  @override
  String get pasteRetry => '再試行';

  @override
  String pasteKeptInStaging(int kept, int moved) {
    return '失敗・スキップの $kept 件はステージングに残り、成功した $moved 件は取り除かれました。';
  }

  @override
  String get pasteExportLog => 'ログを書き出す';

  @override
  String pasteLogSaved(String path) {
    return 'ログを $path に保存しました';
  }

  @override
  String conflictsSubtitle(int count, int total, String folder) {
    return '$count / $total 件が $folder の既存名と衝突';
  }

  @override
  String get conflictsIntro => '項目ごとに選ぶか、下のチェックで残りにも同じ選択を適用します。';

  @override
  String get conflictPending => '未決定';

  @override
  String get conflictOverwriteWarning => '対象のファイルは置き換えられます。元に戻せません';

  @override
  String conflictApplyRestCount(int count) {
    return '残り $count 件にも同じ選択を適用';
  }

  @override
  String get conflictApplyAndContinue => '適用して続行';

  @override
  String get showInSystem => 'システムで表示';

  @override
  String get newSubfolder => '新しいサブフォルダー';

  @override
  String get newFolderDefaultName => '新しいフォルダー';

  @override
  String get moveFolderTo => '移動先…';

  @override
  String get rootCannotMove => 'ルートフォルダーは移動できません';

  @override
  String get deleteFolderTitle => 'フォルダーを削除しますか？';

  @override
  String get trashFolderTitle => 'ゴミ箱に移動しますか？';

  @override
  String get deleteFolderEmptyDesc => 'このフォルダーは空です。削除すると元に戻せません。';

  @override
  String get trashFolderEmptyDesc => 'このフォルダーは空です。削除後はシステムのゴミ箱から復元できます。';

  @override
  String get deleteIrreversibleNote => 'この操作は元に戻せません';

  @override
  String get trashRestorableNote => 'システムのゴミ箱から復元できます';

  @override
  String get inventorySubfolders => 'サブフォルダー';

  @override
  String get inventoryFiles => 'ファイル';

  @override
  String get inventorySize => 'サイズ';

  @override
  String get inventoryCounting => '集計中…';

  @override
  String deleteFolderCount(int count) {
    return '$count 項目を削除';
  }

  @override
  String trashFolderCount(int count) {
    return '$count 項目をゴミ箱へ';
  }

  @override
  String get trashFileTitle => 'ゴミ箱に移動しますか？';

  @override
  String trashFilesTitle(int count) {
    return '$count 件のファイルをゴミ箱に移動しますか？';
  }

  @override
  String get deleteFileTitle => '完全に削除しますか？';

  @override
  String deleteFilesTitle(int count) {
    return '$count 件のファイルを完全に削除しますか？';
  }

  @override
  String deleteFromFolders(int count) {
    return '$count 個のフォルダから';
  }

  @override
  String deleteMoreFiles(int count) {
    return '他 $count 件';
  }

  @override
  String deleteTotalSize(String size) {
    return '合計 $size';
  }

  @override
  String trashFileCount(int count) {
    return '$count 件をゴミ箱へ';
  }

  @override
  String deleteFileCount(int count) {
    return '$count 件を完全に削除';
  }

  @override
  String deleteFiles(int count) {
    return '$count 件のファイルを削除';
  }

  @override
  String fileTrashed(String name) {
    return '$name をゴミ箱に移動しました';
  }

  @override
  String filesTrashed(int count) {
    return '$count 件のファイルをゴミ箱に移動しました';
  }

  @override
  String fileDeleted(String name) {
    return '$name を削除しました';
  }

  @override
  String filesDeleted(int count) {
    return '$count 件のファイルを削除しました';
  }

  @override
  String filesDeletePartial(int done, int failed, String error) {
    return '$done 件を削除、$failed 件失敗：$error';
  }

  @override
  String get folderNameEmpty => '名前を入力してください';

  @override
  String folderNameIllegalChars(String chars) {
    return '名前に $chars は使えません';
  }

  @override
  String get folderNameReserved => 'システムの予約名です';

  @override
  String get folderNameExists => '同名のフォルダーがすでにあります';

  @override
  String get folderPathRegistered => 'このパスはすでにリストにあります';

  @override
  String get moveFolderIntoSelf => 'フォルダーを自身の中に移動することはできません';

  @override
  String get moveFolderSameParent => 'フォルダーはすでにその場所にあります';

  @override
  String get moveFolderTargetExists => '移動先に同名の項目があります';

  @override
  String dragMoveFolderHint(String name) {
    return '「$name」を移動';
  }

  @override
  String dragCopyFolderHint(String name) {
    return '「$name」をコピー';
  }

  @override
  String folderMovingTitle(String name) {
    return 'フォルダー $name を移動中';
  }

  @override
  String folderCopyingTitle(String name) {
    return 'フォルダー $name をコピー中';
  }

  @override
  String folderTransferItems(int count) {
    return '$count 項目';
  }

  @override
  String get folderMoveCrossVolumeNote => '別のドライブです。先にコピーし、すべて到着してから元を削除します。キャンセルしても失われるものはありません。';

  @override
  String get folderMoveCancelledTitle => '移動をキャンセルしました';

  @override
  String get folderCopyCancelledTitle => 'コピーをキャンセルしました';

  @override
  String folderTransferStoppedAt(int done, int total) {
    return '$done / $total 項目で停止';
  }

  @override
  String get folderMoveStatCopied => '移動先にコピー済み';

  @override
  String get folderMoveStatPending => '未開始';

  @override
  String get folderMoveStatSourceKept => '元に保持';

  @override
  String get folderMoveCancelledDesc =>
      '元のフォルダーはそのまま残っています。コピー済みのファイルは移動先に残るので、後で再度ドロップすれば同名の項目は個別に処理されます。';

  @override
  String get showDestinationInSystem => '移動先をシステムで表示';

  @override
  String get gotIt => 'OK';

  @override
  String folderCreated(String name) {
    return '$name を作成しました';
  }

  @override
  String folderRenamed(String name) {
    return '$name に名前を変更しました';
  }

  @override
  String folderDeleted(String name) {
    return '$name を削除しました';
  }

  @override
  String folderTrashed(String name) {
    return '$name をゴミ箱に移動しました';
  }

  @override
  String folderMoved(String name, String target) {
    return '$name を $target に移動しました';
  }

  @override
  String folderCopied(String name, String target) {
    return '$name を $target にコピーしました';
  }

  @override
  String folderOpFailed(String error) {
    return '操作に失敗しました: $error';
  }

  @override
  String get browserViewGrid => 'グリッド';

  @override
  String get browserViewList => 'リスト';

  @override
  String get browserSearchEscHint => 'Esc でクリア';

  @override
  String get browserNoFilesHint => '別のフィルターを試すか、検索をクリアしてください';

  @override
  String browserFoldersCount(int count) {
    return '$count 個のフォルダー';
  }

  @override
  String browserScanningCount(int count) {
    return '$count 個のファイルをスキャン中…';
  }

  @override
  String get browserDragFootnote => 'フォルダーへドラッグで移動 · Ctrl を押しながらでコピー';

  @override
  String get stagingDropHint => '左列のフォルダーにドロップしてステージに追加';

  @override
  String renameBatchFailedTitle(int batch) {
    return 'バッチ $batch が失敗しました';
  }

  @override
  String get conflictIncoming => '移動元';

  @override
  String get conflictAlreadyThere => '既存';

  @override
  String conflictUndecidedCount(int count) {
    return '未決定 $count 件';
  }

  @override
  String get browserGroupByFolder => 'フォルダーごとにグループ化';

  @override
  String get browserGroupByFolderHint => '2 つ以上のフォルダーを選択時に有効。フォルダー内で並べ替え';

  @override
  String get appTitle => 'Joycai Image AI Toolkits';

  @override
  String get save => '保存';

  @override
  String get update => '更新';

  @override
  String get cancel => 'キャンセル';

  @override
  String get close => '閉じる';

  @override
  String get minimizeWindow => '最小化';

  @override
  String get maximizeWindow => '最大化';

  @override
  String get restoreWindow => '元のサイズに戻す';

  @override
  String get closeWindow => '閉じる';

  @override
  String get expandEditor => '拡大編集';

  @override
  String get collapseEditor => '縮小';

  @override
  String get editorSplitView => '分割';

  @override
  String get editorSourceText => 'ソース';

  @override
  String get editorOriginal => '原文';

  @override
  String get editorCopyAll => 'すべてコピー';

  @override
  String get editorCopied => 'コピーしました';

  @override
  String get editorReadOnly => '読み取り専用';

  @override
  String get editorDone => '完了';

  @override
  String editorCount(int chars, int lines) {
    return '$chars 文字 · $lines 行';
  }

  @override
  String get editorKeyHint => 'Esc で縮小 · Tab でインデント';

  @override
  String get back => '戻る';

  @override
  String get next => '次へ';

  @override
  String get finish => '完了';

  @override
  String get exit => '終了';

  @override
  String get add => '追加';

  @override
  String get edit => '編集';

  @override
  String get delete => '削除';

  @override
  String get remove => '削除';

  @override
  String get clear => 'クリア';

  @override
  String get refresh => '更新';

  @override
  String get preview => 'プレビュー';

  @override
  String get share => '共有';

  @override
  String get status => 'ステータス';

  @override
  String get started => '開始';

  @override
  String get finished => '完了';

  @override
  String get config => '設定';

  @override
  String get logs => 'ログ';

  @override
  String get copy => 'コピー';

  @override
  String get copyFilename => 'ファイル名をコピー';

  @override
  String get openInFolder => 'フォルダで開く';

  @override
  String get openInPreview => 'プレビューで開く';

  @override
  String copiedToClipboard(String text) {
    return 'コピーしました: $text';
  }

  @override
  String copiedFilenames(int count) {
    return '$count件のファイル名をコピーしました';
  }

  @override
  String selectedCount(int count) {
    return '$count個選択済み';
  }

  @override
  String shareFiles(int count) {
    return '選択した$count個のアイテムを共有';
  }

  @override
  String get comingSoon => '近日公開';

  @override
  String get viewAll => 'すべて表示';

  @override
  String get white => '白';

  @override
  String get black => '黒';

  @override
  String get red => '赤';

  @override
  String get green => '緑';

  @override
  String get refine => 'リファイン';

  @override
  String get apply => '適用';

  @override
  String get metadata => 'メタデータ';

  @override
  String get filterPrompts => 'プロンプトをフィルター...';

  @override
  String shareFailed(String error) {
    return '共有に失敗しました: $error';
  }

  @override
  String get more => 'もっと見る';

  @override
  String get confirm => '確認';

  @override
  String get moreSheetDesktopOnlyNote => 'ファイルブラウザと画像ダウンローダーはデスクトップ／タブレットでのみ利用できます。';

  @override
  String get consoleIdle => 'アイドル';

  @override
  String consoleFailedCount(int count) {
    return '$count 件失敗';
  }

  @override
  String get logSearchHint => 'ログを絞り込む…';

  @override
  String get logLevelError => 'エラー';

  @override
  String get logLevelRunning => '実行';

  @override
  String get logLevelSuccess => '成功';

  @override
  String get goToSettings => '設定へ';

  @override
  String get actionImport => 'インポート';

  @override
  String get actionExport => 'エクスポート';

  @override
  String get actionOpen => '開く';

  @override
  String get actionClear => 'クリア';

  @override
  String get actionRun => '実行';

  @override
  String get actionChange => '変更';

  @override
  String get experimental => '試験的';

  @override
  String dropAtPosition(int position) {
    return '$position 番目に置く';
  }

  @override
  String get dropAtEnd => '最後に置く';

  @override
  String reorderPositionOf(int position, int count) {
    return '$count 件中 $position 番目';
  }

  @override
  String get reorderOffFiltered => 'リストが絞り込まれている間は並べ替えできません。行メニューの「上へ / 下へ」を使ってください。';

  @override
  String get dragKeepToScroll => 'ドラッグを続けるとスクロールします';

  @override
  String get dropRelease => '離して追加';

  @override
  String get dropFirstFrame => '最初のフレームをドロップ';

  @override
  String get dropLastFrame => '最後のフレームをドロップ';

  @override
  String get dropSetAsFirstFrame => '最初のフレームに設定しました';

  @override
  String get dropSetAsLastFrame => '最後のフレームに設定しました';

  @override
  String dropAddedToReferences(int count, int max) {
    return '参考画像に追加しました · $count / $max';
  }

  @override
  String get dropImagesOnly => '画像のみ';

  @override
  String dropReferenceLimit(int count) {
    return '参考画像は $count 枚まで';
  }

  @override
  String get galleryDropSystemHint => 'ファイルマネージャーからドラッグすることもできます';

  @override
  String dropMoveTo(String name) {
    return '$name に移動';
  }

  @override
  String dropCopyTo(String name) {
    return '$name にコピー';
  }

  @override
  String dropCopyItemsTo(int count, String name) {
    return '$count 件を $name にコピー';
  }

  @override
  String dragMoveItems(int count) {
    return '$count 件を移動';
  }

  @override
  String dragCopyItems(int count) {
    return '$count 件をコピー';
  }

  @override
  String get dropRejectIntoItself => 'フォルダーをそれ自身の中には移動できません';

  @override
  String get dropRejectSameFolder => 'すでにこのフォルダーにあります';

  @override
  String get dropRejectRoot => 'ルートフォルダーにはファイルを置けません';

  @override
  String get dropRejectReadOnly => 'このフォルダーは読み取り専用です';

  @override
  String dropAddedToReferencesUnlimited(int count) {
    return '参考画像に追加しました · $count';
  }

  @override
  String get dropReplacesFrame => '現在のフレームを置き換えます';

  @override
  String get dropRejectNameTaken => '同じ名前のフォルダーがすでにあります';

  @override
  String get browserDragFootnoteMac => 'フォルダーにドラッグで移動 · ⌥ を押しながらでコピー';

  @override
  String get folderOutlineLabel => 'フォルダーナビ';

  @override
  String get folderOutlineShowOnly => 'このフォルダーのみ表示';

  @override
  String get folderOutlineRemove => '表示から外す';

  @override
  String get folderOutlineReveal => 'フォルダーツリーで表示';

  @override
  String get folderOutlineReauthorize => '再認証';

  @override
  String folderOutlineFilesCount(int count) {
    return '$count 件のファイル';
  }

  @override
  String get resizePane => 'パネルのサイズを変更';

  @override
  String get moveDividerLeft => '仕切りを左に移動';

  @override
  String get moveDividerRight => '仕切りを右に移動';

  @override
  String get moveDividerUp => '仕切りを上に移動';

  @override
  String get moveDividerDown => '仕切りを下に移動';

  @override
  String get downloader => 'ダウンローダー';

  @override
  String get imageDownloader => '画像ダウンローダー';

  @override
  String get url => 'URL';

  @override
  String get prefix => 'プレフィックス';

  @override
  String get websiteUrl => 'ウェブサイトURL';

  @override
  String get websiteUrlHint => 'https://example.com';

  @override
  String get whatToFind => '何を探しますか？';

  @override
  String get whatToFindHint => '例：すべての商品ギャラリー画像';

  @override
  String get analysisModel => '分析モデル';

  @override
  String get advancedOptions => '詳細オプション';

  @override
  String get analyzing => '分析中...';

  @override
  String get urlRequired => '有効なウェブサイト URL を入力してください。';

  @override
  String get requirementRequired => '探したい画像の要件（説明）を入力してください。';

  @override
  String get manualHtmlRequired => '手動モードでは、まず HTML コンテンツを貼り付けてください。';

  @override
  String get findImages => '画像を探す';

  @override
  String get noImagesDiscovered => 'まだ画像が見つかっていません。';

  @override
  String get addToQueue => 'キューに追加';

  @override
  String addedToQueue(int count) {
    return '$count個の画像をダウンロードキューに追加しました。';
  }

  @override
  String get setOutputDirFirst => '最初に設定で出力ディレクトリを設定してください。';

  @override
  String get cookiesHint => 'クッキー（RawまたはNetscape形式）';

  @override
  String get selectImagesToDownload => 'ダウンロードする画像を選択';

  @override
  String get importCookieFile => 'クッキーファイルをインポート';

  @override
  String get cookieFileInvalid => 'サポートされていないクッキーファイル形式です。Netscape形式またはrawテキストを使用してください。';

  @override
  String cookieImportSuccess(int count) {
    return '$count個のクッキーを正常にインポートしました。';
  }

  @override
  String get saveOriginHtml => '元のHTMLを保存';

  @override
  String htmlSavedTo(String path) {
    return 'HTMLを保存しました: $path';
  }

  @override
  String get manualHtmlMode => '手動HTMLモード';

  @override
  String get cookieHistory => 'クッキー履歴';

  @override
  String get noCookieHistory => 'クッキー履歴が保存されていません';

  @override
  String get pasteFromClipboard => 'クリップボードから貼り付け';

  @override
  String get openRawImage => '元の画像を開く';

  @override
  String downloaderFoundSelected(int found, int selected) {
    return '$found件見つかりました · $selected件選択中';
  }

  @override
  String get guideStep1Title => '1 · URLを入力';

  @override
  String get guideStep1Desc => 'ギャラリーや記事ページを貼り付け';

  @override
  String get guideStep2Title => '2 · 要件を記述';

  @override
  String get guideStep2Desc => '探したい画像をAIに伝える';

  @override
  String get guideStep3Title => '3 · 選んでダウンロード';

  @override
  String get guideStep3Desc => 'まとめて選択してキューに追加';

  @override
  String get copyLogs => 'ログをコピー';

  @override
  String downloaderFoundCount(int count) {
    return '$count 件見つかりました';
  }

  @override
  String get downloaderAdvancedSubtitle => 'この画面からのダウンロードにのみ適用';

  @override
  String get copyImageUrl => '画像の URL をコピー';

  @override
  String get manualHtmlEmptyTitle => 'HTML がまだ貼り付けられていません';

  @override
  String get manualHtmlEmptyDesc => 'ブラウザーでページのソースを表示して全選択・コピーし、上の貼り付けを押してください。';

  @override
  String get cookieHistoryUse => '使用';

  @override
  String get cookieRetention => 'Cookie を記憶';

  @override
  String get cookieRetentionOff => '記憶しない';

  @override
  String get cookieRetentionWeek => '7 日';

  @override
  String get cookieRetentionMonth => '30 日';

  @override
  String get cookieRetentionForever => '消去するまで';

  @override
  String get cookieRetentionNote => 'この端末に暗号化せずに保存され、バックアップには含まれません。「記憶しない」にすると今ある記録も消去します。';

  @override
  String get cookieHistoryForget => '削除';

  @override
  String get cookieHistoryClearAll => 'すべて消去';

  @override
  String cookieHistoryPairs(int count) {
    return '$count 組';
  }

  @override
  String get cookieHistoryEmptyDesc => '貼り付けた Cookie はここに記録され、同じサイトで再利用できます。';

  @override
  String get generationAudio => '音声';

  @override
  String get generationInvalidParameter => 'この設定は無効です。対応する値を選択してください。';

  @override
  String get generationUnsupportedLastFrame => 'このリクエストは最終フレームに対応していません。削除してください。';

  @override
  String get generationMissingFirstFrame => '最終フレームを使う前に開始フレームを追加してください。';

  @override
  String get generationConflictingMedia => 'フレームまたは参照素材のどちらかを使用し、競合する入力を削除してください。';

  @override
  String get generationSingleSource => 'このモードには元画像が1枚必要です。';

  @override
  String get generationUpscaleSource => 'アップスケールには少なくとも1枚の元画像が必要です。';

  @override
  String get generationUpscaleRatioLocked => 'アップスケールは元画像のアスペクト比を維持します。目標解像度を選択してください。';

  @override
  String get generationMediaLimit => 'このリクエストの入力または出力素材の数が上限を超えています。';

  @override
  String get generationDuplicateFrame => '各フレームには画像を1枚だけ使用してください。';

  @override
  String get generationFixedPng => '透明な出力には PNG が必要です。';

  @override
  String get generationStoredReset => '保存した値は使用できません。表示中の既定値を使用します。';

  @override
  String get generationUnreadableMedia => '入力ファイルを読み込めません。選択し直してください。';

  @override
  String get generationProfile => '生成プロファイル';

  @override
  String get generationProfileAuto => '自動プロファイル';

  @override
  String get generationOptionDefault => '既定';

  @override
  String get generationIncompatibleProfile =>
      '生成プロファイルがこの接続方式に対応していません。モデル設定で自動または互換性のあるプロファイルを選択してください。';

  @override
  String get generationMissingEditor => 'この設定に使用できるエディターがありません。';

  @override
  String get generationLayersRatioInactive => 'レイヤー分解ではアスペクト比を使用しません。';

  @override
  String get generationTransparentSource => '透明編集にはアルファチャンネルを持つ元画像を1枚選択してください。';

  @override
  String get generationReferenceMedia => '参照動画・音声';

  @override
  String get generationAddReferenceVideo => '動画を追加';

  @override
  String get generationAddReferenceAudio => '音声を追加';

  @override
  String get generationUnsupportedReferenceMedia => 'このモデルは動画・音声参照に対応していません。削除して続行してください。';

  @override
  String get generationVideoPromptLength => '7000文字以内の空でないプロンプトを入力してください。';

  @override
  String get generationFrameRatio => '出力の縦横比はフレーム画像に従います。';

  @override
  String get paramPromptExpansionMode => 'プロンプト拡張';

  @override
  String get promptExpansionDisabled => '無効';

  @override
  String get promptExpansionBalanced => 'バランス';

  @override
  String get promptExpansionQuality => '品質優先';

  @override
  String get generationPromptRequired => 'プロンプトを入力するか、対応する参照素材を追加してください。';

  @override
  String generationPromptTooLong(int count) {
    return 'プロンプトは $count 文字以内で入力してください。';
  }

  @override
  String get generationSeed => 'シード';

  @override
  String get generationRandomSeed => 'ランダム（空欄）';

  @override
  String get generationSmartDuration => '自動の長さ';

  @override
  String generationReferenceMediaLimits(
    int images,
    int videos,
    int audios,
    int total,
    int min,
    int seconds,
  ) {
    return '画像$images枚、動画$videos本、音声$audios本まで、合計$totalファイル。各クリップ$min〜$seconds秒、動画・音声はそれぞれ合計$seconds秒以内。';
  }

  @override
  String get generationReferenceUploadHint =>
      '動画・音声の参照素材は一時クラウドにアップロードされます（48時間）。動画：MP4/MOV、100 MB以下、240〜4096 px、16 fps以上。音声：WAV/MP3、15 MB以下。入力動画と出力の合計は30秒以内。';

  @override
  String get paramVideoTask => '動画タスク';

  @override
  String get paramExtendDirection => '延長方向';

  @override
  String get videoTaskGenerate => '生成';

  @override
  String get videoTaskEdit => '編集';

  @override
  String get videoTaskExtend => '延長';

  @override
  String get extendDirectionBackward => '後方';

  @override
  String get extendDirectionForward => '前方';

  @override
  String get extendDirectionBidirectional => '前後';

  @override
  String get generationSourceVideoRequired => '元動画を1本選択してください。';

  @override
  String get generationUnsupportedVideoEdit => 'この経路は動画編集に対応していません。';

  @override
  String get generationUnsupportedVideoExtend => 'この経路は動画延長に対応していません。';

  @override
  String get generationVideoDurationBudgetExceeded =>
      '入力動画と固定出力時間の合計が上限を超えています。出力を短くするか、自動を選択してください。';

  @override
  String get generationUploadRegionUnsupported => 'このリージョンは一時アップロードに非対応です。北京またはシンガポールの経路を選択してください。';

  @override
  String get generationSourceVideoProbing => '動画情報を読み込み中…';

  @override
  String get generationSourceVideoTooLarge => '動画が入力上限の100 MBを超えています。';

  @override
  String get generationSourceVideoDuration => '各動画は1～15秒、入力動画の合計は15秒以内にしてください。';

  @override
  String get generationSourceVideoFormat => 'MP4/MOV、各辺240～4096 px、縦横比8:1以内、16 fps以上をご使用ください。';

  @override
  String get usageTokenBreakdown => 'トークン内訳';

  @override
  String get usageTotalTokens => '合計トークン';

  @override
  String get usage => '使用状況';

  @override
  String get tokenUsageMetrics => 'トークン使用状況メトリクス';

  @override
  String get clearAllUsage => 'すべての使用状況データをクリアしますか？';

  @override
  String get clearUsageWarning => 'これにより、データベースからすべてのトークン使用状況レコードが完全に削除されます。';

  @override
  String get rangeLabel => '範囲：';

  @override
  String get today => '今日';

  @override
  String get lastWeek => '先週';

  @override
  String get lastMonth => '先月';

  @override
  String get thisYear => '今年';

  @override
  String get inputTokens => '入力トークン';

  @override
  String get cachedInputTokens => 'キャッシュ入力';

  @override
  String get specBilled => '仕様別';

  @override
  String get outputTokens => '出力トークン';

  @override
  String get cacheHitRate => 'キャッシュヒット率';

  @override
  String get cacheHitRateHint => '入力トークンのうちプロンプトキャッシュから提供された割合';

  @override
  String get estimatedCost => '推定コスト';

  @override
  String clearDataForModel(String modelId) {
    return '$modelIdのデータをクリアしますか？';
  }

  @override
  String clearModelDataWarning(String modelId) {
    return 'これにより、モデル「$modelId」に関連するすべての使用状況レコードが削除されます。';
  }

  @override
  String get clearModelData => 'モデルデータをクリア';

  @override
  String get usageByGroup => 'グループ別の使用状況';

  @override
  String get usageColumnDetail => '内訳';

  @override
  String get usageColumnTime => '時刻';

  @override
  String get usageColumnCost => 'コスト';

  @override
  String get yesterday => '昨日';

  @override
  String usageRecordCount(int count) {
    return '$count 件';
  }

  @override
  String usageItemCount(int count) {
    return '$count 項目';
  }

  @override
  String get noUsageInRange => '選択した期間の使用状況データはありません。';

  @override
  String get loadMore => 'さらに読み込む';

  @override
  String get invalidPriceValue => '0以上の有効な数値を入力してください';

  @override
  String get usageLoadingRecords => '使用記録を集計中…';

  @override
  String get noUsageInRangeHint => '別の期間を選ぶか、先にタスクを実行してください。';

  @override
  String usageLoadMoreStatus(int pageSize, int shown, int total) {
    return '1 ページ $pageSize 件 · $shown / $total 件表示';
  }

  @override
  String usageUnitsImage(String n) {
    return '$n 枚';
  }

  @override
  String usageUnitsSecond(String n) {
    return '$n 秒';
  }

  @override
  String usageUnitsClip(String n) {
    return '$n 本';
  }

  @override
  String usageRequests(int n) {
    return '$n 回';
  }

  @override
  String get usageSpecColumn => '仕様';

  @override
  String usageSpecInputImages(int n) {
    return '入力 $n 枚';
  }

  @override
  String usageInputSentCount(int n) {
    return '$n 枚';
  }

  @override
  String usageInputFreeCount(int n) {
    return '$n 枚無料';
  }

  @override
  String get usageOutputAmount => '出力料金';

  @override
  String get usageInputAmount => '入力料金';

  @override
  String usageUnmatched(int n) {
    return '$n 件のリクエストがどの料金にも一致せず、0 として計算';
  }

  @override
  String get usageGoFixRates => '料金を追加';

  @override
  String get usageUnitPrice => '単価';

  @override
  String get usageReportedCost => '上流の請求額';

  @override
  String get usageTableEstimate => '料金表の見積';

  @override
  String get usageIncomplete => '料金が不完全';

  @override
  String get usagePending => '課金情報待ち';

  @override
  String get usageAccountingNote => '見積合計は既知の項目のみです。不完全・確認待ちの記録は確定請求額ではありません。';

  @override
  String get models => 'モデル';

  @override
  String get feeManagement => '料金管理';

  @override
  String get modelsTab => 'モデル';

  @override
  String get channelsTab => 'チャンネル';

  @override
  String get addChannel => 'チャンネルを追加';

  @override
  String get editChannel => 'チャンネルを編集';

  @override
  String get basicInfo => '基本情報';

  @override
  String get configuration => '設定';

  @override
  String get tagAndAppearance => 'タグと外観';

  @override
  String get billing => '請求';

  @override
  String get channelType => 'チャンネルタイプ';

  @override
  String get probeChannel => '接続テスト';

  @override
  String get probeOk => '接続・認証に成功しました';

  @override
  String get probeModels => '個のモデル';

  @override
  String get probeConnectedNoModels => '接続できました。このエンドポイントにはモデル一覧がありませんが、一部の中継では正常です。';

  @override
  String get probeAuthFailed => 'エンドポイントは応答しましたが、API キーを拒否しました。';

  @override
  String get probeNotAnApi => 'この URL は本 API 以外のもの（HTML ページなど）を返しました。ベース URL を確認してください。';

  @override
  String get probeUnreachable => 'エンドポイントから応答がありません';

  @override
  String get probeNotSupported => 'このチャネル種別では接続テストを利用できません。';

  @override
  String get enableDiscovery => 'モデル検出を有効にする';

  @override
  String get filterModels => 'モデルをフィルター...';

  @override
  String get tagColor => 'タグの色';

  @override
  String deleteChannelConfirm(String name) {
    return 'チャンネル「$name」を削除してもよろしいですか？このチャンネルのモデルも一緒に削除されます。';
  }

  @override
  String get modelManager => 'モデルマネージャー';

  @override
  String get name => '名前';

  @override
  String get addModel => 'モデルを追加';

  @override
  String get editModel => 'モデルを編集';

  @override
  String get noModelsConfigured => 'モデルが設定されていません';

  @override
  String countModels(int count) {
    return '$countモデル';
  }

  @override
  String get deleteModel => 'モデルを削除';

  @override
  String get deleteModelConfirmTitle => 'モデルを削除しますか？';

  @override
  String deleteModelConfirmMessage(String name) {
    return '「$name」を削除してもよろしいですか？';
  }

  @override
  String get modelIdLabel => 'モデル ID';

  @override
  String get displayName => '表示名';

  @override
  String get type => 'タイプ';

  @override
  String get tag => 'タグ';

  @override
  String get billingMode => '請求モード';

  @override
  String get perToken => 'トークン別';

  @override
  String get perRequest => '回数別';

  @override
  String get requestCount => 'リクエスト数';

  @override
  String get requests => 'リクエスト';

  @override
  String get feeGroups => '料金グループ';

  @override
  String get feeGroup => '料金グループ';

  @override
  String get channels => 'チャンネル';

  @override
  String get channel => 'チャンネル';

  @override
  String get noFeeGroup => '料金グループなし';

  @override
  String get inputPrice => '入力価格（\$/Mトークン）';

  @override
  String get cacheInputPrice => '入力価格・キャッシュヒット（\$/Mトークン）';

  @override
  String get cacheInputPriceHint => '未入力の場合、キャッシュヒットは「入力価格」で課金されます';

  @override
  String get requestPriceHint => '成功したリクエストごとに課金され、トークン使用量とは無関係です。';

  @override
  String get cachePriceFollowsInput => 'キャッシュヒットは「入力価格」で課金されます';

  @override
  String get outputPrice => '出力価格（\$/Mトークン）';

  @override
  String get requestPrice => 'リクエスト価格（\$/リクエスト）';

  @override
  String get priceLabelInput => '入力';

  @override
  String get priceLabelCache => 'キャッシュ';

  @override
  String get priceLabelOutput => '出力';

  @override
  String get priceLabelRequest => 'リクエスト';

  @override
  String get addFeeGroup => '料金グループを追加';

  @override
  String get editFeeGroup => '料金グループを編集';

  @override
  String deleteFeeGroupConfirm(String name) {
    return '料金グループ「$name」を削除しますか？';
  }

  @override
  String get groupName => 'グループ名';

  @override
  String get fetchModels => 'モデルを取得';

  @override
  String get discoveringModels => 'モデルを検出中...';

  @override
  String get selectModelsToAdd => '追加するモデルを選択';

  @override
  String get searchModels => 'モデル名またはIDを検索...';

  @override
  String modelsDiscovered(int count) {
    return '$count個のモデルを検出';
  }

  @override
  String addSelected(int count) {
    return '選択したものを追加($count)';
  }

  @override
  String get alreadyAdded => '既に追加済み';

  @override
  String get noNewModelsFound => '新しいモデルが見つかりませんでした。';

  @override
  String fetchFailed(String error) {
    return 'モデルの取得に失敗しました：$error';
  }

  @override
  String get stepProvider => 'プロバイダーを選択';

  @override
  String get protocolOpenAIDesc => '標準のOpenAI REST API互換性';

  @override
  String get protocolGoogleDesc => '公式Google Gemini REST API';

  @override
  String get protocolMidjourney => 'Midjourney プロキシ';

  @override
  String get protocolMidjourneyDesc => 'midjourney-proxy / NewAPI の /mj/* インターフェース';

  @override
  String get protocolAnthropicDesc => 'Claude ネイティブの /v1/messages インターフェース';

  @override
  String get midjourneyEndpointHint =>
      'ホストのルートURL（例: https://your-newapi.com）を入力してください。/mj/* パスは自動的に追加されます。';

  @override
  String get providerDashScopeDesc =>
      'dashscope.aliyuncs.com/compatible-mode · OpenAI 形式のリクエスト · Qwen チャット + qwen-image / Wan ネイティブ画像 + Wan 動画';

  @override
  String get providerDashScopeCompat => 'Alibaba DashScope（OpenAI 互換）';

  @override
  String get providerVolcengineArk => 'Volcengine Ark（火山方舟）';

  @override
  String get providerGoogleCloud => 'Google Cloud (Vertex AI)';

  @override
  String get providerDashScopeNative => 'Alibaba DashScope（ネイティブ）';

  @override
  String get providerDashScopeNativeDesc =>
      'dashscope.aliyuncs.com/api/v1 · Alibaba 独自のリクエスト形式 · qwen-audio はこの経路のみ';

  @override
  String get providerCustom => 'カスタムプロバイダー';

  @override
  String get providerCustomDesc => 'セルフホストまたはサードパーティプロバイダー';

  @override
  String get stepConnection => '接続とキー';

  @override
  String get moreColors => 'その他の色';

  @override
  String get protocolXai => 'xAI (Grok) API';

  @override
  String get providerXaiOfficialDesc => 'api.x.ai · Grok チャット + ネイティブ Imagine 動画';

  @override
  String get providerNewApiOpenAI => 'New API（OpenAI 形式）';

  @override
  String get providerNewApiOpenAIResponses => 'New API（OpenAI Responses 形式）';

  @override
  String get providerNewApiGemini => 'New API（Gemini 形式）';

  @override
  String get providerNewApiDesc => 'New API リレー · ベアラートークン認証';

  @override
  String get providerNewApiAnthropic => 'New API（Anthropic 形式）';

  @override
  String get providerMiniMaxAnthropic => 'MiniMax（Anthropic 形式）';

  @override
  String get providerMiniMaxDesc => 'OpenAI 互換 /v1 エンドポイント';

  @override
  String get providerVolcengineArkDesc => 'Seedream 画像生成 · Doubao チャット';

  @override
  String get providerGoogleCloudDesc => 'aiplatform.googleapis.com · Express / プロジェクト';

  @override
  String get newApiBaseUrl => 'New API ベース URL';

  @override
  String get newApiBaseHint => 'New API のホストを入力してください。バージョンパスは自動的に追加されます';

  @override
  String get openaiV1Hint => 'ヒント：OpenAI互換のエンドポイントは通常「/v1」で終わります';

  @override
  String get googleV1BetaHint => 'ヒント：Google GenAIのエンドポイントは通常「/v1beta」で終わります';

  @override
  String get anthropicV1Hint => 'ヒント：Anthropic のエンドポイントは通常「/v1」で終わります';

  @override
  String get dashscopeApiV1Hint => 'ヒント：DashScope ネイティブのエンドポイントは「/api/v1」で終わります';

  @override
  String get apiKeyStorageNotice =>
      'キーは暗号化されずにこの端末のアプリのデータベースに保存され、アカウントのファイル権限でのみ保護されます。バックアップには含まれず、このプロバイダーにのみ送信されます。';

  @override
  String get serviceAccountImport => 'サービスアカウント JSON をインポート';

  @override
  String serviceAccountLoaded(String email, String project) {
    return 'サービスアカウント $email・プロジェクト $project。アクセストークンは自動で発行されます。';
  }

  @override
  String get serviceAccountInvalid => 'このファイルは Google Cloud のサービスアカウントキーではありません。';

  @override
  String get vertexAuthTitle => '認証方式';

  @override
  String get vertexAuthExpress => 'Express · API キー';

  @override
  String get vertexAuthExpressDesc => 'キー 1 つで利用でき、プロジェクトは不要。お試しに向いています。';

  @override
  String get vertexAuthSa => 'サービスアカウント · OAuth';

  @override
  String get vertexAuthSaDesc => 'サービスアカウント JSON をインポートすると、短期トークンが自動で発行されます。';

  @override
  String get vertexFactNoProject => 'プロジェクト ID 不要';

  @override
  String get vertexFactRegionByKey => 'リージョンはキーで決定';

  @override
  String get vertexFactNoInteractions => 'Interactions 非対応';

  @override
  String get vertexFactProjectEndpoint => 'プロジェクトエンドポイント';

  @override
  String get vertexFactGlobalRegional => 'global / リージョン';

  @override
  String get vertexFactInteractions => 'Interactions 対応';

  @override
  String get vertexExpressSection => 'Express の認証情報';

  @override
  String get vertexKeyFormatExpress => 'Express キー(AQ.)';

  @override
  String get vertexKeyFormatGcp => 'GCP API キー(AIza…)';

  @override
  String get vertexKeyFormatJson => 'JSON です。サービスアカウントに切り替えてください';

  @override
  String get vertexKeyFormatOther => '一般的でない形式';

  @override
  String vertexKeyChars(int n) {
    return '$n 文字';
  }

  @override
  String get vertexKeyHeader => 'ヘッダー x-goog-api-key';

  @override
  String get vertexExpressRegionWarning =>
      'Express はリクエストをキーの既定リージョン(例: asia-southeast1)へ送ります。gemini-nano-banana-3 など global のみのモデルは 404 になるため、サービスアカウントを使用してください。';

  @override
  String get vertexSaSection => 'サービスアカウントの認証情報';

  @override
  String get vertexRegionLabel => 'リージョン';

  @override
  String get vertexRegionGlobalDefault => 'global(既定)';

  @override
  String get vertexRegionHint =>
      'プロジェクト ID は JSON から読み取られ、すべてのアドレスに書き込まれます。リージョンはホストとパスの両方を変えます。最新モデル(gemini-nano-banana-3 など)は global のみで提供され、Interactions は global・us・eu に対応します。';

  @override
  String get vertexRegionNoProject => 'このキーには project_id がないため、アドレスを自動入力できません。経路のパスを手動で編集してください。';

  @override
  String get vertexSaDropTitle => 'サービスアカウント JSON ファイルを選択';

  @override
  String get vertexSaDropNote => '解析はこの端末上で行われます。秘密鍵は署名にのみ使用され、表示もアップロードもされません。';

  @override
  String get vertexSaPick => 'JSON ファイルを選択…';

  @override
  String get vertexSaPaste => 'JSON を貼り付け';

  @override
  String get vertexSaParse => '解析';

  @override
  String get vertexSaImported => 'インポート済みの認証情報';

  @override
  String get vertexSaReimport => '再インポート';

  @override
  String get vertexSaRemove => '削除';

  @override
  String get vertexSaShow => '表示';

  @override
  String get vertexSaHide => '非表示';

  @override
  String get vertexSaType => 'タイプ';

  @override
  String get vertexSaProject => 'プロジェクト ID';

  @override
  String get vertexSaEmail => 'サービスアカウントのメール';

  @override
  String get vertexSaKeyId => '秘密鍵 ID';

  @override
  String get vertexSaPrivateKey => '秘密鍵';

  @override
  String get vertexSaTokenUri => 'トークン URI';

  @override
  String get vertexSaUniverse => 'Universe';

  @override
  String get vertexSaScope => 'スコープ';

  @override
  String vertexSaPrivateKeySummary(int n) {
    return 'RSA · 約 $n バイト';
  }

  @override
  String get vertexSaCheckFields => '必須フィールドが揃っています';

  @override
  String get vertexSaCheckPem => '秘密鍵の PEM 構造が有効';

  @override
  String get vertexSaCheckPemBad => '秘密鍵の PEM 構造が無効';

  @override
  String get vertexSaCheckEmail => 'メールは IAM サービスアカウント';

  @override
  String get vertexSaCheckEmailWarn => 'メールが *.iam.gserviceaccount.com ではありません';

  @override
  String get vertexSaCheckTokenUri => 'トークン URI は Google 公式';

  @override
  String get vertexSaCheckTokenUriWarn => 'トークン URI が Google のドメインではありません';

  @override
  String get vertexSaCheckExchange => 'トークン交換';

  @override
  String get vertexSaCheckExchangeHint => '「接続テスト」で、端末上で署名し oauth2.googleapis.com とトークンを交換します。';

  @override
  String get vertexSaPrivacy => 'プレビューでは機密情報を伏せています。完全な JSON は圧縮してこの端末のデータベース(API キー欄)に保存されます。';

  @override
  String get vertexSaWrongType =>
      '「type」は service_account であるべきです。OAuth クライアントやユーザー認証情報のファイルかもしれません。';

  @override
  String get vertexSaTest => '接続テスト';

  @override
  String get vertexSaNotVerified => '未検証';

  @override
  String get nameHint => '例：本番API';

  @override
  String get enableDiscoveryDesc => 'このエンドポイントから利用可能なモデルを自動的にリストアップする';

  @override
  String get tagHint => '例：GPT4, Local, など';

  @override
  String get previewReady => 'このチャンネルを追加する準備ができましたか？';

  @override
  String get feeGroupDesc => 'モデルの請求基準を定義して、使用コストを正確に計算します。';

  @override
  String get noFeeGroups => 'まだ料金グループが作成されていません';

  @override
  String feeGroupModelCount(int count) {
    return '$count 個のモデル';
  }

  @override
  String get feeGroupUnused => '使用しているモデルなし';

  @override
  String get model => 'モデル';

  @override
  String modelsAndChannelsCount(int models, int channels) {
    return '$modelsモデル · $channelsチャンネル';
  }

  @override
  String get deselectAll => 'すべて選択解除';

  @override
  String get capabilities => '機能';

  @override
  String get capabilityStreamingShort => 'ストリーミング';

  @override
  String get capabilityStandardShort => '標準リクエスト';

  @override
  String get supportsStreaming => 'ストリーミング対応';

  @override
  String get supportsStreamingDesc => 'モデルがサーバー送信イベント（SSE）に対応する場合は有効化';

  @override
  String get supportsStandardRequest => '標準リクエスト対応';

  @override
  String get supportsStandardRequestDesc => '標準的な JSON/REST リクエストの場合は有効化';

  @override
  String get contextWindow => 'コンテキストウィンドウ';

  @override
  String get contextUnset => '未設定';

  @override
  String get contextUnsetDesc => '保守的なデフォルトを使用します。モデルの実際の上限が不明な場合はこれを選んでください。';

  @override
  String get contextSpecify => '指定';

  @override
  String get contextUnlimited => '無制限';

  @override
  String get contextUnlimitedDesc => 'すべての候補を1回のリクエストで送信し、プロンプトアシスタントをウィンドウサイズで制限しません。';

  @override
  String get contextMax => '最大コンテキスト';

  @override
  String contextTokens(String size) {
    return '$size tokens';
  }

  @override
  String get contextWindowHint => 'リクエストごとの画像バッチ分割と、プロンプトアシスタントのナレッジベース読み取り・要約の予算に使われます。';

  @override
  String get contextSliderHint =>
      '8k〜1M の 9 段階。ドラッグは近くのプリセットに吸着し、目盛りラベルをタップするとそこへ移動します。入力欄は 128k / 1m の短縮表記を受け付け、↑↓ で隣のプリセット、⇧↑↓ で主要プリセットのみを移動します。入力した値が優先され、プリセットの間では比例した位置に止まります。';

  @override
  String get contextTokensUnit => 'tokens';

  @override
  String get outputCap => '最大出力';

  @override
  String get outputCapAuto => '自動';

  @override
  String get outputCapSpecify => '上限を指定';

  @override
  String get outputCapAutoDesc =>
      '上限を送らず、ホスト側の既定に任せます。中継サービスの既定は 4k–8k のことが多く、プロンプトアシスタントの 1 回の納品は 6–8k トークンです。返答が途中で切れる場合は上限を指定してください。';

  @override
  String get outputCapAutoAnthropicDesc =>
      'Anthropic 形式では上限が必須のため、未指定時は 8192 を送ります。思考と本文がこの上限を共有します。推論を有効にする場合は 32k 以上の指定を推奨します。';

  @override
  String get outputCapSpecifyDesc =>
      '毎回のリクエストに付けて送ります。思考と本文が共有します。8k 未満ではプロンプトアシスタントが途中で切れやすくなります。Claude と GPT-5 系は 64k–128k まで指定できます。';

  @override
  String get outputCapSliderHint =>
      '4k〜128k の 6 段階。入力欄は 64k の省略表記を受け付け、←→ で隣の段階へ移動します。入力した値が優先されます。';

  @override
  String get outputCapSpecifyInvalid => '正の整数を入力してください。空欄または 0 は保存できません。';

  @override
  String outputCapExceedsWindow(String window) {
    return 'コンテキストウィンドウ（$window トークン）以上です。ウィンドウを超える分は効きません。ホスト型のエンドポイントはリクエストを拒否し、ローカル実行環境は黙って切り詰めます。保存はできますが、両方の値を確認してください。';
  }

  @override
  String outputCapDefault(String size) {
    return '既定 $size';
  }

  @override
  String outputCapChip(String size) {
    return '出力 $size';
  }

  @override
  String get outputCapThinkingHint =>
      'このモデルは推論が有効です。思考トークンは本文より先にこの上限を消費するため、本文に必要な分より余裕を持たせてください。';

  @override
  String outputCapStarvesThinking(String min) {
    return '$min トークン未満では Anthropic 形式のモデルに思考予算が収まらず、リクエストは思考なしで（何も告げずに）送られます。';
  }

  @override
  String get contextPresets => 'プリセット';

  @override
  String contextStatusPreset(String label) {
    return '= $label · プリセット';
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
  String get forceViewAllImages => 'すべての参考画像を確認';

  @override
  String get forceViewAllImagesDesc => 'エージェントは結果を提出する前にすべての参考画像を確認します。小規模なローカルモデルに推奨。';

  @override
  String get reasoningEffort => '推論強度';

  @override
  String get reasoningEffortDesc =>
      '回答前にモデルがどれだけ考えるか。デフォルト＝何も送信しない（エンドポイント任せ）。他のレベルは出力トークンを消費します。OpenAI・Anthropic 形式のチャネルに適用。Anthropic 形式では Claude 4.6 以降にレベルを output_config.effort として送信します。「最高」は最新世代のモデルのみ受け付け、400 でレベルが指摘された場合は一段下げてください。';

  @override
  String get reasoningEffortDefault => 'デフォルト（送信しない）';

  @override
  String get reasoningEffortOff => 'オフ';

  @override
  String get reasoningEffortLow => '低';

  @override
  String get reasoningEffortMedium => '中';

  @override
  String get reasoningEffortHigh => '高';

  @override
  String get reasoningEffortMax => '最高';

  @override
  String get reasoningEffortDefaultShort => 'デフォルト';

  @override
  String get reasoningEffortOn => 'オン';

  @override
  String get enableThinking => '拡張思考';

  @override
  String get enableThinkingDesc => '回答前にモデルに推論させます。出力トークンを消費し、Anthropic 形式のチャンネルのみ対応。';

  @override
  String get enableWebSearch => 'サーバー側ウェブ検索';

  @override
  String get enableWebSearchDesc => '回答中にプロバイダー自身がウェブ検索を実行します。追加トークンとして課金され、代理でページを取得します。';

  @override
  String get serverSession => 'サーバー側セッション';

  @override
  String get responsesServerSessionDesc =>
      '現在のプロバイダーが会話を保存し、続きを引き継げるようにします。オフにするとローカル履歴を再送し、サーバー上の保存済みデータは残ります。互換サービスはこの機能に対応している必要があります。';

  @override
  String get responsesServerSessionUnsupported =>
      '現在のプロバイダーはサーバー側セッションに対応していません。モデルの編集画面で「サーバー側セッション」をオフにしてから、もう一度お試しください。';

  @override
  String get serverSessionDesc =>
      'Google のサーバーにこの会話の履歴を保存し、続きをサーバー側で引き継ぎます。オフの場合はアプリが履歴を保存し、毎リクエストで再送します。';

  @override
  String get enableWebSearchTracelessHint => 'このプロトコルでは検索の痕跡が残りません。出典や引用は返されず、実際に検索が行われたかも確認できません。';

  @override
  String get noProviderMatch => '一致するプロバイダーがありません';

  @override
  String get apiKeyRequired => 'このプロバイダーはチャンネル追加に API キーが必要です';

  @override
  String get endpointRequired => 'エンドポイント URL を入力してください';

  @override
  String get probeRetry => '再試行';

  @override
  String get customColor => 'カスタムカラー';

  @override
  String get channelListPreview => '一覧プレビュー';

  @override
  String get pickerNoMatches => '一致する項目がありません';

  @override
  String pickerMatchCount(int count) {
    return '$count 件を表示';
  }

  @override
  String get selectAChannel => 'チャンネルを選択';

  @override
  String get searchChannels => 'チャンネル名またはタグを検索...';

  @override
  String get kindChat => 'チャット';

  @override
  String get kindImage => '画像';

  @override
  String get kindVideo => '動画';

  @override
  String get kindMultimodal => 'マルチモーダル';

  @override
  String reasoningChip(String level) {
    return '推論·$level';
  }

  @override
  String get webSearchChip => 'ウェブ検索';

  @override
  String get viewAllImagesChip => '全参考画像';

  @override
  String countGroups(int count) {
    return '$count 組';
  }

  @override
  String get providerGroupVendor => 'ベンダー';

  @override
  String get providerGroupVendorHint => '公式接続 · アドレス入力済み';

  @override
  String get providerGroupRelay => '中継';

  @override
  String get providerGroupRelayHint => 'プロトコル既知 · アドレスは自分で';

  @override
  String get providerGroupCustom => 'カスタム';

  @override
  String get providerGroupCustomHint => 'アドレス自入力 + プロトコル明示';

  @override
  String get providerGroupLocal => 'ローカル';

  @override
  String get providerGroupLocalHint => '既定は localhost';

  @override
  String get providerNeedKeyOnly => 'キーのみ';

  @override
  String get providerNeedEndpoint => 'アドレス必須';

  @override
  String get providerNeedKeyless => 'キー不要';

  @override
  String get providerCustomOpenAIDesc => 'OpenAI チャット面を提供する任意のホスト';

  @override
  String get providerCustomGoogleDesc => 'Google GenAI 面を提供する任意のホスト';

  @override
  String get providerCustomAnthropicDesc => 'Anthropic Messages 面を提供する任意のホスト';

  @override
  String get variantTitleGoogle => '接続方式';

  @override
  String get variantTitleMiniMax => 'インターフェース';

  @override
  String get variantTitleNewApi => 'APIフォーマット';

  @override
  String get variantTitleGeneric => '接続方式';

  @override
  String get variantTitleOpenAI => 'チャットインターフェース';

  @override
  String get variantTitleGoogleCloud => 'エンドポイント方式';

  @override
  String get variantHintGoogle => 'Google は同じモデルを 2 通りで提供します。切り替えると下のアドレスが書き換わります。';

  @override
  String get variantHintOpenAI =>
      'アドレスとキーは同じです。このチャンネルのチャットモデルが既定で使うインターフェースを決めます。個別のモデルはモデル編集で切り替えられます。';

  @override
  String get variantHintMiniMax => 'MiniMax は 2 つのインターフェースを提供しています。どちらかを選択（後から変更可）。';

  @override
  String get variantHintArk =>
      '2 種類のキーは互換性がありません：プランのキーは /api/plan/v3 のみ、従量課金のキーは /api/v3 のみで使えます。切り替えはアドレスだけを書き換えます。';

  @override
  String get variantHintNewApi => 'ホストはご自身で入力。バージョンパスは選んだフォーマットに追従します。';

  @override
  String get variantHintGeneric => '切り替えると下のアドレスが書き換わります。';

  @override
  String get variantHintGoogleCloud =>
      'Express モードはプロジェクト ID 不要で Google Cloud API キーだけで利用できます。プロジェクトエンドポイントは PROJECT_ID（必要に応じてリージョン・ホスト名も）を置き換えて使用し、GCP API キーと OAuth アクセストークン（ya29.*）の両方に対応します。Express はプロジェクトの既定リージョンにルーティングされるため、global でのみ提供されるモデル（Nano Banana 3 など）は 404 になります。その場合はプロジェクトエンドポイント（locations/global）を使用してください。';

  @override
  String get variantGoogleNative => 'GenAI ネイティブ';

  @override
  String get variantGoogleOpenAI => 'OpenAI 互換面';

  @override
  String get variantMiniMaxOpenAI => 'OpenAI 面';

  @override
  String get variantArkPayg => '従量課金';

  @override
  String get variantArkPlan => 'サブスクリプションプラン';

  @override
  String get variantGoogleCloudExpress => 'Express モード（API キー）';

  @override
  String get variantGoogleCloudProject => 'プロジェクトエンドポイント';

  @override
  String get variantMiniMaxAnthropic => 'Anthropic 面';

  @override
  String get variantOpenAIChat => 'Chat Completions';

  @override
  String get variantOpenAIResponses => 'Responses';

  @override
  String get variantNewApiOpenAI => 'OpenAI 形式';

  @override
  String get variantNewApiOpenAIResponses => 'OpenAI Responses 形式';

  @override
  String get variantNewApiGemini => 'Gemini 形式';

  @override
  String get variantNewApiAnthropic => 'Anthropic 形式';

  @override
  String get channelPresetLabel => 'プロバイダプリセット';

  @override
  String get changePreset => 'プリセットを変更';

  @override
  String get presetUnmatched => '該当プリセットなし';

  @override
  String get presetUnmatchedHint =>
      'このチャンネルは旧バージョンで作成された、現在は提供されていない種別です。そのままでも動作します。「プリセットを変更」すると下の項目が上書きされます。';

  @override
  String get presetEndpointModified => 'アドレス変更済み';

  @override
  String get restorePresetEndpoint => 'プリセット値に戻す';

  @override
  String get changePresetOverlayHint => '選択するとプロトコルとアドレスがプリセット値で上書きされます（キー・名前・タグはそのまま）。';

  @override
  String get protocolField => 'APIプロトコル';

  @override
  String get deprecatedLabel => '非推奨';

  @override
  String get apiKeyOptional => '任意';

  @override
  String get apiKeyLocalPlaceholder => 'ローカルサービスは通常不要';

  @override
  String get apiKeyLocalNote => '空欄で構いません。ローカルサービスにリバースプロキシ認証を付けている場合は、そのキーを入力してください。';

  @override
  String get searchProvidersAlias => 'プロバイダを検索、「Qwen」でも可';

  @override
  String providerCountSummary(int count, int groups) {
    return '$count プロバイダ · $groups グループ';
  }

  @override
  String providerVariantCount(int count) {
    return '$count 通り';
  }

  @override
  String get requestMethod => 'リクエスト方式';

  @override
  String get interfaceProtocol => 'API プロトコル';

  @override
  String get protocolAuto => '自動';

  @override
  String protocolAutoResolved(String name) {
    return '自動 · 現在は「$name」で解決';
  }

  @override
  String get protocolAutoHelper => 'チャネルとモデル種別に従い、どちらかを変更すると自動で再解決されます。';

  @override
  String protocolStaleHelper(String name) {
    return '以前の選択「$name」は現在のプロバイダーでは利用できないため、自動に戻りました。';
  }

  @override
  String get protocolOpenAICompat => 'OpenAI 互換';

  @override
  String get protocolOpenAIResponses => 'OpenAI Responses';

  @override
  String get protocolOpenAIResponsesDesc =>
      '同じアドレスとキーで使える OpenAI の新しいインターフェース。ツール呼び出しの間もモデルの推論を保持します。';

  @override
  String get reasoningEffortResponsesHint =>
      'reasoning.effort として送信されます。Grok 4.5 と 4.6 は推論をオフにできず「オフ」は拒否されます。どの Grok も「最大」は受け付けません。レベルを名指しした 400 が返ったら別のレベルを選んでください。';

  @override
  String get protocolAnthropicCompat => 'Anthropic 互換';

  @override
  String get protocolDashScopeNative => 'DashScope ネイティブ';

  @override
  String get protocolDashScopeNativeDesc => 'Alibaba 独自のリクエスト形式。qwen-audio はこの経路のみ';

  @override
  String get protocolImageSync => '同期生成';

  @override
  String get protocolImageSyncDesc => '1 回のリクエストで画像を直接返します';

  @override
  String get protocolImageAsync => '非同期タスク';

  @override
  String get protocolImageAsyncDesc => '送信後に結果をポーリング。生成中はキャンセル可能';

  @override
  String get protocolChatImage => 'チャット経由で画像を返す';

  @override
  String get protocolChatImageDesc => '画像はチャットの返信で返されます。多くの中継サービスはこの方式です';

  @override
  String get protocolImagesApiDesc => 'OpenAI の画像 API、gpt-image シリーズ';

  @override
  String get protocolImagenDesc => 'Google の画像生成専用 API';

  @override
  String get protocolVideosApiDesc => 'OpenAI の動画タスク API（Sora 形式）';

  @override
  String get protocolVeoDesc => 'Google の動画タスク API';

  @override
  String get protocolXaiImages => 'xAI 画像';

  @override
  String get protocolXaiVideos => 'xAI 動画';

  @override
  String get protocolMinimaxImages => 'MiniMax 画像';

  @override
  String get protocolArkImages => 'Ark 画像';

  @override
  String get protocolArkImagesDesc => 'Seedream のネイティブ画像エンドポイント。参照画像は JSON で同送';

  @override
  String get protocolMinimaxVideo => 'MiniMax 動画';

  @override
  String protocolAutoMenuDesc(String name) {
    return 'チャネルとモデル種別に従い、現在は「$name」に解決';
  }

  @override
  String protocolUnrecognizedAuto(String name) {
    return 'このモデル ID は認識できないため、チャネルの既定方式で送信します。中継サービスが「$name」を使う場合は手動で選択してください。';
  }

  @override
  String protocolUnrecognizedSingle(String name) {
    return 'このモデル ID は認識できないため、パラメータは「$name」の既定値に従います。';
  }

  @override
  String get protocolParamsLabel => 'パラメータ';

  @override
  String get protocolParamsNone => '専用パラメータはなく、プロンプトと参照画像のみ';

  @override
  String get protocolParamReferenceLimit => '参照画像の上限';

  @override
  String protocolSendVia(String name) {
    return '「$name」で送信';
  }

  @override
  String get protocolOnlyOneWay => '· このチャネルはこの方式のみ';

  @override
  String protocolNoSurface(String format, String kind) {
    return 'このチャネルは $format 形式で、$kindの API がありません。モデルは保存できますが、ワークベンチには表示されません。';
  }

  @override
  String protocolChatImageUnlikely(String format) {
    return '$format 形式はほとんど画像を返しません。成功するかは中継サービス次第です。';
  }

  @override
  String protocolStaleKindHelper(String kind, String name) {
    return '種別が「$kind」に変わったため、以前の選択「$name」は適用されず、自動に戻りました。';
  }

  @override
  String protocolStreamIgnored(String name) {
    return '「$name」はストリーミングを使用しないため、この設定は無視されます';
  }

  @override
  String get protocolAutoSuffix => '· 自動';

  @override
  String get protocolBackToAuto => '自動に戻す';

  @override
  String get protocolVideoTask => '非同期動画タスク';

  @override
  String get protocolAsyncQueueNote => '送信後はタスクキューでポーリングされ、生成中はキャンセルできます。';

  @override
  String get protocolPinStale => '選択は無効';

  @override
  String protocolStaleTooltip(String name) {
    return '以前の選択「$name」は利用できないため、自動で実行しています。';
  }

  @override
  String get channelReorderHandleTooltip => 'ドラッグして並べ替え';

  @override
  String get channelOrderSaveFailed => '並び順を保存できませんでした。元の順序に戻しました';

  @override
  String wizardStepCounter(int current, int total) {
    return 'ステップ $current / $total';
  }

  @override
  String get wizardStepsAdaptNote => 'プロバイダーの接続方式に応じてステップが変わります';

  @override
  String providerNoMatchHint(String query) {
    return '「$query」は一覧にありません。「カスタム」グループでエンドポイントを入力し、OpenAI 互換を選んでください。';
  }

  @override
  String get providerUseCustom => 'カスタムとして追加';

  @override
  String get probeSkippableNote => '省略可。次のステップで名前とタグを設定できます';

  @override
  String endpointPresetValue(String endpoint) {
    return 'プリセット値：$endpoint';
  }

  @override
  String get variantResultLabel => '結果';

  @override
  String get probeOkNext => 'すぐにモデル検出を有効にできます';

  @override
  String get probeNoModelsNext => 'エンドポイントとキーは有効ですが、モデル一覧が空です。Model ID を手動で追加してください。';

  @override
  String get probeAuthFailedNext => 'キーが完全にコピーされているか、期限切れでないか確認してください。';

  @override
  String get probeNotAnApiNext =>
      'HTML ページが返りました。コンソールの URL かもしれません。API エンドポイントは通常 /v1 か /v1beta で終わります。';

  @override
  String get probeUnreachableNext => 'DNS の解決に失敗したかタイムアウトしました。URL、プロキシ、ネットワークを確認してください。';

  @override
  String get probeUpstreamError => 'エンドポイントは応答しましたが、現在リクエストを拒否しています';

  @override
  String get probeUpstreamErrorNext =>
      'レート制限（429）またはサーバーエラー（5xx）です。URL とキーは問題なさそうです。しばらくしてから再試行してください。';

  @override
  String get probeNotSupportedNext => 'このプロトコルにはモデル一覧がないため、タスクを送信して確認するしかありません。';

  @override
  String get previewEmptyKeyNote => 'キーは未入力です。あとでチャネル編集から追加できます。';

  @override
  String get presetShortHint => 'エンドポイントとプロトコルをワンタップで入力';

  @override
  String get deleteChannel => 'チャネルを削除';

  @override
  String get discoveryOffEffect => 'オフにすると、このチャネルでは「モデル取得」が無効になります';

  @override
  String get protocolUnavailable => '利用不可';

  @override
  String get modelIdRequiredTitle => 'Model ID は空にできません';

  @override
  String get modelIdRequiredDesc => '唯一の必須項目です。名前を空にすると ID が表示名になります。';

  @override
  String get contextSpecifyInvalid => '正の整数を入力してください。空欄や 0 は保存できません。';

  @override
  String get addModelSubtitle => '手動で追加する場合、必須は ID だけです';

  @override
  String get addModelIdHelper => '空欄では保存できません。名前が空なら ID を使います。';

  @override
  String get addModelDefaultsNote =>
      'プロトコル、コンテキストウィンドウ、機能スイッチは Auto / 既定のままです。まず追加して一度動かし、必要なものだけ固定してください。';

  @override
  String get modelNameOptionalHint => '空欄でも可';

  @override
  String get moveUp => '上へ移動';

  @override
  String get moveDown => '下へ移動';

  @override
  String get channelReorderFootnote => 'ホバーでハンドル表示 · ドラッグで並べ替え · 右クリックか Alt+↑/↓ でも可';

  @override
  String get noModelsConfiguredHint => '「モデル取得」で検出するか、手動で追加してください。';

  @override
  String get addModelManually => '手動で追加';

  @override
  String get selectAChannelHint => '左でチャネルを選ぶと、ここにそのモデルが表示されます。';

  @override
  String noModelsMatchQuery(String query) {
    return '「$query」に一致するモデルはありません';
  }

  @override
  String get noFeeGroupsHint => 'グループを作成し、モデルを割り当ててください。';

  @override
  String get noNewModelsFoundHint => 'このチャネルが返したモデルはすべて一覧にあります。';

  @override
  String get discoveryCapabilitiesNote =>
      '検出されたモデルは ID と種類だけを持ちます。機能、コンテキストウィンドウ、料金グループはモデルごとに設定します。';

  @override
  String deleteChannelTitle(String name) {
    return 'チャネル「$name」を削除しますか？';
  }

  @override
  String deleteChannelModelsNote(int count) {
    return 'モデル $count 件も削除されます';
  }

  @override
  String get deleteChannelBody =>
      'これらのモデルを使うワークベンチの設定は「モデル未選択」になります。送信済みのタスクには影響しません。使用記録はモデル名で残ります。';

  @override
  String get newFeeGroup => '新しいグループ';

  @override
  String get cachePriceBlankPlaceholder => '空欄 = 入力価格と同じ';

  @override
  String get fetchFailedTitle => '接続に失敗しました';

  @override
  String get channelDefaultFeeGroup => '既定の料金グループ';

  @override
  String get channelDefaultFeeGroupHint => 'このチャンネルに追加したモデルは、最初にこのグループに入ります';

  @override
  String get modelIdTakenTitle => 'このチャンネルには同じ Model ID がすでにあります';

  @override
  String get modelIdTakenDesc => 'Model ID はチャンネル内で一意である必要があります。ID を変えるか、すでにあるモデルを編集してください。';

  @override
  String get perSpec => '仕様別';

  @override
  String get specUnitImage => '枚あたり';

  @override
  String get specUnitSecond => '秒あたり';

  @override
  String get specUnitClip => '本あたり';

  @override
  String get specUnitSuffixImage => '/枚';

  @override
  String get specUnitSuffixSecond => '/秒';

  @override
  String get specUnitSuffixClip => '/本';

  @override
  String get specUnitNoteImage => '1 枚 = 1 単位';

  @override
  String get specUnitNoteSecond => '1 秒 = 1 単位';

  @override
  String get specUnitNoteClip => '1 本 = 1 単位';

  @override
  String get specUnitLabel => '単位';

  @override
  String get specDimSize => 'サイズ / 解像度';

  @override
  String get specDimQuality => '品質';

  @override
  String get specDimSeconds => '長さ（秒）';

  @override
  String get specAnyValue => '指定なし';

  @override
  String get specGroupImageSizes => '画像サイズ';

  @override
  String get specGroupVideoRes => '動画解像度';

  @override
  String get specOtherRates => 'その他の仕様';

  @override
  String get specOtherRatesSub => '未掲載のサイズ · 品質 · 長さ';

  @override
  String get specInputTitle => '入力画像';

  @override
  String get specInputSub => 'リクエストごとに送信する参照画像';

  @override
  String get specInputSubVideo => '先頭 / 末尾フレーム / 参照画像';

  @override
  String get specInputFreeHint => '無料枚数';

  @override
  String get specInputFreeSuffix => '枚無料';

  @override
  String get specInputFreeOnlyHint => '無料枚数だけが入力されています。単価がなければ入力画像は課金されず、この設定は無効です。';

  @override
  String get specInputPriceInvalid => '入力画像の単価が有効な非負の数値ではありません。保存前に修正してください。';

  @override
  String feeGroupInputSummary(String price) {
    return '入力 $price/枚';
  }

  @override
  String feeGroupInputFree(int n) {
    return '最初の $n 枚無料';
  }

  @override
  String get specAddRate => '料金を追加';

  @override
  String get specCustomValue => 'カスタム…';

  @override
  String get specCustomHint => '大文字小文字は正規化されます（2k → 2K）';

  @override
  String specPriceLabel(String suffix) {
    return '単価 \$$suffix';
  }

  @override
  String get specPricePlaceholder => '単価を入力';

  @override
  String get specPriorityRule => '空欄は「指定なし」。複数行に一致する場合は条件の多い行を優先します。';

  @override
  String specPriceMissing(int n) {
    return '$n 行目の単価が未入力です。保存前に入力してください。';
  }

  @override
  String specDuplicateRow(int a, int b, String cond) {
    return '$a 行目と $b 行目の条件が同じです（$cond）。1 行削除するか条件を変えてください。';
  }

  @override
  String get specOtherBlankHint => '未設定の仕様は、単価が入力されるまで料金不完全として表示されます。';

  @override
  String get specOnlyOtherHint => '「その他の仕様」だけの場合は「回数別」と同じ動作です。';

  @override
  String get specSwitchToRequest => '回数別に切り替え';

  @override
  String specSummary(String unit, int n, String min, String max) {
    return '$unit · $n 段階 · $min–$max';
  }

  @override
  String specSummaryEmpty(String unit) {
    return '$unit · 0 段階';
  }

  @override
  String get specOtherZero => 'その他の仕様は単価未設定';

  @override
  String get modelCardBilling => '課金';

  @override
  String get specUnitSuffixRequest => '/回';

  @override
  String get filterFeeGroups => '料金グループを絞り込む…';

  @override
  String get reorderFeeGroups => '並べ替え';

  @override
  String get feeGroupPickTitle => '編集するグループを選択';

  @override
  String get feeGroupPickText => 'グループカードか編集ボタンを押すと、ここにエディタが開きます。「新しいグループ」もここに開きます。';

  @override
  String get feeGroupReorderTitle => '左のハンドルをドラッグして並べ替え';

  @override
  String get feeGroupReorderText => '順序はモデル・チャンネル編集の料金グループ選択にも反映されます。離すと保存されます。';

  @override
  String get feeGroupReorderNote => '絞り込み中は並べ替えできません。離すと順序が保存されます。';

  @override
  String get feeGroupReorderHint => 'グループを長押ししてドラッグ。離すと順序が保存されます。';

  @override
  String get deleteGroup => 'グループを削除';

  @override
  String deleteFeeGroupInUse(int count) {
    return '$count 個のモデルが料金グループなしになります。';
  }

  @override
  String get editGroupTitle => 'グループを編集';

  @override
  String get feeGroupNamePlaceholder => 'グループ名を入力';

  @override
  String get tokenPriceHint => '100万トークン当たりの単価。テキストキャッシュが空欄の場合は入力単価を使用します。画像単価は下で設定します。';

  @override
  String get discardChangesTitle => '未保存の変更を破棄しますか？';

  @override
  String get discardChangesBody => '別のグループに切り替えると、ここでの変更は失われます。';

  @override
  String get discard => '破棄';

  @override
  String get modelsUsingGroup => '使用中のモデル';

  @override
  String get sortModels => '並べ替え';

  @override
  String get modelSortDefault => '既定の順序';

  @override
  String get modelSortDefaultHint => 'チャンネルから取得した順序、または手動で並べた順序';

  @override
  String get modelSortName => '名前';

  @override
  String get modelSortKind => '種類';

  @override
  String get modelSortAdded => '追加日時';

  @override
  String get sortAscending => '昇順';

  @override
  String get sortDescending => '降順';

  @override
  String modelSortTooltip(String key, String direction) {
    return '並べ替え：$key · $direction';
  }

  @override
  String get modelGroupByChannel => 'チャンネルごとにグループ化';

  @override
  String get modelGroupByChannelHint => 'オフにすると、すべてのチャンネルのモデルが 1 つのリストになります';

  @override
  String get routeGeminiInteractions => 'Interactions';

  @override
  String get protocolGeminiInteractions => 'Gemini · Interactions';

  @override
  String get routeDashScopeShort => 'DashScope';

  @override
  String get routeDashScopeFull => 'DashScope ネイティブ';

  @override
  String get routeSectionTitle => 'ルート';

  @override
  String get routeScopeModel => 'モデル';

  @override
  String routeScopeThisRoute(String route) {
    return 'このルート · $route';
  }

  @override
  String get routePrimarySuffix => 'メイン';

  @override
  String channelMergeBannerTitle(int count) {
    return '$count 組のチャンネルを統合できます';
  }

  @override
  String get channelMergeBannerReason => '同じプラットフォーム・ホスト・キーで、プロトコルだけが異なります';

  @override
  String get channelMergeBannerAction => '確認';

  @override
  String get mergeDialogTitle => 'チャンネルを統合';

  @override
  String mergeDialogProgress(int index, int total, String platform, String host) {
    return '$index / $total · $platform · $host';
  }

  @override
  String get mergeKeep => '残す';

  @override
  String get mergeAbsorb => '統合後に削除';

  @override
  String get mergeRoutesAfter => '統合後のルート';

  @override
  String get mergeRouteAdded => '統合';

  @override
  String mergeReferencesNote(String what, String channel) {
    return '$whatが残すモデルを指すようになります。統合したモデルは「$channel」側の名前・料金グループ・コンテキスト設定を保ちます。';
  }

  @override
  String mergeReferencesNone(String channel) {
    return '統合で消えるモデルを指す保存済みの項目はありません。統合したモデルは「$channel」側の名前・料金グループ・コンテキスト設定を保ちます。';
  }

  @override
  String mergeRefSelections(int count) {
    return '選択中のモデル $count 件';
  }

  @override
  String mergeRefRecords(int count) {
    return '$count 件の使用記録';
  }

  @override
  String mergeRefLinks(int count) {
    return 'アシスタントの会話内の $count 件のモデルリンク';
  }

  @override
  String get mergeRefSeparator => '、';

  @override
  String get mergeRefLast => 'と';

  @override
  String mergeModelJoin(String route) {
    return '同名モデルを統合 · $route のパラメータを引き継ぎ';
  }

  @override
  String get mergeModelJoinMedia => '同名モデルを統合';

  @override
  String mergeModelMove(String route) {
    return '移動 · $route に固定';
  }

  @override
  String get mergeIrreversible => '統合は元に戻せません。キーの一致はこの端末のメモリ内で比較しており、キー自体は表示も記録もしません。';

  @override
  String get mergeSkip => 'このグループをスキップ';

  @override
  String get mergeConfirm => '統合';

  @override
  String get mergeDone => 'チャンネルを統合しました';

  @override
  String get routeHost => 'ホスト';

  @override
  String get routeHostHint => 'スキームとホスト、ポートまで。各ルートのパスは下で設定します。';

  @override
  String get routeTableCaption => 'プロトコルごとに 1 本まで · 先頭がメイン';

  @override
  String routePathDefault(String path) {
    return '既定 $path';
  }

  @override
  String routePathEdited(String path) {
    return '変更済み · 既定 $path';
  }

  @override
  String get routePathOwnHost => '独自ホスト';

  @override
  String routePathHostItself(String path) {
    return 'ホストそのもの · 既定 $path';
  }

  @override
  String get routePathHostItselfHint => '（ホストそのもの）';

  @override
  String get routeUseHostItself => 'ホストそのものを使う';

  @override
  String get routeRestoreDefault => '既定に戻す';

  @override
  String get routeOfficialLocked => '公式アドレス（固定）';

  @override
  String get routeTest => 'このルートをテスト';

  @override
  String get routeMakePrimary => 'メインにする';

  @override
  String get routeIsPrimary => 'すでにメインです';

  @override
  String get routeRemove => 'このルートをオフ';

  @override
  String routeEnable(String route) {
    return '$route を有効にする';
  }

  @override
  String routeInUse(int count) {
    return '$count 個のモデルが使用中のためオフにできません';
  }

  @override
  String get routeOnlyOne => 'チャンネルには少なくとも 1 本のルートが必要です';

  @override
  String routePinnedSnack(int count, String route) {
    return '$count 個のモデルは $route のままです';
  }

  @override
  String routeMovedSnack(int count, String route) {
    return '$count 個のモデルを $route に移しました：元のルートが削除されたため';
  }

  @override
  String get routesToCreate => '作成するルート';

  @override
  String get routeFeatureWebSearch => 'ウェブ検索';

  @override
  String get routeFeaturePromptCache => 'プロンプトキャッシュ';

  @override
  String get routesToCreateHint => '使わないものは後でチャンネル編集からオフにできます';

  @override
  String get routeKeyShared => '1 つのキーをすべてのルートで共有します';

  @override
  String routeWizardNote(String route) {
    return '新しいモデルはメインルート（$route）を使います。別のルートにするにはモデル編集上部のルートバーで切り替えます。パラメータはルートごとに独立です。';
  }

  @override
  String routeSwitchTitle(String route) {
    return '$route に切り替え · 次のパラメータが変わります';
  }

  @override
  String get routeSwitchUnset => '未設定 · 送信しない';

  @override
  String routeSwitchNote(String route) {
    return '$route のパラメータはそのルートに残り、戻すと元どおりになります。Web 検索はモデルの許可で、ルートでは変わりません。';
  }

  @override
  String get routeSwitchConfirm => '切り替え';

  @override
  String get routeWebSearchPerRoute => 'ルート別';

  @override
  String get routeWebSearchNotSent => '現在のルートは Web 検索を送信しません。スイッチはオンのまま、送信できるルートで有効になります。';

  @override
  String get routeWebSearchSends => 'このルートで送信されます';

  @override
  String get routeWebSearchCannot => 'このルートでは送信できません';

  @override
  String get routeWebSearchUntested => '送信はしますが、このプラットフォームでは未検証です';

  @override
  String get routeWebSearchUntestedNote =>
      '現在のルートはウェブ検索を送信しますが、このプラットフォームが実行するかは未検証です。返信に検索の形跡がなければ、検証済みのルートに切り替えてください。';

  @override
  String get platformDashScope => 'Alibaba DashScope';

  @override
  String get platformCustom => 'カスタム';

  @override
  String get routePrimaryCantRemove => 'メインルートはオフにできません。先に別のルートをメインにしてください';

  @override
  String get routeEnableShort => '有効にする';

  @override
  String mergeFailed(String error) {
    return '統合に失敗しました。何も変更していません：$error';
  }

  @override
  String get mediaTokenPrices => '画像トークン単価';

  @override
  String get mediaPriceUnknown => '空欄は不明、0 は無料です。テキストには上の入出力単価を使用します。';

  @override
  String get mediaImageInput => '画像入力';

  @override
  String get mediaImageCache => '画像キャッシュ入力';

  @override
  String get mediaImageOutput => '画像出力';

  @override
  String get mediaVideoInput => '入力動画 · USD/秒';

  @override
  String get mediaVideoPriceHint => '入力動画の単価は出力解像度と品質で選択します。未設定の料金は不完全として表示します。';

  @override
  String get channelTokenPlan => 'Token Plan を使用';

  @override
  String get channelTokenPlanHint => '生成とポーリングにはチャネルのキーを、ローカル素材には専用のアップロード認証情報を使います。';

  @override
  String get channelUploadEndpoint => '素材アップロード URL';

  @override
  String get channelUploadKey => '素材アップロード API キー';

  @override
  String get channelUploadAccountHint =>
      'ファイルのアップロードには北京リージョンの通常の Model Studio キーを使用します。同じ内容のファイルを再利用し、ダウンロードリンクを更新します。ファイルはアカウントに保持され、タスク完了後にファイル管理で削除できます。';

  @override
  String get channelUploadRequired => '専用アップロード API キーと、Token Plan 以外の有効な HTTPS URL を入力してください。';

  @override
  String get modelPresetLabel => '内蔵モデルプリセット';

  @override
  String modelPresetMatched(String name) {
    return '一致：$name';
  }

  @override
  String modelPresetApplied(String name) {
    return '適用済み：$name';
  }

  @override
  String get modelPresetNone => '一致する内蔵モデルがありません。手動でプリセットを選択できます';

  @override
  String get modelPresetApply => '適用';

  @override
  String get modelPresetChoose => 'プリセット選択';

  @override
  String get modelPresetPickerTitle => '内蔵モデルプリセットを選択';

  @override
  String get modelPresetSearchHint => 'モデル名・ID・プロバイダーで検索…';

  @override
  String get modelPresetThinkingTag => '思考対応';

  @override
  String get modelPresetDefaultPricingNote => '料金グループ未設定時は公式 API の既定単価が自動適用されます。';

  @override
  String get feeGroupLoadOfficialPreset => '公式単価を読み込む';

  @override
  String get feeGroupPresetPickerTitle => '公式 API 単価プリセット';

  @override
  String get modelDefaultPricingShort => '公式デフォルト料金';

  @override
  String modelPresetReferencePrice(String price) {
    return '公式参考単価：$price';
  }

  @override
  String get tokenBudget => 'トークン予算';

  @override
  String get behaviorAndExtensions => '動作と拡張';

  @override
  String get supportsMultimodalInput => '画像・動画入力に対応（マルチモーダル）';

  @override
  String get supportsMultimodalInputDesc => '有効にするとマルチモーダルとして分類され、プロンプトアシスタントの画像認識やAIリネームで利用できます。';

  @override
  String get reasoningEffortNotSupportedShort => 'このモデルまたはプロトコルは推論パラメータに非対応';

  @override
  String get transportCompatibility => '通信互換性';

  @override
  String get transportStreamIgnoredShort => '無視';

  @override
  String transportSummary(String stream, String standard) {
    return 'ストリーム $stream · 標準 $standard';
  }

  @override
  String get mediaModelChatControlsHiddenNote =>
      '画像・動画モデルは会話コンテキスト、エージェント読込、テキスト推論を使用しないため、関連しない設定を非表示にしています。';

  @override
  String get prompts => 'プロンプト';

  @override
  String get promptLibrary => 'プロンプトライブラリ';

  @override
  String get newPrompt => '新しいプロンプト';

  @override
  String get editPrompt => 'プロンプトを編集';

  @override
  String get noPromptsSaved => 'プロンプトが保存されていません';

  @override
  String get createFirstPrompt => '最初のプロンプトを作成';

  @override
  String get deletePromptConfirmTitle => 'プロンプトを削除しますか？';

  @override
  String deletePromptConfirmMessage(String title) {
    return '「$title」を削除してもよろしいですか？';
  }

  @override
  String get title => 'タイトル';

  @override
  String get tagCategory => 'タグ（カテゴリ）';

  @override
  String get promptContent => 'プロンプトの内容';

  @override
  String get userPrompts => 'ユーザープロンプト';

  @override
  String get refinerPrompts => 'リファイナープロンプト';

  @override
  String get systemTemplates => 'システムテンプレート';

  @override
  String get templateType => 'テンプレートタイプ';

  @override
  String get typeRename => '一括名前変更';

  @override
  String get typeRefiner => 'プロンプトリファイナー';

  @override
  String get categoriesTab => 'カテゴリ';

  @override
  String get addCategory => 'カテゴリを追加';

  @override
  String get editCategory => 'カテゴリを編集';

  @override
  String get library => 'ライブラリ';

  @override
  String get refiner => 'リファイナー';

  @override
  String get selectionMode => '選択モード';

  @override
  String nSelected(int count) {
    return '$count 件を選択';
  }

  @override
  String get categorize => '分類';

  @override
  String get bulkCategorize => '一括分類';

  @override
  String get selectCategoriesToApply => '選択したプロンプトに適用するカテゴリを選択：';

  @override
  String deleteNPromptsConfirm(int count) {
    return '$count 件のプロンプトを削除しますか？';
  }

  @override
  String get actionCannotBeUndone => 'この操作は取り消せません。';

  @override
  String deleteCategoryConfirmMessage(String name) {
    return 'カテゴリ「$name」を削除しますか？プロンプトは General に移動されます。';
  }

  @override
  String get moveToTop => '先頭へ移動';

  @override
  String get moveToBottom => '末尾へ移動';

  @override
  String get addSystemTemplateHint => 'リファイナーまたは一括名前変更用のシステムテンプレートをここに追加します。';

  @override
  String importFailed(String error) {
    return 'インポートに失敗しました：$error';
  }

  @override
  String get newTemplate => '新しいテンプレート';

  @override
  String get reorderDisabledWhileFiltered => 'フィルターまたは検索中は並べ替えできません';

  @override
  String get matchModeLabel => '一致';

  @override
  String get matchAny => 'いずれか';

  @override
  String get matchAllTags => 'すべて';

  @override
  String promptFilterSummary(int count, int matches) {
    return '$count 個のカテゴリで絞り込み · $matches 件一致';
  }

  @override
  String get promptEditorSubtitle => '保存するとワークベンチからワンクリックで適用できます';

  @override
  String get categoryColorHint => '色はカテゴリを見分けるためだけに使います';

  @override
  String promptCount(int count) {
    return '$count 件のプロンプト';
  }

  @override
  String get categoryDeleteNote => 'カテゴリを削除すると、そのプロンプトは General に移り、削除はされません。';

  @override
  String importFileSummary(String file, int count) {
    return '$file · $count 件';
  }

  @override
  String importMergeDetail(int current) {
    return '既存の $current 件を残し、重複しないものを追加';
  }

  @override
  String importReplaceDetail(int current, int count) {
    return '既存の $current 件を削除し、ファイルの $count 件だけを残す';
  }

  @override
  String get promptLibraryEmptyHint => 'ワークベンチでよく使うプロンプトを保存すれば、次からワンクリックで適用できます。';

  @override
  String get colorPresets => 'プリセット';

  @override
  String get presetOutput => '出力';

  @override
  String get presetOutputPrompt => 'プロンプト';

  @override
  String get presetOutputAnalysis => '分析テキスト';

  @override
  String get presetOutputAnalysisShort => '分析';

  @override
  String get presetOutputPromptHelp => 'アシスタントは結果をバージョン付きのプロンプトカードとして渡し、ワンクリックでワークベンチに適用できます。';

  @override
  String get presetOutputAnalysisHelp =>
      'アシスタントはこのプリセットが定める構成で会話の中に直接回答し、結果はコピーできます。明示的に頼めば、プロンプトも別に出せます。';

  @override
  String get settings => '設定';

  @override
  String get appearance => '外観';

  @override
  String get connectivity => '接続性';

  @override
  String get application => 'アプリケーション';

  @override
  String get proxySettings => 'プロキシ設定';

  @override
  String get enableProxy => 'グローバルプロキシを有効にする';

  @override
  String get proxyUrl => 'プロキシURL (ホスト:ポート)';

  @override
  String get proxyUsername => 'プロキシユーザー名 (オプション)';

  @override
  String get proxyPassword => 'プロキシパスワード (オプション)';

  @override
  String get language => '言語';

  @override
  String get themeAuto => '自動';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get themeColor => 'テーマカラー';

  @override
  String get themeColorHintCards =>
      '各カードの左半分がライトモード、右半分がダークモードで、ボタン・スイッチ・選択行はそのモードで実際に描かれる色で表示されます。2 つの色は別々に調整済みです。ライトはやや深めで白い文字が読め、ダークはやや明るく鮮やかで、その上の文字は同系色の濃いインクになります。';

  @override
  String get themeColorHintDots =>
      '各テーマカラーには調整済みの 2 色があります。ライトモードでは深い方、ダークモードでは明るく鮮やかな方が使われます。長押しで色の値を確認できます。';

  @override
  String themeColorPair(String light, String dark) {
    return 'ライト $light · ダーク $dark';
  }

  @override
  String get themeColorCustom => 'カスタム…';

  @override
  String get font => 'フォント';

  @override
  String get fontSystem => 'システムデフォルト';

  @override
  String get fontDownloadTitle => 'フォントをダウンロード';

  @override
  String get fontDownloadPrompt => 'このフォントはアプリに同梱されていないため、使用する前に一度ダウンロードする必要があります。';

  @override
  String get fontDownloadAction => 'ダウンロード';

  @override
  String get fontDownloading => 'フォントをダウンロード中…';

  @override
  String get fontDownloadFailed => 'フォントのダウンロードに失敗しました。接続を確認して再試行してください。';

  @override
  String get renderingGpu => '描画に使用中のGPU';

  @override
  String get renderingGpuUnavailable => '取得できませんでした';

  @override
  String get openGraphicsSettings => 'Windowsのグラフィック設定';

  @override
  String get reduceVisualEffects => '視覚効果を減らす';

  @override
  String get reduceVisualEffectsDesc => 'ぼかし効果を無効にして、内蔵GPUや低性能GPUでも滑らかに動作させます。';

  @override
  String get endpointUrl => 'エンドポイントURL';

  @override
  String get apiKey => 'APIキー';

  @override
  String get outputDirectory => '出力ディレクトリ';

  @override
  String get notSet => '未設定';

  @override
  String get dataManagement => 'データ管理';

  @override
  String get exportSettings => '設定をエクスポート';

  @override
  String get importSettings => '設定をインポート';

  @override
  String get openAppDataDirectory => 'アプリデータディレクトリを開く';

  @override
  String get mcpServerSettings => 'MCPサーバー設定';

  @override
  String get enableMcpServer => 'MCPサーバーを有効にする';

  @override
  String get port => 'ポート';

  @override
  String get resetAllSettings => 'すべての設定をリセット';

  @override
  String get confirmReset => 'すべての設定をリセットしますか？';

  @override
  String get resetWarning => 'これにより、すべての設定、モデル、追加されたフォルダが削除されます。この操作は元に戻せません。';

  @override
  String get resetEverything => 'すべてをリセット';

  @override
  String get settingsExported => '設定が正常にエクスポートされました';

  @override
  String get settingsImported => '設定が正常にインポートされました';

  @override
  String get exportOptions => 'エクスポートオプション';

  @override
  String get includeDirectories => 'ディレクトリ設定を含める';

  @override
  String get includeDirectoriesDesc => 'ワークベンチ/ブラウザのディレクトリと出力パス';

  @override
  String get includePrompts => 'プロンプトを含める';

  @override
  String get includePromptsDesc => 'ユーザーおよびシステムのプロンプトライブラリ';

  @override
  String get includeUsage => '使用状況メトリクスを含める';

  @override
  String get includeUsageDesc => 'APIトークン消費履歴';

  @override
  String get exportNow => '今すぐエクスポート';

  @override
  String get importOptions => 'インポートオプション';

  @override
  String get notInBackup => 'バックアップファイルで利用できません';

  @override
  String get importSettingsConfirm =>
      'これにより、現在のすべてのモデル、チャンネル、カテゴリが置き換えられます。\n\n注意：スタンドアロンのプロンプトライブラリはこのインポートの影響を受けません。プロンプトデータ管理にはプロンプト画面を使用してください。';

  @override
  String get importAndReplace => 'インポートして置換';

  @override
  String get importErrorPromptsOnly =>
      'これはプロンプトライブラリのエクスポートファイルであり、完全なバックアップではありません。プロンプト画面からインポートしてください。';

  @override
  String get importErrorNotABackup => 'このファイルは有効なバックアップではありません。「設定をエクスポート」で作成したファイルを選択してください。';

  @override
  String get importErrorNewerSchema => 'このバックアップは新しいバージョンのアプリで作成されました。アプリを更新してからインポートしてください。';

  @override
  String get importMode => 'インポートモード';

  @override
  String get merge => 'マージ';

  @override
  String get replaceAll => 'すべて置換';

  @override
  String get portableMode => 'ポータブルモード';

  @override
  String get portableModeDesc => 'データベースとキャッシュをアプリケーションフォルダに保存します（再起動が必要）';

  @override
  String get restartRequired => '再起動が必要です';

  @override
  String get restartMessage => 'データストレージの場所の変更を適用するには、アプリケーションを再起動する必要があります。';

  @override
  String get enableNotifications => 'システム通知を有効にする';

  @override
  String get runSetupWizard => 'セットアップウィザードを実行';

  @override
  String get clearTempFiles => '一時ファイルを削除';

  @override
  String get clearCookieHistory => 'Cookie 履歴を消去';

  @override
  String get clearCookieHistoryNote => 'ダウンローダーが記憶したサイトの Cookie';

  @override
  String get clearCookieHistoryConfirm =>
      'ダウンローダーが記憶したサイトの Cookie をすべて消去しますか？キューに追加済みのダウンロードには影響しません。';

  @override
  String get cookieHistoryCleared => 'Cookie 履歴を消去しました。';

  @override
  String get clearTempFilesConfirmTitle => '一時ファイルを削除しますか？';

  @override
  String clearTempFilesConfirmMessage(String size) {
    return 'マスク、切り抜きのコピー、ダウンローダーのキャッシュ、動画サムネイル $size を削除します。一時ワークスペース内でこれらを参照している項目も併せて取り除かれます。ご自身のフォルダ内のファイルはそのままです。';
  }

  @override
  String tempFilesCleared(String size) {
    return '$size を解放しました。';
  }

  @override
  String get enableApiDebug => 'APIデバッグログを有効にする';

  @override
  String get apiDebugDesc =>
      'トラブルシューティングのために生のAPIリクエストとレスポンスをファイルに記録します。警告：マスクされていない場合、APIキーなどの機密データが記録される可能性があります。';

  @override
  String get openLogFolder => 'ログフォルダを開く';

  @override
  String get iosOutputRecommend => '推奨：iOSではデフォルトのままにしてください。アプリのフォルダは「ファイル」アプリで表示されます。';

  @override
  String get knowledgeBaseFolder => 'ナレッジベースフォルダ';

  @override
  String get kbOpenFolder => 'フォルダを開く';

  @override
  String get kbInvalidDir => 'フォルダが見つかりません';

  @override
  String get kbMissingEntry => 'フォルダに README.md が見つかりません';

  @override
  String get assistantContextRatio => 'アシスタント要約しきい値';

  @override
  String get assistantContextRatioDesc =>
      'プロンプトアシスタントは、コンテキスト使用量がモデルのウィンドウのこの割合に達すると会話を要約し、作業を続ける余地を空けます。コンテキストウィンドウが設定されたモデルにのみ適用されます。';

  @override
  String get kbSubAgent => 'ナレッジベース・サブエージェント';

  @override
  String get kbSubAgentDesc =>
      'アシスタントがナレッジベースの調査をサブエージェントに委任できるようにします。サブエージェントは独立したコンテキストでファイルを読み、メインの会話を軽く保ちます。実験的機能。';

  @override
  String get kbSubAgentModel => 'サブエージェントのモデル';

  @override
  String get kbSubAgentModelFollow => 'セッションのモデルに従う';

  @override
  String get kbSubAgentModelMissing => 'バインドされたモデルは存在しません。再選択するまで委任は無効になります。';

  @override
  String get assistantRetention => 'アシスタント会話の保持数';

  @override
  String get assistantRetentionDesc => 'この数を超えた古いプロンプトアシスタントの会話は自動的に削除されます';

  @override
  String get about => 'アプリについて';

  @override
  String aboutVersion(Object version) {
    return 'バージョン $version';
  }

  @override
  String get aboutGithubRepo => 'GitHub リポジトリ';

  @override
  String get aboutViewSource => 'ソースコードとリリースを表示';

  @override
  String get aboutPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get aboutPrivacyPolicyNote => 'データの利用・保存・共有について';

  @override
  String get aboutLicense => 'ライセンス';

  @override
  String aboutCopyright(Object year, Object holder) {
    return 'Copyright © $year $holder. MITライセンスの下で公開されています。';
  }

  @override
  String aboutVersionBuild(Object version, Object build) {
    return 'バージョン $version · ビルド $build';
  }

  @override
  String get aboutChangelog => '変更履歴';

  @override
  String get aboutChangelogNote => '各リリースの変更点';

  @override
  String get aboutThirdParty => 'サードパーティライセンス';

  @override
  String get aboutThirdPartyNote => 'このアプリが使用しているオープンソースコンポーネント';

  @override
  String get aboutFeedback => '問題を報告';

  @override
  String get aboutFeedbackNote => '送信前に下の実行情報とログの抄録を添付してください';

  @override
  String get aboutActionOpen => '開く';

  @override
  String get aboutActionView => '表示';

  @override
  String get aboutRuntime => '実行情報';

  @override
  String get aboutRuntimeHint => '問題を報告するときはこのブロックをそのまま issue に貼り付けてください。';

  @override
  String get aboutRuntimeCopied => '実行情報をコピーしました';

  @override
  String get aboutMetaVersion => 'バージョン';

  @override
  String get aboutMetaEngine => 'エンジン';

  @override
  String get aboutMetaPlatform => 'プラットフォーム';

  @override
  String get aboutMetaDataDir => 'データディレクトリ';

  @override
  String get aboutModelNotice => 'このアプリはモデルの重みを含みません。生成物の権利帰属とコンプライアンスは各プロバイダーの利用規約に従います。';

  @override
  String get themeMode => 'テーマモード';

  @override
  String get visualEffects => 'エフェクト';

  @override
  String get settingsGroupNotifications => '通知とログ';

  @override
  String get settingsGroupDirectories => 'ディレクトリ';

  @override
  String get settingsGroupAssistant => 'アシスタント';

  @override
  String get customAccentTitle => 'カスタムテーマカラー';

  @override
  String get customAccentHint => 'リングをドラッグするか hex 値を貼り付け';

  @override
  String get customAccentDerived => '導出されたペア';

  @override
  String get customAccentPassed => '白文字で読めます。ボタンは白文字のままです。';

  @override
  String get customAccentInkFallback => 'この色では白文字が読みにくいため、ボタンは同じ色相の濃いインクを使います。';

  @override
  String get customAccentFailed => 'この色はコントラストの基準を満たせません。';

  @override
  String get fontFollowSystem => 'OS に従う';

  @override
  String get fontNotDownloaded => '未ダウンロード';

  @override
  String get fontDownloadedOffline => 'ダウンロード済み · オフラインで利用可';

  @override
  String get languageFollowSystem => 'システムの言語に従う';

  @override
  String get exportSettingsNote => 'ディレクトリ・プロンプト・使用記録は任意。API キーは含まれません';

  @override
  String get clearTempFilesNote => 'マスク · 切り抜きのコピー · ダウンローダーのキャッシュ · 動画サムネイル';

  @override
  String get resetAllSettingsNote => '初回起動の状態に戻します';

  @override
  String get resetIrreversible => '元に戻せません';

  @override
  String get proxyAppliesToAll => 'すべてのチャネルのリクエストに適用';

  @override
  String get notificationsDesc => 'タスクの完了・失敗時に通知します';

  @override
  String get mcpServerDesc => '外部ツールから MCP 経由でこのアプリを呼び出せるようにします';

  @override
  String get mcpComingSoon => '近日公開（このバージョンでは未実装）';

  @override
  String get mcpLocalDescription =>
      'アプリの起動中、ローカルのエージェントが設定済みモデルで画像や動画を生成できます。プロバイダーの料金が発生する場合があります。';

  @override
  String get mcpDesktopOnly => 'MCP サーバーはデスクトップで利用できます。';

  @override
  String get mcpRunning => '実行中';

  @override
  String get mcpStopped => '停止中';

  @override
  String get mcpChanging => 'サーバーを更新中…';

  @override
  String get mcpInvalidPort => '1024〜65535 のポートを指定してください。';

  @override
  String get mcpInvalidFolder => '各行に既存フォルダーの絶対パスを入力してください。';

  @override
  String get mcpPortBusy => 'サーバーを起動できません。使用可能なポートを選び、再適用してください。';

  @override
  String get mcpSettingsError => 'MCP 設定を更新できませんでした。再試行してください。';

  @override
  String get mcpReferenceFolders => '参照素材の読み取りを許可するフォルダー';

  @override
  String get mcpFoldersHint => '絶対パスを1行ずつ入力。/folder/* は直下のみ、/folder/** または /folder は配下すべて。空欄は許可なし。';

  @override
  String get mcpCredentialNote =>
      '接続設定には秘密のアクセストークンが含まれます。信頼できるエージェントにのみ共有してください。トークンを更新すると既存の接続が切断されます。';

  @override
  String get mcpApply => '設定を適用';

  @override
  String get mcpCopyConfiguration => '接続設定をコピー';

  @override
  String get mcpCopied => 'コピーしました';

  @override
  String get mcpRotateToken => 'トークンを更新';

  @override
  String get mcpTaskOrigin => '外部エージェント · MCP';

  @override
  String get gptImageGenerationSettings => '画像生成';

  @override
  String get gptImageTimeout => 'GPT Image のタイムアウト';

  @override
  String get gptImageTimeoutDesc =>
      'この時間を超えると応答の遅延を通知します。キャンセルするまで待機を続け、遅れて届いた結果も保存します。新しいリクエストに適用されます。';

  @override
  String gptImageTimeoutMinutes(int minutes) {
    return '$minutes 分';
  }

  @override
  String get aiConsentTitle => 'AI データ共有';

  @override
  String get aiConsentRecipient => '実際の送信先';

  @override
  String aiConsentConfiguredService(String address) {
    return '設定されたサービス：$address';
  }

  @override
  String aiConsentProxy(String address) {
    return 'プロキシ：$address';
  }

  @override
  String get aiConsentData =>
      '利用する機能に応じて、プロンプトと会話履歴、選択した画像とマスク、動画と音声、ファイル名とローカルパス、ナレッジの抜粋、ツールの結果が送信される場合があります。API キーは認証に使用され、送信先には IP アドレスなどの通信情報も伝わります。';

  @override
  String get aiConsentPurpose =>
      'このサービスは生成、アシスタント、プロンプト改善、AI 名前変更に使用されます。一括処理、再試行、再開したタスク、MCP からの要求も対象です。モデル取得、処理状況の確認、結果の取得でも接続します。';

  @override
  String get aiConsentConsequences =>
      '許可はこのインストールでサービスと送信先ごとに保存されます。カスタム URL や中継サービスの運営者はモデル提供元とは限らず、その運営者のデータ保持・学習ポリシーが適用されます。「設定 → このアプリについて」で許可を撤回すると以後の要求を停止できますが、送信済みデータは取り消せません。';

  @override
  String get aiConsentDecline => '拒否';

  @override
  String get aiConsentAllow => '共有を許可';

  @override
  String get aiConsentManageNote =>
      '撤回すると以後の AI 要求を停止します。送信済みデータは取り消せません。「次回確認」は同意画面を再び表示する設定です。停止したタスクは手動で再試行してください。許可はバックアップやデータ移行から引き継がれません。';

  @override
  String get aiConsentEmpty => 'AI データ共有の決定はまだありません。最初の接続前に同意を確認します。';

  @override
  String get aiConsentAllowed => '許可済み';

  @override
  String get aiConsentBlocked => 'ブロック中';

  @override
  String get aiConsentRevoke => '撤回';

  @override
  String get aiConsentAskAgain => '次回確認';

  @override
  String get aiConsentSaveFailed => '決定を保存できません。このセッションでは要求をブロックします。終了前に再試行してください。';

  @override
  String get aiConsentBlockedError => 'AI データ共有はブロックされています。「設定 → このアプリについて」で許可を確認してから再試行してください。';

  @override
  String get safetySettingsStoreDesc =>
      '対応する Gemini インターフェースのみに適用されます。このビルドでは中程度以上のフィルタが必須で、過去のタスク設定にも適用されます。Veo/Imagen や他のサービスのフィルタはここでは検証できません。';

  @override
  String get safetyUnlockTitle => '編集のロックを解除';

  @override
  String get safetyUnlockWarning =>
      'フィルタを弱めると有害または露骨な内容に接する可能性があります。この設定は安全な結果を保証せず、他のサービスのポリシーも変更しません。影響を理解してから確認してください。解除だけでは値の変更やタスクの再試行は行いません。';

  @override
  String get safetyUnlockConfirm => '理解して解除';

  @override
  String get contentSafetyReport => 'コンテンツの問題を報告';

  @override
  String get contentSafetyReportNote =>
      '有害な生成内容については Joycai（joycai@joycai.cn）に、問題の説明、アプリのバージョン、サービス／モデルをお知らせください。API キー、私的なファイル、違法な画像は送信しないでください。自動で添付・送信することはありません。';

  @override
  String get contentSafetyEmail => 'メールを作成';

  @override
  String get contentSafetyCopyEmail => 'メールアドレスをコピー';

  @override
  String get contentSafetyEmailCopied => 'メールアドレスをコピーしました';

  @override
  String get contentSafetyEmailFailed => 'メールアプリを開けませんでした。アドレスをコピーして手動で報告してください。';

  @override
  String get macFullDiskAccess => 'フルディスクアクセス';

  @override
  String get macFullDiskAccessDescription =>
      'フォルダへのアクセスにはシステムの選択画面での許可が必要です。許可済みのフォルダが macOS のプライバシー保護で制限される場合は、必要に応じてフルディスクアクセスを有効にできます。';

  @override
  String get macFullDiskAccessHelp => '許可の手順を表示';

  @override
  String get macFullDiskAccessInstructions =>
      '「システム設定 → プライバシーとセキュリティ → フルディスクアクセス」でこのアプリを追加し、有効にしてください。再起動を求められた場合は従ってください。この権限は保護されたデータへのアクセスを許可しますが、App Sandbox を解除したり、フォルダの許可を代替したりするものではありません。';

  @override
  String get macOpenSystemSettings => 'システム設定を開く';

  @override
  String get macPrivacySettingsOpenFailed =>
      'システム設定を開けませんでした。「プライバシーとセキュリティ → フルディスクアクセス」を手動で開いてください。';

  @override
  String get macAuthorizedFolders => '許可済みのフォルダ';

  @override
  String get macAuthorizedFoldersDesc =>
      'このアプリに保存されている macOS のフォルダアクセス許可を確認・取り消しできます。機能の設定からパスを削除しただけではシステム許可は取り消されません。';

  @override
  String get macManageAuthorizedFolders => '許可を管理';

  @override
  String get macNoAuthorizedFolders => '現在保存されている外部フォルダの許可はありません。';

  @override
  String get macAuthorizedFolderReadOnly => '読み取り専用';

  @override
  String get macRevokeFolderAccess => '取り消す';

  @override
  String get macRevokeAllFolderAccess => 'すべて取り消す';

  @override
  String get macAuthorizedFoldersLoadFailed => '保存済みのフォルダ許可を読み込めませんでした。';

  @override
  String get macAuthorizedFoldersRevokeFailed => 'フォルダの許可を取り消せませんでした。';

  @override
  String get macAuthorizedFolderRevoked => 'フォルダの許可を取り消しました';

  @override
  String get macAuthorizedFoldersRevokedAll => 'すべてのフォルダ許可を取り消しました';

  @override
  String get proxyStatusEnabled => '有効';

  @override
  String get proxyStatusDisabled => 'オフ';

  @override
  String get proxyOptionalTag => '任意';

  @override
  String get proxyTestConnection => '接続テスト';

  @override
  String get proxyTesting => 'テスト中…';

  @override
  String proxyTestSuccess(int ms) {
    return 'プロキシ接続正常 · $ms ms';
  }

  @override
  String get proxyTestInvalidAddress => '有効な host:port アドレスを入力してください。';

  @override
  String get proxyTestTimedOut => '接続がタイムアウトしました。';

  @override
  String get proxyTestRefused => 'プロキシポートで接続が拒否されました。';

  @override
  String get proxyTestFailed => 'プロキシサーバーに接続できません。';

  @override
  String get mcpUnsavedChanges => '未適用の変更';

  @override
  String get mcpCopyEndpoint => 'エンドポイントをコピー';

  @override
  String get mcpAccessToken => 'アクセストークン';

  @override
  String get mcpRevealToken => 'トークンを表示';

  @override
  String get mcpHideToken => 'トークンを隠す';

  @override
  String get mcpCopyToken => 'トークンをコピー';

  @override
  String get mcpTokenCopied => 'アクセストークンをコピーしました';

  @override
  String get mcpEndpointCopied => 'エンドポイントをコピーしました';

  @override
  String get mcpFoldersViewList => 'リスト';

  @override
  String get mcpFoldersViewText => 'プレーンテキスト';

  @override
  String get mcpAddFolder => 'フォルダーを追加';

  @override
  String get mcpBrowseFolder => 'フォルダーを選択';

  @override
  String get mcpFolderPathHint => '/path/to/references';

  @override
  String get mcpIncludeSubfolders => 'サブフォルダーを含む (/**)';

  @override
  String get mcpFolderRecursive => 'サブフォルダー含む';

  @override
  String get mcpFolderDirectOnly => '直下のみ';

  @override
  String get mcpFoldersEmpty => '許可されたフォルダーはまだありません。空欄の場合、外部エージェントはローカルの参照素材を読み取れません。';

  @override
  String get mcpRemoveFolder => 'フォルダーを削除';

  @override
  String get mcpRotateTokenConfirmTitle => 'アクセストークンを更新しますか？';

  @override
  String get mcpRotateTokenConfirmBody => '現在のトークンを使用している MCP クライアントは切断され、新しい接続設定への更新が必要になります。';

  @override
  String get mcpTokenRotated => 'アクセストークンを更新しました';

  @override
  String get shortcutGridMove => '項目を移動して選択';

  @override
  String get shortcutGridExtend => '項目の選択範囲を拡張';

  @override
  String get shortcutGridFocus => '選択せずに項目のフォーカスを移動';

  @override
  String get shortcutGridToggle => 'フォーカス項目の選択を切り替え';

  @override
  String get shortcutNavigateToDestination => '1〜9 番目のページへ';

  @override
  String get shortcutShowShortcutPanel => 'キーボードショートカット';

  @override
  String get shortcutOpenSettings => '設定';

  @override
  String get shortcutFocusSearch => 'ファイルを検索';

  @override
  String get shortcutRefresh => '再読み込み';

  @override
  String get shortcutToggleLeftPanel => 'フォルダ欄の表示切り替え';

  @override
  String get shortcutToggleStaging => 'ステージング欄の表示切り替え';

  @override
  String get shortcutToggleConfigPanel => 'パラメータ欄の表示切り替え';

  @override
  String get shortcutExitSearch => '検索を終了';

  @override
  String get shortcutSelectWorkbenchTool => 'ツールを切り替え';

  @override
  String get shortcutPreview => 'プレビューを開く';

  @override
  String get shortcutRename => '名前を変更';

  @override
  String get shortcutDelete => '削除';

  @override
  String get shortcutRenameFolder => 'フォルダ名を変更';

  @override
  String get shortcutDeleteFolder => 'フォルダを削除';

  @override
  String get shortcutSelectAll => 'すべて選択';

  @override
  String get shortcutClearSelection => '選択を解除';

  @override
  String get shortcutCopyFileName => 'ファイル名をコピー';

  @override
  String get shortcutRevealInFileManager => 'フォルダで表示';

  @override
  String get shortcutOpenWithSystem => '既定のアプリで開く';

  @override
  String get shortcutNewSubfolder => 'サブフォルダを作成';

  @override
  String get shortcutsTitle => 'キーボードショートカット';

  @override
  String get shortcutsGroupGlobal => '全体';

  @override
  String get shortcutsGroupScreen => 'このページ';

  @override
  String get shortcutsGroupFiles => 'ファイル操作';

  @override
  String get shortcutsPaneTree => 'フォルダツリー';

  @override
  String get shortcutsPaneGrid => 'ファイルグリッド';

  @override
  String get shortcutsPaneGallery => 'ギャラリー';

  @override
  String get shortcutsPaneStaging => 'ステージング';

  @override
  String get shortcutsPaneCanvas => 'キャンバス';

  @override
  String get shortcutWorkflowRun => 'ワークフローを実行';

  @override
  String get shortcutWorkflowSave => 'ワークフローを保存';

  @override
  String get shortcutWorkflowFitView => '全体を表示';

  @override
  String get shortcutWorkflowAutoLayout => 'ノードを自動整列';

  @override
  String get shortcutWorkflowUndo => '編集を元に戻す';

  @override
  String get shortcutWorkflowRedo => '編集をやり直す';

  @override
  String get shortcutWorkflowDeleteSelection => '選択ノードまたは接続を削除';

  @override
  String get shortcutWorkflowClearSelection => '選択解除または接続キャンセル';

  @override
  String shortcutsActiveRegion(String region) {
    return 'アクティブ領域：$region';
  }

  @override
  String get shortcutsInactiveRegion => '現在は非アクティブ';

  @override
  String get shortcutsActiveRegionNote =>
      'この一群は上に示したアクティブ領域にのみ作用します。領域をクリックするとキーボードがそちらへ移ります。キーを受け取っている領域は、選択項目がアクセント色で描かれます。';

  @override
  String get shortcutsClose => '閉じる';

  @override
  String get shortcutsCustomise => 'キー割り当てのカスタマイズ';

  @override
  String get shortcutsCustomiseLater => '次のフェーズで';

  @override
  String get shortcutNextPane => '次の表示中のペインにフォーカス';

  @override
  String get shortcutPreviousPane => '前の表示中のペインにフォーカス';

  @override
  String get nativeMenuApp => 'Joycai Image AI Toolkits';

  @override
  String get nativeMenuAbout => 'Joycai Image AI Toolkits について';

  @override
  String get nativeMenuSettings => '設定…';

  @override
  String get nativeMenuServices => 'サービス';

  @override
  String get nativeMenuHide => 'Joycai Image AI Toolkits を隠す';

  @override
  String get nativeMenuHideOthers => 'ほかを隠す';

  @override
  String get nativeMenuShowAll => 'すべてを表示';

  @override
  String get nativeMenuQuit => 'Joycai Image AI Toolkits を終了';

  @override
  String get nativeMenuEdit => '編集';

  @override
  String get nativeMenuUndo => '取り消す';

  @override
  String get nativeMenuRedo => 'やり直す';

  @override
  String get nativeMenuCut => 'カット';

  @override
  String get nativeMenuCopy => 'コピー';

  @override
  String get nativeMenuPaste => 'ペースト';

  @override
  String get nativeMenuPasteStyle => 'ペーストしてスタイルを合わせる';

  @override
  String get nativeMenuDelete => '削除';

  @override
  String get nativeMenuSelectAll => 'すべてを選択';

  @override
  String get nativeMenuFind => '検索';

  @override
  String get nativeMenuFindPanel => '検索…';

  @override
  String get nativeMenuReplace => '検索と置換…';

  @override
  String get nativeMenuFindNext => '次を検索';

  @override
  String get nativeMenuFindPrevious => '前を検索';

  @override
  String get nativeMenuFindSelection => '選択部分を検索に使用';

  @override
  String get nativeMenuJumpSelection => '選択部分にジャンプ';

  @override
  String get nativeMenuSpelling => 'スペルと文法';

  @override
  String get nativeMenuShowSpelling => 'スペルと文法を表示';

  @override
  String get nativeMenuCheckDocument => '今すぐ書類をチェック';

  @override
  String get nativeMenuCheckTyping => '入力中にスペルチェック';

  @override
  String get nativeMenuCheckGrammar => 'スペルと一緒に文法をチェック';

  @override
  String get nativeMenuCorrectSpelling => 'スペルを自動的に修正';

  @override
  String get nativeMenuSubstitutions => '自動置換';

  @override
  String get nativeMenuShowSubstitutions => '自動置換を表示';

  @override
  String get nativeMenuSmartCopy => 'スマートコピー／ペースト';

  @override
  String get nativeMenuSmartQuotes => 'スマート引用符';

  @override
  String get nativeMenuSmartDashes => 'スマートダッシュ';

  @override
  String get nativeMenuSmartLinks => 'スマートリンク';

  @override
  String get nativeMenuDataDetectors => 'データ検出';

  @override
  String get nativeMenuTextReplacement => 'テキスト置換';

  @override
  String get nativeMenuTransformations => '変換';

  @override
  String get nativeMenuUpperCase => '大文字にする';

  @override
  String get nativeMenuLowerCase => '小文字にする';

  @override
  String get nativeMenuCapitalize => '語頭を大文字にする';

  @override
  String get nativeMenuSpeech => 'スピーチ';

  @override
  String get nativeMenuStartSpeaking => '読み上げを開始';

  @override
  String get nativeMenuStopSpeaking => '読み上げを停止';

  @override
  String get nativeMenuView => '表示';

  @override
  String get nativeMenuFullScreen => 'フルスクリーンにする';

  @override
  String get nativeMenuWindow => 'ウインドウ';

  @override
  String get nativeMenuMinimize => 'しまう';

  @override
  String get nativeMenuZoom => '拡大／縮小';

  @override
  String get nativeMenuBringFront => 'すべてを手前に移動';

  @override
  String get nativeMenuHelp => 'ヘルプ';

  @override
  String get workflowRestartHold => '前回の終了時に待機中だったワークフローです。続行すると料金が発生する場合があります。';

  @override
  String get workflowConfirmResume => '確認して続行';

  @override
  String get taskCancellationSaveFailed => 'キャンセル状態を保存できませんでした。タスク一覧と空き容量を確認してください。';

  @override
  String get workflowRecoveryBlocked => 'キャンセル状態は未保存です。空き容量を確認してから再度キャンセルしてください。';

  @override
  String get workflowResumeFailed => 'ワークフローを再開できませんでした。空き容量を確認してから再試行してください。';

  @override
  String get videoJobOriginMissing => 'この動画タスクには送信先が保存されていません。タスク ID は保持されていますが、元のサービスを確認できません。';

  @override
  String get videoJobOriginInvalid => 'この動画タスクの送信記録が無効です。タスク ID が保存されていれば、復旧のために保持されます。';

  @override
  String get videoJobOriginChanged =>
      'この動画タスクの元のモデルまたはサービスが変更されたか、利用できなくなりました。元の設定に戻してからタスクを再開してください。';

  @override
  String get tasks => 'タスク';

  @override
  String get taskQueueManager => 'タスクキューマネージャー';

  @override
  String get noTasksInQueue => 'キューにタスクがありません';

  @override
  String get submitTaskFromWorkbench => 'ワークベンチからタスクを送信して、ここに表示します。';

  @override
  String taskId(String id) {
    return 'タスクID: $id';
  }

  @override
  String get pendingTasks => '保留中';

  @override
  String get processingTasks => '処理中';

  @override
  String get completedTasks => '完了';

  @override
  String get failedTasks => '失敗';

  @override
  String get clearCompleted => '完了済みをクリア';

  @override
  String get clearAll => 'すべてクリア';

  @override
  String get cancelAllPending => 'すべての保留中をキャンセル';

  @override
  String get cancelTask => 'タスクをキャンセル';

  @override
  String get removeFromList => 'リストから削除';

  @override
  String get images => '画像';

  @override
  String filesCount(int count) {
    return '$count 個のファイル';
  }

  @override
  String runningCount(int count) {
    return '$count 個実行中';
  }

  @override
  String plannedCount(int count) {
    return '$count 個計画済み';
  }

  @override
  String get taskCompletedNotification => 'タスク完了';

  @override
  String get taskFailedNotification => 'タスク失敗';

  @override
  String taskCompletedBody(String id) {
    return 'タスク $id が正常に完了しました。';
  }

  @override
  String taskFailedBody(String id) {
    return 'タスク $id の処理に失敗しました。';
  }

  @override
  String get queueSettings => 'キュー設定';

  @override
  String concurrencyLimit(int limit) {
    return '並列処理制限: $limit';
  }

  @override
  String taskTotalCount(int count) {
    return '全 $count 件';
  }

  @override
  String get filterAll => 'すべて';

  @override
  String get retryTask => '再試行';

  @override
  String get resumeVideoJob => '元のジョブを再開';

  @override
  String queuedPosition(int position) {
    return '待機 $position 番目';
  }

  @override
  String tookDuration(String duration) {
    return '所要時間 $duration';
  }

  @override
  String retryCount(int count) {
    return '再試行回数: $count';
  }

  @override
  String get viewTaskLog => 'ログを表示';

  @override
  String get taskLogTitle => 'タスクログ';

  @override
  String get taskLogLive => 'リアルタイム';

  @override
  String get noTaskLog => 'このタスクのログはありません。';

  @override
  String get noTaskLogHint => 'このアップデート前に実行したタスクはログを保存していません。';

  @override
  String get taskLogCopied => 'ログをクリップボードにコピーしました';

  @override
  String get copyPrompt => 'プロンプトをコピー';

  @override
  String taskLogLineCount(int count) {
    return '$count 行';
  }

  @override
  String get goToWorkbench => 'ワークベンチへ';

  @override
  String get copyAll => 'すべてコピー';

  @override
  String get copiedAll => 'クリップボードにコピーしました';

  @override
  String get noLogsYet => 'このタスクにはまだログがありません';

  @override
  String get sourceFiles => '元ファイル';

  @override
  String get requestParameters => 'リクエストパラメータ';

  @override
  String get outputPaths => '出力ファイル';

  @override
  String get copyError => 'エラーをコピー';

  @override
  String taskTotalShort(int count) {
    return '計 $count';
  }

  @override
  String get statusShortRunning => '実行';

  @override
  String get statusShortPending => '待機';

  @override
  String get statusShortDone => '完了';

  @override
  String get statusShortFailed => '失敗';

  @override
  String get sortNewestFirst => '新しい順';

  @override
  String get sortOldestFirst => '古い順';

  @override
  String get sortSection => '並べ替え';

  @override
  String get pinActiveTasks => '実行中と待機中を上部に固定';

  @override
  String get restByCreatedTime => '残りは作成時刻順';

  @override
  String get createdAt => '作成';

  @override
  String get cancelledByUser => 'キャンセル済み · 手動';

  @override
  String get noRunningTasks => '実行中のタスクはありません';

  @override
  String get noPendingTasks => '待機中のタスクはありません';

  @override
  String get noCompletedTasks => '完了したタスクはありません';

  @override
  String get noFailedTasks => '失敗したタスクはありません';

  @override
  String filteredEmptyHint(int count) {
    return 'この絞り込みに該当するタスクはありません。他の $count 件のタスクは影響を受けません。';
  }

  @override
  String get viewAllTasks => 'すべて表示';

  @override
  String get durationLabel => '所要時間';

  @override
  String get clearAllTasksTitle => 'すべてのタスクを消去しますか？';

  @override
  String clearAllRunningNote(int count) {
    return '実行中のタスク $count 件を含みます';
  }

  @override
  String get clearAllKeepsFiles => '実行中のタスクはそのままです。生成済みのファイルは出力フォルダーに残り、キューの記録だけが消去されます。';

  @override
  String get taskNoOutputsFailed => '出力はありません。書き込み前にタスクが失敗しました。';

  @override
  String get noTaskLogCancelledHint => '開始前にキャンセルされたため、ログはありません。';

  @override
  String get imageGenerationPreview => '生成プレビュー · 未保存';

  @override
  String get batchSubmit => '非同期送信';

  @override
  String get batchSubmitHint => 'OpenAI Batch 料金 · 最大24時間 · プレビューなし。アプリ再起動後も結果を取得できます。';

  @override
  String get batchWaiting => 'クラウド処理中';

  @override
  String get batchRefresh => '非同期タスクを更新';

  @override
  String get batchRefreshAll => 'すべての非同期タスクを更新';

  @override
  String get batchModeAll => 'すべての方式';

  @override
  String get batchModeImmediate => '即時';

  @override
  String get batchModeAsync => '非同期';

  @override
  String get batchCancelling => 'リモートでキャンセル中';

  @override
  String get batchAttention => '要確認 · 更新して再試行';

  @override
  String get batchRetrieving => '結果を取得中';

  @override
  String get batchLastRefresh => '最終更新';

  @override
  String get batchProtected => '未完了の非同期タスクは保持されます。';

  @override
  String get batchRetry => '再生成（新しいリクエスト）';

  @override
  String get batchStatusAttention => '要確認';

  @override
  String get setupWizardTitle => 'ようこそセットアップ';

  @override
  String get welcomeMessage => 'Joycai Image AI Toolkitsへようこそ！セットアップを始めましょう。';

  @override
  String get getStarted => '始める';

  @override
  String get stepStorage => 'ストレージ';

  @override
  String get setupCompleteMessage => 'すべての準備が整いました！創作をお楽しみください。';

  @override
  String get skip => 'スキップ';

  @override
  String get storageLocationDesc => '生成された画像が保存される場所を選択します。';

  @override
  String get addChannelOptional => '最初のAIプロバイダーチャネルを追加します（オプション）。';

  @override
  String get configureModelOptional => '新しいチャネルのモデルを設定します（オプション）。';

  @override
  String get filenamePrefix => 'ファイル名のプレフィックス';

  @override
  String get installationImportTitle => '旧データを移行';

  @override
  String get installationImportDescription =>
      'チャネル、キー、プロンプト、履歴、会話、専用メディアを移行します。joycai_workbench.db がある旧フォルダ（通常は Library/Application Support/cn.joycai.joycaiImageAiToolkits）を選択してください。外部フォルダは再承認が必要です。';

  @override
  String get installationImportSelect => '旧データフォルダを選択';

  @override
  String get installationImportAcknowledge =>
      '旧アプリを終了し、閉じたままにします。移行データに切り替え、現在のデータは統合せず別途保持します。続行すると移行した待機タスクが再開されます。';

  @override
  String get installationImportStart => 'コピーして切り替え';

  @override
  String get installationImportSkip => '現在のデータを使用';

  @override
  String get installationImportContinue => '移行したアプリを開く';

  @override
  String get installationImportSuccess =>
      '移行が完了しました。元データと以前のデータは保持されています。外部フォルダを再承認してください。MCP は再設定するまで無効です。';

  @override
  String get installationImportWorking => 'データをコピーして検証しています。ウィンドウを閉じないでください。';

  @override
  String get installationImportInvalidSource => 'このサンドボックス外の旧フォルダを選択してください。リンクや重複するディレクトリは使用できません。';

  @override
  String get installationImportNewerSchema => '新しいバージョンで作成されたデータベースです。更新してから移行してください。';

  @override
  String get installationImportSourceChanged => 'コピー中に元データが変更されました。旧アプリを終了して再試行してください。';

  @override
  String get installationImportInvalidDatabase => 'データベースが破損しているか、対応する Joycai データベースではありません。';

  @override
  String get installationImportIoError =>
      '完了できませんでした。アクセス権と空き容量を確認して再試行してください。元データと以前のデータは保持されています。';

  @override
  String get installationImportSchedule => '旧データを移行';

  @override
  String get installationImportScheduleDescription =>
      '次回起動時に移行画面を開きます。先に旧アプリを終了してください。確定するまで現在のデータは変更しません。';

  @override
  String get installationImportScheduled => '次回起動時に移行画面を表示します。タスクが完了したら、このアプリを終了して再度開いてください。';

  @override
  String get credentialRecoveryTitle => '認証情報を読み込めません';

  @override
  String get credentialRecoveryBody =>
      'Joycai は保護された認証情報にアクセスできないか、検証できませんでした。Mac のロックを解除して再試行してください。解決しない場合は、元の macOS ユーザーアカウントと署名済みアプリのキーチェーンへのアクセスを復元してください。再試行しても認証情報は消去されません。キーチェーン項目は削除しないでください。キーチェーンや元のラッピングキーを復元できない場合は、保存済みの認証情報を消去して設定画面で再入力できます。消去前にデータフォルダー内の credential-recovery にデータベースのスナップショットを保存します。';

  @override
  String get credentialRecoveryRetry => '再試行';

  @override
  String get installationImportWindowsDescription =>
      'joycai_workbench.db を含む旧データフォルダーを選択してください。Windows の直接配布版では設定画面で場所を確認できます。ポータブルモードでは実行ファイルのフォルダーです。このパッケージへコピーされ、元のデータは保持されます。';

  @override
  String get credentialRecoveryWindowsBody =>
      'この Windows ユーザーの保存済み認証情報を検証できません。元の Windows アカウントとユーザープロファイルで再試行してください。暗号化されたデータベースのコピーでは認証情報を移行できません。再試行しても認証情報は消去されません。アクセスを復旧できない場合は、認証情報を消去して設定画面で再入力できます。消去前にデータフォルダー内の credential-recovery にデータベースのスナップショットを保存します。';

  @override
  String get credentialRecoveryResetConsent =>
      'すべてのチャンネルキー、プロキシパスワード、MCP トークンを消去します。チャンネル、プロンプト、履歴、メディアは保持します。認証情報を設定で再入力し、MCP は無効のままにします。';

  @override
  String get credentialRecoveryReset => '認証情報を消去して続行';

  @override
  String get credentialRecoveryDirectMacBody =>
      'このダウンロード版では、署名済みの Mac 版で暗号化された認証情報を解除できません。データと鍵は変更されていません。元の開発者 ID で署名された版を再度開くと、既存のデータを引き続き使用できます。移行する場合は、元の版から設定のバックアップをエクスポートし、別のインストール先で API キーを再入力してください。フルディスクアクセスではキーチェーンへのアクセスは許可されません。キーチェーン項目の削除やこのデータベースのリセットは行わないでください。';

  @override
  String get workbench => 'ワークベンチ';

  @override
  String get wbModeImage => '画像';

  @override
  String get wbModeVideo => '動画';

  @override
  String get wbTools => 'ツール';

  @override
  String get tempWorkspace => '一時ワークスペース';

  @override
  String get processResults => '処理結果';

  @override
  String get sectionSources => 'ソース';

  @override
  String get sectionResults => '結果';

  @override
  String get sectionWorkspace => 'ワークスペース';

  @override
  String get allSources => 'すべてのソース';

  @override
  String get allResults => 'すべての結果';

  @override
  String get directories => 'ディレクトリ';

  @override
  String get addFolder => 'フォルダを追加';

  @override
  String get noFolders => 'フォルダが追加されていません';

  @override
  String get clickAddFolder => '「フォルダを追加」をクリックして、画像のスキャンを開始します。';

  @override
  String get noImagesFound => '画像が見つかりません';

  @override
  String get noResultsYet => '結果がありません';

  @override
  String get selectAll => 'すべて選択';

  @override
  String get importFromGallery => 'ギャラリーからインポート';

  @override
  String get takePhoto => '写真を撮る';

  @override
  String get clearTempWorkspace => 'ワークスペースをクリア';

  @override
  String get clearTempWorkspaceConfirmTitle => 'ワークスペースをクリアしますか？';

  @override
  String clearTempWorkspaceConfirmMessage(int count) {
    return '一時ワークスペースから $count 件すべてを取り除きます。ファイル自体は削除されません。';
  }

  @override
  String get removeFromWorkspace => '一時ワークスペースから外す';

  @override
  String get noImagesSelected => '画像が選択されていません';

  @override
  String get imageLoadFailed => '画像の読み込みに失敗しました';

  @override
  String get selectSourceDirectory => 'ソースディレクトリを選択';

  @override
  String get removeFolderConfirmTitle => 'フォルダを削除しますか？';

  @override
  String removeFolderConfirmMessage(String folderName) {
    return 'リストから「$folderName」を削除してもよろしいですか？';
  }

  @override
  String get thumbnailSize => 'サムネイルサイズ';

  @override
  String get thumbnailDisplay => 'サムネイル表示';

  @override
  String get thumbnailFitContain => 'フィット（全体表示）';

  @override
  String get thumbnailFitCover => 'フィル（切り抜き）';

  @override
  String get moveToTrash => 'ゴミ箱に移動';

  @override
  String deleteFailed(String error) {
    return '削除に失敗しました: $error';
  }

  @override
  String get modelSelection => 'モデル選択';

  @override
  String get selectAModel => 'モデルを選択';

  @override
  String get aspectRatio => 'アスペクト比';

  @override
  String get resolution => '解像度';

  @override
  String get imageSizeLabel => 'サイズ';

  @override
  String get quality => '品質';

  @override
  String get promptExtend => 'プロンプト拡張';

  @override
  String get promptExtendOn => 'オン';

  @override
  String get promptExtendOff => 'オフ';

  @override
  String get optionAuto => '自動';

  @override
  String get paramImageTask => 'タスク';

  @override
  String get paramMaxImages => '組画像の上限';

  @override
  String get paramOutputFormat => '形式';

  @override
  String get paramOptimizeMode => 'プロンプト最適化';

  @override
  String get paramWebSearch => 'Web 検索';

  @override
  String get paramWatermark => '透かし';

  @override
  String get taskGenerate => '生成';

  @override
  String get taskLayers => 'レイヤー分解';

  @override
  String get taskTransparent => '透過編集';

  @override
  String get taskUpscale => 'アップスケール';

  @override
  String maxImagesUpTo(int count) {
    return '最大 $count 枚';
  }

  @override
  String get optimizeStandard => '標準';

  @override
  String get optimizeFast => '高速';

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
  String get mjVersion => 'バージョン';

  @override
  String get mjMode => 'モード';

  @override
  String get mjStylize => 'スタイル化';

  @override
  String get mjChaos => 'カオス';

  @override
  String get referenceImagesNotSupported => 'このモデルは参照画像に対応していません。選択した画像は無視されます。';

  @override
  String referenceImagesLimited(int count) {
    return 'このモデルは参照画像を最大 $count 枚まで使用できます。残りは無視されます。';
  }

  @override
  String get prompt => 'プロンプト';

  @override
  String get promptHint => 'プロンプトをここに入力...';

  @override
  String get promptHistory => 'プロンプト履歴';

  @override
  String get noPromptHistory => '履歴はまだありません';

  @override
  String get noPromptHistoryDesc => '送信したプロンプトがここに表示されます。';

  @override
  String get usePrompt => 'このプロンプトを使う';

  @override
  String get applyPromptWarning => 'エディタの現在のプロンプトを置き換えます。';

  @override
  String get clearPromptHistory => '履歴を消去';

  @override
  String get clearPromptHistoryConfirm => 'すべての履歴を消去しますか？この操作は取り消せません。';

  @override
  String get timeJustNow => 'たった今';

  @override
  String timeMinutesAgo(int count) {
    return '$count 分前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count 時間前';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count 日前';
  }

  @override
  String get prefixHint => '例：result';

  @override
  String get processPrompt => 'プロンプトを処理';

  @override
  String processImages(int count) {
    return '$count枚の画像を処理';
  }

  @override
  String get useStreaming => 'ストリーミングを使用';

  @override
  String get useStreamingDesc => 'リアルタイム AI 応答（対応時）';

  @override
  String get compressReferenceImages => '参考画像を圧縮';

  @override
  String get compressReferenceImagesDesc => '3MB を超える画像を JPEG に再エンコード';

  @override
  String get taskSubmitted => 'タスクがキューに送信されました';

  @override
  String get comparator => '比較ツール';

  @override
  String get compareLayoutSideBySide => '左右に並べる';

  @override
  String get compareLayoutStacked => '上下に並べる';

  @override
  String get compareLayoutSlider => 'スライダー比較';

  @override
  String get compareSyncTransform => 'ズーム・パンを同期';

  @override
  String get comparatorEmptyHint => 'ファイルブラウザやタスク結果から送信するか、ライブラリから2枚選択してください';

  @override
  String get comparatorPickRaw => '元画像を選択';

  @override
  String get comparatorPickAfter => '結果画像を選択';

  @override
  String comparatorZoomSynced(int percent) {
    return 'ズーム $percent% · 同期中';
  }

  @override
  String comparatorZoomIndependent(int percent) {
    return 'ズーム $percent% · 個別';
  }

  @override
  String comparatorSizeReduction(String percent) {
    return 'サイズ $percent 削減';
  }

  @override
  String comparatorSizeIncrease(String percent) {
    return 'サイズ $percent 増加';
  }

  @override
  String get fileSize => 'ファイルサイズ';

  @override
  String get sendToComparator => '比較ツールに送信';

  @override
  String get sendToComparatorRaw => 'Before (RAW) として設定';

  @override
  String get sendToComparatorAfter => 'After (結果) として設定';

  @override
  String get sendToFirstFrame => '動画の最初のフレームに設定';

  @override
  String get sendToLastFrame => '動画の最後のフレームに設定';

  @override
  String get sendToVideoReferences => '動画の参照画像に追加';

  @override
  String get sendToSelection => '選択に追加';

  @override
  String get sendToOptimizer => 'プロンプトアシスタントに送信';

  @override
  String get menuQuickMask => 'マスク';

  @override
  String get menuQuickCrop => '切り抜き';

  @override
  String get menuQuickAssistant => 'アシスタント';

  @override
  String get menuSetAs => '設定先';

  @override
  String get menuSetAsRaw => 'Before (RAW)';

  @override
  String get menuSetAsAfter => 'After';

  @override
  String get menuSetAsFirstFrame => '最初のフレーム';

  @override
  String get menuSetAsLastFrame => '最後のフレーム';

  @override
  String get menuFileGroup => 'ファイル';

  @override
  String get menuExportGroup => 'エクスポート';

  @override
  String get selectFromLibrary => 'ライブラリから選択';

  @override
  String get metadataSelectedNone => '画像メタデータが選択されていません';

  @override
  String get labelRaw => 'RAW';

  @override
  String get labelAfter => 'AFTER';

  @override
  String get cropAndResize => '切り抜きとサイズ変更';

  @override
  String get overwriteSource => '元のファイルを上書き';

  @override
  String get overwriteConfirmTitle => '元のファイルを上書きしますか？';

  @override
  String get overwriteConfirmMessage => 'この操作により、元のファイルが完全に置き換えられます。よろしいですか？';

  @override
  String get overwriteConfirmSaveCopyInstead => '代わりにコピーを保存';

  @override
  String get overwriteConfirmSubtitle => 'この操作は取り消せません';

  @override
  String get overwriteConfirmKeepOriginalHint => '元の画像を残す場合は「コピーを保存」をご利用ください。';

  @override
  String overwriteUnsupportedFormat(String format) {
    return '$format ファイルは上書きできません。この形式は読み込み専用です。「コピーを保存」をご利用ください。';
  }

  @override
  String get saveToTempSuccess => '画像が一時ワークスペースに保存されました';

  @override
  String get overwriteSuccess => '元のファイルが更新されました';

  @override
  String get custom => 'カスタム';

  @override
  String get cropResizeFreeRatio => 'フリー';

  @override
  String get resize => 'サイズ変更';

  @override
  String get maintainAspectRatio => 'アスペクト比を維持';

  @override
  String get width => '幅';

  @override
  String get height => '高さ';

  @override
  String get sampling => 'サンプリング';

  @override
  String get reset => 'リセット';

  @override
  String cropResizeOriginalInfo(int width, int height, String size) {
    return '元画像 $width×$height · $size';
  }

  @override
  String cropResizeCanvasLabel(String name) {
    return '$name（元画像プレビュー）';
  }

  @override
  String get cropResizeCropOnly => '切り抰き';

  @override
  String cropResizeCropAndScale(int percent) {
    return '切り抰き + 拡大縮小 $percent%';
  }

  @override
  String get cropResizeOutputPreview => '出力プレビュー';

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
    return 'コピーの保存先: $path';
  }

  @override
  String get cropResizeTempWorkspaceLabel => '一時ワークスペース';

  @override
  String get saveCopy => 'コピーを保存';

  @override
  String get cropResizeSaveDestinationHint => 'ワークスペースへ';

  @override
  String get cropResizeResample => 'リサンプル';

  @override
  String get fitToWindow => 'ウィンドウに合わせる';

  @override
  String get drawMask => 'マスクを描画';

  @override
  String get maskEditor => 'マスクエディタ';

  @override
  String get brushSize => 'ブラシサイズ';

  @override
  String get maskColor => 'マスクの色';

  @override
  String get maskOpacity => 'マスクの不透明度';

  @override
  String get undo => '元に戻す';

  @override
  String get saveToTemp => 'ワークスペースに保存';

  @override
  String get binaryMode => 'バイナリモード';

  @override
  String maskSourceCaption(int width, int height) {
    return 'マスク $width×$height';
  }

  @override
  String maskBrushBadge(String color, int size) {
    return '$colorのブラシ · $size px';
  }

  @override
  String get maskOutputLabel => '出力';

  @override
  String maskOutputSummary(int width, int height) {
    return 'マスク $width×$height · PNG（白黒）';
  }

  @override
  String maskCompositeOutputSummary(int width, int height) {
    return '合成画像 $width×$height · PNG';
  }

  @override
  String maskWillSaveTo(String path) {
    return 'マスクの保存先 $path';
  }

  @override
  String get maskSaveComposite => '合成画像を保存';

  @override
  String get maskSaveMask => 'マスクを保存';

  @override
  String get maskSaved => 'マスクがワークスペースに保存されました';

  @override
  String maskSaveError(String error) {
    return 'マスク保存エラー: $error';
  }

  @override
  String get promptOptimizer => 'プロンプトアシスタント';

  @override
  String get refinerModel => 'リファイナーモデル';

  @override
  String get systemPrompt => 'システムプロンプト';

  @override
  String get roughPrompt => 'ラフなプロンプト / アイデア';

  @override
  String get applyToWorkbench => 'ワークベンチに適用';

  @override
  String get promptApplied => 'プロンプトがワークベンチに適用されました';

  @override
  String refineFailed(String error) {
    return '最適化に失敗しました: $error';
  }

  @override
  String get optChatHint => 'アイデアやラフなプロンプトを入力...';

  @override
  String get optSend => '送信';

  @override
  String get optNewSession => '新しい会話';

  @override
  String get optGeneratedImage => 'アシスタントが生成した画像';

  @override
  String get optGeneratedImageUnavailable => '生成した画像を開けませんでした。';

  @override
  String get optGeneratedImageUnsaved => '画像を会話に保存できませんでした。';

  @override
  String get optToolListImages => '参照画像リストを確認しました';

  @override
  String optToolViewImage(String name) {
    return '参照画像を確認しました：$name';
  }

  @override
  String get optPromptTitle => '最適化プロンプト';

  @override
  String get optCopy => 'コピー';

  @override
  String get optPromptCopied => 'プロンプトをコピーしました';

  @override
  String get optViewed => 'AI が閲覧済み';

  @override
  String get optRemoveImage => '画像を削除';

  @override
  String get optEmptyImagesHint => 'ギャラリーで画像を右クリックし、「プロンプトアシスタントに送信」を選択すると追加できます。';

  @override
  String get referenceImages => '参照画像';

  @override
  String get firstFrame => '最初のフレーム';

  @override
  String get lastFrame => '最後のフレーム';

  @override
  String get generateVideo => '動画を生成';

  @override
  String get frames => 'フレーム';

  @override
  String get videoResolution => '動画解像度';

  @override
  String get videoAspectRatio => '動画アスペクト比';

  @override
  String get videoSeconds => '長さ';

  @override
  String get videoQualityStandard => '標準';

  @override
  String get videoQualityHigh => '高画質';

  @override
  String get openInSystemPlayer => 'システムプレイヤーで開く';

  @override
  String get dropVideoReferenceHere => 'スタイル/内容参照用の画像をここにドロップ';

  @override
  String get executionLogs => '実行ログ';

  @override
  String get saveToPhotos => '写真に保存';

  @override
  String get saveToGallery => 'ギャラリーに保存';

  @override
  String get savedToPhotos => '写真に保存されました';

  @override
  String saveFailed(String error) {
    return '保存に失敗しました: $error';
  }

  @override
  String get iosSandboxActive => 'iOSサンドボックス有効';

  @override
  String get iosSandboxDesc => 'iOSでは、上部のツールバーにある「ギャラリーからインポート」ボタンを使用して、一時ワークスペースに画像を追加してください。';

  @override
  String get mobileSandboxActive => 'モバイルストレージの制限';

  @override
  String get mobileSandboxDesc =>
      'モバイルデバイスでは、OSによって直接のフォルダアクセスが制限される場合があります。上部のツールバーにある「ギャラリーからインポート」ボタンを使用することをお勧めします。';

  @override
  String get tapToPick => 'タップして選択';

  @override
  String get goToGallery => 'ギャラリーへ';

  @override
  String get binaryModeActive => 'バイナリモード有効 — クリーンなマスクエクスポートのため背景非表示';

  @override
  String get imageSizeAuto => '自動';

  @override
  String get imageSizeCustom => 'カスタム';

  @override
  String get imageSizeRatio => '比率';

  @override
  String get imageSizeLongEdge => '長辺';

  @override
  String get imageSizeWidth => '幅';

  @override
  String get imageSizeHeight => '高さ';

  @override
  String get safetySettings => 'Gemini 安全フィルタ';

  @override
  String get safetySettingsDesc =>
      '対応する Gemini インターフェースのみがこのしきい値を使用します（厳格 → 寛容）。Veo/Imagen は非対応です。他のサービスは独自のポリシーに従い、本アプリではそのフィルタを検証できません。保存済みの設定を以下に表示します。';

  @override
  String get safetyCategoryHarassment => 'ハラスメント';

  @override
  String get safetyCategoryHateSpeech => 'ヘイトスピーチ';

  @override
  String get safetyCategorySexuallyExplicit => '性的表現';

  @override
  String get safetyCategoryDangerousContent => '危険なコンテンツ';

  @override
  String get safetyThresholdBlockLowAndAbove => 'ほとんどブロック';

  @override
  String get safetyThresholdBlockMediumAndAbove => '一部ブロック';

  @override
  String get safetyThresholdBlockOnlyHigh => '少しブロック';

  @override
  String get safetyThresholdBlockNone => 'ブロックしない';

  @override
  String get safetyThresholdOff => 'フィルタ無効';

  @override
  String get optModeSystemPrompt => 'タスクプリセット';

  @override
  String get optModeKnowledge => 'ナレッジベース';

  @override
  String get knowledgeBase => 'ナレッジベース';

  @override
  String get optKbNotConfigured => 'ナレッジベースが未設定または無効です。設定でフォルダを選択してください。';

  @override
  String get optToolListKnowledge => 'ナレッジベースのファイル一覧を確認';

  @override
  String optToolReadKnowledge(String name) {
    return 'ナレッジを読み込み: $name';
  }

  @override
  String get optHistory => '会話履歴';

  @override
  String get optNoHistory => '保存された会話はまだありません';

  @override
  String get optDeleteSessionConfirm => 'この会話を完全に削除しますか？';

  @override
  String get optKbEntryTooLarge =>
      'ナレッジベースの README.md がこのモデルのコンテキストウィンドウの大部分を占めています。毎回のリクエストで再送され、要約でも縮められません。内容を減らすか、より大きなウィンドウのモデルを選んでください。';

  @override
  String get optCompactedNotice => 'コンテキスト節約のため、以前のメッセージは要約に圧縮されました。';

  @override
  String get optRoundLimitNotice =>
      'アシスタントはこのメッセージのステップ上限に達し、最終的な回答を出す前に停止しました。続けるには「続けて」などのメッセージを送ってください。';

  @override
  String get optTruncatedTail => '返答は出力上限で途中終了しました';

  @override
  String get optOpenModelSettings => 'モデル設定で最大出力を調整';

  @override
  String get optTruncatedTitle => '納品が出力上限で途中終了しました';

  @override
  String get optTruncatedBody =>
      '納品中に 2 回連続でモデルの出力トークン上限に達したため、このターンを停止し、途中で切れたツール呼び出しは実行していません。モデル設定の「最大出力」を引き上げてください。プロンプトアシスタントの 1 回の納品は 6–8k トークンで、思考と本文がこの上限を共有します。';

  @override
  String get optAdjustOutputCap => '最大出力を調整';

  @override
  String get optKbDistillRequested => 'リクエスト済み：今回の調整で得た知見をナレッジベースへ整理します。';

  @override
  String get optResultFeedbackAction => 'アシスタントに報告';

  @override
  String get optResultFeedbackChatLabel => '生成結果の報告';

  @override
  String get optResultFeedbackHint => 'この画像のどこが期待と違いますか？';

  @override
  String get optFeedbackSatisfied => '満足';

  @override
  String get optFeedbackUnsatisfied => '不満';

  @override
  String get optFeedbackReasonPromptMismatch => 'プロンプトと不一致';

  @override
  String get optFeedbackReasonComposition => '構図';

  @override
  String get optFeedbackReasonColorLight => '色彩 / 光';

  @override
  String get optFeedbackReasonDetail => 'ディテール崩れ';

  @override
  String get optFeedbackReasonStyle => 'スタイルのずれ';

  @override
  String get optFeedbackHintSatisfied => 'どこが良かったか書いておくと、アシスタントは次回もその処理を保ちます（任意）';

  @override
  String get optFeedbackHintUnsatisfied => 'どこが期待と違いましたか？具体的なほど助かります（任意）';

  @override
  String get optFeedbackRunPromptLabel => 'この実行のプロンプト';

  @override
  String get optFeedbackFooterNote => 'このプロンプトの実行記録に保存され、アシスタントが修正時に参照します';

  @override
  String get optSendFeedback => 'フィードバックを送信';

  @override
  String optFeedbackSendShortcut(String modifier) {
    return '${modifier}Enter で送信';
  }

  @override
  String optFeedbackRunToday(String time) {
    return '今日 $time';
  }

  @override
  String get optResultFeedbackSent => 'アシスタントにフィードバックを送信しました';

  @override
  String get optDistillAction => '今回の知見をまとめる';

  @override
  String get optDistillDisabledTooltip => 'このセッションにはまだプロンプト版がありません。先に一度最適化してください';

  @override
  String optDistillCounts(int versions, int feedbacks) {
    return '$versions 版 · フィードバック $feedbacks 件';
  }

  @override
  String get optDistillAlreadyPending => 'まとめリクエストはすでに実行待ちです。';

  @override
  String get optResultImages => '結果画像';

  @override
  String get optResultNoFeedback => '未報告';

  @override
  String get optDistillDoneTitle => '今回の知見をナレッジベースに書き込みました';

  @override
  String get optSaveFinalPrompt => '最終プロンプトをライブラリへ保存';

  @override
  String get optTimelineTitle => 'イテレーション履歴';

  @override
  String optTimelineCount(int count) {
    return '$count 版';
  }

  @override
  String get optFeedbackShort => 'フィードバック';

  @override
  String get optPromptVersionLabel => 'プロンプト';

  @override
  String get optImageMissing => 'この会話の一部の参照画像が見つかりません。再追加すると引き続き使用できます。';

  @override
  String get optRetry => '再試行';

  @override
  String get optModeKnowledgeEdit => 'メンテナンス';

  @override
  String optToolWriteKnowledge(String name) {
    return 'ナレッジ更新の提案：$name';
  }

  @override
  String get kbEditProposedCreate => '新規ファイル';

  @override
  String get kbEditProposedUpdate => 'ファイル更新';

  @override
  String kbEditScopeReplace(String heading) {
    return 'セクション $heading を置換';
  }

  @override
  String kbEditScopeAppend(String heading) {
    return 'セクション $heading に追記';
  }

  @override
  String get kbEditScopeAppendEnd => 'ファイル末尾に追記';

  @override
  String get kbEditApply => '書き込む';

  @override
  String get kbEditReject => '破棄';

  @override
  String get kbEditApplied => 'ディスクに書き込みました';

  @override
  String get kbEditRejected => '破棄しました';

  @override
  String get kbEditFailedShort => '書き込みに失敗しました';

  @override
  String kbEditShow(int chars) {
    return '内容を表示（$chars 文字）';
  }

  @override
  String get kbEditHide => '内容を隠す';

  @override
  String kbEditShrinkWarning(int oldChars, int newChars) {
    return '新しい内容は現在のファイルよりかなり短くなっています（$oldChars → $newChars 文字）。書き込む前に内容が完全か確認してください。';
  }

  @override
  String kbEditFailed(String error) {
    return '書き込みに失敗しました：$error';
  }

  @override
  String kbScaffoldAlreadyInit(String name) {
    return '初期化済みです。このフォルダには $name があり、変更されません。';
  }

  @override
  String get kbScaffoldCreate => '初期化';

  @override
  String kbScaffoldConfirm(String path) {
    return '$path をナレッジベースとして初期化します。サンプルのルールファイルが作成されます。続行しますか？';
  }

  @override
  String kbScaffoldDone(int created) {
    return 'ナレッジベースを初期化しました：$created 件作成。';
  }

  @override
  String kbScaffoldFailed(String error) {
    return 'ナレッジベースを作成できませんでした：$error';
  }

  @override
  String get optAskUserTitle => 'アシスタントからの確認事項';

  @override
  String get optAskUserMultiHint => '複数選択可';

  @override
  String get optAskUserOtherHint => 'その他 / 補足...';

  @override
  String get optAskUserConfirm => '回答を送信';

  @override
  String get optAskUserAnswered => '回答済み';

  @override
  String get optAskUserDismissed => 'チャットで継続';

  @override
  String optAgentSteps(int count) {
    return 'エージェント処理 · $count ステップ';
  }

  @override
  String optAgentStepsImages(int count) {
    return '参照画像 $count 枚を確認';
  }

  @override
  String optAgentStepsDocs(int count) {
    return 'ドキュメント $count 件を読了';
  }

  @override
  String optAgentStepsExpand(int count) {
    return '全 $count ステップを表示';
  }

  @override
  String get optAgentStepsCollapse => 'ステップを折りたたむ';

  @override
  String get optPromptExpand => '全文を表示';

  @override
  String get optPromptCollapse => '折りたたむ';

  @override
  String get optKbReady => '初期化済み';

  @override
  String optKbTreeStats(int files, int dirs) {
    return 'ドキュメント $files 件 · フォルダ $dirs 個';
  }

  @override
  String optKbContentUpdated(String time) {
    return '内容更新 $time';
  }

  @override
  String get optKbRescan => '再スキャン';

  @override
  String get optKbCitedThisRound => '今回の参照';

  @override
  String optKbCitedAll(int count) {
    return '全 $count 件';
  }

  @override
  String get optKbCitedNone => '参照はまだありません';

  @override
  String get optCtxTitle => 'コンテキスト使用量';

  @override
  String get optCtxSystemPrompt => 'システムプロンプト';

  @override
  String get optCtxTools => 'ツール定義';

  @override
  String get optCtxHistory => '会話履歴';

  @override
  String get optCtxRemaining => '残りウィンドウ';

  @override
  String get optCtxWindowUnknown => 'ウィンドウ未設定';

  @override
  String get optCtxWindowUnlimited => '無制限';

  @override
  String get optCtxWindowAssumed => 'このモデルはコンテキストウィンドウが未設定です。既定値で概算しています。';

  @override
  String optAttachedImages(int count) {
    return '参照画像 $count 枚をメッセージと共に送信';
  }

  @override
  String get optSendHint => 'Enter で送信 · Shift+Enter で改行';

  @override
  String get optRefNumberingHint => '番号はプロンプトで引用されるファイル名に対応します。エージェントはこれらの画像を参照できます。';

  @override
  String get optRefReorderHint => 'カードをドラッグして並べ替えます。番号はアシスタントに渡す順序で、プロンプトが引用する番号でもあります。';

  @override
  String get optRefReorderHintTouch => 'カードを長押ししてからドラッグで並べ替えます。番号はアシスタントに渡す順序です。';

  @override
  String get optRefReorderLocked => 'アシスタントが応答中です。終了後に並べ替えられます。';

  @override
  String get optRunning => '実行中';

  @override
  String optRunningStep(int count) {
    return '実行中 · ステップ $count';
  }

  @override
  String get optAgentStepsRunning => 'Agent の処理 · 実行中';

  @override
  String get optAgentStepWorking => '次のステップを実行中…';

  @override
  String optAgentStepStreaming(int count) {
    return 'モデルが出力中… $count 文字受信';
  }

  @override
  String optElapsedSeconds(int seconds) {
    return '経過 ${seconds}s';
  }

  @override
  String optElapsedMinutes(int minutes, int seconds) {
    return '経過 ${minutes}m ${seconds}s';
  }

  @override
  String get optChatBusyHint => 'Agent が実行中です。完了後に入力できます…';

  @override
  String get optAbort => '中断';

  @override
  String get optAbortHint => 'Esc で中断';

  @override
  String get optKbSearching => '検索中';

  @override
  String get optKbCitedRunning => '実行中';

  @override
  String get optSysPromptPick => 'タスクプリセットを選択';

  @override
  String get optSysPromptSearch => 'プリセットを検索…';

  @override
  String get optSysPromptUnsaved => '未保存';

  @override
  String get optSysPromptSave => '保存';

  @override
  String get optSysPromptReset => 'リセット';

  @override
  String get optSysPromptSaved => 'プリセットを保存しました';

  @override
  String get optSysPromptHint => 'アシスタントに従わせたい指示を書いてください…';

  @override
  String optSysPromptChars(int count) {
    return '$count 文字';
  }

  @override
  String optSysPromptTokens(String tokens) {
    return '約 $tokens tokens';
  }

  @override
  String get optSysPromptNoKb => 'このモードではナレッジベースを参照しません。アシスタントは参考画像の確認や質問は行います。';

  @override
  String get kbEditNoChange => 'この提案はファイルの内容を変更しません。';

  @override
  String get kbEditPendingTitle => '未確認の変更';

  @override
  String get kbEditWriteAll => 'すべて書き込む';

  @override
  String get kbEditDiscardAll => 'すべて破棄';

  @override
  String kbEditConfirmAll(int count) {
    return '$count 件を書き込む';
  }

  @override
  String optKbDocCount(int count) {
    return '$count 件';
  }

  @override
  String get optKbSearchDocs => 'ドキュメントを検索…';

  @override
  String get optKbTreeEmpty => 'このナレッジベースにはまだドキュメントがありません';

  @override
  String get optKbTreeScanFailed => 'ナレッジベースのフォルダーを読み取れませんでした';

  @override
  String get optKbTreeNoMatch => '該当するドキュメントがありません';

  @override
  String get optKbTreeChanged => '変更';

  @override
  String get optKbTreeAdded => '新規';

  @override
  String optKbTreePending(int count) {
    return '未確認の変更 $count 件';
  }

  @override
  String get kbWritePolicyTitle => '書き込み権限';

  @override
  String get kbWriteAllow => 'agent のナレッジベース書き込みを許可';

  @override
  String get kbWriteConfirmEach => '書き込み前に個別確認';

  @override
  String get kbWriteBackup => '上書き前に .bak を残す';

  @override
  String get kbWriteNoConfirmWarning => '個別確認をオフにすると、agent が作成した内容が確認なしでファイルに書き込まれます。';

  @override
  String get wbToolComparatorShort => '比較';

  @override
  String get wbToolMaskShort => 'マスク';

  @override
  String get wbToolCropShort => 'クロップ';

  @override
  String get wbToolAssistantShort => 'アシスタント';

  @override
  String get wbToolGalleryShort => 'ギャラリー';

  @override
  String get galleryViewWorkspace => 'ワークスペース';

  @override
  String get galleryViewSourcesShort => 'ソース';

  @override
  String get galleryViewResultsShort => '結果';

  @override
  String get galleryDropTitle => 'ここに画像をドロップ…';

  @override
  String get galleryEmptyWorkspaceTitle => 'ここにファイルをドロップ';

  @override
  String get galleryEmptyWorkspaceDesc => '画像や動画をドラッグして一時ワークスペースに追加';

  @override
  String get galleryEmptySourceDesc => 'このソースには対応する画像がありません';

  @override
  String get galleryScanning => 'ファイルをスキャン中…';

  @override
  String get wbGenerationConfig => '生成設定';

  @override
  String get selectionSendToAssistant => 'アシスタントへ送る';

  @override
  String shareCount(int count) {
    return '共有 ($count)';
  }

  @override
  String get selectionReorderHint => 'ドラッグで並べ替え · 番号がモデルに送る順番です';

  @override
  String get videoPlay => '再生';

  @override
  String get videoPause => '一時停止';

  @override
  String get videoMute => 'ミュート';

  @override
  String get videoUnmute => 'ミュート解除';

  @override
  String get videoRetry => '再試行';

  @override
  String get videoPlaybackFailed => '再生できません';

  @override
  String videoPlaybackFailedReason(String name) {
    return 'ファイルがないか、エンコードに対応していません：$name';
  }

  @override
  String get videoFrameOptional => '任意';

  @override
  String get videoDropOrPick => 'ドロップまたはクリックで選択';

  @override
  String videoReferenceDropMax(int count) {
    return '参照画像をドロップ（最大 $count 枚）';
  }

  @override
  String get optErrorTitle => 'リクエストに失敗しました';

  @override
  String get optNotViewed => 'まだ見ていません';

  @override
  String get optTimelineCurrent => '現在';

  @override
  String get optKbPathInvalidDesc => 'パスが無効か、アクセスできません';

  @override
  String optKbEntryMissingShort(String file) {
    return '$file がありません';
  }

  @override
  String get optKbNotConfiguredShort => '未設定';

  @override
  String get cropEmptyDesc => '先にギャラリーで画像を選んでください';

  @override
  String get maskEmptyDesc => 'マスクは画像の上に描きます';

  @override
  String get maskLoadFailedDesc => 'ファイルが移動または削除された可能性があります';

  @override
  String layerCanvasTitle(String name) {
    return 'レイヤー · $name';
  }

  @override
  String layerCanvasSubtitle(int width, int height, int count) {
    return 'ベース $width×$height · $count レイヤー';
  }

  @override
  String layerCanvasSubtitleShort(int width, int height, int count) {
    return '$width×$height · $count レイヤー';
  }

  @override
  String get layerShowBounds => '境界を表示';

  @override
  String get layerFit => '全体表示';

  @override
  String get layerExport => '合成画像を書き出す';

  @override
  String get layerListLabel => 'レイヤー';

  @override
  String layerListCount(int count) {
    return '$count + ベース';
  }

  @override
  String get layerBase => 'ベース';

  @override
  String get layerShowAll => 'すべて表示';

  @override
  String get layerShow => 'レイヤーを表示';

  @override
  String get layerHide => 'レイヤーを隠す';

  @override
  String layerPosition(int x, int y) {
    return '位置 $x, $y';
  }

  @override
  String layerSize(int width, int height) {
    return 'サイズ $width×$height';
  }

  @override
  String layerOrdinal(int index) {
    return 'レイヤー $index';
  }

  @override
  String layerUnnamed(int index) {
    return 'レイヤー $index';
  }

  @override
  String get layerOpenThis => 'このレイヤーを開く';

  @override
  String get layerExported => '合成画像を書き出しました';

  @override
  String layerExportFailed(String error) {
    return '合成画像を書き出せませんでした：$error';
  }

  @override
  String get layerSetUnavailable => 'このレイヤーのファイルが見つかりません';

  @override
  String get menuOpenLayers => 'レイヤーを開く';

  @override
  String menuLayerCount(int count) {
    return '$count レイヤー';
  }

  @override
  String get imageSizeTitle => '画像サイズ';

  @override
  String get imageSizeNotSet => 'サイズ未指定';

  @override
  String get imageSizeHintGpt => 'モデルに任せる';

  @override
  String imageSizeHintQwenShort(String tier) {
    return '入力画像に合わせる · $tier';
  }

  @override
  String imageSizeHintQwen(String size, String tier) {
    return 'テキスト生成は $size、編集は入力画像の比率のまま $tier の面積に縮小';
  }

  @override
  String imageSizeHintWan(String tier) {
    return '$tier を送信';
  }

  @override
  String imageSizeKeywordHint(String ratio) {
    return '$ratio · キーワードで送信';
  }

  @override
  String get imageSizeTierSection => '大きさ';

  @override
  String get imageSizeTierAreaTarget => '面積の目安 · キーワードではない';

  @override
  String imageSizeSnapped(int step, String old, String value) {
    return '$step の倍数にスナップ：$old → $value';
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
    return '$old は $ratio で $mp MP、上限 $max MP を超過。$step グリッドで $value まで下げました';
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
    return '$old は $ratio で $mp MP、下限 $min MP を下回る。$step グリッドで $value まで上げました';
  }

  @override
  String imageSizeNoSolution(String limit) {
    return 'アスペクト比が $limit を超過：このモデルでは解がありません';
  }

  @override
  String imageSizeRatioOverLimit(String ratio, String limit) {
    return 'アスペクト比 $ratio が $limit を超過';
  }

  @override
  String get imageSizeOutOfRange => 'このサイズはモデルの受け付ける範囲外です';

  @override
  String imageSizeFixTo(String value) {
    return '$value にする';
  }

  @override
  String imageSizeNotWrittenBack(String value) {
    return '未反映：閉じると直前の有効なサイズ $value のままです';
  }

  @override
  String get imageSizeTypingHint => '入力中 · フォーカスを外すか Enter で確認';

  @override
  String get imageSizeSwap => '縦横を入れ替え';

  @override
  String imageSizeFellBack(String value, String model, String sentinel) {
    return '$value は $model では無効なため「$sentinel」に戻しました';
  }

  @override
  String imageSizeBillingTier(String tier) {
    return '$tier で課金';
  }

  @override
  String imageSizeBillingCrossed(String tier, String area, String next) {
    return '$tier の面積（$area）を超えるため $next で課金 · 規格別課金';
  }

  @override
  String get imageSizeRulesAllPass => 'すべて適合';

  @override
  String get imageSizeRulesPending => '確認待ち';

  @override
  String get imageSizeRuleFails => '不適合';

  @override
  String imageSizeRuleMaxEdgeShort(int max) {
    return '長辺 ≤ $max';
  }

  @override
  String imageSizeRuleMinEdgeShort(int min) {
    return '短辺 ≥ $min';
  }

  @override
  String imageSizeAreaRef(int edge) {
    return '面積の基準 $edge²';
  }

  @override
  String get imageSizeRecommendTable => '公式の推奨表';

  @override
  String get imageSizeRecommendCorner => '比率 \\ 段階';

  @override
  String get imageSizeRecommendHint => 'セルを選ぶと比率と大きさが同時に決まります。1:1 の行は段階キーワード、ほかはピクセルを送信。';

  @override
  String get imageSizeLockRatio => '比率を固定';

  @override
  String get imageSizeFooter => '即時反映 · Esc で元に戻す · Enter で閉じる';

  @override
  String get imageSizeFooterBlocked => 'Esc で元に戻す';

  @override
  String get imageSizeFooterTyping => 'Enter で確定';

  @override
  String get imageSizeDone => '完了';

  @override
  String get imageSizeRatioDerived => '派生 · 幅と高さに追従';

  @override
  String get imageSizeRatioAccepted => 'カスタム · 受理';

  @override
  String get optModeKnowledgeWrite => 'プロンプト作成';

  @override
  String get optModeUseFor => '用途';

  @override
  String optModeBadge(String basis, String detail) {
    return '$basis · $detail';
  }

  @override
  String get optPresetBuiltinName => '汎用最適化';

  @override
  String get optModeLocked => 'アシスタントが応答中 · モードはロックされています';

  @override
  String optModeSwitchTitle(String mode) {
    return '「$mode」に切り替えますか？';
  }

  @override
  String get optModeSwitchBody =>
      'タスクプリセットとナレッジベースの会話はつなげられないため、切り替えると新しい会話が始まります。現在の会話は保存済みで、「会話履歴」からいつでも戻れます。';

  @override
  String get optModeSwitchStart => '新しい会話を始める';

  @override
  String get optPresetCustom => 'カスタム指示';

  @override
  String get optPresetBuiltinBadge => '組み込み';

  @override
  String get optPresetBuiltinDesc => '専用の指示なし：ラフなアイデアを、そのまま使える画像・動画プロンプトに整えます。';

  @override
  String get optPresetBuiltinLocked => '組み込みの指示は編集できません';

  @override
  String get optPresetSaveAs => 'プリセットとして保存…';

  @override
  String get optPresetEditInstructions => '指示を表示 / 編集';

  @override
  String get optPresetViewInstructions => '指示を表示';

  @override
  String get optPresetManage => 'プロンプトライブラリでプリセットを管理';

  @override
  String get optPresetDiscardTitle => '未保存の変更を破棄しますか？';

  @override
  String optPresetDiscardBody(String name) {
    return '「$name」の指示には未保存の変更があります。プリセットを切り替えると失われます。';
  }

  @override
  String get optPresetDiscardAction => '変更を破棄';

  @override
  String get optEmptyPresetTitle => '今回は何をしますか？';

  @override
  String get optEmptyPresetSub => 'タスクプリセットを選んで、アイデアをアシスタントに送ってください。必要に応じて参考画像を確認し、何度でもやり取りできます。';

  @override
  String optEmptyPresetAll(int count) {
    return 'すべてのプリセット（$count）…';
  }

  @override
  String get optEmptyPresetCreate => 'プロンプトライブラリでプリセットを作成';

  @override
  String get optEmptyKbTitle => 'ナレッジベースに沿ってプロンプトを書く';

  @override
  String get optEmptyKbSub => 'アシスタントはまずナレッジベースのファイルマップを読み、今回必要なルール文書だけを開きます。';

  @override
  String get optEmptyKbExample1 => 'ナレッジベースのルールに沿って、プロンプトを書いてください：';

  @override
  String get optEmptyKbExample2 => 'ナレッジベースと照らして、このプロンプトの問題点を確認してください：';

  @override
  String get optEmptyKbExample3 => '参考画像の人物を見て、ナレッジベースのテンプレートで完全なプロンプトにしてください。';

  @override
  String get optEmptyKbEditTitle => 'ナレッジベースをメンテナンスする';

  @override
  String get optEmptyKbEditSub => '追加・修正したい内容を伝えてください。変更はすべて diff で確認してから書き込まれます。';

  @override
  String get optEmptyKbEditExample1 => 'この種の画の書き方を記録する文書を追加してください：';

  @override
  String get optEmptyKbEditExample2 => 'ナレッジベース内に矛盾するルールがないか確認してください。';

  @override
  String get optEmptyKbEditExample3 => 'エントリファイルのファイルマップを実際のディレクトリに合わせて更新してください。';

  @override
  String get optLeftDocs => '文書';

  @override
  String optLeftRefs(int count) {
    return '参考画像 · $count';
  }

  @override
  String get optKbUseMaintainNotice => '「メンテナンス」に切り替えました · アシスタントはナレッジベースの変更を提案できます';

  @override
  String get optKbUseWriteNotice => '「プロンプト作成」に切り替えました · アシスタントはナレッジベースの変更を提案しなくなります';

  @override
  String get optPresetOutputPromptValue => 'プロンプト · カードで渡す';

  @override
  String get optPresetOutputAnalysisValue => '分析テキスト · 会話の中で回答';

  @override
  String get optEmptyAnalysisTitle => '今回は何を見ますか？';

  @override
  String get optEmptyAnalysisSub => 'どの参考画像を見て、何を取り出すのかを伝えてください。アシスタントはこのプリセットが定める構成でそのまま回答します。';

  @override
  String get optEmptyAnalysisExample1 => '参考画像 1 の内容を読み取ってください';

  @override
  String get optEmptyAnalysisExample2 => '参考画像 1 と 2 を合わせて、服のデザイン構造を説明してください';

  @override
  String get optEmptyAnalysisExample3 => '画像のほかに、次の情報を補足します：';

  @override
  String get optChatHintAnalysis => 'どの画像を見て、何を取り出すかを入力…';

  @override
  String optResultMeta(int count) {
    return '$count 文字 · Markdown';
  }

  @override
  String get optImagesNotOfferedTitle => 'このモデルは画像を見られません';

  @override
  String optImagesNotOfferedBody(int count) {
    return '$count 枚の参考画像はこのモデルに渡されておらず、回答は入力した文章だけに基づきます。右側で画像を扱えるモデルに切り替えるか、モデル設定で画像入力の可否を確認してください。';
  }

  @override
  String get optImagesNotOfferedAction => 'モデル設定を開く';

  @override
  String get generationSettings => '生成設定';

  @override
  String get generationOutputFiles => '出力ファイル';

  @override
  String get generationExecution => 'タスク実行';

  @override
  String get saveGenerationText => 'プロンプトを TXT に保存';

  @override
  String get saveGenerationTextDesc => '各画像・動画と同じ場所に同名の .txt を保存し、入力画像のファイル名とプロンプトを記録します。';

  @override
  String get generationSettingsDesc => '画像・動画生成で共通です。変更は新しいタスクに適用され、同時実行数はすぐに反映されます。';

  @override
  String get paramImageThinkingLevel => '画像の思考レベル';

  @override
  String get imageThinkingMinimal => '最小';

  @override
  String get paramImageBackground => '背景';

  @override
  String get paramOutputCompression => '出力圧縮（0–100）';

  @override
  String get imageBackgroundTransparent => '透明';

  @override
  String get imageBackgroundOpaque => '不透明';

  @override
  String get generationTransparentJpeg => '透明な背景には PNG または WebP が必要です。';

  @override
  String get paramPromptExtendMode => 'プロンプト拡張方式';

  @override
  String get promptExtendDirect => '直接拡張';

  @override
  String get promptExtendAgent => 'エージェント（テキストのみ）';

  @override
  String get generationWanEditSize =>
      'Wan の画像編集は最大 2K に対応します。1K、2K、または総画素数が 2048 × 2048 以下のサイズを選択してください。';

  @override
  String get generationAgentTextOnly => 'エージェントによるプロンプト拡張はテキストからの生成専用です。画像編集には直接拡張を選択してください。';

  @override
  String get imageSizeFollowReference => '参照画像に合わせる';

  @override
  String get imageSizeFollowReferenceHint => '最後の参照画像の比率を使用。参照画像なしでは正方形';

  @override
  String get paramImageComplexity => '構図の複雑さ';

  @override
  String get editVideo => '動画を編集';

  @override
  String get extendVideo => '動画を延長';

  @override
  String get sourceVideo => '元動画';

  @override
  String get dropSourceVideo => '元動画をドロップまたは選択';

  @override
  String get dropVideosOnly => 'MP4またはMOVをドロップ';

  @override
  String get videoAdditionalReferences => '追加の参考素材';

  @override
  String get videoAdaptiveHint => '自動比率を推奨します。固定比率では構図が変わる場合があります。';

  @override
  String videoIntentPrefixHint(String prefix) {
    return '自動付加：$prefix';
  }

  @override
  String get insertIntentPrefix => '接頭文を挿入';

  @override
  String get videoIntentConflict => 'プロンプトに別の方向が指定されています。明示された指示が優先されます。';

  @override
  String get videoBidirectionalHint => '元動画の前後両方のシーンを記述してください。';

  @override
  String videoSmartBudget(String input, String limit) {
    return '入力 $input秒 · 自動出力 · 合計上限 $limit秒';
  }

  @override
  String videoFixedBudget(String input, String output, String limit) {
    return '入力 $input秒 + 出力 $output秒 · 上限 $limit秒';
  }

  @override
  String videoExtensionEstimate(String seconds) {
    return '元動画より約$seconds秒長くなります。';
  }

  @override
  String get videoShortExtension => '自動、または元動画より長い最終時間を推奨します。';

  @override
  String get menuEditVideo => '動画を編集';

  @override
  String get menuExtendVideo => '動画を延長';

  @override
  String get sendToVideoReferenceClips => '参考動画に追加';

  @override
  String modelDoesNotSupportVideoEdit(String models) {
    return '元動画を読み込みました。対応モデルを選択してください。現在のモデルは変更していません。候補：$models';
  }

  @override
  String videoReferenceToken(int number) {
    return '動画$number';
  }

  @override
  String imageReferenceToken(int number) {
    return '画像$number';
  }

  @override
  String audioReferenceToken(int number) {
    return '音声$number';
  }

  @override
  String get generationRequestOptions => 'リクエストと転送';

  @override
  String get outputConfigs => '出力設定';

  @override
  String outputConfigsEnabledCount(int enabled, int total) {
    return '$enabled/$total 有効';
  }

  @override
  String get addOutputConfig => '出力を追加';

  @override
  String get editOutputConfig => '出力を編集';

  @override
  String get outputConfigDialogSubtitle => 'モデルと生成パラメータを選択します。複数追加して並列比較できます。';

  @override
  String get outputConfigAlias => 'ラベル（任意）';

  @override
  String get outputConfigAliasHint => '例：高画質透過 / 高速ドラフト';

  @override
  String get noOutputConfigs => '出力設定がありません';

  @override
  String get noOutputConfigsHint => '1 つ以上のモデル設定を追加すると、並列生成して比較できます。';

  @override
  String get outputConfigModelUnavailable => 'このモデルは利用できません。編集または削除してください。';

  @override
  String get duplicateOutputConfig => '複製';

  @override
  String get editOutputConfigTooltip => '出力設定を編集';

  @override
  String toggleOutputConfigLabel(String name) {
    return '$name を切り替え';
  }

  @override
  String get addOutputConfigFirst => '先に出力設定を追加してください';

  @override
  String get enableOutputConfigFirst => '出力を 1 件以上有効にしてください';

  @override
  String processPromptOutputs(int count) {
    return 'プロンプト処理 · $count 件出力';
  }

  @override
  String processImagesOutputs(int outputs, int images) {
    return '$outputs 件並列生成（画像 $images 枚）';
  }

  @override
  String tasksSubmittedCount(int count) {
    return '$count 件のタスクをキューに送信しました';
  }

  @override
  String outputConfigValidationError(String model, String message) {
    return '$model: $message';
  }

  @override
  String gallerySortTooltip(String field, String direction) {
    return '並べ替え：$field（$direction）';
  }

  @override
  String get wbImageProcessing => '切り抜き・分解';

  @override
  String get ipCutout => '切り抜き';

  @override
  String get ipSegment => '分割';

  @override
  String get ipLayers => 'レイヤー分解';

  @override
  String get ipSources => '元画像一覧';

  @override
  String get ipPickSource => '元画像を選択';

  @override
  String get ipOriginal => '元画像';

  @override
  String get ipResult => '結果';

  @override
  String get ipBoth => '並べて表示';

  @override
  String get ipConfig => '処理設定';

  @override
  String get ipJumpConfig => '処理設定 ↓';

  @override
  String get ipSubject => '残す被写体';

  @override
  String get ipSubjectHint => '残したいものを説明';

  @override
  String get ipTargetCount => '対象の数';

  @override
  String get ipLayerCount => '前景レイヤー数';

  @override
  String ipTargetNumber(int number) {
    return '対象 $number';
  }

  @override
  String ipLayerNumber(int number) {
    return 'レイヤー $number';
  }

  @override
  String get ipBackground => '補完した背景';

  @override
  String get ipBottomToTop => '前景レイヤーを下から順に指定します。';

  @override
  String get ipMark => '被写体に印を付ける';

  @override
  String get ipMarkHint => '元画像をクリックして被写体に印を付けます（最大8点）。';

  @override
  String get ipNoModel => '対応モデルなし';

  @override
  String get ipChooseModel => '対応モデルを選択';

  @override
  String get ipEmptySource => 'まず元画像を選択してください。';

  @override
  String get ipEmptyResult => '処理するとここで結果を表示・保存できます。';

  @override
  String get ipMissingTargets => 'すべての処理対象を記入してください。';

  @override
  String get ipLoadingSource => '元画像を開いています…';

  @override
  String get ipRun => '処理を開始';

  @override
  String ipRunProgress(int done, int total) {
    return '処理済み $done / $total';
  }

  @override
  String get ipCostHint => '出力ごとにモデルを1回呼び出します。位置や大きさは近似です。採用前に確認してください。';

  @override
  String get ipComposite => '合成プレビュー';

  @override
  String get ipSavePng => 'PNG を保存';

  @override
  String get ipSaved => 'PNG を保存しました';

  @override
  String get ipRerun => 'この項目を再処理';

  @override
  String get ipRerunAll => 'すべて再処理';

  @override
  String get ipReview => 'バージョンを比較';

  @override
  String get ipCurrent => '現在の版';

  @override
  String get ipCandidate => '候補版';

  @override
  String get ipNoCandidate => '候補を生成すると比較できます。';

  @override
  String get ipCorrection => '修正指示（任意）';

  @override
  String get ipGenerateCandidate => '候補を生成';

  @override
  String get ipAdopt => '候補を採用';

  @override
  String get ipReviewScope => '候補を採用した場合のみ現在の結果が置き換わります。';

  @override
  String get ipBadSource => '画像を開けません。2400万画素以下の静止画を選択してください。';

  @override
  String get ipBadOutput => 'モデルから利用可能な画像が返りませんでした。';

  @override
  String get ipBadAlpha => '返された画像が透過条件を満たしません。';

  @override
  String get ipBadAlignment => '返されたキャンバスの比率が元画像と異なります。';

  @override
  String get ipFailed => '処理に失敗しました。モデル設定を確認するか、再試行してください。';

  @override
  String get ipRetryRemaining => '失敗した工程から再開';

  @override
  String get ipRestart => '最初からやり直す';

  @override
  String get ipOpenCandidate => '候補を確認';

  @override
  String get ipDiscardCandidate => '候補を破棄';

  @override
  String get ipViewWorkspace => '作業画面を開く';

  @override
  String get ipRelink => '元画像を再リンク';

  @override
  String get ipSavedSteps => '保存済みの工程';

  @override
  String get ipInputChanged => '元画像が見つからないか変更されています。同じ画像を再リンクしてください。';

  @override
  String get ipOutputMissing => '保存済みの結果ファイルが見つかりません。';

  @override
  String get ipBaseChanged => '現在のバージョンが変更されました。そのバージョンから新しい候補を生成してください。';

  @override
  String get ipRateLimited => 'プロバイダーのレート制限に達しました。しばらくしてから再試行してください。';

  @override
  String get ipRouteChanged => '元のモデル、ルート、認証情報を確認してから再開してください。';

  @override
  String get ipAlreadyRunning => 'この画像とモードの処理は待機中か実行中です。';

  @override
  String get ipResendCost => 'この工程を再送すると、追加料金が発生する場合があります。';

  @override
  String get ipConfirmResend => '工程を再送';

  @override
  String get ipCharacterParts => 'キャラパーツ分解';

  @override
  String get ipPreset => '分解プリセット';

  @override
  String get ipPresetDetailed => '精細パーツ（10–12層）';

  @override
  String get ipPresetLight => '軽量コア（4–6層）';

  @override
  String get ipImageSize => '出力解像度';

  @override
  String get ipRemoveBgFirst => '先に背景を透過する';

  @override
  String get ipTransparentDetected => '透過背景を検出したため、前処理は既定でオフです。';

  @override
  String get ipIncludeTwinTails => 'ツインテール / 長い横髪を分ける';

  @override
  String get ipIncludeExpressions => '閉じ目・開口差分を生成';

  @override
  String get ipPartsList => 'パーツ一覧';

  @override
  String get ipAddCustomPart => 'カスタムパーツを追加';

  @override
  String get ipCustomPartDefault => '装飾品';

  @override
  String get ipPartOptionalTag => '任意';

  @override
  String get ipPartCleanSource => '背景透過済み元画像';

  @override
  String get ipPartBackHair => '後ろ髪';

  @override
  String get ipPartTwinTailL => '左ツインテール / 横髪';

  @override
  String get ipPartTwinTailR => '右ツインテール / 横髪';

  @override
  String get ipPartBody => '体 / 衣装';

  @override
  String get ipPartHeadBase => '顔ベース';

  @override
  String get ipPartEyeL => '左目';

  @override
  String get ipPartEyeR => '右目';

  @override
  String get ipPartEyeClosed => '閉じ目差分';

  @override
  String get ipPartEyebrows => '眉';

  @override
  String get ipPartMouth => '口（閉じ）';

  @override
  String get ipPartMouthOpen => '口（開き）';

  @override
  String get ipPartFrontHair => '前髪 / もみあげ';

  @override
  String get ipToggleLayerVisibility => 'レイヤー表示切替';

  @override
  String get ipQualityWarning => '品質チェック警告';

  @override
  String get ipQualityPassed => '品質チェックを通過しました';

  @override
  String ipQualityInteriorHole(int percent) {
    return '内部に閉じた透過穴を検出しました（レイヤー面積の約 $percent%）。';
  }

  @override
  String ipQualityAlignmentMismatch(int mae) {
    return '表示ピクセルが元画像と乖離しています（RGB 誤差 $mae）。';
  }

  @override
  String get ipQualityAlignmentOutside => '表示ピクセルの大部分が元画像のキャラクター輪郭の外側にあります。';

  @override
  String get ipQualityPositionDrift => 'パーツ位置が想定される顔パーツ領域からずれています。';

  @override
  String ipQualityLowCoverage(int percent) {
    return '合成レイヤーがキャラクター輪郭の $percent% しか覆っていません。';
  }

  @override
  String get ipGuidedRetry => 'ガイド付き再生成';

  @override
  String get ipVisionModel => '解析モデル（任意）';

  @override
  String get ipNoVisionModel => '利用可能なマルチモーダルモデルがありません';

  @override
  String get ipAnalyzeCharacter => '特徴とランドマークを検出';

  @override
  String get ipAnalyzingCharacter => 'キャラクターを解析中…';

  @override
  String get ipLandmarksDetected => 'ランドマークを検出済み（位置ずれチェック有効）。';

  @override
  String get ipAnalysisFallback => 'ランドマークの解析に失敗したため既定値を使用します。';

  @override
  String get ipExportKomaRigBundle => 'KomaRig バンドルを出力';

  @override
  String ipExportBundleSuccess(int count) {
    return '$count 個のパーツと rig.model.json を書き出しました。';
  }

  @override
  String get ipOpenLayerCanvas => 'レイヤーキャンバス';

  @override
  String get ipConcurrency => '同時実行数';

  @override
  String ipRequestCountConcurrentHint(int count, int concurrency) {
    return '合計 $count 回のモデルリクエストを送信します（最大 $concurrency 件並列）。';
  }

  @override
  String ipRequestCountHint(int count) {
    return '合計 $count 回のモデルリクエストを順番に送信します。';
  }

  @override
  String get workflow => 'ワークフロー';

  @override
  String get workflowUnsaved => '未保存';

  @override
  String get workflowSave => '保存';

  @override
  String get workflowSaved => 'ワークフローを保存しました';

  @override
  String get workflowRun => '実行';

  @override
  String get workflowForceRerun => '全体を強制再実行';

  @override
  String get workflowCancel => 'キャンセル';

  @override
  String get workflowContinue => '確認して続行';

  @override
  String get workflowResume => '再開';

  @override
  String get workflowRetryNode => 'ノードを再試行';

  @override
  String get workflowRunNodeOnly => 'このノードのみ実行';

  @override
  String get workflowRunDownstream => '下流を実行';

  @override
  String get workflowDeleteNode => 'ノードを削除';

  @override
  String get workflowDeleteEdge => '接続を解除';

  @override
  String get workflowAutoLayout => '自動整列';

  @override
  String get workflowFitView => '全体を表示';

  @override
  String get workflowMinimap => 'ミニマップ';

  @override
  String get workflowUndo => '元に戻す';

  @override
  String get workflowRedo => 'やり直す';

  @override
  String get workflowExportJson => 'JSON をエクスポート';

  @override
  String get workflowImportJson => 'JSON をインポート';

  @override
  String get workflowExportedNotice => 'サニタイズ済み JSON をコピーしました';

  @override
  String get workflowImportedNotice => 'ワークフローをインポートしました';

  @override
  String workflowImportFailed(String error) {
    return 'インポートに失敗しました: $error';
  }

  @override
  String get workflowTabNodes => 'ノード';

  @override
  String get workflowTabAssets => '素材';

  @override
  String get workflowTabTemplates => 'テンプレート';

  @override
  String get workflowSavedWorkflows => '保存済みフロー';

  @override
  String get workflowNewFromTemplate => 'テンプレートから作成';

  @override
  String get workflowTemplateCosplay => 'コスプレ 2画像合成';

  @override
  String get workflowTemplateCosplayDesc => '人物 + 衣装参照 -> LLM 確認 -> 複数モデル並列生成 -> 比較。';

  @override
  String get workflowTemplateBenchmark => '複数モデル比較';

  @override
  String get workflowTemplateBenchmarkDesc => '1つの指示 -> LLM プロンプト -> 並列モデル生成比較。';

  @override
  String get workflowTemplateBlank => '空のワークフロー';

  @override
  String get workflowTemplateBlankDesc => '空の DAG キャンバスから開始します。';

  @override
  String get workflowEmptyTitle => 'ノードがありません';

  @override
  String get workflowEmptyDesc => '左のパネルからノードを追加するかテンプレートを読み込んでください。';

  @override
  String get workflowNodeImageInput => '画像入力';

  @override
  String get workflowNodeTextInput => '指示テキスト';

  @override
  String get workflowNodeLlmPrompt => 'LLM プロンプト生成';

  @override
  String get workflowNodeImageGenerate => '画像生成';

  @override
  String get workflowNodeOutputPreview => '結果プレビュー';

  @override
  String get workflowPortImage => '画像';

  @override
  String get workflowPortImageList => '画像リスト';

  @override
  String get workflowPortText => 'テキスト';

  @override
  String get workflowPortVideo => '動画';

  @override
  String get workflowPortAudio => '音声';

  @override
  String get workflowPortIncompatible => 'ポート種別が一致しません';

  @override
  String get workflowPortCycleError => '循環接続はできません';

  @override
  String get workflowPortConnected => '接続済み';

  @override
  String get workflowBindUpstream => '上流入力を追加';

  @override
  String get workflowNoUpstreamCandidates => '互換する上流ノードがありません';

  @override
  String get workflowUpstreamBindings => '上流入力バインド';

  @override
  String get workflowStatusIdle => '待機';

  @override
  String get workflowStatusQueued => 'キュー中';

  @override
  String get workflowStatusRunning => '実行中';

  @override
  String get workflowStatusPausedForReview => '確認待ち';

  @override
  String get workflowStatusCached => 'キャッシュ · 0ms';

  @override
  String get workflowStatusCompleted => '完了';

  @override
  String get workflowStatusFailed => '失敗';

  @override
  String get workflowStatusCancelled => 'キャンセル';

  @override
  String get workflowDirtyBadge => '要更新';

  @override
  String get workflowPickImage => '画像を選択';

  @override
  String get workflowUseFromGallery => 'ギャラリー素材';

  @override
  String get workflowRoleLabel => '役割タグ';

  @override
  String get workflowRoleCharacter => 'キャラクター';

  @override
  String get workflowRoleCostume => '衣装 / 背景';

  @override
  String get workflowInstruction => '指示内容';

  @override
  String get workflowLoadFromLibrary => 'プロンプト集から読込';

  @override
  String get workflowLlmMode => '実行モード';

  @override
  String get workflowLlmModeDirect => 'ダイレクト';

  @override
  String get workflowLlmModeAgent => 'エージェント';

  @override
  String get workflowSystemPrompt => 'システムプロンプト';

  @override
  String get workflowUseKnowledgeBase => 'ナレッジベースを使用';

  @override
  String get workflowPauseForReview => '生成後に確認のため一時停止';

  @override
  String get workflowPauseBanner => '確認待ちで一時停止中。続行すると下流の画像生成を開始します。';

  @override
  String get workflowLockOverride => '手動編集をロック';

  @override
  String get workflowGeneratedPrompt => '生成プロンプト';

  @override
  String get workflowModel => 'モデル';

  @override
  String get workflowNoModelsHint => '利用可能なモデルが未設定です。';

  @override
  String get workflowGoToModels => 'モデル設定へ';

  @override
  String get workflowStreaming => 'ストリーミング';

  @override
  String get workflowAlias => '表示名';

  @override
  String get workflowAutoSaveGallery => 'ギャラリーへ反映';

  @override
  String get workflowCompareSideBySide => 'ワークベンチで比較';

  @override
  String get workflowOpenFolder => 'フォルダを開く';

  @override
  String get workflowPreviewResult => 'プレビュー';

  @override
  String get workflowOverview => '概要';

  @override
  String get workflowValidation => '検証結果';

  @override
  String get workflowValidationOk => '実行可能です';

  @override
  String workflowValidationCount(int count) {
    return '$count 件の項目';
  }

  @override
  String get workflowRunHistory => '実行履歴';

  @override
  String get workflowNoRunsYet => '実行履歴はありません。';

  @override
  String workflowNodesCount(int count) {
    return '$count ノード';
  }

  @override
  String workflowEdgesCount(int count) {
    return '$count 接続';
  }

  @override
  String get workflowPipelineView => 'パイプライン';

  @override
  String get workflowCanvasView => 'キャンバス';

  @override
  String workflowWaveLabel(int step) {
    return 'ステップ $step';
  }

  @override
  String get workflowNodeTitleLabel => 'タイトル';

  @override
  String get workflowNameLabel => 'ワークフロー名';

  @override
  String get workflowDeleteConfirmTitle => 'ワークフローを削除しますか？';

  @override
  String get workflowDeleteConfirmBody => '実行履歴も一緒に削除されます。';

  @override
  String get workflowIssueEmpty => 'ノードがありません。';

  @override
  String get workflowIssueCycle => '循環依存が検出されました。';

  @override
  String get workflowIssueDangling => '無効な接続があります。';

  @override
  String get workflowIssueIncompatible => 'ポート種別が非互換です。';

  @override
  String get workflowIssueMissingPort => '必須入力が未接続です。';

  @override
  String get workflowIssueMissingImage => '画像が未選択です。';

  @override
  String get workflowIssueMissingText => '指示テキストが未入力です。';

  @override
  String get workflowIssueMissingModel => 'モデルが未設定です。';

  @override
  String get workflowIssueMissingChannel => 'チャンネルが見つかりません。';

  @override
  String get workflowIssueMissingRoute => 'ルートが利用できません。';

  @override
  String get workflowPausedForReview => '確認待ち';

  @override
  String get workflowOpenInCanvas => 'ワークフローで開く';

  @override
  String workflowNodesProgress(int done, int total) {
    return '$done/$total ノード';
  }

  @override
  String get workflowDefaultCosplayInstruction => '画像1の人物を画像2の衣装と光線に自然に融合させ、顔の特徴・肌質・布地の質感を保ちます。';

  @override
  String get workflowDefaultBenchmarkInstruction => '暖かい夕暮れの逆光で撮影した映画的なポートレート、浅い被写界深度と自然なフィルムグレイン。';

  @override
  String get workflowNodeImageMux => '画像整理';

  @override
  String get workflowNodeImageProcess => '画像処理';

  @override
  String get workflowTemplateCosplayProcess => 'コスプレ合成 + 切り抜き';

  @override
  String get workflowTemplateCosplayProcessDesc => '画像整理 -> LLM 確認 -> 生成 -> 切り抜き/拡大 -> 比較。';

  @override
  String get workflowMuxRoleNotes => '参照画像の役割メモ';

  @override
  String get workflowMuxRoleNoteHint => '例：キャラクター / 衣装';

  @override
  String get workflowMuxEmptyHint => '順序と役割を整理する画像を接続してください。';

  @override
  String workflowMuxImagesCount(int count) {
    return '$count 枚の画像';
  }

  @override
  String get workflowProcessOperation => '処理内容';

  @override
  String get workflowProcessOpCutout => '切り抜き';

  @override
  String get workflowProcessOpUpscale => '高解像度化';

  @override
  String get workflowProcessOpSegment => '分割';

  @override
  String get workflowProcessOpLayers => 'レイヤー分解';

  @override
  String get workflowProcessSize => '出力サイズ';

  @override
  String get workflowProcessSubject => '対象（任意）';

  @override
  String get workflowProcessSubjectHint => '例：画面のキャラクター';

  @override
  String get workflowProcessSubjects => '対象リスト（1行に1つ）';

  @override
  String get workflowProcessSubjectsHint => '分割は 2–8 件、NB3 レイヤーは 3–6 件';

  @override
  String get workflowProcessCorrection => '補足調整（任意）';

  @override
  String get workflowProcessCorrectionHint => '境界や光線の追加指示';

  @override
  String get workflowOpenLayerCanvas => 'レイヤーキャンバスで開く';

  @override
  String get workflowNoProcessModelsHint => '現在のルートでこの処理に対応するモデルがありません。';

  @override
  String get workflowIssueUnsupportedOperation => '選択したモデルはこの処理に対応していません。';

  @override
  String get workflowIssueInvalidProcessSubjects => '対象数が不正です（分割 2–8、NB3 レイヤー 3–6）。';

  @override
  String get workflowBatchTab => 'バッチ';

  @override
  String get workflowBatchVariables => '変数ノード';

  @override
  String get workflowBatchNoVariableNodes => '画像入力または指示テキストノードを追加してください。';

  @override
  String get workflowBatchAddRow => '行を追加';

  @override
  String get workflowBatchAddImages => '画像を一括追加';

  @override
  String get workflowBatchRowLabel => '行ラベル';

  @override
  String get workflowBatchSkipPause => 'バッチ時は LLM 確認停止をスキップ';

  @override
  String workflowBatchRunCount(int count) {
    return 'バッチ実行 ($count)';
  }

  @override
  String get workflowBatchEmptyHint => '複数の衣装やプロンプトの行を追加して一括実行できます。';

  @override
  String workflowBatchProgress(int done, int total) {
    return 'バッチ $done/$total';
  }

  @override
  String get workflowBatchResults => 'バッチ結果';

  @override
  String get workflowBatchRowFailed => '失敗';

  @override
  String get workflowBatchUseDefault => 'ノードの既定値を使用';

  @override
  String get workflowRunStatusPartialFailed => '一部失敗';

  @override
  String get workflowIssueDuplicateNodeId => '重複するノード ID が見つかりました。';

  @override
  String get workflowZoomIn => '拡大';

  @override
  String get workflowZoomOut => '縮小';

  @override
  String get workflowAssetsEmpty => 'ギャラリーに画像がまだありません。';

  @override
  String get workflowSwitchWorkflow => 'ワークフローを切替';

  @override
  String get workflowNew => '新規ワークフロー';

  @override
  String get workflowNewBlank => '空のワークフローを作成';

  @override
  String get workflowRename => '名前を変更';

  @override
  String get workflowRenameTitle => 'ワークフロー名を変更';

  @override
  String get workflowRenameHint => 'ワークフロー名を入力';

  @override
  String get workflowRenamed => 'ワークフロー名を変更しました';

  @override
  String get workflowDuplicate => '複製';

  @override
  String get workflowDuplicated => 'ワークフローを複製しました';

  @override
  String workflowCopyName(String name) {
    return '$name (コピー)';
  }

  @override
  String get workflowSavedState => '保存済み';

  @override
  String get workflowDeleteCurrent => 'ワークフローを削除';

  @override
  String get workflowDeleted => 'ワークフローを削除しました';

  @override
  String get workflowDeletedResetBlank => '最後のワークフローを削除し、空のワークフローを作成しました';

  @override
  String get workflowToggleLeftPanel => '左パネルを切替';

  @override
  String get workflowToggleRightPanel => '右インスペクターを切替';

  @override
  String workflowDeleteConfirmNamed(String name) {
    return '「$name」とその実行履歴を削除しますか？';
  }

  @override
  String get workflowPickFromGallery => 'ギャラリーから選択';

  @override
  String get workflowPickFromFiles => 'ファイルから選択…';

  @override
  String get workflowGalleryPickerTitle => 'ギャラリーから画像を選択';

  @override
  String get workflowGalleryPickerMultiTitle => 'ギャラリーから画像を追加';

  @override
  String get workflowGallerySearchHint => 'ファイル名やフォルダ名で絞り込み…';

  @override
  String workflowGallerySelectedCount(int count) {
    return '$count 枚選択中';
  }

  @override
  String get workflowGalleryUseSelected => 'この画像を使用';

  @override
  String workflowGalleryAddSelected(int count) {
    return '$count 枚を追加';
  }

  @override
  String get workflowGalleryEmptyHint => 'このビューに画像がありません。タブ切替、フォルダ追加、またはファイルから読み込めます。';

  @override
  String get workflowClearImage => '画像をクリア';

  @override
  String get workflowInspectorNodeSettings => 'ノード設定';

  @override
  String get workflowInspectorActions => 'クイック操作';

  @override
  String get workflowInspectorReviewSection => 'プロンプト確認';

  @override
  String get workflowInspectorOutputSection => '出力結果';

  @override
  String get workflowBatchRowsSection => 'バッチ行';

  @override
  String get workflowNodeEnabled => 'このノードを有効にする';

  @override
  String get workflowEnableNode => 'ノードを有効化';

  @override
  String get workflowDisableNode => 'ノードを無効化';

  @override
  String get workflowStatusDisabled => '無効';

  @override
  String get workflowStatusSkipped => 'スキップ';

  @override
  String get workflowDisabledDownstreamHint => 'このノードは無効です。依存する下流ノードは実行されません。';

  @override
  String get workflowUpstreamDisabledHint => '上流ノードが無効なためスキップされます。';

  @override
  String get workflowIssueAllNodesDisabled => 'すべてのノードが無効になっています。';

  @override
  String get workflowNodePromptMerge => 'プロンプト結合';

  @override
  String get workflowPortPromptA => 'プロンプト A';

  @override
  String get workflowPortPromptB => 'プロンプト B';

  @override
  String get workflowPromptMergeSeparator => '区切り文字';

  @override
  String get workflowPromptMergeSepDoubleNewline => '空行（\\n\\n）';

  @override
  String get workflowPromptMergeSepNewline => '改行（\\n）';

  @override
  String get workflowPromptMergeSepComma => 'カンマ（, ）';

  @override
  String get workflowPromptMergeSepSpace => 'スペース';

  @override
  String get workflowPromptMergeSepCustom => 'カスタム';

  @override
  String get workflowPromptMergeCustomSepLabel => 'カスタム区切り文字';

  @override
  String get workflowPromptMergeCustomSepHint => '例：\" | \" や \"; \"';

  @override
  String get workflowPromptMergeFallbackA => '既定プロンプト A';

  @override
  String get workflowPromptMergeFallbackB => '既定プロンプト B';

  @override
  String get workflowPromptMergeHint => 'プロンプト A / B を接続して 1 つのテキストに結合します。';

  @override
  String get workflowPromptMergePreview => '結合結果';

  @override
  String get workflowNodeGroupInput => '入力';

  @override
  String get workflowNodeGroupPrompt => 'プロンプト';

  @override
  String get workflowNodeGroupImage => '画像';

  @override
  String get workflowNodeGroupOutput => '出力';
}
