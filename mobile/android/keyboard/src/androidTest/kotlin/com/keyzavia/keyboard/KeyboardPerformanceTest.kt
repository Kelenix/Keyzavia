package com.keyzavia.keyboard

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Picture
import android.graphics.Typeface
import android.os.SystemClock
import android.util.Log
import android.view.View
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.keyzavia.keyboard.dictionary.Dictionary
import com.keyzavia.keyboard.dictionary.LearnedWords
import com.keyzavia.keyboard.dictionary.Proximity
import com.keyzavia.keyboard.dictionary.Suggester
import com.keyzavia.keyboard.engine.FieldProfile
import com.keyzavia.keyboard.engine.Key
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.engine.Layouts
import com.keyzavia.keyboard.engine.PageKind
import com.keyzavia.keyboard.engine.ShiftMode
import com.keyzavia.keyboard.engine.TextStyle
import com.keyzavia.keyboard.engine.TextTarget
import com.keyzavia.keyboard.engine.TypingEngine
import com.keyzavia.keyboard.engine.WordService
import com.keyzavia.keyboard.theme.KeyboardTheme
import com.keyzavia.keyboard.view.KeyboardView
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import kotlin.random.Random

/**
 * H17: a key press is handled in under 16 ms, one frame at 60 Hz. Replays a French sentence, typos
 * included, through the typing engine, the suggestions of the real dictionary and a redraw of the
 * keyboard over a photo. Suggestions are counted as if computed on the main thread, which happens
 * when a word ends before the worker thread answered. Drawing is recorded, as the main thread does
 * with hardware rendering; pixels are then filled by the render thread. Results go to logcat
 * (`KeyboardPerformance`), read by `npm run perf`.
 */
@RunWith(AndroidJUnit4::class)
class KeyboardPerformanceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext

    @Test
    fun aKeyPressFitsInOneFrame() {
        val loadStart = SystemClock.elapsedRealtimeNanos()
        val dictionary = Dictionary.read { context.assets.open("keyboard/dictionaries/fr.txt") }
        val loadMillis = (SystemClock.elapsedRealtimeNanos() - loadStart) / 1_000_000
        val letters = Layouts.page(PageKind.LETTERS, Language.FR, FieldProfile.DEFAULT)
        val suggester = Suggester(dictionary, LearnedWords(null), Proximity.of(letters))
        val presses = mutableListOf<Long>()
        val suggestions = mutableListOf<Long>()
        val draws = mutableListOf<Long>()

        instrumentation.runOnMainSync {
            val view = KeyboardView(context, NoListener)
            view.setAppearance(photoTheme(), Typeface.DEFAULT, photo(), 1f)
            view.setKeyboard(letters, ShiftMode.OFF, FieldProfile.DEFAULT.enterAction, Language.FR, sensitive = false, richText = true)
            val width = context.resources.displayMetrics.widthPixels
            view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
            view.layout(0, 0, view.measuredWidth, view.measuredHeight)
            val picture = Picture()
            val engine = TypingEngine(Field(), Words(suggester), SystemClock::uptimeMillis).apply { language = Language.FR }

            repeat(ROUNDS) { round ->
                for (c in SENTENCE) {
                    val start = SystemClock.elapsedRealtimeNanos()
                    if (c == ' ') engine.space() else engine.type(c.toString())
                    val typed = SystemClock.elapsedRealtimeNanos()
                    view.setSuggestions(engine.composing.takeIf { it.isNotEmpty() }?.let(suggester::suggest))
                    val suggested = SystemClock.elapsedRealtimeNanos()
                    view.draw(picture.beginRecording(view.measuredWidth, view.measuredHeight))
                    picture.endRecording()
                    val drawn = SystemClock.elapsedRealtimeNanos()
                    if (round > 0) { // The first round warms the code up, as typing does.
                        presses += drawn - start
                        suggestions += suggested - typed
                        draws += drawn - suggested
                    }
                }
            }
        }

        val press = Percentiles(presses)
        Log.i(TAG, "dictionary_load_ms=$loadMillis")
        Log.i(TAG, "press_ms ${press.report()}")
        Log.i(TAG, "suggestions_ms ${Percentiles(suggestions).report()}")
        Log.i(TAG, "draw_ms ${Percentiles(draws).report()}")
        assertTrue("A key press takes ${press.report()} (H17: under $FRAME_MILLIS ms)", press.p95 < FRAME_MILLIS)
    }

    /** A photo with every pixel different, larger than the screen: the costliest background. */
    private fun photo(): File {
        val random = Random(7)
        val bitmap = Bitmap.createBitmap(1600, 1200, Bitmap.Config.ARGB_8888)
        val pixels = IntArray(bitmap.width * bitmap.height) { Color.rgb(random.nextInt(256), random.nextInt(256), random.nextInt(256)) }
        bitmap.setPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        return File(context.cacheDir, "performance-photo.png").apply {
            outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
    }

    private fun photoTheme() = KeyboardTheme.parse(
        """
        {"schemaVersion": 1,
         "background": {"type": "image", "image": "performance-photo.png", "brightness": -0.2},
         "keys": {"shape": "bubble", "color": "#FFFFFF", "opacity": 0.4, "shadow": true,
                  "border": {"color": "#FFFFFF", "width": 1}},
         "specialKeys": {"color": "#000000", "textColor": "#FFFFFF"},
         "text": {"color": "#FFFFFF"},
         "effects": {"press": "ripple"}}
        """,
    )!!

    /** The field typed into: plain text kept in memory. */
    private class Field : TextTarget {
        private val text = StringBuilder()
        private var composing = 0

        override fun textBeforeCursor(length: Int): CharSequence = text.takeLast(length)
        override fun setComposing(text: String) {
            this.text.setLength(this.text.length - composing)
            this.text.append(text)
            composing = text.length
        }
        override fun commit(text: String) {
            setComposing(text)
            composing = 0
        }
        override fun deleteBefore(length: Int) = text.setLength(maxOf(0, text.length - length))
        override fun sendDelete() = deleteBefore(1)
        override fun batch(block: () -> Unit) = block()
    }

    private class Words(private val suggester: Suggester) : WordService {
        override fun autocorrect(word: String) = suggester.suggest(word).autocorrect
        override fun learn(word: String) = Unit
    }

    private object NoListener : KeyboardView.Listener {
        override fun onPress(key: Key) = Unit
        override fun onKey(key: Key, alternative: String?) = Unit
        override fun onLongPress(key: Key) = false
        override fun onSuggestion(value: String) = Unit
        override fun onToolbar(item: KeyboardView.ToolbarItem) = Unit
        override fun onStyle(style: TextStyle?) = Unit
        override fun onStylesHelp() = Unit
        override fun onTab(index: Int) = Unit
        override fun onSearchResult(value: String) = Unit
        override fun onSearchClose() = Unit
    }

    private class Percentiles(nanos: List<Long>) {
        private val sorted = nanos.sorted()
        private fun at(fraction: Double) = sorted[((sorted.size - 1) * fraction).toInt()] / 1e6
        val p50 = at(0.50)
        val p95 = at(0.95)
        val p99 = at(0.99)
        val max = at(1.0)
        fun report() = "n=${sorted.size} p50=%.2f p95=%.2f p99=%.2f max=%.2f".format(p50, p95, p99, max)
    }

    private companion object {
        const val TAG = "KeyboardPerformance"
        const val FRAME_MILLIS = 16.0
        const val ROUNDS = 4

        /** Typos on purpose (« bonjoru », « reunoin », « demian »): corrections cost the most. */
        const val SENTENCE = "bonjoru a tous, je voudrais savoir si la reunoin de demian est toujours prevue " +
            "a quinze heures. merci de me confirmer rapidement, j'ai un rendez-vous juste apres. " +
            "bonne journee et a bientot "
    }
}
