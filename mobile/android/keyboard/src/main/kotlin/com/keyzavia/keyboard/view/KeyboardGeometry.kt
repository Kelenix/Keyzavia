package com.keyzavia.keyboard.view

import com.keyzavia.keyboard.engine.Key
import com.keyzavia.keyboard.engine.KeyboardPage
import com.keyzavia.keyboard.engine.Layouts

/** A rectangle in px (plain class, testable without Android). */
data class Box(val left: Float, val top: Float, val right: Float, val bottom: Float) {
    val width: Float get() = right - left
    val height: Float get() = bottom - top
    val centerX: Float get() = (left + right) / 2
    val centerY: Float get() = (top + bottom) / 2

    fun contains(x: Float, y: Float) = x >= left && x < right && y >= top && y < bottom
}

/** [body] is the drawn key; [cell] is its touch area, which leaves no dead zone between keys. */
class KeyBox(val key: Key, val row: Int, val cell: Box, val body: Box)

/**
 * Sizes in px, mirroring `shared/theme-schema/src/render-svg.ts` (toolbar 44 dp, rows 52 dp,
 * 4 dp padding, 10 units per row, gaps from the theme) so catalog previews match the keyboard.
 */
class KeyboardMetrics(
    val width: Float,
    val dp: Float,
    val stripHeight: Float,
    val rowHeight: Float,
    val gapX: Float,
    val gapY: Float,
) {
    val pad: Float = 4 * dp
    val height: Float get() = stripHeight + 4 * rowHeight + 2 * pad

    /** Where an emoji or sticker panel goes: from the strip down to the row of keys under it. */
    val panelArea: Box get() = Box(0f, stripHeight, width, stripHeight + pad + Layouts.PANEL_ROWS * rowHeight)

    fun layout(page: KeyboardPage): List<KeyBox> {
        val unit = (width - 2 * pad) / 10
        val lastRow = page.rows.lastIndex
        return page.rows.flatMapIndexed { r, row ->
            val top = stripHeight + pad + r * rowHeight
            var x = pad + (10 - row.sumOf { it.width.toDouble() }.toFloat()) / 2 * unit
            row.mapIndexed { i, key ->
                val w = key.width * unit
                val body = Box(x + gapX / 2, top + gapY / 2, x + w - gapX / 2, top + rowHeight - gapY / 2)
                val cell = Box(
                    left = if (i == 0) 0f else x,
                    top = if (r == 0) stripHeight else top,
                    right = if (i == row.lastIndex) width else x + w,
                    bottom = if (r == lastRow) Float.MAX_VALUE else top + rowHeight,
                )
                x += w
                KeyBox(key, r, cell, body)
            }
        }
    }
}

/**
 * Long-press panel of a key's alternatives. Cells fill rows from the bottom up, so the first
 * alternatives sit right above the finger; [selected] follows the finger.
 */
class AlternativesPopup(
    val pointerId: Int,
    val key: Key,
    val labels: List<String>,
    anchor: Box,
    private val cellWidth: Float,
    private val cellHeight: Float,
    viewWidth: Float,
) {
    private val perRow = minOf(labels.size, MAX_PER_ROW)
    private val rows = (labels.size + perRow - 1) / perRow
    val left = (anchor.centerX - cellWidth / 2).coerceIn(0f, maxOf(0f, viewWidth - perRow * cellWidth))
    val right = left + perRow * cellWidth
    val top = (anchor.top - rows * cellHeight).coerceAtLeast(0f)
    val bottom = top + rows * cellHeight
    var selected = 0
        private set

    fun cell(i: Int): Box {
        val row = i / perRow
        val column = i % perRow
        return Box(left + column * cellWidth, bottom - (row + 1) * cellHeight, left + (column + 1) * cellWidth, bottom - row * cellHeight)
    }

    fun select(x: Float, y: Float) {
        val column = ((x - left) / cellWidth).toInt().coerceIn(0, perRow - 1)
        val row = ((bottom - y) / cellHeight).toInt().coerceIn(0, rows - 1)
        selected = minOf(row * perRow + column, labels.lastIndex)
    }

    private companion object {
        const val MAX_PER_ROW = 8
    }
}
