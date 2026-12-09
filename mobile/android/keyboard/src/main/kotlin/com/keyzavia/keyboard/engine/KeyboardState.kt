package com.keyzavia.keyboard.engine

enum class ShiftMode { OFF, ONCE, LOCKED }

/** Current page, shift and text style. Pure logic, driven by the input method service. */
class KeyboardState(private val doubleTapMillis: Long = 300) {
    var page: PageKind = PageKind.LETTERS
        private set
    var shift: ShiftMode = ShiftMode.OFF
        private set

    /** The « Aa » bar is shown; letters then take [style], and suggestions are off. */
    var stylesOpen = false
        private set

    /** Null while the bar is open: plain text, still without suggestions. */
    var style: TextStyle? = null
        private set
    private var base: PageKind = PageKind.LETTERS
    private var lastShiftTap = 0L

    /** [restarting]: the same field again (a sent message), where styled text goes on. */
    fun startField(profile: FieldProfile, restarting: Boolean = false) {
        base = profile.basePage
        page = base
        shift = ShiftMode.OFF
        lastShiftTap = 0
        if (!restarting || profile.sensitive) closeStyles()
    }

    fun openStyles() {
        stylesOpen = true
    }

    /** The style being typed, picked again, goes back to plain text. */
    fun pickStyle(picked: TextStyle) {
        stylesOpen = true
        style = picked.takeIf { it != style }
    }

    fun closeStyles() {
        stylesOpen = false
        style = null
    }

    /** Shift key: off → once; a quick second tap locks; any tap unlocks. */
    fun tapShift(now: Long) {
        shift = when (shift) {
            ShiftMode.OFF -> ShiftMode.ONCE
            ShiftMode.ONCE -> if (now - lastShiftTap <= doubleTapMillis) ShiftMode.LOCKED else ShiftMode.OFF
            ShiftMode.LOCKED -> ShiftMode.OFF
        }
        lastShiftTap = now
    }

    fun lockShift() {
        shift = ShiftMode.LOCKED
    }

    /** After a letter: a one-shot shift is used up. */
    fun consumeShift() {
        if (shift == ShiftMode.ONCE) shift = ShiftMode.OFF
    }

    /** Automatic capital at the start of a sentence, as the field asks (getCursorCapsMode). */
    fun autoShift(capitalize: Boolean) {
        if (shift != ShiftMode.LOCKED) shift = if (capitalize) ShiftMode.ONCE else ShiftMode.OFF
    }

    fun switchPage(action: KeyAction) {
        page = when (action) {
            KeyAction.Symbols -> PageKind.SYMBOLS
            KeyAction.MoreSymbols -> PageKind.MORE_SYMBOLS
            KeyAction.Base -> base
            else -> page
        }
    }

    /** A space or a line break on a symbols page goes back to the letters. */
    fun afterSeparator() {
        if (base == PageKind.LETTERS && page != PageKind.LETTERS) page = PageKind.LETTERS
    }

    /** Text a key types: letters follow the shift state on the letters page, then the style. */
    fun textFor(text: String): String {
        val cased = if (page == PageKind.LETTERS && shift != ShiftMode.OFF) text.uppercase() else text
        return style?.apply(cased) ?: cased
    }
}
