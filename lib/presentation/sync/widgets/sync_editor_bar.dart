import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/song.dart';
import '../../save/save_sheet.dart';
import '../sync_controller.dart';
import 'sync_guide.dart';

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

    return ColoredBox(
      color: context.colors.page,
      child: Column(
        children: [
          SizedBox(
            height: 58,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 0,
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
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '$done of $total lines',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                        ),
                      ],
                    ),
                  ),
                  AppButton.icon(onPressed: history.canUndo ? sync.undo : null, icon: AppIcons.undo, tooltip: 'Undo'),
                  Transform.flip(
                    flipX: true,
                    child: AppButton.icon(
                      onPressed: history.canRedo ? sync.redo : null,
                      icon: AppIcons.undo,
                      tooltip: 'Redo',
                    ),
                  ),
                  AppButton.icon(onPressed: () => SyncGuide.show(context), icon: AppIcons.info, tooltip: 'How to sync'),
                  const SizedBox(width: 2),
                  AppButton(
                    onPressed: () => SaveSheet.show(context, song),
                    label: 'Save',
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                ],
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : done / total),
            duration: AppMotion.standard,
            curve: Curves.linear,
            builder: (context, value, _) =>
                LinearProgressIndicator(value: value, minHeight: 2, backgroundColor: context.colors.secondary),
          ),
        ],
      ),
    );
  }
}
