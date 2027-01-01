package `in`.alien501.lrcgen.nowplaying

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.PlaybackState
import android.os.SystemClock
import java.io.ByteArrayOutputStream

/** One reading of another app's player, as the map Dart receives. */
object NowPlayingSnapshot {
    private const val ARTWORK_SIZE = 320

    // Artwork is costly to send, so it is encoded once per track.
    private var artworkFor: String? = null
    private var artwork: ByteArray? = null

    fun of(context: Context, controller: MediaController): Map<String, Any?>? {
        val metadata = controller.metadata ?: return null
        val title = metadata.getString(MediaMetadata.METADATA_KEY_TITLE)?.takeIf { it.isNotBlank() } ?: return null
        val artist = metadata.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: metadata.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST).orEmpty()
        val state = controller.playbackState
        val playing = state?.state == PlaybackState.STATE_PLAYING
        val key = "${controller.packageName}|$title|$artist"
        if (key != artworkFor) {
            artworkFor = key
            artwork = (metadata.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART) ?: metadata.getBitmap(MediaMetadata.METADATA_KEY_ART))
                ?.let(::encode)
        }
        return mapOf(
            "app" to appLabel(context, controller.packageName),
            "package" to controller.packageName,
            "title" to title,
            "artist" to artist,
            "album" to metadata.getString(MediaMetadata.METADATA_KEY_ALBUM).orEmpty(),
            "durationMs" to metadata.getLong(MediaMetadata.METADATA_KEY_DURATION),
            "positionMs" to positionNow(state, playing),
            "sampledAtMs" to System.currentTimeMillis(),
            "speed" to (state?.playbackSpeed?.takeIf { it > 0f } ?: 1f).toDouble(),
            "playing" to playing,
            "artwork" to artwork,
        )
    }

    /** The player reports where it was at its last update; carry that forward to now. */
    private fun positionNow(state: PlaybackState?, playing: Boolean): Long {
        if (state == null) return 0
        if (!playing || state.lastPositionUpdateTime <= 0) return state.position
        val elapsed = SystemClock.elapsedRealtime() - state.lastPositionUpdateTime
        return state.position + (elapsed * state.playbackSpeed).toLong()
    }

    private fun encode(bitmap: Bitmap): ByteArray {
        val scaled = Bitmap.createScaledBitmap(bitmap, ARTWORK_SIZE, ARTWORK_SIZE * bitmap.height / bitmap.width.coerceAtLeast(1), true)
        return ByteArrayOutputStream().also { scaled.compress(Bitmap.CompressFormat.JPEG, 85, it) }.toByteArray()
    }

    private fun appLabel(context: Context, pkg: String): String = runCatching {
        val pm = context.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    }.getOrDefault(pkg)
}
