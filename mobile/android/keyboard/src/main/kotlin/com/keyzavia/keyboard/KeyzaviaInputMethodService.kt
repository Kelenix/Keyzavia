package com.keyzavia.keyboard

import android.content.Intent
import android.content.res.Configuration
import android.inputmethodservice.InputMethodService
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.text.InputType
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import androidx.core.graphics.ColorUtils
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import com.keyzavia.keyboard.dictionary.Dictionary
import com.keyzavia.keyboard.dictionary.LearnedWords
import com.keyzavia.keyboard.dictionary.Proximity
import com.keyzavia.keyboard.dictionary.Suggester
import com.keyzavia.keyboard.dictionary.Suggestions
import com.keyzavia.keyboard.engine.EnterAction
import com.keyzavia.keyboard.engine.FieldProfile
import com.keyzavia.keyboard.engine.Key
import com.keyzavia.keyboard.engine.KeyAction
import com.keyzavia.keyboard.engine.KeyboardPage
import com.keyzavia.keyboard.engine.KeyboardState
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.Layouts
import com.keyzavia.keyboard.engine.PageKind
import com.keyzavia.keyboard.engine.TextStyle
import com.keyzavia.keyboard.engine.TextTarget
import com.keyzavia.keyboard.engine.TypingEngine
import com.keyzavia.keyboard.engine.WordService
import com.keyzavia.keyboard.store.KeyboardSettings
import com.keyzavia.keyboard.store.KeyboardStore
import com.keyzavia.keyboard.view.KeyboardView
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * The system keyboard (ADR-002). Runs in its own process, without Flutter, ads or network access:
 * what is typed only ever goes to the app being typed in (INTAKE §19).
 */
class KeyzaviaInputMethodService : InputMethodService(), KeyboardView.Listener, WordService {
    private lateinit var store: KeyboardStore
    private lateinit var feedback: KeyFeedback
    private lateinit var learned: LearnedWords
    private lateinit var engine: TypingEngine
    private lateinit var worker: ExecutorService
    private val main = Handler(Looper.getMainLooper())
    private val state = KeyboardState()
    private var view: KeyboardView? = null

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

    override fun onCreate() {
        super.onCreate()
        store = KeyboardStore(this)
        feedback = KeyFeedback(this)
        learned = LearnedWords(store.learnedWordsFile)
        worker = Executors.newSingleThreadExecutor()
        engine = TypingEngine(ConnectionTarget(), this, SystemClock::uptimeMillis)
        engine.onComposingChanged = ::onComposingChanged
    }

    override fun onDestroy() {
        worker.shutdownNow()
        feedback.release()
        super.onDestroy()
    }

    override fun onCreateInputView(): View = KeyboardView(this, this).also { keyboard ->
        view = keyboard
        // From Android 15 the keyboard window is edge-to-edge: keys stay above the navigation bar.
        ViewCompat.setOnApplyWindowInsetsListener(keyboard) { _, insets ->
            keyboard.setBottomInset(insets.getInsets(WindowInsetsCompat.Type.navigationBars()).bottom)
            insets
        }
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
        engine.reset()
        engine.profile = typingProfile()
        engine.language = language
        engine.autocorrectEnabled = settings.autocorrect
        engine.learningEnabled = settings.learning
        engine.doubleSpacePeriod = settings.doubleSpacePeriod
        if (profile.suggestions) loadDictionary(language)
        worker.execute { learned.refresh() } // The app may have erased the learned words.
        applyAppearance()
        view?.setStyles(state.stylesOpen, state.style)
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
        val key = Triple(state.page, language, profile)
        if (key != pageKey) {
            pageKey = key
            page = Layouts.page(state.page, language, profile)
        }
        view?.setKeyboard(page!!, state.shift, profile.enterAction, language, profile.sensitive)
    }

    /** Automatic capital where the field asks for one (start of a sentence, names...). */
    private fun updateShift() {
        if (!settings.autoCapitalize || state.page != PageKind.LETTERS || engine.composing.isNotEmpty()) return
        val info = currentInputEditorInfo ?: return
        val caps = currentInputConnection?.getCursorCapsMode(info.inputType) ?: 0
        val before = state.shift
        state.autoShift(caps != 0)
        if (state.shift != before) render()
    }

    override fun onPress(key: Key) = feedback.keyDown(key.action)

    override fun onKey(key: Key, alternative: String?) {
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
        }
        render()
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
    }
}
