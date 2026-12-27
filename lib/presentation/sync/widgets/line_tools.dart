import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/sync/sync_session.dart';
import '../sync_controller.dart';
import '../../preview/preview_screen.dart';
import 'voice_button.dart';

/// Port of the web `LyricUtils`: add an instrumental or blank line below, duplicate or remove
/// the active line, preview, and set who sings it. Line by line only; word by word has [WordTools].
class LineTools extends ConsumerWidget {
  const LineTools({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);
    final atStart = ref.watch(syncProvider.select((s) => s.activeLine < 0));

    return Column(
      spacing: 8,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            ButtonGroup(
              children: [
                AppButton(
                  onPressed: () => sync.editLine(LineEdit.insertBelow, text: '♪'),
                  icon: AppIcons.musicNote,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Insert instrumental line below',
                ),
                AppButton(
                  onPressed: () => sync.editLine(LineEdit.insertBelow),
                  icon: AppIcons.lineAdd,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Insert blank line below',
                ),
                AppButton(
                  onPressed: atStart ? null : () => sync.editLine(LineEdit.duplicate),
                  icon: AppIcons.duplicate,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Duplicate this line',
                ),
                AppButton(
                  onPressed: atStart ? null : () => sync.editLine(LineEdit.remove),
                  icon: AppIcons.lineRemove,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Remove this line',
                ),
              ],
            ),
            AppButton.icon(
              onPressed: () => PreviewScreen.show(context, song),
              icon: AppIcons.preview,
              variant: ButtonVariant.outline,
              tooltip: 'Lyrics preview',
            ),
          ],
        ),
        const VoiceButton(),
      ],
    );
  }
}
