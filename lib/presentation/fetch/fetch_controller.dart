import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/lyrics_result.dart';
import '../providers.dart';

/// Results per provider. Each fills in on its own, so a slow or failing source does not hold up the rest.
class FetchState {
  const FetchState({this.query = '', this.results = const {}});

  final String query;
  final Map<LyricsProvider, AsyncValue<List<LyricsResult>>> results;

  FetchState withResult(LyricsProvider provider, AsyncValue<List<LyricsResult>> value) =>
      FetchState(query: query, results: {...results, provider: value});
}

final fetchProvider = NotifierProvider.autoDispose<FetchController, FetchState>(FetchController.new);

class FetchController extends Notifier<FetchState> {
  @override
  FetchState build() => const FetchState();

  Future<void> search(String query) async {
    final text = query.trim();
    if (text.isEmpty) return;
    final searches = ref.read(lyricsSearchesProvider);
    state = FetchState(query: text, results: {for (final s in searches) s.provider: const AsyncLoading()});

    await Future.wait([
      for (final search in searches)
        AsyncValue.guard(() => search.search(text)).then((value) {
          if (ref.mounted && state.query == text) state = state.withResult(search.provider, value);
        }),
    ]);
  }
}

/// Downloads one result's lyrics; kept while its preview is open.
final fetchedLyricsProvider = FutureProvider.autoDispose.family<FetchedLyrics, LyricsResult>((ref, result) {
  final search = ref.watch(lyricsSearchesProvider).firstWhere((s) => s.provider == result.provider);
  return search.fetch(result);
});
