import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_motion.dart';
import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_badge.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/segmented.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/time_format.dart';
import '../../domain/search/result_ranking.dart';
import '../player/player_controller.dart';
import 'fetch_controller.dart';
import 'fetched_preview_sheet.dart';

/// Searches LRC.RED, Unison and LRCLIB at once for lyrics to download or start from.
class FetchSheet extends ConsumerStatefulWidget {
  const FetchSheet({super.key, required this.song});

  final Song song;

  static Future<void> show(BuildContext context, Song song) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FetchSheet(song: song),
  );

  @override
  ConsumerState<FetchSheet> createState() => _FetchSheetState();
}

class _FetchSheetState extends ConsumerState<FetchSheet> {
  late final _query = TextEditingController(text: '${widget.song.title} ${widget.song.artist}'.trim());
  LyricsProvider? _only;

  @override
  void initState() {
    super.initState();
    Future.microtask(_search);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search() => ref.read(fetchProvider.notifier).search(_query.text);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fetchProvider);
    final duration = ref.watch(playerProvider.select((s) => s.duration));
    final shown = {
      for (final entry in state.results.entries)
        if (_only == null || entry.key == _only) entry.key: entry.value,
    };
    final results = ranked(shown.values.expand((v) => v.value ?? const <LyricsResult>[]), duration, query: state.query);
    final loading = shown.values.any((v) => v.isLoading);
    final problems = [
      for (final MapEntry(key: provider, value: value) in shown.entries)
        if (value.hasError) '${provider.label}: ${value.error}',
    ];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Fetch lyrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: TextField(
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: const InputDecoration(hintText: 'Song and artist'),
                  ),
                ),
                AppButton.icon(onPressed: _search, icon: AppIcons.search, variant: ButtonVariant.primary),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Segmented<LyricsProvider?>(
              values: const [null, ...LyricsProvider.values],
              selected: _only,
              labelOf: (p) => p?.label ?? 'All',
              onSelected: (p) => setState(() => _only = p),
              expand: true,
            ),
          ),
          // Always one line tall, so the results never jump when a search starts or a source fails.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              loading ? 'Searching…' : problems.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: loading ? context.colors.mutedForeground : context.colors.destructive,
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty && !loading
                ? _Empty(query: state.query)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, i) => _ResultTile(
                      result: results[i],
                      songDuration: duration,
                      onTap: () => FetchedPreviewSheet.show(context, widget.song, results[i]),
                    ),
                  ),
          ),
          if (state.query.isNotEmpty) SafeArea(top: false, child: _WebSearch(query: state.query)),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result, required this.songDuration, required this.onTap});

  final LyricsResult result;
  final double songDuration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final matches = result.matchesLength(songDuration);
    final details = [
      result.artist,
      if (result.album.isNotEmpty) result.album,
      if (result.duration != null) formatClock(result.duration!),
    ].join(' · ');

    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    result.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                  ),
                  if (matches)
                    Text(
                      'Same length as your song',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.colors.success),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 4,
              children: [
                AppBadge(label: result.provider.label, color: context.colors.primary),
                if (result.timing != ResultTiming.unknown)
                  AppBadge(
                    label: result.timing.label,
                    color: result.timing == ResultTiming.plain ? context.colors.warning : context.colors.success,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(
      query.isEmpty ? 'Search by song and artist.' : 'Nothing found for "$query".',
      textAlign: TextAlign.center,
      style: TextStyle(color: context.colors.mutedForeground),
    ),
  );
}

/// For songs the providers do not have: look them up on the web, then paste the lyrics in.
class _WebSearch extends StatelessWidget {
  const _WebSearch({required this.query});

  final String query;

  static final _sites = <(String, Uri Function(String))>[
    ('Google', (q) => Uri.https('www.google.com', '/search', {'q': '$q lyrics'})),
    ('Genius', (q) => Uri.https('genius.com', '/search', {'q': q})),
    ('Musixmatch', (q) => Uri.https('www.musixmatch.com', '/search', {'query': q})),
  ];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          'Not here? Search the web, then paste the lyrics in:',
          style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (name, url) in _sites)
              AppButton(
                onPressed: () => launchUrl(url(query), mode: LaunchMode.externalApplication),
                icon: AppIcons.globe,
                label: name,
                variant: ButtonVariant.outline,
                height: 32,
              ),
          ],
        ),
      ],
    ),
  );
}
