import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_badge.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/formats/parsed_lyrics.dart';
import '../../../domain/formats/time_format.dart';

/// Whole lyrics to look over, with their times or as plain text. Fills the height it is given.
class LyricsView extends StatefulWidget {
  const LyricsView({super.key, required this.content});

  final String content;

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  late final ParsedLyrics _parsed = parseLyrics(widget.content);
  late final _lines = [
    for (final line in _parsed.lines)
      if (!line.isBlank) line,
  ];
  late bool _timed = _parsed.isSynced;

  @override
  Widget build(BuildContext context) {
    final synced = _parsed.isSynced;
    final timing = !synced ? 'Plain' : (_parsed.mode == SyncMode.word ? 'Word timed' : 'Line timed');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        // The switch moves to its own line when there is no room beside the badges.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  AppBadge(label: timing, color: synced ? context.colors.success : context.colors.warning),
                  AppBadge(label: '${_lines.length} lines', color: context.colors.mutedForeground),
                  if (_lines.any((l) => l.singer != null)) AppBadge(label: 'Singers', color: context.colors.primary),
                ],
              ),
              if (synced)
                ButtonGroup(
                  children: [
                    for (final (label, timed) in const [('Synced', true), ('Plain', false)])
                      AppButton(
                        onPressed: () => setState(() => _timed = timed),
                        label: label,
                        height: 32,
                        variant: timed == _timed ? ButtonVariant.primary : ButtonVariant.secondary,
                      ),
                  ],
                ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _lines.length,
              itemBuilder: (context, i) => _Row(line: _lines[i], timed: _timed),
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.line, required this.timed});

  final LyricLine line;
  final bool timed;

  @override
  Widget build(BuildContext context) {
    final start = line.time ?? line.firstWordTime;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          if (timed)
            SizedBox(
              width: 44,
              child: Text(
                start == null ? '' : formatClock(start),
                style: TextStyle(fontSize: 12, fontFamily: AppFonts.mono, color: context.colors.mutedForeground),
              ),
            ),
          Expanded(child: Text(line.text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
