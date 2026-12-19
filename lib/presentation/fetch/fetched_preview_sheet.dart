import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_badge.dart';
import '../../core/ui/app_button.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/parsed_lyrics.dart';
import '../../domain/formats/time_format.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import 'fetch_controller.dart';
import 'widgets/credit_line.dart';

/// One result's lyrics, before deciding: start from them, or download them as they are.
class FetchedPreviewSheet extends ConsumerWidget {
  const FetchedPreviewSheet({super.key, required this.song, required this.result});

  final Song song;
  final LyricsResult result;

  static Future<void> show(BuildContext context, Song song, LyricsResult result) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FetchedPreviewSheet(song: song, result: result),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fetched = ref.watch(fetchedLyricsProvider(result));

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(result.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(result.artist, style: TextStyle(fontSize: 13, color: context.colors.mutedForeground)),
            CreditLine(credit: result.credit),
            Expanded(
              child: switch (fetched) {
                AsyncData(:final value) => _Lyrics(parsed: parseLyrics(value.content)),
                AsyncError(:final error) => Center(
                  child: Text('$error', style: TextStyle(color: context.colors.destructive)),
                ),
                _ => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              },
            ),
            if (fetched case AsyncData(:final value)) _Actions(song: song, fetched: value),
          ],
        ),
      ),
    );
  }
}

class _Lyrics extends StatelessWidget {
  const _Lyrics({required this.parsed});

  final ParsedLyrics parsed;

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final line in parsed.lines)
        if (!line.isBlank) line,
    ];
    final timing = !parsed.isSynced ? 'Plain' : (parsed.mode == SyncMode.word ? 'Word timed' : 'Line timed');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          spacing: 6,
          children: [
            AppBadge(label: timing, color: parsed.isSynced ? context.colors.success : context.colors.warning),
            AppBadge(label: '${lines.length} lines', color: context.colors.mutedForeground),
            if (lines.any((l) => l.singer != null)) AppBadge(label: 'Singers', color: context.colors.primary),
          ],
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: lines.length,
              itemBuilder: (context, i) {
                final start = lines[i].time ?? lines[i].firstWordTime;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      if (parsed.isSynced)
                        SizedBox(
                          width: 44,
                          child: Text(
                            start == null ? '' : formatClock(start),
                            style: TextStyle(
                              fontSize: 12,
                              fontFamily: AppFonts.mono,
                              color: context.colors.mutedForeground,
                            ),
                          ),
                        ),
                      Expanded(child: Text(lines[i].text, style: const TextStyle(fontSize: 14))),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.song, required this.fetched});

  final Song song;
  final FetchedLyrics fetched;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: AppButton(
            onPressed: () async {
              final saved = await ref
                  .read(lyricsStoreProvider)
                  .saveAs(song, fetched.content, extension: fetched.extension);
              if (saved && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lyrics downloaded')));
              }
            },
            icon: AppIcons.download,
            label: 'Download .${fetched.extension}',
            variant: ButtonVariant.secondary,
            height: 44,
          ),
        ),
        Expanded(
          child: AppButton(
            onPressed: () {
              ref.read(syncProvider.notifier).useFetched(fetched);
              Navigator.of(context)
                ..pop()
                ..pop();
            },
            icon: AppIcons.check,
            label: 'Use these',
            height: 44,
          ),
        ),
      ],
    );
  }
}
