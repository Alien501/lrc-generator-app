import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../player/widgets/music_player.dart';

/// The bottom of a sync screen: the mode's occasional [tools], its main [controls], then the player.
class SyncBottomBar extends StatelessWidget {
  const SyncBottomBar({super.key, required this.tools, required this.controls});

  final Widget tools;
  final Widget controls;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.page,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [tools, controls, const MusicPlayer()],
          ),
        ),
      ),
    );
  }
}
