package com.keyzavia.app

import android.content.Context
import com.keyzavia.keyboard.engine.Language
import com.keyzavia.keyboard.view.KeyboardPreview
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.File

/**
 * The real keyboard inside a Flutter screen (lib/features/studio/presentation/keyboard_preview.dart).
 * Each preview has its own channel: `show` changes the theme, `type` echoes the keys back.
 */
class KeyboardPreviewFactory(private val messenger: BinaryMessenger) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val channel = MethodChannel(messenger, "keyzavia/keyboard_preview/$viewId")
        val preview = KeyboardPreview(context) { text -> channel.invokeMethod("type", text) }
        (args as? Map<*, *>)?.let { show(preview, it) }
        channel.setMethodCallHandler { call, result -> result.success(show(preview, call.arguments as Map<*, *>)) }
        return object : PlatformView {
            override fun getView() = preview.view

            override fun dispose() {
                channel.setMethodCallHandler(null)
                preview.release()
            }
        }
    }

    companion object {
        const val TYPE = "keyzavia/keyboard_preview"

        /** [args]: `theme` (JSON), `background`, `font` and `sound` (file paths or null), `language`. */
        fun show(preview: KeyboardPreview, args: Map<*, *>): Boolean = preview.show(
            themeJson = args["theme"] as String,
            background = (args["background"] as String?)?.let(::File),
            font = (args["font"] as String?)?.let(::File),
            sound = (args["sound"] as String?)?.let(::File),
            language = Language.fromCode(args["language"] as String?) ?: Language.EN,
        )
    }
}
