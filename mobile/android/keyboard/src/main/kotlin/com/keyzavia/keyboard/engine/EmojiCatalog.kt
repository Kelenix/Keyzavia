package com.keyzavia.keyboard.engine

import java.text.Normalizer

/** Categories of INTAKE §10, in the order of `assets/emoji/emoji.txt` (made by `npm run emoji`). */
enum class EmojiGroup { SMILEYS, PEOPLE, ANIMALS, FOOD, TRAVEL, ACTIVITIES, OBJECTS, SYMBOLS, FLAGS }

/** An emoji and its skin tone variants. */
class Emoji(val value: String, val group: EmojiGroup, val variants: List<String>)

/**
 * The emojis the app shows too (its Flutter assets), with names for screen readers and search.
 * Same files and rules as `lib/features/emoji/domain/emoji_catalog.dart`.
 */
class EmojiCatalog private constructor(
    val emojis: List<Emoji>,
    private val names: Map<String, String>,
    private val keywords: Map<String, String>,
) {
    private val byValue: Map<String, Emoji> = buildMap {
        for (emoji in emojis) {
            put(emoji.value, emoji)
            emoji.variants.forEach { put(it, emoji) }
        }
    }

    fun of(group: EmojiGroup): List<Emoji> = emojis.filter { it.group == group }

    /** The emoji a value or one of its variants belongs to; null if the phone cannot draw it. */
    fun find(value: String): Emoji? = byValue[value]

    /** A variant has the name of its emoji. */
    fun nameOf(value: String): String = names[find(value)?.value ?: value].orEmpty()

    /** Emojis whose name or keywords hold every word of [query]; names starting with it first. */
    fun search(query: String): List<Emoji> {
        val words = fold(query).split(' ').filter { it.isNotEmpty() }
        if (words.isEmpty()) return emptyList()
        val found = emojis.filter { emoji -> keywords[emoji.value].orEmpty().let { text -> words.all(text::contains) } }
        val (named, others) = found.partition { fold(nameOf(it.value)).startsWith(words.first()) }
        return named + others
    }

    /** Without what the phone cannot draw: emojis newer than its font would show as boxes. */
    fun only(drawable: (String) -> Boolean) = EmojiCatalog(
        emojis.filter { drawable(it.value) }.map { Emoji(it.value, it.group, it.variants.filter(drawable)) },
        names,
        keywords,
    )

    companion object {
        private val MARKS = Regex("\\p{Mn}+")

        /** [list] is `emoji.txt`; [names] are `<language>.txt` files, the keyboard's language first. */
        fun parse(list: String, names: List<String>): EmojiCatalog {
            val emojis = ArrayList<Emoji>()
            var group = EmojiGroup.SMILEYS
            for (line in lines(list)) {
                if (line.startsWith('@')) {
                    group = EmojiGroup.valueOf(line.substring(1).uppercase())
                } else {
                    val values = line.split(' ')
                    emojis += Emoji(values.first(), group, values.drop(1))
                }
            }
            val shown = HashMap<String, String>()
            val search = HashMap<String, String>()
            // The keyboard's language last, so that its names win; both languages can be searched.
            for (file in names.asReversed()) {
                for (line in lines(file)) {
                    val parts = line.split('\t')
                    if (parts.size < 2) continue
                    shown[parts[0]] = parts[1]
                    search[parts[0]] = search[parts[0]].orEmpty() + " " + parts.drop(1).joinToString(" ").replace('|', ' ')
                }
            }
            return EmojiCatalog(emojis, shown, search.mapValues { fold(it.value) })
        }

        /** Lower case without accents, so that « coeur » finds « cœur » and « ete » finds « été ». */
        fun fold(text: String): String =
            Normalizer.normalize(text.lowercase().replace("œ", "oe").replace("æ", "ae"), Normalizer.Form.NFD)
                .replace(MARKS, "")
                .replace('-', ' ').replace('_', ' ').replace('’', '\'')
                .trim()

        private fun lines(text: String) = text.lineSequence().filter { it.isNotEmpty() && !it.startsWith('#') }
    }
}
