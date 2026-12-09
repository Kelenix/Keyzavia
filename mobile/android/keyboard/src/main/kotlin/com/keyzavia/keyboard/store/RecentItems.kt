package com.keyzavia.keyboard.store

import java.io.File

/**
 * Emojis or stickers last sent from the keyboard, most recent first (INTAKE §10). Kept on the
 * device only, in a file out of backups, erased with the learned words from the app.
 */
class RecentItems(private val file: File, private val max: Int = MAX) {
    @Volatile
    var items: List<String> = emptyList()
        private set
    private var loadedStamp = Long.MIN_VALUE

    /** Reads the file again when it changed, or was erased from the app, since it was read. */
    fun refresh() {
        val stamp = if (file.isFile) file.lastModified() else -1L
        if (stamp == loadedStamp) return
        loadedStamp = stamp
        items = if (stamp < 0) emptyList() else file.readLines().filter { it.isNotBlank() }.distinct().take(max)
    }

    /** Call [save] afterwards, off the main thread. */
    fun add(item: String) {
        items = (listOf(item) + (items - item)).take(max)
    }

    /** Takes away what no longer exists (a deleted sticker pack). */
    fun keepOnly(valid: (String) -> Boolean) {
        items = items.filter(valid)
    }

    fun save() {
        file.parentFile?.mkdirs()
        val tmp = File(file.path + ".tmp")
        tmp.writeText(items.joinToString("\n"))
        if (!tmp.renameTo(file)) {
            file.delete()
            tmp.renameTo(file)
        }
        loadedStamp = file.lastModified()
    }

    companion object {
        const val MAX = 32
    }
}
