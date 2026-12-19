import '../entities/song.dart';

abstract interface class SongLibrary {
  Future<List<Song>> songs();
}
