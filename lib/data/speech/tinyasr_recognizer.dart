import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/auto_sync/line_aligner.dart';
import '../../domain/repositories/speech_recognizer.dart';
import '../android/media_channel.dart';

/// TinyASR (native/speech), in its own isolate so listening to a song never holds up the screen.
class TinyAsrRecognizer implements SpeechRecognizer {
  TinyAsrRecognizer(this._media, {this.library = 'libspeech.so'});

  final MediaChannel _media;

  /// The built native/speech library; on Android the APK carries it under this name.
  final String library;

  @override
  Stream<Listening> listen({
    required String songPath,
    required String modelPath,
    required String voiceDetectionPath,
    required String language,
    String hint = '',
  }) {
    Isolate? worker;
    File? audio;
    late final StreamController<Listening> events;

    Future<void> stop() async {
      worker?.kill(priority: Isolate.immediate);
      worker = null;
      if (await audio?.exists() ?? false) await audio!.delete();
    }

    Future<void> start() async {
      try {
        audio = File(
          p.join((await getTemporaryDirectory()).path, 'speech_${DateTime.now().microsecondsSinceEpoch}.f32'),
        );
        // The library's own decoder first: Android's took most of a minute per song, in per-frame calls. Android's
        // stays for the formats it doesn't read, like Opus.
        final path = audio!.path;
        final decoded =
            await Isolate.run(_decoding(library, songPath, path)) ?? await _media.decodeForSpeech(songPath, path);
        if (events.isClosed) {
          await stop();
          return;
        }
        final messages = ReceivePort();
        worker = await Isolate.spawn(
          _listen,
          _Job(
            reply: messages.sendPort,
            library: library,
            audio: audio!.path,
            samples: decoded.samples,
            peak: decoded.peak,
            model: modelPath,
            vad: voiceDetectionPath,
            language: language,
            hint: hint,
          ),
          onError: messages.sendPort,
        );
        await for (final message in messages) {
          switch (message) {
            case double progress:
              events.add(ListeningProgress(progress));
            case List<Object?> words when message.isNotEmpty && message.first is String:
              // An uncaught error in the isolate arrives as [error, stack].
              throw StateError(words.first! as String);
            case List<Object?> words:
              events.add(
                ListeningDone([for (final w in words.cast<(String, double, double)>()) HeardWord(w.$1, w.$2, w.$3)]),
              );
              messages.close();
            case String error:
              throw StateError(error);
          }
        }
      } catch (error, stack) {
        if (!events.isClosed) events.addError(error, stack);
      } finally {
        await stop();
        if (!events.isClosed) await events.close();
      }
    }

    events = StreamController<Listening>(onListen: start, onCancel: stop);
    return events.stream;
  }
}

class _Job {
  const _Job({
    required this.reply,
    required this.library,
    required this.audio,
    required this.samples,
    required this.peak,
    required this.model,
    required this.vad,
    required this.language,
    required this.hint,
  });

  final SendPort reply;
  final String library;
  final String audio;
  final int samples;
  final double peak;
  final String model;
  final String vad;
  final String language;
  final String hint;
}

/// Runs in the worker isolate: feeds the song to TinyASR a second at a time and sends back progress, then the words.
void _listen(_Job job) {
  final lib = _TinyAsr(DynamicLibrary.open(job.library));
  final memory = Arena();
  final error = memory<Uint8>(512).cast<Utf8>();
  final pcm = memory<Float>(_second);
  Pointer<Void> models = nullptr, file = nullptr;
  try {
    models = lib.loadFile(
      job.model.toNativeUtf8(allocator: memory),
      job.vad.toNativeUtf8(allocator: memory),
      error,
      512,
    );
    if (models == nullptr) return job.reply.send('The speech model could not be loaded: ${error.toDartString()}');
    lib.setThreads(models, math.min(4, Platform.numberOfProcessors));
    // Beam 1 (greedy) is what was measured: as accurate as the default 4 on songs, and about a third faster.
    file = lib.fileNew(models, job.language.toNativeUtf8(allocator: memory), 1, error, 512);
    if (file == nullptr) return job.reply.send(error.toDartString());
    if (job.hint.trim().isNotEmpty) {
      // The lyrics, at the weight tested: the model leans towards their words where it is unsure.
      lib.fileSetContext(file, nullptr, job.hint.toNativeUtf8(allocator: memory), nullptr, 0);
    }

    // Quiet recordings are brought up to full level; the model hears them better.
    final gain = job.peak > 0 ? math.min(20.0, 0.9 / job.peak) : 1.0;
    final words = <(String, double, double)>[];
    void drain() {
      for (var next = lib.fileNext(file); next != nullptr; next = lib.fileNext(file)) {
        for (final word in jsonDecode(next.toDartString()) as List<Object?>) {
          final w = word! as Map<String, Object?>;
          words.add((w['text']! as String, (w['start']! as num).toDouble(), (w['end']! as num).toDouble()));
        }
      }
    }

    final input = File(job.audio).openSync();
    try {
      var sent = 0;
      while (true) {
        final bytes = input.readSync(_second * 4);
        if (bytes.isEmpty) break;
        final samples = bytes.buffer.asFloat32List(bytes.offsetInBytes, bytes.length ~/ 4);
        final target = pcm.asTypedList(samples.length);
        for (var i = 0; i < samples.length; i++) {
          target[i] = samples[i] * gain;
        }
        lib.filePush(file, pcm, samples.length);
        drain();
        sent += samples.length;
        job.reply.send(job.samples == 0 ? 0.0 : math.min(1.0, sent / job.samples));
      }
    } finally {
      input.closeSync();
    }
    lib.fileFinish(file);
    drain();
    job.reply.send(words);
  } finally {
    lib.fileFree(file);
    lib.free(models);
    memory.releaseAll();
  }
}

const _second = 16000;

/// [_decode] as a task for another isolate. Made out here because a closure inside `listen` would carry that scope,
/// stream and all, which can't be sent.
({int samples, double peak})? Function() _decoding(String library, String song, String out) =>
    () => _decode(library, song, out);

/// The song as the speech model reads it, written to [out]; null for a format the library doesn't read.
({int samples, double peak})? _decode(String library, String song, String out) {
  final decode = DynamicLibrary.open(library)
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint64>, Pointer<Float>, Pointer<Utf8>, Size),
        int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint64>, Pointer<Float>, Pointer<Utf8>, int)
      >('speech_decode');
  return using((memory) {
    final samples = memory<Uint64>();
    final peak = memory<Float>();
    final error = memory<Uint8>(512).cast<Utf8>();
    final result = decode(
      song.toNativeUtf8(allocator: memory),
      out.toNativeUtf8(allocator: memory),
      samples,
      peak,
      error,
      512,
    );
    return switch (result) {
      0 => (samples: samples.value, peak: peak.value),
      1 => null,
      _ => throw StateError(error.toDartString()),
    };
  });
}

/// The few functions of tinyasr.h that auto-sync uses.
class _TinyAsr {
  _TinyAsr(DynamicLibrary lib)
    : loadFile = lib
          .lookupFunction<
            Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Size),
            Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int)
          >('tinyasr_load_file'),
      setThreads = lib.lookupFunction<Void Function(Pointer<Void>, Uint32), void Function(Pointer<Void>, int)>(
        'tinyasr_set_threads',
      ),
      free = lib.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>('tinyasr_free'),
      fileNew = lib
          .lookupFunction<
            Pointer<Void> Function(Pointer<Void>, Pointer<Utf8>, Uint32, Pointer<Utf8>, Size),
            Pointer<Void> Function(Pointer<Void>, Pointer<Utf8>, int, Pointer<Utf8>, int)
          >('tinyasr_file_new'),
      fileSetContext = lib
          .lookupFunction<
            Void Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Float),
            void Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, double)
          >('tinyasr_file_set_context'),
      filePush = lib
          .lookupFunction<
            Void Function(Pointer<Void>, Pointer<Float>, Size),
            void Function(Pointer<Void>, Pointer<Float>, int)
          >('tinyasr_file_push'),
      fileNext = lib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>), Pointer<Utf8> Function(Pointer<Void>)>(
        'tinyasr_file_next',
      ),
      fileFinish = lib.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
        'tinyasr_file_finish',
      ),
      fileFree = lib.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>('tinyasr_file_free');

  final Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int) loadFile;
  final void Function(Pointer<Void>, int) setThreads;
  final void Function(Pointer<Void>) free;
  final Pointer<Void> Function(Pointer<Void>, Pointer<Utf8>, int, Pointer<Utf8>, int) fileNew;
  final void Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, double) fileSetContext;
  final void Function(Pointer<Void>, Pointer<Float>, int) filePush;
  final Pointer<Utf8> Function(Pointer<Void>) fileNext;
  final void Function(Pointer<Void>) fileFinish;
  final void Function(Pointer<Void>) fileFree;
}
