import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../domain/repositories/image_share.dart';

class SharePlusImageShare implements ImageShare {
  @override
  Future<void> sharePng(Uint8List png, String name) async {
    final file = File(p.join(Directory.systemTemp.path, '$name.png'));
    await file.writeAsBytes(png);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'image/png')]));
  }
}
