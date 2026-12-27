import '../entities/lyrics_result.dart';
import '../entities/song.dart';
import '../search/result_ranking.dart';

/// What is known about a song from its tags or, failing that, its file name.
class SongFacts {
  const SongFacts({required this.title, required this.artist, this.album = '', this.duration = 0});

  factory SongFacts.of(Song song) {
    final duration = song.duration.inMilliseconds / 1000;
    final artist = song.artist.trim();
    if (artist.isNotEmpty && artist != Song.unknownArtist) {
      return SongFacts(title: song.title, artist: artist, album: song.album, duration: duration);
    }
    // Without tags the library uses the file name as the title.
    final named = factsFromName(song.title);
    return SongFacts(title: named.title, artist: named.artist, album: song.album, duration: duration);
  }

  final String title;
  final String artist;
  final String album;

  /// Seconds; 0 when unknown.
  final double duration;

  /// What to search for: the bare title and the first artist.
  String get query =>
      '${bareTitle(title)} ${artist.split(RegExp(r'[,;&/]|\bfeat\b', caseSensitive: false)).first}'.trim();
}

/// Reads "Artist - Title" and "03. Title", as untagged files are often named.
({String title, String artist}) factsFromName(String name) {
  final clean = name
      .replaceFirst(RegExp(r'\.(mp3|flac|m4a|aac|ogg|opus|wav|wma)$', caseSensitive: false), '')
      .replaceAll('_', ' ')
      // Track numbers, but not the 99 of "99 Lanterns".
      .replaceFirst(RegExp(r'^(\d{1,3}\s*[.)-]\s*|0\d\s+)(?=\S)'), '')
      .trim();
  final parts = clean.split(RegExp(r'\s+-\s+'));
  return parts.length > 1
      ? (artist: parts.first.trim(), title: parts.skip(1).join(' - ').trim())
      : (artist: '', title: clean);
}

/// "Song (Live)" and "Song" share a title once brackets are dropped, but not their timing.
const _versions = {'live', 'remix', 'acoustic', 'instrumental', 'karaoke', 'cover', 'sped', 'slowed', 'demo'};
const _notNames = {'the', 'and', 'feat'};

/// Safe to save without asking: the same title, version and artist, and the same length.
bool isSure(SongFacts song, LyricsResult result) =>
    _sameTitle(song.title, result.title) &&
    _versionOf(song.title) == _versionOf(result.title) &&
    _sharesArtist(song.artist, result.artist) &&
    result.matchesLength(song.duration);

/// Best first. `sure` can be saved as they are; `possible` are worth showing to the user.
({List<LyricsResult> sure, List<LyricsResult> possible}) matchesFor(SongFacts song, Iterable<LyricsResult> results) {
  final order = ranked(results, song.duration, query: song.query);
  return (
    sure: order.where((r) => r.timing != ResultTiming.plain && isSure(song, r)).toList(),
    possible: order.where((r) => relevance(r, song.query) >= 0.5).take(5).toList(),
  );
}

bool _sameTitle(String a, String b) {
  String key(String title) => plainWords(bareTitle(title)).join(' ');
  return key(a).isNotEmpty && key(a) == key(b);
}

String _versionOf(String title) => plainWords(title).toSet().intersection(_versions).join(' ');

bool _sharesArtist(String a, String b) {
  Set<String> names(String artist) => plainWords(artist).where((w) => w.length > 1).toSet().difference(_notNames);
  return names(a).intersection(names(b)).isNotEmpty;
}
