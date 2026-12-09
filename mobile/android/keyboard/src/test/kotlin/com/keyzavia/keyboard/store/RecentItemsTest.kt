package com.keyzavia.keyboard.store

import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class RecentItemsTest {
    @get:Rule
    val folder = TemporaryFolder()

    @Test
    fun `the last sent comes first, once, and the list is kept on the device`() {
        val file = folder.root.resolve("keyboard/recent-emojis.txt")
        val recent = RecentItems(file, max = 3)
        listOf("😀", "🍕", "😀", "👍", "❤️").forEach(recent::add)
        assertEquals(listOf("❤️", "👍", "😀"), recent.items)
        recent.save()
        assertEquals(listOf("❤️", "👍", "😀"), RecentItems(file).apply { refresh() }.items)
    }

    @Test
    fun `erased from the app, they are gone from the keyboard too`() {
        val file = folder.root.resolve("recent-emojis.txt")
        val recent = RecentItems(file)
        recent.add("😀")
        recent.save()
        file.delete()
        recent.refresh()
        assertEquals(emptyList<String>(), recent.items)
    }

    @Test
    fun `items that no longer exist are taken away`() {
        val recent = RecentItems(folder.root.resolve("recent-stickers.txt"))
        listOf("moods/happy", "words/hello").forEach(recent::add)
        recent.keepOnly { it.startsWith("moods/") }
        assertEquals(listOf("moods/happy"), recent.items)
    }
}
