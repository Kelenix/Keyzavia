package com.keyzavia.keyboard.view

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View
import com.keyzavia.keyboard.KeyFeedback
import com.keyzavia.keyboard.engine.FieldProfile
import com.keyzavia.keyboard.engine.Key
import com.keyzavia.keyboard.engine.KeyAction
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.Layouts
import com.keyzavia.keyboard.engine.PageKind
import com.keyzavia.keyboard.engine.ShiftMode
import com.keyzavia.keyboard.engine.TextStyle
import com.keyzavia.keyboard.store.KeyboardStore
import com.keyzavia.keyboard.theme.KeyboardTheme
import java.io.File

/**
 * The keyboard shown inside the app (Studio): its real view, key effects, sound and vibration, for
 * a theme that is not applied yet. Nothing is typed anywhere: [onType] gets each character (null
 * for delete) so that the app can echo it in memory, for the user to try the keys.
 */
class KeyboardPreview(private val context: Context, private val onType: (String?) -> Unit) : KeyboardView.Listener {
    val view = KeyboardView(context, this)
    private val feedback = KeyFeedback(context)

    /** False when [themeJson] is not a valid theme: the previous one stays. */
    fun show(themeJson: String, background: File?, font: File?, sound: File?, language: Language): Boolean {
        val theme = KeyboardTheme.parse(themeJson) ?: return false
        view.setAppearance(theme, KeyboardStore.typefaceOf(context, font), background?.takeIf { it.isFile }, 1f)
        val field = FieldProfile.DEFAULT
        view.setKeyboard(Layouts.page(PageKind.LETTERS, language, field), ShiftMode.OFF, field.enterAction, language, sensitive = false, richText = true)
        // As in the keyboard: without a sound of its own, the theme is silent.
        feedback.configure(
            soundFile = sound?.takeIf { it.isFile },
            volume = if (sound != null) theme.soundVolume else 0f,
            vibrationIntensity = if (theme.hapticsEnabled) theme.hapticsIntensity ?: KeyFeedback.DEFAULT_VIBRATION else null,
        )
        return true
    }

    /** The keyboard drawn [width] pixels wide, for a picture of the theme. Call [show] first. */
    fun snapshot(width: Int): Bitmap {
        view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
        view.layout(0, 0, view.measuredWidth, view.measuredHeight)
        return Bitmap.createBitmap(view.measuredWidth, view.measuredHeight, Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
    }

    fun release() = feedback.release()

    override fun onPress(key: Key) = feedback.keyDown(key.action)

    override fun onKey(key: Key, alternative: String?) = when (val action = key.action) {
        is KeyAction.Text -> onType(alternative ?: action.text)
        KeyAction.Space -> onType(" ")
        KeyAction.Delete -> onType(null)
        else -> Unit
    }

    override fun onLongPress(key: Key) = false
    override fun onSuggestion(value: String) = Unit
    override fun onToolbar(item: KeyboardView.ToolbarItem) = Unit
    override fun onStyle(style: TextStyle?) = Unit
    override fun onStylesHelp() = Unit
    override fun onTab(index: Int) = Unit
    override fun onSearchResult(value: String) = Unit
    override fun onSearchClose() = Unit
}
