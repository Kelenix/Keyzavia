package com.keyzavia.keyboard

import android.app.LocaleManager
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipDescription
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Paint
import android.inputmethodservice.InputMethodService
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.text.InputType
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import androidx.core.content.FileProvider
import androidx.core.graphics.ColorUtils
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.inputmethod.EditorInfoCompat
import androidx.core.view.inputmethod.InputConnectionCompat
import androidx.core.view.inputmethod.InputContentInfoCompat
import com.keyzavia.keyboard.dictionary.Dictionary
import com.keyzavia.keyboard.dictionary.LearnedWords
import com.keyzavia.keyboard.dictionary.Proximity
import com.keyzavia.keyboard.dictionary.Suggester
import com.keyzavia.keyboard.dictionary.Suggestions
import com.keyzavia.keyboard.engine.EmojiCatalog
import com.keyzavia.keyboard.engine.EmojiGroup
import com.keyzavia.keyboard.engine.EnterAction
import com.keyzavia.keyboard.engine.FieldProfile
import com.keyzavia.keyboard.engine.Key
import com.keyzavia.keyboard.engine.KeyAction
import com.keyzavia.keyboard.engine.KeyboardPage
import com.keyzavia.keyboard.engine.KeyboardState
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.Layouts
import com.keyzavia.keyboard.engine.PageKind
import com.keyzavia.keyboard.engine.Panel
import com.keyzavia.keyboard.engine.TextStyle
import com.keyzavia.keyboard.engine.TextTarget
import com.keyzavia.keyboard.engine.TypingEngine
import com.keyzavia.keyboard.engine.WordService
import com.keyzavia.keyboard.store.KeyboardSettings
import com.keyzavia.keyboard.store.KeyboardStore
import com.keyzavia.keyboard.store.RecentItems
import com.keyzavia.keyboard.store.StickerPack
import com.keyzavia.keyboard.view.KeyboardFrame
import com.keyzavia.keyboard.view.KeyboardPainter
import com.keyzavia.keyboard.view.KeyboardView
import com.keyzavia.keyboard.view.PanelGrid
import com.keyzavia.keyboard.view.StripItem
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * The system keyboard (ADR-002). Runs in its own process, without Flutter, ads or network access:
 * what is typed only ever goes to the app being typed in (INTAKE §19).
 */
class KeyzaviaInputMethodService : InputMethodService(), KeyboardView.Listener, PanelGrid.Listener, WordService {
    private lateinit var store: KeyboardStore
    private lateinit var feedback: KeyFeedback
    private lateinit var learned: LearnedWords
    private lateinit var recentEmojis: RecentItems
    private lateinit var recentStickers: RecentItems
    private lateinit var engine: TypingEngine
    private lateinit var worker: ExecutorService
    private val main = Handler(Looper.getMainLooper())
    private val state = KeyboardState()
    private var view: KeyboardView? = null
    private var panelGrid: PanelGrid? = null

    private var settings: KeyboardSettings = KeyboardSettings.defaults("en")
    private var profile = FieldProfile.DEFAULT
    private var language = Language.EN
    private var multiLine = false
    private var pageKey: Any? = null
    private var page: KeyboardPage? = null

    /** Set and read on the main thread; built on [worker]. */
    private var suggester: Suggester? = null
    private var suggesterLanguage: Language? = null
    private var latest: Suggestions? = null
    private val request = AtomicInteger()

    /** Read on [worker] when the panel first opens, named in [emojisLanguage]; set on the main thread. */
    private var emojis: EmojiCatalog? = null
    private var emojisLanguage: Language? = null

    /** The open tab of the emoji or sticker panel. */
    private var tab = FAVORITES_TAB

    /** The emoji search typed with the letters: in memory only, never written, learned or sent. */
    private var emojiQuery = ""
    private var emojiTabs: List<StripItem> = emptyList()

    /** Read on [worker] each time the sticker panel opens (the app may have downloaded more); set on the main thread. */
    private var stickerPacks: List<StickerPack>? = null
    private var stickerTabs: List<StripItem> = emptyList()

    /** Favorites and recent ones: the first tabs of both panels. */
    private var firstTabs: List<StripItem> = emptyList()

    /** Texts in the app's language (see [appLanguage]). */
    private var texts: Context = this

    override fun onCreate() {
        super.onCreate()
        store = KeyboardStore(this)
        feedback = KeyFeedback(this)
        learned = LearnedWords(store.learnedWordsFile)
        recentEmojis = RecentItems(store.recentEmojisFile)
        recentStickers = RecentItems(store.recentStickersFile)
        worker = Executors.newSingleThreadExecutor()
        engine = TypingEngine(ConnectionTarget(), this, SystemClock::uptimeMillis)
        engine.onComposingChanged = ::onComposingChanged
    }

    override fun onDestroy() {
        worker.shutdownNow()
        feedback.release()
        super.onDestroy()
    }

    override fun onCreateInputView(): View {
        texts = appLanguage()
        firstTabs = listOf(StripItem("⭐", texts.getString(R.string.kz_emoji_favorites)), StripItem("🕘", texts.getString(R.string.kz_emoji_recent)))
        emojiTabs = firstTabs + EmojiGroup.entries.map(::groupTab)
        val keyboard = KeyboardView(texts, this)
        val grid = PanelGrid(texts, this, worker).apply { visibility = View.GONE }
        view = keyboard
        panelGrid = grid
        return KeyboardFrame(texts, keyboard, grid).also { frame ->
            // From Android 15 the keyboard window is edge-to-edge: keys stay above the navigation bar.
            ViewCompat.setOnApplyWindowInsetsListener(frame) { _, insets ->
                keyboard.setBottomInset(insets.getInsets(WindowInsetsCompat.Type.navigationBars()).bottom)
                insets
            }
        }
    }

    /**
     * The keyboard speaks the app's language: from Android 13 it can differ from the phone's
     * (per-app language), which the keyboard window does not follow by itself.
     */
    private fun appLanguage(): Context {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return this
        val locales = getSystemService(LocaleManager::class.java).applicationLocales
        if (locales.isEmpty) return this
        return createConfigurationContext(Configuration(resources.configuration).apply { setLocales(locales) })
    }

    /** The app's own text field is enough; the full-screen landscape editor would ignore the theme. */
    override fun onEvaluateFullscreenMode() = false

    override fun onStartInputView(info: EditorInfo, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        settings = store.settings()
        val field = FieldProfile.from(info.inputType, info.imeOptions)
        profile = if (settings.suggestions) field else field.copy(suggestions = false, autocorrect = false)
        multiLine = info.inputType and InputType.TYPE_TEXT_FLAG_MULTI_LINE != 0
        language = Language.fromCode(store.currentLanguage)?.takeIf { it in settings.languages } ?: settings.languages.first()
        state.startField(profile, restarting)
        if (!state.searching) emojiQuery = ""
        engine.reset()
        engine.profile = typingProfile()
        engine.language = language
        engine.autocorrectEnabled = settings.autocorrect
        engine.learningEnabled = settings.learning
        engine.doubleSpacePeriod = settings.doubleSpacePeriod
        if (profile.suggestions) loadDictionary(language)
        worker.execute {
            // The app may have erased the learned words, recent emojis and stickers.
            learned.refresh()
            recentEmojis.refresh()
            recentStickers.refresh()
        }
        applyAppearance()
        view?.setStyles(state.stylesOpen, state.style)
        showPanel()
        onComposingChanged("")
        updateShift()
    }

    /** Without suggestions while the « Aa » bar is open: the dictionary has no styled words. */
    private fun typingProfile() = if (state.stylesOpen) profile.copy(suggestions = false, autocorrect = false) else profile

    override fun onFinishInputView(finishingInput: Boolean) {
        view?.cancelTouches()
        super.onFinishInputView(finishingInput)
    }

    override fun onFinishInput() {
        engine.reset()
        super.onFinishInput()
    }

    override fun onUpdateSelection(
        oldSelStart: Int, oldSelEnd: Int, newSelStart: Int, newSelEnd: Int, candidatesStart: Int, candidatesEnd: Int,
    ) {
        super.onUpdateSelection(oldSelStart, oldSelEnd, newSelStart, newSelEnd, candidatesStart, candidatesEnd)
        // The user moved the cursor away from the word being typed.
        if (newSelStart != newSelEnd || newSelEnd != candidatesEnd) leaveWord()
        updateShift()
    }

    /** The word being typed stays as it is, uncorrected. */
    private fun leaveWord() {
        if (engine.composing.isEmpty()) return
        engine.reset()
        currentInputConnection?.finishComposingText()
        onComposingChanged("")
    }

    private fun applyAppearance() {
        val night = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val source = store.theme(night)
        val theme = source.theme
        view?.let {
            // A font or sound chosen in the app wins over the theme's own (docs/keyboard.md).
            it.setAppearance(theme, store.typeface(settings.keyFont ?: theme.font), source.backgroundFile, settings.heightScale)
            tintNavigationBar(it.bottomColor)
        }
        panelGrid?.setColors(theme.textColor, theme.suggestionHighlightColor, KeyboardPainter.opaque(theme.keyColor, theme.backgroundColor))
        val soundId = settings.soundId ?: theme.soundId
        val sound = settings.soundEnabled && soundId != null
        val vibrate = settings.vibrationEnabled && theme.hapticsEnabled
        // The theme's volume suits its own sound only.
        val soundVolume = if (settings.soundId != null) 1f else theme.soundVolume
        feedback.configure(
            soundFile = soundId?.let(store::soundFile),
            volume = if (sound) settings.soundVolume * soundVolume else 0f,
            vibrationIntensity = if (vibrate) settings.vibrationIntensity ?: theme.hapticsIntensity ?: DEFAULT_VIBRATION else null,
        )
        render()
    }

    /** The navigation bar under the keyboard takes the colour of its bottom edge (up to Android 14). */
    private fun tintNavigationBar(color: Int) {
        val window = window.window ?: return
        @Suppress("DEPRECATION") // No effect from Android 15, where the keyboard is drawn behind the bar.
        window.navigationBarColor = color
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightNavigationBars =
            ColorUtils.calculateLuminance(color) > 0.5
    }

    private fun render() {
        val panel = state.panel?.takeIf { state.panelShown }
        val key = Triple(panel ?: state.page, language, profile)
        if (key != pageKey) {
            pageKey = key
            page = if (panel != null) Layouts.panel(panel) else Layouts.page(state.page, language, profile)
        }
        val richText = !profile.sensitive && profile.basePage == PageKind.LETTERS
        view?.setKeyboard(page!!, state.shift, profile.enterAction, language, profile.sensitive, richText)
    }

    /** Automatic capital where the field asks for one (start of a sentence, names...). */
    private fun updateShift() {
        if (!settings.autoCapitalize || state.page != PageKind.LETTERS || state.searching || engine.composing.isNotEmpty()) return
        val info = currentInputEditorInfo ?: return
        val caps = currentInputConnection?.getCursorCapsMode(info.inputType) ?: 0
        val before = state.shift
        state.autoShift(caps != 0)
        if (state.shift != before) render()
    }

    override fun onPress(key: Key) = feedback.keyDown(key.action)

    override fun onKey(key: Key, alternative: String?) {
        if (state.searching && searchKey(key.action, alternative)) return
        val before = state.panelShown to state.searching
        when (val action = key.action) {
            is KeyAction.Text -> {
                engine.type(state.textFor(alternative ?: action.text))
                state.consumeShift()
            }
            KeyAction.Space -> {
                engine.space()
                state.afterSeparator()
            }
            KeyAction.Delete -> engine.delete()
            KeyAction.Shift -> state.tapShift(SystemClock.uptimeMillis())
            KeyAction.Enter -> {
                enter()
                state.afterSeparator()
            }
            KeyAction.Symbols, KeyAction.MoreSymbols, KeyAction.Base -> state.switchPage(action)
            KeyAction.EmojiSearch -> {
                state.openSearch()
                emojiQuery = ""
            }
        }
        render()
        if (state.panelShown to state.searching != before) showPanel()
    }

    private fun enter() {
        val action = profile.enterAction
        when {
            action != EnterAction.NEWLINE -> {
                engine.endWord("")
                currentInputConnection?.performEditorAction(action.actionId)
            }
            multiLine -> engine.endWord("\n")
            else -> {
                engine.endWord("")
                sendDownUpKeyEvents(KeyEvent.KEYCODE_ENTER)
            }
        }
    }

    override fun onLongPress(key: Key): Boolean = when (key.action) {
        KeyAction.Space -> {
            (getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager).showInputMethodPicker()
            true
        }
        KeyAction.Shift -> {
            state.lockShift()
            render()
            true
        }
        else -> false
    }

    override fun onSuggestion(value: String) {
        engine.pick(value)
        render()
    }

    override fun onToolbar(item: KeyboardView.ToolbarItem) {
        when (item) {
            KeyboardView.ToolbarItem.EMOJI -> openEmojis()
            KeyboardView.ToolbarItem.STICKERS -> openStickers()
            KeyboardView.ToolbarItem.LANGUAGE -> switchLanguage()
            KeyboardView.ToolbarItem.STYLES -> changeStyles(state::openStyles)
            KeyboardView.ToolbarItem.THEMES -> openApp("/explore")
            KeyboardView.ToolbarItem.SETTINGS -> openApp("/profile/keyboard")
        }
    }

    override fun onStyle(style: TextStyle?) = changeStyles { if (style == null) state.closeStyles() else state.pickStyle(style) }

    /** The app's Fonts screen says what styled text can and cannot do. */
    override fun onStylesHelp() = openApp("/fonts")

    private fun changeStyles(change: () -> Unit) {
        leaveWord()
        change()
        engine.profile = typingProfile()
        view?.setStyles(state.stylesOpen, state.style)
    }

    // Emoji panel (INTAKE §10): favorites from the app, recent ones, the categories, a search.

    private fun openEmojis() {
        leaveWord()
        state.openPanel(Panel.EMOJI)
        tab = when {
            store.favorites().emojis.isNotEmpty() -> FAVORITES_TAB
            recentEmojis.items.isNotEmpty() -> RECENT_TAB
            else -> FIRST_GROUP_TAB
        }
        render()
        showPanel()
        loadEmojis()
    }

    /** The catalog with names in the keyboard's language (search also knows English), drawable emojis only. */
    private fun loadEmojis() {
        if (emojisLanguage == language) return
        val target = language
        emojisLanguage = target
        worker.execute {
            val names = listOf(target.code, Language.EN.code).distinct().mapNotNull { runCatching { store.emojiText(it) }.getOrNull() }
            val catalog = EmojiCatalog.parse(store.emojiText("emoji"), names).only(Paint()::hasGlyph)
            main.post {
                if (emojisLanguage == target) {
                    emojis = catalog
                    showPanel()
                }
            }
        }
    }

    /** Strip and grid follow the state: the panel's tabs and content, the search, or the keys. */
    private fun showPanel() {
        val keyboard = view ?: return
        val shown = state.panelShown
        panelGrid?.visibility = if (shown) View.VISIBLE else View.GONE
        if (state.searching) showSearch() else keyboard.setSearch(null, emptyList())
        keyboard.setTabs(panelTabs().takeIf { shown }, tab)
        if (shown) showTab()
    }

    private fun panelTabs() = if (state.panel == Panel.STICKERS) stickerTabs else emojiTabs

    private fun showTab() = if (state.panel == Panel.STICKERS) showStickerTab() else showEmojiTab()

    private fun showEmojiTab() {
        val grid = panelGrid ?: return
        val catalog = emojis ?: return grid.show(emptyList(), null, null)
        when (tab) {
            FAVORITES_TAB -> grid.show(
                items(catalog, store.favorites().emojis),
                texts.getString(R.string.kz_emoji_favorites_empty),
                texts.getString(R.string.kz_open_app),
            )
            RECENT_TAB -> grid.show(items(catalog, recentEmojis.items), texts.getString(R.string.kz_emoji_recent_empty), null)
            else -> grid.show(
                catalog.of(EmojiGroup.entries[tab - FIRST_GROUP_TAB]).map { emoji ->
                    PanelGrid.Item(emoji.value, describe(catalog, emoji.value), emoji.variants.map { PanelGrid.Item(it, describe(catalog, it)) })
                },
                null,
                null,
            )
        }
    }

    /** Only emojis this phone can draw. */
    private fun items(catalog: EmojiCatalog, values: List<String>) =
        values.filter { catalog.find(it) != null }.map { PanelGrid.Item(it, describe(catalog, it)) }

    /** What a screen reader says: the emoji's name, then its skin tone. */
    private fun describe(catalog: EmojiCatalog, value: String): String {
        val tone = value.codePoints().filter { it in SKIN_TONES }.findFirst()
        val name = catalog.nameOf(value)
        return if (tone.isPresent) "$name, ${texts.getString(TONE_NAMES[tone.asInt - SKIN_TONES.first])}" else name
    }

    private fun groupTab(group: EmojiGroup) = when (group) {
        EmojiGroup.SMILEYS -> StripItem("😀", texts.getString(R.string.kz_emoji_group_smileys))
        EmojiGroup.PEOPLE -> StripItem("👋", texts.getString(R.string.kz_emoji_group_people))
        EmojiGroup.ANIMALS -> StripItem("🐻", texts.getString(R.string.kz_emoji_group_animals))
        EmojiGroup.FOOD -> StripItem("🍔", texts.getString(R.string.kz_emoji_group_food))
        EmojiGroup.TRAVEL -> StripItem("✈️", texts.getString(R.string.kz_emoji_group_travel))
        EmojiGroup.ACTIVITIES -> StripItem("⚽", texts.getString(R.string.kz_emoji_group_activities))
        EmojiGroup.OBJECTS -> StripItem("💡", texts.getString(R.string.kz_emoji_group_objects))
        EmojiGroup.SYMBOLS -> StripItem("🔣", texts.getString(R.string.kz_emoji_group_symbols))
        EmojiGroup.FLAGS -> StripItem("🏳️", texts.getString(R.string.kz_emoji_group_flags))
    }

    override fun onTab(index: Int) {
        tab = index
        view?.setTabs(panelTabs(), index)
        showTab()
    }

    override fun onPick(value: String) = if (state.panel == Panel.STICKERS) sendSticker(value) else insertEmoji(value)

    override fun onSearchResult(value: String) = insertEmoji(value)

    private fun insertEmoji(value: String) {
        feedback.keyDown(KeyAction.Text(value))
        engine.type(value)
        remember(recentEmojis, value)
    }

    /** Recent emojis and stickers stay on the device; none are kept where nothing is learned (incognito). */
    private fun remember(recent: RecentItems, value: String) {
        if (!profile.learning || !settings.learning) return
        recent.add(value)
        worker.execute { recent.save() }
    }

    /** An empty tab: favorites and sticker packs are chosen in the app. */
    override fun onEmptyAction() = openApp(if (state.panel == Panel.STICKERS) "/stickers" else "/emojis")

    /** During the emoji search the keys type the query, not text; false for keys that act as usual. */
    private fun searchKey(action: KeyAction, alternative: String?): Boolean {
        emojiQuery = when (action) {
            is KeyAction.Text -> emojiQuery + (alternative ?: action.text)
            KeyAction.Space -> "$emojiQuery "
            KeyAction.Delete -> emojiQuery.dropLast(1)
            KeyAction.Enter -> {
                onSearchClose()
                return true
            }
            else -> return false
        }
        showSearch()
        return true
    }

    private fun showSearch() {
        val catalog = emojis
        val results = catalog?.search(emojiQuery)?.take(MAX_SEARCH_RESULTS)?.map { StripItem(it.value, catalog.nameOf(it.value)) }
        view?.setSearch(emojiQuery, results.orEmpty())
    }

    override fun onSearchClose() {
        state.closeSearch()
        emojiQuery = ""
        render()
        showPanel()
    }

    // Sticker panel (INTAKE §10): favorites from the app, recent ones, then the downloaded packs.

    private fun openStickers() {
        leaveWord()
        state.openPanel(Panel.STICKERS)
        stickerPacks = null
        stickerTabs = emptyList()
        render()
        showPanel()
        val language = texts.resources.configuration.locales[0].language
        val side = (TAB_PICTURE_DP * resources.displayMetrics.density).toInt()
        worker.execute {
            val packs = store.stickerPacks()
            val tabs = packs.take(MAX_PACK_TABS).map { pack ->
                val name = pack.name(language)
                StripItem(name.take(1), name, pack.picture?.let { PanelGrid.decode(it, side) })
            }
            main.post {
                if (state.panel != Panel.STICKERS) return@post
                stickerPacks = packs
                // Without packs there is nothing to pick from: no tabs, only the message.
                stickerTabs = if (packs.isEmpty()) emptyList() else firstTabs + tabs
                tab = when {
                    stickerItems(store.favorites().stickers).isNotEmpty() -> FAVORITES_TAB
                    stickerItems(recentStickers.items).isNotEmpty() -> RECENT_TAB
                    else -> FIRST_PACK_TAB
                }
                showPanel()
            }
        }
    }

    private fun showStickerTab() {
        val grid = panelGrid ?: return
        val packs = stickerPacks ?: return grid.show(emptyList(), null, null)
        val openApp = texts.getString(R.string.kz_open_app)
        when {
            packs.isEmpty() -> grid.show(emptyList(), texts.getString(R.string.kz_stickers_empty), openApp)
            tab == FAVORITES_TAB -> grid.show(stickerItems(store.favorites().stickers), texts.getString(R.string.kz_sticker_favorites_empty), openApp)
            tab == RECENT_TAB -> grid.show(stickerItems(recentStickers.items), texts.getString(R.string.kz_sticker_recent_empty), null)
            else -> packs[tab - FIRST_PACK_TAB].let { pack -> grid.show(pack.stickers.map { stickerItem(pack, it) }, null, null) }
        }
    }

    /** The stickers named `pack/sticker` that are still on the phone. */
    private fun stickerItems(ids: List<String>): List<PanelGrid.Item> {
        val packs = stickerPacks.orEmpty().associateBy { it.slug }
        return ids.mapNotNull { id ->
            val pack = packs[id.substringBefore('/')] ?: return@mapNotNull null
            id.substringAfter('/').takeIf { it in pack.stickers }?.let { stickerItem(pack, it) }
        }
    }

    private fun stickerItem(pack: StickerPack, sticker: String) =
        PanelGrid.Item(pack.idOf(sticker), sticker.replace('-', ' '), picture = pack.file(sticker))

    /** Inserted as an image where the app accepts one, else shared to it. */
    private fun sendSticker(id: String) {
        val pack = stickerPacks?.find { it.slug == id.substringBefore('/') } ?: return
        val file = pack.file(id.substringAfter('/')).takeIf { it.isFile } ?: return
        feedback.keyDown(KeyAction.Text(id))
        leaveWord()
        val uri = FileProvider.getUriForFile(this, "$packageName.stickers", file)
        val info = currentInputEditorInfo
        if (info == null || !commitSticker(info, uri, id)) shareSticker(uri, info?.packageName)
        remember(recentStickers, id)
    }

    /** The image goes straight into the field (commitContent) when the app says it takes PNG images. */
    private fun commitSticker(info: EditorInfo, uri: Uri, label: String): Boolean {
        val connection = currentInputConnection ?: return false
        if (EditorInfoCompat.getContentMimeTypes(info).none { ClipDescription.compareMimeTypes(PNG, it) }) return false
        // From Android 7.1 the flag below grants the read access; before, the keyboard grants it.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) grantUriPermission(info.packageName, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        val content = InputContentInfoCompat(uri, ClipDescription(label, arrayOf(PNG)), null)
        return InputConnectionCompat.commitContent(connection, info, content, InputConnectionCompat.INPUT_CONTENT_GRANT_READ_URI_PERMISSION, null)
    }

    /** For apps that take no image from a keyboard: their own share screen, else the system's. */
    private fun shareSticker(uri: Uri, target: String?) {
        val send = Intent(Intent.ACTION_SEND).apply {
            type = PNG
            putExtra(Intent.EXTRA_STREAM, uri)
            clipData = ClipData.newRawUri(null, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        requestHideSelf(0)
        try {
            startActivity(Intent(send).setPackage(target))
        } catch (_: ActivityNotFoundException) {
            startActivity(Intent.createChooser(send, texts.getString(R.string.kz_sticker_share)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    private fun switchLanguage() {
        val languages = settings.languages
        if (languages.size < 2) return
        engine.endWord("")
        language = languages[(languages.indexOf(language) + 1) % languages.size]
        store.currentLanguage = language.code
        engine.language = language
        if (profile.suggestions) loadDictionary(language)
        render()
    }

    /** Opens a screen of the Keyzavia app (Flutter reads the path of the link as its route). */
    private fun openApp(route: String) {
        val intent = packageManager.getLaunchIntentForPackage(packageName) ?: return
        intent.data = Uri.parse("keyzavia://app$route")
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        requestHideSelf(0)
        startActivity(intent)
    }

    // Suggestions: computed off the main thread; only the latest request is shown.

    private fun loadDictionary(target: Language) {
        if (suggesterLanguage == target) return
        suggesterLanguage = target
        suggester = null
        latest = null
        worker.execute {
            val dictionary = Dictionary.read { store.dictionary(target) }
            learned.refresh()
            val built = Suggester(dictionary, learned, Proximity.of(Layouts.page(PageKind.LETTERS, target, FieldProfile.DEFAULT)))
            main.post { if (suggesterLanguage == target) suggester = built }
        }
    }

    private fun onComposingChanged(word: String) {
        val id = request.incrementAndGet()
        val keyboard = view ?: return
        if (word.isEmpty()) {
            latest = null
            keyboard.setSuggestions(null)
            return
        }
        val current = suggester
        if (current == null) {
            keyboard.setSuggestions(Suggestions(word, emptyList(), null, false))
            return
        }
        worker.execute {
            if (request.get() != id) return@execute
            val result = current.suggest(word)
            main.post {
                if (request.get() == id) {
                    latest = result
                    view?.setSuggestions(result)
                }
            }
        }
    }

    override fun autocorrect(word: String): String? =
        (latest?.takeIf { it.typed == word } ?: suggester?.suggest(word))?.autocorrect

    override fun learn(word: String) {
        worker.execute {
            learned.refresh() // Never writes back words the app has just erased.
            if (learned.add(word)) learned.save()
        }
    }

    /** Edits go to the focused app only; nothing typed is kept or logged. */
    private inner class ConnectionTarget : TextTarget {
        override fun textBeforeCursor(length: Int): CharSequence? = currentInputConnection?.getTextBeforeCursor(length, 0)

        override fun setComposing(text: String) {
            currentInputConnection?.setComposingText(text, 1)
        }

        override fun commit(text: String) {
            currentInputConnection?.commitText(text, 1)
        }

        override fun deleteBefore(length: Int) {
            currentInputConnection?.deleteSurroundingText(length, 0)
        }

        /** As a key event: the app then deletes a whole emoji, or the selection. */
        override fun sendDelete() = sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL)

        override fun batch(block: () -> Unit) {
            val connection = currentInputConnection
            connection?.beginBatchEdit()
            try {
                block()
            } finally {
                connection?.endBatchEdit()
            }
        }
    }

    private companion object {
        const val DEFAULT_VIBRATION = 0.5f
        const val FAVORITES_TAB = 0
        const val RECENT_TAB = 1
        const val FIRST_GROUP_TAB = 2
        const val FIRST_PACK_TAB = 2
        const val MAX_SEARCH_RESULTS = 24

        /** Packs with a tab, the most recent ones: as many tabs as in the emoji panel. */
        const val MAX_PACK_TABS = 9
        const val TAB_PICTURE_DP = 24
        const val PNG = "image/png"

        /** Emoji skin tone modifiers, light to dark (U+1F3FB to U+1F3FF). */
        val SKIN_TONES = 0x1F3FB..0x1F3FF
        val TONE_NAMES = intArrayOf(
            R.string.kz_emoji_tone_1, R.string.kz_emoji_tone_2, R.string.kz_emoji_tone_3, R.string.kz_emoji_tone_4, R.string.kz_emoji_tone_5,
        )
    }
}
