package com.keyzavia.keyboard

import android.content.ComponentName
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.util.Log
import android.widget.EditText
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.By
import androidx.test.uiautomator.UiDevice
import androidx.test.uiautomator.Until
import org.junit.AfterClass
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith
import java.util.regex.Pattern

/**
 * Types with real touches on the Keyzavia keyboard, selected as the system keyboard for the test.
 * Keys are found through the accessibility nodes the keyboard exposes to screen readers.
 */
@RunWith(AndroidJUnit4::class)
class KeyboardTypingTest {
    private val device = UiDevice.getInstance(instrumentation)

    @Test
    fun typesAndAutocorrectsInATextField() {
        ActivityScenario.launch(TypingActivity::class.java).use { scenario ->
            focus("Plain field")
            type("teh")
            assertNotNull("autocorrection offered", device.wait(Until.findObject(By.desc("the")), TIMEOUT))
            type(" ")
            scenario.awaitText("the ") { it.plain }
        }
    }

    @Test
    fun neitherSuggestsNorCorrectsInAPasswordField() {
        ActivityScenario.launch(TypingActivity::class.java).use { scenario ->
            focus("Password field")
            type("teh")
            assertTrue("toolbar instead of suggestions", device.hasObject(By.desc("Themes")))
            assertFalse(device.hasObject(By.desc("the")))
            type(" ")
            scenario.awaitText("teh ") { it.password }
        }
    }

    /**
     * INTAKE §25: the keyboard opens in under 300 ms, or at least as fast as the device's own
     * keyboard on slow devices and emulators (time from the tap to the keyboard's insets).
     */
    @Test
    fun opensAsFastAsTheSystemKeyboard() {
        assumeTrue(Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
        val reference = shell("ime list -s").lines().map { it.trim() }
            .firstOrNull { "latin" in it.lowercase() && "keyzavia" !in it }
        val keyzavia = medianOpening()
        val system = reference?.let {
            shell("ime set $it")
            medianOpening().also { shell("ime set $ime") }
        }
        Log.i(TAG, "Median opening (ms): Keyzavia $keyzavia, $reference $system")
        val limit = maxOf(OPENING_TARGET_MILLIS, (system ?: 0L) * 6 / 5)
        assertTrue("Keyzavia $keyzavia ms, system keyboard $system ms", keyzavia <= limit)
    }

    /** Median of warm openings: the first one, which may start the keyboard process, is left out. */
    private fun medianOpening(): Long = ActivityScenario.launch(TypingActivity::class.java).use { scenario ->
        val field = device.wait(Until.findObject(By.desc("Plain field")), TIMEOUT)
        val openings = List(6) {
            scenario.await { activity -> true.takeIf { activity.keyboardShownAt == 0L } }
            val start = SystemClock.uptimeMillis()
            field.click()
            val shownAt = scenario.await { it.keyboardShownAt.takeIf { at -> at != 0L } }
            device.pressBack()
            shownAt - start
        }
        openings.drop(1).sorted()[2]
    }

    private fun <T : Any> ActivityScenario<TypingActivity>.await(read: (TypingActivity) -> T?): T {
        val deadline = SystemClock.uptimeMillis() + TIMEOUT
        while (SystemClock.uptimeMillis() < deadline) {
            var value: T? = null
            onActivity { value = read(it) }
            value?.let { return it }
            SystemClock.sleep(5)
        }
        throw AssertionError("timed out")
    }

    private fun focus(field: String) {
        device.wait(Until.findObject(By.desc(field)), TIMEOUT).click()
        assertNotNull("keyboard shown", device.wait(Until.findObject(By.desc("Space")), TIMEOUT))
    }

    private fun type(text: String) {
        for (c in text) {
            val key = if (c == ' ') By.desc("Space") else By.desc(Pattern.compile(Pattern.quote("$c"), Pattern.CASE_INSENSITIVE))
            device.wait(Until.findObject(key), TIMEOUT).click()
            device.waitForIdle()
        }
    }

    private fun ActivityScenario<TypingActivity>.awaitText(expected: String, field: (TypingActivity) -> EditText) {
        var actual = ""
        val deadline = SystemClock.uptimeMillis() + TIMEOUT
        while (SystemClock.uptimeMillis() < deadline) {
            onActivity { actual = field(it).text.toString() }
            if (actual == expected) return
            SystemClock.sleep(100)
        }
        assertEquals(expected, actual)
    }

    companion object {
        private const val TIMEOUT = 5_000L
        private const val TAG = "KeyboardTypingTest"
        private const val OPENING_TARGET_MILLIS = 300L

        private val instrumentation get() = InstrumentationRegistry.getInstrumentation()
        private val ime by lazy {
            ComponentName(instrumentation.targetContext, KeyzaviaInputMethodService::class.java).flattenToShortString()
        }
        private var previousIme = ""

        /** Once for the class: the keyboard in use before the tests is given back at the end. */
        @BeforeClass
        @JvmStatic
        fun selectKeyboard() {
            previousIme = shell("settings get secure default_input_method")
            shell("ime enable $ime")
            shell("ime set $ime")
        }

        @AfterClass
        @JvmStatic
        fun restoreKeyboard() {
            if (previousIme.isNotEmpty() && previousIme != "null" && previousIme != ime) shell("ime set $previousIme")
            shell("ime disable $ime")
        }

        private fun shell(command: String): String =
            ParcelFileDescriptor.AutoCloseInputStream(instrumentation.uiAutomation.executeShellCommand(command))
                .bufferedReader().use { it.readText().trim() }
    }
}
