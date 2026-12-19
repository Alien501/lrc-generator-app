import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_badge.dart';
import '../../../core/ui/app_card.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/formats/time_format.dart';
import '../../common/song_artwork.dart';
import '../../providers.dart';
import 'lyrics_status_badge.dart';

class SongTile extends ConsumerWidget {
  const SongTile({super.key, required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inProgress = ref.watch(draftIdentitiesProvider.select((ids) => ids.value?.contains(song.identity) ?? false));

    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          spacing: 12,
          children: [
            SongArtwork(song: song),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${song.artist} · ${formatClock(song.duration.inMilliseconds / 1000)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 4,
              children: [
                LyricsStatusBadge(song: song),
                if (inProgress) AppBadge(label: 'In progress', color: context.colors.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
