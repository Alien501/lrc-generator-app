import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../common/song_artwork.dart';
import '../common/credit_line.dart';
import '../player/player_controller.dart';
import '../player/widgets/music_player.dart';
import '../preview/preview_screen.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import '../common/back_bar.dart';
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

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackBar(
              trailing: stored?.timing == LyricsTiming.synced
                  ? AppButton(
                      onPressed: () => PreviewScreen.show(context, widget.song, singAlong: true),
                      icon: AppIcons.mic,
                      label: 'Sing along',
                      variant: ButtonVariant.secondary,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    )
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Row(
                spacing: 16,
                children: [
                  SongArtwork(song: song, size: 72),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          song.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (song.artist.isNotEmpty)
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14, color: context.colors.mutedForeground),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(padding: EdgeInsets.fromLTRB(20, 0, 16, 12), child: MusicPlayer()),
            if (stored == null)
              const Expanded(child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 16, 6),
                child: _resumed ? _ResumedDraft(onStartOver: _startOver) : _FoundLyrics(stored: stored),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LyricsEditor(song: song),
                ),
              ),
              if (ref.watch(syncProvider.select((s) => s.credit)) case final credit?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: CreditLine(credit: credit),
                  ),
                ),
              StartSyncBar(song: song),
            ],
          ],
        ),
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
      LyricsTiming.synced => 'Synced lyrics from $where. Re-sync or fine-tune them.',
      LyricsTiming.plain => 'Plain lyrics from $where. Ready to sync.',
      LyricsTiming.none => 'No lyrics yet. Fetch them, or paste or type them below.',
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
