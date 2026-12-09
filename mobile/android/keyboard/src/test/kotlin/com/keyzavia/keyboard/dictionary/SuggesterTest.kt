package com.keyzavia.keyboard.dictionary

import com.keyzavia.keyboard.engine.FieldProfile
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.Layouts
import com.keyzavia.keyboard.engine.PageKind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class SuggesterTest {
    private val fixture = """
        # test dictionary
        les	250
        été	200
        bonjour	200
        Paris	190
        école	180
        chat	180
        salut	170
        bonsoir	160
        salle	140
        chats	130
        sale	120
    """.trimIndent()

    private val learned = LearnedWords(null)
    private val suggester = suggester(Dictionary.read { fixture.byteInputStream() }, Language.FR)

    private fun suggester(dictionary: Dictionary, language: Language) =
        Suggester(dictionary, learned, Proximity.of(Layouts.page(PageKind.LETTERS, language, FieldProfile.DEFAULT)))

    @Test
    fun `missing accents are restored`() {
        assertEquals("école", suggester.suggest("ecole").autocorrect)
        assertEquals("été", suggester.suggest("ete").autocorrect)
    }

    @Test
    fun `a known word is never corrected`() {
        val result = suggester.suggest("les")
        assertTrue(result.typedIsValid)
        assertNull(result.autocorrect)
        assertFalse("les" in result.words)
    }

    @Test
    fun `swapped and neighbouring letters are fixed`() {
        assertEquals("bonjour", suggester.suggest("bonjoru").autocorrect)
        assertEquals("chat", suggester.suggest("chqt").autocorrect) // q is next to a on AZERTY
    }

    @Test
    fun `a forgotten last letter is fixed`() {
        assertEquals("salle", suggester.suggest("sall").autocorrect)
    }

    @Test
    fun `the case typed is kept`() {
        assertEquals("Bonjour", suggester.suggest("Bonjoru").autocorrect)
        assertEquals("Paris", suggester.suggest("paris").autocorrect)
        assertTrue(suggester.suggest("Paris").typedIsValid)
    }

    @Test
    fun `mixed case and capitals are suggested but never corrected`() {
        assertNull(suggester.suggest("bonJoru").autocorrect)
        val capitals = suggester.suggest("BONJORU")
        assertNull(capitals.autocorrect)
        assertEquals("BONJOUR", capitals.words.first())
    }

    @Test
    fun `prefixes are completed by frequency`() {
        val result = suggester.suggest("bonj")
        assertEquals("bonjour", result.words.first())
        assertNull(result.autocorrect)
    }

    @Test
    fun `the word after an apostrophe is checked on its own`() {
        assertEquals("l'école", suggester.suggest("l'ecole").autocorrect)
    }

    @Test
    fun `learned words are valid and completed`() {
        learned.add("keyzavia")
        assertTrue(suggester.suggest("keyzavia").typedIsValid)
        assertNull(suggester.suggest("keyzavia").autocorrect)
        assertEquals("keyzavia", suggester.suggest("keyz").words.first())
    }

    @Test
    fun `nothing is suggested for an empty or oversized word`() {
        assertEquals(Suggestions.NONE, suggester.suggest(""))
        assertEquals(Suggestions.NONE, suggester.suggest("a".repeat(40)))
    }

    @Test
    fun `bundled dictionaries load and correct common typos`() {
        fun bundled(language: Language): Suggester {
            val file = File("src/main/assets/keyboard/dictionaries/${language.code}.txt")
            val dictionary = Dictionary.read { file.inputStream() }
            assertTrue("${language.code}: ${dictionary.size} words", dictionary.size > 50_000)
            return suggester(dictionary, language)
        }
        val fr = bundled(Language.FR)
        assertEquals("école", fr.suggest("ecole").autocorrect)
        assertEquals("bonjour", fr.suggest("bonjoru").autocorrect)
        assertTrue(fr.suggest("bonsoir").typedIsValid)
        for (frequent in listOf("a", "ou", "la", "du", "sur")) assertNull(frequent, fr.suggest(frequent).autocorrect)
        assertEquals("côté", fr.suggest("cote").autocorrect)
        val en = bundled(Language.EN)
        assertEquals("the", en.suggest("teh").autocorrect)
        assertEquals("receive", en.suggest("recieve").autocorrect)
        assertTrue(en.suggest("hello").typedIsValid)
        val it = bundled(Language.IT)
        assertEquals("perché", it.suggest("perche").autocorrect) // rare word, far more common accented form
        assertEquals("però", it.suggest("pero").autocorrect)
        assertNull(it.suggest("e").autocorrect)
        assertTrue(it.suggest("ciao").typedIsValid)
    }
}
