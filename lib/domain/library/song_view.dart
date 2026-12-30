import '../entities/lyrics_status.dart';
import '../entities/song.dart';

enum SongSort {
  added('Recently added'),
  title('Title'),
  artist('Artist'),
  length('Length');

  const SongSort(this.label);

  final String label;
}

enum LyricsFilter {
  any('Any'),
  synced('Synced'),
  plain('Not synced'),
  none('No lyrics');

  const LyricsFilter(this.label);

  final String label;

  bool matches(LyricsStatus status) => switch (this) {
    any => true,
    synced => status.timing == LyricsTiming.synced,
    plain => status.timing == LyricsTiming.plain,
    none => !status.exists,
  };
}

enum LyricsPlace {
  any('Anywhere'),
  file('Lyrics file'),
  tags('In tags');

  const LyricsPlace(this.label);

  final String label;

  bool matches(LyricsStatus status) => switch (this) {
    any => true,
    file => status.source.isFile,
    tags => status.source == LyricsSource.tags,
  };
}

enum AddedWithin {
  any('Any time', null),
  week('Past week', Duration(days: 7)),
  month('Past month', Duration(days: 30)),
  year('Past year', Duration(days: 365));

  const AddedWithin(this.label, this.span);

  final String label;
  final Duration? span;
}

/// How the library is ordered and narrowed down.
class SongView {
  const SongView({
    this.sort = SongSort.added,
    this.lyrics = LyricsFilter.any,
    this.place = LyricsPlace.any,
    this.added = AddedWithin.any,
  });

  final SongSort sort;
  final LyricsFilter lyrics;
  final LyricsPlace place;
  final AddedWithin added;

  /// How many filters narrow the list; sorting does not count.
  int get filterCount =>
      [lyrics != LyricsFilter.any, place != LyricsPlace.any, added != AddedWithin.any].where((on) => on).length;

  SongView copyWith({SongSort? sort, LyricsFilter? lyrics, LyricsPlace? place, AddedWithin? added}) => SongView(
    sort: sort ?? this.sort,
    lyrics: lyrics ?? this.lyrics,
    place: place ?? this.place,
    added: added ?? this.added,
  );

  /// Songs whose lyrics are still being checked ([statusOf] gives null) only show while no lyrics filter is on.
  List<Song> apply(
    Iterable<Song> songs,
    LyricsStatus? Function(Song) statusOf, {
    String query = '',
    required DateTime now,
  }) {
    final words = query.trim().toLowerCase();
    final since = added.span == null ? null : now.subtract(added.span!);
    final shown = [
      for (final song in songs)
        if (_matchesQuery(song, words) &&
            (since == null || (song.added?.isAfter(since) ?? false)) &&
            _matchesLyrics(statusOf(song)))
          song,
    ];
    return shown..sort(_compare);
  }

  bool _matchesQuery(Song song, String words) =>
      words.isEmpty ||
      song.title.toLowerCase().contains(words) ||
      song.artist.toLowerCase().contains(words) ||
      song.album.toLowerCase().contains(words);

  bool _matchesLyrics(LyricsStatus? status) {
    if (lyrics == LyricsFilter.any && place == LyricsPlace.any) return true;
    return status != null && lyrics.matches(status) && place.matches(status);
  }

  int _compare(Song a, Song b) {
    int byTitle() => a.title.toLowerCase().compareTo(b.title.toLowerCase());
    final first = switch (sort) {
      SongSort.added => _newestFirst(a.added, b.added),
      SongSort.title => 0,
      SongSort.artist => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()),
      SongSort.length => a.duration.compareTo(b.duration),
    };
    return first != 0 ? first : byTitle();
  }

  static int _newestFirst(DateTime? a, DateTime? b) => switch ((a, b)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final a?, final b?) => b.compareTo(a),
  };
}
