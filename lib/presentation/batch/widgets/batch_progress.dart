import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/song.dart';
import '../batch_controller.dart';
import 'batch_footer.dart';
import 'batch_preview_sheet.dart';
import 'batch_song_tile.dart';
import 'review_card.dart';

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

    void done() {
      batch.reset();
      Navigator.of(context).maybePop();
    }

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                sliver: SliverToBoxAdapter(child: _Summary(state: state)),
              ),
              if (review.isNotEmpty) ...[
                const _Heading('Pick the right lyrics'),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                  sliver: SliverList.separated(
                    itemCount: review.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => ReviewCard(
                      key: ValueKey(review[i].song.path),
                      song: review[i].song,
                      options: review[i].options,
                    ),
                  ),
                ),
              ],
              if (rest.isNotEmpty) const _Heading('Songs'),
              SliverList.builder(
                itemCount: rest.length,
                itemBuilder: (context, i) => _ResultTile(song: rest[i], status: state.statusOf(rest[i])),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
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
                    ('Done', done, true),
                  ],
                ])
                  Expanded(
                    child: AppButton(
                      onPressed: onTap,
                      label: label,
                      height: 48,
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

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
    sliver: SliverToBoxAdapter(
      child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final BatchState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = state.songs.length;
    final done = total - state.count<Waiting>() - state.count<Working>();
    final title = switch (state.phase) {
      BatchPhase.running => 'Finding lyrics',
      BatchPhase.paused => 'Paused',
      _ => 'Finished',
    };
    final counts = [
      (state.count<Saved>(), 'saved'),
      (state.count<NeedsReview>(), 'to review'),
      (state.count<NotFound>(), 'not found'),
      (state.count<Failed>(), 'failed'),
      (state.count<Skipped>(), 'skipped'),
    ];
    final note = state.notice ?? (state.phase == BatchPhase.running ? 'Keep the app open while this runs.' : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.8),
              ),
            ),
            Text(
              '$done / $total',
              style: TextStyle(fontSize: 15, fontFamily: AppFonts.mono, color: colors.mutedForeground),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : done / total),
            duration: AppMotion.standard,
            curve: Curves.linear,
            builder: (context, value, _) => LinearProgressIndicator(value: value, minHeight: 6),
          ),
        ),
        Text(
          [
            for (final (n, label) in counts)
              if (n > 0 || label == 'saved') '$n $label',
          ].join(' · '),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        if (note != null) Text(note, style: TextStyle(fontSize: 13, color: colors.mutedForeground)),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.song, required this.status});

  final Song song;
  final BatchStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, color, details) = switch (status) {
      Waiting() => (AppIcons.circle, colors.faded, 'Waiting'),
      Working() => (null, colors.mutedForeground, 'Searching…'),
      Saved(:final source) => (AppIcons.check, colors.success, source),
      NeedsReview() => (AppIcons.search, colors.mutedForeground, 'To review'),
      NotFound() => (AppIcons.close, colors.faded, 'Not found'),
      Skipped() => (AppIcons.close, colors.faded, 'Skipped'),
      Failed(:final message) => (AppIcons.warning, colors.destructive, message),
    };

    return BatchSongTile(
      song: song,
      leading: AnimatedSwitcher(
        duration: AppMotion.toggle,
        child: KeyedSubtree(
          key: ValueKey(status.runtimeType),
          child: icon == null
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : AppIcon(icon, color: color),
        ),
      ),
      details: details,
      trailing: status is Saved
          ? AppButton.icon(
              onPressed: () => BatchPreviewSheet.showSaved(context, song),
              icon: AppIcons.preview,
              tooltip: 'Preview lyrics',
            )
          : null,
    );
  }
}
