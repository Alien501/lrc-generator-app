import 'dart:typed_data';

abstract interface class ImageShare {
  /// Opens the share sheet with a PNG named [name].png.
  Future<void> sharePng(Uint8List png, String name);
}
