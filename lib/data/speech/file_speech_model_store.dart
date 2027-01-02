import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/repositories/speech_model_store.dart';
import '../../domain/speech/speech_model.dart';

/// Models live in the app's private storage, unpacked, one file each.
class FileSpeechModelStore implements SpeechModelStore {
  FileSpeechModelStore({http.Client? client, Future<Directory> Function()? root})
    : _client = client ?? http.Client(),
      _root = root ?? getApplicationSupportDirectory;

  final http.Client _client;
  final Future<Directory> Function() _root;

  Future<Directory> _folder() async => Directory(p.join((await _root()).path, 'speech_models')).create(recursive: true);

  @override
  Future<String?> pathOf(SpeechModel model) async {
    final file = File(p.join((await _folder()).path, model.installedName));
    return await file.exists() ? file.path : null;
  }

  @override
  Future<Map<String, int>> installed() async {
    final dir = await _folder();
    return {
      for (final file in dir.listSync().whereType<File>())
        if (!file.path.endsWith('.part')) '${p.basename(file.path)}.gz': file.lengthSync(),
    };
  }

  @override
  Stream<double> download(SpeechModel model) async* {
    final dir = await _folder();
    final part = File(p.join(dir.path, '${model.file}.part'));
    final target = File(p.join(dir.path, model.installedName));
    try {
      final response = await _client.send(http.Request('GET', model.url));
      if (response.statusCode != 200) throw HttpException('The download failed (${response.statusCode}).');
      final sink = part.openWrite();
      final digest = _Digest();
      final hasher = sha256.startChunkedConversion(digest);
      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        yield received / model.size;
      }
      await sink.close();
      hasher.close();
      if (digest.value.toString() != model.sha256) {
        throw const FileSystemException('The download was damaged. Try again.');
      }
      await part.openRead().transform(gzip.decoder).pipe(target.openWrite());
      yield 1;
    } catch (_) {
      if (await target.exists()) await target.delete();
      rethrow;
    } finally {
      if (await part.exists()) await part.delete();
    }
  }

  @override
  Future<void> delete(SpeechModel model) async {
    final file = File(p.join((await _folder()).path, model.installedName));
    if (await file.exists()) await file.delete();
  }
}

class _Digest implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
