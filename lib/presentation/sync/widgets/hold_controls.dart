import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../sync_controller.dart';

/// Word sync by holding: press when a word starts, release when it ends. On a line that is done,
/// it becomes the way to the next one that is not.
class HoldControls extends ConsumerStatefulWidget {
  const HoldControls({super.key});

  @override
  ConsumerState<HoldControls> createState() => _HoldControlsState();
}

class _HoldControlsState extends ConsumerState<HoldControls> {
  /// The finger that is holding, so a second one cannot end the word.
  int? _pointer;

  void _press(int pointer) {
    if (_pointer != null) return;
    HapticFeedback.selectionClick();
    setState(() => _pointer = pointer);
    ref.read(syncProvider.notifier).holdStart();
  }

  void _release(int pointer) {
    if (_pointer != pointer) return;
    setState(() => _pointer = null);
    ref.read(syncProvider.notifier).holdEnd();
  }

  @override
  Widget build(BuildContext context) {
    final held = _pointer != null;
    final word = ref.watch(
      syncProvider.select((s) {
        final index = s.nextHeldWord;
        return index == null ? null : s.current!.words[index].text;
      }),
    );
    if (word == null && !held) return const _NextLine();

    return Listener(
      onPointerDown: (e) => _press(e.pointer),
      onPointerUp: (e) => _release(e.pointer),
      onPointerCancel: (e) => _release(e.pointer),
      child: AnimatedScale(
        scale: held && !AppMotion.reduced(context) ? 0.97 : 1,
        duration: AppMotion.press,
        curve: AppMotion.easeOut,
        child: _Pad(
          caption: held ? 'Let go when it ends' : 'Hold while you hear',
          text: word,
          background: held ? context.colors.success : context.colors.primary,
          foreground: held ? context.colors.page : context.colors.primaryForeground,
        ),
      ),
    );
  }
}

class _NextLine extends ConsumerWidget {
  const _NextLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(syncProvider.select((s) => s.nextUnsynced));
    final text = ref.watch(syncProvider.select((s) => next == null ? null : s.lines[next].text));

    return GestureDetector(
      onTap: next == null ? null : () => ref.read(syncProvider.notifier).goToLine(next),
      child: _Pad(
        caption: next == null ? 'All done from here. Save it above.' : 'This line is done. Next:',
        text: text,
        background: context.colors.secondary,
        foreground: context.colors.primary,
      ),
    );
  }
}

class _Pad extends StatelessWidget {
  const _Pad({required this.caption, required this.text, required this.background, required this.foreground});

  final String caption;
  final String? text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: AnimatedContainer(
      duration: AppMotion.quick,
      curve: AppMotion.easeOut,
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: ShapeDecoration(color: background, shape: const StadiumBorder()),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            caption,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: foreground.withValues(alpha: 0.7)),
          ),
          if (text case final text?)
            Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: foreground),
            ),
        ],
      ),
    ),
  );
}
