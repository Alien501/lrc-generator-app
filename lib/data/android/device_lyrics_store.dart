import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/timing_detection.dart';
import '../../domain/repositories/lyrics_store.dart';
import 'media_channel.dart';

class DeviceLyricsStore implements LyricsStore {
  DeviceLyricsStore(this._channel);

  final MediaChannel _channel;

  @override
  Future<StoredLyrics> find(Song song) async {
    final file = await _newestLyricsFile(song);
    if (file != null) {
      final text = await file.readAsString();
      final source = p.extension(file.path).toLowerCase() == '.ttml' ? LyricsSource.ttmlFile : LyricsSource.lrcFile;
      return StoredLyrics(text: text, source: source, timing: _timingOf(text));
    }

    final tagged = await _readTag(song);
    if (tagged != null && tagged.trim().isNotEmpty) {
      return StoredLyrics(text: tagged, source: LyricsSource.tags, timing: _timingOf(tagged));
    }

    return StoredLyrics.missing;
  }

  /// Some files have tags jaudiotagger cannot read; for the library that just means "no lyrics".
  Future<String?> _readTag(Song song) async {
    try {
      return await _channel.readLyricsTag(song.path);
    } on Exception {
      return null;
    }
  }

  @override
  Future<String> saveBesideSong(Song song, String content, {required String extension}) async {
    final file = await _existing(song, extension) ?? File('${p.withoutExtension(song.path)}.$extension');
    await file.writeAsString(content);
    return file.path;
  }

  @override
  Future<void> embedInTags(Song song, String lrc) => _channel.writeLyricsTag(song.path, lrc);

  @override
  Future<bool> saveAs(Song song, String content, {required String extension}) async {
    final saved = await FilePicker.saveFile(
      fileName: '${song.fileName}.$extension',
      bytes: utf8.encode(content),
      dialogTitle: 'Save lyrics',
    );
    return saved != null;
  }

  @override
  Future<void> share(Song song, String content, {required String extension}) async {
    final file = File(p.join((await getTemporaryDirectory()).path, '${song.fileName}.$extension'));
    await file.writeAsString(content);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], title: '${song.title}.$extension'));
  }

  /// When both an `.lrc` and a `.ttml` sit next to the song, the one saved last wins.
  Future<File?> _newestLyricsFile(Song song) async {
    final files = [
      for (final extension in ['lrc', 'ttml']) await _existing(song, extension),
    ].whereType<File>().toList();
    if (files.isEmpty) return null;
    final modified = {for (final f in files) f: await f.lastModified()};
    return files.reduce((a, b) => modified[a]!.isAfter(modified[b]!) ? a : b);
  }

  Future<File?> _existing(Song song, String extension) async {
    final base = p.withoutExtension(song.path);
    for (final candidate in ['$base.$extension', '$base.${extension.toUpperCase()}']) {
      final file = File(candidate);
      if (await file.exists()) return file;
    }
    return null;
  }

  LyricsTiming _timingOf(String text) => detectTiming(text);
}
