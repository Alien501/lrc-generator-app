# Architecture

## Code layout

```
lib/
  domain/        Pure Dart. No Flutter, no plugins.
    entities/      Song, LyricLine/Word, StoredLyrics, LrcMeta
    formats/       parse and build LRC and TTML, build SRT, timestamp formatting
    sync/          SyncSession: every sync action as an immutable state change; editing single words
    batch/         which search results are sure matches, and what gets saved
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

## Library index

Big libraries open instantly: each song's lyrics status (not the lyrics) is kept in `library_index.json`. On launch the cached list shows at once, then a background refresh re-checks only songs whose audio file changed (MediaStore modified time and size) or whose `.lrc`/`.ttml` changed, 40 at a time on a background thread in `MediaBridge.kt`. Saving lyrics updates that song's entry straight away.

## Batch download

Songs are looked up one at a time, with a short pause between them, and a longer one when a server asks for it. Lyrics are saved without asking only when title, artist and version match and the length is within 2 seconds; anything else waits for review. The rules are in `domain/batch/song_match.dart`, the run itself in `presentation/batch/batch_controller.dart`.

## Formats

- **LRC**: line timing, and enhanced `<mm:ss.xx>` word timing. Syllables are written without spaces between them, explicit word ends are kept. `v1:` singer marks and `[bg: …]` rows are read as singers and background vocals.
- **TTML** (Apple Music / Better Lyrics): `<p>` per line with `ttm:agent` singers, `<span>` per word or syllable, `ttm:role="x-bg"` background vocals. Read and written.
- **SRT**: subtitles for lyric videos (export only).

## Tap timing

Everyone taps a little after they hear a sound, and phones add audio delay. *Settings → Tap timing → Calibrate* plays a click track through the same player used for syncing and records where taps land on its clock, so the measured delay (median, stray taps ignored) is exactly the error stamps would have. Every new stamp is moved earlier by it.

## Platform notes

- Storage: reading `.lrc` files and writing next to songs needs **All files access** on Android 11+ (`MANAGE_EXTERNAL_STORAGE`). Google Play only allows that permission for some app categories; a Play release may need a declaration, or a switch to MediaStore write requests plus the system folder picker.
- Lyrics tags are written with jaudiotagger (MP3, FLAC, M4A, OGG and others).
- iOS is not wired up yet: `MediaBridge` exists only on Android.

## Lyrics sources

Fetched lyrics come from [LRC.RED](https://lrc.red), [Unison](https://unison.betterlyrics.org) and [LRCLIB](https://lrclib.net). Each lyric carries its credit and it is shown wherever the lyrics are (song screen, sync screens, preview, shared cards). Unison's data license allows personal use, non-profits and open-source apps whose full source is public under an OSI license, and requires crediting Unison and the submitter.

## Backlog

- Tap anywhere (and volume key) to mark the next line, with haptics.
- Word timing from LRCLIB's Lyricsfile (its search only gives line timing today).
