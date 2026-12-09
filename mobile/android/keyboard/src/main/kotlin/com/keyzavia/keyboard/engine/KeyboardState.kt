package com.keyzavia.keyboard.engine

enum class ShiftMode { OFF, ONCE, LOCKED }

/** Current page and shift state. Pure logic, driven by the input method service. */
class KeyboardState(private val doubleTapMillis: Long = 300) {
    var page: PageKind = PageKind.LETTERS
        private set
    var shift: ShiftMode = ShiftMode.OFF
        private set
    private var base: PageKind = PageKind.LETTERS
    private var lastShiftTap = 0L

    fun startField(profile: FieldProfile) {
        base = profile.basePage
        page = base
        shift = ShiftMode.OFF
        lastShiftTap = 0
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

    /** Text a key types: letters follow the shift state on the letters page. */
    fun textFor(text: String): String =
        if (page == PageKind.LETTERS && shift != ShiftMode.OFF) text.uppercase() else text
}
