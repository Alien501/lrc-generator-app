package `in`.alien501.lrcgen.video

import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** A word of a sung line, with when it is sung (already filled in by Dart, the same as the preview). */
class VideoWord(val text: String, val start: Double, val end: Double, val joinsNext: Boolean)

class VideoLine(val start: Double, val text: String, val words: List<VideoWord>, val timed: Boolean)

/** What a lyric video shows. `vertical` is 1080×1920, else 1920×1080; `list` is sing along, else one big line. */
class VideoScene(
    val vertical: Boolean,
    val list: Boolean,
    val lines: List<VideoLine>,
    val title: String,
    val artist: String,
    val cover: Bitmap?,
) {
    val width = if (vertical) 1080 else 1920
    val height = if (vertical) 1920 else 1080
}

/**
 * Draws a lyric video frame by frame: the same layout as the website's `lib/video/frame.ts`, so a video looks the
 * same wherever it was made. Change one, change the other.
 */
class VideoPainter(assets: AssetManager, private val scene: VideoScene) {
    private val bold = Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/Geist-ExtraBold.ttf")
    private val semiBold = Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/Geist-SemiBold.ttf")
    private val medium = Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/Geist-Medium.ttf")
    private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = bold }
    // Margins from the short side, so a landscape frame isn't given huge ones.
    private val pad = (min(scene.width, scene.height) * 0.078f).roundToInt().toFloat()

    // Lyrics sit between the song's name and the watermark, fading out at both edges.
    private val lyricsTop = pad + 112 + 40
    private val lyricsBottom = scene.height - pad - 60
    private val backdrop = makeBackdrop()

    private val listGap = (if (scene.vertical) 72f else 64f) * 0.55f

    /** Each line's size, rows and top in the sing-along list: the same for every frame, so worked out once. */
    private val listLayout by lazy {
        val maxWidth = scene.width - pad * 2
        val sizes = scene.lines.map { fit(it, if (scene.vertical) 72f else 64f, maxWidth) }
        val rows = scene.lines.mapIndexed { i, line -> text.textSize = sizes[i]; layout(line, maxWidth) }
        val tops = FloatArray(rows.size)
        var y = 0f
        for (i in rows.indices) {
            tops[i] = y
            y += rows[i].size * sizes[i] * 1.18f + listGap
        }
        Triple(sizes, rows, tops)
    }

    fun draw(canvas: Canvas, time: Double) {
        canvas.drawBitmap(backdrop, 0f, 0f, null)
        val active = scene.lines.indexOfLast { it.start <= time }
        if (scene.list) drawList(canvas, time, active) else drawSingle(canvas, time, active)
    }

    /** The blurred cover, the song's name and the watermark never change: drawn once. */
    private fun makeBackdrop(): Bitmap {
        val bitmap = Bitmap.createBitmap(scene.width, scene.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val (w, h) = scene.width.toFloat() to scene.height.toFloat()
        val cover = scene.cover
        if (cover == null) {
            canvas.drawPaint(Paint().apply { shader = LinearGradient(0f, 0f, w, h, Color.rgb(38, 38, 38), Color.rgb(10, 10, 10), Shader.TileMode.CLAMP) })
        } else {
            val tiny = blurred(cover)
            val scale = max(w / tiny.width, h / tiny.height) * 1.3f
            val (dw, dh) = tiny.width * scale to tiny.height * scale
            canvas.drawBitmap(tiny, null, RectF((w - dw) / 2, (h - dh) / 2, (w + dw) / 2, (h + dh) / 2), Paint(Paint.FILTER_BITMAP_FLAG))
            canvas.drawPaint(Paint().apply { shader = LinearGradient(0f, 0f, 0f, h, Color.argb(64, 0, 0, 0), Color.argb(153, 0, 0, 0), Shader.TileMode.CLAMP) })
        }
        drawHeader(canvas)
        drawWatermark(canvas)
        return bitmap
    }

    /**
     * The cover shrunk to a small square and box-blurred three times (close to a Gaussian), to be stretched over the
     * frame: blurring the full-size frame would take far longer, and stretching alone leaves visible blocks.
     */
    private fun blurred(cover: Bitmap): Bitmap {
        val size = 48
        val small = Bitmap.createScaledBitmap(cover, size, size, true)
        val pixels = IntArray(size * size).also { small.getPixels(it, 0, size, 0, 0, size, size) }
        repeat(3) {
            boxBlur(pixels, size, horizontal = true)
            boxBlur(pixels, size, horizontal = false)
        }
        return Bitmap.createBitmap(pixels, size, size, Bitmap.Config.ARGB_8888)
    }

    private fun boxBlur(pixels: IntArray, size: Int, horizontal: Boolean, radius: Int = 5) {
        val copy = pixels.copyOf()
        for (a in 0 until size) for (b in 0 until size) {
            var r = 0; var g = 0; var bl = 0; var n = 0
            for (d in -radius..radius) {
                val k = (b + d).coerceIn(0, size - 1)
                val c = if (horizontal) copy[a * size + k] else copy[k * size + a]
                r += Color.red(c); g += Color.green(c); bl += Color.blue(c); n++
            }
            pixels[if (horizontal) a * size + b else b * size + a] = Color.rgb(r / n, g / n, bl / n)
        }
    }

    /** The text size for [line]: [size], or smaller when one of its words is wider than the frame on its own. */
    private fun fit(line: VideoLine, size: Float, maxWidth: Float): Float {
        text.textSize = size
        val widest = groupsOf(line).maxOfOrNull { g -> text.measureText(g.joinToString("") { line.words[it].text }) } ?: 0f
        return if (widest > maxWidth) size * maxWidth / widest else size
    }

    private fun groupsOf(line: VideoLine): List<List<Int>> {
        val groups = mutableListOf<MutableList<Int>>()
        line.words.forEachIndexed { i, _ -> if (i == 0 || !line.words[i - 1].joinsNext) groups.add(mutableListOf()); groups.last().add(i) }
        return groups
    }

    private fun drawHeader(canvas: Canvas) {
        val size = 112f
        var x = pad
        scene.cover?.let { cover ->
            canvas.save()
            canvas.clipPath(Path().apply { addRoundRect(RectF(pad, pad, pad + size, pad + size), 20f, 20f, Path.Direction.CW) })
            val scale = max(size / cover.width, size / cover.height)
            val (w, h) = cover.width * scale to cover.height * scale
            canvas.drawBitmap(cover, null, RectF(pad + (size - w) / 2, pad + (size - h) / 2, pad + (size + w) / 2, pad + (size + h) / 2), Paint(Paint.FILTER_BITMAP_FLAG))
            canvas.restore()
            x += size + 28
        }
        val maxWidth = scene.width - pad - x
        val title = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = bold; textSize = 40f; color = Color.WHITE }
        canvas.drawText(ellipsize(title, scene.title, maxWidth), x, pad + if (scene.artist.isEmpty()) 70 else 50, title)
        if (scene.artist.isNotEmpty()) {
            val artist = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = medium; textSize = 32f; color = Color.argb(179, 255, 255, 255) }
            canvas.drawText(ellipsize(artist, scene.artist, maxWidth), x, pad + 94, artist)
        }
    }

    /** The same mark as the share card, in the same corner; it can't be turned off. */
    private fun drawWatermark(canvas: Canvas) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = semiBold
            textSize = 28f
            color = Color.argb(140, 255, 255, 255)
            textAlign = Paint.Align.RIGHT
        }
        canvas.drawText(WATERMARK, scene.width - pad, scene.height - pad - paint.descent(), paint)
    }

    /** Like sing along: every line, the sung one in full white and centred, the list sliding up as lines change. */
    private fun drawList(canvas: Canvas, time: Double, active: Int) {
        val (sizes, rows, tops) = listLayout
        val gap = listGap
        val heights = rows.mapIndexed { i, r -> r.size * sizes[i] * 1.18f }
        fun centreOf(i: Int) = if (i < 0) -gap else tops[i] + heights[i] / 2
        val since = if (active >= 0) time - scene.lines[active].start else MOVE
        val p = easeOut(min(1.0, since / MOVE)).toFloat()
        val centre = centreOf(active - 1) + (centreOf(active) - centreOf(active - 1)) * p
        val offset = (lyricsTop + lyricsBottom) / 2 - centre

        canvas.save()
        canvas.clipRect(0f, lyricsTop, scene.width.toFloat(), lyricsBottom)
        for (i in rows.indices) {
            val top = tops[i] + offset
            if (top > scene.height || top + heights[i] < 0) continue
            val alpha = when {
                i == active -> 0.35f + 0.65f * p
                i == active - 1 -> 1 - 0.75f * p
                i < active -> 0.25f
                else -> 0.35f
            }
            // Lines fade out under the header and the watermark instead of being cut.
            val edge = ((min(top - lyricsTop, lyricsBottom - (top + heights[i])) / (sizes[i] * 2)) + 0.5f).coerceIn(0f, 1f)
            drawRows(canvas, scene.lines[i], rows[i], pad, top, sizes[i], alpha * edge, if (i == active) time else null, centred = false)
        }
        canvas.restore()
    }

    /** One big line at a time, centred, word by word when the words are timed. */
    private fun drawSingle(canvas: Canvas, time: Double, active: Int) {
        if (active < 0) return
        val line = scene.lines[active]
        var size = fit(line, if (scene.vertical) 104f else 96f, scene.width - pad * 2)
        text.textSize = size
        var rows = layout(line, scene.width - pad * 2)
        // A long line shrinks rather than running off the frame.
        while (rows.size > 4 && size > 56) {
            size -= 8
            text.textSize = size
            rows = layout(line, scene.width - pad * 2)
        }
        val blockHeight = rows.size * size * 1.15f
        val p = easeOut(min(1.0, (time - line.start) / 0.3)).toFloat()
        // Enters rising a little, as the app's fadeRise does.
        val top = (lyricsTop + lyricsBottom - blockHeight) / 2 + (1 - p) * size * 0.3f
        drawRows(canvas, line, rows, scene.width / 2f, top, size, p, time, centred = true)
    }

    /** A line wrapped to `maxWidth`: rows of word groups (a group is a word, or the syllables of one). */
    private fun layout(line: VideoLine, maxWidth: Float): List<List<List<Int>>> {
        val groups = groupsOf(line)
        fun textOf(group: List<Int>) = group.joinToString("") { line.words[it].text }
        val rows = mutableListOf<List<List<Int>>>()
        var row = mutableListOf<List<Int>>()
        for (group in groups) {
            val next = row + listOf(group)
            if (row.isNotEmpty() && text.measureText(next.joinToString(" ") { textOf(it) }) > maxWidth) {
                rows.add(row)
                row = mutableListOf(group)
            } else {
                row = next.toMutableList()
            }
        }
        if (row.isNotEmpty()) rows.add(row)
        return rows
    }

    /** Draws a line's rows. While it is sung (`time` set), each word fills from faded to white as it is sung. */
    private fun drawRows(
        canvas: Canvas,
        line: VideoLine,
        rows: List<List<List<Int>>>,
        x: Float,
        top: Float,
        size: Float,
        alpha: Float,
        time: Double?,
        centred: Boolean,
    ) {
        text.textSize = size
        val space = text.measureText(" ")
        // Paint draws from the baseline; the web draws from the top of the text.
        val baseline = -text.ascent()
        rows.forEachIndexed { r, row ->
            val y = top + r * size * (if (centred) 1.15f else 1.18f) + baseline
            val rowText = row.joinToString(" ") { g -> g.joinToString("") { line.words[it].text } }
            var wx = if (centred) x - text.measureText(rowText) / 2 else x
            if (time == null || !line.timed) {
                text.color = white(alpha)
                canvas.drawText(rowText, wx, y, text)
                return@forEachIndexed
            }
            for (group in row) {
                for (i in group) {
                    val word = line.words[i]
                    val w = text.measureText(word.text)
                    val fill = ((time - word.start) / max(0.05, word.end - word.start)).coerceIn(0.0, 1.0).toFloat()
                    text.color = white(alpha * 0.45f)
                    canvas.drawText(word.text, wx, y, text)
                    if (fill > 0) {
                        canvas.save()
                        canvas.clipRect(wx, y - baseline - size * 0.2f, wx + w * fill, y - baseline + size * 1.2f)
                        text.color = white(alpha)
                        canvas.drawText(word.text, wx, y, text)
                        canvas.restore()
                    }
                    wx += w
                }
                wx += space
            }
        }
    }

    private fun white(alpha: Float) = Color.argb((alpha.coerceIn(0f, 1f) * 255).roundToInt(), 255, 255, 255)

    private fun ellipsize(paint: Paint, value: String, maxWidth: Float): String {
        if (paint.measureText(value) <= maxWidth) return value
        var cut = value
        while (cut.isNotEmpty() && paint.measureText("$cut…") > maxWidth) cut = cut.dropLast(1)
        return "$cut…"
    }

    companion object {
        private const val WATERMARK = "LRC Generator · lrc-gen.alien501.in"

        /** A new line slides into place this fast, with the app's ease-out. */
        private const val MOVE = 0.45

        /** The y of the app's ease-out curve, cubic-bezier(0.23, 1, 0.32, 1), at progress `x`. */
        fun easeOut(x: Double): Double {
            fun at(a: Double, b: Double, t: Double) = 3 * a * t * (1 - t) * (1 - t) + 3 * b * t * t * (1 - t) + t * t * t
            var lo = 0.0
            var hi = 1.0
            repeat(20) {
                val mid = (lo + hi) / 2
                if (at(0.23, 0.32, mid) < x) lo = mid else hi = mid
            }
            return at(1.0, 1.0, (lo + hi) / 2)
        }
    }
}
