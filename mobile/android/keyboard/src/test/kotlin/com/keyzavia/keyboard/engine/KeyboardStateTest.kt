package com.keyzavia.keyboard.engine

import android.text.InputType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class KeyboardStateTest {
    private val state = KeyboardState(doubleTapMillis = 300).apply { startField(FieldProfile.DEFAULT) }

    @Test
    fun `one tap shifts the next letter only`() {
        state.tapShift(now = 1_000)
        assertEquals(ShiftMode.ONCE, state.shift)
        assertEquals("A", state.textFor("a"))
        state.consumeShift()
        assertEquals(ShiftMode.OFF, state.shift)
        assertEquals("a", state.textFor("a"))
    }

    @Test
    fun `a quick double tap locks capitals and a tap unlocks`() {
        state.tapShift(now = 1_000)
        state.tapShift(now = 1_200)
        assertEquals(ShiftMode.LOCKED, state.shift)
        state.consumeShift()
        assertEquals(ShiftMode.LOCKED, state.shift)
        state.tapShift(now = 5_000)
        assertEquals(ShiftMode.OFF, state.shift)
    }

    @Test
    fun `a slow second tap turns shift off`() {
        state.tapShift(now = 1_000)
        state.tapShift(now = 2_000)
        assertEquals(ShiftMode.OFF, state.shift)
    }

    @Test
    fun `automatic capitals never undo caps lock`() {
        state.autoShift(capitalize = true)
        assertEquals(ShiftMode.ONCE, state.shift)
        state.lockShift()
        state.autoShift(capitalize = false)
        assertEquals(ShiftMode.LOCKED, state.shift)
    }

    @Test
    fun `space on a symbols page goes back to the letters`() {
        state.switchPage(KeyAction.Symbols)
        assertEquals(PageKind.SYMBOLS, state.page)
        assertEquals("1", state.textFor("1"))
        state.afterSeparator()
        assertEquals(PageKind.LETTERS, state.page)
    }

    @Test
    fun `pads stay on their page and Base returns to them`() {
        state.startField(FieldProfile.from(InputType.TYPE_CLASS_NUMBER, 0))
        state.switchPage(KeyAction.Symbols)
        state.afterSeparator()
        assertEquals(PageKind.SYMBOLS, state.page)
        state.switchPage(KeyAction.Base)
        assertEquals(PageKind.NUMBER, state.page)
    }

    @Test
    fun `letters take the style picked, and picking it again goes back to plain text`() {
        state.openStyles()
        assertEquals("a", state.textFor("a"))
        state.pickStyle(TextStyle.BOLD)
        state.tapShift(now = 1_000)
        assertEquals("𝐀", state.textFor("a"))
        state.pickStyle(TextStyle.BOLD)
        assertTrue(state.stylesOpen)
        assertNull(state.style)
        state.closeStyles()
        assertFalse(state.stylesOpen)
    }

    @Test
    fun `styled text goes on in the same field, never in a password field`() {
        state.pickStyle(TextStyle.SCRIPT)
        state.startField(FieldProfile.DEFAULT, restarting = true)
        assertEquals(TextStyle.SCRIPT, state.style)
        state.startField(FieldProfile.from(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD, 0), restarting = true)
        assertFalse(state.stylesOpen)
        state.pickStyle(TextStyle.SCRIPT)
        state.startField(FieldProfile.DEFAULT)
        assertNull(state.style)
    }

    @Test
    fun `ABC closes a panel and goes back to the letters`() {
        state.switchPage(KeyAction.Symbols)
        state.openPanel(Panel.EMOJI)
        state.startField(FieldProfile.DEFAULT, restarting = true)
        assertEquals(Panel.EMOJI, state.panel)
        state.switchPage(KeyAction.Base)
        assertNull(state.panel)
        assertEquals(PageKind.LETTERS, state.page)
        state.openPanel(Panel.STICKERS)
        state.startField(FieldProfile.DEFAULT)
        assertNull(state.panel)
    }

    @Test
    fun `the emoji search shows the letters, and ABC there leaves only the symbols`() {
        state.openPanel(Panel.EMOJI)
        assertTrue(state.panelShown)
        state.openSearch()
        assertFalse(state.panelShown)
        assertEquals(PageKind.LETTERS, state.page)
        state.switchPage(KeyAction.Symbols)
        state.switchPage(KeyAction.Base)
        assertEquals(Panel.EMOJI, state.panel)
        assertEquals(PageKind.LETTERS, state.page)
        state.closeSearch()
        assertTrue(state.panelShown)
        state.switchPage(KeyAction.Base)
        assertFalse(state.panelShown)
    }
}
