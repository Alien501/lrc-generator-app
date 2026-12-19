import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/sync/sync_session.dart';
import '../sync_controller.dart';
import '../../preview/preview_screen.dart';
import 'singer_sheet.dart';

/// Port of the web `LyricUtils`: add an instrumental, blank or duplicate line below, remove the one below,
/// preview, and set who sings the active line.
class LineTools extends ConsumerWidget {
  const LineTools({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);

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
                  onPressed: () => sync.editBelow(LineEdit.insertBelow, text: '♪'),
                  icon: AppIcons.musicNote,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Insert instrumental line below',
                ),
                AppButton(
                  onPressed: () => sync.editBelow(LineEdit.insertBelow),
                  icon: AppIcons.lineAdd,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Insert blank line below',
                ),
                AppButton(
                  onPressed: () => sync.editBelow(LineEdit.duplicateBelow),
                  icon: AppIcons.duplicate,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Duplicate line below',
                ),
                AppButton(
                  onPressed: () => sync.editBelow(LineEdit.removeBelow),
                  icon: AppIcons.lineRemove,
                  variant: ButtonVariant.secondary,
                  tooltip: 'Remove line below',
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
        const _VoiceRow(),
      ],
    );
  }
}

/// The active line's singer and background flag; tap to change them.
class _VoiceRow extends ConsumerWidget {
  const _VoiceRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(syncProvider.select((s) => s.activeLine));
    final line = ref.watch(syncProvider.select((s) => s.current));
    final singers = ref.watch(syncProvider.select((s) => s.singers));
    final singer = singers.where((s) => s.id == line?.singer).firstOrNull;
    final label = [singer?.name ?? 'No singer', if (line?.isBackground ?? false) 'Background'].join(' · ');

    return AppButton(
      onPressed: line == null ? null : () => SingerSheet.show(context, index),
      icon: AppIcons.mic,
      label: label,
      variant: ButtonVariant.outline,
      height: 32,
      tooltip: 'Who sings this line',
    );
  }
}
