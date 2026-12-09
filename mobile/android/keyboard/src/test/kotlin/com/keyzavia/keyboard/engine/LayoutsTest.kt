package com.keyzavia.keyboard.engine

import android.text.InputType
import android.view.inputmethod.EditorInfo
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class LayoutsTest {
    private fun letters(language: Language, field: FieldProfile = FieldProfile.DEFAULT) =
        Layouts.page(PageKind.LETTERS, language, field)

    private fun KeyboardPage.labels(row: Int) = rows[row].filter { it.action is KeyAction.Text }.joinToString("") { it.label }

    @Test
    fun `every page has four rows of at most ten units`() {
        val emailField = FieldProfile.from(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS, 0)
        for (language in Language.entries) for (kind in PageKind.entries - PageKind.PANEL) for (field in listOf(FieldProfile.DEFAULT, emailField)) {
            val page = Layouts.page(kind, language, field)
            assertEquals("$language $kind", 4, page.rows.size)
            page.rows.forEach { row -> assertTrue("$language $kind", row.sumOf { it.width.toDouble() } <= 10.0) }
        }
    }

    @Test
    fun `french is azerty with the apostrophe on the letters page`() {
        val page = letters(Language.FR)
        assertEquals("azertyuiop", page.labels(0))
        assertEquals("qsdfghjklm", page.labels(1))
        assertEquals("wxcvbn'", page.labels(2))
    }

    @Test
    fun `english and italian are qwerty`() {
        for (language in listOf(Language.EN, Language.IT)) {
            val page = letters(language)
            assertEquals("qwertyuiop", page.labels(0))
            assertEquals("zxcvbnm", page.labels(2))
        }
    }

    @Test
    fun `top row offers its digit first and accents follow`() {
        val e = letters(Language.FR).rows[0].first { it.label == "e" }
        assertEquals("3", e.hint)
        assertEquals("3", e.alternatives.first())
        assertTrue("é" in e.alternatives && "è" in e.alternatives)
    }

    @Test
    fun `email and url fields get their key next to the space bar`() {
        val email = FieldProfile.from(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS, 0)
        val url = FieldProfile.from(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_URI, 0)
        assertEquals("@", letters(Language.EN, email).rows[3][1].label)
        assertEquals("/", letters(Language.EN, url).rows[3][1].label)
        assertEquals(",", letters(Language.EN).rows[3][1].label)
    }

    @Test
    fun `currency follows the language`() {
        val symbols = { language: Language -> Layouts.page(PageKind.SYMBOLS, language, FieldProfile.DEFAULT).labels(1) }
        assertTrue("$" in symbols(Language.EN))
        assertTrue("€" in symbols(Language.FR))
    }

    @Test
    fun `number fields open on a pad that returns to it`() {
        val number = FieldProfile.from(InputType.TYPE_CLASS_NUMBER, EditorInfo.IME_ACTION_DONE)
        val pad = Layouts.page(number.basePage, Language.FR, number)
        assertEquals(PageKind.NUMBER, pad.kind)
        assertEquals("123-", pad.labels(0))
        val symbols = Layouts.page(PageKind.SYMBOLS, Language.FR, number)
        assertEquals("123", symbols.rows[3].first { it.action == KeyAction.Base }.label)
    }

    @Test
    fun `panels keep only the bottom row, ten units wide`() {
        Panel.entries.forEach { panel ->
            val rows = Layouts.panel(panel).rows
            assertEquals(4, rows.size)
            assertTrue(rows.take(3).all { it.isEmpty() })
            assertEquals(10f, rows.last().sumOf { it.width.toDouble() }.toFloat(), 0.01f)
        }
        assertTrue(Layouts.panel(Panel.EMOJI).rows.last().any { it.action == KeyAction.EmojiSearch })
        assertTrue(Layouts.panel(Panel.STICKERS).rows.last().none { it.action == KeyAction.EmojiSearch })
    }
}
