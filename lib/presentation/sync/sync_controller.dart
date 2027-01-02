import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/entities/lyrics_status.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/parsed_lyrics.dart';
import '../../domain/sync/sync_session.dart';
import '../../domain/entities/app_settings.dart';
import '../player/player_controller.dart';
import '../settings/settings_controller.dart';
import '../providers.dart';

/// Whether there is anything to undo or redo.
final syncHistoryProvider = NotifierProvider<SyncHistory, ({bool canUndo, bool canRedo})>(SyncHistory.new);

class SyncHistory extends Notifier<({bool canUndo, bool canRedo})> {
  @override
  ({bool canUndo, bool canRedo}) build() => (canUndo: false, canRedo: false);

  void update({required bool canUndo, required bool canRedo}) => state = (canUndo: canUndo, canRedo: canRedo);
}

final syncProvider = NotifierProvider<SyncController, SyncSession>(SyncController.new);

/// Runs a [SyncSession] against the player: stamps use the player's clock, and jumping to a line seeks.
/// Every change the user makes is kept as a draft, so an unfinished sync survives leaving the app.
class SyncController extends Notifier<SyncSession> {
  static const _saveDelay = Duration(milliseconds: 600);
  static const _historyLimit = 200;

  Song? _song;
  Timer? _pendingSave;

  final _past = <SyncSession>[];
  final _future = <SyncSession>[];

  /// What the latest step was taken for, so that one slide or one text edit is one undo.
  Object? _group;

  @override
  SyncSession build() {
    ref.onDispose(() => _pendingSave?.cancel());
    return const SyncSession();
  }

  PlayerController get _player => ref.read(playerProvider.notifier);

  /// The player's position, moved earlier by the user's calibrated reaction time.
  double get _stampTime => (ref.read(settingsProvider).value ?? const AppSettings()).stampTime(_player.currentTime);

  /// Starts working on [song]: its draft if there is one, otherwise its stored lyrics.
  /// Returns whether a draft was resumed.
  Future<bool> open(Song song, StoredLyrics stored) async {
    await flush();
    _forget();
    _song = song;
    final draft = await ref.read(draftStoreProvider).load(song);
    if (draft == null) {
      state = stored.exists ? SyncSession.fromText(stored.text) : const SyncSession();
      return false;
    }
    state = draft;
    final resumeAt = draft.current?.time ?? draft.current?.firstWordTime;
    if (resumeAt != null) _player.seek(resumeAt);
    return true;
  }

  /// Drops the draft and goes back to the song's stored lyrics.
  Future<void> startOver(StoredLyrics stored) async {
    await discardDraft();
    _forget();
    state = stored.exists ? SyncSession.fromText(stored.text) : const SyncSession();
  }

  /// The lyrics were saved for good, so there is nothing left to resume.
  Future<void> discardDraft() async {
    _pendingSave?.cancel();
    final song = _song;
    if (song == null) return;
    await ref.read(draftStoreProvider).delete(song);
    ref.invalidate(draftIdentitiesProvider);
  }

  /// Writes a pending draft now instead of waiting, e.g. when leaving the song.
  Future<void> flush() async {
    if (_pendingSave?.isActive ?? false) {
      _pendingSave!.cancel();
      await _saveDraft();
    }
  }

  /// A change the user can undo. Changes in a row with the same [group] undo together.
  void _edit(SyncSession next, {Object? group}) {
    if (identical(next, state)) return;
    if (group == null || group != _group) {
      _past.add(state);
      if (_past.length > _historyLimit) _past.removeAt(0);
      _future.clear();
      _group = group;
      _historyChanged();
    }
    _keep(next);
  }

  /// Moving about, or finishing a step that is already in the history.
  void _go(SyncSession next) {
    _group = null;
    _keep(next);
  }

  /// Different lyrics altogether: there is no going back to the old ones here.
  void _replaceAll(SyncSession next) {
    _forget();
    _keep(next);
  }

  void _keep(SyncSession next) {
    state = next;
    _pendingSave?.cancel();
    _pendingSave = Timer(_saveDelay, _saveDraft);
  }

  void undo() => _travel(_past, _future);

  void redo() => _travel(_future, _past);

  void _travel(List<SyncSession> from, List<SyncSession> to) {
    if (from.isEmpty) return;
    to.add(state);
    _go(from.removeLast().startEditing(null));
    _historyChanged();
  }

  void _forget() {
    _past.clear();
    _future.clear();
    _group = null;
    _historyChanged();
  }

  void _historyChanged() =>
      ref.read(syncHistoryProvider.notifier).update(canUndo: _past.isNotEmpty, canRedo: _future.isNotEmpty);

  Future<void> _saveDraft() async {
    final song = _song;
    if (song == null) return;
    final drafts = ref.read(draftStoreProvider);
    if (!state.hasText) {
      await drafts.delete(song);
    } else {
      await drafts.save(song, state);
    }
    final known = ref.read(draftIdentitiesProvider).value?.contains(song.identity);
    if (known != state.hasText) ref.invalidate(draftIdentitiesProvider);
  }

  /// Typed or pasted lyrics. LRC keeps its timestamps; anything else is taken as plain lyrics.
  void input(String content) =>
      _replaceAll(hasTimestamps(content) ? SyncSession.fromText(content) : state.withPlainText(content));

  void clear() => _replaceAll(const SyncSession());

  /// Lyrics auto-sync wrote from the song, already timed; undo takes them away again.
  void useDraft(List<LyricLine> lines) => _edit(SyncSession(lines: lines, loadedSynced: true));

  /// Lyrics fetched online replace the current ones, keeping their timing, singers and credit.
  void useFetched(FetchedLyrics fetched) => _replaceAll(SyncSession.fromText(fetched.content, credit: fetched.credit));

  void setMode(SyncMode mode) {
    if (mode == state.mode) return;
    _forget();
    state = state.withMode(mode);
  }

  // Line by line

  void next() => _edit(state.next(_stampTime));

  void previous() => _edit(state.previous());

  void jumpTo(int index) {
    final time = state.lines[index].time;
    if (time == null) return;
    _go(state.focus(index));
    _player.seek(time);
  }

  void nudge(int index, double delta) {
    final time = state.lines[index].time;
    if (time == null) return;
    final duration = ref.read(playerProvider).duration;
    final target = _round2((time + delta).clamp(0, duration).toDouble());
    final applied = _round2(target - time);
    if (applied == 0) return;
    _edit(state.nudge(index, applied));
    _player.seek(target);
  }

  void startEditing(int? index) {
    _group = null;
    state = state.startEditing(index);
  }

  void rename(int index, String text) {
    final group = ('rename', index);
    final before = _group == group ? _past.last : state;
    _edit(state.rename(index, text, from: before.lines[index].words), group: group);
  }

  // Word by word

  void track(double position) => _edit(state.track(position, _stampTime), group: 'track');

  void finishTrack() => _go(state.finishTrack());

  void resetCurrentLine() {
    final start = state.current?.firstWordTime;
    if (start != null) _player.seek(start);
    _edit(state.resetCurrentWords());
  }

  void holdStart() => _edit(state.holdStart(_stampTime));

  /// The other half of [holdStart]: one held word is one undo.
  void holdEnd() => _go(state.holdEnd(_stampTime));

  void goToLine(int index) {
    final start = state.lines[index].firstWordTime;
    if (start != null) _player.seek(start);
    _go(state.goToLine(index));
  }

  // One word at a time

  void nudgeWordStart(int index, double delta) => _edit(state.nudgeWordStart(index, delta));

  void nudgeWordEnd(int index, double delta) => _edit(state.nudgeWordEnd(index, delta));

  void splitWord(int index, int at) => _edit(state.split(index, at));

  void joinWord(int index) => _edit(state.join(index));

  void shiftAll(double delta) => _edit(state.shiftAll(delta));

  /// Auto-sync's times, as one step that undo takes back.
  void useLineTimes(List<double?> times) => _edit(state.withLineTimes(times));

  void useWordTimes(List<List<(double, double)>?> times) => _edit(state.withWordTimes(times));

  /// The song being synced, for auto-sync to listen to.
  Song? get song => _song;

  // Singers and background vocals

  void tagSinger(int index, String? singer) => _edit(state.tagSinger(index, singer));

  void toggleBackground(int index) => _edit(state.toggleBackground(index));

  void renameSinger(String id, String name) => _edit(state.renameSinger(id, name));

  // Shared

  void editLine(LineEdit edit, {String text = ''}) => _edit(state.editLine(edit, text: text));

  static double _round2(double n) => (n * 100).roundToDouble() / 100;
}
