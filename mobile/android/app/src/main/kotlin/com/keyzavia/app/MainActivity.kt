package com.keyzavia.app

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var keyboard: KeyboardChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val channel = KeyboardChannel(this).also { keyboard = it }
        MethodChannel(messenger, "keyzavia/keyboard").setMethodCallHandler(channel)
        flutterEngine.platformViewsController.registry
            .registerViewFactory(KeyboardPreviewFactory.TYPE, KeyboardPreviewFactory(messenger))
    }

    /** The photo picker of the Studio answers here. */
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        keyboard?.pictures?.onActivityResult(requestCode, resultCode, data)
    }
}
