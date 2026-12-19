import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/lyrics_status_scanner.dart';
import 'media_channel.dart';

/// Runs the checks in `MediaBridge.kt` on a background thread there.
class AndroidLyricsStatusScanner implements LyricsStatusScanner {
  AndroidLyricsStatusScanner(this._channel);

  final MediaChannel _channel;

  @override
  Future<Map<String, int>> lyricsFileStamps(List<String> paths) async {
    final stamps = await _channel.lyricsFileStamps(paths);
    return {for (var i = 0; i < paths.length; i++) paths[i]: stamps[i]};
  }

  @override
  Future<List<LyricsStatus>> statuses(List<Song> songs) async {
    final rows = await _channel.lyricsStatuses([for (final song in songs) song.path]);
    return [
      for (final row in rows)
        LyricsStatus(LyricsSource.values.byName(row['source']!), LyricsTiming.values.byName(row['timing']!)),
    ];
  }
}
