import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_card.dart';
import '../../player/widgets/music_player.dart';

/// Port of the web `MusicBarV2` + `SyncControls`: a floating card with the mode's [tools]
/// and main [controls], sitting on top of the player bar.
class SyncBottomBar extends StatelessWidget {
  const SyncBottomBar({super.key, required this.tools, required this.controls});

  final Widget tools;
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                tools,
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
