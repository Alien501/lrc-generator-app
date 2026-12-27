import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/song.dart';
import '../../save/save_sheet.dart';
import '../sync_controller.dart';
import 'sync_guide.dart';

/// Where you are in the song, a way back from mistakes, saving, and help.
class SyncEditorBar extends ConsumerWidget {
  const SyncEditorBar({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (done, total) = ref.watch(
      syncProvider.select((s) {
        final sung = s.lines.where((l) => !l.isBlank);
        return (sung.where((l) => l.isSynced(s.mode)).length, sung.length);
      }),
    );
    final history = ref.watch(syncHistoryProvider);
    final sync = ref.read(syncProvider.notifier);

    return Container(
      color: context.colors.card,
      child: Column(
        children: [
          SizedBox(
            height: 58,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 6,
                children: [
                  AppButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: AppIcons.arrowBack,
                    tooltip: 'Back',
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '$done of $total lines',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: context.colors.mutedForeground),
                        ),
                      ],
                    ),
                  ),
                  ButtonGroup(
                    children: [
                      AppButton.icon(
                        onPressed: history.canUndo ? sync.undo : null,
                        icon: AppIcons.undo,
                        tooltip: 'Undo',
                      ),
                      Transform.flip(
                        flipX: true,
                        child: AppButton.icon(
                          onPressed: history.canRedo ? sync.redo : null,
                          icon: AppIcons.undo,
                          tooltip: 'Redo',
                        ),
                      ),
                    ],
                  ),
                  AppButton(onPressed: () => SaveSheet.show(context, song), label: 'Save'),
                  AppButton.icon(onPressed: () => SyncGuide.show(context), icon: AppIcons.info, tooltip: 'How to sync'),
                ],
              ),
            ),
          ),
          LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 2,
            backgroundColor: context.colors.border,
          ),
        ],
      ),
    );
  }
}
