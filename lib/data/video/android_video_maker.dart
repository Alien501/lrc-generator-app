import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/repositories/video_maker.dart';
import '../../domain/sync/word_timing.dart';
import '../../domain/video/lyric_video.dart';
import '../android/media_channel.dart';

/// Lyric videos drawn and encoded by Android (`video/LyricVideo.kt`), with the audio decoded by native/speech.
class AndroidVideoMaker implements VideoMaker {
  AndroidVideoMaker(this._media, {this.library = 'libspeech.so'});

  final MediaChannel _media;
  final String library;

  @override
  Future<Uint8List> still(VideoRequest request, double time) => _media.videoStill(_scene(request), time);

  @override
  Future<String?> make(
    VideoRequest request, {
    required double start,
    required double end,
    required void Function(double) onProgress,
  }) async {
    final folder = (await getTemporaryDirectory()).path;
    final pcm = p.join(folder, 'video_audio.pcm');
    final out = p.join(folder, '${request.song.fileName}.mp4');
    final audio = await Isolate.run(_decoding(library, request.song.path, start, end, pcm));
    return _media.makeVideo(
      _scene(request),
      song: request.song.path,
      start: start,
      end: end,
      out: out,
      pcm: audio == null ? null : (path: pcm, rate: audio.rate, channels: audio.channels),
      onProgress: onProgress,
    );
  }

  @override
  Future<void> cancel() => _media.cancelVideo();

  /// The scene as MediaBridge reads it. Word times are filled in here, the way the preview fills them.
  Map<String, Object?> _scene(VideoRequest request) => {
    'vertical': request.shape == VideoShape.vertical,
    'list': request.style == VideoStyle.list,
    'title': request.song.title,
    'artist': request.song.artist,
    'cover': request.cover,
    'lines': [
      for (final line in request.lines)
        {
          'start': line.time ?? line.firstWordTime,
          'text': line.text,
          'timed': line.words.any((w) => w.time != null),
          'words': [
            for (final (i, timing) in resolveWordTimings(line).indexed)
              {
                'text': line.words[i].text,
                'start': timing.start,
                'end': timing.end,
                'joinsNext': line.words[i].joinsNext,
              },
          ],
        },
    ],
  };
}

/// [_decodePart] as a task for another isolate, made out here so the closure carries nothing else.
({int rate, int channels})? Function() _decoding(String library, String song, double start, double end, String out) =>
    () => _decodePart(library, song, start, end, out);

/// The part's audio at full quality with the native decoder; null for a format it doesn't read.
({int rate, int channels})? _decodePart(String library, String song, double start, double end, String out) {
  final decode = DynamicLibrary.open(library)
      .lookupFunction<
        Int32 Function(
          Pointer<Utf8>,
          Double,
          Double,
          Pointer<Utf8>,
          Pointer<Uint32>,
          Pointer<Uint32>,
          Pointer<Utf8>,
          Size,
        ),
        int Function(Pointer<Utf8>, double, double, Pointer<Utf8>, Pointer<Uint32>, Pointer<Uint32>, Pointer<Utf8>, int)
      >('speech_decode_part');
  return using((memory) {
    final rate = memory<Uint32>();
    final channels = memory<Uint32>();
    final error = memory<Uint8>(512).cast<Utf8>();
    final result = decode(
      song.toNativeUtf8(allocator: memory),
      start,
      end,
      out.toNativeUtf8(allocator: memory),
      rate,
      channels,
      error,
      512,
    );
    return switch (result) {
      0 => (rate: rate.value, channels: channels.value),
      1 => null,
      _ => throw FileSystemException(error.toDartString(), song),
    };
  });
}
