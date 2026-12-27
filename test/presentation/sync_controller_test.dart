import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/app_settings.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/audio_player.dart';
import 'package:lrc_generator/domain/repositories/draft_store.dart';
import 'package:lrc_generator/domain/repositories/settings_store.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/settings/settings_controller.dart';
import 'package:lrc_generator/presentation/sync/sync_controller.dart';

class _MemoryDrafts implements DraftStore {
  final drafts = <String, SyncSession>{};

  @override
  Future<SyncSession?> load(Song song) async => drafts[song.identity];

  @override
  Future<void> save(Song song, SyncSession session) async => drafts[song.identity] = session;

  @override
  Future<void> delete(Song song) async => drafts.remove(song.identity);

  @override
  Future<Set<String>> identities() async => drafts.keys.toSet();
}

class _SilentPlayer implements AudioPlayer {
  Duration now = Duration.zero;
  Duration? seekedTo;

  @override
  Future<Duration?> open(String path) async => const Duration(minutes: 3);
  @override
  Future<Duration?> openBytes(Uint8List bytes, {required String contentType}) async => null;
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async => seekedTo = now = position;
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Duration get position => now;
  @override
  Stream<Duration> get positions => const Stream.empty();
  @override
  Stream<bool> get playing => const Stream.empty();
  @override
  Stream<void> get completed => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

class _Settings implements SettingsStore {
  _Settings(this.saved);

  AppSettings saved;

  @override
  Future<AppSettings> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async => saved = settings;
}

const _song = Song(id: 1, title: 'A', artist: '', album: '', path: '/music/a.mp3', duration: Duration.zero);
const _stored = StoredLyrics(text: 'one\ntwo', source: LyricsSource.tags, timing: LyricsTiming.plain);

void main() {
  late _MemoryDrafts drafts;
  late _SilentPlayer player;
  late ProviderContainer container;

  setUp(() {
    drafts = _MemoryDrafts();
    player = _SilentPlayer();
    container = ProviderContainer(
      overrides: [
        draftStoreProvider.overrideWithValue(drafts),
        audioPlayerProvider.overrideWithValue(player),
        settingsStoreProvider.overrideWithValue(_Settings(const AppSettings())),
      ],
    );
  });
  tearDown(() => container.dispose());

  SyncController sync() => container.read(syncProvider.notifier);

  test('without a draft, the stored lyrics are loaded', () async {
    expect(await sync().open(_song, _stored), isFalse);
    expect(container.read(syncProvider).text, 'one\ntwo');
  });

  test('edits are kept as a draft and resumed, with the player back at the active line', () async {
    await sync().open(_song, _stored);
    player.now = const Duration(seconds: 4);
    sync().next();
    await sync().flush();

    expect(drafts.drafts.keys, [_song.identity]);

    await sync().open(_song, _stored);
    expect(container.read(syncProvider).activeLine, 0);
    expect(container.read(syncProvider).lines.first.time, 4);
    expect(player.seekedTo, const Duration(seconds: 4));
  });

  test('a draft is written by itself shortly after the last edit', () async {
    await sync().open(_song, _stored);
    sync().next();
    expect(drafts.drafts, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(drafts.drafts, isNotEmpty);
  });

  test('starting over drops the draft and reloads the stored lyrics', () async {
    await sync().open(_song, _stored);
    sync().next();
    await sync().flush();

    await sync().startOver(_stored);

    expect(drafts.drafts, isEmpty);
    expect(container.read(syncProvider).activeLine, -1);
  });

  group('undo and redo', () {
    ({bool canUndo, bool canRedo}) history() => container.read(syncHistoryProvider);
    SyncSession session() => container.read(syncProvider);

    test('one slide is one step, and redo brings it back', () async {
      await sync().open(_song, _stored);
      sync().setMode(SyncMode.word);
      sync()
        ..track(1)
        ..track(2)
        ..track(3)
        ..finishTrack();
      expect(session().activeLine, 1);

      sync().undo();
      expect((session().activeLine, session().lines.first.words.single.time), (0, null));
      expect(history(), (canUndo: false, canRedo: true));

      sync().redo();
      expect(session().lines.first.words.single.time, 0);
    });

    test('a held word is one step', () async {
      await sync().open(_song, _stored);
      sync()
        ..setMode(SyncMode.word)
        ..holdStart()
        ..holdEnd()
        ..undo();

      expect((session().activeLine, session().lines.first.words.single.time), (0, null));
      expect(history().canUndo, isFalse);
    });

    test('a removed line comes back with its timing', () async {
      await sync().open(_song, _stored);
      player.now = const Duration(seconds: 3);
      sync()
        ..next()
        ..editLine(LineEdit.remove);
      expect(session().text, 'two');

      sync().undo();
      expect((session().text, session().lines.first.time), ('one\ntwo', 3));
    });

    test('typing is one step, and new lyrics start afresh', () async {
      await sync().open(_song, _stored);
      sync()
        ..rename(0, 'on')
        ..rename(0, 'only')
        ..undo();
      expect(session().lines.first.text, 'one');

      sync().input('other');
      expect(history(), (canUndo: false, canRedo: false));
    });
  });

  test('stamps are moved earlier by the calibrated reaction time', () async {
    await container.read(settingsProvider.notifier).change((s) => s.copyWith(reactionOffsetMs: 200));
    await sync().open(_song, _stored);
    player.now = const Duration(seconds: 5);

    sync().next();

    expect(container.read(syncProvider).lines.first.time, closeTo(4.8, 1e-9));
  });
}
