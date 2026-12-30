import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../../domain/library/library_index.dart';
import '../../domain/repositories/library_cache.dart';

/// The index as one JSON file in the app's private storage, read and written off the UI thread.
class FileLibraryCache implements LibraryCache {
  static const _version = 1;

  Future<File> _file() async => File(p.join((await getApplicationSupportDirectory()).path, 'library_index.json'));

  @override
  Future<List<IndexedSong>> load() async {
    final file = await _file();
    if (!await file.exists()) return const [];
    final text = await file.readAsString();
    return Isolate.run(() => decode(text));
  }

  @override
  Future<void> save(List<IndexedSong> songs) async {
    final text = await Isolate.run(() => encode(songs));
    final file = await _file();
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }

  static String encode(List<IndexedSong> songs) => jsonEncode({
    'version': _version,
    'songs': [
      for (final e in songs)
        {
          'id': e.song.id,
          'title': e.song.title,
          'artist': e.song.artist,
          'album': e.song.album,
          'path': e.song.path,
          'ms': e.song.duration.inMilliseconds,
          'v': e.song.version,
          if (e.song.added case final added?) 'a': added.millisecondsSinceEpoch,
          'lf': e.lyricsFileStamp,
          's': e.status.source.name,
          't': e.status.timing.name,
        },
    ],
  });

  /// An unreadable or older index is treated as empty; the library is then indexed afresh.
  static List<IndexedSong> decode(String text) {
    try {
      final json = jsonDecode(text) as Map<String, Object?>;
      if (json['version'] != _version) return const [];
      return [
        for (final e in (json['songs']! as List).cast<Map<String, Object?>>())
          IndexedSong(
            song: Song(
              id: e['id']! as int,
              title: e['title']! as String,
              artist: e['artist']! as String,
              album: e['album']! as String,
              path: e['path']! as String,
              duration: Duration(milliseconds: e['ms']! as int),
              version: e['v']! as String,
              added: switch (e['a']) {
                final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
                _ => null,
              },
            ),
            lyricsFileStamp: e['lf']! as int,
            status: LyricsStatus(
              LyricsSource.values.byName(e['s']! as String),
              LyricsTiming.values.byName(e['t']! as String),
            ),
          ),
      ];
    } on Object {
      return const [];
    }
  }
}
