# LRC Generator (mobile)

The Android version of `../lrc-generator-main`. Instead of uploading a song and pasting lyrics, the app lists the songs on the phone, shows which already have lyrics, and saves synced lyrics back next to them.

## Flow

1. **Library**: asks for storage access, lists every song with a lyrics badge (`Synced · .lrc`, `Synced · .ttml`, `Plain · Tags`, `No lyrics`), filters, or pick one song from files.
2. **Song**: player, the stored lyrics (or an unfinished sync to resume), **Fetch lyrics** from LRC.RED, Unison and LRCLIB, or paste/type, then *Line-By-Line* or *Word-By-Word*.
3. **Sync**: ↑/↓ per line; word by word by sliding or by **holding** a button per word. Tag singers and background vocals per line.
4. **Preview**: full-screen karaoke view (duets, background vocals, word fill), tap to seek, shift all timings, **share a lyrics card**.
5. **Save**: LRC, TTML or SRT — next to the song, into its tags (LRC), save as, share or copy.
6. **Settings**: storage access, theme, word sync method, **tap timing** (calibrate your reaction time), lyrics sources, About the developer.

Also: drafts are saved as you sync, other apps can "Open with" LRC Generator, album art in the list.

## Library index

Big libraries open instantly: each song's lyrics status (not the lyrics) is kept in `library_index.json`. On launch the cached list shows at once, then a background refresh re-checks only songs whose audio file changed (MediaStore modified time and size) or whose `.lrc`/`.ttml` changed, 40 at a time on a background thread in `MediaBridge.kt`. Saving lyrics updates that song's entry straight away.

## Formats

- **LRC**: line timing, and enhanced `<mm:ss.xx>` word timing. Syllables are written without spaces between them, explicit word ends are kept.
- **TTML** (Apple Music / Better Lyrics): `<p>` per line with `ttm:agent` singers, `<span>` per word or syllable, `ttm:role="x-bg"` background vocals. Read and written.
- **SRT**: subtitles for lyric videos (export only).

## Tap timing

Everyone taps a little after they hear a sound, and phones add audio delay. *Settings → Tap timing → Calibrate* plays a click track through the same player used for syncing and records where taps land on its clock, so the measured delay (median, stray taps ignored) is exactly the error stamps would have. Every new stamp is moved earlier by it.

## Code layout

```
lib/
  domain/        Pure Dart. No Flutter, no plugins.
    entities/      Song, LyricLine/Word, StoredLyrics, LrcMeta
    lrc/           parse and build LRC, timestamp formatting
    sync/          SyncSession: every sync action as an immutable state change
    export/        SRT subtitles
    repositories/  interfaces the app needs: SongLibrary, StoragePermission, LyricsStore, LyricsSearch,
                   DraftStore, SettingsStore, ArtworkSource, IncomingAudio, AudioFilePicker, AudioPlayer, ImageShare
  data/          Implementations: Android (MediaStore, tags, intents, art), lyrics providers (remote/),
                 drafts as JSON files, settings in prefs
  core/          Theme and the shadcn components ported from the web app (button, card, badge, button group)
  presentation/  Screens, widgets, and Riverpod controllers per feature
    providers.dart  the one place where interfaces are bound to implementations
android/.../MediaBridge.kt   MediaStore songs and art, jaudiotagger lyrics tags, "Open with" intents
```

Rules: widgets only read state and call controller methods. Controllers connect the domain to the player and storage. Logic that can be a pure function lives in `domain/` and has a test.

## Run

```
flutter pub get
flutter test
flutter run            # on an Android device
```

## Releasing

Package name: `in.alien501.lrcgen` (Android does not allow `-` in package names).

`.github/workflows/release.yml` builds signed APKs and publishes them as a GitHub release when a version tag is pushed:

```
git tag v1.0.0
git push origin v1.0.0
```

It can also be started by hand from the Actions tab with a version number. Each release has a universal APK and smaller per-ABI ones (`arm64-v8a` fits most phones), plus `SHA256SUMS.txt`.

Add these repository secrets first (Settings → Secrets and variables → Actions):

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the keystore, base64 encoded: `base64 -i upload-keystore.jks \| pbcopy` |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
| `ANDROID_KEY_ALIAS` | the key alias |
| `ANDROID_KEY_PASSWORD` | the key password |

To sign release builds on your own machine, create `android/key.properties` (git ignores it):

```
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Without it, `flutter build apk --release` still works but is signed with the debug key. Keep the same keystore for every release: Android only installs an update signed with the key the app was first installed with.

`.github/workflows/ci.yml` runs the analyzer and tests on every push and pull request.

## Notes

- Storage: reading `.lrc` files and writing next to songs needs **All files access** on Android 11+ (`MANAGE_EXTERNAL_STORAGE`). Google Play only allows that permission for some app categories; a Play release may need a declaration, or a switch to MediaStore write requests plus the system folder picker.
- Lyrics tags are written with jaudiotagger (MP3, FLAC, M4A, OGG and others).
- iOS is not wired up yet: `MediaBridge` exists only on Android.

## Lyrics sources

Fetched lyrics come from [LRC.RED](https://lrc.red), [Unison](https://unison.betterlyrics.org) and [LRCLIB](https://lrclib.net). Each lyric carries its credit and it is shown wherever the lyrics are (song screen, sync screens, preview, shared cards). Unison's data license allows personal use, non-profits and open-source apps whose full source is public under an OSI license, and requires crediting Unison and the submitter.

## Backlog

- Tap anywhere (and volume key) to mark the next line, with haptics.
- Word timing from LRCLIB's Lyricsfile (its search only gives line timing today).
