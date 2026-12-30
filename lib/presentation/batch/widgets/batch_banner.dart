import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../batch_controller.dart';
import '../batch_screen.dart';

/// Under the library while lyrics are being found, or wait to be reviewed. Opens the progress.
class BatchBanner extends ConsumerWidget {
  const BatchBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(batchProvider);
    if (state.phase == BatchPhase.idle) return const SizedBox.shrink();

    final total = state.songs.length;
    final done = total - state.count<Waiting>() - state.count<Working>();
    final review = state.count<NeedsReview>();
    final title = switch (state.phase) {
      BatchPhase.running => 'Finding lyrics · $done of $total',
      BatchPhase.paused => 'Paused · $done of $total',
      _ => '${state.count<Saved>()} saved',
    };
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Material(
        color: colors.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BatchScreen())),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 1,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.primaryForeground,
                            ),
                          ),
                          Text(
                            review > 0 ? '$review waiting for you to pick' : 'Tap to see how it is going',
                            style: TextStyle(fontSize: 12, color: colors.primaryForeground.withValues(alpha: 0.7)),
                          ),
                        ],
                      ),
                    ),
                    if (state.phase == BatchPhase.done)
                      AppButton.icon(
                        onPressed: ref.read(batchProvider.notifier).reset,
                        icon: AppIcons.close,
                        tooltip: 'Dismiss',
                        colors: (Colors.transparent, colors.primaryForeground),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: AppIcon(AppIcons.chevronRight, color: colors.primaryForeground),
                      ),
                  ],
                ),
              ),
              if (state.phase != BatchPhase.done)
                TweenAnimationBuilder<double>(
                  tween: Tween(end: total == 0 ? 0 : done / total),
                  duration: AppMotion.standard,
                  curve: Curves.linear,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    color: colors.primaryForeground,
                    backgroundColor: colors.primaryForeground.withValues(alpha: 0.2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
