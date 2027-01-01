import '../speech/speech_model.dart';

/// Downloaded speech models on the phone, so the user can see what takes space and remove it.
abstract interface class SpeechModelStore {
  /// Installed size on disk in bytes, by [SpeechModel.file].
  Future<Map<String, int>> installed();

  /// Progress from 0 to 1. Ends once the file is checked and unpacked; a failed download leaves nothing behind.
  Stream<double> download(SpeechModel model);

  Future<void> delete(SpeechModel model);

  /// Where an installed model is on the phone, or null when it isn't downloaded.
  Future<String?> pathOf(SpeechModel model);
}
