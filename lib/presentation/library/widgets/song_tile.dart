import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/select_mark.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/formats/time_format.dart';
import '../../common/song_artwork.dart';
import '../../providers.dart';
import 'lyrics_mark.dart';

class SongTile extends ConsumerWidget {
  const SongTile({super.key, required this.song, required this.onTap, this.onLongPress, this.selected});

  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Null outside of selecting.
  final bool? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(draftIdentitiesProvider.select((ids) => ids.value?.contains(song.identity) ?? false));
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: AppMotion.toggle,
        color: selected == true ? colors.secondary : colors.page.withValues(alpha: 0),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            AnimatedSize(
              duration: AppMotion.toggle,
              curve: AppMotion.easeOut,
              child: selected == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: SelectMark(selected: selected!),
                    ),
            ),
            SongArtwork(song: song, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        if (draft)
                          TextSpan(
                            text: 'Draft · ',
                            style: TextStyle(color: colors.foreground, fontWeight: FontWeight.w600),
                          ),
                        TextSpan(text: '${song.artist} · ${formatClock(song.duration.inMilliseconds / 1000)}'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: colors.mutedForeground),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            LyricsMark(song: song),
          ],
        ),
      ),
    );
  }
}
