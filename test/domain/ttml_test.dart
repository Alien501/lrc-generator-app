import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/entities/singer.dart';
import 'package:lrc_generator/domain/formats/parsed_lyrics.dart';
import 'package:lrc_generator/domain/formats/time_format.dart';
import 'package:lrc_generator/domain/formats/ttml_builder.dart';

const _lrcRedSample = '''
<tt xmlns="http://www.w3.org/ns/ttml" xmlns:ttm="http://www.w3.org/ns/ttml#metadata" lrc:timing="Word" xmlns:lrc="http://lrc.red/x">
<head><metadata><ttm:agent type="person" xml:id="v1"><ttm:name type="full">Freddie</ttm:name></ttm:agent></metadata></head>
<body dur="5:54.320"><div begin="0.000" end="50.701">
<p begin="0.000" end="2.906" ttm:agent="v1"><span begin="0.000" end="0.458">Is</span> <span begin="0.458" end="0.806">this</span> <span begin="0.806" end="1.224">the</span> <span begin="1.224" end="2.057">real</span> <span begin="2.057" end="2.906">life?</span></p>
<p begin="3.725" end="6.373" ttm:agent="v2"><span begin="4.526" end="4.891">just</span> <span begin="4.891" end="5.274">fan</span><span begin="5.274" end="5.527">ta</span><span begin="5.527" end="6.373">sy?</span> <span ttm:role="x-bg"><span begin="6.0" end="6.3">(ooh)</span></span><span ttm:role="x-translation">ignored</span></p>
</div></body></tt>''';

void main() {
  group('parseTtml', () {
    final parsed = parseLyrics(_lrcRedSample);

    test('reads word timing, singers and the line text', () {
      expect(parsed.isSynced, isTrue);
      expect(parsed.mode, SyncMode.word);
      expect(parsed.lines.first.text, 'Is this the real life?');
      expect(parsed.lines.first.singer, 'v1');
      expect(parsed.lines.first.words[3].time, closeTo(1.224, 1e-9));
      expect(parsed.singers.first.name, 'Freddie');
      expect(parsed.singers.map((s) => s.id), containsAll(['v1', 'v2', 'v1000']));
    });

    test('spans with no space between them are syllables of one word', () {
      final second = parsed.lines[1];
      expect(second.text, 'just fantasy? (ooh)');
      expect(LyricLine.groupsOf(second.words).map((g) => g.length), [1, 3, 1]);
    });

    test('background vocals are kept and translations skipped', () {
      final second = parsed.lines[1];
      expect(second.words.last.text, '(ooh)');
      expect(second.words.last.background, isTrue);
      expect(second.text, isNot(contains('ignored')));
    });

    test('line-timed TTML reads one timestamp per line', () {
      final lines = parseLyrics(
        '<tt xmlns="http://www.w3.org/ns/ttml"><body><div><p begin="1:02.5" end="1:04">Hello there</p></div></body></tt>',
      );
      expect(lines.mode, SyncMode.line);
      expect(lines.lines.first.time, 62.5);
      expect(lines.lines.first.text, 'Hello there');
    });
  });

  test('parseTtmlTime reads clock values and seconds', () {
    expect(parseTtmlTime('65.043'), closeTo(65.043, 1e-9));
    expect(parseTtmlTime('1:05.043'), closeTo(65.043, 1e-9));
    expect(parseTtmlTime('0:01:05.043'), closeTo(65.043, 1e-9));
    expect(parseTtmlTime('65.043s'), closeTo(65.043, 1e-9));
    expect(formatTtmlTime(65.043), '1:05.043');
  });

  test('a built TTML reads back the same: syllables, singers and background', () {
    final original = parseLyrics(_lrcRedSample);
    final singers = [const Singer('v1', 'Freddie'), ...Singer.defaults.skip(1)];

    final ttml = buildTtml(original.lines, SyncMode.word, singers: singers, duration: 354.32);
    final again = parseLyrics(ttml);

    expect(ttml, contains('itunes:timing="Word"'));
    expect(ttml, contains('ttm:role="x-bg"'));
    expect(again.lines.map((l) => l.text).toList(), original.lines.map((l) => l.text).toList());
    expect(again.lines[1].singer, 'v2');
    expect(again.lines[1].words.map((w) => w.joinsNext), original.lines[1].words.map((w) => w.joinsNext));
    expect(again.singers.first.name, 'Freddie');
  });

  test('line mode TTML ends each line where the next starts', () {
    final lines = [LyricLine.untimed('One').withTime(1), LyricLine.untimed('Two').withTime(3)];
    final ttml = buildTtml(lines, SyncMode.line, singers: Singer.defaults, duration: 10);

    expect(ttml, contains('<p begin="0:01.000" end="0:03.000">One</p>'));
    expect(ttml, contains('<p begin="0:03.000" end="0:10.000">Two</p>'));
  });
}
