import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/entities/song.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import 'fetch_controller.dart';
import '../common/credit_line.dart';
import '../common/lyrics_view.dart';

/// One result's lyrics, before deciding: start from them, or download them as they are.
class FetchedPreviewSheet extends ConsumerWidget {
  const FetchedPreviewSheet({super.key, required this.song, required this.result});

  final Song song;
  final LyricsResult result;

  static Future<void> show(BuildContext context, Song song, LyricsResult result) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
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
                AsyncData(:final value) => LyricsView(content: value.content),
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
