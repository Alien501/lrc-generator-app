import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../../domain/entities/song.dart';
import '../../domain/repositories/audio_file_picker.dart';

/// Uses the system file picker, which hands back a copy of the file in the app's cache.
class FilePickerAudioPicker implements AudioFilePicker {
  @override
  Future<Song?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    final path = file?.path;
    if (file == null || path == null) return null;
    return Song.fromFile(path: path, title: p.basenameWithoutExtension(file.name), isCopy: true);
  }
}
