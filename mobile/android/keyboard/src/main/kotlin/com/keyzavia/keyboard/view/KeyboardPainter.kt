package com.keyzavia.keyboard.view

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.text.TextPaint
import android.text.TextUtils
import com.keyzavia.keyboard.engine.KeyAction
import com.keyzavia.keyboard.theme.BackgroundType
import com.keyzavia.keyboard.theme.KeyShape
import com.keyzavia.keyboard.theme.KeyboardTheme
import com.keyzavia.keyboard.theme.PressEffect
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

enum class Icon { SHIFT, SHIFT_ON, CAPS_LOCK, DELETE, NEWLINE, GO, SEARCH, SEND, NEXT, PREVIOUS, DONE, THEMES, SETTINGS, CLOSE, INFO, EMOJI, STICKER, BACK }

/** One cell of the suggestion strip: [label] is shown, [value] is typed. */
data class Slot(val label: String, val value: String, val highlighted: Boolean = false)

/** An emoji in the strip (a panel tab or a search result), or a sticker pack's [picture]. */
class StripItem(val value: String, val description: String, val picture: Bitmap? = null)

/**
 * Draws a theme on a Canvas, shape for shape like `render-svg.ts` (the catalog previews).
 * Holds no state about touches: [KeyboardView] says what is pressed.
 */
internal class KeyboardPainter(private val dp: Float) {
    lateinit var theme: KeyboardTheme
    var typeface: Typeface = Typeface.DEFAULT
    var background: Bitmap? = null

    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val text = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER }
    private val pictures = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private val rect = RectF()
    private val path = Path()
    private var gradient: Shader? = null
    private var gradientSize = 0L
    private val source = Rect()
    private val target = RectF()

    fun drawBackground(canvas: Canvas, width: Float, height: Float) {
        val t = theme
        fill.shader = null
        fill.color = t.backgroundColor
        if (t.backgroundType == BackgroundType.GRADIENT && t.gradientColors.size >= 2) fill.shader = gradientShader(width, height)
        canvas.drawRect(0f, 0f, width, height, fill)
        fill.shader = null
        background?.takeIf { t.backgroundType == BackgroundType.IMAGE }?.let { bitmap ->
            // Cover the keyboard, cropping the image like `preserveAspectRatio="xMidYMid slice"`.
            val scale = maxOf(width / bitmap.width, height / bitmap.height)
            val w = (width / scale).toInt()
            val h = (height / scale).toInt()
            source.set((bitmap.width - w) / 2, (bitmap.height - h) / 2, (bitmap.width + w) / 2, (bitmap.height + h) / 2)
            target.set(0f, 0f, width, height)
            canvas.drawBitmap(bitmap, source, target, fill)
        }
        if (t.brightness != 0f) {
            fill.color = withAlpha(if (t.brightness < 0) BLACK else WHITE, kotlin.math.abs(t.brightness) * 0.6f)
            canvas.drawRect(0f, 0f, width, height, fill)
        }
    }

    /** Same geometry as the SVG gradients: built in a unit square, then stretched to the keyboard. */
    private fun gradientShader(width: Float, height: Float): Shader {
        val size = (width.toLong() shl 32) or height.toLong()
        gradient?.takeIf { gradientSize == size }?.let { return it }
        val t = theme
        val colors = t.gradientColors.toIntArray()
        val stops = FloatArray(colors.size) { it / (colors.size - 1f) }
        val shader = if (t.gradientRadial) {
            RadialGradient(0.5f, 0.4f, 0.75f, colors, stops, Shader.TileMode.CLAMP)
        } else {
            val angle = Math.toRadians(t.gradientAngle - 90.0)
            val x = (cos(angle) / 2).toFloat()
            val y = (sin(angle) / 2).toFloat()
            LinearGradient(0.5f - x, 0.5f - y, 0.5f + x, 0.5f + y, colors, stops, Shader.TileMode.CLAMP)
        }
        shader.setLocalMatrix(Matrix().apply { setScale(width, height) })
        gradient = shader
        gradientSize = size
        return shader
    }

    fun resetCaches() {
        gradient = null
    }

    fun drawKey(canvas: Canvas, box: KeyBox, label: String?, icon: Icon?, pressed: Boolean, hint: String?, spaceLabel: String?) {
        val t = theme
        val b = box.body
        val special = box.key.isSpecial
        var color = if (special) t.specialKeyColor else t.keyColor
        if (pressed) color = t.pressedColor ?: blend(color, t.textColor, 0.18f)
        val ink = if (special) t.specialTextColor else t.textColor
        val radius = min(t.keyRadius * dp, b.height / 2)
        val round = box.key.action != KeyAction.Space && !special

        if (pressed && t.pressEffect == PressEffect.GLOW) {
            for (ring in 1..3) {
                fill.color = withAlpha(t.suggestionHighlightColor, 0.18f / ring)
                rect.set(b.left - ring * 2 * dp, b.top - ring * 2 * dp, b.right + ring * 2 * dp, b.bottom + ring * 2 * dp)
                canvas.drawRoundRect(rect, radius + ring * 2 * dp, radius + ring * 2 * dp, fill)
            }
        }
        if (t.shadow && t.keyShape != KeyShape.UNDERLINE) {
            fill.color = withAlpha(BLACK, 0.22f)
            rect.set(b.left, b.top + 2 * dp, b.right, b.bottom + 2 * dp)
            canvas.drawRoundRect(rect, radius, radius, fill)
        }

        fill.color = withAlpha(color, t.keyOpacity)
        when {
            t.keyShape == KeyShape.UNDERLINE -> {
                rect.set(b.left + b.width * 0.15f, b.bottom - 3 * dp, b.right - b.width * 0.15f, b.bottom - dp)
                canvas.drawRoundRect(rect, dp, dp, fill)
            }
            t.keyShape == KeyShape.OUTLINE -> {
                stroke.color = withAlpha(color, t.keyOpacity)
                stroke.strokeWidth = (t.borderWidth.takeIf { it > 0 } ?: 1.5f) * dp
                rect.set(b.left + dp, b.top + dp, b.right - dp, b.bottom - dp)
                canvas.drawRoundRect(rect, radius, radius, stroke)
                if (pressed) canvas.drawRoundRect(rect, radius, radius, fill.apply { alpha = alpha / 3 })
            }
            t.keyShape == KeyShape.CIRCLE && round -> {
                canvas.drawCircle(b.centerX, b.centerY, min(b.width, b.height) / 2, fill)
                border(canvas) { canvas.drawCircle(b.centerX, b.centerY, min(b.width, b.height) / 2, it) }
            }
            else -> {
                val r = if (t.keyShape == KeyShape.CIRCLE) b.height / 2 else radius
                rect.set(b.left, b.top, b.right, b.bottom)
                canvas.drawRoundRect(rect, r, r, fill)
                border(canvas) { canvas.drawRoundRect(rect, r, r, it) }
                if (t.keyShape == KeyShape.BUBBLE) {
                    fill.color = withAlpha(WHITE, 0.28f)
                    rect.set(b.centerX - b.width * 0.32f, b.top + b.height * 0.16f, b.centerX + b.width * 0.32f, b.top + b.height * 0.40f)
                    canvas.drawOval(rect, fill)
                }
            }
        }

        if (icon != null) {
            drawIcon(canvas, icon, b.centerX, b.centerY, 9 * dp, ink)
        } else if (!label.isNullOrEmpty()) {
            val size = (if (label.length > 1) 15f else 21f) * dp * t.textScale
            drawText(canvas, label, b.centerX, b.centerY, size, ink, typeface)
        }
        if (spaceLabel != null) drawText(canvas, spaceLabel, b.centerX, b.centerY, 13 * dp, withAlpha(ink, 0.55f), typeface)
        if (hint != null) {
            text.textAlign = Paint.Align.RIGHT
            drawText(canvas, hint, b.right - 5 * dp, b.top + 9 * dp, 10 * dp, withAlpha(ink, 0.6f), typeface)
            text.textAlign = Paint.Align.CENTER
        }
    }

    private inline fun border(canvas: Canvas, draw: (Paint) -> Unit) {
        val t = theme
        if (t.borderWidth <= 0f) return
        stroke.color = t.borderColor
        stroke.strokeWidth = t.borderWidth * dp
        draw(stroke)
    }

    /** "ripple" effect: a circle spreading from the finger, inside the key. */
    fun drawRipple(canvas: Canvas, box: KeyBox, x: Float, y: Float, progress: Float) {
        val b = box.body
        val radius = min(theme.keyRadius * dp, b.height / 2)
        canvas.save()
        rect.set(b.left, b.top, b.right, b.bottom)
        path.reset()
        path.addRoundRect(rect, radius, radius, Path.Direction.CW)
        canvas.clipPath(path)
        fill.color = withAlpha(theme.suggestionHighlightColor, 0.35f * (1 - progress))
        canvas.drawCircle(x, y, maxOf(b.width, b.height) * progress, fill)
        canvas.restore()
    }

    /** Magnified letter above the pressed key ("pop" effect); never in password fields. */
    fun drawPreview(canvas: Canvas, box: KeyBox, label: String, viewWidth: Float) {
        val b = box.body
        val w = b.width * 1.3f
        val h = b.height * 1.2f
        val left = (b.centerX - w / 2).coerceIn(0f, viewWidth - w)
        val bottom = b.top + b.height * 0.25f
        val top = (bottom - h).coerceAtLeast(0f)
        panel(canvas, left, top, left + w, top + h)
        drawText(canvas, label, left + w / 2, top + h / 2, 30 * dp * theme.textScale, theme.textColor, typeface)
    }

    /** Accents and other characters of a long-pressed key; [selected] is under the finger. */
    fun drawPopup(canvas: Canvas, popup: AlternativesPopup) {
        panel(canvas, popup.left, popup.top, popup.right, popup.bottom)
        popup.labels.forEachIndexed { i, label ->
            val cell = popup.cell(i)
            if (i == popup.selected) {
                fill.color = withAlpha(theme.suggestionHighlightColor, 0.25f)
                rect.set(cell.left + 2 * dp, cell.top + 2 * dp, cell.right - 2 * dp, cell.bottom - 2 * dp)
                canvas.drawRoundRect(rect, 6 * dp, 6 * dp, fill)
            }
            drawText(canvas, label, cell.centerX, cell.centerY, 20 * dp * theme.textScale, theme.textColor, typeface)
        }
    }

    private fun panel(canvas: Canvas, left: Float, top: Float, right: Float, bottom: Float) {
        fill.color = withAlpha(BLACK, 0.25f)
        rect.set(left, top + 2 * dp, right, bottom + 2 * dp)
        canvas.drawRoundRect(rect, 10 * dp, 10 * dp, fill)
        fill.color = opaque(theme.keyColor, theme.backgroundColor)
        rect.set(left, top, right, bottom)
        canvas.drawRoundRect(rect, 10 * dp, 10 * dp, fill)
    }

    fun drawStripBackground(canvas: Canvas, width: Float, height: Float) {
        theme.toolbarBackground?.let {
            fill.color = it
            canvas.drawRect(0f, 0f, width, height, fill)
        }
    }

    fun drawToolbarIcon(canvas: Canvas, icon: Icon, cx: Float, cy: Float) =
        drawIcon(canvas, icon, cx, cy, 11 * dp, withAlpha(theme.toolbarIconColor, 0.9f))

    /** « Aa » on the toolbar, and each style of the « Aa » bar written in itself; [active] is the one typed. */
    fun drawSample(canvas: Canvas, sample: String, cx: Float, cy: Float, active: Boolean) {
        if (active) {
            fill.color = withAlpha(theme.suggestionHighlightColor, 0.22f)
            rect.set(cx - 19 * dp, cy - 14 * dp, cx + 19 * dp, cy + 14 * dp)
            canvas.drawRoundRect(rect, 8 * dp, 8 * dp, fill)
        }
        val color = if (active) theme.suggestionHighlightColor else withAlpha(theme.toolbarIconColor, 0.9f)
        drawText(canvas, sample, cx, cy, 17 * dp, color, Typeface.create(typeface, Typeface.BOLD))
    }

    /** Language code in a rounded frame, e.g. « FR ». */
    fun drawLanguage(canvas: Canvas, code: String, cx: Float, cy: Float) {
        val color = withAlpha(theme.toolbarIconColor, 0.9f)
        stroke.color = color
        stroke.strokeWidth = 1.6f * dp
        rect.set(cx - 14 * dp, cy - 10 * dp, cx + 14 * dp, cy + 10 * dp)
        canvas.drawRoundRect(rect, 5 * dp, 5 * dp, stroke)
        drawText(canvas, code, cx, cy, 11 * dp, color, Typeface.create(typeface, Typeface.BOLD))
    }

    /** A suggestion; [separator]: a thin line on its left. */
    fun drawSlot(canvas: Canvas, slot: Slot?, box: Box, separator: Boolean) {
        if (separator) {
            fill.color = withAlpha(theme.suggestionTextColor, 0.2f)
            canvas.drawRect(box.left, box.height * 0.3f, box.left + dp, box.height * 0.7f, fill)
        }
        slot ?: return
        val color = if (slot.highlighted) theme.suggestionHighlightColor else theme.suggestionTextColor
        val face = if (slot.highlighted) Typeface.create(typeface, Typeface.BOLD) else typeface
        text.textSize = 16 * dp
        text.typeface = face
        val shown = TextUtils.ellipsize(slot.label, text, box.width - 12 * dp, TextUtils.TruncateAt.END).toString()
        drawText(canvas, shown, box.centerX, box.centerY, 16 * dp, color, face)
    }

    /** An emoji or pack picture of the strip; [selected] (the open tab) is underlined, [dim] ones are lighter. */
    fun drawItem(canvas: Canvas, item: StripItem, box: Box, selected: Boolean, dim: Boolean) {
        val picture = item.picture
        if (picture == null) {
            drawText(canvas, item.value, box.centerX, box.centerY, 20 * dp, withAlpha(BLACK, if (dim) 0.55f else 1f), typeface)
        } else {
            val scale = 24 * dp / maxOf(picture.width, picture.height)
            val halfWidth = picture.width * scale / 2
            val halfHeight = picture.height * scale / 2
            rect.set(box.centerX - halfWidth, box.centerY - halfHeight, box.centerX + halfWidth, box.centerY + halfHeight)
            pictures.alpha = if (dim) 140 else 255
            canvas.drawBitmap(picture, null, rect, pictures)
        }
        if (selected) {
            fill.color = theme.suggestionHighlightColor
            rect.set(box.centerX - 10 * dp, box.bottom - 4 * dp, box.centerX + 10 * dp, box.bottom - 2 * dp)
            canvas.drawRoundRect(rect, dp, dp, fill)
        }
    }

    /** The emoji search: [query] (or [hint] while empty) in a rounded field, a caret after it. */
    fun drawSearchField(canvas: Canvas, box: Box, query: String, hint: String) {
        fill.color = withAlpha(theme.suggestionTextColor, 0.1f)
        rect.set(box.left, box.top + 7 * dp, box.right, box.bottom - 7 * dp)
        canvas.drawRoundRect(rect, rect.height() / 2, rect.height() / 2, fill)
        text.textSize = 14 * dp
        text.typeface = typeface
        val room = rect.width() - 24 * dp
        val shown = if (query.isEmpty()) {
            TextUtils.ellipsize(hint, text, room, TextUtils.TruncateAt.END).toString()
        } else {
            TextUtils.ellipsize(query, text, room, TextUtils.TruncateAt.START).toString()
        }
        val color = if (query.isEmpty()) withAlpha(theme.suggestionTextColor, 0.55f) else theme.suggestionTextColor
        drawText(canvas, shown, rect.centerX(), rect.centerY(), 14 * dp, color, typeface)
        val caret = if (query.isEmpty()) rect.centerX() - text.measureText(shown) / 2 - 3 * dp else rect.centerX() + text.measureText(shown) / 2 + 2 * dp
        fill.color = theme.suggestionHighlightColor
        canvas.drawRect(caret, rect.centerY() - 8 * dp, caret + 1.5f * dp, rect.centerY() + 8 * dp, fill)
    }

    private fun drawText(canvas: Canvas, value: String, cx: Float, cy: Float, size: Float, color: Int, face: Typeface) {
        text.textSize = size
        text.color = color
        text.typeface = face
        val metrics = text.fontMetrics
        canvas.drawText(value, cx, cy - (metrics.ascent + metrics.descent) / 2, text)
    }

    /** Icons drawn with the paths of `render-svg.ts` so previews and keyboard look alike. */
    private fun drawIcon(canvas: Canvas, icon: Icon, cx: Float, cy: Float, s: Float, ink: Int) {
        stroke.color = ink
        stroke.strokeWidth = 2 * dp
        fill.color = ink
        path.reset()
        when (icon) {
            Icon.SHIFT, Icon.SHIFT_ON, Icon.CAPS_LOCK -> {
                path.moveTo(cx, cy - s)
                path.lineTo(cx + s, cy)
                path.rLineTo(-s / 2, 0f)
                path.rLineTo(0f, s)
                path.rLineTo(-s, 0f)
                path.rLineTo(0f, -s)
                path.rLineTo(-s / 2, 0f)
                path.close()
                canvas.drawPath(path, if (icon == Icon.SHIFT) stroke else fill.also { it.style = Paint.Style.FILL_AND_STROKE; it.strokeWidth = 2 * dp })
                fill.style = Paint.Style.FILL
                if (icon == Icon.CAPS_LOCK) canvas.drawLine(cx - s / 2, cy + s * 1.45f, cx + s / 2, cy + s * 1.45f, stroke)
            }
            Icon.DELETE -> {
                path.moveTo(cx - s * 1.2f, cy)
                path.rLineTo(s * 0.6f, -s * 0.8f)
                path.rLineTo(s * 1.8f, 0f)
                path.rLineTo(0f, s * 1.6f)
                path.rLineTo(-s * 1.8f, 0f)
                path.close()
                path.moveTo(cx, cy - s * 0.35f)
                path.rLineTo(s * 0.7f, s * 0.7f)
                path.rMoveTo(0f, -s * 0.7f)
                path.rLineTo(-s * 0.7f, s * 0.7f)
                canvas.drawPath(path, stroke)
            }
            Icon.NEWLINE -> {
                path.moveTo(cx + s, cy - s * 0.8f)
                path.rLineTo(0f, s * 0.8f)
                path.rLineTo(-s * 2, 0f)
                path.rMoveTo(s * 0.6f, -s * 0.6f)
                path.rLineTo(-s * 0.6f, s * 0.6f)
                path.rLineTo(s * 0.6f, s * 0.6f)
                canvas.drawPath(path, stroke)
            }
            Icon.GO, Icon.NEXT -> {
                path.moveTo(cx - s, cy)
                path.rLineTo(s * 1.8f, 0f)
                path.rMoveTo(-s * 0.7f, -s * 0.7f)
                path.rLineTo(s * 0.7f, s * 0.7f)
                path.rLineTo(-s * 0.7f, s * 0.7f)
                if (icon == Icon.NEXT) {
                    path.moveTo(cx + s * 1.1f, cy - s * 0.8f)
                    path.rLineTo(0f, s * 1.6f)
                }
                canvas.drawPath(path, stroke)
            }
            Icon.PREVIOUS -> {
                path.moveTo(cx + s, cy)
                path.rLineTo(-s * 1.8f, 0f)
                path.rMoveTo(s * 0.7f, -s * 0.7f)
                path.rLineTo(-s * 0.7f, s * 0.7f)
                path.rLineTo(s * 0.7f, s * 0.7f)
                path.moveTo(cx - s * 1.1f, cy - s * 0.8f)
                path.rLineTo(0f, s * 1.6f)
                canvas.drawPath(path, stroke)
            }
            Icon.SEARCH -> {
                canvas.drawCircle(cx - s * 0.2f, cy - s * 0.2f, s * 0.6f, stroke)
                canvas.drawLine(cx + s * 0.25f, cy + s * 0.25f, cx + s * 0.85f, cy + s * 0.85f, stroke)
            }
            Icon.SEND -> {
                path.moveTo(cx - s * 0.9f, cy - s * 0.8f)
                path.lineTo(cx + s, cy)
                path.lineTo(cx - s * 0.9f, cy + s * 0.8f)
                path.lineTo(cx - s * 0.5f, cy)
                path.close()
                path.moveTo(cx - s * 0.5f, cy)
                path.lineTo(cx + s * 0.2f, cy)
                canvas.drawPath(path, stroke)
            }
            Icon.DONE -> {
                path.moveTo(cx - s * 0.9f, cy)
                path.rLineTo(s * 0.6f, s * 0.6f)
                path.rLineTo(s * 1.2f, -s * 1.2f)
                canvas.drawPath(path, stroke)
            }
            Icon.THEMES -> {
                canvas.drawCircle(cx, cy, s, stroke)
                canvas.drawCircle(cx - s * 0.36f, cy - s * 0.24f, s * 0.18f, fill)
                canvas.drawCircle(cx + s * 0.2f, cy - s * 0.44f, s * 0.18f, fill)
                canvas.drawCircle(cx + s * 0.4f, cy + s * 0.16f, s * 0.18f, fill)
            }
            Icon.SETTINGS -> {
                stroke.strokeWidth = 3.5f * dp
                stroke.pathEffect = DashPathEffect(floatArrayOf(3 * dp, 2.2f * dp), 0f)
                stroke.strokeCap = Paint.Cap.BUTT
                canvas.drawCircle(cx, cy, s * 0.64f, stroke)
                stroke.pathEffect = null
                stroke.strokeCap = Paint.Cap.ROUND
                canvas.drawCircle(cx, cy, s * 0.24f, fill)
            }
            Icon.CLOSE -> {
                path.moveTo(cx - s * 0.55f, cy - s * 0.55f)
                path.rLineTo(s * 1.1f, s * 1.1f)
                path.rMoveTo(0f, -s * 1.1f)
                path.rLineTo(-s * 1.1f, s * 1.1f)
                canvas.drawPath(path, stroke)
            }
            Icon.INFO -> {
                canvas.drawCircle(cx, cy, s * 0.9f, stroke)
                canvas.drawCircle(cx, cy - s * 0.42f, s * 0.13f, fill)
                canvas.drawLine(cx, cy - s * 0.08f, cx, cy + s * 0.48f, stroke)
            }
            Icon.EMOJI -> {
                canvas.drawCircle(cx, cy, s, stroke)
                canvas.drawCircle(cx - s * 0.35f, cy - s * 0.2f, s * 0.12f, fill)
                canvas.drawCircle(cx + s * 0.35f, cy - s * 0.2f, s * 0.12f, fill)
                stroke.strokeWidth = 1.8f * dp
                path.moveTo(cx - s * 0.45f, cy + s * 0.25f)
                path.quadTo(cx, cy + s * 0.7f, cx + s * 0.45f, cy + s * 0.25f)
                canvas.drawPath(path, stroke)
            }
            Icon.STICKER -> {
                // A sheet with its top right corner folded.
                path.moveTo(cx - s, cy - s)
                path.rLineTo(s * 1.24f, 0f)
                path.rLineTo(s * 0.76f, s * 0.76f)
                path.rLineTo(0f, s * 1.24f)
                path.rLineTo(-s * 2, 0f)
                path.close()
                canvas.drawPath(path, stroke)
            }
            Icon.BACK -> {
                path.moveTo(cx + s * 0.9f, cy)
                path.rLineTo(-s * 1.8f, 0f)
                path.rMoveTo(s * 0.7f, -s * 0.7f)
                path.rLineTo(-s * 0.7f, s * 0.7f)
                path.rLineTo(s * 0.7f, s * 0.7f)
                canvas.drawPath(path, stroke)
            }
        }
    }

    companion object {
        private const val BLACK = 0xFF000000.toInt()
        private const val WHITE = 0xFFFFFFFF.toInt()

        fun withAlpha(color: Int, factor: Float): Int {
            val alpha = ((color ushr 24) * factor).toInt().coerceIn(0, 255)
            return (alpha shl 24) or (color and 0xFFFFFF)
        }

        /** [a] moved towards [b] by [t] (0..1), alpha of [a] kept. */
        fun blend(a: Int, b: Int, t: Float): Int {
            fun channel(shift: Int) = (((a shr shift) and 0xFF) * (1 - t) + ((b shr shift) and 0xFF) * t).toInt()
            return (a and 0xFF000000.toInt()) or (channel(16) shl 16) or (channel(8) shl 8) or channel(0)
        }

        /** A translucent key color laid over the background, for popups that must hide what is under them. */
        fun opaque(color: Int, background: Int): Int {
            val alpha = (color ushr 24) / 255f
            return blend(background or 0xFF000000.toInt(), color or 0xFF000000.toInt(), alpha)
        }
    }
}
