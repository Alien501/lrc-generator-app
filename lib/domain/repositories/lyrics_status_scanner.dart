import '../entities/lyrics_status.dart';
import '../entities/song.dart';

/// Works out lyrics statuses in bulk, away from the UI.
abstract interface class LyricsStatusScanner {
  /// For each path, the modified time of the newest lyrics file next to it, or 0.
  Future<Map<String, int>> lyricsFileStamps(List<String> paths);

  /// One status per song, in the same order.
  Future<List<LyricsStatus>> statuses(List<Song> songs);
}
