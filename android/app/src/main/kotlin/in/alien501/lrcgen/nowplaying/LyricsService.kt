package `in`.alien501.lrcgen.nowplaying

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import `in`.alien501.lrcgen.MainActivity
import `in`.alien501.lrcgen.R

/**
 * Keeps the current lyric line on the lock screen while music plays in another app. Running in the foreground also
 * keeps the app's process, and with it the lyric timing, alive after the app is swiped away.
 */
class LyricsService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stop(this)
            return START_NOT_STICKY
        }
        val notification = build(this, LyricsGlance.saved(this))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(ID, notification)
        }
        return START_NOT_STICKY
    }

    companion object {
        private const val CHANNEL = "lyrics"
        private const val ID = 7
        private const val ACTION_STOP = "in.alien501.lrcgen.STOP_LYRICS"
        private var running = false

        // The notification goes first: the widget is redrawn by the launcher, which is slower.
        fun show(context: Context, glance: LyricsGlance) {
            if (running) context.getSystemService(NotificationManager::class.java).notify(ID, build(context, glance))
            glance.save(context)
            if (!running) {
                running = true
                context.startForegroundService(Intent(context, LyricsService::class.java))
            }
            LyricsWidget.refresh(context)
        }

        fun stop(context: Context) {
            running = false
            context.stopService(Intent(context, LyricsService::class.java))
            LyricsGlance.clear(context)
            LyricsWidget.refresh(context)
        }

        private fun build(context: Context, glance: LyricsGlance?): Notification {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (manager.getNotificationChannel(CHANNEL) == null) {
                manager.createNotificationChannel(
                    NotificationChannel(CHANNEL, "Lyrics on the lock screen", NotificationManager.IMPORTANCE_DEFAULT).apply {
                        description = "The line being sung, for music playing in other apps."
                        setSound(null, null)
                        enableVibration(false)
                        setShowBadge(false)
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    },
                )
            }
            val open = PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).putExtra(MainActivity.OPEN_NOW_PLAYING, true)
                    .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val hide = PendingIntent.getService(
                context, 1, Intent(context, LyricsService::class.java).setAction(ACTION_STOP), PendingIntent.FLAG_IMMUTABLE,
            )
            return Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_lyrics)
                .setContentTitle(if (glance == null || glance.title.isBlank()) "Waiting for music" else glance.line.ifBlank { "♪" })
                .setContentText(glance?.next.orEmpty())
                .setSubText(glance?.let { listOf(it.title, it.artist).filter(String::isNotBlank).joinToString(" · ") })
                .setContentIntent(open)
                .addAction(Notification.Action.Builder(null, "Hide", hide).build())
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setCategory(Notification.CATEGORY_STATUS)
                .build()
        }
    }
}
