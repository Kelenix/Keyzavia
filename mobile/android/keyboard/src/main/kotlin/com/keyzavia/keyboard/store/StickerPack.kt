package com.keyzavia.keyboard.store

import org.json.JSONObject
import java.io.File

/**
 * A sticker pack the app has downloaded into `files/keyboard/stickers/<slug>` (docs/keyboard.md):
 * its PNG stickers, its picture and `package.json`, written last. Names are checked so that a
 * value read from the file never becomes a path. [access]: free, premium or purchase.
 */
class StickerPack(
    val slug: String,
    private val names: Map<String, String>,
    val stickers: List<String>,
    val directory: File,
    val access: String = "free",
) {
    /** In [language], else English, else the slug. */
    fun name(language: String): String = names[language] ?: names["en"] ?: slug

    fun file(sticker: String) = File(directory, "$sticker.png")

    /**
     * Free, or allowed by the signed [rights] at [now]: a premium pack leaves with Keyzavia Plus,
     * even if the app is never opened (ADR-048).
     */
    fun allowedBy(rights: Rights?, now: Long): Boolean =
        access == "free" || rights?.allows("sticker_pack", slug, access, now) == true

    /** Favorites and recent stickers name one as `pack/sticker`. */
    fun idOf(sticker: String) = "$slug/$sticker"

    /** The pack's picture, else its first sticker. */
    val picture: File?
        get() = File(directory, "thumbnail.png").takeIf { it.isFile } ?: stickers.firstOrNull()?.let(::file)

    companion object {
        private val NAME = Regex("^[a-z0-9]+(-[a-z0-9]+)*$")

        /** Null for anything but a complete sticker pack kept in a folder named after it. */
        fun parse(json: String, directory: File): StickerPack? = runCatching {
            val root = JSONObject(json)
            val slug = root.getString("slug")
            if (root.optString("kind") != "sticker_pack" || slug != directory.name || !NAME.matches(slug)) return null
            val files = root.getJSONArray("files")
            val stickers = List(files.length()) { files.getString(it) }
                .filter { it.endsWith(".png") }
                .map { it.removeSuffix(".png") }
                .filter(NAME::matches)
            val name = root.optJSONObject("name")
            val names = name?.keys()?.asSequence()?.associateWith { name.getString(it) }.orEmpty()
            StickerPack(slug, names, stickers, directory, root.optString("access", "free"))
        }.getOrNull()
    }
}
