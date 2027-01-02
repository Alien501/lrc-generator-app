# Architecture

Visual and interaction rules live in [DESIGN.md](../DESIGN.md); the checkable ones run as `test/design_test.dart`.

## Code layout

```
lib/
  domain/        Pure Dart. No Flutter, no plugins.
    entities/      Song, LyricLine/Word, StoredLyrics, LrcMeta, settings and other values
    formats/       parse and build LRC and TTML, build SRT, timestamp formatting
    sync/          SyncSession: every sync action as an immutable state change; editing single words
    library/       the library index and SongView (sort, filters, search)
    batch/         which search results are sure matches, and what gets saved
    now_playing/   which library song another app is playing, which line is being sung
    speech/        the auto-sync speech models: what exists, sizes and checksums
    auto_sync/     matching heard words to the lyrics to time each line, or writing lines from them
    video/         which lines and which part of the song a lyric video shows
    repositories/  interfaces the app needs: SongLibrary, LyricsStore, LyricsSearch, DraftStore, AudioPlayer…
  data/          Implementations of those interfaces
    android/       MediaStore, tags, intents, artwork through the MediaBridge channel
    platform/      plugin adapters: just_audio, file_picker, share_plus
    remote/        lyrics providers and the update feed
    speech/        downloads speech models, checks them and unpacks them
    drafts/ library/ settings/   JSON files and prefs
  core/
    theme/         colours, type, radii (app_colors), ThemeData (app_theme), motion tokens (app_motion)
    ui/            shared widgets: AppButton, AppCard, Segmented, ListRow, choice sheet, icons…
  presentation/  One folder per feature: screen, Riverpod controller, and its widgets/
    common/        widgets more than one feature uses (artwork, back bar, credit line, lyrics view)
    providers.dart the one place where interfaces are bound to implementations
android/.../MediaBridge.kt   MediaStore songs and art, jaudiotagger lyrics tags, "Open with" intents
android/.../nowplaying/      what other apps play, the lock-screen notification and the widget
android/.../speech/          decoding songs for auto-sync
android/.../video/           drawing and encoding lyric videos
native/speech/               TinyASR and the song decoder, built into libspeech.so by the Android build (needs rustup and cargo-ndk)
```

Rules: widgets only read state and call controller methods. Controllers connect the domain to the player and storage. Logic that can be a pure function lives in `domain/` and has a test. Comments say why, not what.

## Motion

All curves and durations come from `core/theme/app_motion.dart`: `easeOut` (0.23, 1, 0.32, 1) for things arriving or leaving, `easeInOut` (0.77, 0, 0.175, 1) for things moving on screen, `sheet` (0.32, 0.72, 0, 1) for bottom sheets. Buttons sink to 0.97 for 120 ms. Anything done many times a minute (next line, hold, word to word) gets `quick` and no movement. With the system's "Remove animations" on, `AppMotion.reduced` keeps the fades and drops the movement.

## Library index

Big libraries open instantly: each song's lyrics status (not the lyrics) is kept in `library_index.json`. On launch the cached list shows at once, then a background refresh re-checks only songs whose audio file changed (MediaStore modified time and size) or whose `.lrc`/`.ttml` changed, 40 at a time on a background thread in `MediaBridge.kt`. Saving lyrics updates that song's entry straight away.

## Batch download

Songs are looked up one at a time, with a short pause between them, and a longer one when a server asks for it. Lyrics are saved without asking only when title, artist and version match and the length is within 2 seconds; anything else waits for review. The rules are in `domain/batch/song_match.dart`, the run itself in `presentation/batch/batch_controller.dart`.

## Lyrics for other players

Android shares what other apps play only with apps allowed to read notifications. `NowPlayingListener` follows the
active media session (the one playing, never our own) and sends the song, its cover and the player's clock over the
`lrc_generator/now_playing` channels. The position is carried forward from the player's last report and its speed,
so lines stay in time without asking the player every frame.

`NowPlayingController` looks up lyrics once per song: the library copy's synced lyrics first (matched by title words,
a shared artist and length within 3 seconds, in `domain/now_playing/track_match.dart`), then the lyrics sources'
sure matches. Possible matches are offered under *Other lyrics*.

Lock-screen lyrics and the widget are one feature: while it is on, the controller works out the line 10 times a
second, 0.3 s early because the lock screen draws a beat late, and sends it only when it changes. `LyricsService`
is a foreground service that shows it as a notification and keeps the Flutter engine running (it is cached in
`MainActivity`, so closing the screen does not stop it); `LyricsWidget` draws the last line saved.

## Auto-sync

*Auto-sync* on the line sync screen times every line from the song itself, as a first draft:

1. `speech_decode` (`native/speech/src/decode.rs`, with [Symphonia](https://github.com/pdeljanov/Symphonia), MPL-2.0)
   decodes the song to 16 kHz mono floats with the bass under 200 Hz cut (the kick drum drowns the voice otherwise)
   into a temporary file. Formats it doesn't read, like Opus, go through `SpeechAudio.kt` and MediaCodec instead, which
   does the same but took 45 to 55 s for a 4½-minute MP3 on a Snapdragon 695 (a millisecond or more per call, four
   calls a frame), against half a second.
2. `TinyAsrRecognizer` feeds it a second at a time to [TinyASR](https://github.com/dkaraush/tinyasr) (Apache 2.0), a
   Rust library built from `native/speech` and called through `dart:ffi` in its own isolate, with the lyrics as a hint.
   It gives back the words it heard with their times.
3. `domain/auto_sync/line_aligner.dart` matches those words to the lyrics in order (Needleman–Wunsch, tolerant of a
   wrong letter), dates each line from its matched words less the model's 0.7 s lateness, drops matches that would
   run time backwards (a chorus matched to the wrong repeat), and spreads unheard lines between heard ones.
4. If it made out fewer than half the lines, nothing changes unless asked (*Keep its times anyway*); otherwise the
   times go in as one undoable step.

With no lyrics yet (the song screen's *Write them from the song*), step 3 is `lyrics_draft.dart` instead: the heard
words become lines, a new one at each pause of half a second or once a line runs long, each timed from its first word.
On English songs about half the words come out right.

The sheet picks the language from every one TinyASR has (`speechLanguages`, with a search), and downloads it right
there if it isn't on the phone yet.

The website runs the same steps in the browser: TinyASR built to WebAssembly, and `line_aligner` and `lyrics_draft`
ported line for line to TypeScript. A change to either side is made to both.

On 20 English test songs, where it heard at least half the lines, 76% of lines landed within 1 s and 82% within 2 s;
a 3½-minute song takes about 2 seconds on a laptop, and a 4½-minute one about 20 seconds on a Snapdragon 695 phone.
On Tamil it heard far less, hence the warning outside English.

Its models, one per language group (30 to 39 MB) plus voice detection that every language needs, are downloaded from
Hugging Face only when asked for, checked against the SHA-256 in `domain/speech/speech_catalog.dart`, and kept in the
app's support folder, where *Settings → Auto-sync → Languages* lists and deletes them.

## Lyric videos

*Make a lyric video* in the preview draws the video on Android and encodes it there. `video/VideoPainter.kt` draws each
frame with Android's Canvas (the blurred cover, the song's name, the lyrics as they are sung, the watermark), the same
layout as the website's `lib/video/frame.ts`: change one, change the other. `video/LyricVideo.kt` puts each frame
through OpenGL onto the H.264 encoder's surface, because only that lets a frame carry its own time when the video is
made faster than it plays, and encodes the part's audio to AAC. The audio comes from `speech_decode_part` in
native/speech at full quality; MediaCodec decodes it only for formats that can't (Opus, for one). A 30-second video
takes about as long to make on a Snapdragon 695. The preview shows a still from the same painter, so it always matches.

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
