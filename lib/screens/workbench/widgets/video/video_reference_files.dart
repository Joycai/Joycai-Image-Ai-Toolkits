import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../../core/constants.dart';
import '../../../../core/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/app_image.dart';
import '../../../../services/files/persistent_media_service.dart';
import '../../../../services/llm/protocols/generation_contract.dart';
import '../../../../state/workbench_ui_state.dart';
import '../../../../widgets/drag/app_drop_zone.dart';
import '../../../../widgets/ui/app_button.dart';
import '../../../../widgets/ui/app_icon_button.dart';
import '../../../../widgets/ui/app_snackbar.dart';
import 'video_drop_parts.dart';

/// The native video wire's additional reference inputs. Selection belongs to
/// WorkbenchUIState, including parked files after switching to another model.
class VideoReferenceFilesSection extends StatelessWidget {
  const VideoReferenceFilesSection({
    super.key,
    required this.contract,
    required this.maxImages,
    this.captionStyle,
  });
  final GenerationProtocolContract contract;
  final int maxImages;
  bool get enabled => contract.referenceAudioVideo;
  final TextStyle? captionStyle;

  Future<void> _pick(BuildContext context, {required bool audio}) async {
    final state = context.read<WorkbenchUIState>();
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: audio ? ['wav', 'mp3'] : ['mp4', 'mov'],
    );
    try {
      for (final file in result) {
        if (file.path == null) continue;
        final path = await PersistentMediaService.instance.importFile(file.path!);
        if (!context.mounted) return;
        state.addVideoReferenceFiles([path], audio: audio);
      }
    } catch (error) {
      if (context.mounted) {
        AppSnackBar.error(context, AppLocalizations.of(context)!.importFailed('$error'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WorkbenchUIState>();
    final l10n = AppLocalizations.of(context)!;
    Future<void> importVideo(String source, {DropItem? drop}) async {
      if (!enabled || !['.mp4', '.mov'].contains(p.extension(source).toLowerCase())) {
        AppSnackBar.warning(context, l10n.dropVideosOnly);
        return;
      }
      try {
        final path = await PersistentMediaService.instance.importFile(
          source,
          appleBookmark: drop?.extraAppleBookmark,
        );
        if (!context.mounted) return;
        state.addVideoReferenceFiles([path], audio: false);
        announceVideoDrop(context, l10n.generationAddReferenceVideo);
      } catch (error) {
        if (context.mounted) AppSnackBar.error(context, l10n.importFailed('$error'));
      }
    }

    return DropTarget(
      onDragDone: (details) {
        for (final file in details.files) {
          importVideo(file.path, drop: file);
        }
      },
      child: DragTarget<AppImage>(
        onWillAcceptWithDetails: (d) => enabled && AppConstants.isVideoFile(d.data.path),
        onAcceptWithDetails: (d) => importVideo(d.data.path),
        builder: (context, candidates, rejected) => AppDropZoneFrame(
          state: rejected.isNotEmpty
              ? AppDropZoneState.reject
              : candidates.isNotEmpty
              ? AppDropZoneState.hover
              : AppDropZoneState.rest,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.generationReferenceMedia, style: captionStyle),
              const SizedBox(height: AppSpace.s4),
              if (enabled) ...[
                Text(
                  l10n.generationReferenceMediaLimits(
                    maxImages,
                    contract.maxReferenceVideos,
                    contract.maxReferenceAudios,
                    contract.maxReferenceMedia,
                    contract.minReferenceSeconds,
                    contract.maxReferenceTotalSeconds,
                  ),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                if (contract.referenceUpload)
                  Text(
                    l10n.generationReferenceUploadHint,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
              ],
              const SizedBox(height: AppSpace.s6),
              Wrap(
                spacing: AppSpace.s6,
                runSpacing: AppSpace.s4,
                children: [
                  AppButton(
                    variant: AppButtonVariant.secondary,
                    onPressed: enabled ? () => _pick(context, audio: false) : null,
                    icon: Icons.video_library_outlined,
                    label: l10n.generationAddReferenceVideo,
                  ),
                  AppButton(
                    variant: AppButtonVariant.secondary,
                    onPressed: enabled ? () => _pick(context, audio: true) : null,
                    icon: Icons.audiotrack_outlined,
                    label: l10n.generationAddReferenceAudio,
                  ),
                ],
              ),
              for (final audio in [false, true])
                for (final path in audio ? state.videoReferenceAudios : state.videoReferenceVideos)
                  Row(
                    children: [
                      Icon(
                        audio ? Icons.audiotrack_outlined : Icons.movie_outlined,
                        size: AppSize.iconSm,
                      ),
                      const SizedBox(width: AppSpace.s6),
                      Expanded(
                        child: Text(p.basename(path), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      AppIconButton(
                        tooltip: l10n.remove,
                        icon: Icons.close,
                        outlined: false,
                        iconSize: AppSize.iconSm,
                        onPressed: () => state.removeVideoReferenceFile(path, audio: audio),
                      ),
                    ],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
