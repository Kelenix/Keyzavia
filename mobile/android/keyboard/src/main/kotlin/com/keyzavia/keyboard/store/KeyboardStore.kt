package com.keyzavia.keyboard.store

import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Typeface
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.theme.KeyboardTheme
import org.json.JSONObject
import java.io.File
import java.io.InputStream
import java.util.Locale

/** The active theme and the folder holding its files (background image), if any. */
class ThemeSource(val theme: KeyboardTheme, val directory: File?) {
    val backgroundFile: File?
        get() = theme.backgroundImage?.let { name -> directory?.let { File(it, name) } }?.takeIf { it.isFile }
}

/**
 * Local files shared with the app (contract in docs/keyboard.md). The app writes them, the keyboard
 * only reads them, except the learned words and the current language, which belong to the keyboard.
 * The keyboard works with none of them: it then uses its bundled default theme (INTAKE §18).
 */
class KeyboardStore(private val context: Context) {
    private val root = directoryOf(context)
    private val settingsFile = File(root, "settings.json")
    private val themeFile = File(root, "theme/theme.json")
    private val licenseFile = File(root, "theme/license.json")
    private val fallbackFile = File(root, "fallback/theme.json")
    private val rightsFile = File(root, "rights.jwt")
    private val state = context.getSharedPreferences("kz_keyboard_state", Context.MODE_PRIVATE)
    private val typefaces = HashMap<String, Typeface>()

    private var settingsStamp = Long.MIN_VALUE
    private var settings = KeyboardSettings.defaults(deviceLanguage())
    private val favoritesFile = File(root, "favorites.json")
    private var favoritesStamp = Long.MIN_VALUE
    private var favorites = KeyboardFavorites()
    private var themeKey: List<Any?>? = null
    private var theme: ThemeSource? = null
    private var rightsStamp = Long.MIN_VALUE
    private var rights: Rights? = null

    val learnedWordsFile = learnedWordsFileOf(context)
    val recentEmojisFile = File(context.noBackupFilesDir, RECENT_EMOJIS)
    val recentStickersFile = File(context.noBackupFilesDir, RECENT_STICKERS)

    /** Favorites chosen in the app; read again only when the app has changed them. */
    fun favorites(): KeyboardFavorites {
        val stamp = favoritesFile.stamp()
        if (stamp != favoritesStamp) {
            favoritesStamp = stamp
            favorites = if (stamp < 0) KeyboardFavorites() else KeyboardFavorites.parse(favoritesFile.readText())
        }
        return favorites
    }

    fun settings(): KeyboardSettings {
        val stamp = settingsFile.stamp()
        if (stamp != settingsStamp) {
            settingsStamp = stamp
            settings = if (stamp < 0) {
                KeyboardSettings.defaults(deviceLanguage())
            } else {
                KeyboardSettings.parse(settingsFile.readText(), deviceLanguage())
            }
        }
        return settings
    }

    /**
     * The theme chosen in the app, else the bundled light or dark default. A theme needing a right
     * shows only while the signed rights allow it; then the free theme the app kept comes back
     * (ADR-044), so that a rewarded video's day ends even if the app is never opened.
     */
    fun theme(night: Boolean): ThemeSource {
        val file = if (licenseAllows()) themeFile else fallbackFile
        val stamp = file.stamp()
        val key = listOf(file.path, stamp, night.takeIf { stamp < 0 })
        theme?.let { if (key == themeKey) return it }
        themeKey = key
        val chosen = if (stamp >= 0) KeyboardTheme.parse(file.readText())?.let { ThemeSource(it, file.parentFile) } else null
        return (chosen ?: defaultTheme(night)).also { theme = it }
    }

    private fun licenseAllows(): Boolean {
        if (!licenseFile.isFile) return true // A free theme.
        val license = runCatching { JSONObject(licenseFile.readText()) }.getOrNull() ?: return false
        val rights = rights() ?: return false
        return rights.allows(license.optString("kind"), license.optString("slug"), license.optString("access"), now(rights))
    }

    /** The signed rights, checked again only when the app has written new ones. */
    private fun rights(): Rights? {
        val stamp = rightsFile.stamp()
        if (stamp != rightsStamp) {
            rightsStamp = stamp
            rights = if (stamp < 0) null else Rights.verify(rightsFile.readText(), rightsPublicKey())
        }
        return rights
    }

    /**
     * The time rights are judged at, in seconds: never before the latest moment already seen, nor
     * before the rights were signed, so that putting the phone's clock back extends no right.
     */
    private fun now(rights: Rights): Long {
        val clock = System.currentTimeMillis() / 1000
        val seen = state.getLong("clock", 0)
        if (clock > seen) state.edit().putLong("clock", clock).apply()
        return maxOf(clock, seen, rights.issuedAt)
    }

    /** Shipped in the app's manifest by the build (android/app/build.gradle.kts). */
    @Suppress("DEPRECATION") // The flags overload needs Android 13.
    private fun rightsPublicKey(): String = runCatching {
        context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
            .metaData?.getString(RIGHTS_PUBLIC_KEY)
    }.getOrNull().orEmpty()

    fun defaultTheme(night: Boolean): ThemeSource {
        val json = asset(if (night) "keyboard/default-dark.json" else "keyboard/default-light.json").bufferedReader().use { it.readText() }
        return ThemeSource(requireNotNull(KeyboardTheme.parse(json)), null)
    }

    /**
     * Inter ships with the app (Flutter assets); catalog fonts are copied by the app. Kept by file
     * date: a font copied after it was first asked for is read again.
     */
    fun typeface(slug: String): Typeface {
        val file = File(root, "fonts/$slug.ttf")
        return typefaces.getOrPut("$slug@${file.lastModified()}") { load(slug, file) }
    }

    private fun load(slug: String, file: File): Typeface = typefaceOf(context, file.takeIf { slug != "inter" })

    /** Key sound of a catalog sound pack, copied by the app. */
    fun soundFile(id: String): File? = File(root, "sounds/$id.wav").takeIf { it.isFile }

    fun dictionary(language: Language): InputStream = asset("keyboard/dictionaries/${language.code}.txt")

    /**
     * Sticker packs the app has finished downloading, most recent first (as in the app), without
     * those the signed rights no longer allow.
     */
    fun stickerPacks(): List<StickerPack> {
        val rights = rights()
        val now = rights?.let(::now) ?: 0L
        return File(root, "stickers").listFiles().orEmpty()
            .map { File(it, "package.json") }
            .filter { it.isFile }
            .sortedByDescending { it.lastModified() }
            .mapNotNull { manifest -> runCatching { manifest.readText() }.getOrNull()?.let { StickerPack.parse(it, manifest.parentFile!!) } }
            .filter { it.allowedBy(rights, now) }
    }

    /** Emoji list and names, shared with the app (its Flutter assets, made by `npm run emoji`). */
    fun emojiText(name: String): String = asset("flutter_assets/assets/emoji/$name.txt").bufferedReader().use { it.readText() }

    var currentLanguage: String?
        get() = state.getString("language", null)
        set(value) = state.edit().putString("language", value).apply()

    private fun asset(path: String): InputStream = context.assets.open(path)

    private fun deviceLanguage() = Locale.getDefault().language

    private fun File.stamp(): Long = if (isFile) lastModified() else -1L

    companion object {
        /** A catalog font file, else Inter, which ships with the app (its Flutter assets). */
        fun typefaceOf(context: Context, file: File?): Typeface = runCatching {
            if (file != null && file.isFile) {
                Typeface.createFromFile(file)
            } else {
                Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Inter-Regular.ttf")
            }
        }.getOrDefault(Typeface.DEFAULT)

        /** The folder the app writes for the keyboard. */
        fun directoryOf(context: Context) = File(context.filesDir, "keyboard")

        private const val RIGHTS_PUBLIC_KEY = "com.keyzavia.RIGHTS_PUBLIC_KEY"
        private const val RECENT_EMOJIS = "keyboard/recent-emojis.txt"
        private const val RECENT_STICKERS = "keyboard/recent-stickers.txt"

        /** Learned words stay on the device and out of backups (noBackupFilesDir). */
        fun learnedWordsFileOf(context: Context) = File(context.noBackupFilesDir, "keyboard/learned-words.txt")

        /** What the keyboard learns from use, erased together from the app: words, recent emojis and stickers. */
        fun usageFilesOf(context: Context) =
            listOf(learnedWordsFileOf(context), File(context.noBackupFilesDir, RECENT_EMOJIS), File(context.noBackupFilesDir, RECENT_STICKERS))
    }
}
