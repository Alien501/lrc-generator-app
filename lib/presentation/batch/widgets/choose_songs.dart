import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/toggle_chips.dart';
import '../../../domain/batch/batch_output.dart';
import '../../../domain/entities/lyrics_status.dart';
import '../../../domain/entities/song.dart';
import '../../library/library_controller.dart';
import '../../library/widgets/lyrics_status_badge.dart';
import '../batch_controller.dart';
import 'batch_footer.dart';
import 'batch_song_tile.dart';

/// First step: which songs, where the lyrics go, and in what format.
/// Songs without lyrics start out selected, so nothing is replaced unless the user asks for it.
class ChooseSongs extends ConsumerStatefulWidget {
  const ChooseSongs({super.key});

  @override
  ConsumerState<ChooseSongs> createState() => _ChooseSongsState();
}

/// Which songs the list shows.
enum _Filter {
  withoutLyrics('Without lyrics'),
  notSynced('Not synced'),
  all('All songs');

  const _Filter(this.label);

  final String label;

  /// [timing] is null while a song is still being checked; until then it only shows under "All songs".
  bool matches(LyricsTiming? timing) => switch (this) {
    withoutLyrics => timing == LyricsTiming.none,
    notSynced => timing == LyricsTiming.none || timing == LyricsTiming.plain,
    all => true,
  };
}

class _ChooseSongsState extends ConsumerState<ChooseSongs> {
  final _selected = <Song>{};
  _Filter _filter = _Filter.withoutLyrics;
  String _query = '';

  Songs? get _library => switch (ref.read(libraryProvider).value) {
    final Songs songs => songs,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _selectFor(_filter);
  }

  /// Every song a filter is about starts out selected. "All songs" is about none in particular,
  /// so there it is still only those without lyrics.
  void _selectFor(_Filter filter) {
    final library = _library;
    if (library == null) return;
    final wanted = filter == _Filter.all ? _Filter.withoutLyrics : filter;
    _selected
      ..clear()
      ..addAll(library.all.where((s) => wanted.matches(library.statusOf(s)?.timing)));
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider).value;
    if (library is! Songs || library.all.isEmpty) {
      return Center(
        child: Text('No songs to look up.', style: TextStyle(color: context.colors.mutedForeground)),
      );
    }
    final batch = ref.read(batchProvider.notifier);
    final state = ref.watch(batchProvider);
    final query = _query.trim().toLowerCase();
    final listed = [
      for (final s in library.all)
        if (_filter.matches(library.statusOf(s)?.timing)) s,
    ];
    final shown = [
      for (final s in listed)
        if (s.title.toLowerCase().contains(query) ||
            s.artist.toLowerCase().contains(query) ||
            s.album.toLowerCase().contains(query))
          s,
    ];
    final chosen = listed.where(_selected.contains).toList();
    final replacing = chosen.where((s) => library.statusOf(s)?.exists ?? false).length;

    final allSelected = shown.isNotEmpty && shown.every(_selected.contains);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: TextField(
            onChanged: (q) => setState(() => _query = q),
            decoration: const InputDecoration(hintText: 'Filter by song, artist or album'),
          ),
        ),
        ToggleChips(
          values: _Filter.values,
          selected: _filter,
          labelOf: (f) => f.label,
          onSelected: (f) => setState(() {
            _filter = f;
            _selectFor(f);
          }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${chosen.length} of ${listed.length} selected',
                  style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                ),
              ),
              AppButton(
                onPressed: shown.isEmpty
                    ? null
                    : () => setState(() => allSelected ? _selected.removeAll(shown) : _selected.addAll(shown)),
                label: allSelected ? 'Clear' : 'Select all',
                variant: ButtonVariant.ghost,
                height: 32,
              ),
            ],
          ),
        ),
        Expanded(
          child: Material(
            color: context.colors.card,
            child: shown.isEmpty
                ? Center(
                    child: Text('No songs here.', style: TextStyle(color: context.colors.mutedForeground)),
                  )
                : ListView.separated(
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, i) {
                      final song = shown[i];
                      final selected = _selected.contains(song);
                      return Semantics(
                        checked: selected,
                        child: BatchSongTile(
                          song: song,
                          leading: AppIcon(
                            selected ? AppIcons.check : AppIcons.circle,
                            size: 22,
                            color: selected ? context.colors.primary : context.colors.mutedForeground,
                          ),
                          details: song.artist,
                          trailing: LyricsStatusBadge(song: song),
                          onTap: () => setState(() => selected ? _selected.remove(song) : _selected.add(song)),
                        ),
                      );
                    },
                  ),
          ),
        ),
        BatchFooter(
          children: [
            ToggleChips(
              values: BatchDestination.values,
              selected: state.destination,
              labelOf: (d) => d.label,
              padding: EdgeInsets.zero,
              onSelected: batch.setDestination,
            ),
            ToggleChips(
              values: [
                for (final format in BatchFormat.values)
                  if (format != BatchFormat.ttml || state.destination == BatchDestination.file) format,
              ],
              selected: state.format,
              labelOf: (f) => f.label,
              padding: EdgeInsets.zero,
              onSelected: batch.setFormat,
            ),
            Text(
              state.format.about,
              style: TextStyle(fontSize: 12, height: 1.35, color: context.colors.mutedForeground),
            ),
            AppButton(
              onPressed: chosen.isEmpty ? null : () => batch.start(chosen),
              label: 'Find lyrics for ${chosen.length} ${chosen.length == 1 ? 'song' : 'songs'}',
              height: 48,
            ),
            if (replacing > 0)
              Text(
                '$replacing already ${replacing == 1 ? 'has' : 'have'} lyrics, which may be replaced.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: context.colors.warning),
              ),
          ],
        ),
      ],
    );
  }
}
