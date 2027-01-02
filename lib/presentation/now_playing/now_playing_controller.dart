import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/batch/song_match.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/now_playing.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/parsed_lyrics.dart';
import '../../domain/now_playing/lyric_glance.dart';
import '../../domain/now_playing/track_match.dart';
import '../library/library_controller.dart';
import '../providers.dart';
import '../settings/settings_controller.dart';

sealed class NowLyrics {
  const NowLyrics();
}

class LyricsSearching extends NowLyrics {
  const LyricsSearching();
}

class LyricsFound extends NowLyrics {
  const LyricsFound({required this.lines, this.credit, this.librarySong, this.options = const []});

  final List<LyricLine> lines;
  final LyricsCredit? credit;

  /// The library's copy of the song, which can be opened to fix its lyrics.
  final Song? librarySong;

  /// Other lyrics that might fit, to switch to when these are wrong.
  final List<LyricsResult> options;
}

class LyricsNotFound extends NowLyrics {
  const LyricsNotFound({this.librarySong, this.options = const []});

  final Song? librarySong;
  final List<LyricsResult> options;
}

class NowPlayingState {
  const NowPlayingState({this.allowed, this.playing, this.lyrics, this.offset = Duration.zero});

  /// Null until checked.
  final bool? allowed;
  final NowPlaying? playing;
  final NowLyrics? lyrics;

  /// Moves the lyrics against the music, for players whose reported position runs early or late.
  final Duration offset;

  NowPlayingState copyWith({
    bool? allowed,
    NowPlaying? Function()? playing,
    NowLyrics? Function()? lyrics,
    Duration? offset,
  }) => NowPlayingState(
    allowed: allowed ?? this.allowed,
    playing: playing == null ? this.playing : playing(),
    lyrics: lyrics == null ? this.lyrics : lyrics(),
    offset: offset ?? this.offset,
  );
}

final nowPlayingProvider = NotifierProvider<NowPlayingController, NowPlayingState>(NowPlayingController.new);

/// Lyrics for whatever another app is playing: found once per song, timed by that player's clock, and passed on to
/// the lock screen and the widget when the user wants them there.
class NowPlayingController extends Notifier<NowPlayingState> {
  static const _tick = Duration(milliseconds: 100);

  /// The lock screen draws a notification a beat after it is posted, so its line changes this much early to be
  /// readable as the singing starts.
  static const _glanceLead = 0.3;

  String? _trackKey;
  Timer? _glanceTimer;
  LyricGlance? _lastGlance;

  @override
  NowPlayingState build() {
    final source = ref.watch(nowPlayingSourceProvider);
    final subscription = source.changes.listen(_onChange);
    ref.onDispose(() {
      subscription.cancel();
      _glanceTimer?.cancel();
    });
    ref.listen(settingsProvider.select((s) => s.value?.lockScreenLyrics ?? false), (_, on) => _updateGlances(on));
    Future.microtask(recheckAccess);
    return const NowPlayingState();
  }

  Future<void> recheckAccess() async {
    final allowed = await ref.read(nowPlayingSourceProvider).isAllowed();
    if (ref.mounted) state = state.copyWith(allowed: allowed);
    _updateGlances(ref.read(settingsProvider).value?.lockScreenLyrics ?? false);
  }

  /// Turns the lock-screen lyrics and widget on or off, asking to post notifications first.
  Future<void> setLockScreenLyrics(bool on) async {
    if (on && !await ref.read(lyricGlancesProvider).requestPermission()) return;
    await ref.read(settingsProvider.notifier).change((s) => s.copyWith(lockScreenLyrics: on));
  }

  Future<void> openAccessSettings() => ref.read(nowPlayingSourceProvider).openAccessSettings();

  Future<void> togglePlay() {
    final source = ref.read(nowPlayingSourceProvider);
    return state.playing?.clock.playing ?? false ? source.pause() : source.play();
  }

  void nudge(Duration delta) => state = state.copyWith(offset: state.offset + delta);

  /// Where the song is now, in seconds, with the user's nudge applied.
  double seconds() {
    final playing = state.playing;
    if (playing == null) return 0;
    return (playing.clock.at(DateTime.now()) + state.offset).inMicroseconds / Duration.microsecondsPerSecond;
  }

  Future<void> seekToLine(LyricLine line) async {
    final start = line.time ?? line.firstWordTime;
    if (start == null) return;
    final target = Duration(milliseconds: (start * 1000).round()) - state.offset;
    await ref.read(nowPlayingSourceProvider).seek(target < Duration.zero ? Duration.zero : target);
  }

  /// Uses other lyrics for this song, when the ones found are wrong.
  Future<void> choose(LyricsResult option) async {
    final key = _trackKey;
    final current = state.lyrics;
    final options = switch (current) {
      LyricsFound(:final options) || LyricsNotFound(:final options) => options,
      _ => const <LyricsResult>[],
    };
    final librarySong = switch (current) {
      LyricsFound(:final librarySong) || LyricsNotFound(:final librarySong) => librarySong,
      _ => null,
    };
    state = state.copyWith(lyrics: () => const LyricsSearching());
    final found = await _download(option);
    if (!ref.mounted || key != _trackKey) return;
    state = state.copyWith(
      lyrics: () => found == null
          ? LyricsNotFound(librarySong: librarySong, options: options)
          : LyricsFound(lines: found.lines, credit: found.credit, librarySong: librarySong, options: options),
    );
  }

  void _onChange(NowPlaying? playing) {
    state = state.copyWith(playing: () => playing);
    final key = playing?.track.key;
    if (key == _trackKey) return;
    _trackKey = key;
    state = state.copyWith(offset: Duration.zero, lyrics: () => playing == null ? null : const LyricsSearching());
    if (playing != null) _find(playing.track);
  }

  Future<void> _find(PlayingTrack track) async {
    final key = track.key;
    final lyrics = await _lookUp(track);
    if (ref.mounted && key == _trackKey) state = state.copyWith(lyrics: () => lyrics);
  }

  Future<NowLyrics> _lookUp(PlayingTrack track) async {
    final library = ref.read(libraryProvider).value;
    final song = library is Songs ? librarySongFor(track, library.all) : null;
    if (song != null) {
      final stored = await ref.read(storedLyricsProvider(song).future);
      if (stored.timing == LyricsTiming.synced) {
        return LyricsFound(lines: parseLyrics(stored.text).lines, librarySong: song);
      }
    }

    final facts = SongFacts(title: track.title, artist: track.artist, duration: track.duration.inMilliseconds / 1000);
    final results = <LyricsResult>[];
    await Future.wait([
      for (final search in ref.read(lyricsSearchesProvider))
        search.search(facts.query).then(results.addAll).catchError((Object _) {}),
    ]);
    final (:sure, :possible) = matchesFor(facts, results);
    for (final result in sure) {
      final found = await _download(result);
      if (found != null) {
        return LyricsFound(lines: found.lines, credit: found.credit, librarySong: song, options: possible);
      }
    }
    return LyricsNotFound(librarySong: song, options: possible);
  }

  /// Only timed lyrics are of use here.
  Future<({List<LyricLine> lines, LyricsCredit credit})?> _download(LyricsResult result) async {
    try {
      final search = ref.read(lyricsSearchesProvider).firstWhere((s) => s.provider == result.provider);
      final fetched = await search.fetch(result);
      final parsed = parseLyrics(fetched.content);
      return parsed.isSynced ? (lines: parsed.lines, credit: fetched.credit) : null;
    } on Exception {
      return null;
    }
  }

  // Lock screen and widget

  void _updateGlances(bool on) {
    final glances = ref.read(lyricGlancesProvider);
    if (on && (state.allowed ?? false)) {
      _glanceTimer ??= Timer.periodic(_tick, (_) => _pushGlance());
      _pushGlance();
    } else {
      _glanceTimer?.cancel();
      _glanceTimer = null;
      _lastGlance = null;
      glances.hide();
    }
  }

  void _pushGlance() {
    final playing = state.playing;
    final lyrics = state.lyrics;
    final glance = switch ((playing, lyrics)) {
      (final playing?, LyricsFound(:final lines)) => LyricGlance.at(
        lines,
        playingLine(lines, seconds() + _glanceLead),
        title: playing.track.title,
        artist: playing.track.artist,
      ),
      (final playing?, _) => LyricGlance(title: playing.track.title, artist: playing.track.artist, line: '', next: ''),
      _ => const LyricGlance(title: '', artist: '', line: '', next: ''),
    };
    if (glance == _lastGlance) return;
    _lastGlance = glance;
    ref.read(lyricGlancesProvider).show(glance);
  }
}

/// The song's position, updated often enough for words to fill smoothly. Only runs while something watches it.
final nowPlayingSecondsProvider = StreamProvider.autoDispose<double>((ref) {
  final controller = ref.watch(nowPlayingProvider.notifier);
  return Stream.periodic(const Duration(milliseconds: 50), (_) => controller.seconds());
});
