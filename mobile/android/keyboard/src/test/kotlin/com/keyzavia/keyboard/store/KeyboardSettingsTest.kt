package com.keyzavia.keyboard.store

import com.keyzavia.keyboard.engine.Language
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class KeyboardSettingsTest {
    @Test
    fun `defaults start with the phone language`() {
        assertEquals(listOf(Language.IT, Language.FR, Language.EN), KeyboardSettings.defaults("it").languages)
        assertEquals(Language.EN, KeyboardSettings.defaults("de").languages.first())
        val defaults = KeyboardSettings.defaults("fr")
        assertFalse(defaults.soundEnabled)
        assertTrue(defaults.vibrationEnabled)
        assertTrue(defaults.suggestions && defaults.autocorrect && defaults.learning)
    }

    @Test
    fun `values from the app are read and bounded`() {
        val settings = KeyboardSettings.parse(
            """{"languages":["en","xx","fr","en"],"heightScale":3,"sound":{"enabled":true,"volume":0.8},
               "vibration":{"enabled":false},"autocorrect":false,"learning":false}""",
            deviceLanguage = "fr",
        )
        assertEquals(listOf(Language.EN, Language.FR), settings.languages)
        assertEquals(1.3f, settings.heightScale)
        assertTrue(settings.soundEnabled)
        assertEquals(0.8f, settings.soundVolume)
        assertFalse(settings.vibrationEnabled)
        assertNull(settings.vibrationIntensity)
        assertFalse(settings.autocorrect)
        assertFalse(settings.learning)
        assertTrue(settings.suggestions)
        assertNull(settings.keyFont)
        assertNull(settings.soundId)
    }

    @Test
    fun `a chosen font or sound is a catalog slug, never a path`() {
        val chosen = KeyboardSettings.parse("""{"keyFont":"comfortaa","sound":{"id":"soft-click"}}""", "en")
        assertEquals("comfortaa", chosen.keyFont)
        assertEquals("soft-click", chosen.soundId)

        val unsafe = KeyboardSettings.parse("""{"keyFont":"../theme/x","sound":{"id":"A b"}}""", "en")
        assertNull(unsafe.keyFont)
        assertNull(unsafe.soundId)
    }

    @Test
    fun `a broken file or no language keeps the defaults`() {
        assertEquals(KeyboardSettings.defaults("fr"), KeyboardSettings.parse("{oops", "fr"))
        assertEquals(KeyboardSettings.defaults("fr").languages, KeyboardSettings.parse("""{"languages":[]}""", "fr").languages)
    }
}
