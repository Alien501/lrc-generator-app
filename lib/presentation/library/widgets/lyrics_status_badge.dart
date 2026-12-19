import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_badge.dart';
import '../../../domain/entities/lyrics_status.dart';
import '../../../domain/entities/song.dart';
import '../library_controller.dart';

/// "Synced · .lrc", "Plain · Tags", "No lyrics"; how the lyrics are timed, then where they live.
/// Read from the library index, so it only rebuilds when this song's status changes.
class LyricsStatusBadge extends ConsumerWidget {
  const LyricsStatusBadge({super.key, required this.song});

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
    if (status == null) return AppBadge(label: '…', color: context.colors.mutedForeground);

    final source = switch (status.source) {
      LyricsSource.lrcFile => '.lrc',
      LyricsSource.ttmlFile => '.ttml',
      LyricsSource.tags => 'Tags',
      LyricsSource.none => null,
    };
    return switch (status.timing) {
      LyricsTiming.synced => AppBadge(label: 'Synced · $source', color: context.colors.success),
      LyricsTiming.plain => AppBadge(label: 'Plain · $source', color: context.colors.warning),
      LyricsTiming.none => AppBadge(label: 'No lyrics', color: context.colors.mutedForeground),
    };
  }
}
