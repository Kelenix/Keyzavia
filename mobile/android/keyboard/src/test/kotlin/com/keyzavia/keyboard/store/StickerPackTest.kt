package com.keyzavia.keyboard.store

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.io.File

class StickerPackTest {
    private val folder = File("stickers/keyzavia-moods")

    private fun manifest(kind: String = "sticker_pack", slug: String = "keyzavia-moods", files: String = """["happy.png","knocked-out.png"]""") =
        """{"kind":"$kind","id":"3d534df0","slug":"$slug","name":{"en":"Keyzavia Moods","fr":"Humeurs Keyzavia"},"version":1,"files":$files,"sizeBytes":2}"""

    @Test
    fun `reads the stickers and the name in the keyboard's language`() {
        val pack = StickerPack.parse(manifest(), folder)!!
        assertEquals(listOf("happy", "knocked-out"), pack.stickers)
        assertEquals("Humeurs Keyzavia", pack.name("fr"))
        assertEquals("Keyzavia Moods", pack.name("it"))
        assertEquals("keyzavia-moods/happy", pack.idOf("happy"))
        assertEquals(File(folder, "happy.png"), pack.file("happy"))
        assertEquals("free", pack.access)
        assertEquals("premium", StickerPack.parse(manifest().dropLast(1) + ""","access":"premium"}""", folder)!!.access)
    }

    @Test
    fun `a name that could leave the pack's folder is ignored`() {
        val pack = StickerPack.parse(manifest(files = """["happy.png","../settings.png","a/b.png","Sad.png","notes.txt"]"""), folder)!!
        assertEquals(listOf("happy"), pack.stickers)
    }

    @Test
    fun `only a sticker pack in the folder of its own name is read`() {
        assertNull(StickerPack.parse(manifest(kind = "theme"), folder))
        assertNull(StickerPack.parse(manifest(slug = "other-pack"), folder))
        assertNull(StickerPack.parse("{", folder))
    }
}
