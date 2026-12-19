import '../entities/lyrics_status.dart';
import '../entities/song.dart';

abstract interface class LyricsStore {
  /// Looks for a lyrics file next to the song first (the newest `.lrc` or `.ttml`),
  /// then the lyrics tag inside it.
  Future<StoredLyrics> find(Song song);

  /// Writes `<song name>.<extension>` in the song's folder. Returns the file path.
  Future<String> saveBesideSong(Song song, String content, {required String extension});

  Future<void> embedInTags(Song song, String lrc);

  /// Lets the user choose where to save `<song name>.<extension>`. Returns false if they cancel.
  Future<bool> saveAs(Song song, String content, {required String extension});

  /// Writes the lyrics to a temporary `<song name>.<extension>` file and opens the share sheet.
  Future<void> share(Song song, String content, {required String extension});
}
