import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/export_format.dart';
import '../../domain/entities/lrc_meta.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/srt_builder.dart';
import '../../domain/formats/lrc_builder.dart';
import '../../domain/formats/ttml_builder.dart';
import '../player/player_controller.dart';
import '../library/library_controller.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';

final saveActionsProvider = Provider(SaveActions.new);

/// The ways a finished sync leaves the app. Saving a file ends the draft; sharing and copying do not.
class SaveActions {
  SaveActions(this._ref);

  final Ref _ref;

  String render(ExportFormat format, LrcMeta meta) {
    final session = _ref.read(syncProvider);
    return switch (format) {
      ExportFormat.lrc => buildLrc(session.lines, session.mode, meta),
      ExportFormat.ttml => buildTtml(
        session.lines,
        session.mode,
        singers: session.singers,
        duration: _ref.read(playerProvider).duration,
      ),
      ExportFormat.srt => buildSrt(session.lines, session.mode),
    };
  }

  Future<String> saveBesideSong(Song song, ExportFormat format, LrcMeta meta) async {
    final path = await _ref
        .read(lyricsStoreProvider)
        .saveBesideSong(song, render(format, meta), extension: format.extension);
    await _finished(song);
    return path;
  }

  Future<void> embedInTags(Song song, LrcMeta meta) async {
    await _ref.read(lyricsStoreProvider).embedInTags(song, render(ExportFormat.lrc, meta));
    await _finished(song);
  }

  Future<bool> saveAs(Song song, ExportFormat format, LrcMeta meta) async {
    final saved = await _ref.read(lyricsStoreProvider).saveAs(song, render(format, meta), extension: format.extension);
    if (saved) await _ref.read(syncProvider.notifier).discardDraft();
    return saved;
  }

  Future<void> share(Song song, ExportFormat format, LrcMeta meta) =>
      _ref.read(lyricsStoreProvider).share(song, render(format, meta), extension: format.extension);

  Future<void> copy(ExportFormat format, LrcMeta meta) => Clipboard.setData(ClipboardData(text: render(format, meta)));

  Future<void> _finished(Song song) async {
    _ref.invalidate(storedLyricsProvider(song));
    await _ref.read(libraryProvider.notifier).refreshSong(song);
    await _ref.read(syncProvider.notifier).discardDraft();
  }
}
