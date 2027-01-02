import '../auto_sync/line_aligner.dart';

sealed class Listening {
  const Listening();
}

/// How much of the song has been listened to, 0 to 1.
final class ListeningProgress extends Listening {
  const ListeningProgress(this.value);

  final double value;
}

final class ListeningDone extends Listening {
  const ListeningDone(this.words);

  final List<HeardWord> words;
}

/// Hears the words sung in a song, on the phone.
abstract interface class SpeechRecognizer {
  /// Progress, then the words. Cancelling the subscription stops listening.
  ///
  /// [language] is one of the model's codes. [hint] is text the song probably contains (its lyrics): the model leans
  /// towards those words when unsure.
  Stream<Listening> listen({
    required String songPath,
    required String modelPath,
    required String voiceDetectionPath,
    required String language,
    String hint = '',
  });
}
