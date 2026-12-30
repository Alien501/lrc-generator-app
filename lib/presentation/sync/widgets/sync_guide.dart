import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../settings/settings_controller.dart';
import '../sync_controller.dart';

/// How to sync, in three steps. Opens by itself the first time in word by word, and from the top
/// bar after that. For word by word this is also where hold or slide is chosen.
class SyncGuide extends ConsumerWidget {
  const SyncGuide({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    builder: (_) => const SyncGuide(),
  );

  static const _line = [
    'Press play.',
    'Tap the down arrow the moment each line starts.',
    'Missed one? Tap the up arrow, or use the arrows beside a line to move it. Double-tap a line to edit its text.',
  ];
  static const _hold = [
    'Press play.',
    'Hold the big button while each word is sung. Let go when it ends.',
    'Missed one? Undo, or tap the word to fix its time or split it into syllables.',
  ];
  static const _slide = [
    'Press play.',
    'Slide along the bar as the line is sung. The dots are where words start.',
    'Missed one? Slide back, or tap a word to fix its time or split it into syllables.',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(syncProvider.select((s) => s.mode));
    final method = ref.watch(settingsProvider.select((s) => s.value?.wordSyncMethod)) ?? WordSyncMethod.hold;
    final steps = switch ((mode, method)) {
      (SyncMode.line, _) => _line,
      (_, WordSyncMethod.hold) => _hold,
      (_, WordSyncMethod.slide) => _slide,
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              mode == SyncMode.line ? 'Sync line by line' : 'Sync word by word',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (mode == SyncMode.word)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final (value, about) in const [
                      (WordSyncMethod.hold, 'Press once for each word'),
                      (WordSyncMethod.slide, 'Follow the line with a slider'),
                    ])
                      Expanded(
                        child: _Method(
                          label: value.label,
                          about: about,
                          selected: value == method,
                          onTap: () =>
                              ref.read(settingsProvider.notifier).change((s) => s.copyWith(wordSyncMethod: value)),
                        ),
                      ),
                  ],
                ),
              ),
            for (final (i, step) in steps.indexed) _Step(number: i + 1, text: step),
            AppButton(onPressed: () => Navigator.of(context).pop(), label: 'Got it', height: 44),
          ],
        ),
      ),
    );
  }
}

class _Method extends StatelessWidget {
  const _Method({required this.label, required this.about, required this.selected, required this.onTap});

  final String label;
  final String about;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.toggle,
        curve: AppMotion.easeOut,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? context.colors.primary : context.colors.secondary,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: selected ? context.colors.primaryForeground : context.colors.foreground,
              ),
            ),
            Text(
              about,
              style: TextStyle(
                fontSize: 13,
                color: selected
                    ? context.colors.primaryForeground.withValues(alpha: 0.7)
                    : context.colors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.colors.primary, shape: BoxShape.circle),
        child: Text(
          '$number',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.colors.primaryForeground),
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(text, style: const TextStyle(fontSize: 14, height: 1.4)),
        ),
      ),
    ],
  );
}
