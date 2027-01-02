import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/android/android_lyrics_status_scanner.dart';
import '../data/android/device_lyrics_store.dart';
import '../data/android/intent_incoming_audio.dart';
import '../data/android/media_artwork.dart';
import '../data/video/android_video_maker.dart';
import '../data/android/media_channel.dart';
import '../data/android/android_now_playing.dart';
import '../data/android/media_store_song_library.dart';
import '../data/android/storage_access.dart';
import '../data/android/window_screen_awake.dart';
import '../data/drafts/file_draft_store.dart';
import '../data/platform/file_picker_audio_picker.dart';
import '../data/platform/just_audio_player.dart';
import '../data/library/file_library_cache.dart';
import '../data/remote/lrc_red_search.dart';
import '../data/remote/lrclib_search.dart';
import '../data/remote/remote_json.dart';
import '../data/remote/unison_search.dart';
import '../data/remote/website_update_feed.dart';
import '../data/settings/prefs_settings_store.dart';
import '../data/speech/file_speech_model_store.dart';
import '../data/speech/tinyasr_recognizer.dart';
import '../data/platform/share_plus_image_share.dart';
import '../domain/entities/lyrics_status.dart';
import '../domain/entities/song.dart';
import '../domain/repositories/artwork_source.dart';
import '../domain/repositories/video_maker.dart';
import '../domain/repositories/audio_file_picker.dart';
import '../domain/repositories/audio_player.dart';
import '../domain/repositories/draft_store.dart';
import '../domain/repositories/image_share.dart';
import '../domain/repositories/incoming_audio.dart';
import '../domain/repositories/library_cache.dart';
import '../domain/repositories/lyrics_search.dart';
import '../domain/repositories/lyrics_status_scanner.dart';
import '../domain/repositories/lyrics_store.dart';
import '../domain/repositories/now_playing_source.dart';
import '../domain/repositories/screen_awake.dart';
import '../domain/repositories/settings_store.dart';
import '../domain/repositories/song_library.dart';
import '../domain/repositories/speech_model_store.dart';
import '../domain/repositories/speech_recognizer.dart';
import '../domain/repositories/storage_permission.dart';
import '../domain/repositories/update_feed.dart';

/// The only place that knows which implementation backs each domain interface.

final _mediaChannelProvider = Provider((ref) => MediaChannel());

final storagePermissionProvider = Provider<StoragePermission>((ref) => StorageAccess(ref.watch(_mediaChannelProvider)));

final songLibraryProvider = Provider<SongLibrary>((ref) => MediaStoreSongLibrary(ref.watch(_mediaChannelProvider)));

final screenAwakeProvider = Provider<ScreenAwake>((ref) => WindowScreenAwake(ref.watch(_mediaChannelProvider)));

final lyricsStatusScannerProvider = Provider<LyricsStatusScanner>(
  (ref) => AndroidLyricsStatusScanner(ref.watch(_mediaChannelProvider)),
);

final libraryCacheProvider = Provider<LibraryCache>((ref) => FileLibraryCache());

final lyricsStoreProvider = Provider<LyricsStore>((ref) => DeviceLyricsStore(ref.watch(_mediaChannelProvider)));

final artworkSourceProvider = Provider<ArtworkSource>((ref) => MediaArtwork(ref.watch(_mediaChannelProvider)));

final incomingAudioProvider = Provider<IncomingAudio>((ref) => IntentIncomingAudio(ref.watch(_mediaChannelProvider)));

final audioFilePickerProvider = Provider<AudioFilePicker>((ref) => FilePickerAudioPicker());

final draftStoreProvider = Provider<DraftStore>((ref) => FileDraftStore());

final imageShareProvider = Provider<ImageShare>((ref) => SharePlusImageShare());

final videoMakerProvider = Provider<VideoMaker>((ref) => AndroidVideoMaker(ref.watch(_mediaChannelProvider)));

final settingsStoreProvider = Provider<SettingsStore>((ref) => PrefsSettingsStore());

final _androidNowPlayingProvider = Provider((ref) => AndroidNowPlaying());

final nowPlayingSourceProvider = Provider<NowPlayingSource>((ref) => ref.watch(_androidNowPlayingProvider));

final lyricGlancesProvider = Provider<LyricGlances>((ref) => ref.watch(_androidNowPlayingProvider));

final speechModelStoreProvider = Provider<SpeechModelStore>((ref) => FileSpeechModelStore());

final speechRecognizerProvider = Provider<SpeechRecognizer>(
  (ref) => TinyAsrRecognizer(ref.watch(_mediaChannelProvider)),
);

final lyricsSearchesProvider = Provider<List<LyricsSearch>>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  final remote = RemoteJson(client);
  return [LrcRedSearch(remote), UnisonSearch(remote), LrclibSearch(remote)];
});

final updateFeedProvider = Provider<UpdateFeed>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return WebsiteUpdateFeed(client);
});

final audioPlayerProvider = Provider<AudioPlayer>((ref) {
  final player = JustAudioPlayer();
  ref.onDispose(player.dispose);
  return player;
});

/// A second player for the tap calibration, so it never replaces the song that is loaded.
final calibrationPlayerProvider = Provider.autoDispose<AudioPlayer>((ref) {
  final player = JustAudioPlayer();
  ref.onDispose(player.dispose);
  return player;
});

/// One song's full lyrics, for when it is opened. The library list uses the index instead.
final storedLyricsProvider = FutureProvider.family<StoredLyrics, Song>(
  (ref, song) => ref.watch(lyricsStoreProvider).find(song),
);

/// Which songs have an unfinished sync, by [Song.identity].
final draftIdentitiesProvider = FutureProvider<Set<String>>((ref) => ref.watch(draftStoreProvider).identities());

/// Thumbnail-sized cover art; dropped when its tile scrolls away.
final artworkProvider = FutureProvider.autoDispose.family<Uint8List?, Song>(
  (ref, song) => ref.watch(artworkSourceProvider).artwork(song, size: 192),
);

/// Larger cover art for shared lyric cards.
final cardArtworkProvider = FutureProvider.autoDispose.family<Uint8List?, Song>(
  (ref, song) => ref.watch(artworkSourceProvider).artwork(song, size: 720),
);
