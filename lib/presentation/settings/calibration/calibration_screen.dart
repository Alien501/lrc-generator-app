import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';
import '../../../domain/calibration/tap_calibration.dart';
import '../settings_controller.dart';
import 'calibration_controller.dart';

/// Tap along to a beat; the app learns how late taps land and moves every new stamp earlier by that much.
class CalibrationScreen extends ConsumerWidget {
  const CalibrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(calibrationProvider);
    final calibration = ref.read(calibrationProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tap timing', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: context.colors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                'Everyone taps a little after they hear a sound, and phones add their own audio delay. '
                'Tap the pad on every beat after the four higher count-in clicks. '
                'The app measures your delay and corrects every stamp you make.',
                style: TextStyle(fontSize: 14, height: 1.45, color: context.colors.mutedForeground),
              ),
              _Beats(position: state.position, active: state.phase == CalibrationPhase.tapping),
              Expanded(
                child: switch (state.phase) {
                  CalibrationPhase.ready => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 12,
                      children: [
                        AppButton(
                          onPressed: calibration.start,
                          icon: AppIcons.play,
                          label: 'Start',
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                        ),
                        if (state.error case final error?)
                          Text(
                            error,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: context.colors.destructive),
                          ),
                      ],
                    ),
                  ),
                  CalibrationPhase.tapping => _TapPad(onTap: calibration.tap, taps: state.taps),
                  CalibrationPhase.done => _Result(result: state.result, onRetry: calibration.start),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Beats extends StatelessWidget {
  const _Beats({required this.position, required this.active});

  final double position;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const track = CalibrationController.track;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final (i, time) in track.clickTimes.indexed)
          AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active && position >= time && position < time + 0.15
                  ? context.colors.primary
                  : (i < track.countIn ? context.colors.border : context.colors.secondary),
              border: Border.all(color: context.colors.border),
            ),
          ),
      ],
    );
  }
}

class _TapPad extends StatelessWidget {
  const _TapPad({required this.onTap, required this.taps});

  final VoidCallback onTap;
  final int taps;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.secondary,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: context.colors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const Text('Tap on the beat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text('$taps taps', style: TextStyle(color: context.colors.mutedForeground)),
          ],
        ),
      ),
    );
  }
}

class _Result extends ConsumerWidget {
  const _Result({required this.result, required this.onRetry});

  final CalibrationResult? result;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = this.result;
    final (title, detail) = switch (result) {
      null => ('Not enough taps', 'Tap on at least ${CalibrationResult.minimumTaps} beats after the count-in.'),
      CalibrationResult(isReliable: false) => (
        'Your taps were uneven',
        'They wandered by about ${result.spreadMs} ms. Try again, tapping as steadily as you can.',
      ),
      _ => (
        'Your taps land ${result.offsetMs} ms ${result.offsetMs >= 0 ? 'late' : 'early'}',
        'Every new stamp will be moved by that much. It was steady to about ${result.spreadMs} ms.',
      ),
    };

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 16,
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              Text(detail, style: TextStyle(fontSize: 14, height: 1.4, color: context.colors.mutedForeground)),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: AppButton(onPressed: onRetry, label: 'Try again', variant: ButtonVariant.secondary),
            ),
            if (result != null)
              Expanded(
                child: AppButton(
                  onPressed: () async {
                    await ref
                        .read(settingsProvider.notifier)
                        .change((s) => s.copyWith(reactionOffsetMs: result.offsetMs));
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  label: 'Use ${result.offsetMs} ms',
                ),
              ),
          ],
        ),
      ],
    );
  }
}
