package com.keyzavia.keyboard.engine

import android.text.InputType
import android.view.inputmethod.EditorInfo

/** What the Enter key does, from the field's `imeOptions`. */
enum class EnterAction(val actionId: Int) {
    NEWLINE(EditorInfo.IME_ACTION_NONE),
    GO(EditorInfo.IME_ACTION_GO),
    SEARCH(EditorInfo.IME_ACTION_SEARCH),
    SEND(EditorInfo.IME_ACTION_SEND),
    NEXT(EditorInfo.IME_ACTION_NEXT),
    PREVIOUS(EditorInfo.IME_ACTION_PREVIOUS),
    DONE(EditorInfo.IME_ACTION_DONE),
}

/**
 * How the keyboard behaves in the focused field (INTAKE §6.1 "adaptation aux types de champs",
 * §19 "désactiver les suggestions dans les champs sensibles").
 */
data class FieldProfile(
    val basePage: PageKind,
    val enterAction: EnterAction,
    /** Passwords and PINs: no suggestion, no learning, no magnified key preview. */
    val sensitive: Boolean,
    val suggestions: Boolean,
    val autocorrect: Boolean,
    /** Learning new words is off in sensitive fields and in incognito mode. */
    val learning: Boolean,
    /** Replaces the comma next to the space bar: `@` for e-mails, `/` for web addresses. */
    val extraKey: String?,
) {
    companion object {
        /** `IME_FLAG_NO_PERSONALIZED_LEARNING` (API 26), set by browsers in incognito mode. */
        private const val NO_PERSONALIZED_LEARNING = 0x1000000

        private val PASSWORDS = setOf(
            InputType.TYPE_TEXT_VARIATION_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD,
        )
        private val EMAILS = setOf(
            InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS,
            InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS,
        )
        private val NO_AUTOCORRECT = setOf(
            InputType.TYPE_TEXT_VARIATION_PERSON_NAME,
            InputType.TYPE_TEXT_VARIATION_POSTAL_ADDRESS,
            InputType.TYPE_TEXT_VARIATION_FILTER,
        )

        val DEFAULT = from(InputType.TYPE_CLASS_TEXT, EditorInfo.IME_ACTION_UNSPECIFIED)

        fun from(inputType: Int, imeOptions: Int): FieldProfile {
            val inputClass = inputType and InputType.TYPE_MASK_CLASS
            val variation = inputType and InputType.TYPE_MASK_VARIATION
            val text = inputClass == InputType.TYPE_CLASS_TEXT
            val sensitive = (text && variation in PASSWORDS) ||
                (inputClass == InputType.TYPE_CLASS_NUMBER && variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD)
            val address = variation in EMAILS || variation == InputType.TYPE_TEXT_VARIATION_URI
            val suggestions = text && !sensitive && !address &&
                inputType and InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS == 0
            return FieldProfile(
                basePage = when (inputClass) {
                    InputType.TYPE_CLASS_NUMBER -> PageKind.NUMBER
                    InputType.TYPE_CLASS_PHONE -> PageKind.PHONE
                    InputType.TYPE_CLASS_DATETIME -> PageKind.DATETIME
                    else -> PageKind.LETTERS
                },
                enterAction = enterAction(imeOptions),
                sensitive = sensitive,
                suggestions = suggestions,
                autocorrect = suggestions && variation !in NO_AUTOCORRECT,
                learning = !sensitive && imeOptions and NO_PERSONALIZED_LEARNING == 0,
                extraKey = when {
                    !text -> null
                    variation in EMAILS -> "@"
                    variation == InputType.TYPE_TEXT_VARIATION_URI -> "/"
                    else -> null
                },
            )
        }

        private fun enterAction(imeOptions: Int): EnterAction {
            // Multi-line fields set IME_FLAG_NO_ENTER_ACTION: Enter then inserts a line break.
            if (imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0) return EnterAction.NEWLINE
            val action = imeOptions and EditorInfo.IME_MASK_ACTION
            return EnterAction.entries.firstOrNull { it.actionId == action && it != EnterAction.NEWLINE }
                ?: EnterAction.NEWLINE
        }
    }
}
