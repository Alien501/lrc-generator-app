import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/domain/sync/word_timing.dart';

void main() {
  SyncSession plain(String text) => const SyncSession().withPlainText(text);

  group('line by line', () {
    test('next stamps each line and previous un-stamps it', () {
      var s = plain('a\nb');
      expect(s.activeLine, -1);

      s = s.next(1).next(2);
      expect(s.activeLine, 1);
      expect(s.lines.map((l) => l.time), [1, 2, null]);

      s = s.previous();
      expect(s.activeLine, 0);
      expect(s.lines[1].time, isNull);
    });

    test('next stops at the trailing blank line', () {
      final s = plain('a').next(1).next(2).next(3);

      expect(s.activeLine, 1);
    });

    test('nudge moves a stamped line and focuses it', () {
      final s = plain('a\nb').next(1).next(2).nudge(0, 0.05);

      expect(s.lines[0].time, closeTo(1.05, 1e-9));
      expect(s.activeLine, 0);
    });

    test('lineAt finds the line playing at a position', () {
      final s = plain('a\nb').next(1).next(5);

      expect(s.lineAt(0.5), -1);
      expect(s.lineAt(3), 0);
      expect(s.lineAt(9), 1);
    });
  });

  group('word by word', () {
    test('sliding past words stamps their start and end, then finishing moves on', () {
      var s = plain('hi you').withMode(SyncMode.word);
      expect(s.activeLine, 0);

      s = s.track(1, 10);
      expect(s.current!.words.first.time, 10);
      expect(s.current!.words.first.end, isNull);

      s = s.track(6, 11);
      expect(s.current!.words.map((w) => (w.time, w.end)), [(10, 11), (11, 11)]);

      s = s.finishTrack();
      expect(s.activeLine, 1);
      expect(s.tracker, 0);
    });

    test('sliding back clears stamps past the tracker', () {
      final s = plain('hi you').withMode(SyncMode.word).track(6, 1).track(1, 2);

      expect(s.current!.words.last.time, isNull);
      expect(s.current!.words.first.end, isNull);
    });

    test('finishTrack waits until the whole line is slid through', () {
      final s = plain('hi you').withMode(SyncMode.word).track(2, 1).finishTrack();

      expect(s.activeLine, 0);
    });

    test('resetCurrentWords clears the active line', () {
      final s = plain('hi').withMode(SyncMode.word).track(2, 1).resetCurrentWords();

      expect(s.current!.words.first.time, isNull);
      expect(s.tracker, 0);
    });

    test('resolveWordTimings fills gaps between stamps', () {
      const line = LyricLine(text: 'a b c', words: [Word('a', time: 1), Word('b'), Word('c', time: 2)]);
      final t = resolveWordTimings(line);

      expect(t[0], (start: 1.0, end: 2.0));
      expect(t[1].start, 2.0);
      expect(t[2].end, closeTo(2.3, 1e-9));
    });
  });

  group('line tools', () {
    test('insert, duplicate and remove act on the line below the active one', () {
      var s = plain('a\nb').next(1);

      s = s.editBelow(LineEdit.insertBelow, text: '♪');
      expect(s.text, 'a\n♪\nb');

      s = s.editBelow(LineEdit.duplicateBelow);
      expect(s.text, 'a\na\n♪\nb');

      s = s.editBelow(LineEdit.removeBelow);
      expect(s.text, 'a\n♪\nb');
      expect(s.lines.last.isBlank, isTrue);
    });

    test('loading LRC keeps the timestamps and reports the mode', () {
      final s = SyncSession.fromText('[00:01.00]<00:01.00>Hi <00:01.50>there');

      expect(s.loadedSynced, isTrue);
      expect(s.mode, SyncMode.word);
      expect(s.activeLine, 0);
    });
  });

  group('hold to sync', () {
    SyncSession words(String text) => plain(text).withMode(SyncMode.word);

    test('press stamps the start, release stamps the end and moves to the next word', () {
      final s = words('hi you').holdStart(1).holdEnd(1.4);

      expect(s.current!.words.first.time, 1);
      expect(s.current!.words.first.end, 1.4);
      expect(s.nextHeldWord, 1);
    });

    test('releasing the last word moves to the next line', () {
      final s = words('hi\nnext').holdStart(1).holdEnd(1.2);

      expect(s.activeLine, 1);
      expect(s.lines.first.words.single.end, 1.2);
    });

    test('a release at the same instant still gives the word a length', () {
      final s = words('hi you').holdStart(2).holdEnd(2);

      expect(s.current!.words.first.end, greaterThan(2));
    });

    test('syllables are held one at a time', () {
      final s = SyncSession.fromText(
        '<tt xmlns="http://www.w3.org/ns/ttml"><body><div><p><span>fan</span><span>cy</span></p></div></body></tt>',
      ).withMode(SyncMode.word).holdStart(1).holdEnd(1.2);

      expect(s.nextHeldWord, 1);
      expect(s.current!.words.first.end, 1.2);
    });

    test('undo clears the last word, then steps back into the previous line', () {
      var s = words('a\nb c').holdStart(1).holdEnd(1.5).holdStart(2).holdEnd(2.5);
      expect(s.activeLine, 1);

      s = s.undoHold();
      expect(s.current!.words.first.time, isNull);
      expect(s.activeLine, 1);

      s = s.undoHold();
      expect(s.activeLine, 0);
      expect(s.current!.words.single.time, isNull);
    });
  });

  test('shiftAll moves every stamp, never below zero', () {
    final s = plain('a b').withMode(SyncMode.word).track(4, 0.02).shiftAll(-0.05);

    expect(s.current!.words.first.time, 0);
    expect(s.current!.words.first.end, 0);
  });
}
