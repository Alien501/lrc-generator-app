import 'dart:typed_data';

import '../entities/lyric_line.dart';
import '../entities/song.dart';
import '../video/lyric_video.dart';

/// What a lyric video shows: the song, its cover, and its timed lines (see `videoLines`).
class VideoRequest {
  const VideoRequest({required this.song, required this.lines, required this.shape, required this.style, this.cover});

  final Song song;
  final List<LyricLine> lines;
  final VideoShape shape;
  final VideoStyle style;
  final Uint8List? cover;
}

abstract interface class VideoMaker {
  /// How the video looks [time] seconds into the song, as a picture.
  Future<Uint8List> still(VideoRequest request, double time);

  /// Makes the part from [start] to [end] seconds, reporting the share done. Returns the MP4's path, or null when
  /// [cancel] stopped it.
  Future<String?> make(
    VideoRequest request, {
    required double start,
    required double end,
    required void Function(double) onProgress,
  });

  Future<void> cancel();
}
