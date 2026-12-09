package com.keyzavia.keyboard.view

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.text.TextPaint
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.BaseAdapter
import android.widget.FrameLayout
import android.widget.GridView
import android.widget.LinearLayout
import android.widget.TextView

/**
 * The emoji panel, over the rows of keys it replaces: a scrolling grid, the skin tones of a
 * long-pressed emoji above it, or a message when a tab is empty. Standard views, so scrolling
 * and TalkBack behave as everywhere else.
 */
@SuppressLint("ViewConstructor")
class PanelGrid(context: Context, private val listener: Listener) : FrameLayout(context) {
    interface Listener {
        fun onPick(value: String)

        /** The button of an empty tab. */
        fun onEmptyAction()
    }

    /** [variants]: skin tones offered on a long press. */
    class Item(val value: String, val description: String, val variants: List<Item> = emptyList())

    private val dp = resources.displayMetrics.density
    private val glyph = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        textAlign = Paint.Align.CENTER
        textSize = 28 * dp
    }
    private var items: List<Item> = emptyList()
    private val adapter = Adapter()
    private val grid = GridView(context).apply {
        stretchMode = GridView.STRETCH_COLUMN_WIDTH
        isVerticalScrollBarEnabled = false
        adapter = this@PanelGrid.adapter
        setOnItemClickListener { _, _, position, _ -> items.getOrNull(position)?.let { listener.onPick(it.value) } }
        setOnItemLongClickListener { _, cell, position, _ -> showVariants(items[position], cell) }
    }
    private val variants = LinearLayout(context).apply {
        visibility = GONE
        elevation = 6 * dp
    }
    private val message = TextView(context).apply { gravity = Gravity.CENTER }
    private val action = TextView(context).apply {
        gravity = Gravity.CENTER
        minHeight = (48 * dp).toInt()
        setPadding((16 * dp).toInt(), 0, (16 * dp).toInt(), 0)
        setOnClickListener { listener.onEmptyAction() }
    }
    private val empty = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        setPadding((24 * dp).toInt(), 0, (24 * dp).toInt(), 0)
        addView(message)
        addView(action)
    }

    init {
        addView(grid, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        addView(empty, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        addView(variants, LayoutParams(0, 0))
    }

    /** Colours of the theme: text, highlight, and the popup behind the skin tones. */
    fun setColors(text: Int, accent: Int, popup: Int) {
        message.setTextColor(text)
        message.setTextSize(TypedValue.COMPLEX_UNIT_PX, 15 * dp)
        action.setTextColor(accent)
        action.setTextSize(TypedValue.COMPLEX_UNIT_PX, 15 * dp)
        grid.selector = StateListDrawable().apply {
            addState(intArrayOf(android.R.attr.state_pressed), ColorDrawable(KeyboardPainter.withAlpha(accent, 0.25f)))
        }
        variants.background = GradientDrawable().apply {
            setColor(popup)
            cornerRadius = 10 * dp
        }
    }

    /** [items] in the grid; none: [emptyMessage], with an [emptyAction] button if given. */
    fun show(items: List<Item>, emptyMessage: String?, emptyAction: String?) {
        hideVariants()
        this.items = items
        adapter.notifyDataSetChanged()
        grid.setSelection(0)
        empty.visibility = if (items.isEmpty() && emptyMessage != null) VISIBLE else GONE
        message.text = emptyMessage
        action.text = emptyAction
        action.visibility = if (emptyAction != null) VISIBLE else GONE
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        grid.numColumns = maxOf(MIN_COLUMNS, (w / (CELL_DP * dp)).toInt())
        hideVariants()
    }

    /** A touch outside the skin tones closes them. */
    override fun onInterceptTouchEvent(event: MotionEvent): Boolean {
        if (variants.visibility != VISIBLE || event.actionMasked != MotionEvent.ACTION_DOWN) return false
        val inside = event.x >= variants.left && event.x < variants.right && event.y >= variants.top && event.y < variants.bottom
        if (!inside) hideVariants()
        return !inside
    }

    private fun showVariants(item: Item, anchor: View): Boolean {
        if (item.variants.isEmpty()) return false
        val size = anchor.height
        variants.removeAllViews()
        for (variant in listOf(item) + item.variants) {
            variants.addView(Cell().apply {
                value = variant.value
                contentDescription = variant.description
                setOnClickListener {
                    hideVariants()
                    listener.onPick(variant.value)
                }
            }, LinearLayout.LayoutParams(size, size))
        }
        val count = item.variants.size + 1
        variants.layoutParams = LayoutParams(count * size, size).apply {
            leftMargin = (anchor.left + anchor.width / 2 - count * size / 2).coerceIn(0, maxOf(0, width - count * size))
            topMargin = if (anchor.top >= size) anchor.top - size else anchor.bottom
        }
        variants.visibility = VISIBLE
        return true
    }

    private fun hideVariants() {
        variants.visibility = GONE
    }

    /** One emoji, drawn centred in a square cell. */
    private inner class Cell : View(context) {
        var value = ""
            set(v) {
                field = v
                invalidate()
            }

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val side = MeasureSpec.getSize(widthMeasureSpec)
            setMeasuredDimension(side, if (MeasureSpec.getMode(heightMeasureSpec) == MeasureSpec.EXACTLY) MeasureSpec.getSize(heightMeasureSpec) else (CELL_DP * dp).toInt())
        }

        override fun onDraw(canvas: Canvas) {
            val metrics = glyph.fontMetrics
            canvas.drawText(value, width / 2f, height / 2f - (metrics.ascent + metrics.descent) / 2, glyph)
        }
    }

    private inner class Adapter : BaseAdapter() {
        override fun getCount() = items.size
        override fun getItem(position: Int) = items[position]
        override fun getItemId(position: Int) = position.toLong()

        override fun getView(position: Int, convertView: View?, parent: ViewGroup): View =
            ((convertView as? Cell) ?: Cell()).apply {
                value = items[position].value
                contentDescription = items[position].description
            }
    }

    private companion object {
        /** About 46 dp per emoji: 8 columns on most phones. */
        const val CELL_DP = 46
        const val MIN_COLUMNS = 6
    }
}
