package com.keyzavia.keyboard.dictionary

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class LearnedWordsTest {
    @get:Rule
    val folder = TemporaryFolder()

    @Test
    fun `words survive a restart and the app can erase them`() {
        val file = folder.root.resolve("keyboard/learned-words.txt")
        val first = LearnedWords(file)
        assertTrue(first.add("Keyzavia"))
        assertFalse(first.add("keyzavia"))
        first.save()

        val second = LearnedWords(file).apply { refresh() }
        assertEquals(listOf("Keyzavia"), second.words)

        file.delete()
        second.refresh()
        assertTrue(second.words.isEmpty())
    }

    @Test
    fun `learning after an erase does not bring the erased words back`() {
        val file = folder.root.resolve("learned-words.txt")
        val words = LearnedWords(file).apply { refresh() }
        words.add("Keyzavia")
        words.save()

        file.delete()
        words.refresh()
        assertTrue(words.add("Douala"))
        words.save()
        assertEquals(listOf("Douala"), LearnedWords(file).apply { refresh() }.words)
    }

    @Test
    fun `only plain words are learned`() {
        val words = LearnedWords(null)
        assertFalse(words.add("a"))
        assertFalse(words.add("4242 4242"))
        assertFalse(words.add("http://x.y"))
        assertTrue(words.add("aujourd'hui"))
    }
}
