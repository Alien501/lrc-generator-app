import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/song.dart';
import '../../domain/repositories/draft_store.dart';
import '../../domain/sync/sync_session.dart';
import 'draft_codec.dart';

/// One JSON file per song in the app's private storage.
class FileDraftStore implements DraftStore {
  Directory? _dir;

  Future<Directory> _drafts() async =>
      _dir ??= await Directory(p.join((await getApplicationSupportDirectory()).path, 'drafts')).create(recursive: true);

  Future<File> _fileFor(Song song) async => File(p.join((await _drafts()).path, '${_hash(song.identity)}.json'));

  @override
  Future<SyncSession?> load(Song song) async {
    final file = await _fileFor(song);
    if (!await file.exists()) return null;
    try {
      return DraftCodec.decode(jsonDecode(await file.readAsString()) as Map<String, Object?>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> save(Song song, SyncSession session) async {
    final file = await _fileFor(song);
    await file.writeAsString(jsonEncode(DraftCodec.encode(song.identity, session)));
  }

  @override
  Future<void> delete(Song song) async {
    final file = await _fileFor(song);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<Set<String>> identities() async {
    final ids = <String>{};
    await for (final entry in (await _drafts()).list()) {
      if (entry is! File || !entry.path.endsWith('.json')) continue;
      try {
        final json = jsonDecode(await entry.readAsString()) as Map<String, Object?>;
        ids.add(json['identity']! as String);
      } on FormatException {
        continue;
      }
    }
    return ids;
  }

  /// FNV-1a: a stable, file-name-safe stand-in for a long path.
  static String _hash(String text) {
    var hash = 0xcbf29ce484222325;
    for (final unit in utf8.encode(text)) {
      hash = (hash ^ unit) * 0x100000001b3;
    }
    return hash.toUnsigned(64).toRadixString(16);
  }
}
