package `in`.alien501.lrcgen

import android.content.Context
import android.content.Intent
import android.view.WindowManager
import `in`.alien501.lrcgen.nowplaying.NowPlayingBridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

class MainActivity : FlutterActivity() {
    private var bridge: MediaBridge? = null
    private var nowPlaying: NowPlayingBridge? = null

    // One engine for the life of the process: while lock-screen lyrics run, the lyric timing outlives the activity.
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        FlutterEngineCache.getInstance().get(ENGINE) ?: FlutterEngine(context.applicationContext).also {
            it.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
            FlutterEngineCache.getInstance().put(ENGINE, it)
        }

    override fun shouldDestroyEngineWithHost() = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        bridge = MediaBridge(applicationContext, ::keepScreenOn).also {
            it.attach(messenger)
            it.receive(intent)
        }
        nowPlaying = NowPlayingBridge(applicationContext).also { it.attach(messenger) }
        openNowPlayingIfAsked(intent)
    }

    private fun keepScreenOn(on: Boolean) {
        if (on) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        bridge?.receive(intent)
        openNowPlayingIfAsked(intent)
    }

    private fun openNowPlayingIfAsked(intent: Intent?) {
        if (intent?.getBooleanExtra(OPEN_NOW_PLAYING, false) == true) {
            intent.removeExtra(OPEN_NOW_PLAYING)
            nowPlaying?.openNowPlaying()
        }
    }

    companion object {
        const val OPEN_NOW_PLAYING = "open_now_playing"
        private const val ENGINE = "main"
    }
}
