package com.keyzavia.keyboard.view

import android.annotation.SuppressLint
import android.content.Context
import android.view.View
import android.view.ViewGroup

/** The keyboard, with the emoji panel laid over the rows of keys it replaces. */
@SuppressLint("ViewConstructor")
class KeyboardFrame(context: Context, private val keyboard: KeyboardView, private val panel: View) : ViewGroup(context) {
    init {
        addView(keyboard)
        addView(panel)
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        keyboard.measure(widthMeasureSpec, heightMeasureSpec)
        val area = keyboard.panelArea(keyboard.measuredWidth)
        panel.measure(MeasureSpec.makeMeasureSpec(area.width(), MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(area.height(), MeasureSpec.EXACTLY))
        setMeasuredDimension(keyboard.measuredWidth, keyboard.measuredHeight)
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        keyboard.layout(0, 0, keyboard.measuredWidth, keyboard.measuredHeight)
        val area = keyboard.panelArea(keyboard.measuredWidth)
        panel.layout(area.left, area.top, area.right, area.bottom)
    }
}
