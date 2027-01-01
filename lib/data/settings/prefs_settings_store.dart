import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/entities/appearance.dart';
import '../../domain/entities/share_card_style.dart';
import '../../domain/repositories/settings_store.dart';

/// One preference key per setting, so adding a setting never breaks the ones already saved.
class PrefsSettingsStore implements SettingsStore {
  final _prefs = SharedPreferencesAsync();

  @override
  Future<AppSettings> load() async {
    const defaults = AppSettings();
    return AppSettings(
      appearance: Appearance.values.asNameMap()[await _prefs.getString('appearance')] ?? defaults.appearance,
      wordSyncMethod:
          WordSyncMethod.values.asNameMap()[await _prefs.getString('wordSyncMethod')] ?? defaults.wordSyncMethod,
      wordGuideSeen: await _prefs.getBool('wordGuideSeen') ?? defaults.wordGuideSeen,
      reactionOffsetMs: await _prefs.getInt('reactionOffsetMs') ?? defaults.reactionOffsetMs,
      shareCard: ShareCardStyle(
        background:
            CardBackground.values.asNameMap()[await _prefs.getString('card.background')] ??
            defaults.shareCard.background,
        shape: CardShape.values.asNameMap()[await _prefs.getString('card.shape')] ?? defaults.shareCard.shape,
        showArtwork: await _prefs.getBool('card.showArtwork') ?? defaults.shareCard.showArtwork,
        showDetails: await _prefs.getBool('card.showDetails') ?? defaults.shareCard.showDetails,
      ),
      lockScreenLyrics: await _prefs.getBool('lockScreenLyrics') ?? defaults.lockScreenLyrics,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _prefs.setString('appearance', settings.appearance.name);
    await _prefs.setString('wordSyncMethod', settings.wordSyncMethod.name);
    await _prefs.setBool('wordGuideSeen', settings.wordGuideSeen);
    await _prefs.setInt('reactionOffsetMs', settings.reactionOffsetMs);
    await _prefs.setString('card.background', settings.shareCard.background.name);
    await _prefs.setString('card.shape', settings.shareCard.shape.name);
    await _prefs.setBool('card.showArtwork', settings.shareCard.showArtwork);
    await _prefs.setBool('card.showDetails', settings.shareCard.showDetails);
    await _prefs.setBool('lockScreenLyrics', settings.lockScreenLyrics);
  }
}
