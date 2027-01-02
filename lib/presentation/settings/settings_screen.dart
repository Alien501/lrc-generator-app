import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/segmented.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/appearance.dart';
import 'calibration/calibration_screen.dart';
import 'speech_models/speech_models_controller.dart';
import 'speech_models/speech_models_screen.dart';
import '../now_playing/now_playing_controller.dart';
import '../now_playing/now_playing_screen.dart';
import '../../core/text/bytes.dart';
import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/lyrics_result.dart';
import '../common/credit_line.dart';
import 'developer_info.dart';
import 'settings_controller.dart';
import 'widgets/developer_card.dart';
import 'widgets/permission_tile.dart';
import 'widgets/settings_section.dart';
import 'widgets/update_row.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(storageGrantedProvider.notifier).recheck();
        ref.read(nowPlayingProvider.notifier).recheckAccess();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.read(storageGrantedProvider.notifier);
    final settings = ref.read(settingsProvider.notifier);
    final current = ref.watch(settingsProvider).value ?? const AppSettings();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _TopBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                children: [
                  SettingsSection(
                    title: 'Permissions',
                    children: [
                      PermissionTile(
                        icon: AppIcons.library,
                        title: 'Files and music',
                        description: 'Lists your songs, reads their .lrc files and saves new ones next to them.',
                        granted: ref.watch(storageGrantedProvider),
                        onGrant: storage.request,
                        onManage: storage.openSystemSettings,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SettingsSection(
                    title: 'Appearance',
                    children: [
                      _ChoiceRow(
                        title: 'Theme',
                        values: Appearance.values,
                        selected: current.appearance,
                        labelOf: (a) => a.label,
                        onSelected: (a) => settings.change((s) => s.copyWith(appearance: a)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SettingsSection(
                    title: 'Syncing',
                    children: [
                      _ChoiceRow(
                        title: 'Word by word',
                        description: 'Slide through each line, or hold a button for each word.',
                        values: WordSyncMethod.values,
                        selected: current.wordSyncMethod,
                        labelOf: (m) => m.label,
                        onSelected: (m) => settings.change((s) => s.copyWith(wordSyncMethod: m)),
                      ),
                      _TapTimingRow(
                        offsetMs: current.reactionOffsetMs,
                        onChanged: (ms) => settings.change((s) => s.copyWith(reactionOffsetMs: ms)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const SettingsSection(
                    title: 'Music in other apps',
                    children: [_NowPlayingAccess(), _LockScreenLyrics()],
                  ),
                  const SizedBox(height: 28),
                  const SettingsSection(title: 'Auto-sync', children: [_SpeechModels()]),
                  const SizedBox(height: 28),
                  const SettingsSection(title: 'Updates', children: [UpdateRow()]),
                  const SizedBox(height: 28),
                  const SettingsSection(title: 'On the web', children: [_Website()]),
                  const SizedBox(height: 28),
                  const SettingsSection(title: 'Lyrics sources', children: [_LyricsSources()]),
                  const SizedBox(height: 28),
                  const SettingsSection(title: 'About the developer', children: [DeveloperCard()]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppButton.icon(onPressed: () => Navigator.of(context).maybePop(), icon: AppIcons.arrowBack, tooltip: 'Back'),
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 4, 0, 0),
            child: Text('Settings', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.8)),
          ),
        ],
      ),
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.description,
  });

  final String title;
  final String? description;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(title, softWrap: false, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                if (description != null)
                  Text(
                    description!,
                    style: TextStyle(fontSize: 13, height: 1.35, color: context.colors.mutedForeground),
                  ),
              ],
            ),
          ),
          Segmented(values: values, selected: selected, labelOf: labelOf, onSelected: onSelected),
        ],
      ),
    );
  }
}

/// The calibrated reaction time, fine-tuned by 10 ms steps or measured again.
class _TapTimingRow extends StatelessWidget {
  const _TapTimingRow({required this.offsetMs, required this.onChanged});

  final int offsetMs;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final summary = offsetMs == 0
        ? 'Stamps are used exactly as tapped.'
        : 'Stamps are moved ${offsetMs.abs()} ms ${offsetMs > 0 ? 'earlier' : 'later'}.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    const Text('Tap timing', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    Text(summary, style: TextStyle(fontSize: 13, height: 1.35, color: context.colors.mutedForeground)),
                  ],
                ),
              ),
              AppButton(
                onPressed: () => onChanged(offsetMs - 10),
                label: '−10',
                variant: ButtonVariant.ghost,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              SizedBox(
                width: 64,
                child: Text(
                  '$offsetMs ms',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFamily: AppFonts.mono),
                ),
              ),
              AppButton(
                onPressed: () => onChanged(offsetMs + 10),
                label: '+10',
                variant: ButtonVariant.ghost,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ],
          ),
        ),
        Divider(indent: 16, color: context.colors.page.withValues(alpha: 0.8)),
        ListRow(
          leading: AppIcons.timer,
          title: 'Calibrate',
          subtitle: 'Tap along to a beat to measure how late you tap.',
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CalibrationScreen())),
        ),
      ],
    );
  }
}

/// Where fetched lyrics come from. Each lyric also carries its own credit wherever it is shown.
class _LyricsSources extends StatelessWidget {
  const _LyricsSources();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            'Fetched lyrics come from these community projects. Thank you!',
            style: TextStyle(fontSize: 13, color: context.colors.mutedForeground),
          ),
          for (final provider in LyricsProvider.values)
            CreditLine(
              credit: LyricsCredit(source: provider.label, url: provider.homepage),
            ),
        ],
      ),
    );
  }
}

class _Website extends StatelessWidget {
  const _Website();

  @override
  Widget build(BuildContext context) => ListRow(
    leading: AppIcons.globe,
    title: 'LRC Generator for the web',
    subtitle: 'lrc-gen.alien501.in · sync on a computer',
    onTap: () => launchUrl(Uri.parse(Developer.website), mode: LaunchMode.externalApplication),
  );
}

class _NowPlayingAccess extends ConsumerWidget {
  const _NowPlayingAccess();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(nowPlayingProvider.select((s) => s.allowed)) ?? false;
    return ListRow(
      leading: AppIcons.musicNote,
      title: 'Lyrics for any player',
      subtitle: allowed
          ? 'Spotify, YouTube Music or any app: open its lyrics from the library.'
          : 'Needs notification access, which is how Android shares what is playing.',
      value: allowed ? 'On' : 'Off',
      onTap: allowed ? () => NowPlayingScreen.show(context) : ref.read(nowPlayingProvider.notifier).openAccessSettings,
    );
  }
}

class _LockScreenLyrics extends ConsumerWidget {
  const _LockScreenLyrics();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(nowPlayingProvider.select((s) => s.allowed)) ?? false;
    final on = ref.watch(settingsProvider.select((s) => s.value?.lockScreenLyrics ?? false));
    return ListRow(
      title: 'Lock screen and widget',
      subtitle: 'The line being sung, on the lock screen and in the home-screen widget.',
      trailing: Switch(
        value: on && allowed,
        onChanged: allowed ? ref.read(nowPlayingProvider.notifier).setLockScreenLyrics : null,
      ),
    );
  }
}

class _SpeechModels extends ConsumerWidget {
  const _SpeechModels();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final installed = ref.watch(speechModelsProvider.select((s) => s.installed));
    final bytes = installed.values.fold(0, (sum, size) => sum + size);
    return ListRow(
      leading: AppIcons.mic,
      title: 'Languages',
      subtitle: installed.isEmpty ? 'None downloaded yet' : '${installed.length} downloaded · ${formatBytes(bytes)}',
      onTap: () => SpeechModelsScreen.show(context),
    );
  }
}
