import 'dart:typed_data';

import '../../domain/entities/song.dart';
import '../../domain/repositories/artwork_source.dart';
import 'media_channel.dart';

class MediaArtwork implements ArtworkSource {
  MediaArtwork(this._channel);

  final MediaChannel _channel;

  @override
  Future<Uint8List?> artwork(Song song, {required int size}) async {
    try {
      return await _channel.artwork(id: song.id, path: song.path, size: size);
    } on Exception {
      return null;
    }
  }
}
