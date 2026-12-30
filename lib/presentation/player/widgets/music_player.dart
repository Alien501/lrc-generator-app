import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/formats/time_format.dart';
import '../player_controller.dart';

class MusicPlayer extends ConsumerWidget {
  const MusicPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playerProvider.notifier);
    final playing = ref.watch(playerProvider.select((s) => s.playing));

    return Row(
      spacing: 4,
      children: [
        Tooltip(
          message: playing ? 'Pause' : 'Play',
          child: Material(
            color: context.colors.primary,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: player.toggle,
              child: SizedBox.square(
                dimension: 42,
                child: Center(
                  child: AppIcon(
                    playing ? AppIcons.pause : AppIcons.play,
                    color: context.colors.primaryForeground,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        const Expanded(child: _SeekBar()),
        AppButton.icon(onPressed: () => player.skip(-5), icon: AppIcons.rewind5, tooltip: '-5s'),
        AppButton.icon(onPressed: () => player.skip(5), icon: AppIcons.forward5, tooltip: '+5s'),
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
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: _dragFraction == null ? 4 : 6,
                        backgroundColor: context.colors.secondary,
                      ),
                    ),
                    Align(
                      alignment: Alignment(fraction * 2 - 1, 0),
                      child: AnimatedContainer(
                        duration: AppMotion.press,
                        width: _dragFraction == null ? 10 : 14,
                        height: _dragFraction == null ? 10 : 14,
                        decoration: BoxDecoration(color: context.colors.primary, shape: BoxShape.circle),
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
      itemBuilder: (_) => [for (final s in _speeds) PopupMenuItem(value: s, height: 36, child: Text('${_label(s)}x'))],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Text(
          '${_label(speed)}×',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFamily: AppFonts.mono),
        ),
      ),
    );
  }

  String _label(double s) => s == s.roundToDouble() ? s.toStringAsFixed(0) : '$s';
}
