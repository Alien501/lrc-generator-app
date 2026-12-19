import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../sync_controller.dart';

/// Word sync by holding: press when a word starts, release when it ends. Undo steps back a word.
class HoldControls extends ConsumerWidget {
  const HoldControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);

    return Row(
      spacing: 8,
      children: [
        AppButton.icon(
          onPressed: sync.undoHold,
          icon: AppIcons.undo,
          variant: ButtonVariant.secondary,
          height: 56,
          tooltip: 'Undo last word',
        ),
        const Expanded(child: _HoldPad()),
        AppButton.icon(
          onPressed: sync.resetCurrentLine,
          icon: AppIcons.restartLine,
          height: 56,
          tooltip: 'Redo this line',
        ),
      ],
    );
  }
}

class _HoldPad extends ConsumerStatefulWidget {
  const _HoldPad();

  @override
  ConsumerState<_HoldPad> createState() => _HoldPadState();
}

class _HoldPadState extends ConsumerState<_HoldPad> {
  bool _held = false;

  void _press() {
    HapticFeedback.selectionClick();
    setState(() => _held = true);
    ref.read(syncProvider.notifier).holdStart();
  }

  void _release() {
    if (!_held) return;
    setState(() => _held = false);
    ref.read(syncProvider.notifier).holdEnd();
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(
      syncProvider.select((s) {
        final index = s.nextHeldWord;
        return index == null ? null : s.current!.words[index].text;
      }),
    );
    final label = _held ? 'Release when it ends' : (next == null ? 'Line done' : 'Hold for "$next"');

    return Listener(
      onPointerDown: next == null ? null : (_) => _press(),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        height: 56,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _held ? context.colors.primary : context.colors.secondary,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: context.colors.border),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _held ? context.colors.primaryForeground : context.colors.primary,
          ),
        ),
      ),
    );
  }
}
