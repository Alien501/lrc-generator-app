package `in`.alien501.lrcgen.nowplaying

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.app.NotificationManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** The Android side of `lib/data/android/android_now_playing.dart`. */
class NowPlayingBridge(private val context: Context) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var sink: EventChannel.EventSink? = null
    private val forward: (Map<String, Any?>?) -> Unit = { snapshot -> main.post { sink?.success(snapshot) } }

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "lrc_generator/now_playing").also { it.setMethodCallHandler(this) }
        EventChannel(messenger, "lrc_generator/now_playing/changes").setStreamHandler(this)
    }

    // Kept until Dart asks, since a tap can arrive before Dart is listening (a cold start).
    private var openRequested = false

    /** A tap on the lock-screen lyrics or the widget. */
    fun openNowPlaying() {
        openRequested = true
        channel?.invokeMethod("openNowPlaying", null)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        NowPlayingHub.listen(forward)
    }

    override fun onCancel(arguments: Any?) {
        NowPlayingHub.stopListening(forward)
        sink = null
    }

    private fun isAllowed(): Boolean {
        val component = ComponentName(context, NowPlayingListener::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            return context.getSystemService(NotificationManager::class.java).isNotificationListenerAccessGranted(component)
        }
        val enabled = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners").orEmpty()
        return enabled.split(':').any { it == component.flattenToString() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val controls = NowPlayingHub.controller?.transportControls
        when (call.method) {
            "isAllowed" -> result.success(isAllowed())
            "openAccessSettings" -> {
                val component = ComponentName(context, NowPlayingListener::class.java)
                val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                        .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, component.flattenToString())
                } else {
                    Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS")
                }
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                result.success(null)
            }
            "takeOpenRequest" -> {
                result.success(openRequested)
                openRequested = false
            }
            "play" -> result.success(controls?.play())
            "pause" -> result.success(controls?.pause())
            "seek" -> result.success(controls?.seekTo((call.argument<Number>("ms") ?: 0).toLong()))
            "showGlance" -> {
                LyricsService.show(context, LyricsGlance.from(call.arguments as Map<*, *>))
                result.success(null)
            }
            "hideGlance" -> {
                LyricsService.stop(context)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
