import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/formats/time_format.dart';
import '../player_controller.dart';

/// Play/pause, a draggable seek bar, ±5s and playback speed.
class MusicPlayer extends ConsumerWidget {
  const MusicPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playerProvider.notifier);
    final playing = ref.watch(playerProvider.select((s) => s.playing));

    return Row(
      spacing: 8,
      children: [
        IconButton(
          onPressed: player.toggle,
          tooltip: playing ? 'Pause' : 'Play',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 40, height: 40),
          icon: AppIcon(playing ? AppIcons.pause : AppIcons.play, color: context.colors.primary, size: 38),
        ),
        const Expanded(child: _SeekBar()),
        ButtonGroup(
          children: [
            AppButton.icon(onPressed: () => player.skip(-5), icon: AppIcons.rewind5, height: 32, tooltip: '-5s'),
            AppButton.icon(onPressed: () => player.skip(5), icon: AppIcons.forward5, height: 32, tooltip: '+5s'),
          ],
        ),
        const _SpeedMenu(),
      ],
    );
  }
}

class _SeekBar extends ConsumerStatefulWidget {
  const _SeekBar();

  @override
  ConsumerState<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<_SeekBar> {
  double? _dragFraction;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerProvider);
    final fraction = _dragFraction ?? state.progress;
    final shownTime = _dragFraction == null ? state.position : _dragFraction! * state.duration;

    return LayoutBuilder(
      builder: (context, constraints) {
        double fractionAt(Offset local) => (local.dx / constraints.maxWidth).clamp(0.0, 1.0);
        void seekTo(Offset local) => ref.read(playerProvider.notifier).seek(fractionAt(local) * state.duration);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => seekTo(d.localPosition),
          onHorizontalDragStart: (d) => setState(() => _dragFraction = fractionAt(d.localPosition)),
          onHorizontalDragUpdate: (d) => setState(() => _dragFraction = fractionAt(d.localPosition)),
          onHorizontalDragEnd: (_) {
            ref.read(playerProvider.notifier).seek(_dragFraction! * state.duration);
            setState(() => _dragFraction = null);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 20,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: _dragFraction == null ? 6 : 9,
                        backgroundColor: context.colors.border,
                      ),
                    ),
                    Align(
                      alignment: Alignment(fraction * 2 - 1, 0),
                      child: Container(
                        width: 4,
                        height: 12,
                        decoration: BoxDecoration(
                          color: context.colors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [_Time(formatClock(shownTime)), _Time(formatClock(state.duration))],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Time extends StatelessWidget {
  const _Time(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      color: context.colors.mutedForeground,
      fontFamily: AppFonts.mono,
    ),
  );
}

class _SpeedMenu extends ConsumerWidget {
  const _SpeedMenu();

  static const _speeds = [0.25, 0.5, 1.0, 1.5, 2.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(playerProvider.select((s) => s.speed));

    return PopupMenuButton<double>(
      tooltip: 'Playback speed',
      initialValue: speed,
      onSelected: ref.read(playerProvider.notifier).setSpeed,
      color: context.colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: context.colors.border),
      ),
      itemBuilder: (_) => [for (final s in _speeds) PopupMenuItem(value: s, height: 36, child: Text('${_label(s)}x'))],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text('${_label(speed)}x', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }

  String _label(double s) => s == s.roundToDouble() ? s.toStringAsFixed(0) : '$s';
}
