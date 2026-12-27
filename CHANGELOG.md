# Changelog

Notable changes to LRC Generator for Android, newest first.

## Unreleased

### Added

- Batch download: lyrics for many songs at once, saved next to them or into their tags.
- Syllables: split a word by tapping between its letters.
- Word editor: hear a word and fix when it starts and ends.
- Undo and redo for every change to the lyrics.
- Sync progress, and a short guide for each sync mode.
- Fetched lyrics can be previewed with or without their times.
- Check for updates, in Settings.

### Changed

- Hold is the default for word by word. Slide is still in the guide and in Settings.

### Fixed

- `v1:` and `[bg: …]` in LRC files are read as singers and background vocals, not as lyrics.
- "Remove this line" removes the active line, not the one below it.
- Long song titles, names and large text sizes no longer run off the screen.

## 1.1.0 (2026-12-19)

First public release.

- Library of the songs on the phone with their lyrics status.
- Line-by-line and word-by-word sync, with singers and background vocals.
- Fetch lyrics from LRC.RED, Unison and LRCLIB.
- Save as LRC, TTML or SRT, next to the song or into its tags.
- Karaoke preview, lyrics cards, tap timing and drafts.
