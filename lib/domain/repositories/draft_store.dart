import '../entities/song.dart';
import '../sync/sync_session.dart';

/// Unfinished syncs, kept so the user can leave and pick up where they stopped.
abstract interface class DraftStore {
  Future<SyncSession?> load(Song song);

  Future<void> save(Song song, SyncSession session);

  Future<void> delete(Song song);

  /// [Song.identity] of every song that has a draft.
  Future<Set<String>> identities();
}
