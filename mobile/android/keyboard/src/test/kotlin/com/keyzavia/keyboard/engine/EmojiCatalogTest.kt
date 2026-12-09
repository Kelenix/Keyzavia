package com.keyzavia.keyboard.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** With the real files the app ships (`mobile/assets/emoji`). */
class EmojiCatalogTest {
    private fun read(name: String) = File("../../assets/emoji/$name.txt").readText()
    private val catalog = EmojiCatalog.parse(read("emoji"), listOf(read("fr"), read("en")))

    @Test
    fun `every category is filled, skin tones are variants`() {
        EmojiGroup.entries.forEach { assertTrue(it.name, catalog.of(it).size > 20) }
        assertEquals("😀", catalog.of(EmojiGroup.SMILEYS).first().value)
        val thumb = catalog.find("👍🏽")!!
        assertEquals("👍", thumb.value)
        assertEquals(5, thumb.variants.size)
    }

    @Test
    fun `names follow the keyboard language, search knows both without accents`() {
        assertEquals("visage rieur", catalog.nameOf("😀"))
        assertEquals(catalog.nameOf("👍"), catalog.nameOf("👍🏿"))
        assertEquals("❤️", catalog.search("coeur rouge").first().value)
        assertEquals("🍕", catalog.search("pizza").first().value)
        assertTrue(catalog.search("red heart").any { it.value == "❤️" })
        assertTrue(catalog.search("  ").isEmpty())
    }

    @Test
    fun `what the phone cannot draw is left out, variants too`() {
        val drawable = catalog.only { it == "👍" || it == "👍🏻" }
        assertEquals(listOf("👍"), drawable.emojis.map { it.value })
        assertEquals(listOf("👍🏻"), drawable.find("👍")!!.variants)
        assertEquals(null, drawable.find("😀"))
    }
}
