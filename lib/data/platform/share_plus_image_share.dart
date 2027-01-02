import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/repositories/image_share.dart';

class SharePlusImageShare implements ImageShare {
  @override
  Future<void> sharePng(Uint8List png, String name) async {
    final file = File(p.join((await getTemporaryDirectory()).path, '$name.png'));
    await file.writeAsBytes(png);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'image/png')]));
  }

  @override
  Future<void> shareVideo(String path) =>
      SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: 'video/mp4')]));
}
