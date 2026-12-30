import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/choice_sheet.dart';
import '../../../domain/library/song_view.dart';
import '../library_controller.dart';

/// Sort, then one button per filter. A filter that is on is filled in and says what it is set to.
class ViewButtons extends ConsumerWidget {
  const ViewButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(songViewProvider);
    final views = ref.read(songViewProvider.notifier);

    Future<void> pick<T>(
      String title,
      List<T> values,
      T selected,
      String Function(T) labelOf,
      SongView Function(T) apply,
    ) async {
      final chosen = await showChoiceSheet<T>(
        context,
        title: title,
        values: values,
        selected: selected,
        labelOf: labelOf,
      );
      if (chosen != null) views.set(apply(chosen));
    }

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _ViewButton(
            label: view.sort.label,
            icon: AppIcons.chevronDown,
            on: false,
            tooltip: 'Sort by',
            onTap: () => pick('Sort by', SongSort.values, view.sort, (s) => s.label, (s) => view.copyWith(sort: s)),
          ),
          const _Gap(),
          _ViewButton(
            label: view.lyrics == LyricsFilter.any ? 'Lyrics' : view.lyrics.label,
            on: view.lyrics != LyricsFilter.any,
            onTap: () =>
                pick('Lyrics', LyricsFilter.values, view.lyrics, (l) => l.label, (l) => view.copyWith(lyrics: l)),
          ),
          const _Gap(),
          _ViewButton(
            label: view.place == LyricsPlace.any ? 'Kept in' : view.place.label,
            on: view.place != LyricsPlace.any,
            onTap: () => pick(
              'Where the lyrics are kept',
              LyricsPlace.values,
              view.place,
              (p) => p.label,
              (p) => view.copyWith(place: p),
            ),
          ),
          const _Gap(),
          _ViewButton(
            label: view.added == AddedWithin.any ? 'Added' : view.added.label,
            on: view.added != AddedWithin.any,
            onTap: () => pick('Added', AddedWithin.values, view.added, (a) => a.label, (a) => view.copyWith(added: a)),
          ),
          if (view.filterCount > 0) ...[
            const _Gap(),
            _ViewButton(
              label: 'Clear',
              on: false,
              plain: true,
              onTap: () => views.set(SongView(sort: view.sort)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 8);
}

class _ViewButton extends StatelessWidget {
  const _ViewButton({
    required this.label,
    required this.on,
    required this.onTap,
    this.icon = AppIcons.chevronDown,
    this.tooltip,
    this.plain = false,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;
  final AppIcons icon;
  final String? tooltip;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = on ? colors.primaryForeground : colors.foreground;

    return Semantics(
      button: true,
      label: tooltip,
      child: AnimatedContainer(
        duration: AppMotion.toggle,
        curve: AppMotion.easeOut,
        decoration: ShapeDecoration(
          color: on ? colors.primary : (plain ? Colors.transparent : colors.secondary),
          shape: const StadiumBorder(),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.only(left: 14, right: plain ? 14 : 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                      color: plain ? colors.mutedForeground : foreground,
                    ),
                  ),
                  if (!plain) AppIcon(icon, size: 18, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
