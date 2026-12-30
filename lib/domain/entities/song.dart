import 'package:path/path.dart' as p;

class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.path,
    required this.duration,
    this.isCopy = false,
    this.version = '',
    this.added,
  });

  /// A song opened from a file rather than the library. When the app only received a copy
  /// ([isCopy]), lyrics cannot go next to the original or into its tags; the user picks where.
  factory Song.fromFile({required String path, required String title, required bool isCopy}) =>
      Song(id: -1, title: title, artist: '', album: '', path: path, duration: Duration.zero, isCopy: isCopy);

  /// What the library calls an artist it does not know.
  static const unknownArtist = 'Unknown artist';

  final int id;
  final String title;
  final String artist;
  final String album;
  final String path;
  final Duration duration;
  final bool isCopy;

  /// Changes whenever the audio file changes (its modified time and size), so cached facts about it can be trusted.
  final String version;

  /// When the song arrived on the device, if known.
  final DateTime? added;

  String get fileName => p.basenameWithoutExtension(path);

  /// Stays the same each time this song is opened, even when it arrives as a fresh copy.
  String get identity => isCopy ? 'copy:${p.basename(path)}' : path;

  @override
  bool operator ==(Object other) => other is Song && other.id == id && other.path == path;

  @override
  int get hashCode => Object.hash(id, path);
}
