import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/entities/app_settings.dart';
import 'package:lrc_generator/domain/entities/app_update.dart';
import 'package:lrc_generator/domain/entities/appearance.dart';
import 'package:lrc_generator/domain/repositories/settings_store.dart';
import 'package:lrc_generator/domain/repositories/song_library.dart';
import 'package:lrc_generator/domain/repositories/storage_permission.dart';
import 'package:lrc_generator/domain/repositories/update_feed.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/settings/settings_screen.dart';
import 'package:lrc_generator/presentation/settings/update_controller.dart';

class _FakePermission implements StoragePermission {
  _FakePermission({required this.granted});

  bool granted;
  int settingsOpened = 0;

  @override
  Future<bool> isGranted() async => granted;

  @override
  Future<bool> request() async => granted = true;

  @override
  Future<void> openSystemSettings() async => settingsOpened++;
}

class _MemorySettings implements SettingsStore {
  AppSettings saved = const AppSettings();

  @override
  Future<AppSettings> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async => saved = settings;
}

class _NoSongs implements SongLibrary {
  @override
  Future<List<Song>> songs() async => const [];
}

class _Feed implements UpdateFeed {
  _Feed(this.version);

  /// Null stands for no connection.
  final String? version;

  @override
  Future<AppUpdate> latest() async => version == null
      ? throw Exception('offline')
      : AppUpdate(version: AppVersion.parse(version!), download: Uri.https('example.com'));
}

Future<void> _pump(
  WidgetTester tester,
  _FakePermission permission, [
  _MemorySettings? settings,
  String? latestVersion,
]) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storagePermissionProvider.overrideWithValue(permission),
        songLibraryProvider.overrideWithValue(_NoSongs()),
        settingsStoreProvider.overrideWithValue(settings ?? _MemorySettings()),
        installedVersionProvider.overrideWith((ref) async => AppVersion.parse('1.1.0+1')),
        updateFeedProvider.overrideWithValue(_Feed(latestVersion)),
      ],
      child: MaterialApp(theme: buildAppTheme(Brightness.light), home: const SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('asks for access when it is missing, then shows it as allowed', (tester) async {
    final permission = _FakePermission(granted: false);
    await _pump(tester, permission);

    expect(find.text('Not allowed'), findsOneWidget);
    await tester.tap(find.text('Allow access'));
    await tester.pumpAndSettle();

    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Manage in system settings'), findsOneWidget);
  });

  testWidgets('granted access can be managed in system settings', (tester) async {
    final permission = _FakePermission(granted: true);
    await _pump(tester, permission);

    await tester.tap(find.text('Manage in system settings'));
    expect(permission.settingsOpened, 1);
  });

  testWidgets('shows the developer section', (tester) async {
    await _pump(tester, _FakePermission(granted: true));
    await tester.scrollUntilVisible(find.text('Buy me a coffee'), 300);

    expect(find.text('Alien501 👽'), findsOneWidget);
    expect(find.text('Source code'), findsOneWidget);
    expect(find.text('Buy me a coffee'), findsOneWidget);
  });

  for (final (latest, message, button) in [
    ('1.2.0', 'Version 1.2.0 is available.', 'Download'),
    ('1.1.0', 'You have the latest version.', 'Check for updates'),
    (null, 'Could not check. Try again later.', 'Check for updates'),
  ]) {
    testWidgets('checking for updates, latest is ${latest ?? 'unknown'}', (tester) async {
      await _pump(tester, _FakePermission(granted: true), null, latest);
      await tester.scrollUntilVisible(find.text('Check for updates'), 200);
      await tester.ensureVisible(find.text('Check for updates'));
      await tester.pumpAndSettle();
      expect(find.text('Version 1.1.0'), findsOneWidget);

      await tester.tap(find.text('Check for updates'));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.text(button), findsOneWidget);
    });
  }

  testWidgets('the theme choice is saved', (tester) async {
    final settings = _MemorySettings();
    await _pump(tester, _FakePermission(granted: true), settings);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(settings.saved.appearance, Appearance.dark);
  });

  testWidgets('word sync method can be switched to hold', (tester) async {
    final settings = _MemorySettings();
    await _pump(tester, _FakePermission(granted: true), settings);

    await tester.tap(find.text('Hold'));
    await tester.pumpAndSettle();

    expect(settings.saved.wordSyncMethod, WordSyncMethod.hold);
  });
}
