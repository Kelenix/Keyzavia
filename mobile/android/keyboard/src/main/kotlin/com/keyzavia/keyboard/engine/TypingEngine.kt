package com.keyzavia.keyboard.engine

/** The focused field, as the engine sees it (an InputConnection in the service, a fake in tests). */
interface TextTarget {
    fun textBeforeCursor(length: Int): CharSequence?

    /** Shows [text] as the word being typed (underlined in most apps). */
    fun setComposing(text: String)

    /** Inserts [text], replacing the word being typed if any. */
    fun commit(text: String)
    fun deleteBefore(length: Int)

    /** A real Delete key press: the app removes a whole emoji or the selection. */
    fun sendDelete()
    fun batch(block: () -> Unit)
}

/** Corrections and learning, backed by the dictionary of the current language. */
interface WordService {
    fun autocorrect(word: String): String?
    fun learn(word: String)
}

/**
 * Turns key presses into edits: the word being typed, automatic correction when it ends,
 * undo of a correction with Delete, double space → period. Nothing typed is stored or logged.
 */
class TypingEngine(
    private val target: TextTarget,
    private val words: WordService,
    private val clock: () -> Long,
) {
    private class Revert(val original: String, val corrected: String, val separator: String)

    var profile: FieldProfile = FieldProfile.DEFAULT
    var language: Language = Language.EN
    var autocorrectEnabled = true
    var learningEnabled = true
    var doubleSpacePeriod = true

    /** Called with the word being typed after each change ("" when none). */
    var onComposingChanged: (String) -> Unit = {}

    private val word = StringBuilder()
    private var revert: Revert? = null
    private var lastSpaceAt = 0L
    private var autoSpace = false

    val composing: String get() = word.toString()

    fun type(text: String) {
        val c = text.singleOrNull()
        if (c != null && profile.suggestions && isWordChar(c)) {
            word.append(c)
            target.setComposing(composing)
            forgetHistory()
            onComposingChanged(composing)
            return
        }
        target.batch {
            if (word.isNotEmpty()) finishWord(if (c != null && c in CORRECTING_PUNCTUATION) "" else null)
            val gluesToWord = c != null && c in GLUED_PUNCTUATION &&
                (language != Language.FR || c in FRENCH_GLUED_PUNCTUATION)
            if (autoSpace && gluesToWord && textBefore(1) == " ") {
                target.deleteBefore(1)
                target.commit("$text ")
                lastSpaceAt = 0
            } else {
                target.commit(text)
                forgetHistory()
            }
        }
        autoSpace = false
        onComposingChanged("")
    }

    fun space() {
        val now = clock()
        var period = false
        target.batch {
            when {
                word.isNotEmpty() -> finishWord(" ")
                doubleSpacePeriod && profile.suggestions && now - lastSpaceAt < DOUBLE_SPACE_MILLIS &&
                    endsWithWordThenSpace(textBefore(2)) -> {
                    target.deleteBefore(1)
                    target.commit(". ")
                    revert = null
                    period = true
                }
                else -> {
                    target.commit(" ")
                    revert = null
                }
            }
        }
        lastSpaceAt = if (period) 0 else now
        autoSpace = false
        onComposingChanged("")
    }

    /** Before Enter: ends the word being typed (corrected), then the service inserts a line break or runs the action. */
    fun endWord(separator: String) {
        target.batch {
            if (word.isNotEmpty()) finishWord(separator) else if (separator.isNotEmpty()) target.commit(separator)
        }
        forgetHistory()
        onComposingChanged("")
    }

    fun delete() {
        val undo = revert
        when {
            word.isNotEmpty() -> {
                word.setLength(word.length - 1)
                if (word.isEmpty()) target.commit("") else target.setComposing(composing)
            }
            undo != null && textBefore(undo.corrected.length + undo.separator.length) ==
                undo.corrected + undo.separator -> target.batch {
                target.deleteBefore(undo.corrected.length + undo.separator.length)
                target.commit(undo.original + undo.separator)
                if (canLearn()) words.learn(undo.original)
            }
            else -> target.sendDelete()
        }
        forgetHistory()
        onComposingChanged(composing)
    }

    /** A suggestion tapped in the strip replaces the word being typed. */
    fun pick(suggestion: String) {
        if (word.isEmpty()) return
        if (suggestion == composing && canLearn()) words.learn(suggestion)
        word.clear()
        target.commit("$suggestion ")
        forgetHistory()
        autoSpace = true
        onComposingChanged("")
    }

    /** The cursor moved elsewhere or the field changed: forget the current word. */
    fun reset() {
        word.clear()
        forgetHistory()
        autoSpace = false
    }

    private fun finishWord(separator: String?) {
        val typed = composing
        word.clear()
        val correction = if (separator != null && autocorrectEnabled && profile.autocorrect) words.autocorrect(typed) else null
        val sep = separator.orEmpty()
        target.commit((correction ?: typed) + sep)
        revert = correction?.takeIf { it != typed }?.let { Revert(typed, it, sep) }
    }

    private fun forgetHistory() {
        revert = null
        lastSpaceAt = 0
    }

    private fun canLearn() = learningEnabled && profile.learning

    private fun isWordChar(c: Char) = c.isLetter() || (word.isNotEmpty() && c in CONNECTORS)

    /** As a String: apps return spannable text, which never equals a String. */
    private fun textBefore(length: Int): String? = target.textBeforeCursor(length)?.toString()

    private fun endsWithWordThenSpace(text: String?) =
        text != null && text.length == 2 && text[1] == ' ' && text[0].isLetterOrDigit()

    private companion object {
        const val DOUBLE_SPACE_MILLIS = 600L
        const val CONNECTORS = "'’-"

        /** Punctuation that ends a word and triggers its correction. */
        const val CORRECTING_PUNCTUATION = ".,!?;:)\"»…"

        /** Punctuation typed right after a picked suggestion takes the place of its space. */
        const val GLUED_PUNCTUATION = ".,!?;:)"

        /** French puts a space before ! ? ; : (typographie française). */
        const val FRENCH_GLUED_PUNCTUATION = ".,)"
    }
}
