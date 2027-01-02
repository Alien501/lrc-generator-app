import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import '../../core/ui/search_field.dart';
import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../batch/widgets/batch_banner.dart';
import '../batch/widgets/start_batch_sheet.dart';
import '../providers.dart';
import '../now_playing/now_playing_screen.dart';
import '../now_playing/widgets/now_playing_bar.dart';
import '../settings/settings_screen.dart';
import '../song/song_screen.dart';
import 'library_controller.dart';
import 'widgets/access_prompt.dart';
import 'widgets/song_tile.dart';
import 'widgets/view_buttons.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<Song> _incoming;
  late final StreamSubscription<void> _openNowPlaying;

  /// Picked songs, by path; null when not picking.
  Set<String>? _selected;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.read(libraryProvider.notifier).recheckAccess());
    _incoming = ref.read(incomingAudioProvider).songs.listen(_openIncoming);
    _openNowPlaying = ref.read(nowPlayingSourceProvider).openRequests.listen((_) {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      NowPlayingScreen.show(context);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _incoming.cancel();
    _openNowPlaying.cancel();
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

  void _toggle(Song song) => setState(() {
    final selected = _selected ??= {};
    if (!selected.remove(song.path)) selected.add(song.path);
  });

  void _select(Iterable<Song> songs) => setState(() => _selected = {for (final s in songs) s.path});

  Future<void> _findLyrics(List<Song> songs) async {
    if (await StartBatchSheet.show(context, songs) && mounted) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    final selected = _selected;

    return PopScope(
      canPop: selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selected = null);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: switch (library) {
            AsyncData(value: NeedsAccess(:final denied)) => AccessPrompt(
              denied: denied,
              onAllow: ref.read(libraryProvider.notifier).requestAccess,
              onPick: _pickSong,
            ),
            AsyncData(value: final Songs songs) => _Library(
              library: songs,
              selected: selected,
              onOpen: (song) => selected == null ? _open(song) : _toggle(song),
              onLongPress: _toggle,
              onStartSelecting: () => _select(const []),
              onSelect: _select,
              onStopSelecting: () => setState(() => _selected = null),
              onFindLyrics: _findLyrics,
              onPick: _pickSong,
            ),
            AsyncError(:final error) => _Message('Could not read your music.\n$error'),
            _ => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          },
        ),
      ),
    );
  }
}

class _Library extends ConsumerStatefulWidget {
  const _Library({
    required this.library,
    required this.selected,
    required this.onOpen,
    required this.onLongPress,
    required this.onStartSelecting,
    required this.onSelect,
    required this.onStopSelecting,
    required this.onFindLyrics,
    required this.onPick,
  });

  final Songs library;
  final Set<String>? selected;
  final ValueChanged<Song> onOpen;
  final ValueChanged<Song> onLongPress;
  final VoidCallback onStartSelecting;
  final ValueChanged<Iterable<Song>> onSelect;
  final VoidCallback onStopSelecting;
  final ValueChanged<List<Song>> onFindLyrics;
  final VoidCallback onPick;

  @override
  ConsumerState<_Library> createState() => _LibraryState();
}

class _LibraryState extends ConsumerState<_Library> {
  /// Scrolling down the list tucks the title and filters away; scrolling up brings them back.
  bool _collapsed = false;

  bool _onScroll(ScrollUpdateNotification note) {
    final delta = note.scrollDelta ?? 0;
    // Back at the top always shows it; otherwise only a drag moves it, not a fling settling.
    final atTop = note.metrics.pixels <= 0;
    if (!atTop && (note.dragDetails == null || delta == 0)) return false;
    final collapsed = !atTop && delta > 0 && note.metrics.pixels > 24;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final _Library(
      :library,
      :selected,
      :onOpen,
      :onLongPress,
      :onStartSelecting,
      :onSelect,
      :onStopSelecting,
      :onFindLyrics,
      :onPick,
    ) = widget;
    final songs = ref.watch(visibleSongsProvider);
    // The selection header holds its controls, so it never tucks away.
    final collapsed = _collapsed && selected == null;
    final duration = AppMotion.reduced(context) ? Duration.zero : AppMotion.quick;
    final searching = ref.watch(songSearchProvider).trim().isNotEmpty;
    final filtered = ref.watch(songViewProvider.select((v) => v.filterCount > 0));

    return Column(
      children: [
        AnimatedSize(
          duration: duration,
          curve: AppMotion.easeOut,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: AppMotion.standard,
            switchInCurve: AppMotion.easeOut,
            switchOutCurve: AppMotion.easeOut,
            child: collapsed
                ? const SizedBox(key: ValueKey('collapsed'), width: double.infinity, height: 8)
                : selected == null
                ? _Header(library: library, onSelect: onStartSelecting, onPick: onPick)
                : _SelectingHeader(
                    count: selected.length,
                    allShown: songs.isNotEmpty && songs.every((s) => selected.contains(s.path)),
                    onClose: onStopSelecting,
                    onAll: () => onSelect(songs),
                    onNone: () => onSelect(const []),
                  ),
          ),
        ),
        const _SearchField(),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.easeOut,
          alignment: Alignment.topCenter,
          child: collapsed
              ? const SizedBox(width: double.infinity, height: 10)
              : const Column(children: [SizedBox(height: 14), ViewButtons(), SizedBox(height: 10)]),
        ),
        Expanded(
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: RefreshIndicator(
              onRefresh: ref.read(libraryProvider.notifier).rescan,
              child: songs.isEmpty
                  ? ListView(
                      children: [_Message(_emptyMessage(searching: searching, filtered: filtered))],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 32),
                      itemCount: songs.length,
                      itemExtent: 76,
                      itemBuilder: (context, i) {
                        final song = songs[i];
                        return SongTile(
                          song: song,
                          selected: selected?.contains(song.path),
                          onTap: () => onOpen(song),
                          onLongPress: () => onLongPress(song),
                        );
                      },
                    ),
            ),
          ),
        ),
        AnimatedSize(
          duration: AppMotion.standard,
          curve: AppMotion.easeOut,
          child: AnimatedSwitcher(
            duration: AppMotion.standard,
            transitionBuilder: (child, animation) => AppMotion.fadeRise(context, child, animation),
            child: selected == null
                ? const SafeArea(
                    top: false,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [NowPlayingBar(), BatchBanner()]),
                  )
                : _SelectionBar(
                    songs: [
                      for (final s in library.all)
                        if (selected.contains(s.path)) s,
                    ],
                    missing: [
                      for (final s in songs)
                        if (library.statusOf(s)?.timing == LyricsTiming.none) s,
                    ],
                    onSelect: onSelect,
                    onFindLyrics: onFindLyrics,
                  ),
          ),
        ),
      ],
    );
  }

  String _emptyMessage({required bool searching, required bool filtered}) {
    if (searching) return 'No matches.';
    if (!filtered) return 'No songs found on this device.';
    if (widget.library.checking != null) return 'Still checking songs for lyrics…';
    return 'No songs match these filters.';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.library, required this.onSelect, required this.onPick});

  final Songs library;
  final VoidCallback onSelect;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    final count = library.all.length;
    final withLyrics = library.statuses.values.where((s) => s.exists).length;
    final checking = library.checking;

    return Padding(
      key: const ValueKey('library'),
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                const Text('Library', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.8)),
                Text(
                  checking == null
                      ? '$count ${count == 1 ? 'song' : 'songs'} · $withLyrics with lyrics'
                      : 'Checking lyrics ${checking.done} of ${checking.total}…',
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              ],
            ),
          ),
          AppButton.icon(
            onPressed: count == 0 ? null : onSelect,
            icon: AppIcons.download,
            tooltip: 'Find lyrics for many songs',
          ),
          AppButton.icon(onPressed: onPick, icon: AppIcons.folder, tooltip: 'Open a song from files'),
          AppButton.icon(
            onPressed: () => NowPlayingScreen.show(context),
            icon: AppIcons.musicNote,
            tooltip: 'Lyrics for what is playing',
          ),
          AppButton.icon(
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
            icon: AppIcons.settings,
            tooltip: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _SelectingHeader extends StatelessWidget {
  const _SelectingHeader({
    required this.count,
    required this.allShown,
    required this.onClose,
    required this.onAll,
    required this.onNone,
  });

  final int count;
  final bool allShown;
  final VoidCallback onClose;
  final VoidCallback onAll;
  final VoidCallback onNone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('selecting'),
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
      child: Row(
        spacing: 4,
        children: [
          AppButton.icon(onPressed: onClose, icon: AppIcons.close, tooltip: 'Stop selecting'),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  count == 0 ? 'Select songs' : '$count selected',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.5),
                ),
                Text(
                  'To find lyrics for all of them at once',
                  style: TextStyle(fontSize: 13, color: context.colors.mutedForeground),
                ),
              ],
            ),
          ),
          AppButton(
            onPressed: allShown ? onNone : onAll,
            label: allShown ? 'None' : 'All',
            variant: ButtonVariant.ghost,
          ),
        ],
      ),
    );
  }
}

class _SearchField extends ConsumerWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SearchField(hint: 'Search songs, artists, albums', onChanged: ref.read(songSearchProvider.notifier).set),
    );
  }
}

/// While picking: quick ways to pick, and the one thing to do with them.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.songs, required this.missing, required this.onSelect, required this.onFindLyrics});

  final List<Song> songs;

  /// Shown songs that have no lyrics yet.
  final List<Song> missing;
  final ValueChanged<Iterable<Song>> onSelect;
  final ValueChanged<List<Song>> onFindLyrics;

  @override
  Widget build(BuildContext context) {
    final count = songs.length;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.page,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Row(
            spacing: 10,
            children: [
              AppButton(
                onPressed: missing.isEmpty ? null : () => onSelect(missing),
                label: 'No lyrics (${missing.length})',
                variant: ButtonVariant.secondary,
                height: 48,
              ),
              Expanded(
                child: AppButton(
                  onPressed: count == 0 ? null : () => onFindLyrics(songs),
                  icon: AppIcons.download,
                  label: count == 0 ? 'Find lyrics' : 'Find lyrics for $count',
                  height: 48,
                ),
              ),
            ],
          ),
        ),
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
      padding: const EdgeInsets.all(40),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.colors.mutedForeground),
      ),
    );
  }
}
