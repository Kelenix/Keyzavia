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
            val languages = root.optJSONArray("languages")
                ?.let { array -> List(array.length()) { Language.fromCode(array.optString(it)) } }
                ?.filterNotNull()?.distinct()?.ifEmpty { null }
            return KeyboardSettings(
                languages = languages ?: defaults.languages,
                heightScale = ratio(root, "heightScale", 1f, 0.8f..1.3f)!!,
                soundEnabled = flag(sound, "enabled", defaults.soundEnabled),
                soundVolume = ratio(sound, "volume", defaults.soundVolume)!!,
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
