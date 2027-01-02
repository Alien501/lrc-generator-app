import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/lyrics_result.dart';
import '../../settings/settings_controller.dart';
import '../../song/song_screen.dart';
import '../now_playing_controller.dart';
import 'other_lyrics_sheet.dart';

/// Play and pause the other app, nudge the lyrics against the music, and the occasional actions.
class NowPlayingControls extends ConsumerWidget {
  const NowPlayingControls({super.key});

  static const _step = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(nowPlayingProvider);
    final controller = ref.read(nowPlayingProvider.notifier);
    final colors = context.colors;
    final playing = state.playing?.clock.playing ?? false;
    final (librarySong, options) = switch (state.lyrics) {
      LyricsFound(:final librarySong, :final options) ||
      LyricsNotFound(:final librarySong, :final options) => (librarySong, options),
      _ => (null, const <LyricsResult>[]),
    };
    final lockScreen = ref.watch(settingsProvider.select((s) => s.value?.lockScreenLyrics ?? false));
    final offset = state.offset.inMilliseconds / 1000;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Row(
            children: [
              AppButton.icon(
                onPressed: controller.togglePlay,
                icon: playing ? AppIcons.pause : AppIcons.play,
                variant: ButtonVariant.primary,
                height: 52,
                tooltip: playing ? 'Pause' : 'Play',
              ),
              const Spacer(),
              Text('Lyrics', style: TextStyle(fontSize: 13, color: colors.mutedForeground)),
              AppButton(
                onPressed: () => controller.nudge(-_step),
                label: 'Earlier',
                variant: ButtonVariant.ghost,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              SizedBox(
                width: 56,
                child: Text(
                  '${offset > 0 ? '+' : ''}${offset.toStringAsFixed(2)}s',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFamily: AppFonts.mono),
                ),
              ),
              AppButton(
                onPressed: () => controller.nudge(_step),
                label: 'Later',
                variant: ButtonVariant.ghost,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              if (options.isNotEmpty)
                AppButton(
                  onPressed: () => OtherLyricsSheet.show(context, options),
                  icon: AppIcons.search,
                  label: 'Other lyrics',
                  variant: ButtonVariant.secondary,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              if (librarySong != null)
                AppButton(
                  onPressed: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => SongScreen(song: librarySong))),
                  icon: AppIcons.edit,
                  label: 'Fix lyrics',
                  variant: ButtonVariant.secondary,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              const Spacer(),
              Text('Lock screen', style: TextStyle(fontSize: 13, color: colors.mutedForeground)),
              Switch(value: lockScreen, onChanged: controller.setLockScreenLyrics),
            ],
          ),
        ],
      ),
    );
  }
}
