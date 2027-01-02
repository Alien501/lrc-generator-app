package `in`.alien501.lrcgen

import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Size
import `in`.alien501.lrcgen.speech.SpeechAudio
import `in`.alien501.lrcgen.video.LyricVideo
import `in`.alien501.lrcgen.video.VideoLine
import `in`.alien501.lrcgen.video.VideoPainter
import `in`.alien501.lrcgen.video.VideoScene
import `in`.alien501.lrcgen.video.VideoWord
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.jaudiotagger.audio.AudioFileIO
import org.jaudiotagger.tag.FieldKey
import org.jaudiotagger.tag.TagOptionSingleton
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/**
 * The Android side of `lib/data/android/media_channel.dart`.
 * MediaStore answers "which songs are there"; jaudiotagger reads and writes the lyrics tag;
 * audio handed over by other apps ("Open with", "Share") is passed on to Dart.
 */
class MediaBridge(
    private val context: Context,
    private val keepScreenOn: (Boolean) -> Unit,
) : MethodChannel.MethodCallHandler {
    private val worker = Executors.newSingleThreadExecutor()

    // Thumbnails get their own threads so the song list never waits behind a lyrics scan.
    private val artworkWorker = Executors.newFixedThreadPool(2)

    // Library scans can take a while on big libraries; they never hold up opening a song.
    private val scanWorker = Executors.newSingleThreadExecutor()

    // Decoding a whole song takes seconds; it must not hold up the library scan or artwork.
    private val speechWorker = Executors.newSingleThreadExecutor()
    // A lyric video takes a while to make and is made one at a time.
    private val videoWorker = Executors.newSingleThreadExecutor()
    @Volatile private var videoCancelled = false
    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null

    // Progress of a lyric video, on its own channel: the main one's Dart handler is for shared audio.
    private var videoChannel: MethodChannel? = null

    // Audio that arrived before Dart started listening, e.g. the intent that launched the app.
    private var pendingAudio: Map<String, Any?>? = null
    private var dartListening = false

    init {
        TagOptionSingleton.getInstance().isAndroid = true
    }

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "lrc_generator/media").also { it.setMethodCallHandler(this) }
        videoChannel = MethodChannel(messenger, "lrc_generator/video")
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "sdkInt" -> result.success(Build.VERSION.SDK_INT)
            "keepScreenOn" -> {
                keepScreenOn(call.argument<Boolean>("on")!!)
                result.success(null)
            }
            "querySongs" -> runInBackground(result) { querySongs() }
            "readLyricsTag" -> runInBackground(result) { readLyricsTag(call.argument<String>("path")!!) }
            "writeLyricsTag" -> runInBackground(result) {
                writeLyricsTag(call.argument<String>("path")!!, call.argument<String>("lyrics")!!)
            }
            "artwork" -> runInBackground(result, artworkWorker) {
                artwork(call.argument<Number>("id")!!.toLong(), call.argument<String>("path")!!, call.argument<Int>("size")!!)
            }
            "videoStill" -> runInBackground(result, videoWorker) {
                val scene = sceneOf(call)
                LyricVideo.still(VideoPainter(context.assets, scene), scene, call.argument<Double>("time")!!)
            }
            "makeVideo" -> {
                videoCancelled = false
                runInBackground(result, videoWorker) { makeVideo(call) }
            }
            "cancelVideo" -> {
                videoCancelled = true
                result.success(null)
            }
            "decodeForSpeech" -> runInBackground(result, speechWorker) {
                SpeechAudio.decode(call.argument<String>("path")!!, File(call.argument<String>("out")!!))
            }
            "lyricsFileStamps" -> runInBackground(result, scanWorker) {
                call.argument<List<String>>("paths")!!.map { path -> lyricsFiles(path).maxOfOrNull { it.lastModified() } ?: 0L }
            }
            "lyricsStatuses" -> runInBackground(result, scanWorker) {
                call.argument<List<String>>("paths")!!.map(::lyricsStatus)
            }
            "listenForSharedAudio" -> {
                dartListening = true
                result.success(pendingAudio)
                pendingAudio = null
            }
            else -> result.notImplemented()
        }
    }

    fun receive(intent: Intent?) {
        val uri = intent?.let(::audioUri) ?: return
        worker.execute {
            val audio = try {
                resolve(uri)
            } catch (e: Exception) {
                return@execute
            }
            main.post {
                if (dartListening) channel?.invokeMethod("audioShared", audio) else pendingAudio = audio
            }
        }
    }

    private fun querySongs(): List<Map<String, Any?>> {
        val columns = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_ADDED,
        )
        val songs = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            columns,
            "${MediaStore.Audio.Media.IS_MUSIC} != 0",
            null,
            "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC",
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                songs += mapOf(
                    "id" to cursor.getLong(0),
                    "title" to cursor.getString(1),
                    "artist" to cursor.getString(2),
                    "album" to cursor.getString(3),
                    "durationMs" to cursor.getLong(4),
                    "path" to cursor.getString(5),
                    "version" to "${cursor.getLong(6)}:${cursor.getLong(7)}",
                    "addedSeconds" to cursor.getLong(8),
                )
            }
        }
        return songs
    }

    private fun readLyricsTag(path: String): String? {
        val lyrics = AudioFileIO.read(File(path)).tag?.getFirst(FieldKey.LYRICS)
        return lyrics?.takeIf { it.isNotBlank() }
    }

    private fun lyricsFiles(path: String): List<File> {
        val base = path.substringBeforeLast('.')
        return listOf("lrc", "LRC", "ttml", "TTML").map { File("$base.$it") }.filter { it.isFile }
    }

    /**
     * Where a song's lyrics are and whether they are timed, mirroring `DeviceLyricsStore` and
     * `detectTiming` in Dart: the newest lyrics file next to the song wins, then the lyrics tag.
     */
    private fun lyricsStatus(path: String): Map<String, String> {
        val file = lyricsFiles(path).maxByOrNull { it.lastModified() }
        if (file != null) {
            val text = file.bufferedReader().use { it.readText().take(MAX_SCAN_CHARS) }
            val source = if (file.extension.equals("ttml", ignoreCase = true)) "ttmlFile" else "lrcFile"
            return mapOf("source" to source, "timing" to timingOf(text))
        }
        val tagged = try {
            readLyricsTag(path)
        } catch (e: Exception) {
            null
        }
        if (tagged.isNullOrBlank()) return mapOf("source" to "none", "timing" to "none")
        return mapOf("source" to "tags", "timing" to timingOf(tagged))
    }

    private fun timingOf(text: String): String = when {
        text.isBlank() -> "none"
        LRC_STAMP.containsMatchIn(text) || TTML_TIMING.containsMatchIn(text) -> "synced"
        else -> "plain"
    }

    private fun writeLyricsTag(path: String, lyrics: String) {
        val audio = AudioFileIO.read(File(path))
        audio.tagOrCreateAndSetDefault.setField(FieldKey.LYRICS, lyrics)
        audio.commit()
        MediaScannerConnection.scanFile(context, arrayOf(path), null, null)
    }

    /** MediaStore's cached thumbnail when there is one, otherwise the picture inside the file's tags. */
    private fun artwork(id: Long, path: String, size: Int): ByteArray? {
        if (id >= 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
                val bitmap = context.contentResolver.loadThumbnail(uri, Size(size, size), null)
                return ByteArrayOutputStream().use { out ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
                    out.toByteArray()
                }
            } catch (e: Exception) {
                // No thumbnail; fall back to the tags.
            }
        }
        return try {
            AudioFileIO.read(File(path)).tag?.firstArtwork?.binaryData
        } catch (e: Exception) {
            null
        }
    }

    private fun audioUri(intent: Intent): Uri? = when (intent.action) {
        Intent.ACTION_VIEW -> intent.data
        Intent.ACTION_SEND ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
        else -> null
    }

    /** Uses the original file when it can be read directly; otherwise copies it into the cache. */
    private fun resolve(uri: Uri): Map<String, Any?> {
        realPath(uri)?.let { path ->
            return mapOf("path" to path, "name" to File(path).nameWithoutExtension, "isCopy" to false)
        }
        val name = queryColumn(uri, OpenableColumns.DISPLAY_NAME) ?: "Shared song"
        val file = File(File(context.cacheDir, "shared").apply { mkdirs() }, name)
        context.contentResolver.openInputStream(uri)!!.use { input ->
            file.outputStream().use { input.copyTo(it) }
        }
        return mapOf("path" to file.path, "name" to file.nameWithoutExtension, "isCopy" to true)
    }

    private fun realPath(uri: Uri): String? {
        val path = when (uri.scheme) {
            "file" -> uri.path
            "content" -> queryColumn(uri, MediaStore.MediaColumns.DATA)
            else -> null
        }
        return path?.takeIf { File(it).canRead() }
    }

    private fun queryColumn(uri: Uri, column: String): String? = try {
        context.contentResolver.query(uri, arrayOf(column), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }
    } catch (e: Exception) {
        null
    }

    /** The song, its cover and its timed lines, as `lib/data/android/media_channel.dart` sends them. */
    private fun sceneOf(call: MethodCall): VideoScene {
        val cover = call.argument<ByteArray>("cover")?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
        val lines = call.argument<List<Map<String, Any?>>>("lines")!!.map { line ->
            @Suppress("UNCHECKED_CAST")
            val words = (line["words"] as List<Map<String, Any?>>).map {
                VideoWord(it["text"] as String, (it["start"] as Number).toDouble(), (it["end"] as Number).toDouble(), it["joinsNext"] as Boolean)
            }
            VideoLine((line["start"] as Number).toDouble(), line["text"] as String, words, line["timed"] as Boolean)
        }
        return VideoScene(
            vertical = call.argument<Boolean>("vertical")!!,
            list = call.argument<Boolean>("list")!!,
            lines = lines,
            title = call.argument<String>("title")!!,
            artist = call.argument<String>("artist")!!,
            cover = cover,
        )
    }

    private fun makeVideo(call: MethodCall): String? {
        val scene = sceneOf(call)
        val start = call.argument<Double>("start")!!
        val end = call.argument<Double>("end")!!
        val out = File(call.argument<String>("out")!!)
        // Dart decodes the audio with the native decoder when it can; this is the slow way, for other formats.
        var pcm = call.argument<String>("pcm")?.let(::File)
        var rate = call.argument<Int>("rate") ?: 0
        var channels = call.argument<Int>("channels") ?: 0
        if (pcm == null) {
            pcm = File(context.cacheDir, "video_audio.pcm")
            LyricVideo.decodePart(call.argument<String>("song")!!, start, end, pcm).let { (r, c) -> rate = r; channels = c }
        }
        try {
            LyricVideo.make(
                VideoPainter(context.assets, scene), scene, pcm, rate, channels, start, end, out,
                onProgress = { share -> main.post { videoChannel?.invokeMethod("progress", share) } },
                cancelled = { videoCancelled },
            )
        } finally {
            pcm.delete()
        }
        if (videoCancelled) {
            out.delete()
            return null
        }
        return out.path
    }

    private fun runInBackground(
        result: MethodChannel.Result,
        executor: Executor = worker,
        work: () -> Any?,
    ) {
        executor.execute {
            try {
                val value = work()
                // Calls that return nothing (Unit) answer null: the channel cannot send Kotlin's Unit.
                main.post { result.success(value.takeUnless { it is Unit }) }
            } catch (e: Exception) {
                main.post { result.error("media_error", e.message ?: e.javaClass.simpleName, null) }
            }
        }
    }

    companion object {
        private const val MAX_SCAN_CHARS = 256 * 1024
        private val LRC_STAMP = Regex("""\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?]|<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>""")
        private val TTML_TIMING = Regex("""<(?:\w+:)?(?:p|span)\b[^>]*\bbegin\s*=""")
    }
}
