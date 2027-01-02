import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/app_settings.dart';
import 'package:lrc_generator/domain/entities/share_card_style.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/image_share.dart';
import 'package:lrc_generator/domain/repositories/settings_store.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/share/share_card_screen.dart';
import 'package:lrc_generator/presentation/sync/sync_controller.dart';

class _Settings implements SettingsStore {
  AppSettings saved = const AppSettings();

  @override
  Future<AppSettings> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async => saved = settings;
}

class _Shared implements ImageShare {
  Uint8List? png;

  @override
  Future<void> sharePng(Uint8List png, String name) async => this.png = png;

  @override
  Future<void> shareVideo(String path) async {}
}

class _Lyrics extends SyncController {
  @override
  SyncSession build() => SyncSession.fromText('[00:01.00]First line\n[00:03.00]Second line');
}

const _song = Song(id: 1, title: 'Song', artist: 'Band', album: '', path: '/m/a.mp3', duration: Duration.zero);

void main() {
  testWidgets('the chosen shape is saved and sharing exports a full-size picture', (tester) async {
    final settings = _Settings();
    final shared = _Shared();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(settings),
          imageShareProvider.overrideWithValue(shared),
          cardArtworkProvider.overrideWith((ref, song) async => null),
          syncProvider.overrideWith(_Lyrics.new),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const ShareCardScreen(song: _song, initialLines: [0]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('First line'), findsOneWidget);
    expect(find.text('Second line'), findsNothing);

    await tester.tap(find.text('Story'));
    await tester.pumpAndSettle();
    expect(settings.saved.shareCard.shape, CardShape.story);

    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();

    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(shared.png!);
      return (await codec.getNextFrame()).image;
    });
    expect(image!.width, 1080);
    expect(image.height, 1920);
  });
}
