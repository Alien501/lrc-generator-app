import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../common/song_artwork.dart';
import '../common/credit_line.dart';
import '../player/player_controller.dart';
import '../player/widgets/music_player.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import 'widgets/lyrics_editor.dart';
import 'widgets/start_sync_bar.dart';

/// One song before syncing: its stored lyrics (or an unfinished sync) are loaded to check, edit or fetch.
class SongScreen extends ConsumerStatefulWidget {
  const SongScreen({super.key, required this.song});

  final Song song;

  @override
  ConsumerState<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends ConsumerState<SongScreen> {
  late final PlayerController _player = ref.read(playerProvider.notifier);
  late final SyncController _sync = ref.read(syncProvider.notifier);
  StoredLyrics? _stored;
  bool _resumed = false;

  @override
  void initState() {
    super.initState();
    // Providers cannot change while the widget tree is building, so this starts right after.
    Future.microtask(_open);
  }

  Future<void> _open() async {
    await _player.open(widget.song);
    final stored = await ref.read(storedLyricsProvider(widget.song).future);
    final resumed = await _sync.open(widget.song, stored);
    if (mounted) {
      setState(() {
        _stored = stored;
        _resumed = resumed;
      });
    }
  }

  Future<void> _startOver() async {
    await _sync.startOver(_stored!);
    setState(() => _resumed = false);
  }

  @override
  void dispose() {
    _player.pause();
    _sync.flush();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stored = _stored;
    final song = widget.song;
    // While typing, the keyboard takes half the screen: the header and the start bar step aside so the lyrics box and
    // the player, to hear the song while writing, get what is left.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AnimatedSize(
              duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.standard,
              curve: AppMotion.easeInOut,
              alignment: Alignment.topCenter,
              child: typing ? const SizedBox(width: double.infinity) : _Header(song: song),
            ),
            Padding(padding: EdgeInsets.fromLTRB(20, typing ? 8 : 0, 16, 12), child: const MusicPlayer()),
            if (stored == null)
              const Expanded(child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
            else ...[
              if (!typing)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 16, 6),
                  child: _resumed ? _ResumedDraft(onStartOver: _startOver) : _FoundLyrics(stored: stored),
                ),
              // Keyed: rows above it come and go with the keyboard, and the box must keep its focus through that.
              Expanded(
                key: const ValueKey('lyrics'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LyricsEditor(song: song, typing: typing),
                ),
              ),
              if (ref.watch(syncProvider.select((s) => s.credit)) case final credit? when !typing)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: CreditLine(credit: credit),
                  ),
                ),
              if (typing) const SizedBox(height: 12) else StartSyncBar(song: song),
            ],
          ],
        ),
      ),
    );
  }
}

/// Back, and which song this is, in one row: the lyrics below are what this screen is for. Steps aside while typing.
class _Header extends StatelessWidget {
  const _Header({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 16, 10),
      child: Row(
        spacing: 12,
        children: [
          AppButton.icon(onPressed: () => Navigator.of(context).maybePop(), icon: AppIcons.arrowBack, tooltip: 'Back'),
          SongArtwork(song: song, size: 44),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2),
                ),
                if (song.artist.isNotEmpty)
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: context.colors.mutedForeground),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumedDraft extends StatelessWidget {
  const _ResumedDraft({required this.onStartOver});

  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Picked up where you left off.',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.colors.success),
          ),
        ),
        AppButton(onPressed: onStartOver, label: 'Start over', variant: ButtonVariant.ghost, height: 32),
      ],
    );
  }
}

class _FoundLyrics extends StatelessWidget {
  const _FoundLyrics({required this.stored});

  final StoredLyrics stored;

  @override
  Widget build(BuildContext context) {
    final where = switch (stored.source) {
      LyricsSource.lrcFile => 'an .lrc file next to the song',
      LyricsSource.ttmlFile => 'a .ttml file next to the song',
      LyricsSource.tags => "the song's tags",
      LyricsSource.none => '',
    };
    final message = switch (stored.timing) {
      LyricsTiming.synced => 'Synced lyrics from $where.',
      LyricsTiming.plain => 'Plain lyrics from $where. Ready to sync.',
      LyricsTiming.none => 'No lyrics yet. Fetch them, or type them below.',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(message, style: TextStyle(fontSize: 13, height: 1.35, color: context.colors.mutedForeground)),
      ),
    );
  }
}
