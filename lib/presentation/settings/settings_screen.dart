import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/button_group.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/appearance.dart';
import 'calibration/calibration_screen.dart';
import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/lyrics_result.dart';
import '../fetch/widgets/credit_line.dart';
import 'developer.dart';
import 'settings_controller.dart';
import 'widgets/developer_card.dart';
import 'widgets/permission_tile.dart';
import 'widgets/settings_section.dart';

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
    _lifecycle = AppLifecycleListener(onResume: () => ref.read(storageGrantedProvider.notifier).recheck());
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
                padding: const EdgeInsets.all(12),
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
                  const SizedBox(height: 16),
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
                  const SizedBox(height: 16),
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
                  const SizedBox(height: 16),
                  const SettingsSection(title: 'On the web', children: [_Website()]),
                  const SizedBox(height: 16),
                  const SettingsSection(title: 'Lyrics sources', children: [_LyricsSources()]),
                  const SizedBox(height: 16),
                  const SettingsSection(title: 'About the developer', children: [DeveloperCard()]),
                  const SizedBox(height: 16),
                  const _Version(),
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
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.colors.card,
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: Row(
        spacing: 12,
        children: [
          AppButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: AppIcons.arrowBack,
            label: 'Back',
            variant: ButtonVariant.secondary,
          ),
          const Text('Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Version extends ConsumerWidget {
  const _Version();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).value;

    return Text(
      version == null ? 'LRC Generator' : 'LRC Generator · v$version',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
    );
  }
}

/// A setting with a few options, shown as a joined button group.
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
      padding: const EdgeInsets.all(14),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                if (description != null)
                  Text(description!, style: TextStyle(fontSize: 12, color: context.colors.mutedForeground)),
              ],
            ),
          ),
          ButtonGroup(
            children: [
              for (final value in values)
                AppButton(
                  onPressed: () => onSelected(value),
                  label: labelOf(value),
                  height: 32,
                  variant: value == selected ? ButtonVariant.primary : ButtonVariant.secondary,
                ),
            ],
          ),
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

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const Text('Tap timing', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          Text(summary, style: TextStyle(fontSize: 12, color: context.colors.mutedForeground)),
          Row(
            spacing: 8,
            children: [
              ButtonGroup(
                children: [
                  AppButton(
                    onPressed: () => onChanged(offsetMs - 10),
                    label: '−10',
                    height: 32,
                    variant: ButtonVariant.secondary,
                  ),
                  Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    color: context.colors.card,
                    child: Text(
                      '$offsetMs ms',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFamily: AppFonts.mono),
                    ),
                  ),
                  AppButton(
                    onPressed: () => onChanged(offsetMs + 10),
                    label: '+10',
                    height: 32,
                    variant: ButtonVariant.secondary,
                  ),
                ],
              ),
              const Spacer(),
              AppButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CalibrationScreen())),
                icon: AppIcons.timer,
                label: 'Calibrate',
                height: 32,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Where fetched lyrics come from. Each lyric also carries its own credit wherever it is shown.
class _LyricsSources extends StatelessWidget {
  const _LyricsSources();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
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

/// The same tools in a browser, for syncing on a computer.
class _Website extends StatelessWidget {
  const _Website();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => launchUrl(Uri.parse(Developer.website), mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 12,
          children: [
            AppIcon(AppIcons.globe, color: context.colors.primary, size: 22),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  const Text('LRC Generator for the web', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(
                    'lrc-gen.alien501.in · sync on a computer, same features',
                    style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                  ),
                ],
              ),
            ),
            AppIcon(AppIcons.chevronRight, color: context.colors.mutedForeground, size: 20),
          ],
        ),
      ),
    );
  }
}
