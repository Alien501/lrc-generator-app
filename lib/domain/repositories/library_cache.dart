import '../library/library_index.dart';

/// The library as last indexed, so the next launch can show it at once.
abstract interface class LibraryCache {
  Future<List<IndexedSong>> load();

  Future<void> save(List<IndexedSong> songs);
}
