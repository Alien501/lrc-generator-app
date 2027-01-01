import 'dart:typed_data';

/// A song another app is playing, as its player describes it.
class PlayingTrack {
  const PlayingTrack({
    required this.app,
    required this.title,
    required this.artist,
    this.album = '',
    this.duration = Duration.zero,
    this.artwork,
  });

  /// The player's name, like "Spotify".
  final String app;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final Uint8List? artwork;

  /// The same song, whichever app or session plays it.
  String get key => '${artist.trim().toLowerCase()}|${title.trim().toLowerCase()}';
}

/// Where the player was at one moment. Between readings the position is carried forward at the playback speed.
class PlaybackClock {
  const PlaybackClock({required this.position, required this.sampledAt, this.speed = 1, this.playing = false});

  final Duration position;
  final DateTime sampledAt;
  final double speed;
  final bool playing;

  Duration at(DateTime now) {
    if (!playing) return position;
    final elapsed = now.difference(sampledAt).inMicroseconds * speed;
    return position + Duration(microseconds: elapsed.round());
  }
}

class NowPlaying {
  const NowPlaying({required this.track, required this.clock});

  final PlayingTrack track;
  final PlaybackClock clock;
}
