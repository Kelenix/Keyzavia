package com.keyzavia.keyboard

import android.app.Activity
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.text.InputType
import android.view.WindowInsets
import android.widget.EditText
import android.widget.LinearLayout

/** A plain text field and a password field, typed into by [KeyboardTypingTest]. */
class TypingActivity : Activity() {
    lateinit var plain: EditText
        private set
    lateinit var password: EditText
        private set

    /** Uptime at which the keyboard appeared, 0 while it is hidden (tracked from Android 11). */
    @Volatile
    var keyboardShownAt = 0L
        private set

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        plain = field("Plain field", InputType.TYPE_CLASS_TEXT)
        password = field("Password field", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.decorView.setOnApplyWindowInsetsListener { view, insets ->
                val shown = insets.isVisible(WindowInsets.Type.ime())
                keyboardShownAt = if (!shown) 0L else keyboardShownAt.takeIf { it != 0L } ?: SystemClock.uptimeMillis()
                view.onApplyWindowInsets(insets)
            }
        }
        setContentView(
            LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                val padding = (24 * resources.displayMetrics.density).toInt()
                setPadding(padding, padding * 3, padding, padding)
                addView(plain)
                addView(password)
            },
        )
    }

    private fun field(name: String, type: Int) = EditText(this).apply {
        hint = name
        contentDescription = name
        inputType = type
    }
}
