import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/song.dart';
import '../batch_controller.dart';
import 'batch_footer.dart';
import 'batch_preview_sheet.dart';
import 'batch_song_tile.dart';
import 'review_card.dart';

/// Second step: how it is going, the songs that need a decision, then every other song.
class BatchProgress extends ConsumerWidget {
  const BatchProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(batchProvider);
    final batch = ref.read(batchProvider.notifier);
    final review = [
      for (final song in state.songs)
        if (state.statusOf(song) case NeedsReview(:final options)) (song: song, options: options),
    ];
    final rest = [
      for (final song in state.songs)
        if (state.statusOf(song) is! NeedsReview) song,
    ];
    final waiting = state.count<Waiting>();

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(12),
                sliver: SliverToBoxAdapter(child: _Summary(state: state)),
              ),
              if (review.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  sliver: SliverList.separated(
                    itemCount: review.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => i == 0
                        ? const Text(
                            'Is this the right song?',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                          )
                        : ReviewCard(
                            key: ValueKey(review[i - 1].song.path),
                            song: review[i - 1].song,
                            options: review[i - 1].options,
                          ),
                  ),
                ),
              DecoratedSliver(
                decoration: BoxDecoration(color: context.colors.card),
                sliver: SliverList.separated(
                  itemCount: rest.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, i) => _ResultTile(song: rest[i], status: state.statusOf(rest[i])),
                ),
              ),
            ],
          ),
        ),
        BatchFooter(
          children: [
            Row(
              spacing: 8,
              children: [
                for (final (label, onTap, main) in [
                  if (state.phase == BatchPhase.running) ('Pause', batch.pause, false),
                  if (state.phase == BatchPhase.paused) ('Carry on', batch.resume, true),
                  if (state.phase != BatchPhase.done) ('Stop', batch.stop, false),
                  if (state.phase == BatchPhase.done) ...[
                    if (waiting > 0) ('Carry on with $waiting', batch.resume, false),
                    if (state.count<Failed>() > 0) ('Try failed again', batch.retryFailed, false),
                    ('New batch', batch.reset, true),
                  ],
                ])
                  Expanded(
                    child: AppButton(
                      onPressed: onTap,
                      label: label,
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      variant: main ? ButtonVariant.primary : ButtonVariant.secondary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final BatchState state;

  @override
  Widget build(BuildContext context) {
    final total = state.songs.length;
    final done = total - state.count<Waiting>() - state.count<Working>();
    final saved = state.count<Saved>();
    final others = [
      (state.count<NeedsReview>(), 'to review'),
      (state.count<NotFound>(), 'not found'),
      (state.count<Failed>(), 'failed'),
      (state.count<Skipped>(), 'skipped'),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  ['$saved saved', for (final (n, label) in others) if (n > 0) '$n $label'].join(' · '),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '$done / $total',
                style: TextStyle(fontSize: 12, fontFamily: AppFonts.mono, color: context.colors.mutedForeground),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 6,
              backgroundColor: context.colors.border,
            ),
          ),
          if (state.notice ?? (state.phase == BatchPhase.running ? 'Keep the app open while this runs.' : null)
              case final note?)
            Text(note, style: TextStyle(fontSize: 12, color: context.colors.mutedForeground)),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.song, required this.status});

  final Song song;
  final BatchStatus status;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    final (icon, color, details) = switch (status) {
      Waiting() => (AppIcons.circle, muted, 'Waiting'),
      Working() => (null, muted, 'Searching…'),
      Saved(:final source) => (AppIcons.check, context.colors.success, source),
      NeedsReview() => (AppIcons.search, muted, 'To review'),
      NotFound() => (AppIcons.close, muted, 'Not found'),
      Skipped() => (AppIcons.close, muted, 'Skipped'),
      Failed(:final message) => (AppIcons.warning, context.colors.destructive, message),
    };

    return BatchSongTile(
      song: song,
      leading: icon == null
          ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : AppIcon(icon, color: color),
      details: details,
      trailing: status is Saved
          ? AppButton.icon(
              onPressed: () => BatchPreviewSheet.showSaved(context, song),
              icon: AppIcons.preview,
              variant: ButtonVariant.ghost,
              tooltip: 'Preview lyrics',
            )
          : null,
    );
  }
}
