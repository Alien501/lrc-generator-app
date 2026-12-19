import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_card.dart';
import '../../../domain/entities/song.dart';
import '../../player/widgets/music_player.dart';
import 'line_tools.dart';

/// Port of the web `MusicBarV2` + `SyncControls`: a floating card with the line tools and
/// the mode's own [controls], sitting on top of the player bar.
class SyncBottomBar extends StatelessWidget {
  const SyncBottomBar({super.key, required this.song, required this.controls});

  final Song song;
  final Widget controls;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: AppCard(
            elevated: true,
            padding: const EdgeInsets.all(12),
            child: Column(
              spacing: 14,
              children: [
                LineTools(song: song),
                controls,
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
          decoration: BoxDecoration(
            color: context.colors.card,
            border: Border(top: BorderSide(color: context.colors.border)),
          ),
          child: const SafeArea(top: false, child: MusicPlayer()),
        ),
      ],
    );
  }
}
