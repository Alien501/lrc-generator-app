import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/entities/now_playing.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/formats/parsed_lyrics.dart';
import 'package:lrc_generator/domain/now_playing/lyric_glance.dart';
import 'package:lrc_generator/domain/now_playing/track_match.dart';

Song _song(String title, String artist, {int seconds = 200}) => Song(
  id: 0,
  title: title,
  artist: artist,
  album: '',
  path: '/m/$title.mp3',
  duration: Duration(seconds: seconds),
);

const _track = PlayingTrack(
  app: 'Spotify',
  title: 'Evening Bells - Remastered 2024',
  artist: 'The Harbour',
  duration: Duration(seconds: 201),
);

void main() {
  group('PlaybackClock', () {
    final sampled = DateTime(2026, 12, 31, 12);

    test('carries a playing position forward at the playback speed', () {
      final clock = PlaybackClock(position: const Duration(seconds: 10), sampledAt: sampled, speed: 1.5, playing: true);
      expect(clock.at(sampled.add(const Duration(seconds: 2))), const Duration(seconds: 13));
    });

    test('stays put while paused', () {
      final clock = PlaybackClock(position: const Duration(seconds: 10), sampledAt: sampled);
      expect(clock.at(sampled.add(const Duration(minutes: 1))), const Duration(seconds: 10));
    });
  });

  group('librarySongFor', () {
    test('finds the library copy despite streaming-app title additions', () {
      final match = librarySongFor(_track, [_song('Half a Moon', 'Oriel'), _song('Evening Bells', 'The Harbour')]);
      expect(match?.title, 'Evening Bells');
    });

    test('needs a shared artist and a similar length', () {
      expect(librarySongFor(_track, [_song('Evening Bells', 'Someone Else')]), isNull);
      expect(librarySongFor(_track, [_song('Evening Bells', 'The Harbour', seconds: 260)]), isNull);
    });
  });

  group('playingLine and LyricGlance', () {
    final lines = parseLyrics('[00:01.00]First\n[00:04.00]\n[00:06.00]Third\n[00:09.00]Fourth').lines;

    test('the line that has started, or -1 before the first', () {
      expect(playingLine(lines, 0.5), -1);
      expect(playingLine(lines, 1), 0);
      expect(playingLine(lines, 5), 1);
      expect(playingLine(lines, 100), 3);
    });

    test('the glance skips blank lines for what comes next', () {
      final glance = LyricGlance.at(lines, 0, title: 'Song', artist: 'Artist');
      expect((glance.line, glance.next), ('First', 'Third'));
      expect(LyricGlance.at(lines, -1, title: 'Song', artist: 'Artist').line, '');
    });

    test('glances compare by what they show', () {
      expect(
        LyricGlance.at(lines, 2, title: 'S', artist: 'A'),
        const LyricGlance(title: 'S', artist: 'A', line: 'Third', next: 'Fourth'),
      );
    });
  });

  test('a line with only word times starts at its first word', () {
    final line = LyricLine.fromWords([const Word('Hey', time: 3)]);
    expect(playingLine([line], 3), 0);
  });
}
