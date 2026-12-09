package com.keyzavia.keyboard.engine

import android.text.InputType
import android.view.inputmethod.EditorInfo
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FieldProfileTest {
    private val text = InputType.TYPE_CLASS_TEXT

    @Test
    fun `password fields get no suggestion, learning or composing`() {
        for (variation in listOf(
            InputType.TYPE_TEXT_VARIATION_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD,
        )) {
            val profile = FieldProfile.from(text or variation, 0)
            assertTrue(profile.sensitive)
            assertFalse(profile.suggestions)
            assertFalse(profile.autocorrect)
            assertFalse(profile.learning)
        }
        assertTrue(FieldProfile.from(InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD, 0).sensitive)
    }

    @Test
    fun `plain text gets suggestions and autocorrect`() {
        val profile = FieldProfile.from(text or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES, 0)
        assertTrue(profile.suggestions)
        assertTrue(profile.autocorrect)
        assertTrue(profile.learning)
        assertEquals(PageKind.LETTERS, profile.basePage)
    }

    @Test
    fun `names keep suggestions but are never corrected`() {
        val profile = FieldProfile.from(text or InputType.TYPE_TEXT_VARIATION_PERSON_NAME, 0)
        assertTrue(profile.suggestions)
        assertFalse(profile.autocorrect)
    }

    @Test
    fun `addresses and fields refusing suggestions get none`() {
        assertFalse(FieldProfile.from(text or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS, 0).suggestions)
        assertFalse(FieldProfile.from(text or InputType.TYPE_TEXT_VARIATION_URI, 0).suggestions)
        assertFalse(FieldProfile.from(text or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS, 0).suggestions)
    }

    @Test
    fun `incognito fields are never learned from`() {
        val profile = FieldProfile.from(text, EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING)
        assertTrue(profile.suggestions)
        assertFalse(profile.learning)
    }

    @Test
    fun `enter key follows the field action`() {
        assertEquals(EnterAction.SEARCH, FieldProfile.from(text, EditorInfo.IME_ACTION_SEARCH).enterAction)
        assertEquals(EnterAction.SEND, FieldProfile.from(text, EditorInfo.IME_ACTION_SEND).enterAction)
        assertEquals(EnterAction.NEWLINE, FieldProfile.from(text, EditorInfo.IME_ACTION_UNSPECIFIED).enterAction)
        assertEquals(
            EnterAction.NEWLINE,
            FieldProfile.from(text, EditorInfo.IME_ACTION_SEND or EditorInfo.IME_FLAG_NO_ENTER_ACTION).enterAction,
        )
    }

    @Test
    fun `number phone and date fields open their pad`() {
        assertEquals(PageKind.NUMBER, FieldProfile.from(InputType.TYPE_CLASS_NUMBER, 0).basePage)
        assertEquals(PageKind.PHONE, FieldProfile.from(InputType.TYPE_CLASS_PHONE, 0).basePage)
        assertEquals(PageKind.DATETIME, FieldProfile.from(InputType.TYPE_CLASS_DATETIME, 0).basePage)
        assertFalse(FieldProfile.from(InputType.TYPE_CLASS_PHONE, 0).suggestions)
    }
}
