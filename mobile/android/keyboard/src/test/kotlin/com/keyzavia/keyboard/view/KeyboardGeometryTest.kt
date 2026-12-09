package com.keyzavia.keyboard.view

import com.keyzavia.keyboard.engine.FieldProfile
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.Layouts
import com.keyzavia.keyboard.engine.PageKind
import com.keyzavia.keyboard.engine.Panel
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class KeyboardGeometryTest {
    private val dp = 2.75f
    private val metrics = KeyboardMetrics(width = 1080f, dp = dp, stripHeight = 44 * dp, rowHeight = 52 * dp, gapX = 3 * dp, gapY = 5 * dp)

    @Test
    fun `sizes match the catalog previews`() {
        // render-svg.ts: toolbar 44 + 4 rows of 52 + 2 × 4 padding = 260 dp.
        assertEquals(260 * dp, metrics.height, 0.01f)
    }

    @Test
    fun `every point below the strip belongs to exactly one key`() {
        for (language in Language.entries) {
            val boxes = metrics.layout(Layouts.page(PageKind.LETTERS, language, FieldProfile.DEFAULT))
            var y = metrics.stripHeight + 1
            while (y < metrics.height + 40) {
                var x = 0.5f
                while (x < metrics.width) {
                    assertEquals("$language at $x,$y", 1, boxes.count { it.cell.contains(x, y) })
                    x += 7f
                }
                y += 11f
            }
        }
    }

    @Test
    fun `keys are drawn inside their touch area with the theme gaps`() {
        val boxes = metrics.layout(Layouts.page(PageKind.LETTERS, Language.FR, FieldProfile.DEFAULT))
        for (box in boxes) {
            assertTrue(box.cell.left <= box.body.left && box.body.right <= box.cell.right)
            assertEquals(52 * dp - 5 * dp, box.body.height, 0.01f)
        }
        val first = boxes.first()
        assertEquals(4 * dp + 1.5f * dp, first.body.left, 0.01f)
    }

    @Test
    fun `the alternatives panel follows the finger and stays on screen`() {
        val key = Layouts.page(PageKind.LETTERS, Language.FR, FieldProfile.DEFAULT).rows[0].last() // « p », near the edge
        val anchor = Box(1000f, 200f, 1076f, 330f)
        val labels = key.alternatives + key.alternatives
        val popup = AlternativesPopup(0, key, labels, anchor, 80f, 100f, viewWidth = 1080f)
        assertTrue(popup.right <= 1080f && popup.left >= 0f)
        popup.select(popup.left + 1f, popup.bottom - 1f)
        assertEquals(0, popup.selected)
        popup.select(popup.left + 81f, popup.bottom - 1f)
        assertEquals(1, popup.selected)
        assertNotNull(popup.cell(labels.lastIndex))
    }

    @Test
    fun `a panel ends where the row of keys under it starts`() {
        val keys = metrics.layout(Layouts.panel(Panel.EMOJI))
        assertEquals(metrics.stripHeight, metrics.panelArea.top, 0.01f)
        assertEquals(keys.minOf { it.cell.top }, metrics.panelArea.bottom, 0.01f)
        assertTrue(keys.all { it.row == Layouts.PANEL_ROWS })
    }
}
