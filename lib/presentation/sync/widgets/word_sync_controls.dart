import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/app_settings.dart';
import '../../settings/settings_controller.dart';
import 'hold_controls.dart';
import 'word_tracker.dart';

/// Hold or slide, whichever is chosen in "How to sync" or Settings.
class WordSyncControls extends ConsumerWidget {
  const WordSyncControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(settingsProvider.select((s) => s.value?.wordSyncMethod)) ?? WordSyncMethod.hold) {
        WordSyncMethod.slide => const WordTracker(),
        WordSyncMethod.hold => const HoldControls(),
      };
}
