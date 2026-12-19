import '../entities/lyrics_status.dart';

final _lrcStamp = RegExp(r'\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]|<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>');
final _ttmlTiming = RegExp(r'''<(?:\w+:)?(?:p|span)\b[^>]*\bbegin\s*=''');

/// Whether lyrics are timed, without parsing them: a timestamp anywhere is enough.
/// Used for library badges, where thousands of songs are checked. `MediaBridge.kt` uses the same patterns.
LyricsTiming detectTiming(String text) {
  if (text.trim().isEmpty) return LyricsTiming.none;
  return _lrcStamp.hasMatch(text) || _ttmlTiming.hasMatch(text) ? LyricsTiming.synced : LyricsTiming.plain;
}
