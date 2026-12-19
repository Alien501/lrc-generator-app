import '../entities/song.dart';

abstract interface class AudioFilePicker {
  /// Lets the user choose one audio file. Returns null if they cancel.
  Future<Song?> pick();
}
