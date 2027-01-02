//! Turns a song into what the speech model reads: mono, 16 kHz, 32-bit float, little endian, bass under 200 Hz cut
//! (the model hears voices better without the kick drum). The same steps as the app's SpeechAudio.kt, which stays for
//! the formats Symphonia doesn't read.

use std::ffi::{CStr, c_char};
use std::fs::File;
use std::io::{BufWriter, Write};
use std::path::Path;

use symphonia::core::codecs::CodecParameters;
use symphonia::core::codecs::audio::AudioDecoderOptions;
use symphonia::core::errors::Error;
use symphonia::core::formats::probe::Hint;
use symphonia::core::formats::{FormatOptions, TrackType};
use symphonia::core::io::{MediaSourceStream, MediaSourceStreamOptions};
use symphonia::core::meta::MetadataOptions;

const RATE: u32 = 16_000;

pub struct Decoded {
    pub samples: u64,
    pub peak: f32,
}

pub enum Failure {
    /// Not a format Symphonia reads: the caller uses Android's decoder instead.
    Unsupported,
    Failed(String),
}

pub fn decode_for_speech(path: &Path, out: &Path) -> Result<Decoded, Failure> {
    let file = File::open(path).map_err(|e| Failure::Failed(e.to_string()))?;
    let stream = MediaSourceStream::new(Box::new(file), MediaSourceStreamOptions::default());
    let mut hint = Hint::new();
    if let Some(extension) = path.extension().and_then(|e| e.to_str()) {
        hint.with_extension(extension);
    }
    let mut format = symphonia::default::get_probe()
        .probe(&hint, stream, FormatOptions::default(), MetadataOptions::default())
        .map_err(|_| Failure::Unsupported)?;
    let track = format.default_track(TrackType::Audio).ok_or(Failure::Unsupported)?;
    let Some(CodecParameters::Audio(params)) = track.codec_params.clone() else { return Err(Failure::Unsupported) };
    let track_id = track.id;
    let mut decoder = symphonia::default::get_codecs()
        .make_audio_decoder(&params, &AudioDecoderOptions::default())
        .map_err(|_| Failure::Unsupported)?;

    let mut sink = BufWriter::with_capacity(1 << 16, File::create(out).map_err(|e| Failure::Failed(e.to_string()))?);
    let mut resampler = Resampler::default();
    let mut bass = HighPass::new(200.0, RATE as f64);
    let mut peak = 0f32;
    let mut samples = 0u64;
    let mut interleaved = Vec::<f32>::new();

    loop {
        let packet = match format.next_packet() {
            Ok(Some(packet)) => packet,
            Ok(None) => break,
            // Some files end with a cut-off frame; what came before is the whole song.
            Err(Error::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => break,
            Err(e) => return Err(Failure::Failed(e.to_string())),
        };
        if packet.track_id != track_id {
            continue;
        }
        let audio = match decoder.decode(&packet) {
            Ok(audio) => audio,
            // A damaged frame is skipped, as players do.
            Err(Error::DecodeError(_)) => continue,
            Err(e) => return Err(Failure::Failed(e.to_string())),
        };
        let channels = audio.spec().channels().count().max(1);
        let rate = audio.spec().rate();
        audio.copy_to_vec_interleaved(&mut interleaved);
        for frame in interleaved.chunks_exact(channels) {
            let mono = frame.iter().sum::<f32>() / channels as f32;
            if let Some(sample) = resampler.push(mono, rate) {
                let filtered = bass.next(sample);
                peak = peak.max(filtered.abs());
                sink.write_all(&filtered.to_le_bytes()).map_err(|e| Failure::Failed(e.to_string()))?;
                samples += 1;
            }
        }
    }
    sink.flush().map_err(|e| Failure::Failed(e.to_string()))?;
    Ok(Decoded { samples, peak })
}

/// The part of a song from `start` to `end` seconds at full quality, for a lyric video: 16-bit samples, at most two
/// channels interleaved, at the song's own rate. Returns the rate and the channel count.
pub fn decode_part(path: &Path, start: f64, end: f64, out: &Path) -> Result<(u32, u32), Failure> {
    let file = File::open(path).map_err(|e| Failure::Failed(e.to_string()))?;
    let stream = MediaSourceStream::new(Box::new(file), MediaSourceStreamOptions::default());
    let mut hint = Hint::new();
    if let Some(extension) = path.extension().and_then(|e| e.to_str()) {
        hint.with_extension(extension);
    }
    let mut format = symphonia::default::get_probe()
        .probe(&hint, stream, FormatOptions::default(), MetadataOptions::default())
        .map_err(|_| Failure::Unsupported)?;
    let track = format.default_track(TrackType::Audio).ok_or(Failure::Unsupported)?;
    let Some(CodecParameters::Audio(params)) = track.codec_params.clone() else { return Err(Failure::Unsupported) };
    let track_id = track.id;
    let mut decoder = symphonia::default::get_codecs()
        .make_audio_decoder(&params, &AudioDecoderOptions::default())
        .map_err(|_| Failure::Unsupported)?;

    let mut sink = BufWriter::with_capacity(1 << 16, File::create(out).map_err(|e| Failure::Failed(e.to_string()))?);
    let mut interleaved = Vec::<f32>::new();
    let mut shape: Option<(u32, u32)> = None;
    // Counted in frames of the song's own rate, from its first sample.
    let mut position = 0u64;
    loop {
        let packet = match format.next_packet() {
            Ok(Some(packet)) => packet,
            Ok(None) => break,
            Err(Error::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => break,
            Err(e) => return Err(Failure::Failed(e.to_string())),
        };
        if packet.track_id != track_id {
            continue;
        }
        let audio = match decoder.decode(&packet) {
            Ok(audio) => audio,
            Err(Error::DecodeError(_)) => continue,
            Err(e) => return Err(Failure::Failed(e.to_string())),
        };
        let source_channels = audio.spec().channels().count().max(1);
        let rate = audio.spec().rate();
        let channels = source_channels.min(2);
        let (rate, channels) = *shape.get_or_insert((rate, channels as u32));
        let (from, to) = ((start * rate as f64) as u64, (end * rate as f64) as u64);
        audio.copy_to_vec_interleaved(&mut interleaved);
        for frame in interleaved.chunks_exact(source_channels) {
            if position >= from && position < to {
                for &sample in &frame[..channels as usize] {
                    let value = (sample.clamp(-1.0, 1.0) * i16::MAX as f32) as i16;
                    sink.write_all(&value.to_le_bytes()).map_err(|e| Failure::Failed(e.to_string()))?;
                }
            }
            position += 1;
        }
        if position >= to {
            break;
        }
    }
    sink.flush().map_err(|e| Failure::Failed(e.to_string()))?;
    shape.ok_or(Failure::Unsupported)
}

/// Down to 16 kHz by averaging the source samples each output sample covers, which also keeps out aliasing.
#[derive(Default)]
struct Resampler {
    position: f64,
    sum: f32,
    count: u32,
}

impl Resampler {
    fn push(&mut self, sample: f32, source_rate: u32) -> Option<f32> {
        self.sum += sample;
        self.count += 1;
        self.position += RATE as f64 / source_rate as f64;
        if self.position < 1.0 {
            return None;
        }
        self.position -= 1.0;
        let average = self.sum / self.count as f32;
        self.sum = 0.0;
        self.count = 0;
        Some(average)
    }
}

/// Second-order Butterworth high-pass.
struct HighPass {
    b: [f64; 3],
    a: [f64; 2],
    x: [f64; 2],
    y: [f64; 2],
}

impl HighPass {
    fn new(cutoff: f64, rate: f64) -> Self {
        let k = (std::f64::consts::PI * cutoff / rate).tan();
        let q = std::f64::consts::SQRT_2;
        let norm = 1.0 / (1.0 + q * k + k * k);
        Self {
            b: [norm, -2.0 * norm, norm],
            a: [2.0 * (k * k - 1.0) * norm, (1.0 - q * k + k * k) * norm],
            x: [0.0; 2],
            y: [0.0; 2],
        }
    }

    fn next(&mut self, input: f32) -> f32 {
        let x = input as f64;
        let y = self.b[0] * x + self.b[1] * self.x[0] + self.b[2] * self.x[1] - self.a[0] * self.y[0] - self.a[1] * self.y[1];
        self.x = [x, self.x[0]];
        self.y = [y, self.y[0]];
        y as f32
    }
}

/// Decodes the song at `path` into `out` (see the module comment) and stores its sample count and peak level.
/// Returns 0 when done, 1 for a format it doesn't read (use Android's decoder), 2 on failure with the reason in `error`.
///
/// # Safety
/// `path` and `out` are NUL-terminated; `samples` and `peak` point to writable values; `error` holds `error_len` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn speech_decode(
    path: *const c_char,
    out: *const c_char,
    samples: *mut u64,
    peak: *mut f32,
    error: *mut c_char,
    error_len: usize,
) -> i32 {
    // SAFETY: as the caller promises.
    let (path, out) = unsafe { (CStr::from_ptr(path), CStr::from_ptr(out)) };
    let (Ok(path), Ok(out)) = (path.to_str(), out.to_str()) else { return 1 };
    match decode_for_speech(Path::new(path), Path::new(out)) {
        Ok(decoded) => {
            // SAFETY: as the caller promises.
            unsafe {
                *samples = decoded.samples;
                *peak = decoded.peak;
            }
            0
        }
        Err(Failure::Unsupported) => 1,
        Err(Failure::Failed(reason)) => {
            // SAFETY: as the caller promises.
            unsafe { write_error(&reason, error, error_len) };
            2
        }
    }
}

/// `decode_part` for the app: writes the part to `out` and stores its rate and channels. Returns as `speech_decode`.
///
/// # Safety
/// `path` and `out` are NUL-terminated; `rate` and `channels` point to writable values; `error` holds `error_len`
/// bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn speech_decode_part(
    path: *const c_char,
    start: f64,
    end: f64,
    out: *const c_char,
    rate: *mut u32,
    channels: *mut u32,
    error: *mut c_char,
    error_len: usize,
) -> i32 {
    // SAFETY: as the caller promises.
    let (path, out) = unsafe { (CStr::from_ptr(path), CStr::from_ptr(out)) };
    let (Ok(path), Ok(out)) = (path.to_str(), out.to_str()) else { return 1 };
    match decode_part(Path::new(path), start, end, Path::new(out)) {
        Ok((r, c)) => {
            // SAFETY: as the caller promises.
            unsafe {
                *rate = r;
                *channels = c;
            }
            0
        }
        Err(Failure::Unsupported) => 1,
        Err(Failure::Failed(reason)) => {
            // SAFETY: as in speech_decode.
            unsafe { write_error(&reason, error, error_len) };
            2
        }
    }
}

/// Copies `reason` into `error` (`error_len` bytes), cut short and NUL-terminated.
///
/// # Safety
/// `error` holds `error_len` bytes.
unsafe fn write_error(reason: &str, error: *mut c_char, error_len: usize) {
    let bytes = reason.as_bytes();
    let n = bytes.len().min(error_len.saturating_sub(1));
    // SAFETY: error holds error_len bytes, and n + 1 <= error_len.
    unsafe {
        std::ptr::copy_nonoverlapping(bytes.as_ptr(), error as *mut u8, n);
        *error.add(n) = 0;
    }
}
