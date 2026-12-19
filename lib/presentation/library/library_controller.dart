import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/lyrics_filter.dart';
import '../../domain/entities/song.dart';
import '../providers.dart';

sealed class LibraryState {
  const LibraryState();
}

class NeedsAccess extends LibraryState {
  const NeedsAccess({this.denied = false});

  final bool denied;
}

class Songs extends LibraryState {
  const Songs(this.all);

  final List<Song> all;
}

final libraryProvider = AsyncNotifierProvider<LibraryController, LibraryState>(LibraryController.new);

class LibraryController extends AsyncNotifier<LibraryState> {
  @override
  Future<LibraryState> build() async {
    if (!await ref.watch(storagePermissionProvider).isGranted()) return const NeedsAccess();
    return Songs(await ref.watch(songLibraryProvider).songs());
  }

  Future<void> requestAccess() async {
    final granted = await ref.read(storagePermissionProvider).request();
    if (granted) {
      ref.invalidateSelf();
    } else {
      state = const AsyncData(NeedsAccess(denied: true));
    }
  }

  /// Called when the app comes back from system settings, where access can be granted or revoked.
  Future<void> recheckAccess() async {
    final granted = await ref.read(storagePermissionProvider).isGranted();
    final showingSongs = state.value is Songs;
    if (granted != showingSongs) ref.invalidateSelf();
  }

  Future<void> rescan() async {
    ref.invalidate(storedLyricsProvider);
    ref.invalidateSelf();
    await future;
  }
}

/// Songs whose stored lyrics match [LyricsFilter]. Every song's lyrics are looked up once, then cached.
final filteredSongsProvider = FutureProvider.family<List<Song>, LyricsFilter>((ref, filter) async {
  final library = ref.watch(libraryProvider).value;
  if (library is! Songs) return const [];
  if (filter == LyricsFilter.all) return library.all;

  final lookups = [for (final song in library.all) ref.watch(storedLyricsProvider(song).future)];
  final stored = await Future.wait(lookups);
  return [
    for (var i = 0; i < library.all.length; i++)
      if (filter.matches(stored[i])) library.all[i],
  ];
});
