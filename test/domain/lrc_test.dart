import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lrc_meta.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/formats/lrc_builder.dart';
import 'package:lrc_generator/domain/formats/parsed_lyrics.dart';
import 'package:lrc_generator/domain/formats/time_format.dart';

void main() {
  group('parseLyrics', () {
    test('plain text becomes untimed lines plus a trailing blank line', () {
      final parsed = parseLyrics('Hello world\n  Second line  ');

      expect(parsed.isSynced, isFalse);
      expect(parsed.lines.map((l) => l.text), ['Hello world', 'Second line', '']);
      expect(parsed.lines.first.words.map((w) => w.text), ['Hello', 'world']);
    });

    test('line timestamps are read and sorted, metadata is skipped', () {
      final parsed = parseLyrics('[ti:Song]\n[00:12.50]Second\n[00:01.00]First');

      expect(parsed.isSynced, isTrue);
      expect(parsed.mode, SyncMode.line);
      expect(parsed.lines.map((l) => l.text), ['First', 'Second', '']);
      expect(parsed.lines[1].time, closeTo(12.5, 1e-9));
    });

    test('a row with several timestamps repeats for each', () {
      final parsed = parseLyrics('[00:01.00][00:05.00]Chorus');

      expect(parsed.lines.where((l) => l.text == 'Chorus').map((l) => l.time), [1.0, 5.0]);
    });

    test('word timestamps switch to word mode and close each word at the next start', () {
      final parsed = parseLyrics('[00:01.00]<00:01.00>Hello <00:01.50>world');
      final words = parsed.lines.first.words;

      expect(parsed.mode, SyncMode.word);
      expect(parsed.lines.first.text, 'Hello world');
      expect(words.first.time, 1.0);
      expect(words.first.end, 1.5);
      expect(words.last.end, isNull);
    });

    test('offset shifts every timestamp', () {
      final parsed = parseLyrics('[offset:+500]\n[00:01.00]Line');

      expect(parsed.lines.first.time, closeTo(1.5, 1e-9));
    });

    test('metadata-only text falls back to plain without the tags', () {
      final parsed = parseLyrics('[ar:Someone]\nJust words');

      expect(parsed.isSynced, isFalse);
      expect(parsed.text, 'Just words');
    });
  });

  group('who sings', () {
    test('v1: marks set the singer instead of showing as words', () {
      final parsed = parseLyrics(
        '[00:01.00]v1: Hello there\n[00:02.00]v2: <00:02.00>Hi<00:02.50>\n[00:03.00]V3:Hey\n[00:04.00]version: 1',
      );

      expect(parsed.lines.take(4).map((l) => (l.singer, l.text)), [
        ('v1', 'Hello there'),
        ('v2', 'Hi'),
        ('v3', 'Hey'),
        (null, 'version: 1'),
      ]);
      expect(parsed.singers.firstWhere((s) => s.id == 'v3').name, 'Singer 3');
    });

    test('background rows become background vocals', () {
      final line = parseLyrics(
        '[00:01.00]v2: <00:01.00>Stay<00:02.00>\n[bg: <00:01.50>ooh <00:01.80>ooh<00:02.10>]',
      ).lines[1];

      expect((line.text, line.singer, line.time, line.isBackground), ('ooh ooh', 'v2', 1.5, true));
    });
  });

  group('formatLrcTime', () {
    test('pads minutes, seconds and milliseconds', () {
      expect(formatLrcTime(65.0425), '01:05.043');
      expect(formatLrcTime(0), '00:00.000');
    });
  });

  group('buildLrc', () {
    const meta = LrcMeta(title: 'Song', artist: 'Band');

    test('line mode writes only stamped lines under the header', () {
      final lines = [LyricLine.untimed('One').withTime(1), LyricLine.untimed('Two')];
      final lrc = buildLrc(lines, SyncMode.line, meta);

      expect(lrc, contains('[ti:Song]'));
      expect(lrc, contains('[ar:Band]'));
      expect(lrc, isNot(contains('[al:')), reason: 'nothing is made up when it is unknown');
      expect(lrc, contains('[00:01.000]One'));
      expect(lrc, isNot(contains('Two')));
    });

    test('word mode writes <start>word<end> and round-trips through the parser', () {
      const line = LyricLine(
        text: 'Hi there',
        words: [Word('Hi', time: 1, end: 1.4), Word('there', time: 1.4, end: 2)],
      );
      final lrc = buildLrc([line, LyricLine.untimed('')], SyncMode.word, meta);

      expect(lrc, contains('[00:01.000]<00:01.000>Hi <00:01.400>there<00:02.000>'));
      final reparsed = parseLyrics(lrc);
      expect(reparsed.mode, SyncMode.word);
      expect(reparsed.lines.first.text, 'Hi there');
    });
  });

  group('syllables and explicit ends', () {
    test('an end tag closes the word before it', () {
      final words = parseLyrics('[00:01.00]<00:01.00>Hi<00:01.20> <00:02.00>there<00:02.50>').lines.first.words;
      expect(words.first.end, 1.2);
      expect(words.last.end, 2.5);
    });

    test('text glued to the next tag joins it as a syllable, and writes back the same', () {
      final line = parseLyrics('[00:01.00]<00:01.00>fan<00:01.20>ta<00:01.40>sy <00:02.00>yes').lines.first;
      expect(line.text, 'fantasy yes');
      expect(line.words.map((w) => w.joinsNext), [true, true, false, false]);

      final lrc = buildLrc([line], SyncMode.word, const LrcMeta());
      expect(lrc, contains('[00:01.000]<00:01.000>fan<00:01.200>ta<00:01.400>sy <00:02.000>yes'));
    });
  });
}
