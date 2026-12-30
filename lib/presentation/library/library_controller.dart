import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../../domain/library/library_index.dart';
import '../../domain/library/song_view.dart';
import '../providers.dart';

sealed class LibraryState {
  const LibraryState();
}

class NeedsAccess extends LibraryState {
  const NeedsAccess({this.denied = false});

  final bool denied;
}

class Songs extends LibraryState {
  const Songs(this.all, {this.statuses = const {}, this.checking});

  final List<Song> all;

  /// Lyrics status by song path. Missing while a song is still being checked.
  final Map<String, LyricsStatus> statuses;

  /// Progress while new or changed songs are being checked; null when the index is up to date.
  final ({int done, int total})? checking;

  LyricsStatus? statusOf(Song song) => statuses[song.path];
}

final libraryProvider = AsyncNotifierProvider<LibraryController, LibraryState>(LibraryController.new);

/// The song list and every song's lyrics status, from an index kept between launches.
/// The cached index shows at once; a background refresh then re-checks only what changed.
class LibraryController extends AsyncNotifier<LibraryState> {
  static const _batchSize = 40;
  static const _saveEvery = 5;

  var _index = <String, IndexedSong>{};
  var _run = 0;

  @override
  Future<LibraryState> build() async {
    if (!await ref.watch(storagePermissionProvider).isGranted()) return const NeedsAccess();

    final cached = await ref.watch(libraryCacheProvider).load();
    _index = {for (final entry in cached) entry.song.path: entry};
    if (cached.isNotEmpty) {
      Future.microtask(_refresh);
      return _songs([for (final entry in cached) entry.song]);
    }

    final songs = await ref.watch(songLibraryProvider).songs();
    Future.microtask(() => _refresh(songs));
    return Songs(songs, checking: (done: 0, total: songs.length));
  }

  Future<void> requestAccess() async {
    final granted = await ref.read(storagePermissionProvider).request();
    if (granted) {
      ref.invalidateSelf();
    } else {
      state = const AsyncData(NeedsAccess(denied: true));
    }
  }

  /// Called when the app comes back from system settings, where access can be granted or revoked.
  Future<void> recheckAccess() async {
    final granted = await ref.read(storagePermissionProvider).isGranted();
    final showingSongs = state.value is Songs;
    if (granted != showingSongs) ref.invalidateSelf();
  }

  /// Pull to refresh: picks up new, removed and changed songs.
  Future<void> rescan() async {
    ref.invalidate(storedLyricsProvider);
    await _refresh();
  }

  /// After lyrics are saved for [song], so its badge and the filters update straight away.
  Future<void> refreshSong(Song song) async {
    final known = _index[song.path];
    if (known == null) return;
    final scanner = ref.read(lyricsStatusScannerProvider);
    final stamps = await scanner.lyricsFileStamps([song.path]);
    final status = (await scanner.statuses([known.song])).single;
    if (!ref.mounted) return;
    _index[song.path] = IndexedSong(song: known.song, lyricsFileStamp: stamps[song.path] ?? 0, status: status);
    final current = state.value;
    if (current is! Songs) return;
    state = AsyncData(_songs(current.all, checking: current.checking));
    await _save(current.all);
  }

  Future<void> _refresh([List<Song>? fresh]) async {
    final run = ++_run;
    bool stale() => !ref.mounted || run != _run;

    final songs = fresh ?? await ref.read(songLibraryProvider).songs();
    if (stale()) return;
    final scanner = ref.read(lyricsStatusScannerProvider);
    final stamps = await scanner.lyricsFileStamps([for (final song in songs) song.path]);
    if (stale()) return;

    final plan = planRefresh(current: songs, cached: _index.values.toList(), lyricsFileStamps: stamps);
    _index = {for (final entry in plan.unchanged) entry.song.path: entry};
    final total = plan.toCheck.length;
    state = AsyncData(_songs(songs, checking: total == 0 ? null : (done: 0, total: total)));

    for (var start = 0, batch = 1; start < total; start += _batchSize, batch++) {
      final chunk = plan.toCheck.sublist(start, (start + _batchSize).clamp(0, total));
      final statuses = await scanner.statuses(chunk);
      if (stale()) return;
      for (var i = 0; i < chunk.length; i++) {
        final song = chunk[i];
        _index[song.path] = IndexedSong(song: song, lyricsFileStamp: stamps[song.path] ?? 0, status: statuses[i]);
      }
      final done = start + chunk.length;
      state = AsyncData(_songs(songs, checking: done < total ? (done: done, total: total) : null));
      if (batch % _saveEvery == 0) await _save(songs);
    }
    if (!stale()) await _save(songs);
  }

  Songs _songs(List<Song> all, {({int done, int total})? checking}) =>
      Songs(all, statuses: {for (final entry in _index.values) entry.song.path: entry.status}, checking: checking);

  Future<void> _save(List<Song> songs) =>
      ref.read(libraryCacheProvider).save([for (final song in songs) ?_index[song.path]]);
}

final songViewProvider = NotifierProvider<SongViewController, SongView>(SongViewController.new);

class SongViewController extends Notifier<SongView> {
  @override
  SongView build() => const SongView();

  void set(SongView view) => state = view;
}

final songSearchProvider = NotifierProvider<SongSearchController, String>(SongSearchController.new);

class SongSearchController extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

/// The library as the user has sorted, filtered and searched it.
final visibleSongsProvider = Provider<List<Song>>((ref) {
  final library = ref.watch(libraryProvider).value;
  if (library is! Songs) return const [];
  return ref
      .watch(songViewProvider)
      .apply(library.all, library.statusOf, query: ref.watch(songSearchProvider), now: DateTime.now());
});
