import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/formats/time_format.dart';
import '../sync_controller.dart';
import 'singer_sheet.dart';

/// Port of the web `LyricsCardV2`. Tap to jump to the line, double-tap to edit its text,
/// long-press to set its singer, arrows nudge its timestamp by 50 ms.
class LyricCard extends ConsumerWidget {
  const LyricCard({
    super.key,
    required this.index,
    required this.line,
    required this.isActive,
    required this.isEditing,
  });

  final int index;
  final LyricLine line;
  final bool isActive;
  final bool isEditing;

  static const _step = 0.05;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);
    final time = line.time;
    final singer = ref.watch(syncProvider.select((s) => s.singers.where((v) => v.id == line.singer).firstOrNull));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: isActive ? context.colors.activeBorder : context.colors.subtle, width: 2),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            // Taps on the lyric only, so quick taps on the nudge buttons never count as a double-tap.
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => sync.jumpTo(index),
                onDoubleTap: () => sync.startEditing(index),
                onLongPress: () => SingerSheet.show(context, index),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 0, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: isEditing
                        ? TextFormField(
                            initialValue: line.text,
                            autofocus: true,
                            onChanged: (text) => sync.rename(index, text),
                            onFieldSubmitted: (_) => sync.startEditing(null),
                            onTapOutside: (_) => sync.startEditing(null),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              if (singer != null)
                                Text(
                                  singer.name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.faded,
                                  ),
                                ),
                              Text(
                                line.text,
                                style: TextStyle(
                                  fontSize: line.isBackground ? 13 : 14,
                                  fontWeight: FontWeight.w600,
                                  fontStyle: line.isBackground ? FontStyle.italic : FontStyle.normal,
                                  color: line.isBackground ? context.colors.mutedForeground : null,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            // Laid out even before the line is synced, so the lyric keeps the same width when it gets a time.
            Visibility(
              visible: time != null,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Center(
                child: ButtonGroup(
                  children: [
                    AppButton.icon(onPressed: () => sync.nudge(index, -_step), icon: AppIcons.chevronLeft, height: 32),
                    Container(
                      height: 32,
                      color: context.colors.card,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      child: Text(
                        formatLrcTime(time ?? 0),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFamily: AppFonts.mono),
                      ),
                    ),
                    AppButton.icon(onPressed: () => sync.nudge(index, _step), icon: AppIcons.chevronRight, height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
