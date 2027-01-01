import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import '../common/artwork_backdrop.dart';
import 'now_playing_controller.dart';
import 'widgets/now_playing_controls.dart';
import 'widgets/now_playing_lyrics.dart';
import 'widgets/now_playing_message.dart';

/// Lyrics for whatever another app is playing: Spotify, YouTube Music or any player.
class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  static Future<void> show(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen()));

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Coming back from system settings, where access may just have been allowed.
    _lifecycle = AppLifecycleListener(onResume: ref.read(nowPlayingProvider.notifier).recheckAccess);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nowPlayingProvider);
    final controller = ref.read(nowPlayingProvider.notifier);
    final playing = state.playing;

    final body = switch ((state.allowed, playing, state.lyrics)) {
      (null, _, _) => const SizedBox.shrink(),
      (false, _, _) => NowPlayingMessage(
        icon: AppIcons.musicNote,
        title: 'Lyrics for any player',
        text:
            'See the lyrics of whatever Spotify, YouTube Music or any other app is playing, in time with the song. '
            'Android shares what is playing only with apps allowed to read notifications. '
            'LRC Generator reads just the song and where it is, never your messages.',
        action: AppButton(onPressed: controller.openAccessSettings, label: 'Allow access', height: 50),
      ),
      (true, null, _) => const NowPlayingMessage(
        icon: AppIcons.musicNote,
        title: 'Nothing playing',
        text: 'Play a song in any app and its lyrics show up here.',
      ),
      (true, _, LyricsSearching() || null) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      (true, _, LyricsNotFound()) => const NowPlayingMessage(
        icon: AppIcons.search,
        title: 'No synced lyrics yet',
        text:
            'None of the lyrics sources has timed lyrics for this song. Choose other lyrics below, or sync it '
            'yourself if it is in your library.',
      ),
      (true, _, LyricsFound(:final lines, :final credit)) => NowPlayingLyrics(lines: lines, credit: credit),
    };

    return ArtworkBackdrop(
      artwork: playing?.track.artwork,
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: playing?.track.artwork == null ? context.colors.page : Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                _Header(title: playing?.track.title, artist: playing?.track.artist, app: playing?.track.app),
                Expanded(child: body),
                if (state.allowed == true && playing != null) const NowPlayingControls(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.artist, required this.app});

  final String? title;
  final String? artist;
  final String? app;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          spacing: 4,
          children: [
            AppButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: AppIcons.arrowBack,
              tooltip: 'Back',
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title ?? 'Now playing',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  if (title != null)
                    Text(
                      [
                        artist,
                        if (app != null && app!.isNotEmpty) 'in $app',
                      ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
