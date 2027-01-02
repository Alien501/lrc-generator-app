# Speech recognition

Auto-sync listens to the song with [TinyASR](https://github.com/dkaraush/tinyasr) (Apache 2.0), a Rust library. This
crate builds it as `libspeech.so`, whose C functions (`include/tinyasr.h` in TinyASR) the app calls from Dart, along
with `speech_decode` (`src/decode.rs`), which reads the song with [Symphonia](https://github.com/pdeljanov/Symphonia)
(MPL-2.0, unchanged from crates.io): Android's MediaCodec took most of a minute per song where this takes half a
second.

The Android build compiles it for you, once, and again only when this folder changes. It needs
[rustup](https://rustup.rs) (the Rust version and Android targets come from `rust-toolchain.toml`) and cargo-ndk:

```bash
cargo install cargo-ndk
```

TinyASR's source is copied into `tinyasr/` from one commit (see `tinyasr/SOURCE.md`). Its models are checked against
the version that reads them, so updating the copy means checking the checksums in
`lib/domain/speech/speech_catalog.dart` still match.
