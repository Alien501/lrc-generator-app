import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_card.dart';
import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../common/song_artwork.dart';
import '../fetch/widgets/credit_line.dart';
import '../player/player_controller.dart';
import '../player/widgets/music_player.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import '../sync/widgets/sync_top_bar.dart';
import 'widgets/lyrics_editor.dart';
import 'widgets/start_sync_bar.dart';

/// The mobile version of the web app's main page: the song is already chosen, its stored
/// lyrics (or an unfinished sync) are loaded, and the user checks them before syncing.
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

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SyncTopBar(song: widget.song, showSave: false),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  spacing: 10,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(8, 8, 4, 4),
                      child: Row(
                        spacing: 10,
                        children: [
                          SongArtwork(song: widget.song, size: 56),
                          const Expanded(child: MusicPlayer()),
                        ],
                      ),
                    ),
                    if (stored == null)
                      const Expanded(child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                    else ...[
                      _resumed ? _ResumedDraft(onStartOver: _startOver) : _FoundLyrics(stored: stored),
                      if (ref.watch(syncProvider.select((s) => s.credit)) case final credit?)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: CreditLine(credit: credit),
                        ),
                      Expanded(child: LyricsEditor(song: widget.song)),
                    ],
                  ],
                ),
              ),
            ),
            if (stored != null) StartSyncBar(song: widget.song),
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
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.success),
          ),
        ),
        AppButton(onPressed: onStartOver, label: 'Start over', variant: ButtonVariant.ghost, height: 28),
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
      LyricsTiming.synced => 'Synced lyrics found in $where. Re-sync or fine-tune them.',
      LyricsTiming.plain => 'Plain lyrics found in $where. Ready to sync.',
      LyricsTiming.none => 'No lyrics found. Fetch them, or paste or type them below.',
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Text(message, style: TextStyle(fontSize: 13, color: context.colors.mutedForeground)),
    );
  }
}
