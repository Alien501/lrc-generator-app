import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_icon.dart';
import '../now_playing_controller.dart';
import '../now_playing_screen.dart';

/// Under the library while another app plays music: what it is, and a way to its lyrics.
class NowPlayingBar extends ConsumerWidget {
  const NowPlayingBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(nowPlayingProvider.select((s) => s.allowed == true ? s.playing?.track : null));
    final colors = context.colors;

    return AnimatedSwitcher(
      duration: AppMotion.standard,
      transitionBuilder: (child, animation) => AppMotion.fadeRise(context, child, animation),
      child: track == null
          ? const SizedBox.shrink()
          : Padding(
              key: ValueKey(track.key),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Material(
                color: colors.secondary,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => NowPlayingScreen.show(context),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      spacing: 12,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: SizedBox.square(
                            dimension: 44,
                            child: track.artwork == null
                                ? ColoredBox(
                                    color: colors.raised,
                                    child: Center(child: AppIcon(AppIcons.musicNote, color: colors.mutedForeground)),
                                  )
                                : Image.memory(track.artwork!, fit: BoxFit.cover, gaplessPlayback: true),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Lyrics for what is playing in ${track.app}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: colors.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                        AppIcon(AppIcons.chevronRight, color: colors.mutedForeground),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
