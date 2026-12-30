import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/bidi.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/formats/time_format.dart';
import '../sync_controller.dart';
import 'singer_sheet.dart';

/// One line in line-by-line sync. Tap to jump to it, double-tap to edit its text,
/// long-press to set its singer; on the active line, arrows nudge its timestamp by 50 ms.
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

    final colors = context.colors;
    final textColor = isActive
        ? colors.foreground
        : time == null
        ? colors.mutedForeground
        : colors.foreground.withValues(alpha: 0.7);

    return AnimatedContainer(
      duration: AppMotion.quick,
      curve: Curves.ease,
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        color: isActive ? colors.secondary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Taps on the lyric only, so quick taps on the nudge buttons never count as a double-tap.
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => sync.jumpTo(index),
                onDoubleTap: () => sync.startEditing(index),
                onLongPress: () => SingerSheet.show(context, index),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: isEditing
                        ? TextFormField(
                            initialValue: line.text,
                            autofocus: true,
                            onChanged: (text) => sync.rename(index, text),
                            onFieldSubmitted: (_) => sync.startEditing(null),
                            onTapOutside: (_) => sync.startEditing(null),
                            decoration: InputDecoration(fillColor: colors.page),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              if (singer != null)
                                Text(
                                  singer.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colors.mutedForeground,
                                  ),
                                ),
                              AnimatedDefaultTextStyle(
                                duration: AppMotion.quick,
                                curve: Curves.ease,
                                style: TextStyle(
                                  fontFamily: AppFonts.sans,
                                  fontSize: line.isBackground ? 15 : 17,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  fontStyle: line.isBackground ? FontStyle.italic : FontStyle.normal,
                                  color: line.isBackground ? colors.mutedForeground : textColor,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Text(line.text, textDirection: directionOf(line.text)),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            // Laid out even before the line is synced, so the lyric keeps the same width when it gets a time.
            // The arrows only show on the line being worked on.
            Row(
              children: [
                _Shown(
                  isActive && time != null,
                  AppButton.icon(
                    onPressed: () => sync.nudge(index, -_step),
                    icon: AppIcons.chevronLeft,
                    height: 40,
                    tooltip: '50 ms earlier',
                  ),
                ),
                _Shown(
                  time != null,
                  Text(
                    formatLrcTime(time ?? 0),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      fontFamily: AppFonts.mono,
                      color: isActive ? colors.foreground : colors.mutedForeground,
                    ),
                  ),
                ),
                _Shown(
                  isActive && time != null,
                  AppButton.icon(
                    onPressed: () => sync.nudge(index, _step),
                    icon: AppIcons.chevronRight,
                    height: 40,
                    tooltip: '50 ms later',
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Shown extends StatelessWidget {
  const _Shown(this.visible, this.child);

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Visibility(visible: visible, maintainSize: true, maintainAnimation: true, maintainState: true, child: child);
}
