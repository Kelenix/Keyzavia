package com.keyzavia.keyboard.store

import org.junit.Assert.assertEquals
import org.junit.Test

class KeyboardFavoritesTest {
    @Test
    fun `favorites from the app are emojis and pack slash sticker, never a path`() {
        val favorites = KeyboardFavorites.parse("""{"emojis":["😀",""],"stickers":["moods/happy","../x/y","a/b/c"]}""")
        assertEquals(KeyboardFavorites(listOf("😀"), listOf("moods/happy")), favorites)
        assertEquals(KeyboardFavorites(), KeyboardFavorites.parse("not json"))
    }
}
