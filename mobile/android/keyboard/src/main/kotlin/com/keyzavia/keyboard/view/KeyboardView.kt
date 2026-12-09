package com.keyzavia.keyboard.view

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Rect
import android.graphics.Typeface
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.customview.widget.ExploreByTouchHelper
import com.keyzavia.keyboard.R
import com.keyzavia.keyboard.dictionary.Suggestions
import com.keyzavia.keyboard.engine.EnterAction
import com.keyzavia.keyboard.engine.Key
import com.keyzavia.keyboard.engine.KeyAction
import com.keyzavia.keyboard.engine.KeyboardPage
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.PageKind
import com.keyzavia.keyboard.engine.ShiftMode
import com.keyzavia.keyboard.engine.TextStyle
import com.keyzavia.keyboard.theme.BackgroundType
import com.keyzavia.keyboard.theme.KeyboardTheme
import com.keyzavia.keyboard.theme.PressEffect
import java.io.File
import kotlin.math.abs

/** The keyboard drawn on a Canvas (no Flutter in the typing path, ADR-002). */
@SuppressLint("ViewConstructor")
class KeyboardView(context: Context, private val listener: Listener) : View(context) {

    interface Listener {
        /** Finger down on a key: sound and vibration. */
        fun onPress(key: Key)

        /** A key is typed; [alternative] is the character picked after a long press. */
        fun onKey(key: Key, alternative: String?)

        /** Long press on a key without alternatives (space, shift); true when handled. */
        fun onLongPress(key: Key): Boolean
        fun onSuggestion(value: String)
        fun onToolbar(item: ToolbarItem)

        /** In the « Aa » bar: a style, or null for ✕ (back to the toolbar). */
        fun onStyle(style: TextStyle?)
        fun onStylesHelp()

        /** A tab of the emoji or sticker panel. */
        fun onTab(index: Int)
        fun onSearchResult(value: String)
        fun onSearchClose()
    }

    /** [richText]: only in plain text fields, never in passwords (INTAKE §19) or number fields. */
    enum class ToolbarItem(val icon: Icon?, val description: Int, val richText: Boolean = false) {
        EMOJI(Icon.EMOJI, R.string.kz_toolbar_emoji, richText = true),
        STICKERS(Icon.STICKER, R.string.kz_toolbar_stickers, richText = true),
        STYLES(null, R.string.kz_toolbar_styles, richText = true),
        THEMES(Icon.THEMES, R.string.kz_toolbar_themes),
        LANGUAGE(null, R.string.kz_toolbar_language),
        SETTINGS(Icon.SETTINGS, R.string.kz_toolbar_settings),
    }

    private class Pointer(val id: Int, val downX: Float, var x: Float, var y: Float) {
        var box: KeyBox? = null
        var inStrip = false

        /** The key was already typed (rollover, long press): nothing more on release. */
        var done = false
    }

    /** A button of the strip, painted in [box] by [draw]; no [description]: an empty slot. */
    private class Cell(
        val box: Box,
        val description: String?,
        val selected: Boolean = false,
        val draw: (Canvas) -> Unit,
        val tap: (() -> Unit)?,
    )

    private class Ripple(val box: KeyBox, val x: Float, val y: Float, val start: Long)

    private val dp = resources.displayMetrics.density
    private val painter = KeyboardPainter(dp)
    private val accessibility = Accessibility()

    private var theme: KeyboardTheme? = null
    private var backgroundStamp = ""
    private var heightScale = 1f
    private var bottomInset = 0
    private var page: KeyboardPage? = null
    private var shift = ShiftMode.OFF
    private var enter = EnterAction.NEWLINE
    private var language = Language.EN
    private var sensitive = false
    private var slots: List<Slot?>? = null
    private var toolbar: List<ToolbarItem> = ToolbarItem.entries
    private var stylesOpen = false
    private var activeStyle: TextStyle? = null
    private var tabs: List<StripItem>? = null
    private var selectedTab = 0
    private var searchQuery: String? = null
    private var searchResults: List<StripItem> = emptyList()
    private var strip: List<Cell> = emptyList()

    private var metrics: KeyboardMetrics? = null
    private var boxes: List<KeyBox> = emptyList()
    private val pointers = LinkedHashMap<Int, Pointer>()
    private var popup: AlternativesPopup? = null
    private var ripple: Ripple? = null
    private var longPress: Runnable? = null
    private var longPressPointer = -1
    private var repeat: Runnable? = null
    private var repeatPointer = -1

    init {
        ViewCompat.setAccessibilityDelegate(this, accessibility)
    }

    fun setAppearance(theme: KeyboardTheme, typeface: Typeface, backgroundFile: File?, heightScale: Float) {
        val resize = heightScale != this.heightScale || this.theme?.let { it.gapX != theme.gapX || it.gapY != theme.gapY } != false
        this.theme = theme
        painter.theme = theme
        painter.typeface = typeface
        painter.resetCaches()
        this.heightScale = heightScale
        val stamp = backgroundFile?.let { "${it.path}:${it.lastModified()}" }.orEmpty()
        if (stamp != backgroundStamp) {
            backgroundStamp = stamp
            painter.background = backgroundFile?.let(::decodeBackground)
        }
        bottomColor = edgeColor(theme, painter.background)
        if (resize) requestLayout()
        relayout()
        invalidate()
    }

    /** Opaque colour along the keyboard's bottom edge, for the navigation bar below it. */
    var bottomColor: Int = 0
        private set

    private fun edgeColor(theme: KeyboardTheme, image: Bitmap?): Int {
        val base = when {
            theme.backgroundType == BackgroundType.IMAGE && image != null -> {
                val rows = maxOf(1, image.height / 12)
                val edge = Bitmap.createBitmap(image, 0, image.height - rows, image.width, rows)
                Bitmap.createScaledBitmap(edge, 1, 1, true).getPixel(0, 0)
            }
            theme.backgroundType == BackgroundType.GRADIENT && theme.gradientColors.size >= 2 -> theme.gradientColors.last()
            else -> theme.backgroundColor
        }
        val shade = if (theme.brightness < 0) Color.BLACK else Color.WHITE
        return KeyboardPainter.blend(base or Color.BLACK, shade, abs(theme.brightness) * 0.6f)
    }

    fun setKeyboard(page: KeyboardPage, shift: ShiftMode, enter: EnterAction, language: Language, sensitive: Boolean, richText: Boolean) {
        val changed = page !== this.page
        this.page = page
        this.shift = shift
        this.enter = enter
        this.language = language
        this.sensitive = sensitive
        toolbar = if (richText) ToolbarItem.entries else ToolbarItem.entries.filter { !it.richText }
        if (changed) {
            cancelTouches()
            relayout()
        } else {
            rebuildStrip()
        }
        invalidate()
    }

    /** Suggestions for the word being typed; null shows the toolbar. */
    fun setSuggestions(suggestions: Suggestions?) {
        slots = suggestions?.takeIf { it.typed.isNotEmpty() }?.let(::slotsFor)
        rebuildStrip()
    }

    /** The « Aa » bar in place of the toolbar; [style] is highlighted (null: plain text). */
    fun setStyles(open: Boolean, style: TextStyle?) {
        stylesOpen = open
        activeStyle = style
        rebuildStrip()
    }

    /** Tabs of the emoji or sticker panel in place of the toolbar; null when no panel is open. */
    fun setTabs(tabs: List<StripItem>?, selected: Int) {
        this.tabs = tabs
        selectedTab = selected
        rebuildStrip()
    }

    /** Emoji search: [query] (null when closed), then what it finds. */
    fun setSearch(query: String?, results: List<StripItem>) {
        searchQuery = query
        searchResults = results
        rebuildStrip()
    }

    /** Where the panel grid goes for a keyboard [width] px wide. */
    fun panelArea(width: Int): Rect = metricsFor(width.toFloat()).panelArea.let {
        Rect(it.left.toInt(), it.top.toInt(), it.right.toInt(), it.bottom.toInt())
    }

    /** Height of the system navigation bar drawn over the keyboard (edge-to-edge windows). */
    fun setBottomInset(px: Int) {
        if (px == bottomInset) return
        bottomInset = px
        requestLayout()
    }

    fun cancelTouches() {
        pointers.clear()
        popup = null
        ripple = null
        cancelPendingLongPress()
        cancelRepeat()
        invalidate()
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val width = MeasureSpec.getSize(widthMeasureSpec)
        setMeasuredDimension(width, metricsFor(width.toFloat()).height.toInt() + bottomInset)
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        relayout()
    }

    override fun onDetachedFromWindow() {
        cancelTouches()
        super.onDetachedFromWindow()
    }

    private fun metricsFor(width: Float): KeyboardMetrics {
        val landscape = resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        return KeyboardMetrics(
            width = width,
            dp = dp,
            stripHeight = 44 * dp * (if (landscape) 0.8f else 1f),
            rowHeight = 52 * dp * heightScale * (if (landscape) 0.72f else 1f),
            gapX = (theme?.gapX ?: 3f) * dp,
            gapY = (theme?.gapY ?: 5f) * dp,
        )
    }

    private fun relayout() {
        if (width == 0) return
        val m = metricsFor(width.toFloat())
        metrics = m
        boxes = page?.let(m::layout).orEmpty()
        rebuildStrip()
    }

    private fun decodeBackground(file: File): Bitmap? = runCatching {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        // Never decode more pixels than the screen shows (memory on entry-level phones).
        val target = resources.displayMetrics.widthPixels
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= target) sample *= 2
        BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample })
    }.getOrNull()

    override fun onDraw(canvas: Canvas) {
        val m = metrics ?: return
        val t = theme ?: return
        val w = width.toFloat()
        painter.drawBackground(canvas, w, height.toFloat())
        painter.drawStripBackground(canvas, w, m.stripHeight)
        for (cell in strip) cell.draw(canvas)
        val pressed = pointers.values.mapNotNullTo(HashSet()) { p -> p.box?.takeIf { !p.done || p.id == popup?.pointerId } }
        for (box in boxes) {
            val spaceLabel = language.displayName.takeIf { box.key.action == KeyAction.Space && page?.kind == PageKind.LETTERS }
            painter.drawKey(canvas, box, labelFor(box.key), iconFor(box.key), box in pressed, box.key.hint, spaceLabel)
        }
        ripple?.let { r ->
            val progress = (SystemClock.uptimeMillis() - r.start) / RIPPLE_MILLIS.toFloat()
            if (progress < 1f) {
                painter.drawRipple(canvas, r.box, r.x, r.y, progress)
                postInvalidateOnAnimation()
            } else {
                ripple = null
            }
        }
        val open = popup
        if (open != null) {
            painter.drawPopup(canvas, open)
        } else if (t.pressEffect == PressEffect.POP && !sensitive) {
            for (box in pressed) {
                val label = labelFor(box.key)
                if (box.key.action is KeyAction.Text && label?.length == 1) painter.drawPreview(canvas, box, label, w)
            }
        }
    }

    @SuppressLint("ClickableViewAccessibility") // Keys are exposed to accessibility services by [Accessibility].
    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN ->
                event.actionIndex.let { down(event.getPointerId(it), event.getX(it), event.getY(it)) }
            MotionEvent.ACTION_MOVE ->
                for (i in 0 until event.pointerCount) move(event.getPointerId(i), event.getX(i), event.getY(i))
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP ->
                event.actionIndex.let { up(event.getPointerId(it), event.getX(it), event.getY(it)) }
            MotionEvent.ACTION_CANCEL -> cancelTouches()
        }
        return true
    }

    override fun dispatchHoverEvent(event: MotionEvent): Boolean =
        accessibility.dispatchHoverEvent(event) || super.dispatchHoverEvent(event)

    private fun down(id: Int, x: Float, y: Float) {
        val m = metrics ?: return
        // Rollover: when another finger lands, the key under the previous one is typed at once,
        // so fast typing keeps its order (and shift + letter works as a chord).
        if (popup == null) {
            for (p in pointers.values) {
                val box = p.box ?: continue
                if (!p.done && (box.key.action is KeyAction.Text || box.key.action == KeyAction.Shift)) {
                    p.done = true
                    if (longPressPointer == p.id) cancelPendingLongPress()
                    listener.onKey(box.key, null)
                }
            }
        }
        val pointer = Pointer(id, x, x, y)
        pointers[id] = pointer
        if (y < m.stripHeight) {
            pointer.inStrip = true
            return
        }
        val box = boxAt(x, y) ?: return
        pointer.box = box
        listener.onPress(box.key)
        if (theme?.pressEffect == PressEffect.RIPPLE) ripple = Ripple(box, x, y, SystemClock.uptimeMillis())
        if (box.key.action == KeyAction.Delete) {
            listener.onKey(box.key, null)
            startRepeat(pointer, box)
        } else {
            scheduleLongPress(pointer, box)
        }
        invalidate()
    }

    private fun move(id: Int, x: Float, y: Float) {
        val pointer = pointers[id] ?: return
        pointer.x = x
        pointer.y = y
        popup?.takeIf { it.pointerId == id }?.let {
            it.select(x, y)
            invalidate()
            return
        }
        val current = pointer.box ?: return
        if (pointer.done || current.key.action == KeyAction.Delete) return
        val box = boxAt(x, y) ?: return
        if (box !== current) {
            pointer.box = box
            scheduleLongPress(pointer, box)
            invalidate()
        }
    }

    private fun up(id: Int, x: Float, y: Float) {
        val pointer = pointers.remove(id) ?: return
        val open = popup
        when {
            open != null && open.pointerId == id -> {
                popup = null
                open.select(x, y)
                listener.onKey(open.key, open.labels[open.selected])
            }
            pointer.inStrip -> if (y < (metrics?.stripHeight ?: 0f)) tapStrip(stripIndex(pointer.downX))
            !pointer.done && pointer.box?.key?.action != KeyAction.Delete -> pointer.box?.let { listener.onKey(it.key, null) }
        }
        if (longPressPointer == id) cancelPendingLongPress()
        if (repeatPointer == id) cancelRepeat()
        invalidate()
    }

    private fun scheduleLongPress(pointer: Pointer, box: KeyBox) {
        cancelPendingLongPress()
        val key = box.key
        if (key.alternatives.isEmpty() && key.action != KeyAction.Space && key.action != KeyAction.Shift) return
        longPressPointer = pointer.id
        longPress = Runnable {
            longPress = null
            if (pointers[pointer.id] !== pointer || pointer.box !== box || pointer.done) return@Runnable
            val m = metrics ?: return@Runnable
            if (key.alternatives.isNotEmpty()) {
                val upper = shift != ShiftMode.OFF && page?.kind == PageKind.LETTERS
                val labels = key.alternatives.map { if (upper) it.uppercase() else it }
                popup = AlternativesPopup(pointer.id, key, labels, box.body, maxOf(box.body.width, 32 * dp), m.rowHeight * 0.9f, width.toFloat())
                    .also { it.select(pointer.x, pointer.y) }
                pointer.done = true
            } else if (listener.onLongPress(key)) {
                pointer.done = true
            }
            invalidate()
        }.also { postDelayed(it, LONG_PRESS_MILLIS) }
    }

    private fun cancelPendingLongPress() {
        longPress?.let(::removeCallbacks)
        longPress = null
        longPressPointer = -1
    }

    /** Delete keeps deleting while held. */
    private fun startRepeat(pointer: Pointer, box: KeyBox) {
        cancelRepeat()
        repeatPointer = pointer.id
        repeat = object : Runnable {
            override fun run() {
                if (pointers[pointer.id] !== pointer) return
                listener.onKey(box.key, null)
                postDelayed(this, REPEAT_MILLIS)
            }
        }.also { postDelayed(it, REPEAT_DELAY_MILLIS) }
    }

    private fun cancelRepeat() {
        repeat?.let(::removeCallbacks)
        repeat = null
        repeatPointer = -1
    }

    private fun boxAt(x: Float, y: Float): KeyBox? = boxes.firstOrNull { it.cell.contains(x, y) }

    private fun stripIndex(x: Float): Int = strip.indexOfFirst { x >= it.box.left && x < it.box.right }

    private fun tapStrip(index: Int) {
        strip.getOrNull(index)?.tap?.invoke()
    }

    /** Panel tabs, else the emoji search, else suggestions, else the « Aa » bar, else the toolbar. */
    private fun rebuildStrip() {
        val m = metrics ?: return
        val w = width.toFloat()
        val h = m.stripHeight
        val currentTabs = tabs
        val query = searchQuery
        val currentSlots = slots
        strip = when {
            // A few sticker packs stay on the left, as wide as the emoji tabs.
            currentTabs != null -> equalCells(currentTabs.size, w, h, slots = maxOf(currentTabs.size, MIN_TAB_SLOTS)) { i, box ->
                val selected = i == selectedTab
                Cell(box, currentTabs[i].description, selected, { painter.drawItem(it, currentTabs[i], box, selected, dim = !selected) }) {
                    listener.onTab(i)
                }
            }
            query != null -> searchCells(query, w, h)
            currentSlots != null -> equalCells(currentSlots.size, w, h) { i, box ->
                val slot = currentSlots[i]
                Cell(box, slot?.label, draw = { painter.drawSlot(it, slot, box, separator = i > 0) }, tap = slot?.let { { listener.onSuggestion(it.value) } })
            }
            stylesOpen -> spreadCells(STYLE_CELLS, w, h, ::styleCell)
            else -> spreadCells(toolbar.size, w, h) { i, box, cx -> toolbarCell(toolbar[i], box, cx) }
        }
        accessibility.invalidateRoot()
        invalidate()
    }

    /** [count] cells side by side, each [slots]th of the width. */
    private inline fun equalCells(count: Int, w: Float, h: Float, slots: Int = count, cell: (Int, Box) -> Cell): List<Cell> =
        List(count) { i -> cell(i, Box(i * w / slots, 0f, (i + 1) * w / slots, h)) }

    /** Buttons spread from edge to edge, 16 dp in; each touch area reaches halfway to its neighbours. */
    private inline fun spreadCells(count: Int, w: Float, h: Float, cell: (Int, Box, Float) -> Cell): List<Cell> {
        val icon = 22 * dp
        val step = (w - 32 * dp - icon) / (count - 1)
        return List(count) { i ->
            val cx = 16 * dp + i * step + icon / 2
            cell(i, Box(if (i == 0) 0f else cx - step / 2, 0f, if (i == count - 1) w else cx + step / 2, h), cx)
        }
    }

    private fun toolbarCell(item: ToolbarItem, box: Box, cx: Float): Cell {
        val code = language.code.uppercase()
        val icon = item.icon
        return Cell(box, context.getString(item.description), draw = { canvas ->
            when {
                icon != null -> painter.drawToolbarIcon(canvas, icon, cx, box.centerY)
                item == ToolbarItem.LANGUAGE -> painter.drawLanguage(canvas, code, cx, box.centerY)
                else -> painter.drawSample(canvas, "Aa", cx, box.centerY, active = false)
            }
        }) { listener.onToolbar(item) }
    }

    /** ✕, each style written in itself, then ⓘ. */
    private fun styleCell(i: Int, box: Box, cx: Float): Cell {
        val style = TextStyle.entries.getOrNull(i - 1)
        val cy = box.centerY
        if (style == null && i == 0) {
            return Cell(box, context.getString(R.string.kz_styles_close), draw = { painter.drawToolbarIcon(it, Icon.CLOSE, cx, cy) }) {
                listener.onStyle(null)
            }
        }
        if (style == null) {
            return Cell(box, context.getString(R.string.kz_styles_help), draw = { painter.drawToolbarIcon(it, Icon.INFO, cx, cy) }) {
                listener.onStylesHelp()
            }
        }
        val name = when (style) {
            TextStyle.BOLD -> R.string.kz_style_bold
            TextStyle.ITALIC -> R.string.kz_style_italic
            TextStyle.SCRIPT -> R.string.kz_style_script
            TextStyle.CIRCLED -> R.string.kz_style_circled
            TextStyle.MONO -> R.string.kz_style_mono
            TextStyle.DOUBLE -> R.string.kz_style_double
        }
        val active = style == activeStyle
        return Cell(box, context.getString(name), active, { painter.drawSample(it, STYLE_SAMPLES[i - 1], cx, cy, active) }) {
            listener.onStyle(style)
        }
    }

    /** ←, the query (typed in memory only), then as many results as fit. */
    private fun searchCells(query: String, w: Float, h: Float): List<Cell> {
        val back = Box(0f, 0f, 48 * dp, h)
        val field = Box(back.right, 0f, back.right + 120 * dp, h)
        val size = 44 * dp
        val hint = context.getString(R.string.kz_emoji_search)
        val shown = searchResults.take(((w - field.right) / size).toInt().coerceAtLeast(0))
        return listOf(
            Cell(back, context.getString(R.string.kz_emoji_search_close), draw = { painter.drawToolbarIcon(it, Icon.BACK, back.centerX, back.centerY) }) {
                listener.onSearchClose()
            },
            Cell(field, query.ifEmpty { hint }, draw = { painter.drawSearchField(it, field, query, hint) }, tap = null),
        ) + shown.mapIndexed { i, item ->
            val box = Box(field.right + i * size, 0f, field.right + (i + 1) * size, h)
            Cell(box, item.description, draw = { painter.drawItem(it, item, box, selected = false, dim = false) }) {
                listener.onSearchResult(item.value)
            }
        }
    }

    private fun slotsFor(s: Suggestions): List<Slot?> {
        fun slot(word: String?) = word?.let { Slot(it, it) }
        val typed = Slot("“${s.typed}”", s.typed)
        return when {
            s.autocorrect != null -> listOf(typed, Slot(s.autocorrect, s.autocorrect, highlighted = true), slot(s.words.firstOrNull { it != s.autocorrect }))
            s.typedIsValid -> listOf(slot(s.words.getOrNull(0)), Slot(s.typed, s.typed), slot(s.words.getOrNull(1)))
            else -> listOf(typed, slot(s.words.getOrNull(0)), slot(s.words.getOrNull(1)))
        }
    }

    private fun labelFor(key: Key): String? = when (key.action) {
        is KeyAction.Text ->
            if (key.isLetter && shift != ShiftMode.OFF && page?.kind == PageKind.LETTERS) key.label.uppercase() else key.label
        KeyAction.Symbols, KeyAction.MoreSymbols, KeyAction.Base -> key.label
        KeyAction.Space -> key.label.ifEmpty { null }
        else -> null
    }

    private fun iconFor(key: Key): Icon? = when (key.action) {
        KeyAction.Shift -> when (shift) {
            ShiftMode.OFF -> Icon.SHIFT
            ShiftMode.ONCE -> Icon.SHIFT_ON
            ShiftMode.LOCKED -> Icon.CAPS_LOCK
        }
        KeyAction.Delete -> Icon.DELETE
        KeyAction.EmojiSearch -> Icon.SEARCH
        KeyAction.Enter -> when (enter) {
            EnterAction.NEWLINE -> Icon.NEWLINE
            EnterAction.GO -> Icon.GO
            EnterAction.SEARCH -> Icon.SEARCH
            EnterAction.SEND -> Icon.SEND
            EnterAction.NEXT -> Icon.NEXT
            EnterAction.PREVIOUS -> Icon.PREVIOUS
            EnterAction.DONE -> Icon.DONE
        }
        else -> null
    }

    /** What a screen reader says for a key. */
    private fun describe(key: Key): String = when (key.action) {
        is KeyAction.Text -> labelFor(key).orEmpty()
        KeyAction.Space -> context.getString(R.string.kz_key_space)
        KeyAction.Delete -> context.getString(R.string.kz_key_delete)
        KeyAction.Symbols -> context.getString(R.string.kz_key_symbols)
        KeyAction.MoreSymbols -> context.getString(R.string.kz_key_more_symbols)
        KeyAction.Base -> context.getString(if (key.label == "ABC") R.string.kz_key_letters else R.string.kz_key_numbers)
        KeyAction.EmojiSearch -> context.getString(R.string.kz_emoji_search)
        KeyAction.Shift -> context.getString(
            when (shift) {
                ShiftMode.OFF -> R.string.kz_key_shift
                ShiftMode.ONCE -> R.string.kz_key_shift_on
                ShiftMode.LOCKED -> R.string.kz_key_caps_lock
            },
        )
        KeyAction.Enter -> context.getString(
            when (enter) {
                EnterAction.NEWLINE -> R.string.kz_key_enter
                EnterAction.GO -> R.string.kz_action_go
                EnterAction.SEARCH -> R.string.kz_action_search
                EnterAction.SEND -> R.string.kz_action_send
                EnterAction.NEXT -> R.string.kz_action_next
                EnterAction.PREVIOUS -> R.string.kz_action_previous
                EnterAction.DONE -> R.string.kz_action_done
            },
        )
    }

    /** Keys and strip buttons as virtual views, for TalkBack and UI tests. */
    private inner class Accessibility : ExploreByTouchHelper(this) {
        override fun getVirtualViewAt(x: Float, y: Float): Int {
            val m = metrics ?: return INVALID_ID
            if (y < m.stripHeight) return stripIndex(x).takeIf { strip.getOrNull(it)?.description != null }?.let { STRIP + it } ?: INVALID_ID
            return boxes.indexOfFirst { it.cell.contains(x, y) }.takeIf { it >= 0 } ?: INVALID_ID
        }

        override fun getVisibleVirtualViews(ids: MutableList<Int>) {
            ids.addAll(boxes.indices)
            strip.forEachIndexed { i, cell -> if (cell.description != null) ids.add(STRIP + i) }
        }

        @Suppress("DEPRECATION") // ExploreByTouchHelper requires the bounds in parent.
        override fun onPopulateNodeForVirtualView(id: Int, node: AccessibilityNodeInfoCompat) {
            val m = metrics
            if (id >= STRIP) {
                val cell = strip.getOrNull(id - STRIP)
                node.contentDescription = cell?.description.orEmpty()
                node.isSelected = cell?.selected == true
                val b = cell?.box ?: Box(0f, 0f, 1f, 1f)
                node.setBoundsInParent(Rect(b.left.toInt(), b.top.toInt(), b.right.toInt(), b.bottom.toInt()))
            } else {
                val box = boxes.getOrNull(id)
                node.contentDescription = box?.let { describe(it.key) }.orEmpty()
                val b = box?.body ?: Box(0f, 0f, 1f, 1f)
                node.setBoundsInParent(Rect(b.left.toInt(), b.top.toInt(), b.right.toInt(), b.bottom.toInt()))
            }
            node.addAction(AccessibilityNodeInfoCompat.ACTION_CLICK)
        }

        override fun onPerformActionForVirtualView(id: Int, action: Int, arguments: Bundle?): Boolean {
            if (action != AccessibilityNodeInfoCompat.ACTION_CLICK) return false
            if (id >= STRIP) {
                tapStrip(id - STRIP)
            } else {
                val box = boxes.getOrNull(id) ?: return false
                listener.onPress(box.key)
                listener.onKey(box.key, null)
            }
            return true
        }
    }

    private companion object {
        const val STRIP = 1000

        /** ✕, the styles, ⓘ. */
        val STYLE_CELLS = TextStyle.entries.size + 2
        const val MIN_TAB_SLOTS = 8
        val STYLE_SAMPLES = TextStyle.entries.map { it.apply("Aa") }
        const val LONG_PRESS_MILLIS = 350L
        const val REPEAT_DELAY_MILLIS = 400L
        const val REPEAT_MILLIS = 50L
        const val RIPPLE_MILLIS = 220L
    }
}
