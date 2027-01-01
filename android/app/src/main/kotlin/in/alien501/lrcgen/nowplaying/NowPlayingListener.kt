package `in`.alien501.lrcgen.nowplaying

import android.content.ComponentName
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService

/**
 * Follows whatever another app is playing. Android only shares other apps' media sessions with an enabled
 * notification listener; no notification content is read.
 */
class NowPlayingListener : NotificationListenerService() {
    private val main = Handler(Looper.getMainLooper())
    private var sessions: MediaSessionManager? = null
    private var current: MediaController? = null

    private val sessionsChanged = MediaSessionManager.OnActiveSessionsChangedListener { follow(it.orEmpty()) }

    private val callback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) = publish()
        override fun onPlaybackStateChanged(state: PlaybackState?) = publish()
        override fun onSessionDestroyed() = follow(sessions?.getActiveSessions(component).orEmpty())
    }

    private val component get() = ComponentName(this, NowPlayingListener::class.java)

    override fun onListenerConnected() {
        val manager = getSystemService(MediaSessionManager::class.java)
        sessions = manager
        manager.addOnActiveSessionsChangedListener(sessionsChanged, component, main)
        follow(manager.getActiveSessions(component))
    }

    override fun onListenerDisconnected() {
        sessions?.removeOnActiveSessionsChangedListener(sessionsChanged)
        current?.unregisterCallback(callback)
        current = null
        NowPlayingHub.update(null, null)
    }

    /** The playing session wins; otherwise the most recent one. Our own player is never followed. */
    private fun follow(controllers: List<MediaController>) {
        val others = controllers.filter { it.packageName != packageName }
        val next = others.firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING } ?: others.firstOrNull()
        if (next?.sessionToken != current?.sessionToken) {
            current?.unregisterCallback(callback)
            next?.registerCallback(callback, main)
            current = next
        }
        publish()
    }

    private fun publish() {
        val controller = current
        NowPlayingHub.update(controller, controller?.let { NowPlayingSnapshot.of(this, it) })
    }
}
