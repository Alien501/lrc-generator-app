import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/segmented.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/entities/song.dart';
import '../../preview/preview_screen.dart';
import '../../sync/line_sync_screen.dart';
import '../../sync/sync_controller.dart';
import '../../sync/word_sync_screen.dart';

/// Line by line or word by word, then one button to start, with sing along beside it once the lyrics are timed. Lyrics that already have word timing
/// start on word by word.
class StartSyncBar extends ConsumerStatefulWidget {
  const StartSyncBar({super.key, required this.song});

  final Song song;

  @override
  ConsumerState<StartSyncBar> createState() => _StartSyncBarState();
}

class _StartSyncBarState extends ConsumerState<StartSyncBar> {
  SyncMode? _chosen;

  @override
  Widget build(BuildContext context) {
    final hasText = ref.watch(syncProvider.select((s) => s.hasText));
    final synced = ref.watch(syncProvider.select((s) => s.lines.any((l) => l.time != null)));
    final detected = ref.watch(syncProvider.select((s) => s.loadedSynced ? s.mode : null));
    final mode = _chosen ?? detected ?? SyncMode.line;

    void start() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => mode == SyncMode.line ? LineSyncScreen(song: widget.song) : WordSyncScreen(song: widget.song),
      ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Segmented(
              values: SyncMode.values,
              selected: mode,
              labelOf: (m) => m == SyncMode.line ? 'Line by line' : 'Word by word',
              detailOf: (m) => m == detected ? 'found' : null,
              onSelected: (m) => setState(() => _chosen = m),
              height: 46,
              expand: true,
            ),
            Row(
              spacing: 8,
              children: [
                if (synced)
                  AppButton(
                    onPressed: () => PreviewScreen.show(context, widget.song, singAlong: true),
                    icon: AppIcons.mic,
                    label: 'Sing along',
                    variant: ButtonVariant.secondary,
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                Expanded(
                  child: AppButton(onPressed: hasText ? start : null, label: 'Start syncing', height: 50),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
