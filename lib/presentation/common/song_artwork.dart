import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/song.dart';
import '../providers.dart';

/// The song's cover art, or a music note while it loads or when there is none.
class SongArtwork extends ConsumerWidget {
  const SongArtwork({super.key, required this.song, this.size = 40});

  final Song song;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(artworkProvider(song)).value;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SizedBox.square(
        dimension: size,
        child: bytes == null
            ? ColoredBox(
                color: context.colors.secondary,
                child: Center(
                  child: AppIcon(AppIcons.musicNote, color: context.colors.mutedForeground, size: size / 2),
                ),
              )
            : Image.memory(bytes, fit: BoxFit.cover, cacheWidth: pixels, gaplessPlayback: true),
      ),
    );
  }
}
