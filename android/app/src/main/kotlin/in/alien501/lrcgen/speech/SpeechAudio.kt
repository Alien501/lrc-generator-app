package `in`.alien501.lrcgen.speech

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.tan

/**
 * Turns a song into what the speech model reads: mono, 16 kHz, 32-bit float, little endian.
 * Bass under 200 Hz is cut (the model hears voices better without the kick drum) and the
 * loudest sample is reported, so the reader can bring quiet songs up to full level.
 *
 * Only for the formats native/speech can't read (Opus, for one): its decoder does the same in
 * half a second, where MediaCodec's per-frame calls take most of a minute on a mid-range phone.
 */
object SpeechAudio {
    private const val RATE = 16_000

    /** Writes the samples to [out] and returns how many there are and the peak level. */
    fun decode(path: String, out: File): Map<String, Any> {
        val extractor = MediaExtractor().apply { setDataSource(path) }
        val track = (0 until extractor.trackCount).first {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
        }
        extractor.selectTrack(track)
        val format = extractor.getTrackFormat(track)
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(format, null, null, 0)
        codec.start()

        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        var sourceRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var floats = false
        val converter = Converter()
        val info = MediaCodec.BufferInfo()
        var inputDone = false

        BufferedOutputStream(FileOutputStream(out), 1 shl 16).use { sink ->
            while (true) {
                // Feed every free input buffer without waiting, then wait briefly for output only.
                while (!inputDone) {
                    val index = codec.dequeueInputBuffer(0)
                    if (index < 0) break
                    val size = extractor.readSampleData(codec.getInputBuffer(index)!!, 0)
                    if (size < 0) {
                        codec.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        inputDone = true
                    } else {
                        codec.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
                val index = codec.dequeueOutputBuffer(info, 5_000)
                if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val changed = codec.outputFormat
                    channels = changed.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    sourceRate = changed.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    floats = changed.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        changed.getInteger(MediaFormat.KEY_PCM_ENCODING) == android.media.AudioFormat.ENCODING_PCM_FLOAT
                } else if (index >= 0) {
                    val buffer = codec.getOutputBuffer(index)!!.order(ByteOrder.nativeOrder())
                    buffer.position(info.offset)
                    buffer.limit(info.offset + info.size)
                    converter.convert(buffer, channels, sourceRate, floats, sink)
                    codec.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            }
        }
        codec.stop()
        codec.release()
        extractor.release()
        return mapOf("samples" to converter.written, "peak" to converter.peak.toDouble())
    }

    /**
     * Mixes to mono, brings it down to 16 kHz by averaging the source samples each output sample covers (which also
     * keeps out aliasing) and cuts the bass, a decoder buffer at a time.
     */
    private class Converter {
        private val bass = HighPass(200.0, RATE)
        private var position = 0.0
        private var sum = 0f
        private var count = 0
        private var input = FloatArray(0)
        private var output = ByteBuffer.allocate(0)
        var peak = 0f
        var written = 0L

        fun convert(buffer: ByteBuffer, channels: Int, sourceRate: Int, floats: Boolean, sink: OutputStream) {
            val values = buffer.remaining() / if (floats) 4 else 2
            if (input.size < values) input = FloatArray(values)
            if (floats) {
                buffer.asFloatBuffer().get(input, 0, values)
            } else {
                val shorts = ShortArray(values)
                buffer.asShortBuffer().get(shorts)
                for (i in 0 until values) input[i] = shorts[i] / 32768f
            }
            val frames = values / channels
            val capacity = (frames.toLong() * RATE / sourceRate + 2).toInt() * 4
            if (output.capacity() < capacity) output = ByteBuffer.allocate(capacity).order(ByteOrder.LITTLE_ENDIAN)
            output.clear()
            val step = RATE.toDouble() / sourceRate
            for (frame in 0 until frames) {
                var mono = 0f
                for (c in 0 until channels) mono += input[frame * channels + c]
                sum += mono / channels
                count++
                position += step
                if (position >= 1.0) {
                    position -= 1.0
                    val sample = bass.next(sum / count)
                    peak = max(peak, abs(sample))
                    output.putFloat(sample)
                    sum = 0f
                    count = 0
                }
            }
            sink.write(output.array(), 0, output.position())
            written += output.position() / 4
        }
    }

    /** Second-order Butterworth high-pass. */
    private class HighPass(cutoff: Double, rate: Int) {
        private val b0: Double
        private val b1: Double
        private val b2: Double
        private val a1: Double
        private val a2: Double
        private var x1 = 0.0
        private var x2 = 0.0
        private var y1 = 0.0
        private var y2 = 0.0

        init {
            val k = tan(PI * cutoff / rate)
            val q = Math.sqrt(2.0)
            val norm = 1 / (1 + q * k + k * k)
            b0 = norm
            b1 = -2 * norm
            b2 = norm
            a1 = 2 * (k * k - 1) * norm
            a2 = (1 - q * k + k * k) * norm
        }

        fun next(x: Float): Float {
            val y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2 = x1; x1 = x.toDouble()
            y2 = y1; y1 = y
            return y.toFloat()
        }
    }
}
