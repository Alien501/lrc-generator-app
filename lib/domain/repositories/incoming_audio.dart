import '../entities/song.dart';

/// Songs other apps hand over: "Open with" or "Share" to LRC Generator.
abstract interface class IncomingAudio {
  Stream<Song> get songs;
}
