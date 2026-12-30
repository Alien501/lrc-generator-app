import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/library/song_view.dart';

final _now = DateTime(2026, 12, 28);

Song _song(int id, String title, {String artist = 'A', int seconds = 200, int? daysAgo}) => Song(
  id: id,
  title: title,
  artist: artist,
  album: '',
  path: '/m/$id.mp3',
  duration: Duration(seconds: seconds),
  added: daysAgo == null ? null : _now.subtract(Duration(days: daysAgo)),
);

final _lrc = _song(1, 'bells', artist: 'Zed', seconds: 300, daysAgo: 2);
final _tags = _song(2, 'Alpha', artist: 'Moss', seconds: 100, daysAgo: 40);
final _bare = _song(3, 'Coast', artist: 'Arc', seconds: 200, daysAgo: 400);
final _checking = _song(4, 'Drift');
final _songs = [_lrc, _tags, _bare, _checking];

LyricsStatus? _statusOf(Song song) => switch (song.id) {
  1 => const LyricsStatus(LyricsSource.lrcFile, LyricsTiming.synced),
  2 => const LyricsStatus(LyricsSource.tags, LyricsTiming.plain),
  3 => LyricsStatus.missing,
  _ => null,
};

List<String> _titles(SongView view, {String query = ''}) => [
  for (final s in view.apply(_songs, _statusOf, query: query, now: _now)) s.title,
];

void main() {
  test('sorts newest first, then by title, artist or length', () {
    expect(_titles(const SongView()), ['bells', 'Alpha', 'Coast', 'Drift']);
    expect(_titles(const SongView(sort: SongSort.title)), ['Alpha', 'bells', 'Coast', 'Drift']);
    expect(_titles(const SongView(sort: SongSort.artist)), ['Drift', 'Coast', 'Alpha', 'bells']);
    expect(_titles(const SongView(sort: SongSort.length)), ['Alpha', 'Coast', 'Drift', 'bells']);
  });

  test('filters by lyrics, where they are kept and when the song was added', () {
    expect(_titles(const SongView(lyrics: LyricsFilter.synced)), ['bells']);
    expect(_titles(const SongView(lyrics: LyricsFilter.plain)), ['Alpha']);
    expect(_titles(const SongView(lyrics: LyricsFilter.none)), ['Coast']);
    expect(_titles(const SongView(place: LyricsPlace.file)), ['bells']);
    expect(_titles(const SongView(place: LyricsPlace.tags)), ['Alpha']);
    expect(_titles(const SongView(added: AddedWithin.week)), ['bells']);
    expect(_titles(const SongView(added: AddedWithin.year)), ['bells', 'Alpha']);
    expect(const SongView(lyrics: LyricsFilter.none, added: AddedWithin.month).filterCount, 2);
  });

  test('searches title, artist and album', () {
    expect(_titles(const SongView(), query: ' moss '), ['Alpha']);
    expect(_titles(const SongView(), query: 'zzz'), isEmpty);
  });
}
