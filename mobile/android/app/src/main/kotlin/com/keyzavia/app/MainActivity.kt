package com.keyzavia.app

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var keyboard: KeyboardChannel? = null
    private var news: NewsChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val channel = KeyboardChannel(this).also { keyboard = it }
        MethodChannel(messenger, "keyzavia/keyboard").setMethodCallHandler(channel)
        MethodChannel(messenger, "keyzavia/news").setMethodCallHandler(NewsChannel(this).also { news = it })
        flutterEngine.platformViewsController.registry
            .registerViewFactory(KeyboardPreviewFactory.TYPE, KeyboardPreviewFactory(messenger))
    }

    /** The photo picker of the Studio answers here. */
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        keyboard?.pictures?.onActivityResult(requestCode, resultCode, data)
    }

    /** The answer to « may Keyzavia show notifications? » (Android 13+). */
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        news?.onPermissionResult(requestCode, grantResults)
    }
}
