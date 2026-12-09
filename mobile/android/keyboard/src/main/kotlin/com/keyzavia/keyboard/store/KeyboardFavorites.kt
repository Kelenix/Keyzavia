package com.keyzavia.keyboard.store

import org.json.JSONObject

/**
 * Favorite emojis and stickers chosen in the app (`files/keyboard/favorites.json`, written by the
 * app). Stickers are `pack/sticker`; anything else is ignored, so a value never becomes a path.
 */
data class KeyboardFavorites(val emojis: List<String> = emptyList(), val stickers: List<String> = emptyList()) {
    companion object {
        private val STICKER = Regex("^[a-z0-9]+(-[a-z0-9]+)*/[a-z0-9]+(-[a-z0-9]+)*$")

        fun parse(json: String): KeyboardFavorites = runCatching {
            val root = JSONObject(json)
            fun list(key: String) = root.optJSONArray(key)?.let { array -> List(array.length()) { array.optString(it) } }.orEmpty()
            KeyboardFavorites(
                emojis = list("emojis").filter { it.isNotEmpty() && it.length <= 32 },
                stickers = list("stickers").filter(STICKER::matches),
            )
        }.getOrDefault(KeyboardFavorites())
    }
}
