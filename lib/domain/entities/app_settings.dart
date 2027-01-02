import 'appearance.dart';
import 'share_card_style.dart';

enum WordSyncMethod {
  slide('Slide'),
  hold('Hold');

  const WordSyncMethod(this.label);

  final String label;
}

class AppSettings {
  const AppSettings({
    this.appearance = Appearance.system,
    this.wordSyncMethod = WordSyncMethod.hold,
    this.wordGuideSeen = false,
    this.reactionOffsetMs = 0,
    this.shareCard = const ShareCardStyle(),
    this.lockScreenLyrics = false,
  });

  final Appearance appearance;
  final WordSyncMethod wordSyncMethod;

  /// Whether "How to sync" has been shown once for word by word.
  final bool wordGuideSeen;

  /// How late the user's taps land; every new stamp is moved this much earlier.
  final int reactionOffsetMs;

  final ShareCardStyle shareCard;

  /// Lyrics for music in other apps, on the lock screen and in the widget.
  final bool lockScreenLyrics;

  /// The moment a tap at [playerTime] really meant.
  double stampTime(double playerTime) => (playerTime - reactionOffsetMs / 1000).clamp(0, double.infinity).toDouble();

  AppSettings copyWith({
    Appearance? appearance,
    WordSyncMethod? wordSyncMethod,
    bool? wordGuideSeen,
    int? reactionOffsetMs,
    ShareCardStyle? shareCard,
    bool? lockScreenLyrics,
  }) => AppSettings(
    appearance: appearance ?? this.appearance,
    wordSyncMethod: wordSyncMethod ?? this.wordSyncMethod,
    wordGuideSeen: wordGuideSeen ?? this.wordGuideSeen,
    reactionOffsetMs: reactionOffsetMs ?? this.reactionOffsetMs,
    shareCard: shareCard ?? this.shareCard,
    lockScreenLyrics: lockScreenLyrics ?? this.lockScreenLyrics,
  );
}
