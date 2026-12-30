import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/lyrics_credit.dart';
import '../../../domain/entities/lyrics_result.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/formats/parsed_lyrics.dart';
import '../../fetch/fetch_controller.dart';
import '../../common/credit_line.dart';
import '../../common/lyrics_view.dart';
import '../../providers.dart';

/// Lyrics in full, from the batch list: one of the results to choose from, or what was saved.
class BatchPreviewSheet extends ConsumerWidget {
  const BatchPreviewSheet._({
    required this.title,
    required this.artist,
    required this.content,
    this.credit,
    this.onUse,
  });

  final String title;
  final String artist;
  final LyricsCredit? credit;
  final AsyncValue<String> Function(WidgetRef ref) content;
  final VoidCallback? onUse;

  /// [onUse] is left out when the lyrics cannot be saved.
  static Future<void> showResult(BuildContext context, LyricsResult result, {VoidCallback? onUse}) => _show(
    context,
    BatchPreviewSheet._(
      title: result.title,
      artist: result.artist,
      credit: result.credit,
      content: (ref) => ref.watch(fetchedLyricsProvider(result)).whenData((lyrics) => lyrics.content),
      onUse: onUse,
    ),
  );

  static Future<void> showSaved(BuildContext context, Song song) => _show(
    context,
    BatchPreviewSheet._(
      title: song.title,
      artist: song.artist,
      content: (ref) => ref.watch(storedLyricsProvider(song)).whenData((stored) => stored.text),
    ),
  );

  static Future<void> _show(BuildContext context, BatchPreviewSheet sheet) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => sheet,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lyrics = content(ref);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              Text(artist, style: TextStyle(fontSize: 13, color: context.colors.mutedForeground)),
              if (credit case final credit?) CreditLine(credit: credit),
              Expanded(
                child: switch (lyrics) {
                  AsyncData(:final value) => LyricsView(content: value),
                  AsyncError(:final error) => Center(
                    child: Text('$error', style: TextStyle(color: context.colors.destructive)),
                  ),
                  _ => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                },
              ),
              // Only once they are here is it certain that they have timing, which saving needs.
              if (onUse case final onUse? when parseLyrics(lyrics.value ?? '').isSynced)
                AppButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onUse();
                  },
                  label: 'Use these lyrics',
                  height: 44,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
