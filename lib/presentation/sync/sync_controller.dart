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

final syncProvider = NotifierProvider<SyncController, SyncSession>(SyncController.new);

/// Runs a [SyncSession] against the player: stamps use the player's clock, and jumping to a line seeks.
/// Every change the user makes is kept as a draft, so an unfinished sync survives leaving the app.
class SyncController extends Notifier<SyncSession> {
  static const _saveDelay = Duration(milliseconds: 600);

  Song? _song;
  Timer? _pendingSave;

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

  void _edit(SyncSession next) {
    state = next;
    _pendingSave?.cancel();
    _pendingSave = Timer(_saveDelay, _saveDraft);
  }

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
      _edit(hasTimestamps(content) ? SyncSession.fromText(content) : state.withPlainText(content));

  void clear() => _edit(const SyncSession());

  /// Lyrics fetched online replace the current ones, keeping their timing, singers and credit.
  void useFetched(FetchedLyrics fetched) => _edit(SyncSession.fromText(fetched.content, credit: fetched.credit));

  void setMode(SyncMode mode) => state = state.withMode(mode);

  // Line by line

  void next() => _edit(state.next(_stampTime));

  void previous() => _edit(state.previous());

  void jumpTo(int index) {
    final time = state.lines[index].time;
    if (time == null) return;
    _edit(state.focus(index));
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

  void startEditing(int? index) => state = state.startEditing(index);

  void rename(int index, String text) => _edit(state.rename(index, text));

  // Word by word

  void track(double position) => _edit(state.track(position, _stampTime));

  void finishTrack() => _edit(state.finishTrack());

  void resetCurrentLine() {
    final start = state.current?.firstWordTime;
    if (start != null) _player.seek(start);
    _edit(state.resetCurrentWords());
  }

  void holdStart() => _edit(state.holdStart(_stampTime));

  void holdEnd() => _edit(state.holdEnd(_stampTime));

  void undoHold() => _edit(state.undoHold());

  void moveLine(int delta) {
    final target = (state.activeLine + delta).clamp(0, state.lines.length - 1);
    final start = state.lines[target].firstWordTime;
    if (start != null) _player.seek(start);
    _edit(state.goToLine(target));
  }

  void shiftAll(double delta) => _edit(state.shiftAll(delta));

  // Singers and background vocals

  void tagSinger(int index, String? singer) => _edit(state.tagSinger(index, singer));

  void toggleBackground(int index) => _edit(state.toggleBackground(index));

  void renameSinger(String id, String name) => _edit(state.renameSinger(id, name));

  // Shared

  void editBelow(LineEdit edit, {String text = ''}) => _edit(state.editBelow(edit, text: text));

  static double _round2(double n) => (n * 100).roundToDouble() / 100;
}
