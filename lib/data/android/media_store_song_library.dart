import '../../domain/entities/song.dart';
import '../../domain/repositories/song_library.dart';
import 'media_channel.dart';

class MediaStoreSongLibrary implements SongLibrary {
  MediaStoreSongLibrary(this._channel);

  final MediaChannel _channel;

  @override
  Future<List<Song>> songs() async {
    final rows = await _channel.querySongs();
    return [
      for (final row in rows)
        if (row['path'] case final String path)
          Song(
            id: row['id'] as int,
            title: _text(row['title']) ?? path.split('/').last,
            artist: _text(row['artist']) ?? Song.unknownArtist,
            album: _text(row['album']) ?? '',
            path: path,
            duration: Duration(milliseconds: row['durationMs'] as int? ?? 0),
            version: row['version'] as String? ?? '',
            added: _date(row['addedSeconds']),
          ),
    ];
  }

  DateTime? _date(Object? seconds) =>
      seconds is int && seconds > 0 ? DateTime.fromMillisecondsSinceEpoch(seconds * 1000) : null;

  /// MediaStore reports missing tags as null or `<unknown>`.
  String? _text(Object? value) => value is String && value.isNotEmpty && value != '<unknown>' ? value : null;
}
