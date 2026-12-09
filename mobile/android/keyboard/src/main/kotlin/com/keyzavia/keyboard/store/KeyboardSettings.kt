package com.keyzavia.keyboard.store

import com.keyzavia.keyboard.engine.Language
import org.json.JSONObject

/**
 * Keyboard settings chosen in the app (`files/keyboard/settings.json`, written by the app).
 * Every field is optional: a missing or invalid value keeps its default.
 */
data class KeyboardSettings(
    /** Enabled languages, in switching order; never empty. */
    val languages: List<Language>,
    /** Key height multiplier (0.8 to 1.3). */
    val heightScale: Float = 1f,
    val soundEnabled: Boolean = false,
    val soundVolume: Float = 0.5f,
    /** Key sound chosen in the app (`sounds/<id>.wav`); null: the theme's sound. */
    val soundId: String? = null,
    /** Font of the keys chosen in the app (`fonts/<slug>.ttf`); null: the theme's font. */
    val keyFont: String? = null,
    val vibrationEnabled: Boolean = true,
    /** Null: the theme's intensity, else 0.5. */
    val vibrationIntensity: Float? = null,
    val suggestions: Boolean = true,
    val autocorrect: Boolean = true,
    val autoCapitalize: Boolean = true,
    val doubleSpacePeriod: Boolean = true,
    val learning: Boolean = true,
) {
    companion object {
        /** Catalog slugs: never a path, so a file name built from one stays in its folder. */
        private val SLUG = Regex("^[a-z0-9]+(-[a-z0-9]+)*$")

        /** The phone's language first when supported, then the others. */
        fun defaults(deviceLanguage: String): KeyboardSettings {
            val first = Language.fromCode(deviceLanguage) ?: Language.EN
            return KeyboardSettings(listOf(first) + Language.entries.filter { it != first })
        }

        fun parse(json: String, deviceLanguage: String): KeyboardSettings {
            val defaults = defaults(deviceLanguage)
            val root = runCatching { JSONObject(json) }.getOrNull() ?: return defaults
            val sound = root.optJSONObject("sound")
            val vibration = root.optJSONObject("vibration")
            fun flag(obj: JSONObject?, name: String, default: Boolean) = obj?.optBoolean(name, default) ?: default
            fun ratio(obj: JSONObject?, name: String, default: Float?, range: ClosedFloatingPointRange<Float> = 0f..1f) =
                obj?.optDouble(name)?.toFloat()?.takeIf { !it.isNaN() }?.coerceIn(range) ?: default
            fun slug(obj: JSONObject?, name: String) = obj?.optString(name)?.takeIf(SLUG::matches)
            val languages = root.optJSONArray("languages")
                ?.let { array -> List(array.length()) { Language.fromCode(array.optString(it)) } }
                ?.filterNotNull()?.distinct()?.ifEmpty { null }
            return KeyboardSettings(
                languages = languages ?: defaults.languages,
                heightScale = ratio(root, "heightScale", 1f, 0.8f..1.3f)!!,
                soundEnabled = flag(sound, "enabled", defaults.soundEnabled),
                soundVolume = ratio(sound, "volume", defaults.soundVolume)!!,
                soundId = slug(sound, "id"),
                keyFont = slug(root, "keyFont"),
                vibrationEnabled = flag(vibration, "enabled", defaults.vibrationEnabled),
                vibrationIntensity = ratio(vibration, "intensity", null),
                suggestions = flag(root, "suggestions", true),
                autocorrect = flag(root, "autocorrect", true),
                autoCapitalize = flag(root, "autoCapitalize", true),
                doubleSpacePeriod = flag(root, "doubleSpacePeriod", true),
                learning = flag(root, "learning", true),
            )
        }
    }
}
