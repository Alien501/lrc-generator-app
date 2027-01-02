package `in`.alien501.lrcgen.nowplaying

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import `in`.alien501.lrcgen.MainActivity
import `in`.alien501.lrcgen.R

/** A home-screen widget with the line being sung. It shows whatever the lock-screen lyrics last showed. */
class LyricsWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = draw(context, manager, ids)

    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            draw(context, manager, manager.getAppWidgetIds(ComponentName(context, LyricsWidget::class.java)))
        }

        private fun draw(context: Context, manager: AppWidgetManager, ids: IntArray) {
            if (ids.isEmpty()) return
            val glance = LyricsGlance.saved(context)
            val open = PendingIntent.getActivity(
                context, 2,
                Intent(context, MainActivity::class.java).putExtra(MainActivity.OPEN_NOW_PLAYING, true)
                    .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val views = RemoteViews(context.packageName, R.layout.lyrics_widget).apply {
                setOnClickPendingIntent(R.id.widget_root, open)
                if (glance == null || glance.title.isBlank()) {
                    setTextViewText(R.id.widget_song, "LRC Generator")
                    setTextViewText(R.id.widget_line, "Play a song to see its lyrics")
                    setViewVisibility(R.id.widget_next, View.GONE)
                } else {
                    setTextViewText(R.id.widget_song, listOf(glance.title, glance.artist).filter(String::isNotBlank).joinToString(" · "))
                    setTextViewText(R.id.widget_line, glance.line.ifBlank { "♪" })
                    setTextViewText(R.id.widget_next, glance.next)
                    setViewVisibility(R.id.widget_next, if (glance.next.isBlank()) View.GONE else View.VISIBLE)
                }
            }
            manager.updateAppWidget(ids, views)
        }
    }
}
