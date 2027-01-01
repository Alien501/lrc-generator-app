import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/text/bytes.dart';
import 'package:lrc_generator/domain/speech/speech_catalog.dart';

void main() {
  test('every model is listed once, with a full checksum and a size', () {
    expect(speechModels.map((m) => m.file).toSet(), hasLength(speechModels.length));
    expect(speechModels.where((m) => m.voiceDetection), hasLength(1));
    for (final model in speechModels) {
      expect(model.sha256, matches(RegExp(r'^[0-9a-f]{64}$')), reason: model.file);
      expect(model.size, greaterThan(1000000), reason: model.file);
      expect(model.installedName, isNot(endsWith('.gz')));
    }
  });

  test('the languages people asked for are there', () {
    final languages = speechModels.expand((m) => m.languages).toSet();
    expect(
      languages,
      containsAll(['English', 'Tamil', 'Hindi', 'Telugu', 'Malayalam', 'Korean', 'Japanese', 'Spanish']),
    );
  });

  test('sizes read the way people say them', () {
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1936861), '1.9 MB');
    expect(formatBytes(38749394), '39 MB');
  });

  test('the languages on the phone come from its models, English first', () {
    final languages = installedLanguages({'ta-te-kn-ml.tzf.gz', englishModel.file});

    expect(languages.first, (name: 'English', code: 'en', model: englishModel));
    expect(languages.map((l) => l.code), containsAll(['ta', 'te', 'kn', 'ml', 'ru', 'uk']));
  });

  test('each language is offered once, from a downloaded pack when there is one', () {
    final all = speechLanguages(const []);
    expect(all.map((l) => l.name).toSet(), hasLength(all.length));
    expect(all.first.model, englishModel);
    expect(all.firstWhere((l) => l.name == 'Bengali').model.file, 'bn.tzf.gz', reason: 'the pack made for it');

    final withSpanishPack = speechLanguages({'en-es-it-pt.tzf.gz'});
    expect(withSpanishPack.first.model.file, 'en-es-it-pt.tzf.gz');
    expect(installedLanguages({'en-es-it-pt.tzf.gz'}).map((l) => l.name), [
      'English',
      'Italian',
      'Portuguese',
      'Spanish',
    ]);
  });

  test('every language pack names its codes in its file', () {
    for (final model in speechModels.where((m) => !m.voiceDetection)) {
      expect(model.codes, hasLength(model.languages.length), reason: model.file);
    }
  });
}
