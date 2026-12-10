package com.keyzavia.app

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Paint
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.StatFs
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import com.keyzavia.keyboard.store.KeyboardStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * What the Flutter app needs from Android about its keyboard (lib/core/platform/keyboard_bridge.dart):
 * whether it is enabled and selected, the system screens to change that, the folders and free space,
 * a key sound played once in the Sounds screen, the pictures of the Studio, Google Play's page
 * where a subscription is managed, and the pages of the Keyzavia website.
 */
class KeyboardChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val inputMethods = activity.getSystemService(InputMethodManager::class.java)
    val pictures = StudioPictures(activity)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(mapOf("enabled" to isEnabled(), "selected" to isSelected()))
            "openSettings" -> {
                activity.startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                result.success(null)
            }
            // Where Google Play lets the user cancel or fix the payment of a subscription (ADR-050).
            "openSubscription" -> result.success(
                runCatching {
                    val product = Uri.encode(call.argument<String>("product")!!)
                    val page = "https://play.google.com/store/account/subscriptions?sku=$product&package=${activity.packageName}"
                    activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(page)))
                }.isSuccess,
            )
            // A page of the Keyzavia website (privacy policy), in the browser.
            "openUrl" -> result.success(
                runCatching {
                    val page = Uri.parse(call.argument<String>("url")!!)
                    require(page.scheme == "https" || page.scheme == "http")
                    activity.startActivity(Intent(Intent.ACTION_VIEW, page))
                }.isSuccess,
            )
            "showPicker" -> {
                inputMethods.showInputMethodPicker()
                result.success(null)
            }
            "info" -> result.success(
                mapOf(
                    "directory" to KeyboardStore.directoryOf(activity).path,
                    "files" to activity.filesDir.path,
                    "cache" to activity.cacheDir.path,
                    "version" to version(),
                    "osVersion" to Build.VERSION.RELEASE,
                    "hasVibrator" to hasVibrator(),
                ),
            )
            "freeSpace" -> result.success(StatFs(activity.filesDir.path).availableBytes)
            "playSound" -> result.success(play(call.argument<String>("path")!!))
            // Emojis newer than the phone's font are not shown (same check as the keyboard).
            "hasGlyphs" -> result.success(call.argument<List<String>>("texts")!!.map(Paint()::hasGlyph))
            // What the keyboard learned from use: its words and the recent emojis.
            "forgetLearnedWords" -> result.success(KeyboardStore.usageFilesOf(activity).all { !it.exists() || it.delete() })
            // Apache 2.0 notice and license text of the dictionaries, shown in the About screen.
            "dictionaryLicense" -> result.success(
                activity.assets.open("keyboard/dictionaries/NOTICE.txt").bufferedReader().use { it.readText() },
            )
            "pickPhoto" -> pictures.pick(call, result)
            "cropPhoto" -> pictures.crop(call, result)
            "renderTheme" -> pictures.render(call, result)
            else -> result.notImplemented()
        }
    }

    /** Plays a short file once at the media volume; false if Android cannot read it. */
    private fun play(path: String): Boolean {
        val player = MediaPlayer()
        return runCatching {
            player.setDataSource(path)
            player.setOnCompletionListener { it.release() }
            player.prepare()
            player.start()
        }.onFailure { player.release() }.isSuccess
    }

    private fun isEnabled() = inputMethods.enabledInputMethodList.any { it.packageName == activity.packageName }

    private fun isSelected() =
        Settings.Secure.getString(activity.contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
            ?.let(ComponentName::unflattenFromString)?.packageName == activity.packageName

    @Suppress("DEPRECATION") // The flags overload needs API 33.
    private fun version() = activity.packageManager.getPackageInfo(activity.packageName, 0).versionName ?: ""

    private fun hasVibrator(): Boolean {
        val vibrator = if (Build.VERSION.SDK_INT >= 31) {
            (activity.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            activity.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        return vibrator.hasVibrator()
    }
}
