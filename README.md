# LRC Generator for Android

Synced lyrics for the songs on your phone. See which songs have lyrics, download the missing ones or sync them yourself, and save them next to your songs or into their tags. Free, with no account.

**[Download the APK](https://github.com/Alien501/lrc-generator-app/releases/latest)** · [Web version](https://lrc-gen.alien501.in) · [Changelog](CHANGELOG.md)

| Lyrics for any player | Library | Word by word | Batch download |
| --- | --- | --- | --- |
| ![Synced lyrics for a song playing in Spotify](docs/screenshots/now-playing.webp) | ![Song list with lyrics status](docs/screenshots/library.webp) | ![Word-by-word sync with the word editor open](docs/screenshots/word.webp) | ![Finding lyrics for many songs, one waiting for review](docs/screenshots/batch.webp) |

## Features

- **Lyrics for any player**: synced lyrics for whatever Spotify, YouTube Music or any other app is playing, in time with the song. Pick other lyrics, nudge them earlier or later, or open the song to fix them when it is in your library.
- **Lock screen and widget**: the line being sung, in a notification on the lock screen and in a home-screen widget.
- **Library** of every song on the phone with its lyrics status. Sort by date added, title, artist or length; filter by lyrics, where they are kept, and when the song was added.
- **Batch download** lyrics for many songs: long-press a song (or tap the download button) to pick songs in the library, then find lyrics for all of them. Sure matches are saved by themselves; you review the rest. It keeps running when you go back to the library.
- **Sync** by tapping each line, or by holding a button or sliding through each word. Undo and redo everything.
- **Fix existing lyrics**: open a song that already has an `.lrc`, a `.ttml` or lyrics in its tags, then nudge lines, shift everything earlier or later, fix single words, or sync it again from scratch.
- **Edit words**: hear one, fix when it starts and ends, split it into syllables.
- **Fetch lyrics** from [LRC.RED](https://lrc.red), [Unison](https://unison.betterlyrics.org) and [LRCLIB](https://lrclib.net) in one search.
- **Singers and background vocals** for duets.
- **Tap timing** measures your reaction time and corrects every stamp.
- **Sing along** to any song with synced lyrics, and lyrics cards to share.
- **Lyric videos**: the song, its cover and the lyrics as they're sung, vertical for Reels, Shorts and Status or landscape for YouTube, as a sing-along list or one big line at a time. 15, 30 or 60 seconds from any line, or the full song. Made on the phone, ready to share.
- **Auto-sync**: listens to the song on your phone and times every line, as a first draft to check. For a song with no lyrics anywhere, it writes them from what it hears, already timed. Best on English songs with clear vocals. Pick from over sixty languages right from the sync screen; each downloads once and can be deleted to free space.

## Formats

| Format | Open | Save | Keeps |
| --- | --- | --- | --- |
| LRC | Yes | File or song tags | Line, word and syllable times |
| TTML | Yes | File | The above, singers and background vocals |
| SRT | No | File | Line times, for lyric videos |

## Install

Most phones need the `arm64-v8a` APK from [Releases](https://github.com/Alien501/lrc-generator-app/releases/latest); `universal` runs on all of them.

The app asks for access to all files, which Android requires for reading and writing lyrics next to your songs. Songs stay on the phone. It goes online only to search for lyrics, and to look for a new version when you tap **Check for updates** in Settings.

## Development

Built with Flutter and Riverpod. Android only for now. Auto-sync's speech recognition is a Rust library, so building
the app also needs [rustup](https://rustup.rs) and `cargo install cargo-ndk` (see [native/speech](native/speech/README.md)).

```bash
flutter pub get
flutter test
flutter run
```

- [Architecture](docs/ARCHITECTURE.md): code layout and how the main parts work
- [Releasing](docs/RELEASING.md): signing and publishing

## Contributing

Issues and pull requests are welcome. For a larger change, open an issue first.

## License

[MIT](LICENSE)
