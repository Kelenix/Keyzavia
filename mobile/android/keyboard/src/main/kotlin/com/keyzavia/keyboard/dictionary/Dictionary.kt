package com.keyzavia.keyboard.dictionary

import java.io.InputStream
import java.text.Normalizer

/** Lower case without accents (« Cœur » → « coeur »): how typed text is compared with words. */
internal object WordFold {
    private val SPECIAL = mapOf('œ' to "oe", 'æ' to "ae", 'ß' to "ss", 'ø' to "o", '’' to "'")
    private val TABLE = Array(0x250) { compute(it.toChar()) }

    private fun compute(c: Char): String {
        val lower = c.lowercaseChar()
        SPECIAL[lower]?.let { return it }
        val base = Normalizer.normalize(lower.toString(), Normalizer.Form.NFD)
            .filter { Character.getType(it) != Character.NON_SPACING_MARK.toInt() }
        return base.ifEmpty { lower.toString() }
    }

    fun append(c: Char, out: StringBuilder) {
        if (c.code < TABLE.size) out.append(TABLE[c.code]) else out.append(SPECIAL[c] ?: c.lowercaseChar().toString())
    }

    fun fold(text: CharSequence): String {
        val out = StringBuilder(text.length + 2)
        for (c in text) append(c, out)
        return out.toString()
    }
}

/**
 * A word list kept in a few flat arrays (no object per word): about 8 MB for 140,000 words.
 * Words stay in the file's order, most frequent first. Built by `npm run dictionaries` (H13).
 */
class Dictionary private constructor(
    private val text: CharArray,
    private val textStart: IntArray,
    internal val folded: CharArray,
    internal val foldStart: IntArray,
    private val frequencies: ByteArray,
) {
    val size: Int get() = frequencies.size

    private val table: IntArray
    private val next = IntArray(size)

    init {
        var capacity = 16
        while (capacity < size * 2) capacity = capacity shl 1
        table = IntArray(capacity) { -1 }
        for (i in 0 until size) {
            val slot = hash(folded, foldStart[i], foldedLength(i)) and (capacity - 1)
            next[i] = table[slot]
            table[slot] = i
        }
    }

    fun word(i: Int): String = String(text, textStart[i], textStart[i + 1] - textStart[i])

    /** 1 (rare) to 255 (most frequent), on the logarithmic scale of the source lists. */
    fun frequency(i: Int): Int = frequencies[i].toInt() and 0xFF

    internal fun foldedLength(i: Int): Int = foldStart[i + 1] - foldStart[i]

    /** Words whose folded form is [foldedWord]: the accent and case variants of a typed word. */
    fun variants(foldedWord: String): List<Int> {
        val chars = foldedWord.toCharArray()
        val result = ArrayList<Int>(2)
        var i = table[hash(chars, 0, chars.size) and (table.size - 1)]
        while (i >= 0) {
            if (foldedLength(i) == chars.size && sameFold(i, chars)) {
                result.add(i)
            }
            i = next[i]
        }
        return result
    }

    private fun sameFold(i: Int, chars: CharArray): Boolean {
        for (k in chars.indices) if (folded[foldStart[i] + k] != chars[k]) return false
        return true
    }

    private fun hash(chars: CharArray, start: Int, length: Int): Int {
        var h = 0
        for (k in start until start + length) h = 31 * h + chars[k].code
        return h xor (h ushr 16)
    }

    companion object {
        /**
         * Reads `word<TAB>frequency` lines (`#` starts a comment) in two passes: the first one
         * measures, so that the arrays get their exact size and loading leaves almost nothing for
         * the garbage collector (keyboard memory, INTAKE §25).
         */
        fun read(open: () -> InputStream): Dictionary {
            val fold = StringBuilder()
            var count = 0
            var textLength = 0
            var foldedLength = 0
            forEachEntry(open) { line, tab ->
                count++
                textLength += tab
                foldedLength += fold.ofWord(line, tab).length
            }
            val text = CharArray(textLength)
            val textStart = IntArray(count + 1)
            val folded = CharArray(foldedLength)
            val foldStart = IntArray(count + 1)
            val frequencies = ByteArray(count)
            var n = 0
            forEachEntry(open) { line, tab ->
                if (n < count) {
                    line.toCharArray(text, textStart[n], 0, tab)
                    textStart[n + 1] = textStart[n] + tab
                    fold.ofWord(line, tab).let { it.getChars(0, it.length, folded, foldStart[n]) }
                    foldStart[n + 1] = foldStart[n] + fold.length
                    var frequency = 0
                    for (k in tab + 1 until line.length) if (line[k].isDigit()) frequency = frequency * 10 + (line[k] - '0')
                    frequencies[n] = frequency.coerceIn(1, 255).toByte()
                    n++
                }
            }
            return Dictionary(text, textStart, folded, foldStart, frequencies)
        }

        private inline fun forEachEntry(open: () -> InputStream, action: (line: String, tab: Int) -> Unit) {
            open().bufferedReader().use { reader ->
                while (true) {
                    val line = reader.readLine() ?: break
                    val tab = line.indexOf('\t')
                    if (tab > 0 && line[0] != '#') action(line, tab)
                }
            }
        }

        private fun StringBuilder.ofWord(line: String, tab: Int): StringBuilder {
            setLength(0)
            for (k in 0 until tab) WordFold.append(line[k], this)
            return this
        }
    }
}
