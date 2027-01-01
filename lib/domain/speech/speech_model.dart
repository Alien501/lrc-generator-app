/// A file that auto-sync downloads on demand from Telegram's TinyASR release (Apache 2.0).
class SpeechModel {
  const SpeechModel({
    required this.file,
    required this.languages,
    required this.size,
    required this.sha256,
    this.voiceDetection = false,
  });

  /// The gzipped name on Hugging Face; it is unpacked after download.
  final String file;
  final List<String> languages;

  /// Download size in bytes.
  final int size;
  final String sha256;

  /// Finds the singing in a recording. Every language needs it.
  final bool voiceDetection;

  static const source = 'https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models';

  Uri get url => Uri.parse('$source/$file');

  /// The unpacked name on the phone.
  String get installedName => file.replaceFirst(RegExp(r'\.gz$'), '');

  String get name => voiceDetection ? 'Voice detection' : languages.join(', ');

  /// TinyASR's codes for [languages], in the same order: the file is named after them ("en-es-it-pt.tzf.gz").
  List<String> get codes => voiceDetection ? const [] : installedName.replaceFirst('.tzf', '').split('-');
}
