package com.keyzavia.keyboard.dictionary

import java.io.File

/**
 * Words the user kept against a correction (H13). Stored on the device only, in a file excluded
 * from backups, never sent anywhere; the app can delete the file to forget them all.
 */
class LearnedWords(private val file: File?) {
    @Volatile
    var words: List<String> = emptyList()
        private set
    private var loadedStamp = Long.MIN_VALUE

    /** Reads the file again if it changed (or was deleted by the app). */
    fun refresh() {
        val stamp = file?.takeIf { it.exists() }?.lastModified() ?: -1L
        if (stamp == loadedStamp) return
        loadedStamp = stamp
        words = if (stamp < 0) emptyList() else file!!.readLines().filter(::isLearnable).take(MAX_WORDS)
    }

    fun contains(word: String): Boolean = words.any { it.equals(word, ignoreCase = true) }

    /** Returns true if the word was new; call [save] afterwards, off the main thread. */
    fun add(word: String): Boolean {
        if (!isLearnable(word) || contains(word)) return false
        words = (listOf(word) + words).take(MAX_WORDS)
        return true
    }

    fun save() {
        val target = file ?: return
        target.parentFile?.mkdirs()
        val tmp = File(target.path + ".tmp")
        tmp.writeText(words.joinToString("\n"))
        if (!tmp.renameTo(target)) {
            target.delete()
            tmp.renameTo(target)
        }
        loadedStamp = target.lastModified()
    }

    companion object {
        const val MAX_WORDS = 1000

        fun isLearnable(word: String): Boolean =
            word.length in 2..32 && word.all { it.isLetter() || it == '\'' || it == '’' || it == '-' }
    }
}
