import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/core/ui/app_icon.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/repositories/audio_player.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/presentation/player/player_controller.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/sync/sync_controller.dart';
import 'package:lrc_generator/presentation/sync/widgets/lyric_card.dart';

class _Silent implements AudioPlayer {
  @override
  Future<Duration?> open(String path) async => null;
  @override
  Future<Duration?> openBytes(Uint8List bytes, {required String contentType}) async => null;
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Stream<Duration> get positions => const Stream.empty();
  @override
  Stream<bool> get playing => const Stream.empty();
  @override
  Stream<void> get completed => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

class _Song extends PlayerController {
  @override
  PlayerState build() {
    super.build();
    return const PlayerState(duration: 200);
  }
}

class _Lyrics extends SyncController {
  @override
  SyncSession build() => SyncSession.fromText('[00:10.00]Hello there');
}

class _HalfSynced extends SyncController {
  @override
  SyncSession build() =>
      SyncSession(lines: [LyricLine.untimed('Synced line').withTime(10), LyricLine.untimed('Not yet')]);
}

void main() {
  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioPlayerProvider.overrideWithValue(_Silent()),
          playerProvider.overrideWith(_Song.new),
          syncProvider.overrideWith(_Lyrics.new),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                final session = ref.watch(syncProvider);
                return LyricCard(index: 0, line: session.lines[0], isActive: true, isEditing: session.editingLine == 0);
              },
            ),
          ),
        ),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(LyricCard)));
  }

  Future<void> doubleTap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('double-tapping a nudge button nudges twice and does not start editing', (tester) async {
    final container = await pump(tester);

    await doubleTap(tester, find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.chevronRight));

    expect(container.read(syncProvider).editingLine, isNull);
    expect(container.read(syncProvider).lines[0].time, closeTo(10.1, 1e-9));
    expect(find.byType(TextFormField), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('double-tapping the lyric still starts editing it', (tester) async {
    final container = await pump(tester);

    await doubleTap(tester, find.text('Hello there'));

    expect(container.read(syncProvider).editingLine, 0);
    expect(find.byType(TextFormField), findsOneWidget);
  });

  testWidgets('an unsynced line keeps room for the timing buttons, so it does not reflow once synced', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioPlayerProvider.overrideWithValue(_Silent()),
          playerProvider.overrideWith(_Song.new),
          syncProvider.overrideWith(_HalfSynced.new),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                final lines = ref.watch(syncProvider).lines;
                return Column(
                  children: [
                    for (var i = 0; i < 2; i++) LyricCard(index: i, line: lines[i], isActive: false, isEditing: false),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    final lyricAreas = find.byWidgetPredicate((w) => w is GestureDetector && w.onDoubleTap != null);
    final synced = tester.getSize(lyricAreas.at(0));
    final unsynced = tester.getSize(lyricAreas.at(1));
    final container = ProviderScope.containerOf(tester.element(find.byType(LyricCard).first));

    expect(unsynced.width, synced.width);
    expect(find.text('00:00.000'), findsOneWidget);

    await tester.tap(find.text('00:00.000'), warnIfMissed: false);
    await tester.pump();
    expect(container.read(syncProvider).lines[1].time, isNull);
  });
}
