import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lrc_generator/data/speech/file_speech_model_store.dart';
import 'package:lrc_generator/domain/speech/speech_model.dart';

void main() {
  late Directory root;
  final content = gzip.encode(List.filled(4096, 7));

  SpeechModel model({String? sha}) => SpeechModel(
    file: 'xx.tzf.gz',
    languages: const ['Test'],
    size: content.length,
    sha256: sha ?? sha256.convert(content).toString(),
  );

  FileSpeechModelStore store() =>
      FileSpeechModelStore(client: MockClient((_) async => http.Response.bytes(content, 200)), root: () async => root);

  setUp(() => root = Directory.systemTemp.createTempSync('models'));
  tearDown(() => root.deleteSync(recursive: true));

  test('downloads, checks and unpacks a model, then deletes it', () async {
    final progress = await store().download(model()).toList();

    expect(progress.last, 1);
    expect(await store().installed(), {'xx.tzf.gz': 4096});

    await store().delete(model());
    expect(await store().installed(), isEmpty);
  });

  test('a damaged download leaves nothing behind', () async {
    await expectLater(store().download(model(sha: '0' * 64)).toList(), throwsA(isA<FileSystemException>()));
    expect(Directory('${root.path}/speech_models').listSync(), isEmpty);
  });
}
