package com.keyzavia.keyboard.engine

import android.text.InputType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TypingEngineTest {
    /** A text field: committed text followed by the word being composed. */
    private class Field : TextTarget {
        val committed = StringBuilder()
        var composed = ""
        val text: String get() = committed.toString() + composed

        override fun textBeforeCursor(length: Int): CharSequence = text.takeLast(length)
        override fun setComposing(text: String) {
            composed = text
        }
        override fun commit(text: String) {
            composed = ""
            committed.append(text)
        }
        override fun deleteBefore(length: Int) {
            committed.setLength(maxOf(0, committed.length - length))
        }
        override fun sendDelete() {
            if (committed.isNotEmpty()) committed.setLength(committed.length - 1)
        }
        override fun batch(block: () -> Unit) = block()
    }

    private class Words(private val corrections: Map<String, String>) : WordService {
        val learned = mutableListOf<String>()
        val asked = mutableListOf<String>()
        override fun autocorrect(word: String): String? = corrections[word].also { asked += word }
        override fun learn(word: String) {
            learned += word
        }
    }

    private val field = Field()
    private val words = Words(mapOf("ecole" to "école", "teh" to "the"))
    private var now = 10_000L
    private val engine = TypingEngine(field, words) { now }

    private fun typeWord(word: String) = word.forEach { engine.type(it.toString()) }

    @Test
    fun `letters are composed until the word ends`() {
        typeWord("bonjour")
        assertEquals("bonjour", field.composed)
        assertEquals("bonjour", engine.composing)
        engine.space()
        assertEquals("bonjour ", field.text)
        assertEquals("", engine.composing)
    }

    @Test
    fun `a word is corrected when it ends and delete undoes it`() {
        typeWord("ecole")
        engine.space()
        assertEquals("école ", field.text)
        engine.delete()
        assertEquals("ecole ", field.text)
        assertEquals(listOf("ecole"), words.learned)
        engine.delete()
        assertEquals("ecole", field.text)
    }

    @Test
    fun `punctuation corrects the word and sticks to it`() {
        typeWord("ecole")
        engine.type(".")
        assertEquals("école.", field.text)
    }

    @Test
    fun `a picked suggestion adds a space that punctuation removes`() {
        engine.language = Language.EN
        typeWord("hel")
        engine.pick("hello")
        assertEquals("hello ", field.text)
        engine.type("!")
        assertEquals("hello! ", field.text)
    }

    @Test
    fun `in french high punctuation keeps its space`() {
        engine.language = Language.FR
        typeWord("sal")
        engine.pick("salut")
        engine.type("!")
        assertEquals("salut !", field.text)
    }

    @Test
    fun `picking the word as typed teaches it`() {
        typeWord("keyzavia")
        engine.pick("keyzavia")
        assertEquals(listOf("keyzavia"), words.learned)
    }

    @Test
    fun `double space types a period`() {
        typeWord("ok")
        engine.space()
        now += 200
        engine.space()
        assertEquals("ok. ", field.text)
    }

    @Test
    fun `slow double space keeps two spaces`() {
        typeWord("ok")
        engine.space()
        now += 2_000
        engine.space()
        assertEquals("ok  ", field.text)
    }

    @Test
    fun `delete removes the last composed letter then committed text`() {
        field.commit("a ")
        typeWord("bc")
        engine.delete()
        assertEquals("a b", field.text)
        engine.delete()
        engine.delete()
        assertEquals("a", field.text)
    }

    @Test
    fun `password fields commit every key at once and never consult the dictionary`() {
        engine.profile = FieldProfile.from(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD, 0)
        typeWord("teh")
        engine.space()
        assertEquals("teh ", field.text)
        assertEquals("", field.composed)
        assertTrue(words.asked.isEmpty())
        engine.delete()
        assertTrue(words.learned.isEmpty())
    }

    @Test
    fun `autocorrect can be turned off`() {
        engine.autocorrectEnabled = false
        typeWord("teh")
        engine.space()
        assertEquals("teh ", field.text)
    }

    @Test
    fun `nothing is learned when learning is off`() {
        engine.learningEnabled = false
        typeWord("ecole")
        engine.space()
        engine.delete()
        assertEquals("ecole ", field.text)
        assertTrue(words.learned.isEmpty())
    }
}
