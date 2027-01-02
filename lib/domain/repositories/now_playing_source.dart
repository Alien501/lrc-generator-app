import '../entities/now_playing.dart';
import '../now_playing/lyric_glance.dart';

/// Whatever another app is playing, and its controls. Needs the user to allow notification access.
abstract interface class NowPlayingSource {
  /// Null while nothing is playing.
  Stream<NowPlaying?> get changes;

  Future<bool> isAllowed();

  Future<void> openAccessSettings();

  Future<void> play();

  Future<void> pause();

  Future<void> seek(Duration position);

  /// A tap on the lock-screen lyrics or the widget, asking for the Now Playing screen.
  Stream<void> get openRequests;
}

/// The lock-screen lyrics and the home-screen widget.
abstract interface class LyricGlances {
  /// Asks to post notifications, which the lock-screen lyrics need. True when allowed.
  Future<bool> requestPermission();

  Future<void> show(LyricGlance glance);

  Future<void> hide();
}
