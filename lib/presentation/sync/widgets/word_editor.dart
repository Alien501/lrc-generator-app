import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/formats/time_format.dart';
import '../../../domain/sync/word_editing.dart';
import '../../player/player_controller.dart';
import '../sync_controller.dart';

/// One word up close: fix when it starts and ends, hear it, and cut it into syllables.
class WordEditor extends ConsumerWidget {
  const WordEditor({super.key, required this.index, required this.onSelect, required this.onClose});

  /// Index of the word, or syllable, being edited in the active line.
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onClose;

  static const _step = 0.05;

  /// How long to play a word that has no end yet.
  static const _unknownLength = 0.8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(syncProvider.select((s) => s.current?.words)) ?? const <Word>[];
    if (index >= words.length) return const SizedBox.shrink();
    final sync = ref.read(syncProvider.notifier);
    final word = words[index];
    final (time, end) = (word.time, word.end);

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              AppButton(
                onPressed: time == null
                    ? null
                    : () => ref.read(playerProvider.notifier).playPart(time, end ?? time + _unknownLength),
                icon: AppIcons.play,
                label: 'Play',
                variant: ButtonVariant.secondary,
              ),
              Expanded(
                child: Text(
                  word.text,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              AppButton.icon(
                onPressed: onClose,
                icon: AppIcons.close,
                variant: ButtonVariant.ghost,
                tooltip: 'Close word editor',
              ),
            ],
          ),
          if (time == null)
            Text(
              'Not synced yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
            )
          else ...[
            _Edge(label: 'Starts', time: time, onNudge: (sign) => sync.nudgeWordStart(index, sign * _step)),
            if (end != null) _Edge(label: 'Ends', time: end, onNudge: (sign) => sync.nudgeWordEnd(index, sign * _step)),
          ],
          _Syllables(words: words, selected: index, onSelect: onSelect),
        ],
      ),
    );
  }
}

class _Edge extends StatelessWidget {
  const _Edge({required this.label, required this.time, required this.onNudge});

  final String label;
  final double time;

  /// Called with -1 for earlier, 1 for later.
  final ValueChanged<int> onNudge;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.colors.mutedForeground),
        ),
      ),
      ButtonGroup(
        children: [
          AppButton.icon(onPressed: () => onNudge(-1), icon: AppIcons.chevronLeft, tooltip: '$label 50 ms earlier'),
          Container(
            width: 92,
            height: 36,
            color: context.colors.secondary,
            alignment: Alignment.center,
            child: Text(
              formatLrcTime(time),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFamily: AppFonts.mono),
            ),
          ),
          AppButton.icon(onPressed: () => onNudge(1), icon: AppIcons.chevronRight, tooltip: '$label 50 ms later'),
        ],
      ),
    ],
  );
}

/// The word's letters with a gap between each: tap a gap to cut there, tap a cut to join it again.
class _Syllables extends ConsumerWidget {
  const _Syllables({required this.words, required this.selected, required this.onSelect});

  final List<Word> words;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);
    final parts = [
      for (final i in LyricLine.groupsOf(words).firstWhere((g) => g.contains(selected)))
        (index: i, letters: lettersOf(words[i].text)),
    ];
    if (parts.length == 1 && parts.single.letters.length < 2) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          parts.length > 1 ? 'Tap a line to join' : 'Tap between letters to split into syllables',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.colors.mutedForeground),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: context.colors.secondary,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (p, part) in parts.indexed) ...[
                for (final (i, letter) in part.letters.indexed) ...[
                  if (i > 0)
                    _Gap(
                      label: 'Split after "${part.letters.take(i).join()}"',
                      onTap: () {
                        sync.splitWord(part.index, i);
                        onSelect(part.index);
                      },
                    ),
                  GestureDetector(
                    onTap: () => onSelect(part.index),
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: part.index == selected ? context.colors.foreground : context.colors.mutedForeground,
                      ),
                    ),
                  ),
                ],
                if (p < parts.length - 1)
                  _Gap(
                    cut: true,
                    label: 'Join "${part.letters.join()}" and "${parts[p + 1].letters.join()}"',
                    onTap: () {
                      sync.joinWord(part.index);
                      onSelect(part.index);
                    },
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Gap extends StatelessWidget {
  const _Gap({required this.label, required this.onTap, this.cut = false});

  final String label;
  final bool cut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: cut ? 26 : 20,
        height: 46,
        child: Center(
          child: Container(
            width: 2,
            height: cut ? 30 : 14,
            decoration: BoxDecoration(
              color: context.colors.foreground.withValues(alpha: cut ? 1 : 0.25),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ),
    ),
  );
}
