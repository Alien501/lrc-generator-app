import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_card.dart';
import '../../domain/entities/lyrics_filter.dart';
import '../../domain/entities/song.dart';
import '../batch/batch_screen.dart';
import '../providers.dart';
import '../settings/settings_screen.dart';
import '../song/song_screen.dart';
import 'library_controller.dart';
import 'widgets/access_prompt.dart';
import 'widgets/lyrics_filter_bar.dart';
import 'widgets/song_tile.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<Song> _incoming;
  String _query = '';
  LyricsFilter _filter = LyricsFilter.all;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.read(libraryProvider.notifier).recheckAccess());
    _incoming = ref.read(incomingAudioProvider).songs.listen(_openIncoming);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _incoming.cancel();
    super.dispose();
  }

  Future<void> _pickSong() async {
    final song = await ref.read(audioFilePickerProvider).pick();
    if (song != null && mounted) _open(song);
  }

  /// A song sent from another app replaces whatever is open. If it is a library song,
  /// the library's copy is used so its title, artist and art come along.
  void _openIncoming(Song song) {
    final library = ref.read(libraryProvider).value;
    final known = library is Songs ? library.all.where((s) => s.path == song.path).firstOrNull : null;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _open(song.isCopy ? song : known ?? song);
  }

  void _open(Song song) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SongScreen(song: song)));

  void _openBatch() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BatchScreen()));

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(onPick: _pickSong, onBatch: library.value is Songs ? _openBatch : null),
            Expanded(
              child: switch (library) {
                AsyncData(value: NeedsAccess(:final denied)) => AccessPrompt(
                  denied: denied,
                  onAllow: ref.read(libraryProvider.notifier).requestAccess,
                  onPick: _pickSong,
                ),
                AsyncData(value: Songs(:final checking)) => _SongList(
                  songs: _search(ref.watch(filteredSongsProvider(_filter))),
                  checking: checking,
                  filter: _filter,
                  searching: _query.trim().isNotEmpty,
                  onQuery: (q) => setState(() => _query = q),
                  onFilter: (f) => setState(() => _filter = f),
                  onRefresh: ref.read(libraryProvider.notifier).rescan,
                  onOpen: _open,
                ),
                AsyncError(:final error) => _Message('Could not read your music.\n$error'),
                _ => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Song> _search(List<Song> songs) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return songs;
    return songs.where((s) => s.title.toLowerCase().contains(q) || s.artist.toLowerCase().contains(q)).toList();
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onPick, required this.onBatch});

  final VoidCallback onPick;

  /// Null while there is no library to work through.
  final VoidCallback? onBatch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            const Expanded(
              child: Text('LRC Generator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            if (onBatch != null) ...[
              AppButton.icon(onPressed: onBatch, icon: AppIcons.download, tooltip: 'Batch download lyrics'),
              const SizedBox(width: 6),
            ],
            AppButton.icon(onPressed: onPick, icon: AppIcons.folder, tooltip: 'Pick a song from files'),
            const SizedBox(width: 6),
            AppButton.icon(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
              icon: AppIcons.settings,
              tooltip: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _SongList extends StatelessWidget {
  const _SongList({
    required this.songs,
    required this.checking,
    required this.filter,
    required this.searching,
    required this.onQuery,
    required this.onFilter,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<Song> songs;
  final ({int done, int total})? checking;
  final LyricsFilter filter;
  final bool searching;
  final ValueChanged<String> onQuery;
  final ValueChanged<LyricsFilter> onFilter;
  final Future<void> Function() onRefresh;
  final ValueChanged<Song> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            onChanged: onQuery,
            decoration: InputDecoration(
              hintText: 'Search songs or artists',
              prefixIcon: Padding(
                padding: EdgeInsets.all(10),
                child: AppIcon(AppIcons.search, color: context.colors.mutedForeground, size: 18),
              ),
              prefixIconConstraints: BoxConstraints(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        LyricsFilterBar(selected: filter, onSelected: onFilter),
        if (checking case (:final done, :final total)) _Checking(done: done, total: total),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: songs.isEmpty
                ? ListView(children: [_Message(_emptyMessage)])
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: songs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, i) => SongTile(song: songs[i], onTap: () => onOpen(songs[i])),
                  ),
          ),
        ),
      ],
    );
  }

  String get _emptyMessage {
    if (searching) return 'No matches.';
    if (filter == LyricsFilter.all) return 'No songs found on this device.';
    if (checking != null) return 'Still checking songs for lyrics…';
    return 'No songs in "${filter.label}".';
  }
}

/// A slim progress line while new or changed songs are checked for lyrics.
class _Checking extends StatelessWidget {
  const _Checking({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: total == 0 ? null : done / total,
                minHeight: 3,
                backgroundColor: context.colors.border,
              ),
            ),
          ),
          Text(
            'Checking lyrics $done of $total',
            style: TextStyle(fontSize: 11, fontFamily: AppFonts.mono, color: context.colors.mutedForeground),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.colors.mutedForeground),
      ),
    );
  }
}
