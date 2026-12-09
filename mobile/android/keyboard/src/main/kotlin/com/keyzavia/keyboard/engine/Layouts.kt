package com.keyzavia.keyboard.engine

/** Keyboard languages of the MVP (INTAKE §6.2). Names are endonyms, shown on the space bar. */
enum class Language(val code: String, val displayName: String) {
    FR("fr", "Français"),
    EN("en", "English"),
    IT("it", "Italiano");

    companion object {
        fun fromCode(code: String?): Language? = entries.firstOrNull { it.code == code }
    }
}

sealed interface KeyAction {
    data class Text(val text: String) : KeyAction
    data object Shift : KeyAction
    data object Delete : KeyAction
    data object Space : KeyAction
    data object Enter : KeyAction

    /** Letters or number pad → symbols. */
    data object Symbols : KeyAction

    /** Symbols → more symbols. */
    data object MoreSymbols : KeyAction

    /** Back to the field's base page (letters or number pad), closing the emoji or sticker panel. */
    data object Base : KeyAction

    /** Under the emoji panel: search emojis by name with the letters. */
    data object EmojiSearch : KeyAction
}

/**
 * One key. [width] is in tenths of the keyboard width (a letter key is 1), the unit of the
 * shared theme renderer (`shared/theme-schema/src/render-svg.ts`) so previews match the keyboard.
 */
data class Key(
    val action: KeyAction,
    val width: Float = 1f,
    val label: String = (action as? KeyAction.Text)?.text.orEmpty(),
    val alternatives: List<String> = emptyList(),
    val hint: String? = null,
) {
    /** Function keys, drawn with the theme's `specialKeys` colors. */
    val isSpecial: Boolean
        get() = action !is KeyAction.Text && action != KeyAction.Space

    val isLetter: Boolean
        get() = (action as? KeyAction.Text)?.text?.let { it.length == 1 && it[0].isLetter() } == true
}

enum class PageKind { LETTERS, SYMBOLS, MORE_SYMBOLS, NUMBER, PHONE, DATETIME, PANEL }

/** Emojis or stickers in place of the keys (INTAKE §10). */
enum class Panel { EMOJI, STICKERS }

/** Rows of keys; a row narrower than 10 units is centered. */
class KeyboardPage(val kind: PageKind, val rows: List<List<Key>>)

object Layouts {
    /** Rows of keys an emoji or sticker panel takes the place of. */
    const val PANEL_ROWS = 3

    /**
     * Under a panel: the panel takes the place of the first three rows, so the keyboard keeps
     * its height; ABC goes back to the keys.
     */
    fun panel(panel: Panel): KeyboardPage {
        val search = panel == Panel.EMOJI
        val keys = listOfNotNull(
            Key(KeyAction.Base, 2f, "ABC"),
            Key(KeyAction.EmojiSearch, 1.5f).takeIf { search },
            Key(KeyAction.Space, if (search) 5f else 6.5f),
            Key(KeyAction.Delete, 1.5f),
        )
        return KeyboardPage(PageKind.PANEL, List(PANEL_ROWS) { emptyList<Key>() } + listOf(keys))
    }

    private val LETTER_ROWS = mapOf(
        // The apostrophe is on the main layer in French (l', d', j', qu'...).
        Language.FR to listOf("azertyuiop", "qsdfghjklm", "wxcvbn'"),
        Language.EN to listOf("qwertyuiop", "asdfghjkl", "zxcvbnm"),
        Language.IT to listOf("qwertyuiop", "asdfghjkl", "zxcvbnm"),
    )

    private val ACCENTS = mapOf(
        Language.FR to mapOf(
            'a' to "àâæáäãå", 'c' to "çćč", 'e' to "éèêëę", 'i' to "îïíì", 'o' to "ôœöóòõø",
            'u' to "ùûüú", 'y' to "ÿý", 'n' to "ñ", '\'' to "’‘«»",
        ),
        Language.EN to mapOf(
            'a' to "àáâäæãå", 'c' to "ç", 'e' to "éèêë", 'i' to "íìîï", 'n' to "ñ",
            'o' to "óòôöœøõ", 's' to "ß", 'u' to "úùûü", 'y' to "ý",
        ),
        Language.IT to mapOf('a' to "àáâäã", 'e' to "èéêë", 'i' to "ìíîï", 'o' to "òóôöõ", 'u' to "ùúûü"),
    )

    private const val DIGITS = "1234567890"
    private val PERIOD_ALTERNATIVES = "?!,'\"-:;@&/()…".map(Char::toString)
    private val COMMA_ALTERNATIVES = listOf(";", ":", "\"", "«", "»")

    private val SYMBOL_ALTERNATIVES = mapOf(
        '1' to "¹½¼", '2' to "²", '3' to "³¾", '0' to "°", '-' to "–—·", '+' to "±",
        '(' to "<[{", ')' to ">]}", '&' to "§", '*' to "★†‡", '"' to "“”„«»", '\'' to "‘’‚‹›",
        '!' to "¡", '?' to "¿", '%' to "‰", '=' to "≠≈", '€' to "\$£¥¢", '$' to "€£¥¢",
    )

    private val OTHER_CURRENCIES = mapOf('$' to "£¥€¢", '€' to "£¥\$¢")

    fun page(kind: PageKind, language: Language, field: FieldProfile): KeyboardPage = when (kind) {
        PageKind.LETTERS -> letters(language, field)
        PageKind.SYMBOLS -> symbols(language, field)
        PageKind.MORE_SYMBOLS -> moreSymbols(language, field)
        PageKind.NUMBER -> pad(kind, "123-", "456,", "789", "0.")
        PageKind.PHONE -> pad(kind, "123-", "456 ", "789", "0+")
        PageKind.DATETIME -> pad(kind, "123/", "456:", "789", "0-")
        PageKind.PANEL -> throw IllegalArgumentException("A panel page comes from panel()")
    }

    private fun letters(language: Language, field: FieldProfile): KeyboardPage {
        val rows = LETTER_ROWS.getValue(language)
        val accents = ACCENTS.getValue(language)
        fun letter(c: Char, digit: Char?): Key {
            val alternatives = listOfNotNull(digit?.toString()) + accents[c].orEmpty().map(Char::toString)
            return Key(KeyAction.Text(c.toString()), alternatives = alternatives, hint = digit?.toString())
        }
        val side = (10 - rows[2].length) / 2f
        return KeyboardPage(
            PageKind.LETTERS,
            listOf(
                rows[0].mapIndexed { i, c -> letter(c, DIGITS[i]) },
                rows[1].map { letter(it, null) },
                listOf(Key(KeyAction.Shift, side)) + rows[2].map { letter(it, null) } + Key(KeyAction.Delete, side),
                bottomRow(Key(KeyAction.Symbols, 1.5f, "?123"), field.extraKey ?: ",", "."),
            ),
        )
    }

    private fun symbols(language: Language, field: FieldProfile) = KeyboardPage(
        PageKind.SYMBOLS,
        listOf(
            symbolRow(DIGITS),
            symbolRow("@#${currency(language)}_&-+()/"),
            listOf(Key(KeyAction.MoreSymbols, 1.5f, "=\\<")) + symbolRow("*\"':;!?") + Key(KeyAction.Delete, 1.5f),
            bottomRow(baseKey(field), ",", "."),
        ),
    )

    private fun moreSymbols(language: Language, field: FieldProfile) = KeyboardPage(
        PageKind.MORE_SYMBOLS,
        listOf(
            symbolRow("~`|•√π÷×¶∆"),
            symbolRow(OTHER_CURRENCIES.getValue(currency(language)) + "^°={}\\"),
            listOf(Key(KeyAction.Symbols, 1.5f, "?123")) + symbolRow("%©®™✓[]") + Key(KeyAction.Delete, 1.5f),
            bottomRow(baseKey(field), "<", ">"),
        ),
    )

    /** Number, phone and date pads: 4 keys of 2.5 units per row. */
    private fun pad(kind: PageKind, row1: String, row2: String, row3: String, row4: String): KeyboardPage {
        fun key(c: Char) = if (c == ' ') Key(KeyAction.Space, 2.5f, "␣") else Key(KeyAction.Text(c.toString()), 2.5f)
        return KeyboardPage(
            kind,
            listOf(
                row1.map(::key),
                row2.map(::key),
                row3.map(::key) + Key(KeyAction.Delete, 2.5f),
                listOf(Key(KeyAction.Symbols, 2.5f, "?123")) + row4.map(::key) + Key(KeyAction.Enter, 2.5f),
            ),
        )
    }

    private fun bottomRow(left: Key, second: String, fourth: String): List<Key> = listOf(
        left,
        Key(KeyAction.Text(second), alternatives = if (second == ",") COMMA_ALTERNATIVES else emptyList()),
        Key(KeyAction.Space, 4.5f),
        Key(KeyAction.Text(fourth), alternatives = if (fourth == ".") PERIOD_ALTERNATIVES else emptyList()),
        Key(KeyAction.Enter, 2f),
    )

    private fun baseKey(field: FieldProfile) =
        Key(KeyAction.Base, 1.5f, if (field.basePage == PageKind.LETTERS) "ABC" else "123")

    private fun symbolRow(chars: String) = chars.map { c ->
        Key(KeyAction.Text(c.toString()), alternatives = SYMBOL_ALTERNATIVES[c].orEmpty().map(Char::toString))
    }

    private fun currency(language: Language) = if (language == Language.EN) '$' else '€'
}
