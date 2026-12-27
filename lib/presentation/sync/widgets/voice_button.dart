import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../sync_controller.dart';
import 'singer_sheet.dart';

/// The active line's singer and background flag; tap to change them.
class VoiceButton extends ConsumerWidget {
  const VoiceButton({super.key, this.variant = ButtonVariant.outline, this.empty = 'No singer'});

  final ButtonVariant variant;

  /// Shown while the line has no singer.
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(syncProvider.select((s) => s.activeLine));
    final line = ref.watch(syncProvider.select((s) => s.current));
    final singers = ref.watch(syncProvider.select((s) => s.singers));
    final singer = singers.where((s) => s.id == line?.singer).firstOrNull;
    final label = [singer?.name ?? empty, if (line?.isBackground ?? false) 'Background'].join(' · ');

    return AppButton(
      onPressed: line == null ? null : () => SingerSheet.show(context, index),
      icon: AppIcons.mic,
      label: label,
      variant: variant,
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      tooltip: 'Who sings this line',
    );
  }
}
