import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/app_settings.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/audio_player.dart';
import 'package:lrc_generator/domain/repositories/settings_store.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/presentation/player/player_controller.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/sync/line_sync_screen.dart';
import 'package:lrc_generator/presentation/sync/sync_controller.dart';
import 'package:lrc_generator/presentation/sync/word_sync_screen.dart';

class _Player implements AudioPlayer {
  Duration now = Duration.zero;
  bool isPlaying = false;

  @override
  Duration get position => now;
  @override
  Future<void> play() async => isPlaying = true;
  @override
  Future<void> pause() async => isPlaying = false;
  @override
  Future<void> seek(Duration position) async => now = position;
  @override
  Future<Duration?> open(String path) async => null;
  @override
  Future<Duration?> openBytes(Uint8List bytes, {required String contentType}) async => null;
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Stream<Duration> get positions => const Stream.empty();
  @override
  Stream<bool> get playing => const Stream.empty();
  @override
  Stream<void> get completed => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

class _Loaded extends PlayerController {
  @override
  PlayerState build() {
    super.build();
    return const PlayerState(duration: 200);
  }
}

class _Settings implements SettingsStore {
  _Settings(this.saved);

  AppSettings saved;

  @override
  Future<AppSettings> load() async => saved;
  @override
  Future<void> save(AppSettings settings) async => saved = settings;
}

class _Lyrics extends SyncController {
  _Lyrics(this.lyrics);

  final String lyrics;

  @override
  SyncSession build() {
    super.build();
    return SyncSession.fromText(lyrics);
  }
}

const _song = Song(
  id: 1,
  title: 'A Very Long Song Name That Goes On And On (Official Video) [feat. Somebody Else]',
  artist: 'Artist',
  album: '',
  path: '/m/a.mp3',
  duration: Duration(seconds: 200),
);

void main() {
  late _Player player;
  late _Settings settings;

  /// A small phone: anything too wide or too tall fails the test by itself.
  Future<ProviderContainer> show(WidgetTester tester, Widget screen, String lyrics, {bool guideSeen = true}) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    player = _Player();
    settings = _Settings(AppSettings(wordGuideSeen: guideSeen));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioPlayerProvider.overrideWithValue(player),
          playerProvider.overrideWith(_Loaded.new),
          settingsStoreProvider.overrideWithValue(settings),
          syncProvider.overrideWith(() => _Lyrics(lyrics)),
        ],
        child: MaterialApp(theme: buildAppTheme(Brightness.light), home: screen),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byWidget(screen)));
  }

  testWidgets('a word is tapped, heard, split, moved, and all of it undone', (tester) async {
    final container = await show(
      tester,
      const WordSyncScreen(song: _song),
      '[00:01.00]<00:01.00>beautiful <00:01.90>day<00:02.50>',
    );
    List<Word> words() => container.read(syncProvider).current!.words;

    await tester.tap(find.bySemanticsLabel('beautiful'));
    await tester.pumpAndSettle();
    expect(player.now, const Duration(seconds: 1));

    await tester.ensureVisible(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    expect(player.isPlaying, isTrue);
    player.now = const Duration(milliseconds: 1950);
    await tester.pump(const Duration(milliseconds: 20));
    expect(player.isPlaying, isFalse, reason: 'it stops when the word ends');

    await tester.ensureVisible(find.bySemanticsLabel('Split after "beau"'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Split after "beau"'));
    await tester.pumpAndSettle();
    expect(words().map((w) => w.text), ['beau', 'tiful', 'day']);

    await tester.ensureVisible(find.byTooltip('Ends 50 ms later'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ends 50 ms later'));
    await tester.pumpAndSettle();
    expect(words().first.end, 1.45);
    expect(words()[1].time, 1.45);

    await tester.tap(find.byTooltip('Undo'));
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(words().map((w) => w.text), ['beautiful', 'day']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('holding stamps a word, and a finished line offers the next', (tester) async {
    final container = await show(tester, const WordSyncScreen(song: _song), 'hi\nyou');
    container.read(syncProvider.notifier).setMode(SyncMode.word);
    await tester.pumpAndSettle();

    player.now = const Duration(seconds: 2);
    final finger = await tester.startGesture(tester.getCenter(find.text('Hold while you hear')));
    await tester.pumpAndSettle();
    expect(find.text('Let go when it ends'), findsOneWidget);
    player.now = const Duration(seconds: 3);
    await finger.up();
    await tester.pumpAndSettle();

    final session = container.read(syncProvider);
    expect((session.lines.first.words.single.time, session.lines.first.words.single.end), (2, 3));
    expect(session.activeLine, 1);

    await tester.tap(find.byTooltip('Previous line'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This line is done. Next:'));
    await tester.pumpAndSettle();
    expect(container.read(syncProvider).activeLine, 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a line is deleted from the menu by name', (tester) async {
    final container = await show(
      tester,
      const WordSyncScreen(song: _song),
      '[00:01.00]<00:01.00>one<00:02.00>\n[00:02.00]<00:02.00>two<00:03.00>',
    );

    // The tools share one row where there is room (test letters are extra wide), and wrap where there is not.
    double heightOf(String tool) => tester.getCenter(find.text(tool)).dy;
    tester.view.physicalSize = const Size(600, 640);
    await tester.pumpAndSettle();
    expect({heightOf('Singer'), heightOf('Auto-sync'), heightOf('Edit'), heightOf('Preview')}, hasLength(1));
    tester.view.physicalSize = const Size(320, 640);
    container.read(syncProvider.notifier)
      ..tagSinger(0, 'v1')
      ..renameSinger('v1', 'A Singer With Quite A Long Name');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete line'));
    await tester.pumpAndSettle();

    expect(container.read(syncProvider).text, 'two');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the guide opens once by itself, and picks hold or slide', (tester) async {
    await show(tester, const WordSyncScreen(song: _song), 'hi', guideSeen: false);
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Slide'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect((settings.saved.wordGuideSeen, settings.saved.wordSyncMethod), (true, WordSyncMethod.slide));
    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('line by line fits a small phone, long title and all', (tester) async {
    await show(
      tester,
      const LineSyncScreen(song: _song),
      '[00:01.00]Everyone is walking home alone but nobody is ever going to say a word\n[00:02.00]two',
    );

    expect(find.text('2 of 2 lines'), findsOneWidget);
    expect(find.byTooltip('Remove this line'), findsOneWidget);
  });
}
