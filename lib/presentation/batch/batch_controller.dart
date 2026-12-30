import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/batch/batch_output.dart';
import '../../domain/batch/song_match.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/lyrics_search.dart';
import '../library/library_controller.dart';
import '../providers.dart';

sealed class BatchStatus {
  const BatchStatus();
}

class Waiting extends BatchStatus {
  const Waiting();
}

class Working extends BatchStatus {
  const Working();
}

class Saved extends BatchStatus {
  const Saved(this.source);

  final String source;
}

/// Not sure enough to save alone: the user picks one of [options].
class NeedsReview extends BatchStatus {
  const NeedsReview(this.options);

  final List<LyricsResult> options;
}

class NotFound extends BatchStatus {
  const NotFound();
}

class Skipped extends BatchStatus {
  const Skipped();
}

class Failed extends BatchStatus {
  const Failed(this.message);

  final String message;
}

enum BatchPhase { idle, running, paused, done }

class BatchState {
  const BatchState({
    this.songs = const [],
    this.statuses = const {},
    this.phase = BatchPhase.idle,
    this.format = BatchFormat.line,
    this.destination = BatchDestination.file,
    this.notice,
  });

  /// The songs being worked through; empty until a run starts.
  final List<Song> songs;
  final Map<Song, BatchStatus> statuses;
  final BatchPhase phase;
  final BatchFormat format;
  final BatchDestination destination;

  /// Shown while the lyrics servers ask for a break.
  final String? notice;

  BatchStatus statusOf(Song song) => statuses[song] ?? const Waiting();

  int count<T extends BatchStatus>() => songs.where((s) => statusOf(s) is T).length;

  BatchState copyWith({
    List<Song>? songs,
    Map<Song, BatchStatus>? statuses,
    BatchPhase? phase,
    BatchFormat? format,
    BatchDestination? destination,
    String? Function()? notice,
  }) => BatchState(
    songs: songs ?? this.songs,
    statuses: statuses ?? this.statuses,
    phase: phase ?? this.phase,
    format: format ?? this.format,
    destination: destination ?? this.destination,
    notice: notice == null ? this.notice : notice(),
  );
}

/// Waiting, so tests need not.
final batchWaitProvider = Provider<Future<void> Function(Duration)>((ref) => Future<void>.delayed);

final batchProvider = NotifierProvider<BatchController, BatchState>(BatchController.new);

/// Finds and saves lyrics for many songs, one after the other. Only sure matches are saved by
/// themselves; the rest wait for the user to choose. Keeps going when its screen is closed.
class BatchController extends Notifier<BatchState> {
  /// Between songs, so that a big library does not flood free servers.
  static const _pause = Duration(milliseconds: 400);
  static const _busyWait = Duration(seconds: 30);
  static const _busyTries = 3;

  /// Goes up whenever a run must stop, so that one still finishing knows it is over.
  var _run = 0;

  @override
  BatchState build() => const BatchState();

  bool _isOver(int run) => !ref.mounted || run != _run;

  /// Tags hold LRC, so choosing them leaves TTML.
  void setDestination(BatchDestination destination) => state = state.copyWith(
    destination: destination,
    format: destination == BatchDestination.tags && state.format == BatchFormat.ttml ? BatchFormat.word : null,
  );

  void setFormat(BatchFormat format) => state = state.copyWith(format: format);

  Future<void> start(List<Song> songs) {
    state = state.copyWith(songs: songs, statuses: const {});
    return resume();
  }

  Future<void> resume() async {
    final run = ++_run;
    // A song an earlier run was still on starts over.
    state = state.copyWith(phase: BatchPhase.running, notice: () => null, statuses: _without<Working>());
    unawaited(_keepScreenOn(true));

    while (true) {
      final song = state.songs.where((s) => state.statusOf(s) is Waiting).firstOrNull;
      if (song == null) break;
      _set(song, const Working());
      final status = await _process(song, run);
      if (_isOver(run)) return;
      _set(song, status);
      if (state.phase != BatchPhase.running) return;
      await ref.read(batchWaitProvider)(_pause);
      if (_isOver(run) || state.phase != BatchPhase.running) return;
    }
    _finish();
  }

  /// Finishes the song it is on, then waits.
  void pause() {
    state = state.copyWith(phase: BatchPhase.paused);
    unawaited(_keepScreenOn(false));
  }

  /// Ends the run early. What is saved stays saved.
  void stop() {
    _run++;
    _finish();
  }

  void _finish() {
    state = state.copyWith(phase: BatchPhase.done, notice: () => null, statuses: _without<Working>());
    unawaited(_keepScreenOn(false));
  }

  Future<void> retryFailed() {
    state = state.copyWith(statuses: _without<Failed>());
    return resume();
  }

  /// Done with this run; the library stops showing it.
  void reset() {
    _run++;
    state = BatchState(format: state.format, destination: state.destination);
    unawaited(_keepScreenOn(false));
  }

  Map<Song, BatchStatus> _without<T extends BatchStatus>() => {
    for (final MapEntry(key: song, value: status) in state.statuses.entries)
      if (status is! T) song: status,
  };

  void _set(Song song, BatchStatus status) => state = state.copyWith(statuses: {...state.statuses, song: status});

  Future<void> _keepScreenOn(bool on) async {
    try {
      await ref.read(screenAwakeProvider).keepOn(on);
    } on Exception {
      // Only a convenience; the run goes on without it.
    }
  }

  Future<BatchStatus> _process(Song song, int run) async {
    try {
      final facts = SongFacts.of(song);
      final (:results, :errors) = await _search(facts.query, run);
      final (:sure, :possible) = matchesFor(facts, results);
      for (final result in sure) {
        final FetchedLyrics fetched;
        try {
          fetched = await _fetch(result, run);
        } on LyricsSearchException {
          continue;
        }
        if (_isOver(run)) return const Waiting();
        // Sure of the song, but these may turn out to have no timing: then try the next.
        if (await _save(song, facts, fetched)) return Saved(result.credit.source);
      }
      if (possible.isNotEmpty) return NeedsReview(possible);
      return errors.isEmpty ? const NotFound() : Failed(errors.join(' '));
    } on Exception catch (e) {
      return Failed(_messageOf(e));
    }
  }

  Future<({List<LyricsResult> results, List<String> errors})> _search(String query, int run) async {
    final errors = <String>[];
    final found = await Future.wait([
      for (final provider in ref.read(lyricsSearchesProvider))
        _patiently(() => provider.search(query), run).onError<Exception>((e, _) {
          errors.add(_messageOf(e));
          return const [];
        }),
    ]);
    return (results: found.expand((r) => r).toList(), errors: errors);
  }

  Future<FetchedLyrics> _fetch(LyricsResult result, int run) {
    final provider = ref.read(lyricsSearchesProvider).firstWhere((s) => s.provider == result.provider);
    return _patiently(() => provider.fetch(result), run);
  }

  /// Waits and tries again when a server asks for fewer requests.
  Future<T> _patiently<T>(Future<T> Function() request, int run) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await request();
      } on LyricsBusyException {
        if (attempt >= _busyTries || _isOver(run)) rethrow;
        state = state.copyWith(notice: () => 'The lyrics servers are busy. Waiting half a minute…');
        await ref.read(batchWaitProvider)(_busyWait);
        if (!_isOver(run)) state = state.copyWith(notice: () => null);
      }
    }
  }

  /// False when the lyrics have no timing.
  Future<bool> _save(Song song, SongFacts facts, FetchedLyrics fetched) async {
    final converted = convertLyrics(fetched, facts, state.format);
    if (converted == null) return false;
    final store = ref.read(lyricsStoreProvider);
    switch (state.destination) {
      case BatchDestination.file:
        await store.saveBesideSong(song, converted.content, extension: converted.extension);
      case BatchDestination.tags:
        await store.embedInTags(song, converted.content);
    }
    ref.invalidate(storedLyricsProvider(song));
    await ref.read(libraryProvider.notifier).refreshSong(song);
    return true;
  }

  // Review

  Future<void> searchAgain(Song song, String query) async {
    final (:results, :errors) = await _search(query, _run);
    if (results.isEmpty && errors.isNotEmpty) throw LyricsSearchException(errors.join(' '));
    final facts = SongFacts(title: query, artist: '', duration: SongFacts.of(song).duration);
    _set(song, NeedsReview(matchesFor(facts, results).possible));
  }

  /// Saves the lyrics the user picked for a song.
  Future<void> accept(Song song, LyricsResult result) async {
    final fetched = await _fetch(result, _run);
    if (!await _save(song, SongFacts.of(song), fetched)) {
      throw const LyricsSearchException('These lyrics have no timing. Try another.');
    }
    _set(song, Saved(result.credit.source));
  }

  void skip(Song song) => _set(song, const Skipped());
}

String _messageOf(Object error) => switch (error) {
  LyricsSearchException(:final message) => message,
  PlatformException(:final message?) => 'Could not save: $message',
  _ => 'Could not save: $error',
};
