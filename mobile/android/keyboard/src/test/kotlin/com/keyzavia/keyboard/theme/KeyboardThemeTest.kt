package com.keyzavia.keyboard.theme

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class KeyboardThemeTest {
    @Test
    fun `every catalog theme and both defaults are read`() {
        val catalog = File("../../../assets/themes").listFiles { file -> file.isDirectory }.orEmpty()
        assertTrue("catalog themes found: ${catalog.size}", catalog.size >= 40)
        val files = catalog.map { File(it, "theme.json") } +
            File("src/main/assets/keyboard").listFiles { file -> file.name.endsWith(".json") }.orEmpty()
        for (file in files) {
            val theme = KeyboardTheme.parse(file.readText())
            assertNotNull(file.path, theme)
            if (theme!!.backgroundType == BackgroundType.IMAGE) {
                assertTrue(file.path, File(file.parentFile, theme.backgroundImage!!).isFile)
            }
        }
    }

    @Test
    fun `missing values take the schema defaults`() {
        val theme = KeyboardTheme.parse(
            """{"schemaVersion":1,"background":{"type":"color","color":"#102030"},
               "keys":{"shape":"pill","color":"#FFFFFF80"},"text":{"color":"#000000"}}""",
        )!!
        assertEquals(KeyShape.PILL, theme.keyShape)
        assertEquals(99f, theme.keyRadius)
        assertEquals(0x80FFFFFF.toInt(), theme.keyColor)
        assertEquals(theme.keyColor, theme.specialKeyColor)
        assertEquals(theme.textColor, theme.specialTextColor)
        assertEquals(3f, theme.gapX)
        assertEquals(5f, theme.gapY)
        assertEquals(PressEffect.POP, theme.pressEffect)
        assertEquals("inter", theme.font)
        assertNull(theme.soundId)
        assertTrue(theme.hapticsEnabled)
    }

    @Test
    fun `colors are read as ARGB`() {
        assertEquals(0xFF14243B.toInt(), KeyboardTheme.parseColor("#14243B"))
        assertEquals(0x3314243B, KeyboardTheme.parseColor("#14243B33"))
    }

    @Test
    fun `unknown versions and broken files are refused`() {
        assertNull(KeyboardTheme.parse("""{"schemaVersion":2}"""))
        assertNull(KeyboardTheme.parse("not json"))
        assertNull(
            KeyboardTheme.parse(
                """{"schemaVersion":1,"background":{"type":"color"},"keys":{"shape":"blob","color":"#FFF"},"text":{"color":"#000"}}""",
            ),
        )
    }
}
