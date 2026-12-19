import 'dart:typed_data';

import '../entities/song.dart';

abstract interface class ArtworkSource {
  /// Cover art as encoded image bytes, or null when the song has none.
  Future<Uint8List?> artwork(Song song, {required int size});
}
