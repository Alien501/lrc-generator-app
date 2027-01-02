import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/bytes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/list_row.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/speech/speech_catalog.dart';
import '../../settings/speech_models/speech_models_controller.dart';
import '../sync_controller.dart';
import 'auto_sync_controller.dart';
import 'language_sheet.dart';

/// Listens to the song and times every line, or with no lyrics yet writes them, as a first draft to check and fix.
class AutoSyncSheet extends ConsumerStatefulWidget {
  const AutoSyncSheet._(this.onWrote);

  /// Where to fix lyrics it wrote; only the song screen, which has no lines to fix on, passes it.
  final VoidCallback? onWrote;

  static Future<void> show(BuildContext context, {VoidCallback? onWrote}) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AutoSyncSheet._(onWrote),
  );

  @override
  ConsumerState<AutoSyncSheet> createState() => _AutoSyncSheetState();
}

class _AutoSyncSheetState extends ConsumerState<AutoSyncSheet> {
  String? _chosenName;

  /// Decided when it opens: once lyrics are written the song has text, but this is still the sheet that wrote them.
  late final bool _writing = !ref.read(syncProvider).hasText;
  late final bool _byWord = ref.read(syncProvider).mode == SyncMode.word;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(autoSyncProvider);
    final models = ref.watch(speechModelsProvider);
    final installed = models.installed.keys;
    // What was picked, else the first downloaded language, else English to download.
    final language =
        speechLanguages(installed).where((l) => l.name == _chosenName).firstOrNull ??
        installedLanguages(installed).firstOrNull ??
        speechLanguages(installed).first;

    final reduced = AppMotion.reduced(context);

    return SafeArea(
      // Scrolls when the largest text sizes make it taller than the screen.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: AnimatedSize(
          duration: reduced ? Duration.zero : AppMotion.standard,
          curve: AppMotion.easeInOut,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                _writing ? 'Write lyrics' : 'Auto-sync',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              // A new step fades in while the sheet resizes to it, instead of appearing at full strength mid-resize.
              AnimatedSwitcher(
                duration: AppMotion.quick,
                switchInCurve: AppMotion.easeOut,
                switchOutCurve: AppMotion.easeOut,
                layoutBuilder: (current, previous) =>
                    Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                child: Column(
                  key: ValueKey(state.runtimeType),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: switch (state) {
                    AutoSyncReady() => _ready(models, language),
                    AutoSyncListening(:final progress) => _listening(progress),
                    AutoSyncDone(:final heard, :final lines) => _result(
                      switch ((heard, lines)) {
                        (1, 1) => 'It timed the line from what it heard.',
                        _ when heard == lines => 'It timed all $lines lines from what it heard.',
                        _ => 'It timed $heard of $lines lines from what it heard, and placed the rest between them.',
                      },
                      _byWord
                          ? 'Play it back and fix any word that is off: tap it to change its time.'
                          : 'Play it back and fix any line that is off: tap Next line as it starts, or nudge its time.',
                      'Check the times',
                    ),
                    AutoSyncWrote(:final lines) => _result(
                      'It wrote ${_count(lines, 'line')} from what it heard, already timed.',
                      'On the sync screen, double-tap a line to fix its words; its time stays. Then play it back to '
                          'check the times.',
                      'Fix the lines',
                      then: widget.onWrote,
                    ),
                    AutoSyncHeardTooLittle(:final result) => [
                      ..._result(
                        'It made out the words of only ${_percent(result.confidence)} of the lines.',
                        'So nothing was changed: most times would be guesses. Busy mixes and quiet vocals are the usual '
                            'reason.${result.heard.isEmpty ? '' : ' You can still keep the ${_count(result.heard.length, 'line')} it heard and fix the rest.'}',
                        'Sync by hand',
                      ),
                      if (result.heard.isNotEmpty)
                        AppButton(
                          onPressed: ref.read(autoSyncProvider.notifier).useAnyway,
                          label: 'Keep its times anyway',
                          variant: ButtonVariant.ghost,
                          height: 44,
                        ),
                    ],
                    AutoSyncFailed(:final message) => _result(message, null, 'Close'),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _ready(SpeechModelsState models, SpeechLanguage language) {
    final voiceDetection = speechModels.firstWhere((m) => m.voiceDetection);
    final needed = [
      if (!models.installed.containsKey(language.model.file)) language.model,
      if (!models.installed.containsKey(voiceDetection.file)) voiceDetection,
    ];
    final downloading = [for (final m in needed) models.downloading[m.file]].nonNulls;
    final progress = downloading.isEmpty ? null : downloading.reduce((a, b) => a + b) / downloading.length;
    final failed = [for (final m in needed) models.failed[m.file]].nonNulls.firstOrNull;

    return [
      _Text(
        needed.isEmpty
            ? _writing
                  ? 'Listens to the song and writes down what it hears, already timed, as a first draft. You fix '
                        'the words.'
                  : 'Listens to the song and times every ${_byWord ? 'word' : 'line'}, as a first draft. You check it and '
                        'fix what is off.'
            : 'Auto-sync listens with a speech model that runs on your phone. Each language downloads once, and '
                  'you can delete it in Settings.',
      ),
      AppCard(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ListRow(
            title: 'Language',
            value: language.name,
            onTap: () async {
              final chosen = await LanguageSheet.show(context, language);
              if (chosen != null) setState(() => _chosenName = chosen.name);
            },
          ),
        ),
      ),
      _Warning(switch ((_writing, language.code == 'en')) {
        (false, true) => 'Works best on clear vocals. Busy mixes need more fixing.',
        (false, false) => 'Works best on English songs. In ${language.name}, expect to fix more of the lines.',
        // Measured: about half the words of English songs, about one in six of Tamil ones.
        (true, true) => 'Gets about half the words right, so expect to fix most lines. Still quicker than typing.',
        (true, false) =>
          'Works best on English songs. In ${language.name} it may get only a few words right; fetching the '
              'lyrics is often better.',
      }),
      if (needed.isEmpty)
        AppButton(
          onPressed: () => ref.read(autoSyncProvider.notifier).start(language),
          icon: AppIcons.autoSync,
          label: _writing ? 'Write lyrics' : 'Start',
          height: 52,
        )
      else if (progress != null) ...[
        _Text('Downloading ${language.name}… ${(progress * 100).round()}%'),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(value: progress, minHeight: 6),
        ),
        AppButton(
          onPressed: () => needed.forEach(ref.read(speechModelsProvider.notifier).cancel),
          label: 'Stop download',
          variant: ButtonVariant.secondary,
          height: 48,
        ),
      ] else ...[
        if (failed != null) _Warning(failed),
        AppButton(
          onPressed: () => ref.read(speechModelsProvider.notifier).download(language.model),
          icon: AppIcons.download,
          label: 'Download ${language.name} · ${formatBytes(needed.fold(0, (sum, m) => sum + m.size))}',
          height: 52,
        ),
      ],
    ];
  }

  List<Widget> _listening(double progress) => [
    _Text(progress == 0 ? 'Getting the song ready…' : 'Listening… ${(progress * 100).round()}%'),
    ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: LinearProgressIndicator(value: progress == 0 ? null : progress, minHeight: 6),
    ),
    AppButton(
      onPressed: ref.read(autoSyncProvider.notifier).cancel,
      label: 'Cancel',
      variant: ButtonVariant.secondary,
      height: 48,
    ),
  ];

  List<Widget> _result(String headline, String? detail, String action, {VoidCallback? then}) => [
    Text(headline, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.4)),
    if (detail != null) _Text(detail),
    AppButton(
      onPressed: () {
        Navigator.of(context).pop();
        then?.call();
      },
      label: action,
      height: 52,
    ),
  ];
}

/// "1 line", "3 lines".
String _count(int n, String noun) => '$n ${n == 1 ? noun : '${noun}s'}';

/// A share as a whole percentage, but never "0%" for something it did hear.
String _percent(double share) => share > 0 && share < 0.005 ? 'under 1%' : '${(share * 100).round()}%';

class _Text extends StatelessWidget {
  const _Text(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 15, height: 1.45, color: context.colors.mutedForeground));
}

class _Warning extends StatelessWidget {
  const _Warning(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      AppIcon(AppIcons.warning, size: 20, color: context.colors.mutedForeground),
      Expanded(
        child: Text(text, style: TextStyle(fontSize: 14, height: 1.4, color: context.colors.mutedForeground)),
      ),
    ],
  );
}
