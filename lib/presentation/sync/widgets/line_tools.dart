import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/sync/sync_session.dart';
import '../sync_controller.dart';
import '../../preview/preview_screen.dart';
import 'voice_button.dart';

/// Add an instrumental or blank line below, duplicate or remove the active line, set who sings it,
/// and preview. Line by line only; word by word has [WordTools].
class LineTools extends ConsumerWidget {
  const LineTools({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);
    final atStart = ref.watch(syncProvider.select((s) => s.activeLine < 0));

    return Row(
      children: [
        AppButton.icon(
          onPressed: () => sync.editLine(LineEdit.insertBelow, text: '♪'),
          icon: AppIcons.musicNote,
          tooltip: 'Insert instrumental line below',
        ),
        AppButton.icon(
          onPressed: () => sync.editLine(LineEdit.insertBelow),
          icon: AppIcons.lineAdd,
          tooltip: 'Insert blank line below',
        ),
        AppButton.icon(
          onPressed: atStart ? null : () => sync.editLine(LineEdit.duplicate),
          icon: AppIcons.duplicate,
          tooltip: 'Duplicate this line',
        ),
        AppButton.icon(
          onPressed: atStart ? null : () => sync.editLine(LineEdit.remove),
          icon: AppIcons.lineRemove,
          tooltip: 'Remove this line',
        ),
        const Spacer(),
        const Flexible(
          flex: 4,
          child: VoiceButton(variant: ButtonVariant.ghost, empty: 'Singer'),
        ),
        AppButton.icon(
          onPressed: () => PreviewScreen.show(context, song),
          icon: AppIcons.preview,
          tooltip: 'Lyrics preview',
        ),
      ],
    );
  }
}
