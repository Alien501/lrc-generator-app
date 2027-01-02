import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/app_settings.dart';
import 'package:lrc_generator/domain/entities/lyrics_credit.dart';
import 'package:lrc_generator/domain/entities/lyrics_result.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/now_playing.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/now_playing/lyric_glance.dart';
import 'package:lrc_generator/domain/repositories/lyrics_search.dart';
import 'package:lrc_generator/domain/repositories/now_playing_source.dart';
import 'package:lrc_generator/domain/repositories/settings_store.dart';
import 'package:lrc_generator/presentation/library/library_controller.dart';
import 'package:lrc_generator/presentation/now_playing/now_playing_controller.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/settings/settings_controller.dart';

const _credit = LyricsCredit(source: 'Lyrics from LRCLIB', url: '');

final _librarySong = Song(
  id: 1,
  title: 'Evening Bells',
  artist: 'The Harbour',
  album: '',
  path: '/m/evening.mp3',
  duration: const Duration(seconds: 200),
);

class _Player implements NowPlayingSource, LyricGlances {
  final changesController = StreamController<NowPlaying?>.broadcast();
  final shown = <LyricGlance>[];
  var hidden = 0;

  @override
  Stream<NowPlaying?> get changes => changesController.stream;
  @override
  Stream<void> get openRequests => const Stream.empty();
  @override
  Future<bool> isAllowed() async => true;
  @override
  Future<void> openAccessSettings() async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> show(LyricGlance glance) async => shown.add(glance);
  @override
  Future<void> hide() async => hidden++;
}

class _Library extends LibraryController {
  @override
  Future<LibraryState> build() async => Songs([_librarySong]);
}

class _Search implements LyricsSearch {
  @override
  LyricsProvider get provider => LyricsProvider.lrclib;

  @override
  Future<List<LyricsResult>> search(String query) async => [
    LyricsResult(
      provider: provider,
      id: '1',
      title: 'Half a Moon',
      artist: 'Oriel',
      album: '',
      timing: ResultTiming.line,
      duration: 176,
      credit: _credit,
    ),
  ];

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) async =>
      const FetchedLyrics(content: '[00:01.00]Half a moon\n[00:03.00]Over the bay', extension: 'lrc', credit: _credit);
}

class _Settings implements SettingsStore {
  _Settings(this.settings);

  AppSettings settings;

  @override
  Future<AppSettings> load() async => settings;
  @override
  Future<void> save(AppSettings settings) async => this.settings = settings;
}

NowPlaying _playing(String title, String artist, {int seconds = 0, int duration = 200}) => NowPlaying(
  track: PlayingTrack(
    app: 'Spotify',
    title: title,
    artist: artist,
    duration: Duration(seconds: duration),
  ),
  clock: PlaybackClock(
    position: Duration(seconds: seconds),
    sampledAt: DateTime.now(),
    playing: true,
  ),
);

void main() {
  late _Player player;
  late ProviderContainer container;

  ProviderContainer start({bool lockScreen = false}) {
    final c = ProviderContainer(
      overrides: [
        nowPlayingSourceProvider.overrideWithValue(player),
        lyricGlancesProvider.overrideWithValue(player),
        libraryProvider.overrideWith(_Library.new),
        storedLyricsProvider.overrideWith(
          (ref, song) async => const StoredLyrics(
            text: '[00:02.00]Evening bells',
            source: LyricsSource.lrcFile,
            timing: LyricsTiming.synced,
          ),
        ),
        lyricsSearchesProvider.overrideWithValue([_Search()]),
        settingsStoreProvider.overrideWithValue(_Settings(AppSettings(lockScreenLyrics: lockScreen))),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<NowLyrics?> lyricsOnceSettled() async {
    for (var i = 0; i < 50 && container.read(nowPlayingProvider).lyrics is LyricsSearching?; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return container.read(nowPlayingProvider).lyrics;
  }

  setUp(() => player = _Player());

  test('a song in the library uses its own synced lyrics', () async {
    container = start();
    await container.read(libraryProvider.future);
    container.read(nowPlayingProvider);
    player.changesController.add(_playing('Evening Bells (Remastered)', 'The Harbour'));

    final lyrics = await lyricsOnceSettled() as LyricsFound;
    expect(lyrics.librarySong, _librarySong);
    expect(lyrics.lines.first.text, 'Evening bells');
  });

  test('other songs get sure matches from the lyrics sources, with their credit', () async {
    container = start();
    container.read(nowPlayingProvider);
    player.changesController.add(_playing('Half a Moon', 'Oriel', duration: 176));

    final lyrics = await lyricsOnceSettled() as LyricsFound;
    expect(lyrics.credit, _credit);
    expect(lyrics.librarySong, isNull);
  });

  test('the lock screen gets the line being sung, and nothing when switched off', () async {
    container = start(lockScreen: true);
    await container.read(settingsProvider.future);
    container.read(nowPlayingProvider);
    await Future<void>.delayed(Duration.zero);
    player.changesController.add(_playing('Half a Moon', 'Oriel', seconds: 2, duration: 176));
    await lyricsOnceSettled();
    await Future<void>.delayed(const Duration(milliseconds: 300));

    expect(
      player.shown.last,
      const LyricGlance(title: 'Half a Moon', artist: 'Oriel', line: 'Half a moon', next: 'Over the bay'),
    );

    await container.read(nowPlayingProvider.notifier).setLockScreenLyrics(false);
    await Future<void>.delayed(Duration.zero);
    expect(player.hidden, greaterThan(0));
  });
}
