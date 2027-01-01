package `in`.alien501.lrcgen.nowplaying

import android.media.session.MediaController

/** The latest reading and the controller behind it, shared by the listener and the Flutter bridge. */
object NowPlayingHub {
    private val listeners = mutableSetOf<(Map<String, Any?>?) -> Unit>()

    var latest: Map<String, Any?>? = null
        private set
    var controller: MediaController? = null
        private set

    fun update(controller: MediaController?, snapshot: Map<String, Any?>?) {
        this.controller = controller
        latest = snapshot
        listeners.toList().forEach { it(snapshot) }
    }

    fun listen(listener: (Map<String, Any?>?) -> Unit) {
        listeners += listener
        listener(latest)
    }

    fun stopListening(listener: (Map<String, Any?>?) -> Unit) {
        listeners -= listener
    }
}
