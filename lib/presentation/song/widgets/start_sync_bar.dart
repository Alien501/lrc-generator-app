import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/entities/song.dart';
import '../../sync/line_sync_screen.dart';
import '../../sync/sync_controller.dart';
import '../../sync/word_sync_screen.dart';

class StartSyncBar extends ConsumerWidget {
  const StartSyncBar({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasText = ref.watch(syncProvider.select((s) => s.hasText));
    final detected = ref.watch(syncProvider.select((s) => s.loadedSynced ? s.mode : null));

    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

    return Padding(
      padding: const EdgeInsets.all(12),
      child: AppCard(
        elevated: true,
        child: Column(
          spacing: 8,
          children: [
            Text.rich(
              TextSpan(
                text: 'Start Syncing',
                children: [
                  if (detected != null)
                    TextSpan(
                      text: ' · Detected: ${detected == SyncMode.line ? 'Line-By-Line' : 'Word-By-Word'}',
                      style: TextStyle(color: context.colors.success, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.colors.mutedForeground),
            ),
            ButtonGroup(
              children: [
                AppButton(
                  onPressed: hasText ? () => open(LineSyncScreen(song: song)) : null,
                  label: 'Line-By-Line',
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                ),
                AppButton(
                  onPressed: hasText ? () => open(WordSyncScreen(song: song)) : null,
                  label: 'Word-By-Word',
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
