import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/toggle_chips.dart';
import '../../../domain/entities/app_settings.dart';
import '../../settings/settings_controller.dart';
import 'hold_controls.dart';
import 'word_tracker.dart';

/// Slide or hold, whichever is set; the switch here changes the same setting as Settings.
class WordSyncControls extends ConsumerWidget {
  const WordSyncControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final method = ref.watch(settingsProvider.select((s) => s.value?.wordSyncMethod)) ?? WordSyncMethod.slide;

    return Column(
      spacing: 12,
      children: [
        ToggleChips(
          values: WordSyncMethod.values,
          selected: method,
          labelOf: (m) => m.label,
          padding: EdgeInsets.zero,
          onSelected: (m) => ref.read(settingsProvider.notifier).change((s) => s.copyWith(wordSyncMethod: m)),
        ),
        switch (method) {
          WordSyncMethod.slide => const WordTracker(),
          WordSyncMethod.hold => const HoldControls(),
        },
      ],
    );
  }
}
