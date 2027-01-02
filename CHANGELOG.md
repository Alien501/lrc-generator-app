# Changelog

Notable changes to LRC Generator for Android, newest first.

## Unreleased

### Changed

## 2.0.0 (2027-01-02)

### Added

- Lyrics for any player: synced lyrics for whatever Spotify, YouTube Music or any other app is playing.
- Lyrics on the lock screen and in a home-screen widget.
- Sing along to any song with synced lyrics.
- Auto-sync: times every line by listening to the song, on the phone, as a first draft to check. Best on English.
- Lyric videos: from the preview, make an MP4 of the song with its lyrics, vertical or landscape, as a sing-along list or one big line, 15 to 60 seconds or the full song, and share it.
- Word-by-word auto-sync: on the word-by-word screen, auto-sync times every word, as one step undo takes back.
- Write lyrics: for a song with no lyrics, auto-sync writes a first draft from what it hears, already timed.
- Auto-sync downloads the song's language right from the sync screen, with a search over every language.
- Settings → Auto-sync → Languages: download and delete speech models, with a search, and see the space they use.
- Batch download: lyrics for many songs at once, saved next to them or into their tags.
- Syllables: split a word by tapping between its letters.
- Word editor: hear a word and fix when it starts and ends.
- Undo and redo for every change to the lyrics.
- Sync progress, and a short guide for each sync mode.
- Fetched lyrics can be previewed with or without their times.
- Check for updates, in Settings.

### Changed

- Preview and sing along move like Apple Music: lines follow the song in a wave, lines away from the sung one soften, and scrolling by hand pauses following.
- The library's title and filters tuck away while scrolling down the songs and come back on the way up; search stays.
- The song screen is calmer: the song sits in one row beside Back, and while typing the lyrics, only the player and the lyrics box stay, with Done to close the keyboard. Sing along sits beside Start syncing.
- Hold is the default for word by word. Slide is still in the guide and in Settings.

### Fixed

- The auto-sync sheet scrolls and keeps its rows on screen at the largest text sizes, and says "1 line", not "1 lines".
- `v1:` and `[bg: …]` in LRC files are read as singers and background vocals, not as lyrics.
- "Remove this line" removes the active line, not the one below it.
- Long song titles, names and large text sizes no longer run off the screen.
- Option lists that are longer than the screen scroll instead of running off it.

## 1.1.0 (2026-12-19)

First public release.

- Library of the songs on the phone with their lyrics status.
- Line-by-line and word-by-word sync, with singers and background vocals.
- Fetch lyrics from LRC.RED, Unison and LRCLIB.
- Save as LRC, TTML or SRT, next to the song or into its tags.
- Karaoke preview, lyrics cards, tap timing and drafts.