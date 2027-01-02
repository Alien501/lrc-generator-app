package `in`.alien501.lrcgen.nowplaying

import android.content.Context

/** What the lock screen and the widget show: the line being sung, the next one, and whose song it is. */
data class LyricsGlance(val title: String, val artist: String, val line: String, val next: String) {
    fun save(context: Context) {
        prefs(context).edit()
            .putString("title", title).putString("artist", artist)
            .putString("line", line).putString("next", next)
            .apply()
    }

    companion object {
        fun from(args: Map<*, *>) = LyricsGlance(
            title = args["title"] as? String ?: "",
            artist = args["artist"] as? String ?: "",
            line = args["line"] as? String ?: "",
            next = args["next"] as? String ?: "",
        )

        /** The last glance shown, so a widget redrawn after a restart is not blank. */
        fun saved(context: Context): LyricsGlance? {
            val p = prefs(context)
            val title = p.getString("title", null) ?: return null
            return LyricsGlance(title, p.getString("artist", "")!!, p.getString("line", "")!!, p.getString("next", "")!!)
        }

        fun clear(context: Context) = prefs(context).edit().clear().apply()

        private fun prefs(context: Context) = context.getSharedPreferences("lyrics_glance", Context.MODE_PRIVATE)
    }
}
