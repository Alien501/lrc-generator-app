package `in`.alien501.lrcgen.video

import android.graphics.Bitmap
import android.graphics.Canvas
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.opengl.EGL14
import android.opengl.EGLExt
import android.opengl.GLES20
import android.opengl.GLUtils
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.min

/**
 * Makes an MP4 of a lyric video: H.264 frames drawn by [VideoPainter], and the song's AAC audio for the same part.
 * Frames go through OpenGL onto the encoder's surface, because only that path lets each frame carry its own time:
 * drawing on the surface directly would time frames by the clock, and the video is made much faster than it plays.
 */
object LyricVideo {
    private const val FPS = 30
    private const val FADE = 0.4

    /** A still of the video at [time], for the preview: the same drawing, at half size. */
    fun still(painter: VideoPainter, scene: VideoScene, time: Double): ByteArray {
        val bitmap = Bitmap.createBitmap(scene.width / 2, scene.height / 2, Bitmap.Config.ARGB_8888)
        Canvas(bitmap).apply {
            scale(0.5f, 0.5f)
            painter.draw(this, time)
        }
        return ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.JPEG, 88, it) }.toByteArray()
    }

    /**
     * Writes the video from [start] to [end] seconds of the song to [out]. [pcm] holds that part's audio as 16-bit
     * samples at [rate] with [channels] interleaved. Reports the share done; stops early when [cancelled].
     */
    fun make(
        painter: VideoPainter,
        scene: VideoScene,
        pcm: File,
        rate: Int,
        channels: Int,
        start: Double,
        end: Double,
        out: File,
        onProgress: (Double) -> Unit,
        cancelled: () -> Boolean,
    ) {
        val muxer = MediaMuxer(out.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        val video = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        video.configure(
            MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, scene.width, scene.height).apply {
                setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
                setInteger(MediaFormat.KEY_BIT_RATE, 8_000_000)
                setInteger(MediaFormat.KEY_FRAME_RATE, FPS)
                setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 2)
            },
            null, null, MediaCodec.CONFIGURE_FLAG_ENCODE,
        )
        val gl = SurfaceGl(video.createInputSurface(), scene.width, scene.height)
        video.start()
        val audio = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        audio.configure(
            MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, rate, channels).apply {
                setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
                setInteger(MediaFormat.KEY_BIT_RATE, 192_000)
                // Big input buffers: every hand-over to the encoder is a slow call, so fewer is faster.
                setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 1 shl 16)
            },
            null, null, MediaCodec.CONFIGURE_FLAG_ENCODE,
        )
        audio.start()

        val tracks = Tracks(muxer)
        val bitmap = Bitmap.createBitmap(scene.width, scene.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val frames = ((end - start) * FPS).toInt()
        try {
            encodeAudio(audio, pcm, rate, channels, tracks, cancelled)
            for (i in 0 until frames) {
                if (cancelled()) return
                painter.draw(canvas, start + i.toDouble() / FPS)
                gl.draw(bitmap, i * 1_000_000_000L / FPS)
                drain(video, tracks, video = true, endOfStream = false)
                if (i % 15 == 0) onProgress(i.toDouble() / frames)
            }
            video.signalEndOfInputStream()
            drain(video, tracks, video = true, endOfStream = true)
            onProgress(1.0)
        } finally {
            gl.release()
            video.stop(); video.release()
            audio.stop(); audio.release()
            if (tracks.started) muxer.stop()
            muxer.release()
            bitmap.recycle()
        }
    }

    /** The muxer starts once both tracks are known; until then encoded audio waits here. */
    private class Tracks(val muxer: MediaMuxer) {
        var video = -1
        var audio = -1
        var started = false
        val waiting = mutableListOf<Pair<ByteBuffer, MediaCodec.BufferInfo>>()

        fun add(format: MediaFormat, isVideo: Boolean) {
            if (isVideo) video = muxer.addTrack(format) else audio = muxer.addTrack(format)
            if (video >= 0 && audio >= 0) {
                muxer.start()
                started = true
                waiting.forEach { (data, info) -> muxer.writeSampleData(audio, data, info) }
                waiting.clear()
            }
        }

        fun write(isVideo: Boolean, data: ByteBuffer, info: MediaCodec.BufferInfo) {
            if (started) return muxer.writeSampleData(if (isVideo) video else audio, data, info)
            val copy = ByteBuffer.allocate(info.size).put(data).apply { flip() }
            waiting.add(copy to MediaCodec.BufferInfo().apply { set(0, info.size, info.presentationTimeUs, info.flags) })
        }
    }

    private fun drain(codec: MediaCodec, tracks: Tracks, video: Boolean, endOfStream: Boolean) {
        val info = MediaCodec.BufferInfo()
        while (true) {
            val index = codec.dequeueOutputBuffer(info, if (endOfStream) 10_000 else 0)
            when {
                index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> tracks.add(codec.outputFormat, video)
                index == MediaCodec.INFO_TRY_AGAIN_LATER -> if (!endOfStream) return
                index >= 0 -> {
                    val data = codec.getOutputBuffer(index)!!
                    if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0 && info.size > 0) {
                        data.position(info.offset).limit(info.offset + info.size)
                        tracks.write(video, data, info)
                    }
                    codec.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                }
            }
        }
    }

    /** All the audio, first: it is small next to the frames, and the muxer needs its format before it can start. */
    private fun encodeAudio(codec: MediaCodec, pcm: File, rate: Int, channels: Int, tracks: Tracks, cancelled: () -> Boolean) {
        val frameBytes = 2 * channels
        val total = pcm.length() / frameBytes
        val fade = (FADE * rate).toLong()
        RandomAccessFile(pcm, "r").use { input ->
            val chunk = ByteArray(1 shl 15)
            var done = 0L
            var inputDone = false
            while (!inputDone && !cancelled()) {
                val index = codec.dequeueInputBuffer(10_000)
                if (index >= 0) {
                    val buffer = codec.getInputBuffer(index)!!
                    val read = input.read(chunk, 0, min(chunk.size, buffer.capacity()) / frameBytes * frameBytes)
                    if (read <= 0) {
                        codec.queueInputBuffer(index, 0, 0, done * 1_000_000 / rate, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        inputDone = true
                    } else {
                        // The part fades in and out so it doesn't start or stop with a click.
                        val samples = ByteBuffer.wrap(chunk, 0, read).order(ByteOrder.LITTLE_ENDIAN)
                        for (f in 0 until read / frameBytes) {
                            val n = done + f
                            val gain = minOf(1.0, n.toDouble() / fade, (total - n).toDouble() / fade).coerceAtLeast(0.0)
                            if (gain < 1) for (c in 0 until channels) {
                                val at = f * frameBytes + c * 2
                                samples.putShort(at, (samples.getShort(at) * gain).toInt().toShort())
                            }
                        }
                        buffer.clear()
                        buffer.put(chunk, 0, read)
                        codec.queueInputBuffer(index, 0, read, done * 1_000_000 / rate, 0)
                        done += read / frameBytes
                    }
                }
                drain(codec, tracks, video = false, endOfStream = false)
            }
        }
        drain(codec, tracks, video = false, endOfStream = true)
    }

    /**
     * The part of a song at full quality as 16-bit PCM, through MediaCodec: only for formats the native decoder
     * doesn't read, since MediaCodec is slow on many phones. Returns the rate and channels.
     */
    fun decodePart(path: String, start: Double, end: Double, out: File): Pair<Int, Int> {
        val extractor = MediaExtractor().apply { setDataSource(path) }
        val track = (0 until extractor.trackCount).first {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
        }
        extractor.selectTrack(track)
        extractor.seekTo((start * 1_000_000).toLong(), MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        val format = extractor.getTrackFormat(track)
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(format, null, null, 0)
        codec.start()
        var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        out.outputStream().buffered().use { sink ->
            loop@ while (true) {
                while (!inputDone) {
                    val index = codec.dequeueInputBuffer(0)
                    if (index < 0) break
                    val size = extractor.readSampleData(codec.getInputBuffer(index)!!, 0)
                    if (size < 0 || extractor.sampleTime > end * 1_000_000) {
                        codec.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        inputDone = true
                    } else {
                        codec.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
                val index = codec.dequeueOutputBuffer(info, 5_000)
                if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    rate = codec.outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = codec.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                } else if (index >= 0) {
                    val buffer = codec.getOutputBuffer(index)!!.order(ByteOrder.LITTLE_ENDIAN)
                    val shorts = buffer.asShortBuffer()
                    val frames = info.size / 2 / channels
                    val at = info.presentationTimeUs / 1_000_000.0
                    val kept = min(channels, 2)
                    for (f in 0 until frames) {
                        val time = at + f.toDouble() / rate
                        if (time < start || time >= end) continue
                        for (c in 0 until kept) {
                            val s = shorts.get(f * channels + c).toInt()
                            sink.write(s and 0xff)
                            sink.write(s shr 8 and 0xff)
                        }
                    }
                    codec.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break@loop
                }
            }
        }
        codec.stop(); codec.release(); extractor.release()
        return rate to min(channels, 2)
    }

    /** Draws bitmaps onto a MediaCodec input surface with OpenGL, each with its own presentation time. */
    private class SurfaceGl(surface: android.view.Surface, width: Int, height: Int) {
        private val display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
        private val context: android.opengl.EGLContext
        private val window: android.opengl.EGLSurface
        private val program: Int
        private val texture: Int
        private val quad = ByteBuffer.allocateDirect(16 * 4).order(ByteOrder.nativeOrder()).asFloatBuffer().apply {
            // x, y, u, v: the bitmap's top row at the top of the frame.
            put(floatArrayOf(-1f, -1f, 0f, 1f, 1f, -1f, 1f, 1f, -1f, 1f, 0f, 0f, 1f, 1f, 1f, 0f))
            position(0)
        }
        private var first = true

        init {
            val version = IntArray(2)
            EGL14.eglInitialize(display, version, 0, version, 1)
            val configs = arrayOfNulls<android.opengl.EGLConfig>(1)
            EGL14.eglChooseConfig(
                display,
                intArrayOf(
                    EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8, EGL14.EGL_BLUE_SIZE, 8, EGL14.EGL_ALPHA_SIZE, 8,
                    EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT, EGL_RECORDABLE_ANDROID, 1, EGL14.EGL_NONE,
                ),
                0, configs, 0, 1, IntArray(1), 0,
            )
            context = EGL14.eglCreateContext(display, configs[0], EGL14.EGL_NO_CONTEXT, intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0)
            window = EGL14.eglCreateWindowSurface(display, configs[0], surface, intArrayOf(EGL14.EGL_NONE), 0)
            EGL14.eglMakeCurrent(display, window, window, context)
            GLES20.glViewport(0, 0, width, height)
            program = link(
                "attribute vec2 p; attribute vec2 t; varying vec2 v; void main() { v = t; gl_Position = vec4(p, 0.0, 1.0); }",
                "precision mediump float; varying vec2 v; uniform sampler2D s; void main() { gl_FragColor = texture2D(s, v); }",
            )
            texture = IntArray(1).also { GLES20.glGenTextures(1, it, 0) }[0]
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, texture)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
        }

        fun draw(bitmap: Bitmap, timeNs: Long) {
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, texture)
            if (first) GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, bitmap, 0) else GLUtils.texSubImage2D(GLES20.GL_TEXTURE_2D, 0, 0, 0, bitmap)
            first = false
            GLES20.glUseProgram(program)
            val p = GLES20.glGetAttribLocation(program, "p")
            val t = GLES20.glGetAttribLocation(program, "t")
            quad.position(0)
            GLES20.glVertexAttribPointer(p, 2, GLES20.GL_FLOAT, false, 16, quad)
            GLES20.glEnableVertexAttribArray(p)
            quad.position(2)
            GLES20.glVertexAttribPointer(t, 2, GLES20.GL_FLOAT, false, 16, quad)
            GLES20.glEnableVertexAttribArray(t)
            GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
            EGLExt.eglPresentationTimeANDROID(display, window, timeNs)
            EGL14.eglSwapBuffers(display, window)
        }

        fun release() {
            EGL14.eglMakeCurrent(display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
            EGL14.eglDestroySurface(display, window)
            EGL14.eglDestroyContext(display, context)
            EGL14.eglTerminate(display)
        }

        private fun link(vertex: String, fragment: String): Int {
            fun compile(type: Int, source: String) = GLES20.glCreateShader(type).also {
                GLES20.glShaderSource(it, source)
                GLES20.glCompileShader(it)
            }
            return GLES20.glCreateProgram().also {
                GLES20.glAttachShader(it, compile(GLES20.GL_VERTEX_SHADER, vertex))
                GLES20.glAttachShader(it, compile(GLES20.GL_FRAGMENT_SHADER, fragment))
                GLES20.glLinkProgram(it)
            }
        }

        companion object {
            private const val EGL_RECORDABLE_ANDROID = 0x3142
        }
    }
}
