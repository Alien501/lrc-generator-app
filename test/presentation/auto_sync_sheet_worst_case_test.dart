import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/auto_sync/line_aligner.dart';
import 'package:lrc_generator/domain/speech/speech_catalog.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/presentation/settings/speech_models/speech_models_controller.dart';
import 'package:lrc_generator/presentation/sync/auto_sync/auto_sync_controller.dart';
import 'package:lrc_generator/presentation/sync/auto_sync/auto_sync_sheet.dart';
import 'package:lrc_generator/presentation/sync/auto_sync/language_sheet.dart';
import 'package:lrc_generator/presentation/sync/sync_controller.dart';

/// Worst cases for the auto-sync sheets: a small phone, the largest text size, and the longest values each state shows.

class _Fixed extends AutoSyncController {
  _Fixed(this.fixed);

  final AutoSync fixed;

  @override
  AutoSync build() => fixed;
}

class _Models extends SpeechModelsController {
  _Models(this.fixed);

  final SpeechModelsState fixed;

  @override
  SpeechModelsState build() => fixed;
}

class _Session extends SyncController {
  _Session(this.text);

  final String text;

  @override
  SyncSession build() => SyncSession.fromText(text);
}

final _voiceDetection = speechModels.firstWhere((m) => m.voiceDetection).file;

/// Azerbaijani is the longest name a pack can open the sheet with; voice detection is still missing, so it offers a
/// download.
const _turkicOnly = {'tr-az.tzf.gz': 31313496};

/// 500 sung lines, only one of them heard.
final _heardOne = LineTimes(List.filled(500, 1.0), {0}, List.filled(500, null));

/// Opens a sheet the way the app does, over a screen, with the given state.
Future<void> _show(
  WidgetTester tester,
  Future<void> Function(BuildContext) open, {
  AutoSync state = const AutoSyncReady(),
  Map<String, int> installed = _turkicOnly,
  Map<String, double> downloading = const {},
  Map<String, String> failed = const {},
  String lyrics = 'one line',
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        autoSyncProvider.overrideWith(() => _Fixed(state)),
        speechModelsProvider.overrideWith(
          () => _Models(SpeechModelsState(installed: installed, downloading: downloading, failed: failed)),
        ),
        syncProvider.overrideWith(() => _Session(lyrics)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(onPressed: () => open(context), child: const Text('open')),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  // A fixed wait: the bar of an unknown length never settles.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  final states = <String, (AutoSync, Map<String, int>, Map<String, double>, Map<String, String>)>{
    'a download to offer, with a failed one': (
      const AutoSyncReady(),
      _turkicOnly,
      const {},
      {_voiceDetection: 'The download was damaged. Try again.'},
    ),
    'downloading at 0%': (const AutoSyncReady(), _turkicOnly, {_voiceDetection: 0}, const {}),
    'downloading at 100%': (const AutoSyncReady(), _turkicOnly, {_voiceDetection: 1}, const {}),
    'ready, every language on the phone': (
      const AutoSyncReady(),
      {for (final m in speechModels) m.file: m.size},
      const {},
      const {},
    ),
    'getting the song ready': (const AutoSyncListening(0), _turkicOnly, const {}, const {}),
    'listening at 100%': (const AutoSyncListening(1), _turkicOnly, const {}, const {}),
    '499 of 500 lines timed': (const AutoSyncDone(heard: 499, lines: 500), _turkicOnly, const {}, const {}),
    'heard one line of 500': (AutoSyncHeardTooLittle(_heardOne), _turkicOnly, const {}, const {}),
    'wrote one line': (const AutoSyncWrote(1), _turkicOnly, const {}, const {}),
    'failed': (
      const AutoSyncFailed("Couldn't listen to this song. Sync it by hand instead."),
      _turkicOnly,
      const {},
      const {},
    ),
  };

  for (final MapEntry(key: name, value: (state, installed, downloading, failed)) in states.entries) {
    testWidgets('the sheet fits a small phone at the largest text size: $name', (tester) async {
      await _show(
        tester,
        AutoSyncSheet.show,
        state: state,
        installed: installed,
        downloading: downloading,
        failed: failed,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('counts of one read as one', (tester) async {
    await _show(tester, AutoSyncSheet.show, state: AutoSyncHeardTooLittle(_heardOne));
    expect(find.textContaining('1 lines'), findsNothing);
    await _show(tester, AutoSyncSheet.show, state: const AutoSyncWrote(1));
    expect(find.textContaining('1 lines'), findsNothing);
    await _show(tester, AutoSyncSheet.show, state: const AutoSyncDone(heard: 1, lines: 1));
    expect(find.textContaining('1 lines'), findsNothing);
  });

  testWidgets('the language list fits a small phone at the largest text size, searched to nothing', (tester) async {
    await _show(
      tester,
      (context) => LanguageSheet.show(context, speechLanguages(const {}).first),
      installed: {for (final m in speechModels) m.file: m.size},
    );
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'Klingon');
    await tester.pump();
    expect(find.text('No language matches.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
