import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_badge.dart';
import '../../../domain/entities/lyrics_status.dart';
import '../../../domain/entities/song.dart';
import '../../providers.dart';

/// "Synced · .lrc", "Plain · Tags", "No lyrics"; how the lyrics are timed, then where they live.
class LyricsStatusBadge extends ConsumerWidget {
  const LyricsStatusBadge({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stored = ref.watch(storedLyricsProvider(song));

    return switch (stored) {
      AsyncData(:final value) => _badgeFor(context, value),
      AsyncError() => AppBadge(label: 'Unreadable', color: context.colors.destructive),
      _ => AppBadge(label: '…', color: context.colors.mutedForeground),
    };
  }

  Widget _badgeFor(BuildContext context, StoredLyrics lyrics) {
    final source = switch (lyrics.source) {
      LyricsSource.lrcFile => '.lrc',
      LyricsSource.ttmlFile => '.ttml',
      LyricsSource.tags => 'Tags',
      LyricsSource.none => null,
    };
    return switch (lyrics.timing) {
      LyricsTiming.synced => AppBadge(label: 'Synced · $source', color: context.colors.success),
      LyricsTiming.plain => AppBadge(label: 'Plain · $source', color: context.colors.warning),
      LyricsTiming.none => AppBadge(label: 'No lyrics', color: context.colors.mutedForeground),
    };
  }
}
