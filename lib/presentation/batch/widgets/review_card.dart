import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_badge.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/batch/song_match.dart';
import '../../../domain/entities/lyrics_result.dart';
import '../../../domain/entities/song.dart';
import '../../../domain/formats/time_format.dart';
import '../batch_controller.dart';
import 'batch_preview_sheet.dart';

/// A song the batch was not sure about, with what it found, for the user to decide.
class ReviewCard extends ConsumerStatefulWidget {
  const ReviewCard({super.key, required this.song, required this.options});

  final Song song;
  final List<LyricsResult> options;

  @override
  ConsumerState<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<ReviewCard> {
  late final _facts = SongFacts.of(widget.song);
  late final _query = TextEditingController(text: _facts.query);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  BatchController get _batch => ref.read(batchProvider.notifier);

  Future<void> _attempt(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await work();
    } on Exception catch (e) {
      error = '$e';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  void _search() {
    final query = _query.text.trim();
    if (query.isNotEmpty) _attempt(() => _batch.searchAgain(widget.song, query));
  }

  void _use(LyricsResult option) => _attempt(() => _batch.accept(widget.song, option));

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(fontSize: 12, color: context.colors.mutedForeground);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      _facts.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${_facts.artist.isEmpty ? Song.unknownArtist : _facts.artist} · ${formatClock(_facts.duration)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ],
                ),
              ),
              AppButton(onPressed: () => _batch.skip(widget.song), label: 'Skip', variant: ButtonVariant.ghost),
            ],
          ),
          for (final option in widget.options)
            _Option(
              option: option,
              songDuration: _facts.duration,
              onUse: _busy || option.timing == ResultTiming.plain ? null : () => _use(option),
            ),
          if (widget.options.isEmpty)
            Text('Nothing found. Try other words.', textAlign: TextAlign.center, style: muted),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(hintText: 'Song and artist', fillColor: context.colors.page),
                ),
              ),
              AppButton.icon(
                onPressed: _busy ? null : _search,
                icon: AppIcons.search,
                variant: ButtonVariant.primary,
                tooltip: 'Search again',
              ),
            ],
          ),
          if (_error case final error?) Text(error, style: TextStyle(fontSize: 12, color: context.colors.destructive)),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.option, required this.songDuration, required this.onUse});

  final LyricsResult option;
  final double songDuration;
  final VoidCallback? onUse;

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(fontSize: 12, color: context.colors.mutedForeground);

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(color: context.colors.page, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  option.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Text(option.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(label: option.provider.label, color: context.colors.mutedForeground),
                    if (option.timing != ResultTiming.unknown)
                      AppBadge(
                        label: option.timing.label,
                        color: option.timing == ResultTiming.plain ? context.colors.warning : context.colors.success,
                      ),
                    if (_length case final length?) Text(length, style: muted),
                  ],
                ),
              ],
            ),
          ),
          AppButton.icon(
            onPressed: () => BatchPreviewSheet.showResult(context, option, onUse: onUse),
            icon: AppIcons.preview,
            tooltip: 'Preview lyrics',
          ),
          AppButton(onPressed: onUse, label: 'Use', height: 36),
        ],
      ),
    );
  }

  /// A different length usually means a different recording, whose timing will not fit.
  String? get _length {
    if (option.duration == null || songDuration <= 0) return null;
    if (option.matchesLength(songDuration)) return 'Same length';
    final difference = (option.duration! - songDuration).round();
    return '${difference.abs()} s ${difference > 0 ? 'longer' : 'shorter'}';
  }
}
