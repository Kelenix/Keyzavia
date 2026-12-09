package com.keyzavia.keyboard.engine

import android.text.InputType
import org.junit.Assert.assertEquals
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
}
