package com.keyzavia.keyboard.theme

import org.json.JSONObject

enum class KeyShape(val defaultRadius: Float) {
    ROUNDED(8f), SQUARE(2f), PILL(99f), SOFT(14f), CIRCLE(99f), OUTLINE(8f), UNDERLINE(0f), BUBBLE(18f)
}

enum class PressEffect { NONE, POP, GLOW, RIPPLE }

enum class BackgroundType { COLOR, GRADIENT, IMAGE }

/**
 * A keyboard theme, read from `shared/theme-schema/keyboard-theme.schema.json` (schemaVersion 1).
 * Colors are ARGB ints, sizes are dp. Defaults are those of the schema and of `render-svg.ts`.
 */
data class KeyboardTheme(
    val backgroundType: BackgroundType,
    val backgroundColor: Int,
    val gradientColors: List<Int>,
    val gradientRadial: Boolean,
    val gradientAngle: Float,
    /** File name inside the theme folder, for `image` backgrounds. */
    val backgroundImage: String?,
    val brightness: Float,
    val keyShape: KeyShape,
    val keyRadius: Float,
    val keyColor: Int,
    val keyOpacity: Float,
    val pressedColor: Int?,
    val borderColor: Int,
    val borderWidth: Float,
    val shadow: Boolean,
    val specialKeyColor: Int,
    val specialTextColor: Int,
    val textColor: Int,
    val font: String,
    val textScale: Float,
    val gapX: Float,
    val gapY: Float,
    val toolbarBackground: Int?,
    val toolbarIconColor: Int,
    val suggestionTextColor: Int,
    val suggestionHighlightColor: Int,
    val pressEffect: PressEffect,
    val soundId: String?,
    val soundVolume: Float,
    val hapticsEnabled: Boolean,
    val hapticsIntensity: Float?,
) {
    companion object {
        /** Null when [json] is not a valid version 1 theme. Unknown properties are ignored. */
        fun parse(json: String): KeyboardTheme? = runCatching {
            val root = JSONObject(json)
            if (root.optInt("schemaVersion") != 1) return@runCatching null
            val background = root.getJSONObject("background")
            val keys = root.getJSONObject("keys")
            val text = root.getJSONObject("text")
            val special = root.optJSONObject("specialKeys")
            val spacing = root.optJSONObject("spacing")
            val toolbar = root.optJSONObject("toolbar")
            val suggestionBar = root.optJSONObject("suggestionBar")
            val gradient = background.optJSONObject("gradient")
            val border = keys.optJSONObject("border")
            val sound = root.optJSONObject("sound")
            val haptics = root.optJSONObject("haptics")

            val textColor = parseColor(text.getString("color"))
            val keyColor = parseColor(keys.getString("color"))
            val shape = KeyShape.valueOf(keys.getString("shape").uppercase())
            val iconColor = toolbar.color("iconColor") ?: textColor
            KeyboardTheme(
                backgroundType = BackgroundType.valueOf(background.getString("type").uppercase()),
                backgroundColor = background.color("color") ?: DEFAULT_BACKGROUND,
                gradientColors = gradient?.optJSONArray("colors")
                    ?.let { colors -> List(colors.length()) { parseColor(colors.getString(it)) } }.orEmpty(),
                gradientRadial = gradient?.optString("kind") == "radial",
                gradientAngle = gradient?.optDouble("angle", 135.0)?.toFloat() ?: 135f,
                backgroundImage = background.optString("image").ifEmpty { null },
                brightness = background.optDouble("brightness", 0.0).toFloat(),
                keyShape = shape,
                keyRadius = keys.optDouble("radius", shape.defaultRadius.toDouble()).toFloat(),
                keyColor = keyColor,
                keyOpacity = keys.optDouble("opacity", 1.0).toFloat(),
                pressedColor = keys.color("pressedColor"),
                borderColor = border.color("color") ?: textColor,
                borderWidth = border?.optDouble("width", 0.0)?.toFloat() ?: 0f,
                shadow = keys.optBoolean("shadow", false),
                specialKeyColor = special.color("color") ?: keyColor,
                specialTextColor = special.color("textColor") ?: textColor,
                textColor = textColor,
                font = text.optString("font").ifEmpty { "inter" },
                textScale = text.optDouble("size", 1.0).toFloat(),
                gapX = spacing?.optDouble("horizontal", 3.0)?.toFloat() ?: 3f,
                gapY = spacing?.optDouble("vertical", 5.0)?.toFloat() ?: 5f,
                toolbarBackground = toolbar.color("background"),
                toolbarIconColor = iconColor,
                suggestionTextColor = suggestionBar.color("textColor") ?: iconColor,
                suggestionHighlightColor = suggestionBar.color("highlightColor") ?: textColor,
                pressEffect = PressEffect.valueOf(root.optJSONObject("effects")?.optString("press")?.ifEmpty { null }?.uppercase() ?: "POP"),
                soundId = sound?.optString("id")?.ifEmpty { null },
                soundVolume = sound?.optDouble("volume", 1.0)?.toFloat() ?: 1f,
                hapticsEnabled = haptics?.optBoolean("enabled", true) ?: true,
                hapticsIntensity = haptics?.takeIf { it.has("intensity") }?.optDouble("intensity")?.toFloat(),
            )
        }.getOrNull()

        private const val DEFAULT_BACKGROUND = 0xFF1F2937.toInt()

        /** `#RRGGBB` or `#RRGGBBAA` → ARGB. */
        fun parseColor(hex: String): Int {
            require(hex.startsWith('#') && (hex.length == 7 || hex.length == 9)) { "Invalid color" }
            val rgb = hex.substring(1, 7).toInt(16)
            val alpha = if (hex.length == 9) hex.substring(7, 9).toInt(16) else 0xFF
            return (alpha shl 24) or rgb
        }

        private fun JSONObject?.color(name: String): Int? =
            this?.optString(name)?.ifEmpty { null }?.let(::parseColor)
    }
}
