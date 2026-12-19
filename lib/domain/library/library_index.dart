import '../entities/lyrics_status.dart';
import '../entities/song.dart';

/// A song as last seen, with the lyrics status found for it then.
class IndexedSong {
  const IndexedSong({required this.song, required this.lyricsFileStamp, required this.status});

  final Song song;

  /// Modified time of the newest `.lrc`/`.ttml` next to the song, or 0 when there is none.
  final int lyricsFileStamp;
  final LyricsStatus status;
}

class RefreshPlan {
  const RefreshPlan({required this.unchanged, required this.toCheck});

  /// Songs whose cached status still holds.
  final List<IndexedSong> unchanged;

  /// New songs, and songs whose audio or lyrics file changed since they were indexed.
  final List<Song> toCheck;
}

/// Compares the library now with the index from last time. A status is reused only when neither the
/// audio file (which holds the lyrics tag) nor the lyrics file next to it has changed.
RefreshPlan planRefresh({
  required List<Song> current,
  required List<IndexedSong> cached,
  required Map<String, int> lyricsFileStamps,
}) {
  final byPath = {for (final entry in cached) entry.song.path: entry};
  final unchanged = <IndexedSong>[];
  final toCheck = <Song>[];

  for (final song in current) {
    final known = byPath[song.path];
    final stamp = lyricsFileStamps[song.path] ?? 0;
    if (known != null && known.song.version == song.version && known.lyricsFileStamp == stamp) {
      unchanged.add(IndexedSong(song: song, lyricsFileStamp: stamp, status: known.status));
    } else {
      toCheck.add(song);
    }
  }
  return RefreshPlan(unchanged: unchanged, toCheck: toCheck);
}
