import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/app_update.dart';

void main() {
  int compare(String a, String b) => AppVersion.parse(a).compareTo(AppVersion.parse(b));

  test('versions compare by number, ignoring build numbers and missing parts', () {
    expect(compare('1.10.0', '1.9.9'), greaterThan(0));
    expect(compare('v1.1.0+1', '1.1'), 0);
    expect(compare('1.1.0', '1.1.1'), lessThan(0));
  });

  test('refuses what is not a version', () {
    for (final text in ['', 'latest', '1.x', '1..2', '-1.0']) {
      expect(() => AppVersion.parse(text), throwsFormatException, reason: text);
    }
  });

  test('only accepts an https download', () {
    AppUpdate read(Object? json) => AppUpdate.fromJson(json);

    expect(read({'version': '1.2.0', 'url': 'https://example.com/a'}).download.host, 'example.com');
    for (final json in [
      null,
      <String, Object?>{},
      {'version': '1.2.0'},
      {'version': '1.2.0', 'url': 'http://example.com/a'},
      {'version': '1.2.0', 'url': 'intent://example.com'},
      {'version': 2, 'url': 'https://example.com/a'},
    ]) {
      expect(() => read(json), throwsFormatException, reason: '$json');
    }
  });
}
