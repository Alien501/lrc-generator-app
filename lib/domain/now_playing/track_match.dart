import '../entities/now_playing.dart';
import '../entities/song.dart';
import '../search/result_ranking.dart';

/// The library's copy of a song another app is playing: same title words and a shared artist name.
/// Streaming apps often add "(Remastered)" or "- From …", which [bareTitle] drops.
Song? librarySongFor(PlayingTrack track, Iterable<Song> songs) {
  final title = plainWords(bareTitle(track.title)).join(' ');
  final artist = plainWords(track.artist).toSet();
  if (title.isEmpty) return null;
  for (final song in songs) {
    if (plainWords(bareTitle(song.title)).join(' ') != title) continue;
    final sharesArtist = plainWords(song.artist).toSet().intersection(artist).isNotEmpty;
    final sameLength =
        track.duration == Duration.zero ||
        song.duration == Duration.zero ||
        (track.duration - song.duration).abs() <= const Duration(seconds: 3);
    if ((sharesArtist || artist.isEmpty) && sameLength) return song;
  }
  return null;
}
