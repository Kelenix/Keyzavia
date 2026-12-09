package com.keyzavia.keyboard.engine

import org.junit.Assert.assertEquals
import org.junit.Test

class TextStyleTest {
    @Test
    fun `each style writes Keyzavia like the app's Fonts screen`() {
        val samples = TextStyle.entries.associateWith { it.apply("Keyzavia") }
        assertEquals(
            mapOf(
                TextStyle.BOLD to "𝐊𝐞𝐲𝐳𝐚𝐯𝐢𝐚",
                TextStyle.ITALIC to "𝐾𝑒𝑦𝑧𝑎𝑣𝑖𝑎",
                TextStyle.SCRIPT to "𝒦ℯ𝓎𝓏𝒶𝓋𝒾𝒶",
                TextStyle.CIRCLED to "Ⓚⓔⓨⓩⓐⓥⓘⓐ",
                TextStyle.MONO to "𝙺𝚎𝚢𝚣𝚊𝚟𝚒𝚊",
                TextStyle.DOUBLE to "𝕂𝕖𝕪𝕫𝕒𝕧𝕚𝕒",
            ),
            samples,
        )
    }

    @Test
    fun `letters Unicode encoded elsewhere are taken from there`() {
        assertEquals("ℎ", TextStyle.ITALIC.apply("h"))
        assertEquals("ℬℰℱℋℐℒℳℛℯℊℴ", TextStyle.SCRIPT.apply("BEFHILMRego"))
        assertEquals("ℂℍℕℙℚℝℤ", TextStyle.DOUBLE.apply("CHNPQRZ"))
    }

    @Test
    fun `digits are styled when the style has them, accents and the rest stay`() {
        assertEquals("𝟐𝟎𝟐𝟔", TextStyle.BOLD.apply("2026"))
        assertEquals("⓪①⑨", TextStyle.CIRCLED.apply("019"))
        assertEquals("42", TextStyle.ITALIC.apply("42"))
        assertEquals("𝐂𝐚𝐟𝐞\u0301 !", TextStyle.BOLD.apply("Café !"))
        assertEquals("😀 œ", TextStyle.MONO.apply("😀 œ"))
    }
}
