import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/lyrics_status.dart';
import '../../../domain/entities/song.dart';
import '../library_controller.dart';

/// A dot and a word for the song's lyrics: "Synced", "Not synced" or "No lyrics", with where they are kept.
/// Read from the library index, so it only rebuilds when this song's status changes.
class LyricsMark extends ConsumerWidget {
  const LyricsMark({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      libraryProvider.select(
        (library) => switch (library.value) {
          final Songs songs => songs.statusOf(song),
          _ => null,
        },
      ),
    );
    final colors = context.colors;
    final (label, color) = switch (status?.timing) {
      null => ('Checking', colors.faded),
      LyricsTiming.synced => ('Synced', colors.success),
      LyricsTiming.plain => ('Not synced', colors.warning),
      LyricsTiming.none => ('No lyrics', colors.faded),
    };
    final place = switch (status?.source) {
      LyricsSource.lrcFile => '.lrc',
      LyricsSource.ttmlFile => '.ttml',
      LyricsSource.tags => 'tags',
      _ => null,
    };

    return AnimatedSwitcher(
      duration: AppMotion.standard,
      child: Column(
        key: ValueKey((label, place)),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 2,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: colors.mutedForeground),
              ),
            ],
          ),
          if (place != null)
            Text(
              place,
              style: TextStyle(fontSize: 11, fontFamily: AppFonts.mono, color: colors.faded),
            ),
        ],
      ),
    );
  }
}
