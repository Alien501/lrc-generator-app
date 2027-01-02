import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_badge.dart';
import '../../../domain/entities/lyrics_result.dart';
import '../../../domain/formats/time_format.dart';
import '../now_playing_controller.dart';

/// Other lyrics that might fit the song, for when the ones found are wrong.
class OtherLyricsSheet extends ConsumerWidget {
  const OtherLyricsSheet._(this.options);

  final List<LyricsResult> options;

  static Future<void> show(BuildContext context, List<LyricsResult> options) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => OtherLyricsSheet._(options),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = context.colors.mutedForeground;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Other lyrics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final option in options)
                  InkWell(
                    onTap: option.timing == ResultTiming.plain
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            ref.read(nowPlayingProvider.notifier).choose(option);
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(option.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          Text(
                            [option.artist, if (option.duration case final d?) formatClock(d)].join(' · '),
                            style: TextStyle(fontSize: 13, color: muted),
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              AppBadge(label: option.provider.label, color: muted),
                              if (option.timing != ResultTiming.unknown)
                                AppBadge(
                                  label: option.timing.label,
                                  color: option.timing == ResultTiming.plain
                                      ? context.colors.warning
                                      : context.colors.success,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
