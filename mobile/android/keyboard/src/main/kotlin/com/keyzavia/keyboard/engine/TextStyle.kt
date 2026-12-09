package com.keyzavia.keyboard.engine

import java.text.Normalizer

/**
 * Styles of the « Aa » bar (INTAKE §10): Unicode characters that look bold, italic..., not a font,
 * so they reach any app, but some apps draw them as boxes and screen readers may read them badly.
 * Same styles and samples as the app's Fonts screen.
 *
 * Letters and digits are replaced from the first code point of each range; [holes] are the
 * letters Unicode encoded earlier, elsewhere. Accents stay, as combining marks.
 */
enum class TextStyle(
    private val upper: Int,
    private val lower: Int,
    private val digits: Int?,
    private val holes: Map<Char, Char> = emptyMap(),
) {
    BOLD(0x1D400, 0x1D41A, 0x1D7CE),
    ITALIC(0x1D434, 0x1D44E, null, mapOf('h' to 'ℎ')),
    SCRIPT(
        0x1D49C, 0x1D4B6, null,
        mapOf(
            'B' to 'ℬ', 'E' to 'ℰ', 'F' to 'ℱ', 'H' to 'ℋ', 'I' to 'ℐ', 'L' to 'ℒ', 'M' to 'ℳ', 'R' to 'ℛ',
            'e' to 'ℯ', 'g' to 'ℊ', 'o' to 'ℴ',
        ),
    ),

    /** ① is U+2460: « 0 » sits apart. */
    CIRCLED(0x24B6, 0x24D0, 0x245F, mapOf('0' to '⓪')),
    MONO(0x1D670, 0x1D68A, 0x1D7F6),
    DOUBLE(
        0x1D538, 0x1D552, 0x1D7D8,
        mapOf('C' to 'ℂ', 'H' to 'ℍ', 'N' to 'ℕ', 'P' to 'ℙ', 'Q' to 'ℚ', 'R' to 'ℝ', 'Z' to 'ℤ'),
    ),
    ;

    fun apply(text: String): String = buildString {
        for (c in Normalizer.normalize(text, Normalizer.Form.NFD)) {
            val hole = holes[c]
            when {
                hole != null -> append(hole)
                c in 'A'..'Z' -> appendCodePoint(upper + (c - 'A'))
                c in 'a'..'z' -> appendCodePoint(lower + (c - 'a'))
                c in '0'..'9' && digits != null -> appendCodePoint(digits + (c - '0'))
                else -> append(c)
            }
        }
    }
}
